// Graba una "toma" del video promocional: arranca scrcpy en los celulares, ejecuta un
// guion de toques por adb (con tiempos) y guarda los videos + las marcas de cada escena.
//
//   node grabar.mjs A --pin 36U2DJKJ --salida "C:\ruta\tomas"
//
// Tomas (cada una necesita un estado de partida, ver GUION.md):
//   A  sala + pedidos + atendido + urgente + setlist   (sonidista y músico)
//   B  repertorio: subir un PDF y abrirlo               (solo el músico)
//   C  secuencias: reproducir y abrir tono/tempo/volumen (solo el músico)
//   D  cronograma                                       (solo el músico)
//
// Los toques son coordenadas de pantallas de 720x1600 (los celulares usados).

import { spawn, spawnSync } from 'node:child_process';
import { mkdirSync, writeFileSync, existsSync, readdirSync } from 'node:fs';
import { join, resolve } from 'node:path';

const args = process.argv.slice(2);
const toma = args[0];
const opcion = (n, d) => {
  const i = args.indexOf('--' + n);
  return i >= 0 ? args[i + 1] : d;
};
const SALIDA = resolve(opcion('salida', 'tomas'));
const SON = opcion('sonidista', 'R9MW50177SB');
const MUS = opcion('musico', 'AASWBQZ5M7KR5HNB');
let PIN = opcion('pin', '');
const winget = join(process.env.LOCALAPPDATA ?? '', 'Microsoft', 'WinGet', 'Packages');
const buscar = (nombre) => {
  const rec = (dir, prof) => {
    if (prof > 4 || !existsSync(dir)) return null;
    for (const e of readdirSync(dir, { withFileTypes: true })) {
      const p = join(dir, e.name);
      if (e.isFile() && e.name === nombre) return p;
      if (e.isDirectory()) {
        const r = rec(p, prof + 1);
        if (r) return r;
      }
    }
    return null;
  };
  return rec(winget, 0);
};
const SCRCPY = process.env.SCRCPY ?? buscar('scrcpy.exe');
const ADB = process.env.ADB ?? buscar('adb.exe');
if (!SCRCPY || !ADB) throw new Error('No encuentro scrcpy/adb (instalá scrcpy con winget).');
mkdirSync(SALIDA, { recursive: true });

const dormir = (ms) => new Promise((r) => setTimeout(r, ms));
const adb = (serie, ...a) => spawnSync(ADB, ['-s', serie, ...a], { encoding: 'utf8' });
const serieDe = { son: SON, mus: MUS };

// Busca en la pantalla (árbol de accesibilidad) un elemento por su descripción y lo toca.
const volcarPantalla = (t) => {
  adb(serieDe[t], 'shell', 'uiautomator', 'dump', '/sdcard/u.xml');
  const xml = adb(serieDe[t], 'exec-out', 'cat', '/sdcard/u.xml').stdout ?? '';
  const nodos = [];
  for (const tag of xml.match(/<node [^>]*>/g) ?? []) {
    const g = (n) => ((tag.match(new RegExp(` ${n}="([^"]*)"`)) ?? [])[1] ?? '').replace(/&#10;/g, ' ');
    const b = g('bounds').match(/\[(\d+),(\d+)\]\[(\d+),(\d+)\]/);
    const et = g('content-desc') || g('text');
    if (b && et) nodos.push({ et, b: b.slice(1).map(Number) });
  }
  return nodos;
};
const tocarDesc = (t, patron, indice = 0) => {
  const m = volcarPantalla(t).filter((n) => new RegExp(patron).test(n.et))[indice];
  if (!m) return console.log('  (no encontré)', patron);
  tocar(t, Math.round((m.b[0] + m.b[2]) / 2), Math.round((m.b[1] + m.b[3]) / 2));
};
/** El PIN de la sala se lee de la pantalla "Configurar Sala" del sonidista. */
const leerPin = () => volcarPantalla('son').map((n) => n.et.match(/Tu PIN de Sala\s+(\w{8})/)?.[1]).find(Boolean) ?? '';
const primerToque = {};
const tocar = (t, x, y) => {
  primerToque[t] ??= Date.now();
  return adb(serieDe[t], 'shell', 'input', 'tap', String(x), String(y));
};
const escribir = (t, s) => adb(serieDe[t], 'shell', 'input', 'text', s.replace(/ /g, '%s'));
const atras = (t) => adb(serieDe[t], 'shell', 'input', 'keyevent', '4');
const deslizar = (t, x1, y1, x2, y2, ms) =>
  adb(serieDe[t], 'shell', 'input', 'swipe', String(x1), String(y1), String(x2), String(y2), String(ms));

/** Cada paso: [segundo, celular, acción, ...datos]; 'marca' anota el inicio de una escena. */
const TOMAS = {
  A: [
    [0, '-', 'marca', 'sala'],
    [0.8, 'son', 'tocar', 398, 276], // ícono del QR
    [3.8, 'son', 'atras'], // cierra el QR
    [4.4, 'son', 'atras'], // y baja el teclado que reaparece
    [4.6, 'mus', 'tocar', 360, 290], // campo del código
    [5.4, 'mus', 'escribir', '$PIN'],
    [6.4, 'mus', 'atras'], // baja el teclado
    [7.1, 'son', 'tocar', 360, 728], // EMPEZAR
    [8.2, 'mus', 'tocar', 360, 842], // UNIRME
    [12.5, '-', 'marca', 'pedidos'],
    [12.8, 'mus', 'tocar', 593, 463], // Más voz
    [14.8, 'mus', 'tocar', 537, 342], // Menos
    [15.4, 'mus', 'tocar', 360, 463], // retorno
    [17.4, 'mus', 'tocar', 185, 342], // Más
    [18.0, 'mus', 'tocar', 360, 733], // pista
    [20.5, '-', 'marca', 'atendido'],
    [20.8, 'son', 'tocar', 510, 311],
    [22.4, 'son', 'tocar', 510, 447],
    [24.5, '-', 'marca', 'urgente'],
    [24.8, 'mus', 'tocar', 544, 1012], // !
    [25.8, 'mus', 'tocar', 255, 1012],
    [26.6, 'mus', 'escribir', 'Hay acople'],
    [27.8, 'mus', 'tocar', 647, 616], // enviar
    [30.0, 'son', 'tocar', 510, 311], // atiende el aviso urgente
    [28.9, 'mus', 'atras'],
    [31.5, '-', 'marca', 'setlist'],
    [31.7, 'son', 'tocar', 445, 198], // pestaña SETLIST
    [33.5, 'son', 'tocar', 430, 198], // (reintento por si no tomó)
    [32.0, 'mus', 'tocar', 360, 232],
    [33.0, 'mus', 'tocar', 632, 1418], // +
    [34.4, 'mus', 'tocar', 260, 1337], // desde mi biblioteca
    [36.2, 'mus', 'tocar', 176, 428], // 1er tema
    [38.0, 'mus', 'tocar', 632, 1418],
    [39.4, 'mus', 'tocar', 260, 1337],
    [41.2, 'mus', 'tocar', 176, 572], // 2º tema
    [43.0, 'mus', 'tocar', 472, 417], // nota de sonido
    [44.3, 'mus', 'escribir', 'Subir la guitarra en el solo'],
    [46.0, 'mus', 'tocar', 516, 677], // guardar
    [56.0, '-', 'fin'],
  ],
  B: [
    [0, '-', 'marca', 'repertorio'],
    [1.2, 'mus', 'tocar', 330, 690], // elige el PDF en el selector
    [4.4, 'mus', 'tocar', 450, 1111], // Aceptar y subir
    [8.8, 'mus', 'tocar', 190, 249], // buscar por título
    [9.6, 'mus', 'escribir', 'Gracias'],
    [10.9, 'mus', 'atras'],
    [11.9, 'mus', 'tocar', 176, 366], // abre el PDF
    [15.0, 'mus', 'tocar', 575, 130], // desplazamiento automático
    [25.0, '-', 'fin'],
  ],
  C: [
    [0, '-', 'marca', 'secuencias'],
    [1.0, 'mus', 'tocar', 80, 410], // reproducir
    [4.0, 'mus', 'tocar', 432, 410], // tono / tempo / volumen
    [6.0, 'mus', 'tocar', 568, 949], // tono +
    [6.8, 'mus', 'tocar', 568, 949],
    [8.0, 'mus', 'tocar', 632, 1143], // tempo +
    [8.7, 'mus', 'tocar', 632, 1143],
    [9.4, 'mus', 'tocar', 632, 1143],
    [17.0, '-', 'fin'],
  ],
  D: [
    [0, '-', 'marca', 'cronograma'],
    [1.0, 'mus', 'tocar', 360, 433], // nota
    [1.8, 'mus', 'escribir', 'Ensayo general'],
    [3.4, 'mus', 'atras'],
    [4.2, 'mus', 'tocar', 612, 682], // repetir cada semana
    [6.5, 'mus', 'tocar', 645, 130], // guardar
    [10.5, 'mus', 'tocar', 648, 425], // vista compacta
    [14.0, 'mus', 'tocar', 408, 425], // solo lo mío
    [18.0, '-', 'fin'],
  ],
  F: [
    [0, '-', 'marca', 'biblioteca'],
    [1.0, 'mus', 'tocar', 632, 1418], // +
    [2.8, 'mus', 'tocar', 260, 1450], // buscar en bibliotecas de la sala
    [5.0, 'mus', 'tocar', 190, 681], // buscar por título
    [5.8, 'mus', 'escribir', 'Cumbia'],
    [7.4, 'mus', 'atras'],
    [8.6, 'mus', 'tocar', 350, 1389], // elige el tema del otro usuario
    [10.5, 'son', 'tocar', 446, 197], // el sonidista abre el SETLIST
    [14.0, '-', 'fin'],
  ],
  G: [
    [0, '-', 'marca', 'tono'],
    [1.4, 'mus', 'tocar', 480, 130], // subir un semitono
    [3.0, 'mus', 'tocar', 480, 130],
    [4.6, 'mus', 'tocar', 480, 130],
    [6.2, 'mus', 'tocar', 480, 130],
    [11.0, '-', 'fin'],
  ],
};

const pasos = TOMAS[toma];
if (!pasos) throw new Error('Toma desconocida: ' + toma);

const procesos = [];
const archivos = {};
let puerto = 27183;
function iniciarGrabacion(t) {
  const f = join(SALIDA, `${toma}-${t}.mkv`);
  archivos[t] = f;
  const limite = Math.ceil(pasos.at(-1)[0] + 22);
  const p = spawn(SCRCPY, ['-s', serieDe[t], `--time-limit=${limite}`, '--no-control', '--no-playback', '--no-audio', '--record-format=mkv', `--port=${puerto}`, `--record=${f}`], {
    stdio: 'ignore',
  });
  procesos.push(p);
  puerto += 20; // cada scrcpy con su propio puerto
}

if (toma === 'A' && !PIN) PIN = leerPin();
if (toma === 'A') console.log('PIN de la sala:', PIN);
const usados = new Set(pasos.map((p) => p[1]).filter((c) => c !== '-'));
if (toma === 'G') usados.add('son');
for (const t of toma === 'A' ? ['son', 'mus'] : usados) {
  iniciarGrabacion(t);
  await dormir(1500);
}
const tInicioProcesos = Date.now();
await dormir(4000); // calentamiento de scrcpy
const t0 = Date.now();
const marcas = {};
for (const [seg, tel, acc, a, b] of pasos) {
  const espera = t0 + seg * 1000 - Date.now();
  if (espera > 0) await dormir(espera);
  if (acc === 'marca') marcas[a] = Date.now();
  else if (acc === 'tocar') tocar(tel, a, b);
  else if (acc === 'desc') tocarDesc(tel, a);
  else if (acc === 'escribir') escribir(tel, a === '$PIN' ? PIN : a);
  else if (acc === 'atras') atras(tel);
  else if (acc === 'deslizar') deslizar(tel, ...[a, b]);
  else if (acc === 'fin') marcas.fin = Date.now();
}
const tFin = Date.now();
await Promise.all(procesos.map((p) => new Promise((ok) => { if (p.exitCode !== null) ok(); else { p.on('exit', ok); setTimeout(() => { p.kill(); ok(); }, 25000); } })));
await dormir(500);

// Arregla los .mkv cortados a la fuerza y mide cuándo empezó cada uno.
const info = { toma, marcas, primerToque, tFin, tInicioProcesos, archivos: {}, duracion: {} };
for (const [t, f] of Object.entries(archivos)) {
  const arreglado = f.replace('.mkv', '.mp4');
  spawnSync('ffmpeg', ['-y', '-loglevel', 'error', '-i', f, '-c', 'copy', arreglado]);
  const r = spawnSync('ffprobe', ['-v', 'error', '-show_entries', 'format=duration', '-of', 'csv=p=0', arreglado], { encoding: 'utf8' });
  const dur = Number(r.stdout.trim());
  info.archivos[t] = arreglado;
  info.duracion[t] = dur;
  // el archivo termina cuando se mató scrcpy (≈ tFin); de ahí sale su inicio
  info.inicio = info.inicio ?? {};
  info.inicio[t] = tFin - dur * 1000;
}
writeFileSync(join(SALIDA, `${toma}.json`), JSON.stringify(info, null, 2));
console.log('Toma', toma, 'lista:', JSON.stringify(info.duracion));
