// Reglas de emergencia (firestore.emergencia.rules): lo mismo que firestore.rules
// pero sin escrituras. Se comprueba que el archivo esté al día, que se siga
// leyendo solo lo que ya se leía y que no se pueda escribir nada.
import { after, before, describe, it } from 'node:test';
import assert from 'node:assert/strict';
import { readFileSync } from 'node:fs';
import {
  assertFails,
  assertSucceeds,
  initializeTestEnvironment,
} from '@firebase/rules-unit-testing';
import { collection, deleteDoc, doc, getDoc, getDocs, query, setDoc, updateDoc, where } from 'firebase/firestore';
import { archivoEmergencia, generar, soloLectura } from './reglas_emergencia.mjs';

const SALA = 'ABCD2345';
const GRUPO = 'g1';

describe('generador', () => {
  it('quita las escrituras y deja las lecturas tal cual', () => {
    const origen = `service cloud.firestore {
  match /a/{x} {
    allow read, write: if request.auth != null;
    allow create, update: if true;
    allow delete: if request.auth.uid == x;
    allow get: if
        true;
    allow list, delete: if false;
  }
}
`;
    const r = soloLectura(origen);
    assert.match(r, /allow read: if request\.auth != null;/);
    assert.match(r, /allow get: if\s+true;/);
    assert.match(r, /allow list: if false;/);
    assert.doesNotMatch(r, /create|update|delete|write/);
  });

  it('firestore.emergencia.rules está al día con firestore.rules', () => {
    assert.equal(
      readFileSync(archivoEmergencia, 'utf8'),
      generar(),
      'Falta regenerarlo: cd rules-tests && node reglas_emergencia.mjs',
    );
  });
});

describe('reglas de emergencia en el emulador', () => {
  let entorno;
  before(async () => {
    entorno = await initializeTestEnvironment({
      projectId: 'demo-emergencia',
      firestore: { rules: readFileSync(archivoEmergencia, 'utf8') },
    });
    await entorno.withSecurityRulesDisabled(async (contexto) => {
      const d = contexto.firestore();
      await setDoc(doc(d, `salas/${SALA}/pedidos/p1`), { sala_id: SALA, nombre: 'Ana', rol: 'Voz', pedido: 'Más voz', atendido: false });
      await setDoc(doc(d, `salas/${SALA}/setlist/t1`), { titulo: 'Tema' });
      await setDoc(doc(d, `grupos/${GRUPO}`), { nombre: 'Alabanza', duenoUid: 'dueno', editores: [], columnas: [] });
      await setDoc(doc(d, `grupos/${GRUPO}/reuniones/r1`), { fecha: '2026-12-12', filas: [] });
      await setDoc(doc(d, `usuarios/u1`), { nombre: 'Ana', esPro: false });
    });
  });
  after(async () => {
    await entorno.cleanup();
  });

  const cuenta = (uid, extra = {}) =>
    entorno.authenticatedContext(uid, { firebase: { sign_in_provider: 'google.com' }, email: `${uid}@gmail.com`, email_verified: true, ...extra }).firestore();

  it('se sigue leyendo lo de siempre', async () => {
    const u1 = cuenta('u1');
    await assertSucceeds(getDoc(doc(u1, `salas/${SALA}/pedidos/p1`)));
    await assertSucceeds(getDoc(doc(u1, `salas/${SALA}/setlist/t1`)));
    await assertSucceeds(getDoc(doc(u1, 'usuarios/u1')));
    await assertSucceeds(getDoc(doc(cuenta('dueno'), `grupos/${GRUPO}`)));
    await assertSucceeds(getDocs(query(collection(cuenta('dueno'), 'grupos'), where('duenoUid', '==', 'dueno'))));
  });

  it('lo que estaba cerrado sigue cerrado', async () => {
    await assertFails(getDoc(doc(cuenta('extrano'), `grupos/${GRUPO}`)));
    await assertFails(getDoc(doc(cuenta('extrano'), 'usuarios/u1')));
    await assertFails(getDoc(doc(entorno.unauthenticatedContext().firestore(), `salas/${SALA}/pedidos/p1`)));
  });

  it('no se puede escribir nada', async () => {
    const u1 = cuenta('u1');
    const dueno = cuenta('dueno');
    await assertFails(setDoc(doc(u1, `salas/${SALA}/pedidos/p2`), { sala_id: SALA, nombre: 'Ana', rol: 'Voz', pedido: 'Hola', atendido: false, urgente: false, respuesta: '' }));
    await assertFails(updateDoc(doc(u1, `salas/${SALA}/pedidos/p1`), { atendido: true }));
    await assertFails(deleteDoc(doc(u1, `salas/${SALA}/pedidos/p1`)));
    await assertFails(setDoc(doc(u1, `salas/${SALA}/setlist/t2`), { titulo: 'Otro' }));
    await assertFails(setDoc(doc(u1, `salas/${SALA}/mensajes/m1`), { texto: 'hola' }));
    await assertFails(setDoc(doc(u1, 'usuarios/u1/mis_salas/ZZZZ2345'), { nombre: 'x' }));
    await assertFails(setDoc(doc(u1, 'usuarios/u1'), { nombre: 'Ana', esPro: false }));
    await assertFails(updateDoc(doc(dueno, `grupos/${GRUPO}`), { aviso: 'x' }));
    await assertFails(setDoc(doc(dueno, `grupos/${GRUPO}/reuniones/r2`), { fecha: '2026-12-13', filas: [] }));
    await assertFails(deleteDoc(doc(dueno, `grupos/${GRUPO}`)));
  });
});
