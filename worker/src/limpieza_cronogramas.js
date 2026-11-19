// Limpieza de las fechas viejas del Cronograma de grupos. Una fecha (reunión)
// se borra sola cuando su día pasó hace MESES_VIDA_FECHA meses o más; el grupo,
// sus integrantes y sus columnas se quedan. Se borra también el documento de
// columnas privadas de cada fecha (subcolección "privado"), que no desaparece
// solo al borrar la fecha. Corre desde el cron del Worker (ver wrangler.toml),
// el día 1 de cada mes; con BORRAR_FECHAS distinto de "true" solo lista.
//
// Cuesta pocas lecturas de Firestore: una consulta por grupo (las fechas vencidas
// de ese grupo), no un recorrido de todos los documentos. Se hace desde el Worker
// y no con la política de vencimiento (TTL) de Firestore porque esa exige el plan
// de pago (Blaze).

export const MESES_VIDA_FECHA = 4;

const base = (proyecto) => `https://firestore.googleapis.com/v1/projects/${proyecto}/databases/(default)/documents`;
const FECHA = /^\d{4}-\d{2}-\d{2}$/;

async function pedir(buscar, token, url, cuerpo) {
  const r = await buscar(url, {
    method: cuerpo ? 'POST' : 'GET',
    headers: { Authorization: `Bearer ${token}`, 'Content-Type': 'application/json' },
    ...(cuerpo ? { body: JSON.stringify(cuerpo) } : {}),
  });
  if (!r.ok) throw new Error(`firestore ${r.status}`);
  return r.json();
}

/**
 * El último día que se conserva: hoy menos [meses] meses, como 'AAAA-MM-DD'
 * (UTC). Las fechas anteriores a esta están vencidas. Si el día no existe en ese
 * mes (31 de julio menos 5 meses), queda en el último día del mes.
 */
export function limiteDeFecha(ahoraMs, meses = MESES_VIDA_FECHA) {
  const d = new Date(ahoraMs);
  const total = d.getUTCFullYear() * 12 + d.getUTCMonth() - meses;
  const anio = Math.floor(total / 12);
  const mes = ((total % 12) + 12) % 12;
  const ultimo = new Date(Date.UTC(anio, mes + 1, 0)).getUTCDate();
  const dia = Math.min(d.getUTCDate(), ultimo);
  const dos = (n) => String(n).padStart(2, '0');
  return `${String(anio).padStart(4, '0')}-${dos(mes + 1)}-${dos(dia)}`;
}

/** Ids de todos los grupos. */
export async function listarGrupos(proyecto, token, buscar = fetch) {
  const ids = [];
  let pagina = '';
  do {
    const j = await pedir(
      buscar,
      token,
      `${base(proyecto)}/grupos?pageSize=300&mask.fieldPaths=nombre${pagina ? `&pageToken=${encodeURIComponent(pagina)}` : ''}`,
    );
    for (const d of j.documents ?? []) ids.push(d.name.split('/').pop());
    pagina = j.nextPageToken ?? '';
  } while (pagina);
  return ids;
}

/**
 * Las fechas de un grupo que ya vencieron (día anterior a [limite]), hasta [tope].
 * Devuelve [{ nombre (ruta completa del documento), fecha }]. Lo que no tenga
 * una fecha 'AAAA-MM-DD' válida no se toca.
 */
export async function fechasVencidas(proyecto, token, grupo, limite, buscar = fetch, tope = 300) {
  const r = await pedir(buscar, token, `${base(proyecto)}/grupos/${encodeURIComponent(grupo)}:runQuery`, {
    structuredQuery: {
      from: [{ collectionId: 'reuniones' }],
      where: { fieldFilter: { field: { fieldPath: 'fecha' }, op: 'LESS_THAN', value: { stringValue: limite } } },
      limit: tope,
    },
  });
  const salida = [];
  for (const x of r) {
    const d = x.document;
    if (!d) continue;
    const fecha = d.fields?.fecha?.stringValue;
    if (typeof fecha === 'string' && FECHA.test(fecha) && fecha < limite) salida.push({ nombre: d.name, fecha });
  }
  return salida;
}

/** Borra una fecha y su documento de columnas privadas. Devuelve cuántos documentos. */
export async function borrarFecha(proyecto, token, nombre, buscar = fetch) {
  const privados = [];
  for (;;) {
    const j = await pedir(buscar, token, `https://firestore.googleapis.com/v1/${nombre}/privado?pageSize=100&mask.fieldPaths=x`);
    const docs = j.documents ?? [];
    for (const d of docs) privados.push(d.name);
    if (docs.length < 100) break;
  }
  const todos = [...privados, nombre];
  for (let i = 0; i < todos.length; i += 200) {
    await pedir(buscar, token, `${base(proyecto)}:batchWrite`, {
      writes: todos.slice(i, i + 200).map((n) => ({ delete: n })),
    });
  }
  return todos.length;
}
