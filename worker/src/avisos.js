// Avisos del Cronograma en el celular (Firebase Cloud Messaging).
//
// La app registra el teléfono de cada cuenta (D1, tabla dispositivos). Quien
// edita un cronograma pide "avisar": el servidor comprueba que puede editarlo,
// busca quiénes figuran y les manda un texto fijo. El contenido no lo escribe
// nadie: así no se puede usar para mandar mensajes a otras personas.
//
//   avisar "listo"  → a todos los que figuran en alguna fecha del mes
//   avisar "cambio" → solo a quienes figuran en esa fecha

export const ALCANCES_AVISOS =
  'https://www.googleapis.com/auth/firebase.messaging https://www.googleapis.com/auth/datastore';

/** Envíos por pedido: el plan gratis permite 50 llamadas externas. */
export const MAXIMO_ENVIOS = 40;
const DISPOSITIVOS_POR_CUENTA = 5;
const PAUSA_MS = 60 * 1000;

export class ErrorDeAviso extends Error {
  constructor(estado, mensaje) {
    super(mensaje);
    this.estado = estado;
  }
}

const IDIOMAS = ['es', 'en', 'pt', 'it', 'fr'];
const normalizarIdioma = (i) => {
  const corto = String(i ?? '').slice(0, 2).toLowerCase();
  return IDIOMAS.includes(corto) ? corto : 'en';
};

/** El texto del aviso, en el idioma del teléfono. [mes] es 'AAAA-MM'. */
export function textoDeAviso(tipo, idioma, mes) {
  const i = normalizarIdioma(idioma);
  if (tipo === 'cambio') {
    return {
      es: 'Hubo un cambio en el cronograma',
      en: 'The schedule changed',
      pt: 'A escala mudou',
      it: 'Il calendario è cambiato',
      fr: 'Le planning a changé',
    }[i];
  }
  const nombre = new Intl.DateTimeFormat(i, { month: 'long', timeZone: 'UTC' }).format(new Date(`${mes}-15T00:00:00Z`));
  return {
    es: `El cronograma de ${nombre} está listo`,
    en: `The ${nombre} schedule is ready`,
    pt: `A escala de ${nombre} está pronta`,
    it: `Il calendario di ${nombre} è pronto`,
    fr: `Le planning ${/^[aoâ]/i.test(nombre) ? 'd’' : 'de '}${nombre} est prêt`,
  }[i];
}

export async function crearTablas(db) {
  await db
    .prepare(
      'CREATE TABLE IF NOT EXISTS dispositivos (token TEXT PRIMARY KEY, uid TEXT NOT NULL, correo TEXT NOT NULL, ' +
        'idioma TEXT NOT NULL, actualizado INTEGER NOT NULL)',
    )
    .bind()
    .run();
  await db.prepare('CREATE TABLE IF NOT EXISTS avisos_enviados (clave TEXT PRIMARY KEY, cuando INTEGER NOT NULL)').bind().run();
}

const tokenValido = (t) => typeof t === 'string' && t.length >= 20 && t.length <= 4096 && !/\s/.test(t);

export async function registrarDispositivo(env, { sesion, token, idioma, ahora = Date.now }) {
  if (!tokenValido(token)) throw new ErrorDeAviso(400, 'falta el dispositivo');
  if (!sesion.email) throw new ErrorDeAviso(403, 'hace falta un correo');
  await crearTablas(env.DB);
  // Si el teléfono cambia de cuenta, queda solo a nombre de la última.
  await env.DB.prepare('INSERT OR REPLACE INTO dispositivos (token, uid, correo, idioma, actualizado) VALUES (?, ?, ?, ?, ?)')
    .bind(token, sesion.uid, sesion.email.trim().toLowerCase(), normalizarIdioma(idioma), ahora())
    .run();
  await env.DB.prepare(
    'DELETE FROM dispositivos WHERE uid = ? AND token NOT IN ' +
      '(SELECT token FROM dispositivos WHERE uid = ? ORDER BY actualizado DESC LIMIT ?)',
  )
    .bind(sesion.uid, sesion.uid, DISPOSITIVOS_POR_CUENTA)
    .run();
  return { ok: true };
}

/** Quita un teléfono (al cerrar sesión) o todos los de la cuenta (al eliminarla). */
export async function olvidarDispositivo(env, { sesion, token }) {
  await crearTablas(env.DB);
  if (token) {
    await env.DB.prepare('DELETE FROM dispositivos WHERE uid = ? AND token = ?').bind(sesion.uid, String(token)).run();
  } else {
    await env.DB.prepare('DELETE FROM dispositivos WHERE uid = ?').bind(sesion.uid).run();
  }
  return { ok: true };
}

/** Un valor de la API REST de Firestore, a JavaScript. */
function valor(v) {
  if (!v) return undefined;
  if ('stringValue' in v) return v.stringValue;
  if ('booleanValue' in v) return v.booleanValue;
  if ('arrayValue' in v) return (v.arrayValue.values ?? []).map(valor);
  if ('mapValue' in v) return campos(v.mapValue);
  if ('integerValue' in v) return Number(v.integerValue);
  return undefined;
}
const campos = (d) => Object.fromEntries(Object.entries(d?.fields ?? {}).map(([k, v]) => [k, valor(v)]));

const base = (proyecto) => `https://firestore.googleapis.com/v1/projects/${proyecto}/databases/(default)/documents`;

/** Los ids de integrante que figuran en esas reuniones. */
export function participantes(grupo, reuniones) {
  const columna = (grupo.columnas ?? []).find((c) => c?.tipo === 'persona')?.id;
  const ids = new Set();
  if (!columna) return ids;
  for (const r of reuniones) {
    for (const f of r.filas ?? []) {
      const id = f?.v?.[columna];
      if (typeof id === 'string' && id) ids.add(id);
    }
  }
  return ids;
}

async function reunionesDelAviso(url, cabeceras, { tipo, mes, reunionId }, buscar) {
  if (tipo === 'cambio') {
    const r = await buscar(`${url}/reuniones/${reunionId}`, { headers: cabeceras });
    if (r.status === 404) throw new ErrorDeAviso(404, 'fecha desconocida');
    if (!r.ok) throw new Error(`firestore ${r.status}`);
    return [campos(await r.json())];
  }
  const filtro = (op, v) => ({ fieldFilter: { field: { fieldPath: 'fecha' }, op, value: { stringValue: v } } });
  const r = await buscar(`${url}:runQuery`, {
    method: 'POST',
    headers: { ...cabeceras, 'Content-Type': 'application/json' },
    body: JSON.stringify({
      structuredQuery: {
        from: [{ collectionId: 'reuniones' }],
        where: {
          compositeFilter: {
            op: 'AND',
            filters: [filtro('GREATER_THAN_OR_EQUAL', `${mes}-01`), filtro('LESS_THAN_OR_EQUAL', `${mes}-31`)],
          },
        },
        limit: 62,
      },
    }),
  });
  if (!r.ok) throw new Error(`firestore ${r.status}`);
  return (await r.json()).filter((x) => x.document).map((x) => campos(x.document));
}

const ID = /^[A-Za-z0-9_-]{1,64}$/;

/**
 * Manda el aviso. Devuelve { enviados, sinApp } (sinApp: ids de integrante a
 * quienes no les pudo llegar, para que quien edita les avise por otro lado).
 */
export async function avisarCronograma(env, { sesion, cuerpo, tokenGoogle, buscar = fetch, ahora = Date.now }) {
  const { grupoId, tipo, mes, reunionId } = cuerpo ?? {};
  if (!ID.test(grupoId ?? '') || (tipo !== 'listo' && tipo !== 'cambio')) throw new ErrorDeAviso(400, 'pedido no válido');
  if (tipo === 'listo' && !/^\d{4}-(0[1-9]|1[0-2])$/.test(mes ?? '')) throw new ErrorDeAviso(400, 'mes no válido');
  if (tipo === 'cambio' && !ID.test(reunionId ?? '')) throw new ErrorDeAviso(400, 'fecha no válida');

  const token = await tokenGoogle();
  const cabeceras = { Authorization: `Bearer ${token}` };
  const url = `${base(env.FIREBASE_PROJECT_ID)}/grupos/${grupoId}`;

  const g = await buscar(url, { headers: cabeceras });
  if (g.status === 404) throw new ErrorDeAviso(404, 'cronograma desconocido');
  if (!g.ok) throw new Error(`firestore ${g.status}`);
  const grupo = campos(await g.json());
  const correo = (sesion.email ?? '').trim().toLowerCase();
  if (grupo.duenoUid !== sesion.uid && !(correo && (grupo.editores ?? []).includes(correo))) {
    throw new ErrorDeAviso(403, 'solo quien edita puede avisar');
  }

  await crearTablas(env.DB);
  const clave = `${grupoId}:${tipo}:${tipo === 'listo' ? mes : reunionId}`;
  const previo = await env.DB.prepare('SELECT cuando FROM avisos_enviados WHERE clave = ?').bind(clave).first();
  if (previo && ahora() - previo.cuando < PAUSA_MS) throw new ErrorDeAviso(429, 'ya se avisó recién');

  const reuniones = await reunionesDelAviso(url, cabeceras, { tipo, mes, reunionId }, buscar);
  const ids = participantes(grupo, reuniones);
  // El mes que se abre al tocar el aviso.
  const mesDelAviso = tipo === 'listo' ? mes : String(reuniones[0]?.fecha ?? '').slice(0, 7);
  const correos = new Map();
  if (ids.size > 0) {
    const r = await buscar(`${url}/correos?pageSize=300`, { headers: cabeceras });
    if (!r.ok) throw new Error(`firestore ${r.status}`);
    for (const d of (await r.json()).documents ?? []) {
      const id = d.name.split('/').pop();
      const email = campos(d).email;
      if (ids.has(id) && email) correos.set(id, email);
    }
  }

  // A quien avisa no se le manda su propio aviso.
  const destinos = [];
  const sinApp = [];
  for (const id of ids) {
    const email = correos.get(id);
    if (email && email === correo) continue;
    const filas = email
      ? (await env.DB.prepare('SELECT token, idioma FROM dispositivos WHERE correo = ?').bind(email).all()).results
      : [];
    if (filas?.length) destinos.push(...filas);
    else sinApp.push(id);
  }

  await env.DB.prepare('INSERT OR REPLACE INTO avisos_enviados (clave, cuando) VALUES (?, ?)').bind(clave, ahora()).run();

  let enviados = 0;
  for (const d of destinos.slice(0, MAXIMO_ENVIOS)) {
    const r = await buscar(`https://fcm.googleapis.com/v1/projects/${env.FIREBASE_PROJECT_ID}/messages:send`, {
      method: 'POST',
      headers: { ...cabeceras, 'Content-Type': 'application/json' },
      body: JSON.stringify({
        message: {
          token: d.token,
          notification: { title: textoDeAviso(tipo, d.idioma, mes) },
          // Con la fecha que cambió, la app la resalta al tocar el aviso.
          data: { tipo: 'cronograma', grupoId, mes: mesDelAviso, ...(tipo === 'cambio' ? { reunionId } : {}) },
          android: { priority: 'HIGH', notification: { tag: clave } },
        },
      }),
    });
    if (r.ok) {
      enviados++;
    } else if (r.status === 404) {
      // El teléfono ya no existe (app desinstalada): se olvida.
      await env.DB.prepare('DELETE FROM dispositivos WHERE token = ?').bind(d.token).run();
    } else {
      console.error(`aviso: ${r.status}`);
    }
  }
  return { enviados, sinApp };
}
