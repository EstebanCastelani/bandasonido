// Pruebas de la copia de seguridad con una API de Firestore de mentira.
// Se corren con: node --test scripts
import assert from 'node:assert/strict';
import { mkdtempSync, readFileSync } from 'node:fs';
import { tmpdir } from 'node:os';
import { join } from 'node:path';
import { test } from 'node:test';
import { carpetaDeSalida, dentroDelRepositorio, respaldar, IMPORTANTES } from './respaldo.mjs';

const BASE = 'https://firestore.test/v1/projects/p/databases/(default)/documents';
const doc = (ruta, campos = { x: { stringValue: ruta } }) => ({
  name: `projects/p/databases/(default)/documents/${ruta}`,
  fields: campos,
  createTime: '2026-12-01T00:00:00Z',
  updateTime: '2026-12-02T00:00:00Z',
});

/** Un árbol chico: grupos/g1 con integrantes e un "documento fantasma" (sin campos) que solo tiene hijos. */
function api() {
  const colecciones = {
    usuarios: [doc('usuarios/u1')],
    grupos: [doc('grupos/g1')],
    'grupos/g1/integrantes': [doc('grupos/g1/integrantes/i1'), doc('grupos/g1/integrantes/i2')],
    'acceso_grupos': [{ name: 'projects/p/databases/(default)/documents/acceso_grupos/ana%40gmail.com' }],
    'acceso_grupos/ana@gmail.com/grupos': [doc('acceso_grupos/ana@gmail.com/grupos/g1')],
    salas: [doc('salas/ABCD2345')],
  };
  const hijas = {
    'grupos/g1': ['integrantes'],
    'acceso_grupos/ana@gmail.com': ['grupos'],
    '': Object.keys(colecciones).filter((c) => !c.includes('/')),
  };
  const llamadas = [];
  const buscar = async (url, opciones = {}) => {
    llamadas.push(url);
    assert.equal(opciones.headers.Authorization, 'Bearer t');
    const sinBase = decodeURIComponent(url.slice(BASE.length));
    if (sinBase.endsWith(':listCollectionIds')) {
      const rutaDoc = sinBase.slice(0, -':listCollectionIds'.length).replace(/^\//, '');
      return { ok: true, json: async () => ({ collectionIds: hijas[rutaDoc] ?? [] }) };
    }
    const ruta = sinBase.replace(/^\//, '').split('?')[0];
    // Como la API real: una colección que no existe da una lista vacía.
    return { ok: true, json: async () => ({ documents: colecciones[ruta] ?? [] }) };
  };
  return { buscar, llamadas };
}

test('copia las colecciones importantes con sus subcolecciones, y no las salas', async () => {
  const { buscar, llamadas } = api();
  const salida = mkdtempSync(join(tmpdir(), 'resp-'));
  const resumen = await respaldar({ token: 't', base: BASE, salida, buscar, log: () => {} });
  assert.equal(resumen.usuarios, 1);
  assert.equal(resumen.grupos, 3); // g1 + 2 integrantes
  assert.equal(resumen.acceso_grupos, 1); // el documento fantasma no cuenta, su hijo sí
  assert.ok(!('salas' in resumen));
  assert.ok(!llamadas.some((u) => u.includes('/salas')));
  const lineas = readFileSync(join(salida, 'grupos.jsonl'), 'utf8').trim().split('\n').map((l) => JSON.parse(l));
  assert.deepEqual(lineas.map((l) => l.ruta), ['grupos/g1', 'grupos/g1/integrantes/i1', 'grupos/g1/integrantes/i2']);
  assert.ok(lineas[0].campos.x);
  const acceso = readFileSync(join(salida, 'acceso_grupos.jsonl'), 'utf8').trim();
  assert.match(acceso, /acceso_grupos\/ana@gmail\.com\/grupos\/g1/);
  assert.equal(JSON.parse(readFileSync(join(salida, 'resumen.json'), 'utf8')).proyecto, 'appbandasonido');
});

test('con --todo copia también las salas', async () => {
  const { buscar } = api();
  const salida = mkdtempSync(join(tmpdir(), 'resp-'));
  const resumen = await respaldar({ token: 't', base: BASE, salida, buscar, todo: true, log: () => {} });
  assert.equal(resumen.salas, 1);
});

test('un error de la API se propaga', async () => {
  const salida = mkdtempSync(join(tmpdir(), 'resp-'));
  await assert.rejects(
    respaldar({ token: 't', base: BASE, salida, buscar: async () => ({ ok: false, status: 403 }), log: () => {} }),
    /403/,
  );
});

test('la carpeta de salida es de la fecha y nunca queda dentro del repositorio', () => {
  assert.match(carpetaDeSalida({ RESPALDOS_DIR: 'C:/x' }, new Date('2026-12-10T12:00:00Z')), /2026-12-10$/);
  assert.equal(dentroDelRepositorio(join(process.cwd(), 'respaldos', 'hoy')), true);
  assert.equal(dentroDelRepositorio(tmpdir()), false);
  assert.ok(IMPORTANTES.includes('usuarios') && IMPORTANTES.includes('grupos'));
});
