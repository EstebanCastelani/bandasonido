// Pruebas de las reglas de Firestore con el emulador (ver README.md).
//
// Prueban `firestore.rules` contra el emulador: acceso a salas, perfiles,
// cronograma y la validación de la forma y el tamaño de los pedidos.
import { after, before, describe, it } from 'node:test';
import assert from 'node:assert/strict';
import { readFileSync } from 'node:fs';
import { fileURLToPath } from 'node:url';
import { dirname, join } from 'node:path';
import {
  assertFails,
  assertSucceeds,
  initializeTestEnvironment,
} from '@firebase/rules-unit-testing';
import {
  collection,
  deleteDoc,
  doc,
  getDoc,
  getDocs,
  query,
  setDoc,
  serverTimestamp,
  Timestamp,
  updateDoc,
  where,
} from 'firebase/firestore';

const raiz = join(dirname(fileURLToPath(import.meta.url)), '..');
const SALA = 'ABCD2345';

/** Un pedido como lo crea la app (`PedidosService.enviarPedido`). */
const pedidoValido = (cambios = {}) => ({
  sala_id: SALA,
  nombre: 'Ana',
  rol: 'Vocalista',
  pedido: 'Más voz en mi retorno',
  atendido: false,
  urgente: false,
  respuesta: '',
  createdAt: serverTimestamp(),
  ...cambios,
});

const sesion = {
  anonima: ['anon1', { firebase: { sign_in_provider: 'anonymous' } }],
  real: ['u1', { firebase: { sign_in_provider: 'password' } }],
  otra: ['u2', { firebase: { sign_in_provider: 'password' } }],
};

function personas(entorno) {
  return {
    anonimo: entorno.authenticatedContext(...sesion.anonima).firestore(),
    // Otra cuenta registrada de la sala (mismo uid que la anónima, para
    // reutilizar los datos de prueba).
    musico: entorno.authenticatedContext('anon1', { firebase: { sign_in_provider: 'google.com' } }).firestore(),
    usuario: entorno.authenticatedContext(...sesion.real).firestore(),
    otro: entorno.authenticatedContext(...sesion.otra).firestore(),
    sinSesion: entorno.unauthenticatedContext().firestore(),
  };
}

/** Crea un documento saltando las reglas (para preparar la prueba). */
async function sembrar(entorno, ruta, datos) {
  await entorno.withSecurityRulesDisabled(async (contexto) => {
    await setDoc(doc(contexto.firestore(), ruta), datos);
  });
}

const juegos = [
  { nombre: 'reglas (firestore.rules)', archivo: 'firestore.rules', proyecto: 'demo-actual' },
];

for (const juego of juegos) {
  describe(juego.nombre, () => {
    let entorno;
    let p;

    before(async () => {
      entorno = await initializeTestEnvironment({
        projectId: juego.proyecto,
        firestore: { rules: readFileSync(join(raiz, juego.archivo), 'utf8') },
      });
    });
    after(async () => {
      await entorno.cleanup();
    });
    // Cada prueba arranca sin datos.
    const limpiar = async () => {
      await entorno.clearFirestore();
      p = personas(entorno);
    };

    describe('sala: pedidos, setlist y secuencias', () => {
      it('sin sesión no se puede leer ni escribir', async () => {
        await limpiar();
        await assertFails(getDoc(doc(p.sinSesion, `salas/${SALA}/pedidos/x`)));
        await assertFails(setDoc(doc(p.sinSesion, `salas/${SALA}/pedidos/x`), pedidoValido()));
        await assertFails(getDoc(doc(p.sinSesion, `salas/${SALA}/setlist/x`)));
        await assertFails(setDoc(doc(p.sinSesion, `salas/${SALA}/secuencias/x`), { titulo: 'a' }));
      });

      it('ya no hay modo invitado: una sesión anónima no entra a las salas ni lee repertorios', async () => {
        await limpiar();
        await sembrar(entorno, `salas/${SALA}/pedidos/x`, { ...pedidoValido(), createdAt: new Date() });
        await sembrar(entorno, 'usuarios/u1/mi_repertorio/c1', { titulo: 'Tema' });
        await assertFails(getDoc(doc(p.anonimo, `salas/${SALA}/pedidos/x`)));
        await assertFails(setDoc(doc(p.anonimo, `salas/${SALA}/pedidos/y`), pedidoValido()));
        await assertFails(deleteDoc(doc(p.anonimo, `salas/${SALA}/pedidos/x`)));
        await assertFails(setDoc(doc(p.anonimo, `salas/${SALA}/setlist/t1`), { titulo: 'Tema', orden: 0 }));
        await assertFails(getDocs(collection(p.anonimo, `salas/${SALA}/secuencias`)));
        await assertFails(getDocs(collection(p.anonimo, `salas/${SALA}/miembros`)));
        await assertFails(getDocs(collection(p.anonimo, `salas/${SALA}/monitoreo`)));
        await assertFails(getDoc(doc(p.anonimo, `salas/${SALA}/escenario/principal`)));
        await assertFails(getDoc(doc(p.anonimo, 'usuarios/u1/mi_repertorio/c1')));
      });

      it('setlist, secuencias y miembros: textos acotados y enlaces solo https', async () => {
        await limpiar();
        const tema = `salas/${SALA}/setlist/t1`;
        await assertSucceeds(setDoc(doc(p.usuario, tema), { titulo: 'Tema', orden: 0, pdfUrl: 'https://ejemplo.com/a.pdf', subidoPor: 'Ana' }));
        await assertSucceeds(updateDoc(doc(p.usuario, tema), { cifradoTexto: 'C G Am F', notaSonido: 'subir' }));
        await assertFails(updateDoc(doc(p.usuario, tema), { titulo: 'x'.repeat(301) }));
        await assertFails(updateDoc(doc(p.usuario, tema), { pdfUrl: 'http://ejemplo.com/a.pdf' }));
        await assertFails(updateDoc(doc(p.usuario, tema), { pdfUrl: 'javascript:alert(1)' }));
        await assertFails(updateDoc(doc(p.usuario, tema), { cifradoTexto: 'x'.repeat(200001) }));
        const pista = `salas/${SALA}/secuencias/s1`;
        await assertSucceeds(setDoc(doc(p.usuario, pista), { titulo: 'Pista', audioUrl: 'https://ejemplo.com/a.mp3', orden: 0 }));
        await assertFails(updateDoc(doc(p.usuario, pista), { audioUrl: 'file:///etc/hosts' }));
        const yo = `salas/${SALA}/miembros/u1`;
        await assertSucceeds(setDoc(doc(p.usuario, yo), { nombre: 'Ana', ultimaConexion: serverTimestamp() }));
        await assertFails(setDoc(doc(p.usuario, yo), { nombre: 'x'.repeat(201) }));
        await assertFails(setDoc(doc(p.usuario, yo), { nombre: 'Ana', extra: 'y' }));
        await assertSucceeds(deleteDoc(doc(p.usuario, yo)));
      });

      it('una cuenta registrada puede mandar y leer pedidos', async () => {
        await limpiar();
        await assertSucceeds(setDoc(doc(p.musico, `salas/${SALA}/pedidos/x`), pedidoValido()));
        await assertSucceeds(getDoc(doc(p.musico, `salas/${SALA}/pedidos/x`)));
      });

      it('un invitado anónimo puede usar el setlist y las secuencias de la sala', async () => {
        await limpiar();
        await assertSucceeds(setDoc(doc(p.musico, `salas/${SALA}/setlist/t1`), { titulo: 'Tema', orden: 0 }));
        await assertSucceeds(updateDoc(doc(p.musico, `salas/${SALA}/setlist/t1`), { estado: 'tocado' }));
        await assertSucceeds(setDoc(doc(p.musico, `salas/${SALA}/secuencias/s1`), { titulo: 'Pista' }));
      });

      it('atender, responder y marcar como visto un pedido', async () => {
        await limpiar();
        await sembrar(entorno, `salas/${SALA}/pedidos/x`, { ...pedidoValido(), createdAt: new Date() });
        const ref = doc(p.usuario, `salas/${SALA}/pedidos/x`);
        await assertSucceeds(updateDoc(ref, { visto: true }));
        await assertSucceeds(updateDoc(ref, { respuesta: 'Listo, subí el volumen' }));
        await assertSucceeds(updateDoc(ref, { atendido: true }));
      });

      it('Deshacer: borrar un pedido ya visto y volver a crearlo completo', async () => {
        await limpiar();
        const original = { ...pedidoValido(), createdAt: new Date(), visto: true, respuesta: 'ok' };
        await sembrar(entorno, `salas/${SALA}/pedidos/x`, original);
        const ref = doc(p.usuario, `salas/${SALA}/pedidos/x`);
        const antes = (await assertSucceeds(getDoc(ref))).data();
        await assertSucceeds(deleteDoc(ref));
        await assertSucceeds(setDoc(ref, antes));
      });

      it('borrar un pedido', async () => {
        await limpiar();
        await sembrar(entorno, `salas/${SALA}/pedidos/x`, { ...pedidoValido(), createdAt: new Date() });
        await assertSucceeds(deleteDoc(doc(p.musico, `salas/${SALA}/pedidos/x`)));
      });
    });

    describe('miembros de la sala (presencia)', () => {
      it('un usuario real registra su propia presencia', async () => {
        await limpiar();
        await assertSucceeds(setDoc(doc(p.usuario, `salas/${SALA}/miembros/u1`), { nombre: 'Ana' }));
      });
      it('no se puede registrar la presencia de otro', async () => {
        await limpiar();
        await assertFails(setDoc(doc(p.otro, `salas/${SALA}/miembros/u1`), { nombre: 'Ana' }));
      });
      it('un anónimo no puede registrar presencia ni leerla', async () => {
        await limpiar();
        await assertFails(setDoc(doc(p.anonimo, `salas/${SALA}/miembros/anon1`), { nombre: 'X' }));
        await sembrar(entorno, `salas/${SALA}/miembros/u1`, { nombre: 'Ana' });
        await assertFails(getDoc(doc(p.anonimo, `salas/${SALA}/miembros/u1`)));
      });
    });

    describe('presentes y mensajes de la consola', () => {
      const pres = (uid, nombre, extra = {}) => ({ nombre, rol: 'Guitarra', uid, clave: nombre.trim().toLowerCase(), ultimaConexion: serverTimestamp(), ...extra });
      it('cada persona (incluso anónima) anota su presencia con su nombre', async () => {
        await limpiar();
        await assertSucceeds(setDoc(doc(p.musico, `salas/${SALA}/presentes/lu`), pres('anon1', 'Lu')));
      });
      it('no se puede anotar con el uid de otro, con otra clave o con campos de más', async () => {
        await limpiar();
        await assertFails(setDoc(doc(p.otro, `salas/${SALA}/presentes/lu`), pres('u1', 'Lu')));
        await assertFails(setDoc(doc(p.musico, `salas/${SALA}/presentes/otra`), pres('anon1', 'Lu')));
        await assertFails(setDoc(doc(p.musico, `salas/${SALA}/presentes/lu`), pres('anon1', 'Lu', { esPro: true })));
        await assertFails(setDoc(doc(p.musico, `salas/${SALA}/presentes/x`), pres('anon1', '', { clave: 'x' })));
      });
      it('dos personas NO pueden tener el mismo nombre en la sala', async () => {
        await limpiar();
        await assertSucceeds(setDoc(doc(p.musico, `salas/${SALA}/presentes/lu`), pres('anon1', 'Lu')));
        await assertFails(setDoc(doc(p.usuario, `salas/${SALA}/presentes/lu`), pres('u1', 'Lu')));
      });
      it('quien ya tiene el nombre lo puede refrescar al volver a entrar', async () => {
        await limpiar();
        await assertSucceeds(setDoc(doc(p.musico, `salas/${SALA}/presentes/lu`), pres('anon1', 'Lu')));
        await assertSucceeds(setDoc(doc(p.musico, `salas/${SALA}/presentes/lu`), pres('anon1', 'Lu')));
      });
      it('si el dueño no se conecta hace más de 12 horas, otra persona toma el nombre', async () => {
        await limpiar();
        const hace13h = new Date(Date.now() - 13 * 3600 * 1000);
        await sembrar(entorno, `salas/${SALA}/presentes/lu`, { nombre: 'Lu', rol: 'Guitarra', uid: 'anon1', clave: 'lu', ultimaConexion: hace13h });
        await assertSucceeds(setDoc(doc(p.usuario, `salas/${SALA}/presentes/lu`), pres('u1', 'Lu')));
        await limpiar();
        const hace1h = new Date(Date.now() - 3600 * 1000);
        await sembrar(entorno, `salas/${SALA}/presentes/lu`, { nombre: 'Lu', rol: 'Guitarra', uid: 'anon1', clave: 'lu', ultimaConexion: hace1h });
        await assertFails(setDoc(doc(p.usuario, `salas/${SALA}/presentes/lu`), pres('u1', 'Lu')));
      });
      it('quien se va libera su nombre; otro no puede borrarlo', async () => {
        await limpiar();
        await sembrar(entorno, `salas/${SALA}/presentes/lu`, { nombre: 'Lu', rol: 'Guitarra', uid: 'anon1', clave: 'lu', ultimaConexion: new Date() });
        await assertFails(deleteDoc(doc(p.otro, `salas/${SALA}/presentes/lu`)));
        await assertSucceeds(deleteDoc(doc(p.musico, `salas/${SALA}/presentes/lu`)));
      });
      it('con la sala y sesión se leen los presentes; sin sesión no', async () => {
        await limpiar();
        await sembrar(entorno, `salas/${SALA}/presentes/ana`, { nombre: 'Ana', uid: 'u1', clave: 'ana', ultimaConexion: new Date() });
        await assertSucceeds(getDoc(doc(p.musico, `salas/${SALA}/presentes/ana`)));
        await assertFails(getDoc(doc(p.sinSesion, `salas/${SALA}/presentes/ana`)));
      });
      it('la consola escribe un mensaje a todos o a uno', async () => {
        await limpiar();
        await assertSucceeds(setDoc(doc(p.musico, `salas/${SALA}/mensajes/m1`), { texto: 'Pasamos al tema 3', para: 'todos', createdAt: serverTimestamp() }));
        await assertSucceeds(setDoc(doc(p.usuario, `salas/${SALA}/mensajes/m2`), { texto: 'Subí la guitarra', para: 'Lu', createdAt: serverTimestamp() }));
      });
      it('un mensaje vacío, larguísimo, con campos de más o sin sesión se rechaza', async () => {
        await limpiar();
        await assertFails(setDoc(doc(p.musico, `salas/${SALA}/mensajes/m1`), { texto: '', para: 'todos', createdAt: serverTimestamp() }));
        await assertFails(setDoc(doc(p.musico, `salas/${SALA}/mensajes/m1`), { texto: 'x'.repeat(301), para: 'todos', createdAt: serverTimestamp() }));
        await assertFails(setDoc(doc(p.musico, `salas/${SALA}/mensajes/m1`), { texto: 'hola', para: 'todos', createdAt: serverTimestamp(), extra: 1 }));
        await assertFails(setDoc(doc(p.sinSesion, `salas/${SALA}/mensajes/m1`), { texto: 'hola', para: 'todos', createdAt: serverTimestamp() }));
      });
      it('los mensajes se leen con sesión y no se pueden editar', async () => {
        await limpiar();
        await sembrar(entorno, `salas/${SALA}/mensajes/m1`, { texto: 'hola', para: 'todos', createdAt: new Date() });
        await assertSucceeds(getDoc(doc(p.musico, `salas/${SALA}/mensajes/m1`)));
        await assertFails(setDoc(doc(p.musico, `salas/${SALA}/mensajes/m1`), { texto: 'otro', para: 'todos', createdAt: serverTimestamp() }));
        await assertFails(getDoc(doc(p.sinSesion, `salas/${SALA}/mensajes/m1`)));
      });
    });

    describe('perfil de usuario', () => {
      it('solo se lee el propio perfil', async () => {
        await limpiar();
        await sembrar(entorno, 'usuarios/u1', { nombre: 'Ana', esPro: false });
        await assertSucceeds(getDoc(doc(p.usuario, 'usuarios/u1')));
        await assertFails(getDoc(doc(p.otro, 'usuarios/u1')));
        await assertFails(getDoc(doc(p.anonimo, 'usuarios/u1')));
      });
      it('nace con esPro en false: nadie se otorga la versión paga', async () => {
        await limpiar();
        await assertSucceeds(setDoc(doc(p.usuario, 'usuarios/u1'), { nombre: 'Ana', esPro: false }));
        await assertFails(setDoc(doc(p.otro, 'usuarios/u2'), { nombre: 'Beto', esPro: true }));
      });
      it('un anónimo no puede crear perfil', async () => {
        await limpiar();
        await assertFails(setDoc(doc(p.anonimo, 'usuarios/anon1'), { nombre: 'X', esPro: false }));
      });
      it('al actualizar el perfil no se puede cambiar esPro', async () => {
        await limpiar();
        await sembrar(entorno, 'usuarios/u1', { nombre: 'Ana', esPro: false });
        const ref = doc(p.usuario, 'usuarios/u1');
        await assertSucceeds(updateDoc(ref, { nombre: 'Ana María' }));
        await assertFails(updateDoc(ref, { esPro: true }));
      });
      it('un perfil antiguo sin esPro admite otros updates sin auto-otorgarse Pro', async () => {
        await limpiar();
        await sembrar(entorno, 'usuarios/u1', { nombre: 'Ana', rol: 'Vocalista' });
        const ref = doc(p.usuario, 'usuarios/u1');
        await assertSucceeds(updateDoc(ref, { guiaVista: true }));
        await assertFails(updateDoc(ref, { esPro: true }));
      });
      it('el dueño guarda el orden de su inicio y su menú; otro no', async () => {
        await limpiar();
        await sembrar(entorno, 'usuarios/u1', { nombre: 'Ana', esPro: false });
        await assertSucceeds(updateDoc(doc(p.usuario, 'usuarios/u1'), { accesosMenu: ['frases'], accesosInicio: ['salas', 'cronograma'] }));
        await assertFails(updateDoc(doc(p.otro, 'usuarios/u1'), { accesosInicio: ['x'] }));
      });
      it('el dueño guarda sus fuentes de pedidos; otro no puede tocarlas', async () => {
        await limpiar();
        await sembrar(entorno, 'usuarios/u1', { nombre: 'Ana', esPro: false });
        await assertSucceeds(updateDoc(doc(p.usuario, 'usuarios/u1'), { fuentesPedido: ['Voz', 'Violín'] }));
        await assertFails(updateDoc(doc(p.otro, 'usuarios/u1'), { fuentesPedido: ['Hack'] }));
        await assertFails(updateDoc(doc(p.anonimo, 'usuarios/u1'), { fuentesPedido: ['Hack'] }));
      });
      it('el dueño borra su perfil; otro no', async () => {
        await limpiar();
        await sembrar(entorno, 'usuarios/u1', { nombre: 'Ana', esPro: false });
        await assertFails(deleteDoc(doc(p.otro, 'usuarios/u1')));
        await assertSucceeds(deleteDoc(doc(p.usuario, 'usuarios/u1')));
      });
    });

    describe('datos del usuario (frases, repertorio, secuencias, salas)', () => {
      for (const coleccion of ['frases', 'mis_secuencias', 'mis_salas']) {
        it(`${coleccion}: solo el dueño con cuenta real`, async () => {
          await limpiar();
          await sembrar(entorno, `usuarios/u1/${coleccion}/a`, { texto: 'x' });
          await assertSucceeds(getDoc(doc(p.usuario, `usuarios/u1/${coleccion}/a`)));
          await assertSucceeds(setDoc(doc(p.usuario, `usuarios/u1/${coleccion}/b`), { texto: 'y' }));
          await assertFails(getDoc(doc(p.otro, `usuarios/u1/${coleccion}/a`)));
          await assertFails(setDoc(doc(p.otro, `usuarios/u1/${coleccion}/c`), { texto: 'z' }));
          await assertFails(getDoc(doc(p.anonimo, `usuarios/u1/${coleccion}/a`)));
        });
      }

      it('mi_repertorio: lo lee una cuenta registrada, lo escribe solo su dueño', async () => {
        await limpiar();
        await sembrar(entorno, 'usuarios/u1/mi_repertorio/c1', { titulo: 'Tema' });
        await assertFails(getDoc(doc(p.anonimo, 'usuarios/u1/mi_repertorio/c1')));
        await assertSucceeds(getDoc(doc(p.otro, 'usuarios/u1/mi_repertorio/c1')));
        await assertFails(getDoc(doc(p.sinSesion, 'usuarios/u1/mi_repertorio/c1')));
        await assertSucceeds(setDoc(doc(p.usuario, 'usuarios/u1/mi_repertorio/c2'), { titulo: 'Otro' }));
        await assertFails(setDoc(doc(p.otro, 'usuarios/u1/mi_repertorio/c3'), { titulo: 'Ajeno' }));
        await assertFails(setDoc(doc(p.anonimo, 'usuarios/u1/mi_repertorio/c4'), { titulo: 'Anon' }));
      });
    });

    describe('Pro gratis por mail y administradores', () => {
      const conMail = (mail, verificado = true, uid = 'u1') =>
        entorno
          .authenticatedContext(uid, {
            email: mail,
            email_verified: verificado,
            firebase: { sign_in_provider: 'google.com' },
          })
          .firestore();
      const admin = () => conMail('dueno@mail.com', true, 'adm1');

      async function conAdmin() {
        await limpiar();
        await sembrar(entorno, 'admins/adm1', { creado: true });
        await sembrar(entorno, 'pro_gratis/ana@mail.com', { email: 'ana@mail.com' });
      }

      it('el administrador agrega, lista y quita mails', async () => {
        await conAdmin();
        await assertSucceeds(setDoc(doc(admin(), 'pro_gratis/beto@mail.com'), { email: 'beto@mail.com' }));
        await assertSucceeds(getDocs(collection(admin(), 'pro_gratis')));
        await assertSucceeds(deleteDoc(doc(admin(), 'pro_gratis/beto@mail.com')));
      });
      it('una persona lee solo el documento de su propio mail', async () => {
        await conAdmin();
        await assertSucceeds(getDoc(doc(conMail('Ana@Mail.com'), 'pro_gratis/ana@mail.com')));

        await assertFails(getDoc(doc(conMail('otra@mail.com', true, 'u9'), 'pro_gratis/ana@mail.com')));
      });
      it('con el mail sin verificar no se lee ni el propio', async () => {
        await conAdmin();
        await assertFails(getDoc(doc(conMail('ana@mail.com', false), 'pro_gratis/ana@mail.com')));
      });
      it('nadie que no sea administrador lista ni escribe', async () => {
        await conAdmin();
        const ana = conMail('ana@mail.com');
        await assertFails(getDocs(collection(ana, 'pro_gratis')));
        await assertFails(setDoc(doc(ana, 'pro_gratis/ana2@mail.com'), { email: 'x' }));
        await assertFails(deleteDoc(doc(ana, 'pro_gratis/ana@mail.com')));
        await assertFails(getDoc(doc(p.anonimo, 'pro_gratis/ana@mail.com')));
        await assertFails(getDoc(doc(p.sinSesion, 'pro_gratis/ana@mail.com')));
      });
      it('admins: cada cuenta ve solo su propio documento y nadie escribe', async () => {
        await conAdmin();
        await assertSucceeds(getDoc(doc(admin(), 'admins/adm1')));
        await assertFails(getDoc(doc(conMail('ana@mail.com'), 'admins/adm1')));
        await assertFails(setDoc(doc(conMail('ana@mail.com'), 'admins/u1'), { creado: true }));
        await assertFails(setDoc(doc(admin(), 'admins/adm2'), { creado: true }));
        await assertFails(getDocs(collection(admin(), 'admins')));
      });
    });

    describe('tono: solo con Pro (o abierto a todos en el modo lanzamiento)', () => {
      // Con tonoAbierto() en true (lanzamiento) una cuenta sin Pro también cambia el tono;
      // con false se vuelve a exigir Pro. Las pruebas leen el interruptor de las reglas.
      const tonoAbierto = /function tonoAbierto\(\)\s*\{\s*return true;/.test(readFileSync(join(raiz, juego.archivo), 'utf8'));
      const sinPro = (promesa) => (tonoAbierto ? assertSucceeds(promesa) : assertFails(promesa));
      const ctx = (uid, extra = {}, proveedor = 'google.com') =>
        entorno
          .authenticatedContext(uid, { firebase: { sign_in_provider: proveedor }, ...extra })
          .firestore();
      const gratis = () => ctx('free1', { email: 'gratis@mail.com', email_verified: true });
      const proPerfil = () => ctx('pro1', { email: 'pro@mail.com', email_verified: true });
      const proLista = () => ctx('pro2', { email: 'Lista@Mail.com', email_verified: true });
      const proListaSinVerificar = () => ctx('pro3', { email: 'lista@mail.com', email_verified: false });
      const setlist = `salas/${SALA}/setlist/t1`;
      const secuencia = `salas/${SALA}/secuencias/s1`;

      async function preparar() {
        await limpiar();
        await sembrar(entorno, 'usuarios/pro1', { esPro: true, nombre: 'Pro' });
        await sembrar(entorno, 'usuarios/free1', { esPro: false, nombre: 'Gratis' });
        await sembrar(entorno, 'pro_gratis/lista@mail.com', { email: 'lista@mail.com' });
        await sembrar(entorno, setlist, { titulo: 'Tema', orden: 0, transposicion: 0, estado: 'pendiente' });
        await sembrar(entorno, secuencia, { titulo: 'Pista', semitonos: 0, tempoPorcentaje: 100, volumenPorcentaje: 100 });
      }

      it('con Pro (perfil o lista) se cambia el tono del cifrado', async () => {
        await preparar();
        await assertSucceeds(updateDoc(doc(proPerfil(), setlist), { transposicion: 2 }));
        await assertSucceeds(updateDoc(doc(proLista(), setlist), { transposicion: -1 }));
      });
      it('sin Pro, con perfil gratis, anónimo o mail sin verificar, no se cambia', async () => {
        await preparar();
        await sinPro(updateDoc(doc(gratis(), setlist), { transposicion: 2 }));
        await assertFails(updateDoc(doc(p.anonimo, setlist), { transposicion: 2 }));
        await sinPro(updateDoc(doc(proListaSinVerificar(), setlist), { transposicion: 2 }));
        await sinPro(updateDoc(doc(ctx('sinperfil', { email: 'x@mail.com', email_verified: true }), setlist), { transposicion: 2 }));
      });
      it('un gratuito sí cambia lo demás del setlist y puede escribir 0 al crear', async () => {
        await preparar();
        await assertSucceeds(updateDoc(doc(gratis(), setlist), { estado: 'tocado' }));
        await assertSucceeds(setDoc(doc(gratis(), `salas/${SALA}/setlist/t2`), { titulo: 'Otro', orden: 1 }));
        await assertSucceeds(setDoc(doc(gratis(), `salas/${SALA}/setlist/t3`), { titulo: 'Otro', orden: 2, transposicion: 0 }));
      });
      it('crear un tema ya transpuesto también pide Pro', async () => {
        await preparar();
        await sinPro(setDoc(doc(gratis(), `salas/${SALA}/setlist/t4`), { titulo: 'X', orden: 3, transposicion: 3 }));
        await assertSucceeds(setDoc(doc(proPerfil(), `salas/${SALA}/setlist/t4`), { titulo: 'X', orden: 3, transposicion: 3 }));
      });
      it('secuencias: el tono pide Pro, el tempo y el volumen no', async () => {
        await preparar();
        await sinPro(updateDoc(doc(gratis(), secuencia), { semitonos: 2, tempoPorcentaje: 100, volumenPorcentaje: 100 }));
        // La app manda siempre los tres campos: con el tono igual, no cuenta como cambio de tono.
        await assertSucceeds(updateDoc(doc(gratis(), secuencia), { semitonos: 0, tempoPorcentaje: 120, volumenPorcentaje: 80 }));
        await assertSucceeds(updateDoc(doc(proPerfil(), secuencia), { semitonos: 2, tempoPorcentaje: 100, volumenPorcentaje: 100 }));
      });
      it('secuencias sin el campo semitonos: la app lo escribe en 0 y no cuenta como cambio de tono', async () => {
        await preparar();
        await sembrar(entorno, `salas/${SALA}/secuencias/s2`, { titulo: 'Pista vieja' });
        await assertSucceeds(updateDoc(doc(gratis(), `salas/${SALA}/secuencias/s2`), { semitonos: 0, tempoPorcentaje: 105, volumenPorcentaje: 100 }));
        await sinPro(updateDoc(doc(gratis(), `salas/${SALA}/secuencias/s2`), { semitonos: 1, tempoPorcentaje: 105, volumenPorcentaje: 100 }));
      });
      it('setlist sin el campo transposicion: escribir 0 no cuenta, escribir otro valor sí', async () => {
        await preparar();
        await sembrar(entorno, `salas/${SALA}/setlist/t9`, { titulo: 'Sin tono', orden: 9 });
        await assertSucceeds(updateDoc(doc(gratis(), `salas/${SALA}/setlist/t9`), { transposicion: 0 }));
        await sinPro(updateDoc(doc(gratis(), `salas/${SALA}/setlist/t9`), { transposicion: 2 }));
        await assertSucceeds(updateDoc(doc(proPerfil(), `salas/${SALA}/setlist/t9`), { transposicion: 2 }));
      });
      it('quien no tiene Pro puede borrar temas y leer como siempre', async () => {
        await preparar();
        await assertSucceeds(getDoc(doc(gratis(), setlist)));
        await assertSucceeds(deleteDoc(doc(gratis(), setlist)));
      });
    });

    describe('cronograma de grupos', () => {
      const GRUPO = 'g1';
      const google = (uid, email, verificado = true) =>
        entorno
          .authenticatedContext(uid, {
            firebase: { sign_in_provider: 'google.com' },
            email,
            email_verified: verificado,
          })
          .firestore();
      let dueno, editor, miembro, extrano, sinVerificar, anonimo;

      const grupo = (cambios = {}) => ({
        nombre: 'Alabanza',
        duenoUid: 'dueno',
        editores: [],
        columnas: [{ id: 'c1', nombre: 'Integrante', tipo: 'persona', visible: true }],
        tiposReunion: [],
        aviso: '',
        ...cambios,
      });
      const reunion = (cambios = {}) => ({ fecha: '2026-11-21', tipoId: '', nota: '', filas: [], ...cambios });

      /** Un grupo con dueño, un editor y una miembro (Ana) ya cargados. */
      const preparar = async () => {
        await limpiar();
        dueno = google('dueno', 'dueno@gmail.com');
        editor = google('editor', 'editor@gmail.com');
        miembro = google('miembro', 'Ana@Gmail.com');
        extrano = google('extrano', 'extrano@gmail.com');
        sinVerificar = google('miembro2', 'ana@gmail.com', false);
        anonimo = p.anonimo;
        await sembrar(entorno, `grupos/${GRUPO}`, grupo({ editores: ['editor@gmail.com'] }));
        await sembrar(entorno, `grupos/${GRUPO}/integrantes/i1`, { nombre: 'Ana' });
        await sembrar(entorno, `grupos/${GRUPO}/correos/i1`, { email: 'ana@gmail.com' });
        await sembrar(entorno, `grupos/${GRUPO}/reuniones/r1`, reunion());
        await sembrar(entorno, `grupos/${GRUPO}/reuniones/r1/privado/datos`, { notas: { f1: 'privado' } });
        await sembrar(entorno, `acceso_grupos/ana@gmail.com/grupos/${GRUPO}`, { integranteId: 'i1', nombreGrupo: 'Alabanza' });
      };

      it('crear un grupo: solo una cuenta real y a su nombre', async () => {
        await limpiar();
        const d = google('dueno', 'dueno@gmail.com');
        await assertSucceeds(setDoc(doc(d, 'grupos/nuevo'), grupo()));
        await assertFails(setDoc(doc(p.anonimo, 'grupos/otro'), grupo({ duenoUid: 'anon1' })));
        await assertFails(setDoc(doc(p.sinSesion, 'grupos/otro'), grupo()));
        await assertFails(setDoc(doc(d, 'grupos/ajeno'), grupo({ duenoUid: 'otro' })));
        await assertFails(setDoc(doc(d, 'grupos/conEditores'), grupo({ editores: ['x@gmail.com'] })));
      });

      it('crear un grupo: nombre y tamaño validados', async () => {
        await limpiar();
        const d = google('dueno', 'dueno@gmail.com');
        await assertFails(setDoc(doc(d, 'grupos/a'), grupo({ nombre: '' })));
        await assertFails(setDoc(doc(d, 'grupos/b'), grupo({ nombre: 'x'.repeat(81) })));
        await assertFails(setDoc(doc(d, 'grupos/c'), grupo({ columnas: new Array(31).fill({ id: 'c' }) })));
        await assertFails(setDoc(doc(d, 'grupos/d'), { ...grupo(), campoRaro: 1 }));
      });

      it('lee el grupo el dueño, un editor y una miembro con el correo verificado', async () => {
        await preparar();
        await assertSucceeds(getDoc(doc(dueno, `grupos/${GRUPO}`)));
        await assertSucceeds(getDoc(doc(editor, `grupos/${GRUPO}`)));
        await assertSucceeds(getDoc(doc(miembro, `grupos/${GRUPO}`)));
      });

      it('no lo lee un extraño, un correo sin verificar, un anónimo ni nadie sin sesión', async () => {
        await preparar();
        await assertFails(getDoc(doc(extrano, `grupos/${GRUPO}`)));
        await assertFails(getDoc(doc(sinVerificar, `grupos/${GRUPO}`)));
        await assertFails(getDoc(doc(anonimo, `grupos/${GRUPO}`)));
        await assertFails(getDoc(doc(p.sinSesion, `grupos/${GRUPO}`)));
      });

      it('el dueño y los editores listan sus grupos, y nadie lista todos', async () => {
        await preparar();
        const colec = collection(dueno, 'grupos');
        const propios = await assertSucceeds(getDocs(query(colec, where('duenoUid', '==', 'dueno'))));
        assert.equal(propios.size, 1);
        const comoEditor = await assertSucceeds(
          getDocs(query(collection(editor, 'grupos'), where('editores', 'array-contains', 'editor@gmail.com'))));
        assert.equal(comoEditor.size, 1);
        await assertFails(getDocs(collection(dueno, 'grupos')));
        await assertFails(getDocs(query(collection(extrano, 'grupos'), where('duenoUid', '==', 'dueno'))));
      });

      it('un editor cambia el contenido pero no el dueño ni los editores; el dueño sí', async () => {
        await preparar();
        const ref = (c) => doc(c, `grupos/${GRUPO}`);
        await assertSucceeds(updateDoc(ref(editor), { aviso: 'Llegar 30 minutos antes' }));
        await assertFails(updateDoc(ref(editor), { editores: ['editor@gmail.com', 'extrano@gmail.com'] }));
        await assertFails(updateDoc(ref(editor), { duenoUid: 'editor' }));
        await assertFails(updateDoc(ref(miembro), { aviso: 'x' }));
        await assertFails(updateDoc(ref(extrano), { aviso: 'x' }));
        await assertSucceeds(updateDoc(ref(dueno), { editores: ['editor@gmail.com', 'extrano@gmail.com'] }));
        // Ahora "extrano" es editor y puede editar el contenido.
        await assertSucceeds(updateDoc(ref(extrano), { aviso: 'ya es editor' }));
      });

      it('solo quien creó el cronograma activa o desactiva las salas de las fechas', async () => {
        await preparar();
        const ref = (c) => doc(c, `grupos/${GRUPO}`);
        await assertFails(updateDoc(ref(editor), { salasAutomaticas: true }));
        await assertFails(updateDoc(ref(miembro), { salasAutomaticas: true }));
        await assertFails(updateDoc(ref(dueno), { salasAutomaticas: 'si' }));
        await assertSucceeds(updateDoc(ref(dueno), { salasAutomaticas: true }));
        // Con las salas activadas el editor sigue editando el resto.
        await assertSucceeds(updateDoc(ref(editor), { aviso: 'nuevo' }));
        await assertFails(updateDoc(ref(editor), { salasAutomaticas: false }));
        await assertSucceeds(updateDoc(ref(dueno), { salasAutomaticas: false }));
      });

      it('invitación: solo los editores la crean, y quien tiene el código la lee', async () => {
        await preparar();
        const datos = { grupoId: GRUPO, nombreGrupo: 'Alabanza' };
        await assertSucceeds(setDoc(doc(editor, 'invitaciones/abcdefghij0123456789'), datos));
        await assertSucceeds(setDoc(doc(editor, `grupos/${GRUPO}/invitacion/actual`), { codigo: 'abcdefghij0123456789' }));
        await assertFails(setDoc(doc(miembro, 'invitaciones/zzzzzzzzzz0123456789'), datos));
        await assertFails(setDoc(doc(extrano, 'invitaciones/zzzzzzzzzz0123456789'), datos));
        await assertFails(setDoc(doc(dueno, 'invitaciones/corto'), datos));
        await assertSucceeds(getDoc(doc(extrano, 'invitaciones/abcdefghij0123456789')));
        await assertFails(getDocs(collection(extrano, 'invitaciones')));
        await assertFails(getDoc(doc(anonimo, 'invitaciones/abcdefghij0123456789')));
        await assertFails(getDoc(doc(miembro, `grupos/${GRUPO}/invitacion/actual`)));
        await assertFails(deleteDoc(doc(extrano, 'invitaciones/abcdefghij0123456789')));
        await assertSucceeds(deleteDoc(doc(dueno, 'invitaciones/abcdefghij0123456789')));
      });

      it('pedido de ingreso: con el correo propio y un código vigente; decide un editor', async () => {
        await preparar();
        await sembrar(entorno, 'invitaciones/abcdefghij0123456789', { grupoId: GRUPO, nombreGrupo: 'Alabanza' });
        const mio = `solicitudes/${GRUPO}_extrano`;
        const pedido = (cambios = {}) => ({ grupoId: GRUPO, uid: 'extrano', email: 'extrano@gmail.com', nombre: 'Nadia', codigo: 'abcdefghij0123456789', ...cambios });
        // Consultar el propio pedido aunque no exista.
        await assertSucceeds(getDoc(doc(extrano, mio)));
        await assertFails(setDoc(doc(extrano, mio), pedido({ email: 'ana@gmail.com' })));
        await assertFails(setDoc(doc(extrano, mio), pedido({ codigo: 'zzzzzzzzzz0123456789' })));
        await assertFails(setDoc(doc(extrano, mio), pedido({ grupoId: 'otro' })));
        await assertFails(setDoc(doc(extrano, mio), pedido({ nombre: '' })));
        await assertFails(setDoc(doc(extrano, mio), pedido({ rol: 'x' })));
        await assertFails(setDoc(doc(extrano, `solicitudes/${GRUPO}_otro`), pedido()));
        await assertFails(setDoc(doc(sinVerificar, `solicitudes/${GRUPO}_miembro2`), pedido({ uid: 'miembro2', email: 'ana@gmail.com' })));
        await assertSucceeds(setDoc(doc(extrano, mio), pedido()));
        // Pedir no da acceso.
        await assertFails(getDoc(doc(extrano, `grupos/${GRUPO}`)));
        await assertFails(setDoc(doc(extrano, `acceso_grupos/extrano@gmail.com/grupos/${GRUPO}`), { integranteId: 'i9' }));
        await assertSucceeds(getDocs(query(collection(editor, 'solicitudes'), where('grupoId', '==', GRUPO))));
        await assertSucceeds(getDocs(query(collection(extrano, 'solicitudes'), where('uid', '==', 'extrano'))));
        await assertFails(getDocs(query(collection(miembro, 'solicitudes'), where('grupoId', '==', GRUPO))));
        await assertFails(getDoc(doc(miembro, mio)));
        await assertFails(deleteDoc(doc(miembro, mio)));
        await assertSucceeds(deleteDoc(doc(editor, mio)));
      });

      it('un editor con el correo sin verificar no edita', async () => {
        await preparar();
        const sinVer = google('editor', 'editor@gmail.com', false);
        await assertFails(updateDoc(doc(sinVer, `grupos/${GRUPO}`), { aviso: 'x' }));
        await assertFails(setDoc(doc(sinVer, `grupos/${GRUPO}/integrantes/i9`), { nombre: 'Beto' }));
        await assertFails(getDoc(doc(sinVer, `grupos/${GRUPO}`)));
      });

      it('solo el dueño borra el grupo', async () => {
        await preparar();
        await assertFails(deleteDoc(doc(editor, `grupos/${GRUPO}`)));
        await assertFails(deleteDoc(doc(miembro, `grupos/${GRUPO}`)));
        await assertSucceeds(deleteDoc(doc(dueno, `grupos/${GRUPO}`)));
      });

      it('integrantes: los ven los miembros, los escriben los editores', async () => {
        await preparar();
        await assertSucceeds(getDoc(doc(miembro, `grupos/${GRUPO}/integrantes/i1`)));
        await assertFails(getDoc(doc(extrano, `grupos/${GRUPO}/integrantes/i1`)));
        await assertFails(setDoc(doc(miembro, `grupos/${GRUPO}/integrantes/i2`), { nombre: 'Beto' }));
        await assertSucceeds(setDoc(doc(editor, `grupos/${GRUPO}/integrantes/i2`), { nombre: 'Beto' }));
        await assertFails(setDoc(doc(dueno, `grupos/${GRUPO}/integrantes/i3`), { nombre: '' }));
        await assertSucceeds(deleteDoc(doc(dueno, `grupos/${GRUPO}/integrantes/i2`)));
      });

      it('los correos de los integrantes los ven solo los editores', async () => {
        await preparar();
        await assertSucceeds(getDoc(doc(dueno, `grupos/${GRUPO}/correos/i1`)));
        await assertSucceeds(getDoc(doc(editor, `grupos/${GRUPO}/correos/i1`)));
        await assertFails(getDoc(doc(miembro, `grupos/${GRUPO}/correos/i1`)));
        await assertFails(getDocs(collection(miembro, `grupos/${GRUPO}/correos`)));
        await assertFails(setDoc(doc(miembro, `grupos/${GRUPO}/correos/i9`), { email: 'x@gmail.com' }));
        await assertFails(setDoc(doc(editor, `grupos/${GRUPO}/correos/i9`), { email: 'MAYUSCULAS@gmail.com' }));
        await assertSucceeds(setDoc(doc(editor, `grupos/${GRUPO}/correos/i9`), { email: 'beto@gmail.com' }));
      });

      it('reuniones: las leen los miembros, las escriben los editores', async () => {
        await preparar();
        await assertSucceeds(getDoc(doc(miembro, `grupos/${GRUPO}/reuniones/r1`)));
        await assertSucceeds(getDocs(collection(miembro, `grupos/${GRUPO}/reuniones`)));
        await assertFails(getDoc(doc(extrano, `grupos/${GRUPO}/reuniones/r1`)));
        await assertFails(setDoc(doc(miembro, `grupos/${GRUPO}/reuniones/r2`), reunion()));
        await assertSucceeds(setDoc(doc(editor, `grupos/${GRUPO}/reuniones/r2`), reunion({ fecha: '2026-11-22' })));
        await assertFails(setDoc(doc(editor, `grupos/${GRUPO}/reuniones/r3`), reunion({ fecha: '22/11' })));
        await assertFails(setDoc(doc(editor, `grupos/${GRUPO}/reuniones/r4`), reunion({ filas: new Array(81).fill({}) })));
        await assertSucceeds(deleteDoc(doc(dueno, `grupos/${GRUPO}/reuniones/r2`)));
        await assertFails(deleteDoc(doc(miembro, `grupos/${GRUPO}/reuniones/r1`)));
      });

      it('reuniones: el editor marca "solo participantes" (una fecha o todo el mes); un miembro no puede', async () => {
        await preparar();
        await assertSucceeds(setDoc(doc(editor, `grupos/${GRUPO}/reuniones/r6`), reunion({ fecha: '2026-12-05', soloParticipantes: true })));
        await assertSucceeds(updateDoc(doc(editor, `grupos/${GRUPO}/reuniones/r6`), { soloParticipantes: false }));
        await assertFails(updateDoc(doc(miembro, `grupos/${GRUPO}/reuniones/r6`), { soloParticipantes: true }));
      });

      it('reuniones: aceptan el campo "expira" (se borran solas con la política de vencimiento)', async () => {
        await preparar();
        const expira = Timestamp.fromDate(new Date('2027-03-21T00:00:00Z'));
        await assertSucceeds(setDoc(doc(editor, `grupos/${GRUPO}/reuniones/r5`), reunion({ fecha: '2026-11-21', expira })));
        await assertSucceeds(setDoc(doc(editor, `grupos/${GRUPO}/reuniones/r5/privado/datos`), { valores: {}, expira }));
        await assertFails(setDoc(doc(miembro, `grupos/${GRUPO}/reuniones/r6`), reunion({ expira })));
      });

      it('las columnas "solo líder" no las ve ningún miembro', async () => {
        await preparar();
        await assertSucceeds(getDoc(doc(editor, `grupos/${GRUPO}/reuniones/r1/privado/datos`)));
        await assertFails(getDoc(doc(miembro, `grupos/${GRUPO}/reuniones/r1/privado/datos`)));
        await assertFails(setDoc(doc(miembro, `grupos/${GRUPO}/reuniones/r1/privado/datos`), { notas: {} }));
        await assertSucceeds(setDoc(doc(dueno, `grupos/${GRUPO}/reuniones/r1/privado/datos`), { notas: {} }));
      });

      it('acceso: un editor da acceso a un correo; solo su titular lo lee', async () => {
        await preparar();
        const ruta = (correo) => `acceso_grupos/${correo}/grupos/${GRUPO}`;
        await assertSucceeds(setDoc(doc(editor, ruta('beto@gmail.com')), { integranteId: 'i2', nombreGrupo: 'Alabanza' }));
        await assertFails(setDoc(doc(editor, ruta('Beto@Gmail.com')), { integranteId: 'i2' }));
        await assertFails(setDoc(doc(miembro, ruta('yo@gmail.com')), { integranteId: 'i2' }));
        await assertFails(setDoc(doc(extrano, ruta('extrano@gmail.com')), { integranteId: 'i2' }));
        await assertSucceeds(getDoc(doc(miembro, ruta('ana@gmail.com'))));
        await assertFails(getDoc(doc(miembro, ruta('beto@gmail.com'))));
        await assertFails(getDoc(doc(sinVerificar, ruta('ana@gmail.com'))));
        await assertFails(getDoc(doc(dueno, ruta('ana@gmail.com'))));
      });

      it('una miembro puede salirse del grupo, pero no sacar a otra', async () => {
        await preparar();
        await assertSucceeds(getDocs(collection(miembro, 'acceso_grupos/ana@gmail.com/grupos')));
        await assertFails(deleteDoc(doc(extrano, `acceso_grupos/ana@gmail.com/grupos/${GRUPO}`)));
        await assertSucceeds(deleteDoc(doc(miembro, `acceso_grupos/ana@gmail.com/grupos/${GRUPO}`)));
        await assertFails(getDoc(doc(miembro, `grupos/${GRUPO}`)));
      });

      it('al sacarla de la lista el editor le quita el acceso al instante', async () => {
        await preparar();
        await assertSucceeds(getDoc(doc(miembro, `grupos/${GRUPO}`)));
        await assertSucceeds(deleteDoc(doc(editor, `acceso_grupos/ana@gmail.com/grupos/${GRUPO}`)));
        await assertFails(getDoc(doc(miembro, `grupos/${GRUPO}`)));
        await assertFails(getDoc(doc(miembro, `grupos/${GRUPO}/reuniones/r1`)));
      });
    });

    describe('escenario de la sala', () => {
      const ruta = (sala = SALA) => `salas/${sala}/escenario/principal`;
      const el = (n) => ({ id: `e${n}`, tipo: 'voz', x: 500, y: 500, nombre: 'Voz' });
      const esc = (cambios = {}) => ({
        nombre: 'Escenario',
        duenoUid: 'u1',
        version: 1,
        elementos: [el(1), el(2)],
        actualizadoEn: serverTimestamp(),
        ...cambios,
      });
      const sembrarEsc = (datos = {}) =>
        sembrar(entorno, ruta(), { ...esc(), actualizadoEn: new Date(), ...datos });

      it('una cuenta registrada lo crea y queda como dueña', async () => {
        await limpiar();
        await assertSucceeds(setDoc(doc(p.usuario, ruta()), esc()));
      });
      it('un invitado anónimo no puede crearlo; sin sesión no lo crea ni lo lee', async () => {
        await limpiar();
        await assertFails(setDoc(doc(p.anonimo, ruta()), esc({ duenoUid: 'anon1' })));
        await assertFails(setDoc(doc(p.sinSesion, ruta()), esc()));
        await sembrarEsc();
        await assertFails(getDoc(doc(p.sinSesion, ruta())));
      });
      it('no se crea a nombre de otra persona, con otro id ni con versión distinta de 1', async () => {
        await limpiar();
        await assertFails(setDoc(doc(p.usuario, ruta()), esc({ duenoUid: 'u2' })));
        await assertFails(setDoc(doc(p.usuario, `salas/${SALA}/escenario/otro`), esc()));
        await assertFails(setDoc(doc(p.usuario, ruta()), esc({ version: 5 })));
      });
      it('rechaza campos de más, tipos equivocados y más de 40 elementos', async () => {
        await limpiar();
        await assertFails(setDoc(doc(p.usuario, ruta()), esc({ basura: 'x' })));
        await assertFails(setDoc(doc(p.usuario, ruta()), esc({ elementos: 'no es lista' })));
        await assertFails(setDoc(doc(p.usuario, ruta()), esc({ nombre: 5 })));
        await assertFails(
          setDoc(doc(p.usuario, ruta()), esc({ elementos: Array.from({ length: 41 }, (_, i) => el(i)) })),
        );
        await assertSucceeds(
          setDoc(doc(p.usuario, ruta()), esc({ elementos: Array.from({ length: 40 }, (_, i) => el(i)) })),
        );
      });
      it('cualquier sesión de la sala lo lee, también un invitado anónimo', async () => {
        await limpiar();
        await sembrarEsc();
        await assertSucceeds(getDoc(doc(p.musico, ruta())));
        await assertSucceeds(getDoc(doc(p.otro, ruta())));
      });
      it('otra persona no puede pisar el escenario existente ni editarlo', async () => {
        await limpiar();
        await sembrarEsc({ version: 3 });
        await assertFails(setDoc(doc(p.otro, ruta()), esc({ duenoUid: 'u2', version: 4 })));
        await assertFails(updateDoc(doc(p.otro, ruta()), { version: 4, actualizadoEn: serverTimestamp() }));
      });
      it('el dueño edita siempre subiendo la versión de a uno; versión vieja o saltada se rechaza', async () => {
        await limpiar();
        await sembrarEsc({ version: 3 });
        await assertFails(setDoc(doc(p.usuario, ruta()), esc({ version: 3 })));
        await assertFails(setDoc(doc(p.usuario, ruta()), esc({ version: 2 })));
        await assertFails(setDoc(doc(p.usuario, ruta()), esc({ version: 5 })));
        await assertSucceeds(setDoc(doc(p.usuario, ruta()), esc({ version: 4, elementos: [el(1)] })));
      });
      it('el dueño no puede cambiar de dueño ni fijar la fecha a mano', async () => {
        await limpiar();
        await sembrarEsc({ version: 1 });
        await assertFails(setDoc(doc(p.usuario, ruta()), esc({ version: 2, duenoUid: 'u2' })));
        await assertFails(setDoc(doc(p.usuario, ruta()), esc({ version: 2, actualizadoEn: new Date(0) })));
      });
      it('solo el dueño lo elimina; después otra persona puede crear uno nuevo', async () => {
        await limpiar();
        await sembrarEsc();
        await assertFails(deleteDoc(doc(p.otro, ruta())));
        await assertSucceeds(deleteDoc(doc(p.usuario, ruta())));
        await assertSucceeds(setDoc(doc(p.otro, ruta()), esc({ duenoUid: 'u2' })));
      });
      it('los escenarios de dos salas son independientes', async () => {
        await limpiar();
        await assertSucceeds(setDoc(doc(p.usuario, ruta('ABCD2345')), esc()));
        await assertSucceeds(setDoc(doc(p.otro, ruta('ZZZZ9999')), esc({ duenoUid: 'u2' })));
        await assertFails(setDoc(doc(p.otro, ruta('ABCD2345')), esc({ duenoUid: 'u2', version: 2 })));
      });
    });

    describe('Input List: entradas y notas del sonido', () => {
      const ruta = (sala = SALA) => `salas/${sala}/escenario/principal`;
      const rutaNota = (id = 'canal1', sala = SALA) => `${ruta(sala)}/notas/${id}`;
      const entrada = (n) => ({ id: `c${n}`, canal: n, fuente: 'Bombo', elementoId: 'e1', di: false });
      const esc = (cambios = {}) => ({
        nombre: 'Escenario',
        duenoUid: 'u1',
        version: 1,
        elementos: [{ id: 'e1', tipo: 'bateria', x: 500, y: 500 }],
        actualizadoEn: serverTimestamp(),
        ...cambios,
      });
      const nota = (cambios = {}) => ({ texto: 'Falta DI, usar línea', actualizadoEn: serverTimestamp(), ...cambios });
      const sembrarEsc = (datos = {}) =>
        sembrar(entorno, ruta(), { ...esc(), actualizadoEn: new Date(), ...datos });

      it('el dueño guarda el escenario con entradas, y también sin ellas', async () => {
        await limpiar();
        await assertSucceeds(setDoc(doc(p.usuario, ruta()), esc({ entradas: [entrada(1), entrada(2)] })));
        await assertSucceeds(setDoc(doc(p.usuario, ruta()), esc({ version: 2 })));
      });
      it('acepta hasta 64 entradas y rechaza 65 o algo que no es una lista', async () => {
        await limpiar();
        await assertSucceeds(
          setDoc(doc(p.usuario, ruta()), esc({ entradas: Array.from({ length: 64 }, (_, i) => entrada(i)) })),
        );
        await limpiar();
        await assertFails(
          setDoc(doc(p.usuario, ruta()), esc({ entradas: Array.from({ length: 65 }, (_, i) => entrada(i)) })),
        );
        await assertFails(setDoc(doc(p.usuario, ruta()), esc({ entradas: 'no es lista' })));
      });
      it('quien no es dueño no puede escribir entradas', async () => {
        await limpiar();
        await sembrarEsc();
        await assertFails(
          setDoc(doc(p.otro, ruta()), esc({ duenoUid: 'u2', version: 2, entradas: [entrada(1)] })),
        );
        await assertFails(updateDoc(doc(p.otro, ruta()), { entradas: [entrada(1)], version: 2, actualizadoEn: serverTimestamp() }));
      });
      it('cualquier sesión de la sala deja una nota por canal, también un invitado anónimo', async () => {
        await limpiar();
        await sembrarEsc();
        await assertSucceeds(setDoc(doc(p.musico, rutaNota('c1')), nota()));
        await assertSucceeds(setDoc(doc(p.otro, rutaNota('c2')), nota({ texto: 'Más grave' })));
        await assertSucceeds(updateDoc(doc(p.musico, rutaNota('c1')), { texto: 'Ya está', actualizadoEn: serverTimestamp() }));
      });
      it('sin sesión no se lee ni se escribe una nota', async () => {
        await limpiar();
        await assertFails(setDoc(doc(p.sinSesion, rutaNota()), nota()));
        await entorno.withSecurityRulesDisabled(async (c) => {
          await setDoc(doc(c.firestore(), rutaNota()), { texto: 'x', actualizadoEn: new Date() });
        });
        await assertFails(getDoc(doc(p.sinSesion, rutaNota())));
        await assertSucceeds(getDoc(doc(p.musico, rutaNota())));
      });
      it('la nota es corta, de solo texto, sin campos de más y con la fecha del servidor', async () => {
        await limpiar();
        await assertFails(setDoc(doc(p.otro, rutaNota()), nota({ texto: '' })));
        await assertFails(setDoc(doc(p.otro, rutaNota()), nota({ texto: 'a'.repeat(201) })));
        await assertFails(setDoc(doc(p.otro, rutaNota()), nota({ texto: 123 })));
        await assertFails(setDoc(doc(p.otro, rutaNota()), nota({ basura: 'x' })));
        await assertFails(setDoc(doc(p.otro, rutaNota()), nota({ actualizadoEn: new Date(0) })));
        await assertSucceeds(setDoc(doc(p.otro, rutaNota()), nota({ texto: 'a'.repeat(200) })));
      });
      it('el id del canal no puede ser vacío ni de más de 20 caracteres', async () => {
        await limpiar();
        await assertFails(setDoc(doc(p.otro, rutaNota('x'.repeat(21))), nota()));
        await assertSucceeds(setDoc(doc(p.otro, rutaNota('x'.repeat(20))), nota()));
      });
      it('las observaciones del Rider son opcionales, de texto y de hasta 500 caracteres', async () => {
        await limpiar();
        await assertSucceeds(setDoc(doc(p.usuario, ruta()), esc({ observaciones: 'Necesitamos 2 monitores' })));
        await limpiar();
        await assertSucceeds(setDoc(doc(p.usuario, ruta()), esc({ observaciones: 'a'.repeat(500) })));
        await limpiar();
        await assertFails(setDoc(doc(p.usuario, ruta()), esc({ observaciones: 'a'.repeat(501) })));
        await assertFails(setDoc(doc(p.usuario, ruta()), esc({ observaciones: 123 })));
      });
      it('quien no es dueño no puede escribir observaciones', async () => {
        await limpiar();
        await sembrarEsc();
        await assertFails(updateDoc(doc(p.otro, ruta()), { observaciones: 'x', version: 2, actualizadoEn: serverTimestamp() }));
      });
      it('una nota se puede borrar y las notas de otra sala son aparte', async () => {
        await limpiar();
        await assertSucceeds(setDoc(doc(p.otro, rutaNota('c1', SALA)), nota()));
        await assertSucceeds(setDoc(doc(p.otro, rutaNota('c1', 'ZZZZ9999')), nota({ texto: 'Otra sala' })));
        await assertSucceeds(deleteDoc(doc(p.musico, rutaNota('c1', SALA))));
        const otra = await assertSucceeds(getDoc(doc(p.otro, rutaNota('c1', 'ZZZZ9999'))));
        assert.equal(otra.data().texto, 'Otra sala');
      });
      it('una nota no cambia el escenario ni lo deja pisar', async () => {
        await limpiar();
        await sembrarEsc({ version: 3 });
        await assertSucceeds(setDoc(doc(p.otro, rutaNota()), nota()));
        const e = await assertSucceeds(getDoc(doc(p.otro, ruta())));
        assert.equal(e.data().version, 3);
        await assertFails(updateDoc(doc(p.otro, ruta()), { version: 4, actualizadoEn: serverTimestamp() }));
      });
    });

    describe('preferencias de monitoreo', () => {
      const rutaM = (uid, sala = SALA) => `salas/${sala}/monitoreo/${uid}`;
      const pref = (cambios = {}) => ({
        nombre: 'Ana',
        monitorId: 'm1',
        niveles: { voz1: 3, click: 2 },
        nota: 'Más grave',
        actualizadoEn: serverTimestamp(),
        ...cambios,
      });

      it('cada sesión guarda solo su documento, también un invitado anónimo', async () => {
        await limpiar();
        await assertSucceeds(setDoc(doc(p.usuario, rutaM('u1')), pref()));
        await assertSucceeds(setDoc(doc(p.otro, rutaM('u2')), pref({ nombre: 'Beto' })));
        await assertSucceeds(updateDoc(doc(p.usuario, rutaM('u1')), { niveles: { click: 1 }, actualizadoEn: serverTimestamp() }));
        await assertFails(setDoc(doc(p.otro, rutaM('u1')), pref()));
        await assertFails(setDoc(doc(p.usuario, rutaM('u2')), pref()));
      });
      it('sin sesión no se lee ni se escribe; con sesión se leen las de todos', async () => {
        await limpiar();
        await assertFails(setDoc(doc(p.sinSesion, rutaM('u1')), pref()));
        await assertSucceeds(setDoc(doc(p.usuario, rutaM('u1')), pref()));
        await assertFails(getDoc(doc(p.sinSesion, rutaM('u1'))));
        await assertSucceeds(getDoc(doc(p.otro, rutaM('u1'))));
      });
      it('valida tipos, largos, campos de más y la fecha del servidor', async () => {
        await limpiar();
        await assertFails(setDoc(doc(p.usuario, rutaM('u1')), pref({ niveles: 'no es mapa' })));
        await assertFails(setDoc(doc(p.usuario, rutaM('u1')), pref({ nombre: 'a'.repeat(41) })));
        await assertFails(setDoc(doc(p.usuario, rutaM('u1')), pref({ monitorId: 'a'.repeat(21) })));
        await assertFails(setDoc(doc(p.usuario, rutaM('u1')), pref({ nota: 'a'.repeat(201) })));
        await assertFails(setDoc(doc(p.usuario, rutaM('u1')), pref({ basura: 'x' })));
        await assertFails(setDoc(doc(p.usuario, rutaM('u1')), pref({ actualizadoEn: new Date(0) })));
        await assertFails(
          setDoc(doc(p.usuario, rutaM('u1')), pref({ niveles: Object.fromEntries(Array.from({ length: 49 }, (_, i) => [`f${i}`, 1])) })),
        );
        await assertSucceeds(
          setDoc(doc(p.usuario, rutaM('u1')), pref({ niveles: Object.fromEntries(Array.from({ length: 48 }, (_, i) => [`f${i}`, 1])) })),
        );
      });
      it('solo hace falta indicar los niveles (el resto es opcional)', async () => {
        await limpiar();
        await assertSucceeds(setDoc(doc(p.usuario, rutaM('u1')), { niveles: {}, actualizadoEn: serverTimestamp() }));
      });
      it('cada quien borra la suya y las de otra sala son aparte', async () => {
        await limpiar();
        await assertSucceeds(setDoc(doc(p.usuario, rutaM('u1')), pref()));
        await assertSucceeds(setDoc(doc(p.usuario, rutaM('u1', 'ZZZZ9999')), pref({ nombre: 'Otra' })));
        await assertFails(deleteDoc(doc(p.otro, rutaM('u1'))));
        await assertSucceeds(deleteDoc(doc(p.usuario, rutaM('u1'))));
        const otra = await assertSucceeds(getDoc(doc(p.otro, rutaM('u1', 'ZZZZ9999'))));
        assert.equal(otra.data().nombre, 'Otra');
      });
    });

    describe('eventos de la sala', () => {
      const rutaE = (id = 'ev1', sala = SALA) => `salas/${sala}/eventos/${id}`;
      const rutaEsc = (sala = SALA) => `salas/${sala}/escenario/principal`;
      const ev = (cambios = {}) => ({
        nombre: 'Fiesta',
        fecha: '2026-12-12',
        hora: '21:00',
        lugar: 'Club Sur',
        notas: 'Llegar 17 h',
        estado: 'confirmado',
        grupoId: 'g1',
        grupoNombre: 'Alabanza',
        duenoUid: 'u1',
        actualizadoEn: serverTimestamp(),
        ...cambios,
      });
      const fijado = (c = {}) => ({ nombre: 'E', elementos: [], entradas: [], observaciones: '', versionOrigen: 3, fijadoEn: serverTimestamp(), ...c });
      const conEscenario = async (sala = SALA) => {
        await limpiar();
        await sembrar(entorno, rutaEsc(sala), { nombre: 'E', duenoUid: 'u1', version: 1, elementos: [], actualizadoEn: new Date() });
      };

      it('el dueño del escenario crea, cambia y borra eventos', async () => {
        await conEscenario();
        await assertSucceeds(setDoc(doc(p.usuario, rutaE()), ev()));
        await assertSucceeds(setDoc(doc(p.usuario, rutaE()), ev({ estado: 'realizado', fijado: fijado() })));
        await assertSucceeds(deleteDoc(doc(p.usuario, rutaE())));
      });
      it('quien no es dueño del escenario no escribe pero sí lee', async () => {
        await conEscenario();
        await assertFails(setDoc(doc(p.otro, rutaE()), ev({ duenoUid: 'u2' })));
        await assertSucceeds(setDoc(doc(p.usuario, rutaE()), ev()));
        await assertSucceeds(getDoc(doc(p.otro, rutaE())));
        await assertSucceeds(getDoc(doc(p.musico, rutaE())));
        await assertFails(updateDoc(doc(p.otro, rutaE()), { nombre: 'x', actualizadoEn: serverTimestamp() }));
        await assertFails(deleteDoc(doc(p.otro, rutaE())));
        await assertFails(getDoc(doc(p.sinSesion, rutaE())));
      });
      it('sin escenario en la sala nadie crea eventos', async () => {
        await limpiar();
        await assertFails(setDoc(doc(p.usuario, rutaE()), ev()));
      });
      it('el escenario de otra sala no da permiso', async () => {
        await conEscenario('ZZZZ9999');
        await assertFails(setDoc(doc(p.usuario, rutaE()), ev()));
      });
      it('valida nombre, fecha, hora, estado y largos', async () => {
        await conEscenario();
        await assertFails(setDoc(doc(p.usuario, rutaE()), ev({ nombre: '' })));
        await assertFails(setDoc(doc(p.usuario, rutaE()), ev({ nombre: 'a'.repeat(81) })));
        await assertFails(setDoc(doc(p.usuario, rutaE()), ev({ fecha: '12/12/2026' })));
        await assertFails(setDoc(doc(p.usuario, rutaE()), ev({ hora: '9pm' })));
        await assertFails(setDoc(doc(p.usuario, rutaE()), ev({ estado: 'otro' })));
        await assertFails(setDoc(doc(p.usuario, rutaE()), ev({ lugar: 'a'.repeat(81) })));
        await assertFails(setDoc(doc(p.usuario, rutaE()), ev({ notas: 'a'.repeat(301) })));
        await assertFails(setDoc(doc(p.usuario, rutaE()), ev({ basura: 'x' })));
        await assertFails(setDoc(doc(p.usuario, rutaE()), ev({ duenoUid: 'u2' })));
        await assertFails(setDoc(doc(p.usuario, rutaE()), ev({ actualizadoEn: new Date(0) })));
        await assertSucceeds(setDoc(doc(p.usuario, rutaE()), ev({ fecha: '', hora: '' })));
      });
      it('la copia fijada acota elementos y entradas', async () => {
        await conEscenario();
        const els = Array.from({ length: 41 }, (_, i) => ({ id: `e${i}`, tipo: 'voz', x: 1, y: 1 }));
        await assertFails(setDoc(doc(p.usuario, rutaE()), ev({ fijado: fijado({ elementos: els }) })));
        await assertFails(setDoc(doc(p.usuario, rutaE()), ev({ fijado: fijado({ entradas: Array.from({ length: 65 }, (_, i) => ({ id: `c${i}` })) }) })));
        await assertFails(setDoc(doc(p.usuario, rutaE()), ev({ fijado: fijado({ basura: 1 }) })));
        await assertFails(setDoc(doc(p.usuario, rutaE()), ev({ fijado: 'no es mapa' })));
        await assertSucceeds(setDoc(doc(p.usuario, rutaE()), ev({ fijado: fijado({ elementos: els.slice(0, 40) }) })));
      });
      it('los bloques de tiempo, las observaciones posteriores y el reloj se validan', async () => {
        await conEscenario();
        const bloques = (n) => Array.from({ length: n }, (_, i) => ({ id: `b${i}`, tipo: 'set', nombre: 'Set', minutos: 30 }));
        await assertSucceeds(setDoc(doc(p.usuario, rutaE()), ev({ bloques: bloques(20) })));
        await assertFails(setDoc(doc(p.usuario, rutaE()), ev({ bloques: bloques(21) })));
        await assertFails(setDoc(doc(p.usuario, rutaE()), ev({ bloques: 'no es lista' })));
        await assertSucceeds(setDoc(doc(p.usuario, rutaE()), ev({ observacionesPost: 'a'.repeat(500) })));
        await assertFails(setDoc(doc(p.usuario, rutaE()), ev({ observacionesPost: 'a'.repeat(501) })));
        await assertFails(setDoc(doc(p.usuario, rutaE()), ev({ observacionesPost: 5 })));
        const ahora = new Date();
        await assertSucceeds(setDoc(doc(p.usuario, rutaE()), ev({ reloj: { estado: 'corriendo', acumuladoMs: 1000, base: ahora } })));
        await assertSucceeds(setDoc(doc(p.usuario, rutaE()), ev({ reloj: { estado: 'pausado', acumuladoMs: 0 } })));
        await assertFails(setDoc(doc(p.usuario, rutaE()), ev({ reloj: { estado: 'volando', acumuladoMs: 0 } })));
        await assertFails(setDoc(doc(p.usuario, rutaE()), ev({ reloj: { estado: 'pausado', acumuladoMs: -1 } })));
        await assertFails(setDoc(doc(p.usuario, rutaE()), ev({ reloj: { estado: 'pausado', acumuladoMs: 86400001 } })));
        await assertFails(setDoc(doc(p.usuario, rutaE()), ev({ reloj: { estado: 'pausado', acumuladoMs: 1.5 } })));
        await assertFails(setDoc(doc(p.usuario, rutaE()), ev({ reloj: { estado: 'corriendo', acumuladoMs: 0, base: 'ayer' } })));
        await assertFails(setDoc(doc(p.usuario, rutaE()), ev({ reloj: { estado: 'pausado' } })));
        await assertFails(setDoc(doc(p.usuario, rutaE()), ev({ reloj: { estado: 'pausado', acumuladoMs: 0, basura: 1 } })));
        await assertFails(setDoc(doc(p.usuario, rutaE()), ev({ reloj: 'no es mapa' })));
      });
      it('quien no es dueño no puede manejar el reloj', async () => {
        await conEscenario();
        await assertSucceeds(setDoc(doc(p.usuario, rutaE()), ev()));
        await assertFails(updateDoc(doc(p.otro, rutaE()), { reloj: { estado: 'corriendo', acumuladoMs: 0, base: new Date() }, actualizadoEn: serverTimestamp() }));
      });
      it('el id del evento es corto y los eventos de otra sala son aparte', async () => {
        await conEscenario();
        await assertFails(setDoc(doc(p.usuario, rutaE('x'.repeat(21))), ev()));
        await assertSucceeds(setDoc(doc(p.usuario, rutaE('x'.repeat(20))), ev()));
        await entorno.withSecurityRulesDisabled(async (c) => {
          await setDoc(doc(c.firestore(), rutaE('ev1', 'ZZZZ9999')), { nombre: 'Otra sala' });
        });
        const otra = await assertSucceeds(getDoc(doc(p.otro, rutaE('ev1', 'ZZZZ9999'))));
        assert.equal(otra.data().nombre, 'Otra sala');
      });
    });

    describe('contrato con la app: lo que escribe la app lo aceptan las reglas', () => {
      // contrato-app.json lo genera frontend/test/escenario_contrato_test.dart a
      // partir de las mismas funciones que usa la app para guardar.
      const contrato = JSON.parse(readFileSync(new URL('./contrato-app.json', import.meta.url), 'utf8'));
      const revivir = (v) => {
        if (v === '__ahora__') return serverTimestamp();
        if (v === '__fecha__') return new Date('2026-12-02T20:00:00Z');
        if (Array.isArray(v)) return v.map(revivir);
        if (v && typeof v === 'object') return Object.fromEntries(Object.entries(v).map(([k, x]) => [k, revivir(x)]));
        return v;
      };
      const conEscenario = async () => {
        await limpiar();
        await sembrar(entorno, `salas/${SALA}/escenario/principal`, { nombre: 'E', duenoUid: 'u1', version: 1, elementos: [], actualizadoEn: new Date() });
      };

      it('crear y guardar el escenario', async () => {
        await limpiar();
        await assertSucceeds(setDoc(doc(p.usuario, `salas/${SALA}/escenario/principal`), revivir(contrato.escenarioNuevo)));
        await assertSucceeds(setDoc(doc(p.usuario, `salas/${SALA}/escenario/principal`), revivir(contrato.escenarioCompleto)));
      });
      it('una nota de canal', async () => {
        await conEscenario();
        await assertSucceeds(setDoc(doc(p.musico, `salas/${SALA}/escenario/principal/notas/c1`), revivir(contrato.nota)));
      });
      it('preferencias de monitoreo, completas y vacías', async () => {
        await conEscenario();
        await assertSucceeds(setDoc(doc(p.usuario, `salas/${SALA}/monitoreo/u1`), revivir(contrato.monitoreoCompleto)));
        await assertSucceeds(setDoc(doc(p.usuario, `salas/${SALA}/monitoreo/u1`), revivir(contrato.monitoreoVacio)));
      });
      for (const nombre of ['eventoNuevo', 'eventoCompleto', 'eventoReguardado', 'eventoDuplicado']) {
        it(`evento: ${nombre}`, async () => {
          await conEscenario();
          await assertSucceeds(setDoc(doc(p.usuario, `salas/${SALA}/eventos/ev1`), revivir(contrato[nombre])));
        });
      }
    });

    describe('lo que no está listado', () => {
      it('cualquier otra colección está cerrada', async () => {
        await limpiar();
        await assertFails(getDoc(doc(p.usuario, 'cualquiera/a')));
        await assertFails(setDoc(doc(p.usuario, 'cualquiera/a'), { x: 1 }));
        await assertFails(setDoc(doc(p.usuario, `salas/${SALA}`), { x: 1 }));
      });
    });

    {
      describe('validación de pedidos', () => {
        const ruta = `salas/${SALA}/pedidos/x`;

        it('acepta el pedido que manda la app, con y sin urgencia', async () => {
          await limpiar();
          await assertSucceeds(setDoc(doc(p.musico, ruta), pedidoValido()));
          await assertSucceeds(setDoc(doc(p.musico, `${ruta}2`), pedidoValido({ urgente: true })));
        });
        it('acepta el pedido escrito a mano de 200 caracteres', async () => {
          await limpiar();
          await assertSucceeds(setDoc(doc(p.musico, ruta), pedidoValido({ pedido: 'a'.repeat(200) })));
        });
        it('rechaza un pedido vacío o de más de 300 caracteres', async () => {
          await limpiar();
          await assertFails(setDoc(doc(p.musico, ruta), pedidoValido({ pedido: '' })));
          await assertFails(setDoc(doc(p.musico, ruta), pedidoValido({ pedido: 'a'.repeat(301) })));
        });
        it('rechaza campos que la app no usa', async () => {
          await limpiar();
          await assertFails(setDoc(doc(p.musico, ruta), pedidoValido({ basura: 'x' })));
        });
        it('rechaza tipos equivocados', async () => {
          await limpiar();
          await assertFails(setDoc(doc(p.musico, ruta), pedidoValido({ pedido: 123 })));
          await assertFails(setDoc(doc(p.musico, ruta), pedidoValido({ urgente: 'si' })));
          await assertFails(setDoc(doc(p.musico, ruta), pedidoValido({ nombre: ['Ana'] })));
        });
        it('rechaza nombre o rol demasiado largos', async () => {
          await limpiar();
          await assertFails(setDoc(doc(p.musico, ruta), pedidoValido({ nombre: 'a'.repeat(101) })));
          await assertFails(setDoc(doc(p.musico, ruta), pedidoValido({ rol: 'a'.repeat(101) })));
        });
        it('exige nombre, rol y pedido', async () => {
          await limpiar();
          const sinNombre = pedidoValido();
          delete sinNombre.nombre;
          await assertFails(setDoc(doc(p.musico, ruta), sinNombre));
        });
        it('no deja cambiar el texto ni el autor de un pedido', async () => {
          await limpiar();
          await sembrar(entorno, ruta, { ...pedidoValido(), createdAt: new Date() });
          const ref = doc(p.musico, ruta);
          await assertFails(updateDoc(ref, { pedido: 'otro texto' }));
          await assertFails(updateDoc(ref, { nombre: 'Otro' }));
          await assertFails(updateDoc(ref, { basura: 1 }));
        });
        it('limita la respuesta a 1000 caracteres', async () => {
          await limpiar();
          await sembrar(entorno, ruta, { ...pedidoValido(), createdAt: new Date() });
          const ref = doc(p.usuario, ruta);
          await assertSucceeds(updateDoc(ref, { respuesta: 'a'.repeat(1000) }));
          await assertFails(updateDoc(ref, { respuesta: 'a'.repeat(1001) }));
        });
        it('sigue exigiendo sesión', async () => {
          await limpiar();
          await assertFails(setDoc(doc(p.sinSesion, ruta), pedidoValido()));
        });
      });
    }
  });
}
