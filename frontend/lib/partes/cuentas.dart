// Autenticación, usuarios, frases y presencia. Parte de main.dart (ver su lista de `part`).
part of '../main.dart';

// --- SERVICIO DE AUTENTICACIÓN ---

class AuthService {
  static FirebaseAuth get _auth => FirebaseAuth.instance;

  static User? get currentUser => _auth.currentUser;

  /// True solo para cuentas reales (email/contraseña o Google). Los
  /// invitados que entran a una sala quedan autenticados de forma anónima
  /// para que las reglas de Firestore puedan exigir "estar autenticado"
  /// sin pedirles cuenta — pero eso NO los debe habilitar para funciones
  /// de cuenta real como frases propias, repertorio o Pro.
  static bool get esUsuarioRegistrado =>
      currentUser != null && !currentUser!.isAnonymous;

  static Stream<User?> authStateChanges() => _auth.authStateChanges();

  /// Garantiza que haya alguna sesión de Firebase Auth activa (anónima si
  /// hace falta) antes de leer/escribir datos de una sala. No pisa una
  /// sesión real ya iniciada.
  /// Si todavía no hay usuario, espera el primer aviso de Firebase (que
  /// restaura la sesión guardada al abrir la app) antes de dar por hecho que
  /// no hay sesión. Sin usuario guardado, el aviso llega enseguida con null.
  static Future<void> esperarSesionRestaurada() async {
    if (_auth.currentUser != null) return;
    try {
      await _auth.authStateChanges().first.timeout(const Duration(seconds: 8));
    } catch (_) {}
  }

  /// Sala a la que la persona quería entrar (por un enlace o un QR) cuando
  /// todavía no tenía cuenta: se la lleva ahí apenas inicia sesión o se registra.
  static String? salaPendiente;

  /// Ya no se entra como invitado: hace falta una cuenta. Quien venía de una
  /// versión anterior como invitado (sesión anónima) se desconecta y tiene que
  /// registrarse. Devuelve true si había una sesión anónima que se cerró.
  static Future<bool> descartarInvitado() async {
    await esperarSesionRestaurada();
    final u = _auth.currentUser;
    if (u != null && u.isAnonymous) {
      await _auth.signOut();
      return true;
    }
    return false;
  }

  /// Confirma que hay una cuenta real antes de leer o escribir datos de una
  /// sala. No crea sesiones anónimas: sin cuenta, falla.
  static Future<void> asegurarSesion() async {
    // Primero se espera que Firebase restaure la sesión guardada.
    await esperarSesionRestaurada();
    if (!esUsuarioRegistrado) {
      throw StateError('Hace falta iniciar sesión para entrar a una sala.');
    }
  }

  /// Inicia sesión con Google. En web usa popup; en mobile usa el SDK nativo.
  static Future<UserCredential> signInWithGoogle() async {
    if (kIsWeb) {
      final provider = GoogleAuthProvider();
      return _auth.signInWithPopup(provider);
    }

    final googleUser = await GoogleSignIn().signIn();
    if (googleUser == null) {
      throw Exception(L10n.t.inicioDeSesionConGoogle);
    }
    final googleAuth = await googleUser.authentication;
    final credential = GoogleAuthProvider.credential(
      accessToken: googleAuth.accessToken,
      idToken: googleAuth.idToken,
    );
    return _auth.signInWithCredential(credential);
  }

  static Future<UserCredential> registerWithEmail(
      String email, String password) {
    return _auth.createUserWithEmailAndPassword(
        email: email.trim(), password: password);
  }

  /// True si la cuenta entró con correo y contraseña y todavía no verificó el
  /// correo. Las reglas del cronograma solo dejan ver los grupos a quien tiene
  /// el correo verificado (con Google ya viene verificado).
  static bool get correoSinVerificar {
    final u = _auth.currentUser;
    return u != null &&
        !u.isAnonymous &&
        (u.email ?? '').isNotEmpty &&
        !u.emailVerified;
  }

  /// Pide que los correos de la cuenta (verificar, restablecer la contraseña)
  /// salgan en el idioma de la app. Si no se puede, sale el del proyecto.
  static Future<void> _correosEnElIdiomaDeLaApp() async {
    try {
      await _auth.setLanguageCode(L10n.t.localeName);
    } catch (e) {
      debugPrint('No se pudo fijar el idioma de los correos: $e');
    }
  }

  static const _claveVerificacionEnviada = 'verificacion_enviada_';

  /// Cuenta a la que ya se le está mandando el correo en esta sesión.
  static String? _verificacionEnviadaA;

  /// Manda el correo para verificar la cuenta (no falla si no se puede).
  static Future<bool> enviarVerificacionDeCorreo() async {
    final uid = _auth.currentUser?.uid;
    _verificacionEnviadaA = uid;
    try {
      await _correosEnElIdiomaDeLaApp();
      await _auth.currentUser?.sendEmailVerification();
      final prefs = await SharedPreferences.getInstance();
      await prefs.setInt('$_claveVerificacionEnviada$uid',
          DateTime.now().millisecondsSinceEpoch);
      return true;
    } catch (e) {
      _verificacionEnviadaA = null;
      debugPrint('No se pudo enviar el correo de verificación: $e');
      return false;
    }
  }

  /// Manda el correo de verificación salvo que ya haya salido hace menos de
  /// una hora (para no mandar uno cada vez que se abre la app). Devuelve false
  /// solo si hacía falta mandarlo y no se pudo.
  static Future<bool> enviarVerificacionSiHaceFalta() async {
    final uid = _auth.currentUser?.uid;
    if (uid == null || _verificacionEnviadaA == uid) return true;
    try {
      final prefs = await SharedPreferences.getInstance();
      final antes = prefs.getInt('$_claveVerificacionEnviada$uid') ?? 0;
      final hace = DateTime.now().millisecondsSinceEpoch - antes;
      if (hace < const Duration(hours: 1).inMilliseconds) return true;
    } catch (_) {}
    return enviarVerificacionDeCorreo();
  }

  /// True si hay que frenar en la pantalla "Verificá tu correo": cuenta con
  /// contraseña que, aun preguntándole al servidor, sigue sin verificar.
  static Future<bool> faltaVerificarCorreo() async {
    if (!correoSinVerificar) return false;
    return !await refrescarVerificacion()
        .timeout(const Duration(seconds: 8), onTimeout: () => false);
  }

  /// Vuelve a leer la cuenta y, si ya verificó el correo, renueva la sesión
  /// para que el servidor lo sepa. Devuelve si el correo ya está verificado.
  static Future<bool> refrescarVerificacion() async {
    final u = _auth.currentUser;
    if (u == null || u.isAnonymous) return false;
    try {
      await u.reload();
      final actual = _auth.currentUser;
      if (actual != null && actual.emailVerified) {
        await actual.getIdToken(true);
        return true;
      }
    } catch (e) {
      debugPrint('No se pudo actualizar la verificación del correo: $e');
    }
    return _auth.currentUser?.emailVerified ?? false;
  }

  static Future<UserCredential> signInWithEmail(String email, String password) {
    return _auth.signInWithEmailAndPassword(
        email: email.trim(), password: password);
  }

  static Future<void> sendPasswordResetEmail(String email) async {
    await _correosEnElIdiomaDeLaApp();
    await _auth.sendPasswordResetEmail(email: email.trim());
  }

  static Future<void> signOut() async {
    await AvisosService.olvidar();
    await AccesosPersonales.limpiarLocal();
    await _auth.signOut();
    if (!kIsWeb) {
      await GoogleSignIn().signOut();
    }
  }

  /// Traduce los codigos de error mas comunes de Firebase Auth a mensajes legibles.
  static String mensajeError(Object error) {
    if (error is FirebaseAuthException) {
      switch (error.code) {
        case 'invalid-email':
          return L10n.t.elEmailNoEsValido;
        case 'user-disabled':
          return L10n.t.estaCuentaFueDeshabilitada;
        case 'user-not-found':
          return L10n.t.noExisteUnaCuentaCon;
        case 'wrong-password':
        case 'invalid-credential':
          return L10n.t.emailOContrasenaIncorrectos;
        case 'email-already-in-use':
          return L10n.t.yaExisteUnaCuentaCon;
        case 'weak-password':
          return L10n.t.laContrasenaDebeTenerAl;
        default:
          return error.message ?? L10n.t.errorDeAutenticacion;
      }
    }
    return error.toString();
  }
}

// --- SERVICIO DE USUARIOS Y FRASES PREDEFINIDAS ---

class UsuarioService {
  static DocumentReference<Map<String, dynamic>> _ref(String uid) =>
      FirebaseFirestore.instance.collection('usuarios').doc(uid);

  static Future<void> guardarPerfil({
    required String uid,
    required String nombre,
    required String rol,
    String? email,
  }) async {
    await _ref(uid).set({
      'nombre': nombre,
      'rol': rol,
      'email': email,
      'esPro': false,
      'createdAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
  }

  static Future<Map<String, dynamic>?> obtenerPerfil(String uid) async {
    final snap = await _ref(uid).get();
    return snap.data();
  }

  /// Los accesos que la persona mandó al menú ☰ (en su orden), tal como están
  /// en su cuenta; null si nunca eligió.
  static Stream<Object?> streamAccesosMenu(String uid) =>
      _ref(uid).snapshots().map((snap) => snap.data()?['accesosMenu']);

  /// Guarda en la cuenta qué accesos van en el menú ☰ y en qué orden. Las
  /// reglas solo protegen esPro; si no se puede escribir (sin red, sin perfil)
  /// queda el guardado de este dispositivo.
  static Future<void> guardarAccesosMenu(String uid, List<String> ids) async {
    try {
      await _ref(uid).update({'accesosMenu': ids});
    } catch (_) {}
  }

  /// El orden de los botones del inicio, tal como está en la cuenta.
  static Stream<Object?> streamAccesosInicio(String uid) =>
      _ref(uid).snapshots().map((snap) => snap.data()?['accesosInicio']);

  /// Guarda juntas las dos listas: los accesos del menú ☰ y el orden del inicio.
  static Future<void> guardarAccesos(
      String uid, List<String> menu, List<String> inicio) async {
    try {
      await _ref(uid).update({'accesosMenu': menu, 'accesosInicio': inicio});
    } catch (_) {}
  }

  /// ¿Esta cuenta ya vio la guía de bienvenida (en cualquier celular)? Así no
  /// reaparece al reinstalar la app ni al entrar desde otro dispositivo.
  static Future<bool> guiaVistaEnCuenta(String uid) async {
    try {
      final snap = await _ref(uid).get();
      return snap.data()?['guiaVista'] == true;
    } catch (_) {
      return false;
    }
  }

  /// Avisos de "primera vez" (como la pista de la sala): true si es la primera
  /// vez en este celular Y en esta cuenta; en ese caso queda marcado. [clave] es
  /// el nombre de la preferencia local y el campo de la cuenta.
  static Future<bool> esPrimeraVez(String clave) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      if (prefs.getBool(clave) ?? false) return false;
      final uid =
          AuthService.esUsuarioRegistrado ? AuthService.currentUser?.uid : null;
      if (uid != null) {
        try {
          final snap = await _ref(uid).get();
          if (snap.data()?[clave] == true) {
            await prefs.setBool(clave, true);
            return false;
          }
        } catch (_) {}
      }
      await prefs.setBool(clave, true);
      if (uid != null) {
        try {
          await _ref(uid).set({clave: true}, SetOptions(merge: true));
        } catch (_) {}
      }
      return true;
    } catch (_) {
      return false; // sin almacenamiento no se insiste
    }
  }

  static Future<void> marcarGuiaVistaEnCuenta(String uid) async {
    try {
      await _ref(uid).set({'guiaVista': true}, SetOptions(merge: true));
    } catch (e) {
      debugPrint('No se pudo marcar la guía vista en la cuenta: $e');
    }
  }

  /// Stream reactivo de si el usuario tiene la versión Pro (habilita subir
  /// PDFs a su repertorio). El campo esPro nunca lo puede escribir el propio
  /// usuario: lo protegen las reglas de Firestore, y hoy se activa a mano
  /// desde la consola hasta que haya cobro real integrado.
  static Stream<bool> streamEsPro(String uid) {
    final perfil =
        _ref(uid).snapshots().map((snap) => snap.data()?['esPro'] == true);
    final email = AuthService.currentUser?.email;
    if (email == null || email.trim().isEmpty) return perfil;
    return combinarOr(perfil, ProGratisService.streamInvitado(email));
  }
}

/// Une dos flujos de sí/no en uno solo que vale "sí" si alguno lo es. Emite
/// recién cuando ambos ya contestaron (para que `.first` no devuelva un "no"
/// provisorio). Si [b] falla (por ejemplo sin permiso), cuenta como "no".
Stream<bool> combinarOr(Stream<bool> a, Stream<bool> b) {
  late final StreamController<bool> control;
  StreamSubscription<bool>? sa;
  StreamSubscription<bool>? sb;
  bool? va;
  bool? vb;
  bool? ultimo;
  void emitir() {
    if (va == null || vb == null) return;
    final v = va! || vb!;
    if (v != ultimo) {
      ultimo = v;
      control.add(v);
    }
  }

  control = StreamController<bool>(
    onListen: () {
      sa = a.listen((x) {
        va = x;
        emitir();
      }, onError: control.addError);
      sb = b.listen((x) {
        vb = x;
        emitir();
      }, onError: (_) {
        vb = false;
        emitir();
      });
    },
    onCancel: () async {
      await sa?.cancel();
      await sb?.cancel();
    },
  );
  return control.stream;
}

/// Lista de mails que tienen Pro gratis (colección `pro_gratis`, un documento
/// por mail en minúsculas). La administra la persona dueña desde la pantalla
/// [ProGratisScreen]; cada usuario solo puede leer el documento de SU mail
/// (lo exigen las reglas de Firestore), así que nadie ve la lista completa.
class ProGratisService {
  static CollectionReference<Map<String, dynamic>> get _col =>
      FirebaseFirestore.instance.collection('pro_gratis');

  static String normalizar(String email) => email.trim().toLowerCase();

  static bool emailValido(String email) =>
      RegExp(r'^[a-z0-9._%+\-]+@[a-z0-9\-]+(\.[a-z0-9\-]+)*\.[a-z]{2,}$')
          .hasMatch(normalizar(email));

  /// ¿Este mail está en la lista? Se actualiza solo.
  static Stream<bool> streamInvitado(String email) =>
      _col.doc(normalizar(email)).snapshots().map((s) => s.exists);

  static String? _uidAdmin;
  static Future<bool>? _esAdmin;

  /// ¿Esta cuenta administra la lista? Lo decide un documento `admins/{uid}`
  /// que solo se puede crear desde la consola de Firebase.
  static Future<bool> soyAdmin() {
    final uid = AuthService.currentUser?.uid;
    if (uid == null || !AuthService.esUsuarioRegistrado) {
      return Future.value(false);
    }
    if (_uidAdmin != uid) {
      _uidAdmin = uid;
      _esAdmin = () async {
        try {
          final s = await FirebaseFirestore.instance
              .collection('admins')
              .doc(uid)
              .get();
          return s.exists;
        } catch (_) {
          return false;
        }
      }();
    }
    return _esAdmin!;
  }

  static Stream<QuerySnapshot<Map<String, dynamic>>> lista() =>
      _col.orderBy('createdAt', descending: true).limit(500).snapshots();

  static Future<void> agregar(String email, String nota) =>
      _col.doc(normalizar(email)).set({
        'email': normalizar(email),
        'nota': nota.trim(),
        'createdAt': FieldValue.serverTimestamp(),
      });

  static Future<void> quitar(String email) =>
      _col.doc(normalizar(email)).delete();
}

/// Menú ⋮ → "Pro gratis": agregar y quitar los mails con Pro sin pagar. Solo
/// aparece para quien está en `admins`.
class ProGratisScreen extends StatefulWidget {
  const ProGratisScreen({super.key});

  @override
  State<ProGratisScreen> createState() => _ProGratisScreenState();
}

class _ProGratisScreenState extends State<ProGratisScreen> {
  final _mail = TextEditingController();
  final _nota = TextEditingController();
  bool _guardando = false;

  @override
  void dispose() {
    _mail.dispose();
    _nota.dispose();
    super.dispose();
  }

  Future<void> _agregar() async {
    final l = context.l10n;
    final messenger = ScaffoldMessenger.of(context);
    if (!ProGratisService.emailValido(_mail.text)) {
      messenger.showSnackBar(SnackBar(content: Text(l.proGratisMailInvalido)));
      return;
    }
    setState(() => _guardando = true);
    try {
      await ProGratisService.agregar(_mail.text, _nota.text);
      _mail.clear();
      _nota.clear();
      messenger.showSnackBar(SnackBar(content: Text(l.proGratisAgregado)));
    } catch (e) {
      messenger.showSnackBar(SnackBar(content: Text(mensajeError(l, e))));
    } finally {
      if (mounted) setState(() => _guardando = false);
    }
  }

  Future<void> _quitar(String mail) async {
    final l = context.l10n;
    final messenger = ScaffoldMessenger.of(context);
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        scrollable: true,
        title: Text(l.proGratisQuitarTitulo),
        content: Text(mail),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: Text(l.cancelar)),
          TextButton(
              onPressed: () => Navigator.pop(ctx, true), child: Text(l.quitar)),
        ],
      ),
    );
    if (ok != true) return;
    try {
      await ProGratisService.quitar(mail);
      messenger.showSnackBar(SnackBar(content: Text(l.proGratisQuitado)));
    } catch (e) {
      messenger.showSnackBar(SnackBar(content: Text(mensajeError(l, e))));
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    return Scaffold(
      appBar: AppBarAtras(title: Text(l.proGratisTitulo)),
      body: SafeArea(
        child: ListView(
          padding: rellenoFormulario(context),
          children: [
            Text(l.proGratisAyuda),
            const SizedBox(height: 16),
            TextField(
              controller: _mail,
              keyboardType: TextInputType.emailAddress,
              autocorrect: false,
              decoration: InputDecoration(
                  labelText: l.proGratisMail,
                  border: const OutlineInputBorder()),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _nota,
              maxLength: 80,
              decoration: InputDecoration(
                  labelText: l.proGratisNota,
                  border: const OutlineInputBorder()),
            ),
            FilledButton.icon(
              onPressed: _guardando ? null : _agregar,
              icon: const Icon(Icons.person_add_alt_1),
              label: Text(l.agregar),
            ),
            const SizedBox(height: 16),
            StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
              stream: ProGratisService.lista(),
              builder: (context, snap) {
                if (snap.hasError) {
                  return Text(l.errorDeConexion('${snap.error}'));
                }
                if (!snap.hasData) {
                  return const Center(child: CircularProgressIndicator());
                }
                final docs = snap.data!.docs;
                if (docs.isEmpty) {
                  return Text(l.proGratisVacio,
                      style: const TextStyle(color: Colors.grey));
                }
                return Column(
                  children: [
                    for (final d in docs)
                      ListTile(
                        contentPadding: EdgeInsets.zero,
                        leading: const Icon(Icons.workspace_premium),
                        title: Text('${d.data()['email'] ?? d.id}'),
                        subtitle: ('${d.data()['nota'] ?? ''}').isEmpty
                            ? null
                            : Text('${d.data()['nota']}'),
                        trailing: IconButton(
                          icon: const Icon(Icons.delete_outline),
                          tooltip: l.quitar,
                          onPressed: () => _quitar(d.id),
                        ),
                      ),
                  ],
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}

/// Historial de salas de una cuenta Pro (usuarios/{uid}/mis_salas/{codigoSala}).
/// Guarda una referencia liviana (no los pedidos/setlist en sí, esos siguen
/// viviendo en salas/{codigoSala}) para que un músico que toca en varias
/// bandas pueda volver a entrar sin memorizar el código. Función Pro: solo
/// se escribe cuando kFuncionesProGratisPorAhora o esPro==true (ver llamadas
/// en CrearSalaScreen y UnirmeSalaScreen).
class MisSalasService {
  static CollectionReference<Map<String, dynamic>> _ref(String uid) =>
      FirebaseFirestore.instance
          .collection('usuarios')
          .doc(uid)
          .collection('mis_salas');

  static Stream<QuerySnapshot<Map<String, dynamic>>> streamMisSalas(String uid,
      {int limite = kMaximoSalasHistorial}) {
    return _ref(uid)
        .orderBy('ultimoAcceso', descending: true)
        .limit(limite)
        .snapshots();
  }

  /// El id del documento es el propio código de sala: entrar de nuevo a la
  /// misma sala actualiza la referencia existente en vez de duplicarla.
  static Future<void> registrarAcceso({
    required String uid,
    required String codigoSala,
    required String rolUsado,
    String nombre = '',
  }) async {
    await _ref(uid).doc(codigoSala).set({
      'rolUsado': rolUsado,
      'nombre': nombre,
      'ultimoAcceso': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
  }

  static Future<void> renombrar(
      String uid, String codigoSala, String nombreSala) async {
    await _ref(uid).doc(codigoSala).update({'nombreSala': nombreSala});
  }

  static Future<void> quitar(String uid, String codigoSala) async {
    await _ref(uid).doc(codigoSala).delete();
  }

  /// Si la sala lleva mucho sin que la abras y ya está vacía (el servidor la
  /// borró por inactividad), la saca del historial y devuelve true. Ante
  /// cualquier duda (error, sin red) devuelve false y se entra normalmente.
  static Future<bool> quitarSiCaduco(
      String uid, String codigoSala, Map<String, dynamic> datos) async {
    try {
      final ultimo = (datos['ultimoAcceso'] as Timestamp?)?.toDate();
      if (!salaPudoCaducar(ultimo, DateTime.now())) return false;
      final sala =
          FirebaseFirestore.instance.collection('salas').doc(codigoSala);
      for (final sub in ['pedidos', 'setlist', 'secuencias', 'escenario']) {
        final r = await sala.collection(sub).limit(1).get();
        if (r.docs.isNotEmpty) return false;
      }
      await quitar(uid, codigoSala);
      return true;
    } catch (_) {
      return false;
    }
  }
}

/// Archivos que hay que borrar del almacenamiento al eliminar una cuenta, a
/// partir de los documentos de su repertorio y sus secuencias. Cada archivo
/// dice con qué proveedor se subió ('cloudflare_r2', 'supabase' o, los más viejos, 'firebase').
List<({String proveedor, String ruta})> archivosDeCuenta(
    Iterable<Map<String, dynamic>> documentos) {
  final archivos = <({String proveedor, String ruta})>[];
  for (final d in documentos) {
    final ruta = d['storagePath'] as String? ?? '';
    if (ruta.isEmpty) continue;
    archivos.add((
      proveedor: d['storageProvider'] as String? ?? 'firebase',
      ruta: ruta,
    ));
  }
  return archivos;
}

/// Eliminación de la cuenta y de todos sus datos (lo exige Google Play y la
/// política de privacidad). Orden: 1) volver a confirmar la identidad (si
/// falla, no se borró nada), 2) archivos del almacenamiento, 3) documentos de
/// Firestore, 4) la cuenta de Firebase Auth. Los pedidos y salas compartidos
/// con otras personas no se tocan: no son datos de la cuenta.
class CuentaService {
  static const _subcolecciones = [
    'frases',
    'mi_repertorio',
    'mis_secuencias',
    'mis_salas',
  ];

  /// True si la cuenta entra con email y contraseña (hay que pedirla).
  static bool get usaContrasena =>
      AuthService.currentUser?.providerData
          .any((p) => p.providerId == 'password') ??
      false;

  static Future<void> _reautenticar(String? contrasena) async {
    final user = AuthService.currentUser!;
    if (usaContrasena) {
      await user.reauthenticateWithCredential(EmailAuthProvider.credential(
          email: user.email!, password: contrasena ?? ''));
    } else if (kIsWeb) {
      await user.reauthenticateWithPopup(GoogleAuthProvider());
    } else {
      final g = await GoogleSignIn().signIn();
      if (g == null) throw Exception(L10n.t.inicioDeSesionConGoogle);
      final auth = await g.authentication;
      await user.reauthenticateWithCredential(GoogleAuthProvider.credential(
          accessToken: auth.accessToken, idToken: auth.idToken));
    }
  }

  static Future<void> _borrarArchivo(
      ({String proveedor, String ruta}) a) async {
    try {
      await borrarArchivoDe(a.proveedor, a.ruta);
    } catch (e) {
      debugPrint('No se pudo borrar un archivo de la cuenta: $e');
    }
  }

  static Future<void> eliminarCuenta({String? contrasena}) async {
    final user = AuthService.currentUser!;
    final uid = user.uid;
    await _reautenticar(contrasena);

    final fs = FirebaseFirestore.instance;
    final perfil = fs.collection('usuarios').doc(uid);
    // Grupos del cronograma: los propios se borran enteros y de los demás se sale.
    await GruposService.eliminarDatosDeCuenta(uid, user.email);
    final porColeccion = <String, QuerySnapshot<Map<String, dynamic>>>{};
    for (final c in _subcolecciones) {
      porColeccion[c] = await perfil.collection(c).get();
    }

    final archivos = archivosDeCuenta([
      for (final c in ['mi_repertorio', 'mis_secuencias'])
        ...porColeccion[c]!.docs.map((d) => d.data()),
    ]);
    for (final a in archivos) {
      await _borrarArchivo(a);
    }

    // Escenarios que creó (marcados en mis_salas al crearlos): se borran con la cuenta.
    for (final sala in porColeccion['mis_salas']!.docs) {
      if (sala.data()['escenarioDueno'] == true) {
        await EscenarioService.eliminarSiEsDueno(sala.id, uid);
      }
    }

    // Presencia y preferencias de monitoreo en las salas donde estuvo (para que
    // no quede su nombre).
    for (final sala in porColeccion['mis_salas']!.docs) {
      try {
        await EscenarioService.eliminarMonitoreo(sala.id, uid);
      } catch (e) {
        debugPrint('No se pudo borrar el monitoreo en ${sala.id}: $e');
      }
      try {
        await fs
            .collection('salas')
            .doc(sala.id)
            .collection('miembros')
            .doc(uid)
            .delete();
      } catch (e) {
        debugPrint('No se pudo quitar la presencia en ${sala.id}: $e');
      }
    }

    for (final snap in porColeccion.values) {
      for (var i = 0; i < snap.docs.length; i += 400) {
        final lote = fs.batch();
        for (final d in snap.docs.skip(i).take(400)) {
          lote.delete(d.reference);
        }
        await lote.commit();
      }
    }
    await perfil.delete();
    await AvisosService.olvidar(todos: true);
    await user.delete();
    await AuthService.signOut();
  }
}

/// Pantalla de "Eliminar mi cuenta" (menú de la cuenta): explica qué se borra,
/// vuelve a pedir la identidad y pide una confirmación final.
class EliminarCuentaScreen extends StatefulWidget {
  const EliminarCuentaScreen({super.key});

  @override
  State<EliminarCuentaScreen> createState() => _EliminarCuentaScreenState();
}

class _EliminarCuentaScreenState extends State<EliminarCuentaScreen> {
  final _contrasena = TextEditingController();
  bool _eliminando = false;
  String? _error;

  @override
  void dispose() {
    _contrasena.dispose();
    super.dispose();
  }

  Future<void> _eliminar() async {
    final l = context.l10n;
    final seguro = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        scrollable: true,
        title: Text(l.eliminarCuentaPregunta),
        content: Text(l.eliminarCuentaExplicacion),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: Text(l.cancelar)),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(l.eliminarDefinitivamente,
                style: const TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );
    if (seguro != true || !mounted) return;
    setState(() {
      _eliminando = true;
      _error = null;
    });
    final navegador = Navigator.of(context);
    final mensajero = ScaffoldMessenger.of(context);
    final textoListo = l.cuentaEliminada;
    final textoError = l.noSePudoEliminarCuenta;
    try {
      await CuentaService.eliminarCuenta(contrasena: _contrasena.text);
      mensajero.showSnackBar(SnackBar(content: Text(textoListo)));
      navegador.pushAndRemoveUntil(
        MaterialPageRoute(builder: (_) => const BienvenidaScreen()),
        (route) => false,
      );
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _eliminando = false;
        _error = e is FirebaseAuthException &&
                (e.code == 'wrong-password' || e.code == 'invalid-credential')
            ? AuthService.mensajeError(e)
            : textoError;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    return Scaffold(
      appBar: AppBarAtras(title: Text(l.eliminarCuenta)),
      body: ListView(
        padding: rellenoFormulario(context),
        children: [
          Icon(Icons.warning_amber_rounded,
              color: Colors.red.shade400, size: 48),
          const SizedBox(height: 16),
          Text(l.eliminarCuentaExplicacion),
          const SizedBox(height: 24),
          if (CuentaService.usaContrasena)
            TextField(
              controller: _contrasena,
              obscureText: true,
              enabled: !_eliminando,
              decoration: InputDecoration(
                  labelText: l.eliminarCuentaContrasena,
                  border: const OutlineInputBorder()),
            ),
          if (_error != null) ...[
            const SizedBox(height: 12),
            Text(_error!, style: const TextStyle(color: Colors.red)),
          ],
          const SizedBox(height: 24),
          if (_eliminando)
            Column(children: [
              const CircularProgressIndicator(),
              const SizedBox(height: 12),
              Text(l.eliminandoCuenta),
            ])
          else
            FilledButton(
              style: FilledButton.styleFrom(backgroundColor: Colors.red),
              onPressed: _eliminar,
              child: Text(l.eliminarDefinitivamente),
            ),
        ],
      ),
    );
  }
}

/// Registra el acceso a una sala en el historial de la cuenta (mis_salas) si
/// el usuario tiene cuenta real y la función Pro está habilitada (o gratis
/// por ahora vía kFuncionesProGratisPorAhora). No hace nada para invitados
/// anónimos ni cuentas sin Pro. Se llama desde CrearSalaScreen,
/// UnirmeSalaScreen al entrar a una sala.
Future<void> _registrarSalaSiCorresponde({
  required String codigoSala,
  required String rolUsado,
  String nombre = '',
}) async {
  if (!AuthService.esUsuarioRegistrado) return;
  final uid = AuthService.currentUser!.uid;
  final esPro = kFuncionesProGratisPorAhora ||
      await UsuarioService.streamEsPro(uid).first;
  if (!esPro) return;
  await MisSalasService.registrarAcceso(
    uid: uid,
    codigoSala: codigoSala,
    rolUsado: rolUsado,
    nombre: nombre,
  );
}

/// Frases predefinidas propias de cada usuario, en usuarios/{uid}/frases.
/// Los invitados (sin cuenta) usan AppConstants.pedidosRapidos directamente
/// y nunca tocan Firestore para esto.
class FrasesService {
  static CollectionReference<Map<String, dynamic>> _ref(String uid) =>
      FirebaseFirestore.instance
          .collection('usuarios')
          .doc(uid)
          .collection('frases');

  static Stream<QuerySnapshot<Map<String, dynamic>>> streamFrases(String uid) {
    return _ref(uid).orderBy('orden').limit(kMaximoFrases).snapshots();
  }

  static Future<void> agregarFrase(String uid, String texto, int orden) async {
    await _ref(uid).add({
      'texto': texto,
      'orden': orden,
      'createdAt': FieldValue.serverTimestamp(),
    });
  }

  static Future<void> editarFrase(String uid, String id, String texto) async {
    await _ref(uid).doc(id).update({'texto': texto});
  }

  static Future<void> eliminarFrase(String uid, String id) async {
    await _ref(uid).doc(id).delete();
  }

  /// Reescribe el orden de las frases según su posición en [idsEnOrden].
  static Future<void> reordenarFrases(
      String uid, List<String> idsEnOrden) async {
    final batch = FirebaseFirestore.instance.batch();
    for (var i = 0; i < idsEnOrden.length; i++) {
      batch.update(_ref(uid).doc(idsEnOrden[i]), {'orden': i});
    }
    await batch.commit();
  }

  /// Copia el set base (AppConstants.pedidosRapidos) a la colección personal
  /// del usuario, en el idioma que tenga la app en ese momento. Se llama una
  /// sola vez, al registrarse.
  static Future<void> copiarFrasesBaseParaUsuario(String uid) async {
    final frases = AppConstants.pedidosRapidos(L10n.t);
    final batch = FirebaseFirestore.instance.batch();
    for (var i = 0; i < frases.length; i++) {
      final doc = _ref(uid).doc();
      batch.set(doc, {
        'texto': frases[i],
        'orden': i,
        'createdAt': FieldValue.serverTimestamp(),
      });
    }
    await batch.commit();
  }
}

/// Máximo de fuentes de los botones Más / Menos, y largo de cada nombre.
const int kMaximoFuentes = 30;
const int kMaxCaracteresFuente = 20;

/// Las fuentes de los botones "Más / Menos" de Pedidos que eligió cada
/// persona. Se guardan como una lista en su perfil (usuarios/{uid}, campo
/// fuentesPedido): sin ese campo se usan las de siempre (AppConstants).
class FuentesService {
  static DocumentReference<Map<String, dynamic>> _doc(String uid) =>
      FirebaseFirestore.instance.collection('usuarios').doc(uid);

  /// Las fuentes propias, o null si nunca las personalizó.
  static Stream<List<String>?> streamFuentes(String uid) =>
      _doc(uid).snapshots().map((d) => fuentesDeDatos(d.data()));

  static List<String>? fuentesDeDatos(Map<String, dynamic>? datos) {
    final crudas = datos?['fuentesPedido'];
    if (crudas is! List) return null;
    final lista = limpiarFuentes(crudas.map((e) => '$e'));
    return lista;
  }

  /// Sin vacías ni repetidas (sin importar mayúsculas), recortadas y dentro
  /// de los límites.
  static List<String> limpiarFuentes(Iterable<String> fuentes) {
    final vistas = <String>{};
    final salida = <String>[];
    for (final f in fuentes) {
      var t = f.trim().replaceAll(RegExp(r'\s+'), ' ');
      if (t.length > kMaxCaracteresFuente) {
        t = t.substring(0, kMaxCaracteresFuente).trim();
      }
      if (t.isEmpty || !vistas.add(t.toLowerCase())) continue;
      salida.add(t);
      if (salida.length >= kMaximoFuentes) break;
    }
    return salida;
  }

  static Future<void> guardar(String uid, List<String> fuentes) =>
      _doc(uid).update({'fuentesPedido': limpiarFuentes(fuentes)});

  /// Vuelve a las fuentes de siempre.
  static Future<void> restablecer(String uid) =>
      _doc(uid).update({'fuentesPedido': FieldValue.delete()});
}

// --- SERVICIO DE COMPAÑEROS DE SALA (PRESENCIA PARA BUSCAR BIBLIOTECAS) ---

/// salas/{codigoSala} no tiene documento propio ni noción de membresía (ver
/// CONTEXTO_PARA_IA.md §6) — es solo un código compartido. Esta colección es
/// la única forma de saber "quién más anduvo por esta sala con una cuenta
/// real", para que el buscador de RepertorioService sepa en qué
/// usuarios/{uid}/mi_repertorio mirar al armar el setlist. Los invitados
/// anónimos no se registran acá: no tienen biblioteca, no aportan nada al
/// buscador.
class MiembrosSalaService {
  static CollectionReference<Map<String, dynamic>> _ref(String codigoSala) =>
      FirebaseFirestore.instance
          .collection('salas')
          .doc(codigoSala)
          .collection('miembros');

  /// Se llama al entrar a RequestScreen/SonidistaPage. No hace nada para
  /// invitados anónimos ni si falla (falta de red, etc.) — es best-effort,
  /// no debe romper el ingreso a la sala.
  static Future<void> registrarPresencia(String codigoSala) async {
    if (!AuthService.esUsuarioRegistrado) return;
    final user = AuthService.currentUser!;
    final perfil = await UsuarioService.obtenerPerfil(user.uid);
    final nombrePerfil = (perfil?['nombre'] as String?)?.trim();
    final nombre = (nombrePerfil != null && nombrePerfil.isNotEmpty)
        ? nombrePerfil
        : (user.email ?? 'Sin nombre');
    await _ref(codigoSala).doc(user.uid).set({
      'nombre': nombre,
      'ultimaConexion': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
  }

  /// Todas las cuentas reales que pasaron por esta sala, incluido el propio
  /// usuario (su presencia también queda registrada acá por
  /// registrarPresencia) — así el buscador de bibliotecas de la sala incluye
  /// la propia biblioteca junto a la de los compañeros.
  static Future<List<Map<String, dynamic>>> obtenerPresentes(
      String codigoSala) async {
    final snap = await _ref(codigoSala).get();
    return snap.docs.map((d) => {...d.data(), 'uid': d.id}).toList();
  }
}
