// Pruebas de la limpieza de fechas viejas del Cronograma con un Firestore de mentira.
// Se corren con: cd worker && node --test
import assert from 'node:assert/strict';
import { generateKeyPairSync } from 'node:crypto';
import { describe, test } from 'node:test';

import { limpiarCronogramas } from '../src/limpieza.js';
import { borrarFecha, fechasVencidas, limiteDeFecha, listarGrupos } from '../src/limpieza_cronogramas.js';

const AHORA = Date.UTC(2027, 2, 22, 12, 0, 0); // 22-mar-2027 -> límite 22-nov-2026
const P = 'appbandasonido';
const RAIZ = `projects/${P}/databases/(default)/documents`;

/** grupos = { G: { reuniones: [{ id, fecha, privado: ['datos'] }] } } */
function firestore(grupos) {
  const borrados = [];
  const buscar = async (url, o = {}) => {
    const u = String(url);
    const json = (x) => new Response(JSON.stringify(x));
    if (u.includes('oauth2')) return json({ access_token: 't' });
    if (u.includes(':batchWrite')) {
      for (const w of JSON.parse(o.body).writes) {
        borrados.push(w.delete);
        const partes = w.delete.split('/documents/')[1].split('/'); // grupos/G/reuniones/R[/privado/datos]
        const reunion = grupos[partes[1]].reuniones.find((r) => r.id === partes[3]);
        if (!reunion) continue;
        if (partes.length === 6) reunion.privado = reunion.privado.filter((p) => p !== partes[5]);
        else grupos[partes[1]].reuniones = grupos[partes[1]].reuniones.filter((r) => r.id !== partes[3]);
      }
      return json({});
    }
    if (u.includes(':runQuery')) {
      const g = decodeURIComponent(u.split('/grupos/')[1].split(':')[0]);
      const q = JSON.parse(o.body).structuredQuery;
      const limite = q.where.fieldFilter.value.stringValue;
      assert.equal(q.where.fieldFilter.op, 'LESS_THAN');
      const docs = (grupos[g]?.reuniones ?? []).filter((r) => typeof r.fecha === 'string' && r.fecha < limite).slice(0, q.limit);
      if (docs.length === 0) return json([{ readTime: 'x' }]);
      return json(docs.map((r) => ({ document: { name: `${RAIZ}/grupos/${g}/reuniones/${r.id}`, fields: { fecha: { stringValue: r.fecha } } } })));
    }
    const priv = u.match(/documents\/grupos\/([^/]+)\/reuniones\/([^/]+)\/privado\?/);
    if (priv) {
      const r = grupos[priv[1]].reuniones.find((x) => x.id === priv[2]);
      return json({ documents: (r?.privado ?? []).map((p) => ({ name: `${RAIZ}/grupos/${priv[1]}/reuniones/${priv[2]}/privado/${p}` })) });
    }
    if (u.includes('documents/grupos?')) {
      return json({ documents: Object.keys(grupos).map((g) => ({ name: `${RAIZ}/grupos/${g}` })) });
    }
    return new Response('?', { status: 404 });
  };
  return { buscar, borrados };
}

const mundo = () => ({
  BANDA1: {
    reuniones: [
      { id: 'vieja1', fecha: '2026-07-04', privado: ['datos'] },
      { id: 'vieja2', fecha: '2026-11-21', privado: [] }, // un día antes del límite: vencida
      { id: 'limite', fecha: '2026-11-22', privado: [] }, // el día del límite: se conserva
      { id: 'nueva', fecha: '2027-03-10', privado: ['datos'] },
      { id: 'futura', fecha: '2027-05-01', privado: [] },
    ],
  },
  BANDA2: { reuniones: [{ id: 'rota', fecha: 'no-es-fecha', privado: [] }, { id: 'vieja3', fecha: '2025-12-31', privado: [] }] },
  VACIO: { reuniones: [] },
});

describe('límite de fecha', () => {
  test('hoy menos 4 meses, con ceros', () => {
    assert.equal(limiteDeFecha(AHORA, 4), '2026-11-22');
    assert.equal(limiteDeFecha(Date.UTC(2026, 11, 5), 4), '2026-08-05');
  });

  test('cruza el año y no se pasa de mes cuando el día no existe', () => {
    assert.equal(limiteDeFecha(Date.UTC(2027, 1, 10), 4), '2026-10-10');
    assert.equal(limiteDeFecha(Date.UTC(2027, 6, 31), 5), '2027-02-28');
    assert.equal(limiteDeFecha(Date.UTC(2028, 6, 31), 5), '2028-02-29'); // bisiesto
  });
});

describe('fechas vencidas', () => {
  test('listarGrupos devuelve los ids', async () => {
    assert.deepEqual((await listarGrupos(P, 't', firestore(mundo()).buscar)).sort(), ['BANDA1', 'BANDA2', 'VACIO']);
  });

  test('solo las anteriores al límite y con fecha válida', async () => {
    const f = firestore(mundo());
    const v = await fechasVencidas(P, 't', 'BANDA1', '2026-11-22', f.buscar);
    assert.deepEqual(v.map((x) => x.fecha).sort(), ['2026-07-04', '2026-11-21']);
    assert.deepEqual((await fechasVencidas(P, 't', 'VACIO', '2026-11-22', f.buscar)), []);
  });

  test('una fecha con formato raro no se toca', async () => {
    const f = firestore(mundo());
    const v = await fechasVencidas(P, 't', 'BANDA2', '2026-11-22', f.buscar);
    assert.deepEqual(v.map((x) => x.fecha), ['2025-12-31']);
  });

  test('borrarFecha se lleva también las columnas privadas', async () => {
    const m = mundo();
    const f = firestore(m);
    const n = await borrarFecha(P, 't', `${RAIZ}/grupos/BANDA1/reuniones/vieja1`, f.buscar);
    assert.equal(n, 2);
    assert.ok(f.borrados.some((b) => b.endsWith('/reuniones/vieja1/privado/datos')));
    assert.ok(!m.BANDA1.reuniones.some((r) => r.id === 'vieja1'));
  });
});

describe('limpiarCronogramas', () => {
  const { privateKey } = generateKeyPairSync('rsa', { modulusLength: 2048 });
  const env = (extra = {}) => ({
    FIREBASE_PROJECT_ID: P,
    GOOGLE_SERVICE_ACCOUNT: JSON.stringify({ client_email: 'x@y', private_key: privateKey.export({ type: 'pkcs8', format: 'pem' }) }),
    ...extra,
  });

  test('sin cuenta de servicio no hace nada', async () => {
    assert.ok((await limpiarCronogramas({ FIREBASE_PROJECT_ID: P })).omitido);
  });

  test('modo de prueba: cuenta las vencidas y no borra', async () => {
    const m = mundo();
    const f = firestore(m);
    const r = await limpiarCronogramas(env(), { ahora: () => AHORA, buscar: f.buscar });
    assert.equal(r.limite, '2026-11-22');
    assert.equal(r.grupos, 3);
    assert.equal(r.candidatas, 3); // vieja1, vieja2 y vieja3 ("rota" no cuenta)
    assert.equal(r.modo, 'solo listar');
    assert.equal(f.borrados.length, 0);
    assert.equal(m.BANDA1.reuniones.length, 5);
  });

  test('modo real: borra solo las vencidas y sus columnas privadas', async () => {
    const m = mundo();
    const f = firestore(m);
    const r = await limpiarCronogramas(env({ BORRAR_FECHAS: 'true' }), { ahora: () => AHORA, buscar: f.buscar });
    assert.equal(r.modo, 'borrar');
    assert.equal(r.candidatas, 3);
    assert.equal(r.documentos, 4); // 3 fechas + 1 documento privado
    assert.deepEqual(m.BANDA1.reuniones.map((x) => x.id).sort(), ['futura', 'limite', 'nueva']);
    assert.deepEqual(m.BANDA2.reuniones.map((x) => x.id), ['rota']);
    assert.deepEqual(m.BANDA1.reuniones.find((x) => x.id === 'nueva').privado, ['datos']);
  });

  test('con MESES_VIDA_FECHA más corto vencen más fechas', async () => {
    const f = firestore(mundo());
    const r = await limpiarCronogramas(env({ MESES_VIDA_FECHA: '2' }), { ahora: () => AHORA, buscar: f.buscar });
    assert.equal(r.limite, '2027-01-22');
  });
});
