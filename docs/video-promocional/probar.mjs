// Prueba del montaje con clips de mentira (no usa ningún celular).
//   node probar.mjs "C:\ruta\carpeta-de-prueba"
// Crea tomas falsas con la forma de una pantalla de celular (1080x2400) para cada
// escena de escenas.json y corre montar.mjs con ellas.

import { spawnSync } from 'node:child_process';
import { mkdirSync, readFileSync } from 'node:fs';
import { dirname, join, resolve } from 'node:path';
import { fileURLToPath } from 'node:url';

const aqui = dirname(fileURLToPath(import.meta.url));
const base = resolve(process.argv[2] ?? join(aqui, 'prueba'));
const tomas = join(base, 'tomas');
const salida = join(base, 'salida');
mkdirSync(tomas, { recursive: true });

const plan = JSON.parse(readFileSync(join(aqui, 'escenas.json'), 'utf8'));
const roles = ['musico', 'sonidista', 'cantante'];

plan.escenas.forEach((esc, i) => {
  const nn = String(i + 1).padStart(2, '0');
  roles.forEach((rol, r) => {
    const archivo = join(tomas, `${nn}-${esc.id}-${rol}.mp4`);
    const x = spawnSync(
      'ffmpeg',
      ['-y', '-f', 'lavfi', '-i', `testsrc2=s=1080x2400:r=30:d=${esc.duracion + 2}`, '-vf', `hue=h=${r * 120 + i * 20}`, '-c:v', 'libx264', '-pix_fmt', 'yuv420p', '-preset', 'ultrafast', archivo],
      { encoding: 'utf8' },
    );
    if (x.status !== 0) throw new Error(x.stderr.split('\n').slice(-8).join('\n'));
  });
});
console.log('Tomas de prueba listas, montando…');
const m = spawnSync('node', [join(aqui, 'montar.mjs'), '--tomas', tomas, '--salida', salida], { encoding: 'utf8' });
console.log(m.stdout);
if (m.status !== 0) {
  console.error(m.stderr);
  process.exit(1);
}
