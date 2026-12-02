// Las limpiezas por tandas. El plan gratis de Cloudflare permite 50 llamadas
// externas (y 50 consultas a D1) por ejecución, y las tres limpiezas juntas no
// entran: la corrida del 1-dic-2026 se cortó justo en 50. Por eso el cron corre
// cada hora y en cada ejecución avanza UNA sola tarea hasta gastar su
// presupuesto; lo que falta queda guardado en D1 (tabla `tareas`) y sigue en la
// próxima. Cuando no hay nada pendiente solo consulta D1.
//
// Frecuencia de cada pasada (igual que antes): invitados los días 1, 11 y 21;
// fechas del Cronograma y salas abandonadas, una vez por mes.

import { limpiarInvitados, tokenDeServicio } from './limpieza.js';
import { MESES_VIDA_FECHA, borrarFecha, fechasVencidas, limiteDeFecha, listarGrupos } from './limpieza_cronogramas.js';
import { DIAS_SALA_INACTIVA, borrarSala, listarSalas, ultimaActividad } from './limpieza_salas.js';

/** Llamadas externas por ejecución (el límite del plan gratis es 50). */
export const PRESUPUESTO_SUBPETICIONES = 45;

const DIA_MS = 24 * 60 * 60 * 1000;

/** Se terminó el presupuesto de la ejecución: no es un error, se sigue después. */
export class SinPresupuesto extends Error {
  constructor() {
    super('sin presupuesto de subpeticiones');
    this.name = 'SinPresupuesto';
  }
}

/** Envuelve fetch para no pasar de [maximo] llamadas. */
export function conPresupuesto(buscar, maximo) {
  let usadas = 0;
  const envuelto = async (...args) => {
    if (usadas >= maximo) throw new SinPresupuesto();
    usadas++;
    return buscar(...args);
  };
  envuelto.usadas = () => usadas;
  return envuelto;
}

const mes = (fecha) => fecha.toISOString().slice(0, 7);

/** A qué pasada pertenece [ahoraMs] para cada tarea (al cambiar, empieza otra). */
export function periodoDe(tarea, ahoraMs) {
  const f = new Date(ahoraMs);
  if (tarea !== 'invitados') return mes(f);
  const dia = f.getUTCDate();
  return `${mes(f)}-${dia >= 21 ? 21 : dia >= 11 ? 11 : 1}`;
}

/**
 * Recorre la cola guardada (o la arma con [listar]) y procesa cada elemento
 * hasta que se acaba o se termina el presupuesto. Un elemento que falla se
 * anota y se saltea, para que no trabe a los demás.
 */
async function recorrer(datos, listar, procesar) {
  const resultado = { procesados: 0, candidatas: 0, documentos: 0, errores: 0 };
  let cola = datos?.cola;
  try {
    if (!cola) cola = await listar();
    while (cola.length > 0) {
      try {
        await procesar(cola[0], resultado);
      } catch (e) {
        if (e instanceof SinPresupuesto) throw e;
        resultado.errores++;
        console.error('limpieza: falló un elemento', e.message);
      }
      resultado.procesados++;
      cola = cola.slice(1);
    }
  } catch (e) {
    if (!(e instanceof SinPresupuesto)) throw e;
  }
  const terminada = Array.isArray(cola) && cola.length === 0;
  return { terminada, datos: terminada || !cola ? null : { cola }, resultado: { ...resultado, quedan: cola?.length ?? null } };
}

async function tandaSalas(env, datos, { ahora, buscar }) {
  const proyecto = env.FIREBASE_PROJECT_ID;
  const dias = Number(env.DIAS_INACTIVA_SALA) || DIAS_SALA_INACTIVA;
  const limite = ahora() - dias * DIA_MS;
  const real = env.BORRAR_SALAS === 'true';
  let token;
  const pedirToken = async () => (token ??= await tokenDeServicio(JSON.parse(env.GOOGLE_SERVICE_ACCOUNT), { ahora, buscar }));
  const r = await recorrer(
    datos,
    async () => listarSalas(proyecto, await pedirToken(), buscar),
    async (sala, res) => {
      const t = await pedirToken();
      const ultima = await ultimaActividad(proyecto, t, sala, buscar, limite);
      if (ultima === null || ultima >= limite) return;
      if (real) res.documentos += await borrarSala(proyecto, t, sala, buscar);
      res.candidatas++;
    },
  );
  r.resultado.modo = real ? 'borrar' : 'solo listar';
  return r;
}

async function tandaCronogramas(env, datos, { ahora, buscar }) {
  const proyecto = env.FIREBASE_PROJECT_ID;
  const limite = limiteDeFecha(ahora(), Number(env.MESES_VIDA_FECHA) || MESES_VIDA_FECHA);
  const real = env.BORRAR_FECHAS === 'true';
  let token;
  const pedirToken = async () => (token ??= await tokenDeServicio(JSON.parse(env.GOOGLE_SERVICE_ACCOUNT), { ahora, buscar }));
  const r = await recorrer(
    datos,
    async () => listarGrupos(proyecto, await pedirToken(), buscar),
    async (grupo, res) => {
      const t = await pedirToken();
      for (;;) {
        const vencidas = await fechasVencidas(proyecto, t, grupo, limite, buscar);
        if (!real) {
          res.candidatas += vencidas.length;
          return;
        }
        for (const v of vencidas) {
          res.documentos += await borrarFecha(proyecto, t, v.nombre, buscar);
          res.candidatas++;
        }
        if (vencidas.length < 300) return;
      }
    },
  );
  r.resultado.modo = real ? 'borrar' : 'solo listar';
  r.resultado.limite = limite;
  return r;
}

async function tandaInvitados(env, _datos, opciones) {
  const resultado = await limpiarInvitados(env, opciones);
  return { terminada: !resultado.pendientes, datos: null, resultado };
}

const TAREAS = {
  cronogramas: tandaCronogramas,
  invitados: tandaInvitados,
  salas: tandaSalas,
};

async function asegurarTabla(db) {
  await db
    .prepare(
      'CREATE TABLE IF NOT EXISTS tareas (nombre TEXT PRIMARY KEY, periodo TEXT NOT NULL, terminada INTEGER NOT NULL, datos TEXT, resultado TEXT, actualizado INTEGER NOT NULL)',
    )
    .bind()
    .run();
}

/**
 * Una ejecución del cron: elige la tarea pendiente que hace más que no avanza,
 * corre una tanda y guarda por dónde quedó. Si algo falló lanza, para que la
 * ejecución figure con error en el panel de Cloudflare (antes se tragaba).
 */
export async function correrTarea(env, { ahora = Date.now, buscar = fetch } = {}) {
  if (!env.GOOGLE_SERVICE_ACCOUNT) return { omitido: 'sin GOOGLE_SERVICE_ACCOUNT' };
  await asegurarTabla(env.DB);
  const filas = (await env.DB.prepare('SELECT * FROM tareas').bind().all()).results ?? [];
  const estados = new Map(filas.map((f) => [f.nombre, f]));
  const instante = ahora();

  const pendientes = Object.keys(TAREAS)
    .map((nombre) => {
      const e = estados.get(nombre);
      const periodo = periodoDe(nombre, instante);
      const mismo = e?.periodo === periodo;
      if (mismo && e.terminada) return null;
      return { nombre, periodo, datos: mismo && e.datos ? JSON.parse(e.datos) : null, desde: e?.actualizado ?? 0 };
    })
    .filter(Boolean)
    .sort((a, b) => a.desde - b.desde);
  if (pendientes.length === 0) return { nada: true };

  const { nombre, periodo, datos } = pendientes[0];
  const maximo = Number(env.PRESUPUESTO_SUBPETICIONES) || PRESUPUESTO_SUBPETICIONES;
  const guardar = (terminada, nuevos, resultado) =>
    env.DB.prepare('INSERT OR REPLACE INTO tareas (nombre, periodo, terminada, datos, resultado, actualizado) VALUES (?, ?, ?, ?, ?, ?)')
      .bind(nombre, periodo, terminada ? 1 : 0, nuevos ? JSON.stringify(nuevos) : null, JSON.stringify(resultado), instante)
      .run();

  let tanda;
  try {
    tanda = await TAREAS[nombre](env, datos, { ahora, buscar: conPresupuesto(buscar, maximo) });
  } catch (e) {
    // Se anota el intento (para dar turno a las otras) y se conserva lo pendiente.
    await guardar(false, datos, { error: e.message });
    throw new Error(`limpieza de ${nombre}: ${e.message}`);
  }
  await guardar(tanda.terminada, tanda.datos, tanda.resultado);
  const informe = { tarea: nombre, periodo, terminada: tanda.terminada, ...tanda.resultado };
  console.log('limpieza', JSON.stringify(informe));
  if (tanda.resultado.errores) throw new Error(`limpieza de ${nombre}: ${tanda.resultado.errores} elementos fallaron`);
  return informe;
}
