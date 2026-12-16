// Cobro de la versión Pro contra un Google y un Firestore de mentira.
import assert from 'node:assert/strict';
import { DatabaseSync } from 'node:sqlite';
import { beforeEach, describe, test } from 'node:test';
import { COMPRAS_POR_PASADA, huellaTexto, leerSuscripcion, revisarCompras, verificarCompra } from '../src/compras.js';

const AHORA = Date.parse('2026-12-15T12:00:00Z');
const DIA = 24 * 60 * 60 * 1000;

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

let env;
let google; // tokenCompra -> suscripción
let perfiles; // uid -> esPro
let confirmadas;
let reloj;

const suscripcion = async (uid, { estado = 'SUBSCRIPTION_STATE_ACTIVE', dias = 30, producto = 'pro', sinConfirmar = true, cuenta } = {}) => ({
  subscriptionState: estado,
  acknowledgementState: sinConfirmar ? 'ACKNOWLEDGEMENT_STATE_PENDING' : 'ACKNOWLEDGEMENT_STATE_ACKNOWLEDGED',
  externalAccountIdentifiers: { obfuscatedExternalAccountId: cuenta ?? (await huellaTexto(uid)) },
  lineItems: [{ productId: producto, expiryTime: new Date(reloj + dias * DIA).toISOString() }],
});

async function buscar(url, opciones = {}) {
  assert.equal(opciones.headers.Authorization, 'Bearer g');
  const u = new URL(url);
  if (u.pathname.includes('/subscriptionsv2/tokens/')) {
    const s = google.get(decodeURIComponent(u.pathname.split('/tokens/')[1]));
    return s ? { ok: true, status: 200, json: async () => s } : { ok: false, status: 404 };
  }
  if (u.pathname.endsWith(':acknowledge')) {
    confirmadas.push(u.pathname);
    return { ok: true, status: 200 };
  }
  const uid = u.pathname.split('/usuarios/')[1];
  if (opciones.method === 'PATCH') {
    assert.equal(u.searchParams.get('updateMask.fieldPaths'), 'esPro'); // no pisa el resto del perfil
    perfiles.set(uid, JSON.parse(opciones.body).fields.esPro.booleanValue);
    return { ok: true, status: 200 };
  }
  return { ok: true, status: 200, json: async () => ({ fields: { esPro: { booleanValue: perfiles.get(uid) ?? false } } }) };
}

const verificar = (uid, tokenCompra) => verificarCompra(env, { uid, tokenCompra, tokenGoogle: 'g', buscar, ahora: () => reloj });
const revisar = () => revisarCompras(env, { tokenGoogle: async () => 'g', buscar, ahora: () => reloj });

beforeEach(() => {
  env = { DB: crearD1(), FIREBASE_PROJECT_ID: 'p' };
  google = new Map();
  perfiles = new Map();
  confirmadas = [];
  reloj = AHORA;
});

describe('verificar una compra', () => {
  test('una suscripción al día da Pro y se confirma a Google', async () => {
    google.set('t1', await suscripcion('u1'));
    const r = await verificar('u1', 't1');
    assert.equal(r.pro, true);
    assert.equal(perfiles.get('u1'), true);
    assert.equal(confirmadas.length, 1);
  });

  test('cancelada sigue dando Pro hasta que vence; vencida, en pausa o de otro producto no', async () => {
    const s = (estado, extra) => ({ subscriptionState: estado, lineItems: [{ productId: 'pro', expiryTime: new Date(AHORA + DIA).toISOString() }], ...extra });
    assert.equal(leerSuscripcion(s('SUBSCRIPTION_STATE_CANCELED'), AHORA).activa, true);
    assert.equal(leerSuscripcion(s('SUBSCRIPTION_STATE_IN_GRACE_PERIOD'), AHORA).activa, true);
    assert.equal(leerSuscripcion(s('SUBSCRIPTION_STATE_ON_HOLD'), AHORA).activa, false);
    assert.equal(leerSuscripcion(s('SUBSCRIPTION_STATE_ACTIVE'), AHORA + 2 * DIA).activa, false);
    google.set('t9', await suscripcion('u1', { producto: 'otra' }));
    await assert.rejects(verificar('u1', 't9'), /desconocida/);
    await assert.rejects(verificar('u1', 'inventado'), /desconocida/);
    assert.equal(perfiles.size, 0);
  });

  test('la compra de otra persona no sirve', async () => {
    google.set('t1', await suscripcion('u1'));
    await assert.rejects(verificar('u2', 't1'), /otra cuenta/);
    // Tampoco si Google no dice de quién es y ya la usó otra cuenta.
    google.set('t2', await suscripcion('u1', { cuenta: '' }));
    await verificar('u1', 't2');
    await assert.rejects(verificar('u2', 't2'), /otra cuenta/);
    assert.equal(perfiles.has('u2'), false);
  });

  test('un pago pendiente todavía no da Pro', async () => {
    google.set('t1', await suscripcion('u1', { estado: 'SUBSCRIPTION_STATE_PENDING' }));
    assert.deepEqual(await verificar('u1', 't1'), { pro: false, pendiente: true });
    assert.equal(perfiles.size, 0);
  });
});

describe('revisión periódica', () => {
  test('quita Pro cuando vence', async () => {
    google.set('t1', await suscripcion('u1', { dias: 10 }));
    await verificar('u1', 't1');
    reloj += 11 * DIA;
    google.set('t1', { ...google.get('t1'), subscriptionState: 'SUBSCRIPTION_STATE_EXPIRED' });
    const r = await revisar();
    assert.equal(r.vencidas, 1);
    assert.equal(perfiles.get('u1'), false);
    assert.equal((await revisar()).revisadas, 0); // no vuelve a preguntar por una vencida
  });

  test('si se renovó, sigue Pro', async () => {
    google.set('t1', await suscripcion('u1', { dias: 1 }));
    await verificar('u1', 't1');
    reloj += 2 * DIA;
    google.set('t1', await suscripcion('u1', { dias: 30 }));
    assert.equal((await revisar()).vencidas, 0);
    assert.equal(perfiles.get('u1'), true);
  });

  test('a quien tenía Pro regalado no se le quita', async () => {
    perfiles.set('u1', true);
    google.set('t1', await suscripcion('u1', { dias: 1 }));
    await verificar('u1', 't1');
    reloj += 2 * DIA;
    google.delete('t1');
    assert.equal((await revisar()).vencidas, 1);
    assert.equal(perfiles.get('u1'), true);
  });

  test('revisa de a pocas por pasada', async () => {
    for (let i = 0; i < COMPRAS_POR_PASADA + 3; i++) {
      google.set(`t${i}`, await suscripcion(`u${i}`));
      await verificar(`u${i}`, `t${i}`);
    }
    reloj += 2 * DIA;
    assert.equal((await revisar()).revisadas, COMPRAS_POR_PASADA);
    assert.equal((await revisar()).revisadas, 3);
  });
});
