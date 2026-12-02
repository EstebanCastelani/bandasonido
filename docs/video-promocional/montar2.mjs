// Monta el anuncio vertical (1080x1920, estilo Reels / TikTok / Facebook) de Sound Check Pro
// a partir de las tomas grabadas con grabar.mjs y de anuncio.json.
//
//   node montar2.mjs --tomas tomas --salida "C:\ruta\salida" [--solo sin-audio|subs|voz]
//
// Genera:
//   SoundCheckPro-anuncio-sin-audio.mp4            (sin sonido ni subtítulos; titulares en español)
//   SoundCheckPro-anuncio-subtitulos-<es|en|pt|fr|it>.mp4   (sin sonido, titulares y subtítulos en ese idioma)
//   SoundCheckPro-anuncio-con-voz-<es|en>.mp4      (voz sintética explicando cada escena)
//   subtitulos-<idioma>.srt y guion-de-voz-<idioma>.txt
// Necesita ffmpeg/ffprobe y, para la voz, las voces de Windows (Helena es-ES, Zira en-US).

import { spawnSync } from 'node:child_process';
import { copyFileSync, existsSync, mkdirSync, readFileSync, writeFileSync } from 'node:fs';
import { dirname, join, resolve } from 'node:path';
import { fileURLToPath } from 'node:url';

const aqui = dirname(fileURLToPath(import.meta.url));
const args = process.argv.slice(2);
const opcion = (n, d) => {
  const i = args.indexOf('--' + n);
  return i >= 0 ? args[i + 1] : d;
};
const TOMAS = resolve(opcion('tomas', join(aqui, 'tomas')));
const SALIDA = resolve(opcion('salida', join(aqui, 'salida')));
const SOLO = opcion('solo', 'todo');
const TRAB = join(SALIDA, '_trabajo');
mkdirSync(TRAB, { recursive: true });

const plan = JSON.parse(readFileSync(join(aqui, 'anuncio.json'), 'utf8'));
const W = 1080, H = 1920;
const FONDO1 = '0x0a0e1f', FONDO2 = '0x1d1140', ACENTO = '0x12c2dc';
const CODEC = ['-c:v', 'libx264', '-preset', 'veryfast', '-crf', '20', '-pix_fmt', 'yuv420p', '-r', '30'];

function correr(prog, a, cwd = TRAB) {
  const r = spawnSync(prog, a, { cwd, encoding: 'utf8', maxBuffer: 1 << 27 });
  if (r.status !== 0) throw new Error(`${prog} falló:\n${(r.stderr || '').split('\n').slice(-14).join('\n')}`);
  return r.stdout;
}
for (const f of ['segoeui.ttf', 'segoeuib.ttf']) copyFileSync(join('C:/Windows/Fonts', f), join(TRAB, f));
const logo = resolve(aqui, '..', '..', 'frontend', 'assets', 'images', 'logo.png');
if (existsSync(logo)) copyFileSync(logo, join(TRAB, 'logo.png'));
const texto = (nombre, s) => (writeFileSync(join(TRAB, nombre), s, 'utf8'), nombre);
const envolver = (t, ancho) => {
  const lineas = [];
  for (const parrafo of t.split('\n')) {
    let actual = '';
    for (const p of parrafo.split(' ')) {
      if ((actual + ' ' + p).trim().length > ancho) { lineas.push(actual.trim()); actual = p; } else actual += ' ' + p;
    }
    if (actual.trim()) lineas.push(actual.trim());
  }
  return lineas.join('\n');
};
const duracion = (f) => Number(correr('ffprobe', ['-v', 'error', '-show_entries', 'format=duration', '-of', 'csv=p=0', f]).trim());

// --- Sincronía de las tomas -----------------------------------------------------------
const cacheSync = join(TOMAS, 'sync.json');
let sync = existsSync(cacheSync) ? JSON.parse(readFileSync(cacheSync, 'utf8')) : {};
function inicioDe(toma, tel, profundidad = 0) {
  if (profundidad > 2) throw new Error(`No pude sincronizar ${toma}-${tel}`);
  const k = `${toma}-${tel}`;
  if (sync[k]) return sync[k];
  // En la toma F el sonidista no toca nada que cambie su pantalla antes: arrancó 1,5 s después del músico.
  if (toma === 'F' && tel === 'son') return (sync[k] = inicioDe(toma, 'mus', profundidad + 1) + 1500);
  const info = JSON.parse(readFileSync(join(TOMAS, toma + '.json'), 'utf8'));
  const f = join(TOMAS, `${toma}-${tel}.mp4`);
  let c = NaN;
  for (const umbral of [0.03, 0.01, 0.004]) {
    const r = spawnSync('ffmpeg', ['-hide_banner', '-i', f, '-vf', `select='gt(scene,${umbral})',showinfo`, '-an', '-f', 'null', '-'], { encoding: 'utf8' });
    c = Number((r.stderr.match(/pts_time:([0-9.]+)/) ?? [])[1]);
    if (!Number.isNaN(c)) break;
  }
  // Si en el archivo no hay un cambio de pantalla claro, se usa el otro celular (arrancó 1,5 s antes o después).
  const otroTel = tel === 'son' ? 'mus' : 'son';
  if (info.primerToque[tel] === undefined && !Number.isNaN(c) && info.primerToque[otroTel] !== undefined) {
    // este celular no recibió toques: reacciona a lo que hizo el otro (llega ~0,8 s después)
    sync[k] = info.primerToque[otroTel] + 150 + 800 - c * 1000;
  } else if (Number.isNaN(c)) {
    const otro = tel === 'son' ? 'mus' : 'son';
    sync[k] = inicioDe(toma, otro, profundidad + 1) + (tel === 'son' ? 1500 : -1500);
  } else sync[k] = info.primerToque[tel] + 150 - c * 1000;
  writeFileSync(cacheSync, JSON.stringify(sync));
  return sync[k];
}
function inicioEscena(esc, tel) {
  const info = JSON.parse(readFileSync(join(TOMAS, esc.toma + '.json'), 'utf8'));
  return (info.marcas[esc.marca] - inicioDe(esc.toma, tel)) / 1000 + (esc.inicio ?? 0);
}

// --- Voz sintética (Windows) ----------------------------------------------------------
const VOCES = { es: 'Microsoft Helena Desktop', en: 'Microsoft Zira Desktop' };
function generarVoz(idioma) {
  const lineas = plan.escenas.map((e) => ({ id: e.id, t: e.voz?.[idioma] })).filter((l) => l.t);
  writeFileSync(join(TRAB, `voz_${idioma}.json`), JSON.stringify(lineas), 'utf8');
  const ps = `
Add-Type -AssemblyName System.Speech
$s = New-Object System.Speech.Synthesis.SpeechSynthesizer
$s.SelectVoice('${VOCES[idioma]}')
$s.Rate = 0
$l = Get-Content -Raw -Encoding UTF8 'voz_${idioma}.json' | ConvertFrom-Json
foreach ($x in $l) { $s.SetOutputToWaveFile((Join-Path (Get-Location) ('voz_${idioma}_' + $x.id + '.wav'))); $s.Speak($x.t); $s.SetOutputToNull() }
`;
  writeFileSync(join(TRAB, `voz_${idioma}.ps1`), '\ufeff' + ps, 'utf8');
  correr('powershell', ['-NoProfile', '-ExecutionPolicy', 'Bypass', '-File', `voz_${idioma}.ps1`]);
}

// --- Piezas ---------------------------------------------------------------------------
function fondo(d) {
  return `gradients=s=${W}x${H}:d=${d}:r=30:c0=${FONDO1}:c1=${FONDO2}:x0=0:y0=0:x1=${W}:y1=${H}:speed=0.0001,format=yuv420p`;
}
function tarjeta(nombre, { l1, l2, segundos, grande }, voz) {
  const f1 = texto(`${nombre}_1.txt`, l1);
  const f2 = texto(`${nombre}_2.txt`, l2);
  const tiene = existsSync(join(TRAB, 'logo.png'));
  const yLogo = grande ? 420 : 520;
  const filtro = [
    `${fondo(segundos)}[bg]`,
    tiene ? `movie=logo.png,scale=${grande ? 360 : 300}:-1[lg]` : null,
    tiene ? `[bg][lg]overlay=(W-w)/2:${yLogo}[b1]` : '[bg]null[b1]',
    `[b1]drawtext=fontfile=segoeuib.ttf:textfile=${f1}:fontsize=${grande ? 96 : 92}:fontcolor=white:line_spacing=14:x=(w-text_w)/2:y=${grande ? 870 : 880},` +
      `drawtext=fontfile=segoeui.ttf:textfile=${f2}:fontsize=58:fontcolor=${ACENTO}:x=(w-text_w)/2:y=${grande ? 1230 : 1090},` +
      `fade=t=in:st=0:d=0.3,fade=t=out:st=${segundos - 0.3}:d=0.3[v]`,
  ].filter(Boolean).join(';');
  const salida = `${nombre}.mp4`;
  const a = ['-y'];
  if (voz) a.push('-f', 'lavfi', '-t', String(segundos), '-i', 'anullsrc=r=44100:cl=mono');
  a.push('-filter_complex', filtro, '-map', '[v]');
  if (voz) a.push('-map', '0:a', '-c:a', 'aac', '-b:a', '128k');
  a.push('-t', String(segundos), ...CODEC, salida);
  correr('ffmpeg', a);
  return salida;
}

/** Recorta la pantalla del celular (sin barra de estado ni de navegación) y difumina las zonas que pida la escena. */
function cadenaRecorte(esc, t, i, PW, PH) {
  let c = 'crop=708:1420:6:80';
  const d = esc.difuminar;
  if (d && d.tel === t) {
    d.cajas.forEach(([x, y, w, h], k) => {
      c += `,split=2[a${i}_${k}][b${i}_${k}];[b${i}_${k}]crop=${w}:${h}:${x}:${y},boxblur=luma_radius=24:luma_power=3:chroma_radius=10:chroma_power=2[bl${i}_${k}];[a${i}_${k}][bl${i}_${k}]overlay=${x}:${y}`;
    });
  }
  return c + `,scale=${PW}:${PH}`;
}

function escena(esc, idioma, { subs, voz }) {
  const tels = ['mus', 'son'].filter((t) => esc.celulares.includes(t));
  const vel = esc.vel ?? 1;
  let dur = esc.dur;
  let vozArchivo = null;
  if (voz && esc.voz?.[idioma]) {
    vozArchivo = `voz_${idioma}_${esc.id}.wav`;
    const dv = duracion(vozArchivo) + 0.7;
    if (dv > dur) dur = dv;
  }
  const extra = Math.max(0, dur - esc.dur);
  const PW = tels.length === 2 ? 500 : 560;
  const PH = Math.round((PW * 1420) / 708 / 2) * 2;
  const Y0 = tels.length === 2 ? 400 : 390;
  const xs = tels.length === 2 ? [25, 555] : [(W - PW) / 2];

  const entradas = tels.flatMap((t) => ['-i', resolve(TOMAS, `${esc.toma}-${t}.mp4`)]);
  const partes = [`${fondo(dur)}[bg]`];
  tels.forEach((t, i) => {
    const ini = inicioEscena(esc, t);
    partes.push(
      `[${i}:v]trim=start=${ini.toFixed(3)}:duration=${(esc.dur * vel).toFixed(3)},setpts=(PTS-STARTPTS)/${vel},fps=30,` +
        cadenaRecorte(esc, t, i, PW, PH) + (extra > 0 ? `,tpad=stop_mode=clone:stop_duration=${extra.toFixed(3)}` : '') + `[p${i}]`,
    );
  });
  let ult = 'bg';
  tels.forEach((_, i) => {
    partes.push(`[${ult}][p${i}]overlay=${xs[i]}:${Y0}[o${i}]`);
    ult = `o${i}`;
  });
  const tit = texto(`tit_${idioma}_${esc.id}.txt`, envolver(esc.titular[idioma], 24));
  const dib = [];
  tels.forEach((t, i) => {
    dib.push(`drawbox=x=${xs[i] - 5}:y=${Y0 - 5}:w=${PW + 10}:h=${PH + 10}:color=${ACENTO}@0.7:t=4`);
    const clave = esc.etiquetas?.[t] ?? (esc.id === 'tono' || esc.id === 'biblioteca' ? (t === 'son' ? 'mus2' : t) : t);
    const et = texto(`et_${idioma}_${clave}.txt`, plan.etiquetas[clave][idioma]);
    dib.push(`drawtext=fontfile=segoeuib.ttf:textfile=${et}:fontsize=32:fontcolor=white@0.85:x=${xs[i] + PW / 2}-text_w/2:y=${Y0 + PH + 22}`);
  });
  dib.push(`drawtext=fontfile=segoeuib.ttf:textfile=${tit}:fontsize=72:fontcolor=white:line_spacing=12:x=(w-text_w)/2:y=${Y0 - 40}-text_h`);
  dib.push(`drawbox=x=${(W - 160) / 2}:y=${Y0 - 28}:w=160:h=8:color=${ACENTO}:t=fill`);
  if (subs) {
    const sub = texto(`sub_${idioma}_${esc.id}.txt`, envolver(esc.sub[idioma], 30));
    dib.push(`drawtext=fontfile=segoeuib.ttf:textfile=${sub}:fontsize=50:fontcolor=white:line_spacing=10:box=1:boxcolor=black@0.62:boxborderw=18:x=(w-text_w)/2:y=${H - 150}-text_h`);
  }
  dib.push(`drawtext=fontfile=segoeuib.ttf:text='Sound Check Pro':fontsize=34:fontcolor=${ACENTO}@0.9:x=(w-text_w)/2:y=${H - 100}`);
  dib.push(`fade=t=in:st=0:d=0.25,fade=t=out:st=${(dur - 0.25).toFixed(2)}:d=0.25`);
  partes.push(`[${ult}]${dib.join(',')}[v]`);

  const a = ['-y', ...entradas];
  if (vozArchivo) a.push('-i', vozArchivo);
  const nv = tels.length;
  if (vozArchivo) partes.push(`[${nv}:a]aresample=44100,aformat=channel_layouts=mono,adelay=350,apad=whole_dur=${dur.toFixed(3)}[a]`);
  a.push('-filter_complex', partes.join(';'), '-map', '[v]');
  if (voz) {
    if (vozArchivo) a.push('-map', '[a]');
    else a.push('-f', 'lavfi', '-t', String(dur), '-i', 'anullsrc=r=44100:cl=mono', '-map', `${nv}:a`);
    a.push('-c:a', 'aac', '-b:a', '128k');
  }
  const salida = `esc_${idioma}_${esc.id}_${subs ? 's' : 'n'}${voz ? 'v' : ''}.mp4`;
  a.push('-t', dur.toFixed(3), ...CODEC, salida);
  correr('ffmpeg', a);
  return { salida, dur };
}

function variante(nombreSalida, idioma, { subs, voz }) {
  const piezas = [];
  const tiempos = [];
  const t = plan.titulo;
  piezas.push(tarjeta(`card_t_${idioma}${voz ? 'v' : ''}`, { l1: t.linea1[idioma], l2: t.linea2, segundos: t.segundos, grande: true }, voz));
  let cursor = t.segundos;
  for (const e of plan.escenas) {
    const r = escena(e, idioma, { subs, voz });
    piezas.push(r.salida);
    tiempos.push({ id: e.id, ini: cursor, fin: cursor + r.dur });
    cursor += r.dur;
  }
  const c = plan.cierre;
  piezas.push(tarjeta(`card_c_${idioma}${voz ? 'v' : ''}`, { l1: c.linea1[idioma], l2: c.linea2[idioma], segundos: c.segundos }, voz));
  cursor += c.segundos;
  writeFileSync(join(TRAB, 'lista.txt'), piezas.map((f) => `file '${f}'`).join('\n'), 'utf8');
  correr('ffmpeg', ['-y', '-f', 'concat', '-safe', '0', '-i', 'lista.txt', '-c', 'copy', '-movflags', '+faststart', join(SALIDA, nombreSalida)]);
  console.log(`${nombreSalida}  (${cursor.toFixed(1)} s)`);
  return tiempos;
}

const marca = (s) => {
  const ms = Math.round(s * 1000), d = (n, l = 2) => String(n).padStart(l, '0');
  return `${d(Math.floor(ms / 3600000))}:${d(Math.floor(ms / 60000) % 60)}:${d(Math.floor(ms / 1000) % 60)},${d(ms % 1000, 3)}`;
};

if (SOLO === 'sync') {
  for (const e of plan.escenas) for (const t of e.celulares) console.log(e.id, t, inicioEscena(e, t).toFixed(2));
  process.exit(0);
}
if (SOLO === 'todo' || SOLO === 'sin-audio') variante('SoundCheckPro-anuncio-sin-audio.mp4', 'es', { subs: false, voz: false });
if (SOLO === 'todo' || SOLO === 'subs') {
  for (const idioma of plan.idiomas) {
    const tiempos = variante(`SoundCheckPro-anuncio-subtitulos-${idioma}.mp4`, idioma, { subs: true, voz: false });
    writeFileSync(
      join(SALIDA, `subtitulos-${idioma}.srt`),
      tiempos.map((x, i) => `${i + 1}\n${marca(x.ini + 0.2)} --> ${marca(x.fin - 0.2)}\n${envolver(plan.escenas[i].sub[idioma], 42)}\n`).join('\n'),
      'utf8',
    );
  }
}
if (SOLO === 'todo' || SOLO === 'voz') {
  for (const idioma of ['es', 'en']) {
    generarVoz(idioma);
    const tiempos = variante(`SoundCheckPro-anuncio-con-voz-${idioma}.mp4`, idioma, { subs: false, voz: true });
    writeFileSync(
      join(SALIDA, `guion-de-voz-${idioma}.txt`),
      tiempos.map((x, i) => `[${Math.floor(x.ini / 60)}:${String(Math.floor(x.ini % 60)).padStart(2, '0')}] ${plan.escenas[i].id}\n${plan.escenas[i].voz[idioma]}\n`).join('\n'),
      'utf8',
    );
  }
}
console.log('Listo en', SALIDA);
