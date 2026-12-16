// Avisos del Cronograma en el celular. Parte de main.dart (ver su lista de `part`).
part of '../main.dart';

/// El servidor no aceptó el aviso ([estado] es el código HTTP).
class AvisoRechazado implements Exception {
  final int estado;
  const AvisoRechazado(this.estado);
}

/// A cuántos les llegó y a quiénes no (ids de integrante).
class ResultadoAviso {
  final int enviados;
  final List<String> sinApp;
  const ResultadoAviso(this.enviados, this.sinApp);
}

Future<Map<String, dynamic>> _pedirAvisos(
    String ruta, Map<String, dynamic> cuerpo,
    {required String tokenSesion, http.Client? cliente}) async {
  final c = cliente ?? http.Client();
  try {
    final r = await c
        .post(Uri.parse('$kR2WorkerUrl/avisos/$ruta'),
            headers: {
              'Authorization': 'Bearer $tokenSesion',
              'Content-Type': 'application/json',
            },
            body: jsonEncode(cuerpo))
        .timeout(const Duration(seconds: 20));
    if (r.statusCode != 200) throw AvisoRechazado(r.statusCode);
    return jsonDecode(r.body) as Map<String, dynamic>;
  } finally {
    if (cliente == null) c.close();
  }
}

/// Pide al servidor que avise: [tipo] "listo" (con [mes]) o "cambio" (con
/// [reunionId]). El texto lo pone el servidor, en el idioma de cada teléfono.
Future<ResultadoAviso> pedirAvisoDeCronograma({
  required String grupoId,
  required String tipo,
  String? mes,
  String? reunionId,
  required String tokenSesion,
  http.Client? cliente,
}) async {
  final j = await _pedirAvisos(
      'cronograma',
      {
        'grupoId': grupoId,
        'tipo': tipo,
        if (mes != null) 'mes': mes,
        if (reunionId != null) 'reunionId': reunionId,
      },
      tokenSesion: tokenSesion,
      cliente: cliente);
  return ResultadoAviso((j['enviados'] as num?)?.toInt() ?? 0,
      [for (final s in (j['sinApp'] as List? ?? const [])) s.toString()]);
}

/// El texto que ve quien avisó.
String textoDeResultadoAviso(AppLocalizations l, ResultadoAviso r,
    Map<String, String> nombresPorIntegrante) {
  final faltan = [
    for (final id in r.sinApp)
      if (nombresPorIntegrante[id] != null) nombresPorIntegrante[id]!
  ];
  return [
    l.cronoAvisoEnviado(r.enviados),
    if (faltan.isNotEmpty) l.cronoAvisoSinApp(faltan.join(', ')),
  ].join(' ');
}

/// Manda el aviso y devuelve qué decirle a quien lo pidió (nunca lanza).
Future<String> avisarDesdeLaApp({
  required AppLocalizations l,
  required String grupoId,
  required String tipo,
  String? mes,
  String? reunionId,
  required List<IntegranteGrupo> integrantes,
}) async {
  try {
    final sesion = await AuthService.currentUser?.getIdToken();
    if (sesion == null) return l.cronoAvisoError;
    final r = await pedirAvisoDeCronograma(
        grupoId: grupoId,
        tipo: tipo,
        mes: mes,
        reunionId: reunionId,
        tokenSesion: sesion);
    return textoDeResultadoAviso(
        l, r, {for (final i in integrantes) i.id: i.nombre});
  } on AvisoRechazado catch (e) {
    return e.estado == 429 ? l.cronoAvisoReciente : l.cronoAvisoError;
  } catch (e) {
    debugPrint('Avisos: $e');
    return l.cronoAvisoError;
  }
}

class AvisosService {
  static String? _registradoPara;
  static String? _tokenTelefono;
  static bool _iniciado = false;
  static bool _inicioListo = false;
  static RemoteMessage? _pendiente;

  /// La app ya eligió su primera pantalla: recién ahí se puede abrir encima
  /// el aviso que se tocó (antes, el arranque lo taparía).
  static Future<void> alTerminarElInicio() async {
    _inicioListo = true;
    final m = _pendiente;
    _pendiente = null;
    if (m != null) await _abrir(m);
  }

  /// Recibir avisos: solo en la app de Android. Avisar se puede desde la web.
  static bool get disponible =>
      !kIsWeb &&
      defaultTargetPlatform == TargetPlatform.android &&
      Firebase.apps.isNotEmpty;

  static FirebaseMessaging get _fcm => FirebaseMessaging.instance;

  static bool get _cuentaLista =>
      GruposService.hayCuentaReal && !AuthService.correoSinVerificar;

  /// Escucha los avisos que llegan y los que se tocan.
  static Future<void> iniciar() async {
    if (!disponible || _iniciado) return;
    _iniciado = true;
    try {
      FirebaseMessaging.onMessageOpenedApp.listen(_abrir);
      FirebaseMessaging.onMessage.listen(_mostrarConLaAppAbierta);
      _fcm.onTokenRefresh.listen((_) {
        _registradoPara = null;
        activar(pedirPermiso: false);
      });
      final inicial = await _fcm.getInitialMessage();
      if (inicial != null) await _abrir(inicial);
      await activar(pedirPermiso: false);
    } catch (e) {
      debugPrint('Avisos: $e');
    }
  }

  /// Registra este teléfono para la cuenta. Con [pedirPermiso] muestra el
  /// pedido de Android (se hace al entrar al Cronograma, no al abrir la app).
  static Future<void> activar({bool pedirPermiso = true}) async {
    if (!disponible || !_cuentaLista) return;
    final uid = AuthService.currentUser!.uid;
    if (_registradoPara == uid) return;
    try {
      final ajustes = pedirPermiso
          ? await _fcm.requestPermission()
          : await _fcm.getNotificationSettings();
      if (ajustes.authorizationStatus != AuthorizationStatus.authorized) return;
      final token = await _fcm.getToken();
      final sesion = await AuthService.currentUser?.getIdToken();
      if (token == null || sesion == null) return;
      await _pedirAvisos(
          'dispositivo',
          {
            'token': token,
            'idioma': PlatformDispatcher.instance.locale.languageCode,
          },
          tokenSesion: sesion);
      _tokenTelefono = token;
      _registradoPara = uid;
    } catch (e) {
      debugPrint('Avisos: no se pudo registrar el teléfono: $e');
    }
  }

  /// Deja de avisar a este teléfono (al cerrar sesión) o a todos los de la
  /// cuenta (al eliminarla). Nunca frena lo que se está haciendo.
  static Future<void> olvidar({bool todos = false}) async {
    if (!disponible || AuthService.currentUser == null) return;
    _registradoPara = null;
    try {
      final sesion = await AuthService.currentUser!.getIdToken();
      final token = todos ? null : (_tokenTelefono ?? await _fcm.getToken());
      if (sesion == null || (!todos && token == null)) return;
      await _pedirAvisos('olvidar', {if (token != null) 'token': token},
              tokenSesion: sesion)
          .timeout(const Duration(seconds: 5));
    } catch (e) {
      debugPrint('Avisos: no se pudo quitar el teléfono: $e');
    }
  }

  static void _mostrarConLaAppAbierta(RemoteMessage m) {
    final contexto = navegadorGlobal.currentContext;
    final texto = m.notification?.title;
    if (contexto == null || texto == null || !contexto.mounted) return;
    ScaffoldMessenger.maybeOf(contexto)?.showSnackBar(SnackBar(
      content: Text(texto),
      duration: const Duration(seconds: 8),
      action:
          SnackBarAction(label: L10n.t.cronoVer, onPressed: () => _abrir(m)),
    ));
  }

  /// Abre el cronograma del aviso, en el mes que cambió o quedó listo.
  static Future<void> _abrir(RemoteMessage m) async {
    final grupoId = m.data['grupoId'];
    if (m.data['tipo'] != 'cronograma' || grupoId is! String) return;
    if (!_inicioListo) {
      _pendiente = m;
      return;
    }
    if (!_cuentaLista) return;
    try {
      final grupo = await GruposService.cargarGrupo(grupoId);
      final nav = navegadorGlobal.currentState;
      if (grupo == null || nav == null) return;
      await nav.push(MaterialPageRoute(
          builder: (_) => GrupoScreen(
              grupoInicial: grupo,
              fechaResaltada: m.data['reunionId'] as String?,
              mesInicial: mesDesdeTexto(m.data['mes'] as String?))));
    } catch (e) {
      debugPrint('Avisos: no se pudo abrir el cronograma: $e');
    }
  }
}

/// 'AAAA-MM' como fecha del día 1, o null.
DateTime? mesDesdeTexto(String? s) => s == null ? null : fechaDesdeIso('$s-01');

// --- El cambio resaltado la primera vez que se entra ---

const String kClaveCambiosVistos = 'crono_cambios_vistos';

String claveDeCambio(ReunionCronograma r) => '${r.id}:${r.cambio?.id}';

/// Las fechas con un cambio avisado que esta persona tiene que ver resaltado:
/// figura en ellas, no lo hizo ella, la fecha no pasó y no lo vio antes. La
/// fecha [pedida] (la del aviso que se tocó) se muestra aunque ya la haya visto.
List<ReunionCronograma> cambiosSinVer(
  List<ReunionCronograma> reuniones, {
  required String? colPersona,
  required String? miIntegrante,
  required String miUid,
  required Set<String> vistos,
  required DateTime hoy,
  String? pedida,
}) {
  if (miIntegrante == null) return const [];
  final desde = fechaIso(hoy);
  return [
    for (final r in reuniones)
      if (r.cambio != null &&
          (r.id == pedida ||
              (r.cambio!.porUid != miUid &&
                  r.fecha.compareTo(desde) >= 0 &&
                  !vistos.contains(claveDeCambio(r)))) &&
          reunionIncluye(r, colPersona, miIntegrante))
        r
  ];
}

Future<Set<String>> leerCambiosVistos() async {
  try {
    final p = await SharedPreferences.getInstance();
    return (p.getStringList(kClaveCambiosVistos) ?? const []).toSet();
  } catch (_) {
    return {};
  }
}

Future<void> marcarCambiosVistos(Iterable<String> claves) async {
  try {
    final p = await SharedPreferences.getInstance();
    final lista = [
      ...(p.getStringList(kClaveCambiosVistos) ?? const <String>[])
    ];
    for (final c in claves) {
      if (!lista.contains(c)) lista.add(c);
    }
    // Las más viejas se olvidan: las fechas pasadas ya no se resaltan.
    final sobra = lista.length - 300;
    await p.setStringList(
        kClaveCambiosVistos, sobra > 0 ? lista.sublist(sobra) : lista);
  } catch (_) {}
}
