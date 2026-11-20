// Monta el video promocional de Sound Check Pro a partir de las tomas de los tres
// celulares (músico, sonidista y cantante) y de escenas.json.
//
// Uso:
//   node montar.mjs --tomas "C:\ruta\tomas" --salida "C:\ruta\salida"
//
// Las tomas se llaman NN-id-rol.mp4 (NN = número de escena con dos cifras, id = el de
// escenas.json, rol = musico | sonidista | cantante). Por ejemplo:
//   01-sala-musico.mp4  01-sala-sonidista.mp4  01-sala-cantante.mp4
// Cada escena se graba con los tres celulares a la vez, así que los tres clips de
// una escena están sincronizados y se cortan juntos.
//
// Genera, en la carpeta de salida:
//   SoundCheckPro-promo-con-subtitulos.mp4
//   SoundCheckPro-promo-sin-subtitulos.mp4   (para ponerle tu voz)
//   subtitulos.srt                            (los mismos subtítulos, por si querés editarlos)
//   guion-para-tu-voz.txt                     (qué decir y en qué momento)
// Necesita ffmpeg y ffprobe en el PATH.

import { spawnSync } from 'node:child_process';
import { copyFileSync, existsSync, mkdirSync, readFileSync, writeFileSync } from 'node:fs';
import { dirname, join, resolve } from 'node:path';
import { fileURLToPath } from 'node:url';

const aqui = dirname(fileURLToPath(import.meta.url));
const args = process.argv.slice(2);
const opcion = (n, porDefecto) => {
  const i = args.indexOf('--' + n);
  return i >= 0 ? args[i + 1] : porDefecto;
};
const carpetaTomas = resolve(opcion('tomas', join(aqui, 'tomas')));
const carpetaSalida = resolve(opcion('salida', join(aqui, 'salida')));
const trabajo = join(carpetaSalida, '_trabajo');
mkdirSync(trabajo, { recursive: true });

const plan = JSON.parse(readFileSync(join(aqui, 'escenas.json'), 'utf8'));
const ROLES = ['musico', 'sonidista', 'cantante'];
const W = 1920;
const H = 1080;
const ALTO_CEL = 800;
const Y_CEL = 60;
const SEPARACION = 70;
const FONDO = '0x07080f';
const ACENTO = '0x12c2dc';

function correr(programa, argumentos, cwd = trabajo) {
  const r = spawnSync(programa, argumentos, { cwd, encoding: 'utf8', maxBuffer: 1 << 26 });
  if (r.status !== 0) {
    throw new Error(`${programa} falló (${r.status}):\n${(r.stderr || '').split('\n').slice(-15).join('\n')}`);
  }
  return r.stdout;
}

function sonda(archivo) {
  const j = JSON.parse(
    correr('ffprobe', ['-v', 'error', '-select_streams', 'v:0', '-show_entries', 'stream=width,height:format=duration', '-of', 'json', archivo], carpetaSalida),
  );
  return { ancho: j.streams[0].width, alto: j.streams[0].height, segundos: Number(j.format.duration) };
}

// Fuentes y logo junto al trabajo, para usar rutas relativas en los filtros (en
// Windows los ":" de una ruta con unidad rompen el filtro de ffmpeg).
for (const f of ['segoeui.ttf', 'segoeuib.ttf']) copyFileSync(join('C:/Windows/Fonts', f), join(trabajo, f));
const logo = resolve(aqui, '..', '..', 'frontend', 'assets', 'images', 'logo.png');
if (existsSync(logo)) copyFileSync(logo, join(trabajo, 'logo.png'));

function texto(nombre, contenido) {
  writeFileSync(join(trabajo, nombre), contenido, 'utf8');
  return nombre;
}

/** Corta un texto en renglones de hasta [ancho] letras, sin partir palabras. */
function envolver(t, ancho = 66) {
  const lineas = [];
  let actual = '';
  for (const palabra of t.split(' ')) {
    if ((actual + ' ' + palabra).trim().length > ancho) {
      lineas.push(actual.trim());
      actual = palabra;
    } else {
      actual += ' ' + palabra;
    }
  }
  if (actual.trim()) lineas.push(actual.trim());
  return lineas.join('\n');
}

const CODEC = ['-c:v', 'libx264', '-preset', 'medium', '-crf', '18', '-pix_fmt', 'yuv420p', '-r', '30', '-an'];

function tarjeta(nombre, { linea1, linea2, segundos }) {
  const t1 = texto(`${nombre}_1.txt`, linea1);
  const t2 = texto(`${nombre}_2.txt`, envolver(linea2, 50));
  const tiene = existsSync(join(trabajo, 'logo.png'));
  const filtro = [
    `color=c=${FONDO}:s=${W}x${H}:r=30:d=${segundos}[bg]`,
    tiene ? `movie=logo.png,scale=240:-1[lg]` : null,
    tiene ? `[bg][lg]overlay=(W-w)/2:190[b1]` : `[bg]null[b1]`,
    `[b1]drawtext=fontfile=segoeuib.ttf:textfile=${t1}:fontsize=84:fontcolor=white:x=(w-text_w)/2:y=500,` +
      `drawtext=fontfile=segoeui.ttf:textfile=${t2}:fontsize=44:fontcolor=${ACENTO}:line_spacing=10:x=(w-text_w)/2:y=630,` +
      `fade=t=in:st=0:d=0.5,fade=t=out:st=${Math.max(0, segundos - 0.5)}:d=0.5[v]`,
  ].filter(Boolean).join(';');
  const salida = `${nombre}.mp4`;
  correr('ffmpeg', ['-y', '-filter_complex', filtro, '-map', '[v]', '-t', String(segundos), ...CODEC, salida]);
  return salida;
}

function escena(esc, indice, conSubtitulos) {
  const nn = String(indice + 1).padStart(2, '0');
  const entradas = ROLES.map((rol) => resolve(carpetaTomas, `${nn}-${esc.id}-${rol}.mp4`));
  const faltan = entradas.filter((f) => !existsSync(f));
  if (faltan.length) throw new Error('Faltan tomas:\n  ' + faltan.join('\n  '));
  const infos = entradas.map(sonda);
  const dur = esc.duracion;
  const vel = esc.velocidad ?? 1;
  const inicio = esc.inicio ?? 0;

  const anchos = infos.map((i) => 2 * Math.round((ALTO_CEL * i.ancho) / i.alto / 2));
  const total = anchos.reduce((a, b) => a + b, 0) + SEPARACION * 2;
  let x = Math.round((W - total) / 2);
  const xs = anchos.map((a) => {
    const posicion = x;
    x += a + SEPARACION;
    return posicion;
  });

  const partes = [`color=c=${FONDO}:s=${W}x${H}:r=30:d=${dur}[bg]`];
  ROLES.forEach((_, i) => {
    partes.push(
      `[${i}:v]trim=start=${inicio}:duration=${dur * vel},setpts=(PTS-STARTPTS)/${vel},fps=30,scale=${anchos[i]}:${ALTO_CEL}[p${i}]`,
    );
  });
  partes.push(`[bg][p0]overlay=${xs[0]}:${Y_CEL}[t0]`, `[t0][p1]overlay=${xs[1]}:${Y_CEL}[t1]`, `[t1][p2]overlay=${xs[2]}:${Y_CEL}[t2]`);

  const marcos = ROLES.map((_, i) => `drawbox=x=${xs[i] - 4}:y=${Y_CEL - 4}:w=${anchos[i] + 8}:h=${ALTO_CEL + 8}:color=${ACENTO}@0.55:t=3`);
  const rotulos = ROLES.map((rol, i) => {
    const f = texto(`rotulo_${rol}.txt`, plan.celulares[rol]);
    return `drawtext=fontfile=segoeuib.ttf:textfile=${f}:fontsize=32:fontcolor=white@0.9:x=${xs[i] + anchos[i] / 2}-text_w/2:y=${Y_CEL + ALTO_CEL + 22}+36-text_h`;
  });
  let cadena = [...marcos, ...rotulos].join(',');
  if (conSubtitulos) {
    const f = texto(`sub_${nn}.txt`, envolver(esc.subtitulo));
    cadena += `,drawtext=fontfile=segoeuib.ttf:textfile=${f}:fontsize=40:fontcolor=white:line_spacing=8:box=1:boxcolor=black@0.62:boxborderw=16:x=(w-text_w)/2:y=h-text_h-38`;
  }
  cadena += `,fade=t=in:st=0:d=0.3,fade=t=out:st=${Math.max(0, dur - 0.3)}:d=0.3`;
  partes.push(`[t2]${cadena}[v]`);

  const salida = `escena_${nn}_${conSubtitulos ? 'con' : 'sin'}.mp4`;
  const entradasFfmpeg = entradas.flatMap((f) => ['-i', f]);
  correr('ffmpeg', ['-y', ...entradasFfmpeg, '-filter_complex', partes.join(';'), '-map', '[v]', '-t', String(dur), ...CODEC, salida]);
  const corto = infos.filter((i) => i.segundos < inicio + dur * vel - 0.2).length;
  return { salida, avisos: corto ? [`escena ${nn} (${esc.id}): ${corto} toma(s) más corta(s) que ${dur * vel}s: se congela el último cuadro`] : [] };
}

function unir(listaDeArchivos, salidaFinal) {
  writeFileSync(join(trabajo, 'lista.txt'), listaDeArchivos.map((f) => `file '${f}'`).join('\n'), 'utf8');
  correr('ffmpeg', ['-y', '-f', 'concat', '-safe', '0', '-i', 'lista.txt', '-c', 'copy', '-movflags', '+faststart', join(carpetaSalida, salidaFinal)]);
}

const marca = (s) => {
  const ms = Math.round(s * 1000);
  const dos = (n, l = 2) => String(n).padStart(l, '0');
  return `${dos(Math.floor(ms / 3600000))}:${dos(Math.floor(ms / 60000) % 60)}:${dos(Math.floor(ms / 1000) % 60)},${dos(ms % 1000, 3)}`;
};

// --- Armado ---
const avisos = [];
const inicio = tarjeta('tarjeta_titulo', plan.titulo);
const cierre = tarjeta('tarjeta_cierre', plan.cierre);

const conSub = [inicio];
const sinSub = [inicio];
let cursor = plan.titulo.segundos;
const srt = [];
const guion = [];
plan.escenas.forEach((esc, i) => {
  const a = escena(esc, i, true);
  const b = escena(esc, i, false);
  avisos.push(...a.avisos);
  conSub.push(a.salida);
  sinSub.push(b.salida);
  srt.push(`${i + 1}\n${marca(cursor + 0.2)} --> ${marca(cursor + esc.duracion - 0.2)}\n${envolver(esc.subtitulo)}\n`);
  guion.push(`[${marca(cursor).slice(3, 8)} → ${marca(cursor + esc.duracion).slice(3, 8)}]  (${esc.duracion} s)  ${esc.id}\n${esc.voz}\n`);
  cursor += esc.duracion;
});
conSub.push(cierre);
sinSub.push(cierre);

unir(conSub, 'SoundCheckPro-promo-con-subtitulos.mp4');
unir(sinSub, 'SoundCheckPro-promo-sin-subtitulos.mp4');
writeFileSync(join(carpetaSalida, 'subtitulos.srt'), srt.join('\n'), 'utf8');
writeFileSync(
  join(carpetaSalida, 'guion-para-tu-voz.txt'),
  `GUION PARA TU VOZ — Sound Check Pro (duración total: ${Math.round(cursor + plan.cierre.segundos)} s)\n` +
    `Leelo sin apuro: cada bloque tiene que entrar en su tiempo. Los primeros ${plan.titulo.segundos} s son el título y los últimos ${plan.cierre.segundos} s el cierre.\n\n` +
    guion.join('\n'),
  'utf8',
);
console.log(`Listo en ${carpetaSalida}`);
console.log(`Duración: ${Math.round(cursor + plan.cierre.segundos)} s (${plan.escenas.length} escenas)`);
for (const a of avisos) console.log('AVISO: ' + a);
