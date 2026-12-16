// Avisos del Cronograma contra un Firestore y un Firebase de mentira.
import assert from 'node:assert/strict';
import { DatabaseSync } from 'node:sqlite';
import { beforeEach, describe, test } from 'node:test';
import {
  MAXIMO_ENVIOS,
  avisarCronograma,
  olvidarDispositivo,
  participantes,
  registrarDispositivo,
  textoDeAviso,
} from '../src/avisos.js';

function crearD1() {
  const db = new DatabaseSync(':memory:');
  return {
    prepare(sql) {
      let args = [];
      const o = {
        bind(...a) {
          args = a;
          return o;
        },
        async first() {
          return db.prepare(sql).get(...args) ?? null;
        },
        async all() {
          return { results: db.prepare(sql).all(...args) };
        },
        async run() {
          db.prepare(sql).run(...args);
        },
      };
      return o;
    },
    sql: db,
  };
}

const texto = (s) => ({ stringValue: s });
const lista = (v) => ({ arrayValue: { values: v } });
const mapa = (f) => ({ mapValue: { fields: f } });
const fila = (id) => mapa({ id: texto(`f-${id}`), v: mapa({ col: texto(id) }) });

let env;
let enviados;
let reloj;
let filasDeFecha;
let muertos;

const grupo = {
  fields: {
    duenoUid: texto('lider'),
    editores: lista([texto('editora@x.com')]),
    columnas: lista([mapa({ id: texto('col'), tipo: texto('persona') })]),
  },
};
const correos = { ana: 'ana@x.com', sofi: 'sofi@x.com', marcos: 'marcos@x.com', yo: 'lider@x.com' };

async function buscar(url, opciones = {}) {
  const ok = (j) => ({ ok: true, status: 200, json: async () => j });
  if (url.includes('fcm.googleapis.com')) {
    const m = JSON.parse(opciones.body).message;
    if (muertos.has(m.token)) return { ok: false, status: 404 };
    enviados.push(m);
    return ok({});
  }
  if (url.endsWith('/grupos/g1')) return ok(grupo);
  if (url.includes('/grupos/g1/correos')) {
    return ok({ documents: Object.entries(correos).map(([id, email]) => ({ name: `x/correos/${id}`, fields: { email: texto(email) } })) });
  }
  if (url.endsWith('/grupos/g1/reuniones/r1')) return ok({ fields: { fecha: texto('2027-01-10'), filas: lista(filasDeFecha.map(fila)) } });
  if (url.endsWith('/grupos/g1:runQuery')) {
    return ok([{ document: { fields: { filas: lista([fila('ana')]) } } }, { document: { fields: { filas: lista([fila('sofi'), fila('ana')]) } } }, {}]);
  }
  return { ok: false, status: 404 };
}

const sesion = (uid, email) => ({ uid, email, emailVerificado: true });
const lider = sesion('lider', 'lider@x.com');
const telefono = (n) => `token-del-telefono-${n}`.padEnd(30, '0');
const registrar = (nombre, idioma = 'es', uid = nombre) =>
  registrarDispositivo(env, { sesion: sesion(uid, `${nombre}@x.com`), token: telefono(nombre), idioma, ahora: () => reloj });
const avisar = (cuerpo, quien = lider) =>
  avisarCronograma(env, { sesion: quien, cuerpo: { grupoId: 'g1', ...cuerpo }, tokenGoogle: async () => 'g', buscar, ahora: () => reloj });

beforeEach(async () => {
  env = { DB: crearD1(), FIREBASE_PROJECT_ID: 'p' };
  enviados = [];
  muertos = new Set();
  reloj = Date.parse('2026-12-16T12:00:00Z');
  filasDeFecha = ['ana', 'sofi'];
  await registrar('ana');
  await registrar('sofi', 'en-US');
  await registrar('marcos');
});

describe('avisos del cronograma', () => {
  test('un cambio avisa solo a quienes figuran en esa fecha', async () => {
    const r = await avisar({ tipo: 'cambio', reunionId: 'r1' });
    assert.deepEqual(r, { enviados: 2, sinApp: [] });
    assert.deepEqual(enviados.map((m) => m.notification.title).sort(), ['Hubo un cambio en el cronograma', 'The schedule changed']);
    assert.deepEqual(enviados[0].data, { tipo: 'cronograma', grupoId: 'g1', mes: '2027-01', reunionId: 'r1' });
  });

  test('"listo" avisa una vez a cada persona del mes, sin repetir', async () => {
    const r = await avisar({ tipo: 'listo', mes: '2027-01' });
    assert.equal(r.enviados, 2);
    assert.ok(enviados.some((m) => m.notification.title === 'El cronograma de enero está listo'));
  });

  test('dice quiénes no tienen la app y no se avisa a sí mismo', async () => {
    filasDeFecha = ['ana', 'yo', 'nadie'];
    const r = await avisar({ tipo: 'cambio', reunionId: 'r1' });
    assert.deepEqual(r, { enviados: 1, sinApp: ['nadie'] });
  });

  test('solo avisa quien edita', async () => {
    await assert.rejects(avisar({ tipo: 'cambio', reunionId: 'r1' }, sesion('otro', 'ana@x.com')), { estado: 403 });
    assert.equal(enviados.length, 0);
    await avisar({ tipo: 'cambio', reunionId: 'r1' }, sesion('e', 'editora@x.com'));
    assert.equal(enviados.length, 2);
  });

  test('no repite el mismo aviso enseguida', async () => {
    await avisar({ tipo: 'listo', mes: '2027-01' });
    await assert.rejects(avisar({ tipo: 'listo', mes: '2027-01' }), { estado: 429 });
    reloj += 61 * 1000;
    await avisar({ tipo: 'listo', mes: '2027-01' });
  });

  test('rechaza pedidos mal armados', async () => {
    await assert.rejects(avisar({ tipo: 'listo', mes: '2027-13' }), { estado: 400 });
    await assert.rejects(avisar({ tipo: 'cambio', reunionId: '../x' }), { estado: 400 });
    await assert.rejects(avisar({ tipo: 'otro' }), { estado: 400 });
  });

  test('olvida los teléfonos que ya no existen y los de la cuenta', async () => {
    muertos.add(telefono('ana'));
    assert.equal((await avisar({ tipo: 'cambio', reunionId: 'r1' })).enviados, 1);
    const tokens = () => env.DB.sql.prepare('SELECT uid FROM dispositivos ORDER BY uid').all().map((f) => f.uid);
    assert.deepEqual(tokens(), ['marcos', 'sofi']);
    await olvidarDispositivo(env, { sesion: sesion('sofi', 'sofi@x.com') });
    assert.deepEqual(tokens(), ['marcos']);
  });

  test('un teléfono que cambia de cuenta queda solo en la última', async () => {
    await registrarDispositivo(env, { sesion: sesion('nuevo', 'nuevo@x.com'), token: telefono('ana'), idioma: 'es' });
    const f = env.DB.sql.prepare('SELECT uid FROM dispositivos WHERE token = ?').all(telefono('ana'));
    assert.deepEqual(f.map((x) => x.uid), ['nuevo']);
  });

  test('textos, participantes y tope de envíos', () => {
    assert.equal(textoDeAviso('listo', 'fr', '2027-04'), 'Le planning d’avril est prêt');
    assert.equal(textoDeAviso('listo', 'de', '2027-01'), 'The January schedule is ready');
    assert.equal(participantes({ columnas: [] }, [{ filas: [{ v: { col: 'a' } }] }]).size, 0);
    assert.ok(MAXIMO_ENVIOS <= 45);
  });
});
