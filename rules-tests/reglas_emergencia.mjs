// Genera `firestore.emergencia.rules` a partir de `firestore.rules`: las mismas
// reglas de lectura, pero sin ninguna escritura (crear, actualizar ni borrar).
// Sirve para frenar a quien esté escribiendo basura en la base sin dejar de
// mostrar lo que ya está cargado. Ver docs/emergencias.md.
//
//   cd rules-tests && node reglas_emergencia.mjs
//
// Una prueba (emergencia.test.mjs) comprueba que el archivo generado esté al día.
import { readFileSync, writeFileSync } from 'node:fs';
import { dirname, join } from 'node:path';
import { fileURLToPath } from 'node:url';

const LECTURA = new Set(['get', 'list', 'read']);

/** Quita de cada `allow` los métodos de escritura; si no queda ninguno, quita la línea entera. */
export function soloLectura(texto) {
  const sinCRLF = texto.split('\r\n').join('\n');
  const reglas = sinCRLF.replace(/([ \t]*)allow\s+([a-z, \t]+?)\s*:([^;]*);[ \t]*\n?/g, (todo, sangria, metodos, condicion) => {
    const lista = metodos.split(',').map((m) => m.trim()).filter(Boolean);
    const lectura = lista.filter((m) => LECTURA.has(m));
    if (lectura.length === lista.length) return todo;
    if (lectura.length === 0) return '';
    return `${sangria}allow ${lectura.join(', ')}:${condicion};\n`;
  });
  return (
    '// MODO EMERGENCIA (solo lectura). GENERADO por rules-tests/reglas_emergencia.mjs a\n' +
    '// partir de firestore.rules: no editar a mano. Ver docs/emergencias.md.\n' +
    reglas
  );
}

const raiz = join(dirname(fileURLToPath(import.meta.url)), '..');
export const archivoEmergencia = join(raiz, 'firestore.emergencia.rules');

export function generar() {
  return soloLectura(readFileSync(join(raiz, 'firestore.rules'), 'utf8'));
}

if (process.argv[1] && fileURLToPath(import.meta.url) === process.argv[1]) {
  writeFileSync(archivoEmergencia, generar());
  console.log('firestore.emergencia.rules generado');
}
