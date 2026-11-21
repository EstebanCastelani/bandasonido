// Calcula la sincronía de una toma y arma una hoja de contactos por escena para revisarla.
//   node revisar.mjs <carpeta-de-tomas> A
import { spawnSync } from 'node:child_process';
import { readFileSync } from 'node:fs';
import { join, resolve } from 'node:path';
const dir = resolve(process.argv[2]); const toma = process.argv[3];
const info = JSON.parse(readFileSync(join(dir, toma + '.json'), 'utf8'));
const primerCambio = (f) => {
  const r = spawnSync('ffmpeg', ['-hide_banner', '-i', f, '-vf', "select='gt(scene,0.03)',showinfo", '-an', '-f', 'null', '-'], { encoding: 'utf8' });
  return Number((r.stderr.match(/pts_time:([0-9.]+)/) ?? [])[1]);
};
const inicio = {};
for (const [t, f] of Object.entries(info.archivos)) {
  const c = primerCambio(f);
  inicio[t] = info.primerToque[t] + 150 - c * 1000; // instante absoluto en que empieza el archivo
  console.log(t, 'primer cambio en el archivo:', c.toFixed(2), 's');
}
const marcas = Object.entries(info.marcas);
marcas.forEach(([nombre, abs], i) => {
  const sig = marcas[i + 1]?.[1]; if (!sig) return;
  for (const [t, f] of Object.entries(info.archivos)) {
    const ini = (abs - inicio[t]) / 1000, dur = (sig - abs) / 1000;
    console.log(nombre, t, 'desde', ini.toFixed(1), 'dura', dur.toFixed(1));
    spawnSync('ffmpeg', ['-y', '-loglevel', 'error', '-ss', String(Math.max(0, ini)), '-t', String(dur), '-i', f, '-vf', `fps=${6 / dur},scale=150:-1,tile=6x1`, '-frames:v', '1', join(dir, `rev_${nombre}_${t}.png`)]);
  }
  spawnSync('ffmpeg', ['-y', '-loglevel', 'error', '-i', join(dir, `rev_${nombre}_son.png`), '-i', join(dir, `rev_${nombre}_mus.png`), '-filter_complex', 'vstack', join(dir, `rev_${nombre}.png`)]);
});
