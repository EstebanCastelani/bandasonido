// Cobro de la versión Pro (suscripción de Google Play).
//
// La app manda el comprobante (purchaseToken) y el servidor lo verifica contra
// Google: nunca se confía en lo que diga el teléfono. Si está al día, pone
// esPro=true en usuarios/{uid} con la cuenta de servicio (la persona no puede
// escribir ese campo: lo prohíben las reglas). El cron vuelve a preguntar y lo
// quita cuando la suscripción vence, solo si lo había puesto una compra.
//
// Apagado mientras COBRO_ACTIVO no sea "true" (ver docs/cobro.md).

export const PAQUETE = 'com.soundcheckpro.app';
export const PRODUCTO_PRO = 'pro';
export const ALCANCES_COBRO = 'https://www.googleapis.com/auth/androidpublisher https://www.googleapis.com/auth/datastore';

const API = `https://androidpublisher.googleapis.com/androidpublisher/v3/applications/${PAQUETE}/purchases`;

/** Estados en los que la suscripción todavía da acceso (cancelada = sigue hasta vencer). */
const CON_ACCESO = new Set([
  'SUBSCRIPTION_STATE_ACTIVE',
  'SUBSCRIPTION_STATE_IN_GRACE_PERIOD',
  'SUBSCRIPTION_STATE_CANCELED',
]);

export class ErrorDeCompra extends Error {
  constructor(estado, mensaje) {
    super(mensaje);
    this.estado = estado;
  }
}

const hex = (bytes) => [...new Uint8Array(bytes)].map((b) => b.toString(16).padStart(2, '0')).join('');
export const huellaTexto = async (t) => hex(await crypto.subtle.digest('SHA-256', new TextEncoder().encode(t)));

/** Qué dice Google de una suscripción: si da acceso, hasta cuándo y de quién es. */
export function leerSuscripcion(s, ahoraMs) {
  const linea = (s.lineItems ?? []).find((l) => l.productId === PRODUCTO_PRO);
  const vence = linea?.expiryTime ? Date.parse(linea.expiryTime) : 0;
  return {
    esNuestra: !!linea,
    activa: !!linea && CON_ACCESO.has(s.subscriptionState) && vence > ahoraMs,
    pendiente: s.subscriptionState === 'SUBSCRIPTION_STATE_PENDING',
    vence,
    cuenta: s.externalAccountIdentifiers?.obfuscatedExternalAccountId ?? '',
    sinConfirmar: s.acknowledgementState === 'ACKNOWLEDGEMENT_STATE_PENDING',
  };
}

async function consultar(tokenCompra, tokenGoogle, buscar) {
  const r = await buscar(`${API}/subscriptionsv2/tokens/${encodeURIComponent(tokenCompra)}`, {
    headers: { Authorization: `Bearer ${tokenGoogle}` },
  });
  if (r.status === 400 || r.status === 404 || r.status === 410) throw new ErrorDeCompra(404, 'compra desconocida');
  if (!r.ok) throw new Error(`google play ${r.status}`);
  return r.json();
}

const documento = (proyecto, uid) =>
  `https://firestore.googleapis.com/v1/projects/${proyecto}/databases/(default)/documents/usuarios/${encodeURIComponent(uid)}`;

async function leerEsPro(proyecto, uid, tokenGoogle, buscar) {
  const r = await buscar(documento(proyecto, uid), { headers: { Authorization: `Bearer ${tokenGoogle}` } });
  if (r.status === 404) return false;
  if (!r.ok) throw new Error(`firestore ${r.status}`);
  return (await r.json())?.fields?.esPro?.booleanValue === true;
}

async function escribirEsPro(proyecto, uid, valor, tokenGoogle, buscar) {
  const r = await buscar(`${documento(proyecto, uid)}?updateMask.fieldPaths=esPro`, {
    method: 'PATCH',
    headers: { Authorization: `Bearer ${tokenGoogle}`, 'Content-Type': 'application/json' },
    body: JSON.stringify({ fields: { esPro: { booleanValue: valor } } }),
  });
  if (!r.ok) throw new Error(`firestore escribir ${r.status}`);
}

export async function crearTabla(db) {
  await db
    .prepare(
      'CREATE TABLE IF NOT EXISTS compras (huella TEXT PRIMARY KEY, token TEXT NOT NULL, uid TEXT NOT NULL, ' +
        'vence INTEGER NOT NULL, activa INTEGER NOT NULL, ya_era_pro INTEGER NOT NULL, revisada INTEGER NOT NULL)',
    )
    .bind()
    .run();
}

/**
 * Verifica una compra que presenta [uid] y, si está al día, le da Pro.
 * Devuelve { pro, vence } o { pro:false, pendiente:true }.
 */
export async function verificarCompra(env, { uid, tokenCompra, tokenGoogle, buscar = fetch, ahora = Date.now }) {
  const s = leerSuscripcion(await consultar(tokenCompra, tokenGoogle, buscar), ahora());
  if (!s.esNuestra) throw new ErrorDeCompra(404, 'compra desconocida');
  // La app marca cada compra con la huella de la cuenta que la hizo.
  if (s.cuenta && s.cuenta !== (await huellaTexto(uid))) throw new ErrorDeCompra(403, 'la compra es de otra cuenta');
  await crearTabla(env.DB);
  const huella = await huellaTexto(tokenCompra);
  const previa = await env.DB.prepare('SELECT uid, ya_era_pro FROM compras WHERE huella = ?').bind(huella).first();
  if (previa && previa.uid !== uid) throw new ErrorDeCompra(403, 'la compra es de otra cuenta');
  if (s.pendiente) return { pro: false, pendiente: true };
  if (!s.activa) return { pro: false, vence: s.vence };

  // Si ya era Pro antes de comprar (regalado a mano), al vencer no se le quita.
  let yaEraPro = previa?.ya_era_pro;
  if (yaEraPro === undefined || yaEraPro === null) {
    const otra = await env.DB.prepare('SELECT ya_era_pro FROM compras WHERE uid = ? LIMIT 1').bind(uid).first();
    yaEraPro = otra ? otra.ya_era_pro : (await leerEsPro(env.FIREBASE_PROJECT_ID, uid, tokenGoogle, buscar)) ? 1 : 0;
  }
  await escribirEsPro(env.FIREBASE_PROJECT_ID, uid, true, tokenGoogle, buscar);
  await env.DB.prepare('INSERT OR REPLACE INTO compras (huella, token, uid, vence, activa, ya_era_pro, revisada) VALUES (?, ?, ?, ?, 1, ?, ?)')
    .bind(huella, tokenCompra, uid, s.vence, yaEraPro, ahora())
    .run();
  // Google devuelve el dinero si la compra no se confirma dentro de los 3 días.
  if (s.sinConfirmar) {
    const r = await buscar(`${API}/subscriptions/${PRODUCTO_PRO}/tokens/${encodeURIComponent(tokenCompra)}:acknowledge`, {
      method: 'POST',
      headers: { Authorization: `Bearer ${tokenGoogle}`, 'Content-Type': 'application/json' },
      body: '{}',
    });
    if (!r.ok) console.error(`confirmar compra: ${r.status}`);
  }
  return { pro: true, vence: s.vence };
}

/** Cuántas compras revisa cada pasada del cron (cada una son pocas llamadas). */
export const COMPRAS_POR_PASADA = 8;
const UN_DIA = 24 * 60 * 60 * 1000;

/**
 * Vuelve a preguntar por las suscripciones activas que están por vencer o que no
 * se miran hace un día; quita Pro a quien ya no tiene ninguna al día.
 */
export async function revisarCompras(env, { tokenGoogle, buscar = fetch, ahora = Date.now }) {
  await crearTabla(env.DB);
  const { results } = await env.DB.prepare(
    'SELECT huella, token, uid, ya_era_pro FROM compras WHERE activa = 1 AND (vence <= ? OR revisada <= ?) ORDER BY revisada LIMIT ?',
  )
    .bind(ahora(), ahora() - UN_DIA, COMPRAS_POR_PASADA)
    .all();
  const resultado = { revisadas: 0, vencidas: 0, errores: 0 };
  if (!results?.length) return resultado;
  const token = await tokenGoogle();
  for (const c of results) {
    try {
      let s;
      try {
        s = leerSuscripcion(await consultar(c.token, token, buscar), ahora());
      } catch (e) {
        if (!(e instanceof ErrorDeCompra)) throw e;
        s = { activa: false, vence: 0 };
      }
      resultado.revisadas++;
      await env.DB.prepare('UPDATE compras SET vence = ?, activa = ?, revisada = ? WHERE huella = ?')
        .bind(s.vence, s.activa ? 1 : 0, ahora(), c.huella)
        .run();
      if (s.activa) continue;
      resultado.vencidas++;
      const otra = await env.DB.prepare('SELECT 1 AS x FROM compras WHERE uid = ? AND activa = 1 LIMIT 1').bind(c.uid).first();
      if (!otra && !c.ya_era_pro) await escribirEsPro(env.FIREBASE_PROJECT_ID, c.uid, false, token, buscar);
    } catch (e) {
      resultado.errores++;
      console.error(`revisar compra: ${e.message}`);
    }
  }
  return resultado;
}
