// Las limpiezas por tandas: ninguna ejecución pasa el límite del plan gratis,
// lo que falta sigue en la próxima y los errores se ven.
import assert from 'node:assert/strict';
import { generateKeyPairSync } from 'node:crypto';
import { readFileSync } from 'node:fs';
import { DatabaseSync } from 'node:sqlite';
import { describe, test } from 'node:test';

import worker from '../src/index.js';
import { CONSULTAS_D1_INVITADOS, limpiarInvitados } from '../src/limpieza.js';
import { borrarSala, ultimaActividad } from '../src/limpieza_salas.js';
import { PRESUPUESTO_SUBPETICIONES, SinPresupuesto, conPresupuesto, correrTarea, periodoDe } from '../src/tareas.js';

const DIA = 24 * 60 * 60 * 1000;
const AHORA = Date.UTC(2026, 11, 2, 12, 0, 0);
const iso = (dias) => new Date(AHORA - dias * DIA).toISOString();
const P = 'p';

const { privateKey } = generateKeyPairSync('rsa', { modulusLength: 2048 });
const SERVICIO = JSON.stringify({ client_email: 'x@y', private_key: privateKey.export({ type: 'pkcs8', format: 'pem' }) });

function d1() {
  const db = new DatabaseSync(':memory:');
  db.exec(readFileSync(new URL('../schema.sql', import.meta.url), 'utf8'));
  let consultas = 0;
  const prepare = (sql) => ({
    bind: (...a) => ({
      run: async () => (consultas++, db.prepare(sql).run(...a), {}),
      first: async () => (consultas++, db.prepare(sql).get(...a) ?? null),
      all: async () => (consultas++, { results: db.prepare(sql).all(...a) }),
    }),
  });
  return { db, prepare, consultas: () => consultas };
}

/** Google de mentira: salas, grupos y cuentas. Cuenta las llamadas. */
function google({ salas = {}, grupos = {}, cuentas = [], fallaToken = false, fallaSala = null } = {}) {
  const g = { salas, grupos, cuentas, llamadas: 0, listados: 0, borradas: [], fallaToken, fallaSala };
  const json = (c, estado = 200) => new Response(JSON.stringify(c), { status: estado });
  g.buscar = async (url, opciones = {}) => {
    g.llamadas++;
    const u = decodeURIComponent(String(url));
    const cuerpo = opciones.body && !u.includes('oauth2') ? JSON.parse(opciones.body) : null;
    if (u.includes('oauth2.googleapis.com')) return g.fallaToken ? json({}, 401) : json({ access_token: 't' });
    if (u.includes('accounts:batchGet')) return json({ users: g.cuentas });
    if (u.includes('accounts:batchDelete')) {
      g.borradas.push(...cuerpo.localIds);
      g.cuentas = g.cuentas.filter((c) => !cuerpo.localIds.includes(c.localId));
      return json({});
    }
    if (u.endsWith(':batchWrite')) {
      for (const w of cuerpo.writes) {
        const partes = w.delete.split('/documents/')[1].split('/');
        if (partes[0] === 'salas') {
          const sub = partes.slice(2, -1).join('/');
          g.salas[partes[1]][sub] = g.salas[partes[1]][sub].filter((d) => d.id !== partes.at(-1));
        } else {
          g.grupos[partes[1]] = g.grupos[partes[1]].filter((f) => f.id !== partes.at(-1));
        }
      }
      return json({});
    }
    if (u.includes('/documents/salas?')) {
      g.listados++;
      return json({ documents: Object.keys(g.salas).map((s) => ({ name: `projects/${P}/databases/(default)/documents/salas/${s}` })) });
    }
    if (u.includes('/documents/grupos?')) {
      g.listados++;
      return json({ documents: Object.keys(g.grupos).map((s) => ({ name: `projects/${P}/databases/(default)/documents/grupos/${s}` })) });
    }
    let m = /documents\/salas\/([^/]+):runQuery/.exec(u);
    if (m) {
      if (m[1] === g.fallaSala) return json({}, 500);
      const q = cuerpo.structuredQuery;
      const docs = g.salas[m[1]][q.from[0].collectionId] ?? [];
      return json(
        docs.slice(0, q.limit).map((d) => ({
          document: { name: d.id, updateTime: d.fecha, fields: { createdAt: { timestampValue: d.fecha }, actualizadoEn: { timestampValue: d.fecha }, ultimaConexion: { timestampValue: d.fecha } } },
        })),
      );
    }
    m = /documents\/grupos\/([^/]+):runQuery/.exec(u);
    if (m) {
      const limite = cuerpo.structuredQuery.where.fieldFilter.value.stringValue;
      return json(
        g.grupos[m[1]]
          .filter((f) => f.fecha < limite)
          .map((f) => ({ document: { name: `projects/${P}/databases/(default)/documents/grupos/${m[1]}/reuniones/${f.id}`, fields: { fecha: { stringValue: f.fecha } } } })),
      );
    }
    if (u.includes('/privado?')) return json({ documents: [] });
    m = /documents\/salas\/([^/?]+)\/([^?]+)\?pageSize=(\d+)/.exec(u);
    if (m) {
      const docs = (g.salas[m[1]][m[2]] ?? []).slice(0, g.pagina ?? Number(m[3]));
      return json({ documents: docs.map((d) => ({ name: `projects/${P}/databases/(default)/documents/salas/${m[1]}/${m[2]}/${d.id}` })) });
    }
    throw new Error(`url inesperada: ${u}`);
  };
  return g;
}

const sala = (dias, sub = 'pedidos', n = 1) => ({ [sub]: Array.from({ length: n }, (_, i) => ({ id: `d${i}`, fecha: iso(dias) })) });

function entorno(extra = {}) {
  const DB = d1();
  const objetos = new Set();
  return { FIREBASE_PROJECT_ID: P, GOOGLE_SERVICE_ACCOUNT: SERVICIO, DB, BUCKET: { delete: async (k) => objetos.delete(k) }, objetos, ...extra };
}

/** Deja hechas las tareas que no se están probando. */
async function solo(env, tarea, ahora = AHORA) {
  await correrTarea({ ...env, GOOGLE_SERVICE_ACCOUNT: SERVICIO }, { ahora: () => ahora, buscar: google().buscar }).catch(() => {});
  env.DB.db.exec('DELETE FROM tareas');
  for (const t of ['cronogramas', 'invitados', 'salas']) {
    if (t === tarea) continue;
    env.DB.db.prepare('INSERT INTO tareas VALUES (?, ?, 1, NULL, NULL, ?)').run(t, periodoDe(t, ahora), ahora);
  }
}

/** Corre el cron hasta que no quede nada; devuelve las llamadas de cada ejecución. */
async function hastaTerminar(env, g, tope = 500) {
  const porEjecucion = [];
  for (let i = 0; i < tope; i++) {
    const antes = g.llamadas;
    const r = await correrTarea(env, { ahora: () => AHORA, buscar: g.buscar });
    porEjecucion.push(g.llamadas - antes);
    if (r.nada) return porEjecucion;
  }
  throw new Error('no terminó');
}

describe('presupuesto', () => {
  test('no deja pasar del máximo', async () => {
    const f = conPresupuesto(async () => 'ok', 2);
    await f();
    await f();
    await assert.rejects(f(), SinPresupuesto);
    assert.equal(f.usadas(), 2);
  });

  test('queda por debajo del límite del plan gratis', () => {
    assert.ok(PRESUPUESTO_SUBPETICIONES < 50);
  });
});

describe('períodos', () => {
  test('los invitados se revisan los días 1, 11 y 21; el resto una vez por mes', () => {
    assert.equal(periodoDe('invitados', Date.UTC(2026, 11, 10)), '2026-12-1');
    assert.equal(periodoDe('invitados', Date.UTC(2026, 11, 11)), '2026-12-11');
    assert.equal(periodoDe('invitados', Date.UTC(2026, 11, 31)), '2026-12-21');
    assert.equal(periodoDe('salas', Date.UTC(2026, 11, 31)), '2026-12');
    assert.equal(periodoDe('cronogramas', Date.UTC(2027, 0, 1)), '2027-01');
  });
});

describe('salas por tandas', () => {
  test('recorre muchas salas sin pasar nunca el límite y lista una sola vez', async () => {
    const salas = {};
    for (let i = 0; i < 60; i++) salas[`SALA${String(i).padStart(4, '0')}`] = sala(i % 2 ? 300 : 5);
    const env = entorno({ BORRAR_SALAS: 'true' });
    await solo(env, 'salas');
    const g = google({ salas });
    const porEjecucion = await hastaTerminar(env, g);
    assert.ok(porEjecucion.every((n) => n <= PRESUPUESTO_SUBPETICIONES), String(porEjecucion));
    assert.ok(porEjecucion.length > 3);
    assert.equal(g.listados, 1);
    const quedan = Object.entries(g.salas).filter(([, s]) => s.pedidos.length > 0).length;
    assert.equal(quedan, 30, 'se borran las 30 viejas y quedan las 30 activas');
  });

  test('en modo "solo listar" no borra nada', async () => {
    const env = entorno({ BORRAR_SALAS: 'false' });
    await solo(env, 'salas');
    const g = google({ salas: { VIEJA001: sala(300) } });
    const r = await correrTarea(env, { ahora: () => AHORA, buscar: g.buscar });
    assert.equal(r.candidatas, 1);
    assert.equal(r.modo, 'solo listar');
    assert.equal(g.salas.VIEJA001.pedidos.length, 1);
  });

  test('una sala enorme se termina de borrar en varias ejecuciones', async () => {
    const env = entorno({ BORRAR_SALAS: 'true' });
    await solo(env, 'salas');
    const g = google({ salas: { ENORME01: { ...sala(300, 'pedidos', 90), 'escenario/principal/notas': [{ id: 'n1', fecha: iso(300) }] } } });
    g.pagina = 2; // páginas chicas: 45 llamadas no alcanzan para todo
    const porEjecucion = await hastaTerminar(env, g);
    assert.ok(porEjecucion.every((n) => n <= PRESUPUESTO_SUBPETICIONES));
    assert.ok(porEjecucion.length > 2);
    assert.deepEqual(g.salas.ENORME01.pedidos, []);
    assert.deepEqual(g.salas.ENORME01['escenario/principal/notas'], []);
  });

  test('una sala que falla no traba a las demás y la ejecución figura fallida', async () => {
    const env = entorno({ BORRAR_SALAS: 'true' });
    await solo(env, 'salas');
    const g = google({ salas: { AAAA0001: sala(300), BBBB0001: sala(300) }, fallaSala: 'AAAA0001' });
    await assert.rejects(correrTarea(env, { ahora: () => AHORA, buscar: g.buscar }), /1 elementos fallaron/);
    assert.deepEqual(g.salas.BBBB0001.pedidos, []);
    assert.equal(g.salas.AAAA0001.pedidos.length, 1);
    assert.deepEqual(await correrTarea(env, { ahora: () => AHORA, buscar: g.buscar }), { nada: true });
  });

  test('una sala en uso se descarta con una sola consulta', async () => {
    const g = google({ salas: { ACTIVA01: sala(2) } });
    assert.ok((await ultimaActividad(P, 't', 'ACTIVA01', g.buscar, AHORA - 180 * DIA)) > 0);
    assert.equal(g.llamadas, 1);
  });

  test('borrarSala borra primero las notas, que no cuentan como actividad', async () => {
    const g = google({ salas: { S0000001: { ...sala(300), 'escenario/principal/notas': [{ id: 'n1', fecha: iso(300) }] } } });
    const limitado = conPresupuesto(g.buscar, 3);
    await assert.rejects(borrarSala(P, 't', 'S0000001', limitado), SinPresupuesto);
    assert.deepEqual(g.salas.S0000001['escenario/principal/notas'], []);
    assert.equal(g.salas.S0000001.pedidos.length, 1, 'sigue habiendo con qué detectarla');
  });
});

describe('cronograma por tandas', () => {
  test('borra las fechas vencidas de muchos grupos en varias ejecuciones', async () => {
    const grupos = {};
    for (let i = 0; i < 40; i++) grupos[`g${String(i).padStart(2, '0')}`] = [{ id: 'vieja', fecha: '2026-01-10' }, { id: 'nueva', fecha: '2026-11-30' }];
    const env = entorno({ BORRAR_FECHAS: 'true' });
    await solo(env, 'cronogramas');
    const g = google({ grupos });
    const porEjecucion = await hastaTerminar(env, g);
    assert.ok(porEjecucion.every((n) => n <= PRESUPUESTO_SUBPETICIONES));
    assert.ok(porEjecucion.length > 2);
    assert.ok(Object.values(g.grupos).every((f) => f.length === 1 && f[0].id === 'nueva'));
  });
});

describe('turnos y errores', () => {
  test('cada ejecución avanza una sola tarea y las tres terminan', async () => {
    const env = entorno();
    const g = google({ salas: { ACTIVA01: sala(2) }, grupos: { g1: [] } });
    const hechas = [];
    for (let i = 0; i < 3; i++) hechas.push((await correrTarea(env, { ahora: () => AHORA, buscar: g.buscar })).tarea);
    assert.deepEqual(hechas.sort(), ['cronogramas', 'invitados', 'salas']);
    const antes = g.llamadas;
    assert.deepEqual(await correrTarea(env, { ahora: () => AHORA, buscar: g.buscar }), { nada: true });
    assert.equal(g.llamadas, antes, 'sin pendientes no llama a Google');
  });

  test('si falla el acceso, la ejecución falla y las otras tareas igual tienen turno', async () => {
    const env = entorno();
    const g = google({ fallaToken: true });
    const intentos = [];
    for (let i = 0; i < 3; i++) {
      await correrTarea(env, { ahora: () => AHORA + i, buscar: g.buscar }).catch((e) => intentos.push(e.message.split(':')[0]));
    }
    assert.equal(new Set(intentos).size, 3, String(intentos));
  });

  test('al empezar otro período se vuelve a hacer', async () => {
    const env = entorno();
    await solo(env, 'ninguna');
    const g = google();
    assert.deepEqual(await correrTarea(env, { ahora: () => AHORA, buscar: g.buscar }), { nada: true });
    const r = await correrTarea(env, { ahora: () => Date.UTC(2026, 11, 11, 8), buscar: g.buscar });
    assert.equal(r.tarea, 'invitados');
  });

  test('sin cuenta de servicio no hace nada', async () => {
    assert.ok((await correrTarea({ DB: d1() })).omitido);
  });

  test('el cron del Worker deja ver el error', async () => {
    let promesa;
    const env = entorno({ GOOGLE_SERVICE_ACCOUNT: 'no es json' });
    await worker.scheduled({ scheduledTime: AHORA }, env, { waitUntil: (p) => (promesa = p) });
    await assert.rejects(promesa);
  });
});

describe('invitados con archivos', () => {
  const vieja = (id) => ({ localId: id, createdAt: String(AHORA - 300 * DIA), lastLoginAt: String(AHORA - 200 * DIA) });

  test('los que no tienen archivos cuestan una sola consulta a D1', async () => {
    const env = entorno({ BORRAR_ANONIMOS: 'true' });
    const g = google({ cuentas: Array.from({ length: 200 }, (_, i) => vieja(`u${i}`)) });
    const r = await limpiarInvitados(env, { ahora: () => AHORA, buscar: g.buscar });
    assert.equal(r.borradas, 200);
    assert.equal(env.DB.consultas(), 1);
  });

  test('con muchos archivos no pasa el límite y termina después', async () => {
    const env = entorno({ BORRAR_ANONIMOS: 'true' });
    for (let i = 0; i < 25; i++) {
      env.DB.db.prepare('INSERT INTO blobs VALUES (?, 1, ?, 1)').run(`h${i}`, 'audio/mpeg');
      env.DB.db.prepare('INSERT INTO enlaces VALUES (?, ?, ?, 1, 1)').run('grande', `c${i}`, `h${i}`);
      env.objetos.add(`blob/h${i}`);
    }
    const g = google({ cuentas: [vieja('grande'), vieja('simple')] });
    const primera = await limpiarInvitados(env, { ahora: () => AHORA, buscar: g.buscar });
    assert.ok(env.DB.consultas() <= CONSULTAS_D1_INVITADOS);
    assert.equal(primera.pendientes, 1);
    assert.deepEqual(g.borradas, ['simple'], 'no se borra la cuenta hasta soltar todos sus archivos');
    for (let i = 0; i < 5 && g.cuentas.length; i++) await limpiarInvitados(env, { ahora: () => AHORA, buscar: g.buscar });
    assert.equal(g.cuentas.length, 0);
    assert.equal(env.objetos.size, 0);
  });
});
