// Copia de seguridad de Firestore (y de los datos de archivos de D1) a tu computadora.
// El plan gratis de Firebase no incluye copias: esto lee las colecciones por la API
// de Firestore y las guarda como archivos JSON de líneas. Ver docs/emergencias.md.
//
//   node scripts/respaldo.mjs                 lo importante (usuarios, grupos, accesos...)
//   node scripts/respaldo.mjs --todo          además todas las salas (pedidos, setlist...)
//   node scripts/respaldo.mjs --sin-d1        sin la base de archivos de Cloudflare
//
// Hace falta una clave de una cuenta de servicio de SOLO LECTURA (rol "Lector de
// Cloud Datastore"), guardada FUERA del repositorio:
//   $env:GOOGLE_APPLICATION_CREDENTIALS = "C:\ruta\clave-respaldo.json"
// El resultado lleva correos de personas: se guarda fuera del repositorio
// (por defecto en Documentos\respaldos-sound-check-pro) y hay que cuidarlo.
import { createSign } from 'node:crypto';
import { spawnSync } from 'node:child_process';
import { mkdirSync, readFileSync, writeFileSync, appendFileSync } from 'node:fs';
import { homedir } from 'node:os';
import { dirname, isAbsolute, join, relative, resolve } from 'node:path';
import { fileURLToPath } from 'node:url';

export const PROYECTO = 'appbandasonido';
/** Colecciones de nivel superior que se copian siempre (las salas son datos de pasada). */
export const IMPORTANTES = ['usuarios', 'grupos', 'acceso_grupos', 'invitaciones', 'solicitudes', 'pro_gratis', 'admins'];

const aBase64url = (b) => Buffer.from(b).toString('base64url');

/** Pide a Google un token de solo lectura con la clave de la cuenta de servicio. */
export async function tokenDeServicio(cuenta, { buscar = fetch, ahora = Date.now } = {}) {
  const emitido = Math.floor(ahora() / 1000);
  const carga = aBase64url(
    JSON.stringify({
      iss: cuenta.client_email,
      scope: 'https://www.googleapis.com/auth/datastore',
      aud: 'https://oauth2.googleapis.com/token',
      iat: emitido,
      exp: emitido + 3600,
    }),
  );
  const cabecera = aBase64url(JSON.stringify({ alg: 'RS256', typ: 'JWT' }));
  const firma = createSign('RSA-SHA256').update(`${cabecera}.${carga}`).sign(cuenta.private_key);
  const r = await buscar('https://oauth2.googleapis.com/token', {
    method: 'POST',
    headers: { 'Content-Type': 'application/x-www-form-urlencoded' },
    body: new URLSearchParams({
      grant_type: 'urn:ietf:params:oauth:grant-type:jwt-bearer',
      assertion: `${cabecera}.${carga}.${aBase64url(firma)}`,
    }),
  });
  if (!r.ok) throw new Error(`token: ${r.status}`);
  return (await r.json()).access_token;
}

/** Recorre una colección (y todo lo que cuelga de sus documentos), llamando a [alDocumento] con cada uno. */
export async function recorrer({ base, token, buscar = fetch }, ruta, alDocumento) {
  const cabeceras = { Authorization: `Bearer ${token}`, 'Content-Type': 'application/json' };
  let total = 0;

  const subcolecciones = async (rutaDoc) => {
    const ids = [];
    let pagina = '';
    do {
      const r = await buscar(`${base}${rutaDoc ? `/${rutaDoc}` : ''}:listCollectionIds`, {
        method: 'POST',
        headers: cabeceras,
        body: JSON.stringify({ pageSize: 100, ...(pagina ? { pageToken: pagina } : {}) }),
      });
      if (!r.ok) throw new Error(`listCollectionIds ${rutaDoc || '/'}: ${r.status}`);
      const j = await r.json();
      ids.push(...(j.collectionIds ?? []));
      pagina = j.nextPageToken ?? '';
    } while (pagina);
    return ids;
  };

  const coleccion = async (rutaColeccion) => {
    let pagina = '';
    do {
      const url = `${base}/${rutaColeccion}?pageSize=300&showMissing=true${pagina ? `&pageToken=${encodeURIComponent(pagina)}` : ''}`;
      const r = await buscar(url, { headers: cabeceras });
      if (!r.ok) throw new Error(`listar ${rutaColeccion}: ${r.status}`);
      const j = await r.json();
      for (const d of j.documents ?? []) {
        // El nombre viene como projects/p/databases/(default)/documents/ruta/del/doc.
        const rutaDoc = decodeURIComponent(d.name.slice(d.name.indexOf('/documents/') + '/documents/'.length));
        if (d.fields) {
          await alDocumento({ ruta: rutaDoc, campos: d.fields, creado: d.createTime, modificado: d.updateTime });
          total++;
        }
        for (const sub of await subcolecciones(rutaDoc)) await coleccion(`${rutaDoc}/${sub}`);
      }
      pagina = j.nextPageToken ?? '';
    } while (pagina);
  };

  await coleccion(ruta);
  return total;
}

export function carpetaDeSalida(env = process.env, ahora = new Date()) {
  const base = env.RESPALDOS_DIR || join(homedir(), 'Documents', 'respaldos-sound-check-pro');
  return join(base, ahora.toISOString().slice(0, 10));
}

/** Los respaldos llevan correos: no se escriben dentro del repositorio. */
export function dentroDelRepositorio(carpeta) {
  const raiz = resolve(dirname(fileURLToPath(import.meta.url)), '..');
  const rel = relative(raiz, resolve(carpeta));
  return rel === '' || (!rel.startsWith('..') && !isAbsolute(rel));
}

export async function respaldar({ token, base, salida, todo = false, buscar = fetch, log = console.log }) {
  mkdirSync(salida, { recursive: true });
  const contexto = { base, token, buscar };
  let colecciones = IMPORTANTES;
  if (todo) {
    const r = await buscar(`${base}:listCollectionIds`, {
      method: 'POST',
      headers: { Authorization: `Bearer ${token}`, 'Content-Type': 'application/json' },
      body: JSON.stringify({ pageSize: 100 }),
    });
    if (!r.ok) throw new Error(`colecciones: ${r.status}`);
    colecciones = (await r.json()).collectionIds ?? [];
  }
  const resumen = {};
  for (const c of colecciones) {
    const archivo = join(salida, `${c}.jsonl`);
    writeFileSync(archivo, '');
    resumen[c] = await recorrer(contexto, c, (doc) => appendFileSync(archivo, `${JSON.stringify(doc)}\n`));
    log(`${c}: ${resumen[c]} documentos`);
  }
  writeFileSync(join(salida, 'resumen.json'), JSON.stringify({ proyecto: PROYECTO, fecha: new Date().toISOString(), todo, documentos: resumen }, null, 2));
  return resumen;
}

async function principal() {
  const args = new Set(process.argv.slice(2));
  const salida = carpetaDeSalida();
  if (dentroDelRepositorio(salida)) {
    console.error('La carpeta de salida está dentro del repositorio; los respaldos llevan correos. Usá RESPALDOS_DIR.');
    process.exit(1);
  }
  const clave = process.env.GOOGLE_APPLICATION_CREDENTIALS;
  const emulador = process.env.FIRESTORE_EMULATOR_HOST;
  let token = 'owner';
  let base = `http://${emulador}/v1/projects/${PROYECTO}/databases/(default)/documents`;
  if (!emulador) {
    if (!clave) {
      console.error('Falta GOOGLE_APPLICATION_CREDENTIALS (ruta de la clave de solo lectura). Ver docs/emergencias.md.');
      process.exit(1);
    }
    token = await tokenDeServicio(JSON.parse(readFileSync(clave, 'utf8')));
    base = `https://firestore.googleapis.com/v1/projects/${PROYECTO}/databases/(default)/documents`;
  }
  await respaldar({ token, base, salida, todo: args.has('--todo') });
  if (!args.has('--sin-d1') && !emulador) {
    const raiz = resolve(dirname(fileURLToPath(import.meta.url)), '..');
    const r = spawnSync('npx', ['wrangler', 'd1', 'export', 'sound-check-pro-archivos', '--remote', `--output=${join(salida, 'archivos-d1.sql')}`], {
      cwd: join(raiz, 'worker'),
      stdio: 'inherit',
      shell: true,
    });
    if (r.status !== 0) console.error('No se pudo copiar D1 (¿wrangler con sesión iniciada?). Firestore sí se copió.');
  }
  console.log(`Listo: ${salida}`);
}

if (process.argv[1] && fileURLToPath(import.meta.url) === process.argv[1]) {
  principal().catch((e) => {
    console.error(`Falló: ${e.message}`);
    process.exit(1);
  });
}
