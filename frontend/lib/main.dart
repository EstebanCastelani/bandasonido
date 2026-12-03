import 'dart:async';

import 'dart:convert';

import 'dart:io' show Directory, File;

import 'dart:math';

import 'dart:ui' show PlatformDispatcher;

import 'package:audioplayers/audioplayers.dart';

import 'package:just_audio/just_audio.dart' as ja;

import 'package:cloud_firestore/cloud_firestore.dart';

import 'package:file_picker/file_picker.dart';

import 'package:firebase_app_check/firebase_app_check.dart';

import 'package:firebase_auth/firebase_auth.dart';

import 'package:firebase_core/firebase_core.dart';

import 'package:firebase_crashlytics/firebase_crashlytics.dart';

import 'package:flutter/foundation.dart'
    show kDebugMode, kIsWeb, listEquals, defaultTargetPlatform, TargetPlatform;

import 'package:flutter_localizations/flutter_localizations.dart';

// Textos traducidos (los genera Flutter desde lib/l10n/*.arb; ver l10n.yaml).
import 'l10n/app_localizations.dart';

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart'
    show RenderPhysicalShape, ScrollDirection;

import 'package:flutter/services.dart';

import 'package:google_sign_in/google_sign_in.dart';

import 'package:crypto/crypto.dart' show sha256;

import 'package:http/http.dart' as http;

import 'package:path_provider/path_provider.dart';

import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:appsonido_frontend/escenario.dart';
import 'package:firebase_analytics/firebase_analytics.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:in_app_update/in_app_update.dart';
import 'package:qr_flutter/qr_flutter.dart';

import 'package:share_plus/share_plus.dart';

import 'package:shared_preferences/shared_preferences.dart';

import 'package:syncfusion_flutter_pdf/pdf.dart' as sf_pdf;

import 'package:syncfusion_flutter_pdfviewer/pdfviewer.dart';

import 'package:vibration/vibration.dart';
import 'package:wakelock_plus/wakelock_plus.dart';

// Lo que corre en JS del navegador (conversor de MP3, reproductor con tono y
// tempo): en web es puente_web.dart; fuera de la web apunta a este mismo
// archivo, que define las versiones "no disponible" (ver SERVICIO DE SECUENCIAS).
import 'main.dart' if (dart.library.js_interop) 'puente_web.dart' as puente;

// --- CONFIGURACIÓN DE FIREBASE ---

const FirebaseOptions firebaseOptions = FirebaseOptions(
  apiKey: 'AIzaSyBmIF6Eq5Av-fgDSLIlEdRvAoWdKqth-rM',
  authDomain: 'appbandasonido.firebaseapp.com',
  projectId: 'appbandasonido',
  storageBucket: 'appbandasonido.firebasestorage.app',
  messagingSenderId: '784903375488',
  appId: '1:784903375488:web:6db920dbfb9ebbc6eef465',
);

/// Site key de reCAPTCHA v3 para Firebase App Check en Web. Se genera en

/// Firebase Console → App Check → registrar la app web → proveedor

/// reCAPTCHA v3 (requiere asociar el dominio estebancastelani.github.io en

/// https://www.google.com/recaptcha/admin primero). Mientras quede en null,

/// App Check no se activa — no rompe nada, es un opt-in explícito. Además,

/// activar App Check acá NO alcanza para bloquear tráfico falso: hay que

/// habilitar "Enforce" por producto (Firestore/Storage) en Firebase Console

/// → App Check, y eso sí puede cortar acceso real si algo está mal

/// configurado, así que no se activa solo.

const String? kAppCheckSiteKeyWeb = null;

Future<void> _activarAppCheckSiCorresponde() async {
  if (!kIsWeb || kAppCheckSiteKeyWeb == null) return;

  try {
    await FirebaseAppCheck.instance.activate(
      providerWeb: ReCaptchaV3Provider(kAppCheckSiteKeyWeb!),
    );
  } catch (e) {
    debugPrint("Error activando Firebase App Check: $e");
  }
}

/// Manda a Crashlytics los errores que cortan la app o que Flutter no atrapa,
/// para enterarse de las fallas en celulares que no son el propio. Solo en la
/// app instalada (no en la web ni mientras se desarrolla). Lleva el modelo del
/// celular, la versión de Android y el detalle técnico del error; no el
/// contenido de la app. Hay que declararlo en la política de privacidad y en
/// "Seguridad de los datos" de Google Play (registros de fallas).
Future<void> _activarRegistroDeErrores() async {
  // En desarrollo no se toca nada: así Flutter sigue mostrando los errores en
  // la consola de depuración.
  if (kIsWeb || kDebugMode) return;
  try {
    await FirebaseCrashlytics.instance.setCrashlyticsCollectionEnabled(true);
    FlutterError.onError = FirebaseCrashlytics.instance.recordFlutterFatalError;
    PlatformDispatcher.instance.onError = (error, stack) {
      FirebaseCrashlytics.instance.recordError(error, stack, fatal: true);
      return true;
    };
  } catch (e) {
    debugPrint('No se pudo activar el registro de errores: $e');
  }
}

/// Estadísticas anónimas de uso, OPCIONALES: apagadas hasta que la persona
/// acepte (aviso de una sola vez o interruptor en Configuración). Solo cuentan
/// que se usó una función; nunca nombres, correos, códigos de sala ni texto.
/// No corren en la web ni cuando Firebase no está iniciado (pruebas). Hay que
/// declararlas en la política de privacidad y en "Seguridad de los datos" de
/// Google Play ("Actividad en la aplicación").
class EstadisticasService {
  static const String _clave = 'estadisticas_uso';
  static bool? _activo;

  /// Si se puede medir en este dispositivo (app instalada con Firebase).
  static bool get disponible => !kIsWeb && Firebase.apps.isNotEmpty;

  /// null = todavía no eligió.
  static Future<bool?> elegido() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      return prefs.getBool(_clave);
    } catch (_) {
      return null;
    }
  }

  static Future<void> iniciar() async {
    if (!disponible) return;
    _activo = await elegido();
    await _aplicar(_activo == true);
  }

  static Future<void> guardar(bool valor) async {
    _activo = valor;
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool(_clave, valor);
    } catch (_) {}
    await _aplicar(valor);
  }

  static Future<void> _aplicar(bool valor) async {
    if (!disponible) return;
    try {
      await FirebaseAnalytics.instance.setAnalyticsCollectionEnabled(valor);
    } catch (e) {
      debugPrint('No se pudo cambiar las estadísticas: $e');
    }
  }

  /// Anota que se usó una función. No hace nada si la persona no aceptó.
  static void evento(String nombre) {
    if (_activo != true || !disponible) return;
    try {
      FirebaseAnalytics.instance.logEvent(name: nombre).catchError((_) {});
    } catch (_) {}
  }
}

/// Pregunta una sola vez si quiere ayudar con estadísticas anónimas.
Future<void> preguntarEstadisticasSiHaceFalta(BuildContext context) async {
  if (!EstadisticasService.disponible) return;
  if (await EstadisticasService.elegido() != null) return;
  if (!context.mounted) return;
  final l = context.l10n;
  final acepta = await showDialog<bool>(
    context: context,
    barrierDismissible: false,
    builder: (c) => AlertDialog(
      title: Text(l.estadPreguntaTitulo),
      content: SingleChildScrollView(child: Text(l.estadPreguntaTexto)),
      actions: [
        TextButton(
            onPressed: () => Navigator.pop(c, false), child: Text(l.estadNo)),
        FilledButton(
            onPressed: () => Navigator.pop(c, true), child: Text(l.estadSi)),
      ],
    ),
  );
  await EstadisticasService.guardar(acepta == true);
}

/// Configuración > estadísticas: interruptor y qué se envía.
class EstadisticasScreen extends StatefulWidget {
  const EstadisticasScreen({super.key});

  @override
  State<EstadisticasScreen> createState() => _EstadisticasScreenState();
}

class _EstadisticasScreenState extends State<EstadisticasScreen> {
  bool _activo = false;

  @override
  void initState() {
    super.initState();
    EstadisticasService.elegido().then((v) {
      if (mounted) setState(() => _activo = v == true);
    });
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    return Scaffold(
      appBar: AppBarAtras(title: Text(l.estadTitulo)),
      body: SafeArea(
        child: ListView(
          padding: rellenoFormulario(context),
          children: [
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: Text(l.estadTitulo),
              subtitle: Text(l.estadSub),
              value: _activo,
              onChanged: (v) {
                setState(() => _activo = v);
                EstadisticasService.guardar(v);
              },
            ),
            const SizedBox(height: 16),
            Text(l.estadQueSeEnvia,
                style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 8),
            Text(l.estadDetalle),
          ],
        ),
      ),
    );
  }
}

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  try {
    // En Android, FirebaseInitProvider ya crea la app DEFAULT desde
    // google-services.json antes de que corra main(). Inicializarla de nuevo
    // da [core/duplicate-app]: en ese caso se reutiliza la existente. Antes se
    // salteaban la persistencia offline, App Check y Crashlytics (todo estaba
    // en el mismo try).
    try {
      await Firebase.initializeApp(options: firebaseOptions);
    } on FirebaseException catch (e) {
      if (e.code != 'duplicate-app') rethrow;
      debugPrint(
          'Firebase DEFAULT ya existía (FirebaseInitProvider); se reutiliza.');
    }

    // Setlist, cifrados y pedidos quedan guardados en el dispositivo para
    // seguir viéndose sin red (en Android/iOS ya era así; en web hay que
    // pedirlo). Si el navegador no lo permite, la app sigue igual.
    // Solo para pruebas en desarrollo: apunta Firestore a un emulador local
    // (flutter run --dart-define=FIRESTORE_EMULATOR=127.0.0.1:8080). En una
    // compilación de release (la que se publica) no hace nada.
    const emulador = String.fromEnvironment('FIRESTORE_EMULATOR');
    final usaEmulador = !const bool.fromEnvironment('dart.vm.product') &&
        emulador.contains(':');
    try {
      FirebaseFirestore.instance.settings =
          Settings(persistenceEnabled: !usaEmulador);
      if (usaEmulador) {
        final partes = emulador.split(':');
        FirebaseFirestore.instance
            .useFirestoreEmulator(partes[0], int.parse(partes[1]));
        // Con credenciales de verdad el emulador no reconoce al usuario: para
        // probar se usa también el emulador de Auth (puerto 9099).
        await FirebaseAuth.instance.useAuthEmulator(partes[0], 9099);
      }
    } catch (e) {
      debugPrint('No se pudo activar el guardado sin conexión: $e');
    }

    await _activarAppCheckSiCorresponde();
    await _activarRegistroDeErrores();
    await EstadisticasService.iniciar();
  } catch (e) {
    debugPrint("Error inicializando Firebase: $e");
  }

  await AccesosPersonales.cargar();
  await DivisionPedidos.cargar();

  runApp(const SoundCheckProApp());
  // Con la primera pantalla ya dibujada, para no demorar el arranque.
  WidgetsBinding.instance
      .addPostFrameCallback((_) => unawaited(ActualizacionPlay.revisar()));
}

/// Al abrir la app, si Google Play tiene una versión nueva muestra su pantalla
/// de actualización a pantalla completa (se descarga e instala sin salir). Si la
/// persona la cierra, sigue usando la app: a minutos de un show nadie debe
/// quedarse afuera, y se vuelve a ofrecer la próxima vez que la abra. En la web,
/// sin conexión o en una instalación que no es de Play no hace nada.
class ActualizacionPlay {
  /// Los parámetros son para las pruebas; sin ellos se usa Google Play.
  static Future<void> revisar({
    Future<AppUpdateInfo> Function()? consultar,
    Future<void> Function()? actualizar,
  }) async {
    if (kIsWeb || defaultTargetPlatform != TargetPlatform.android) return;
    try {
      final info = await (consultar ?? InAppUpdate.checkForUpdate)();
      if (!hayQueOfrecer(info)) return;
      if (actualizar != null) {
        await actualizar();
      } else {
        await InAppUpdate.performImmediateUpdate();
      }
    } catch (e) {
      debugPrint('No se pudo buscar actualizaciones: $e');
    }
  }

  /// Hay una versión nueva que se puede instalar ya, o quedó una a medias.
  static bool hayQueOfrecer(AppUpdateInfo info) =>
      info.updateAvailability ==
          UpdateAvailability.developerTriggeredUpdateInProgress ||
      (info.updateAvailability == UpdateAvailability.updateAvailable &&
          info.immediateUpdateAllowed);
}

// --- MODELOS Y CONSTANTES ---

enum UserRole { musico, cantante }

extension UserRoleTexto on UserRole {
  /// Texto GUARDADO (prefs/Firestore) y que lee rolesDesdeEtiqueta: siempre
  /// en español, sea cual sea el idioma de la app, para que lo que ya está
  /// guardado siga funcionando. Para mostrarlo usar [nombre].
  String get etiqueta => switch (this) {
        UserRole.musico => 'Músico',
        UserRole.cantante => 'Cantante',
      };

  /// Texto para MOSTRAR, en el idioma de la app.
  String nombre(AppLocalizations l) => switch (this) {
        UserRole.musico => l.rolMusico,
        UserRole.cantante => l.rolCantante,
      };
}

/// Un rol guardado ("Músico y Cantante", "Sonidista", o uno escrito a mano
/// como "guitarrista") traducido al idioma de la app para mostrarlo. Lo que
/// no reconoce lo devuelve igual: es un texto que escribió la persona.
String rolParaMostrar(AppLocalizations l, String guardado) {
  final t = guardado.toLowerCase().replaceAll('ú', 'u').trim();
  if (t == 'sonidista') return l.rolSonidista;
  if (t == 'otro') return l.rolOtro;
  final roles = {
    if (t.contains('musico')) UserRole.musico,
    if (t.contains('cantante')) UserRole.cantante,
  };
  // Solo se traduce si el texto es exactamente lo que armaría etiquetaRoles.
  if (roles.isNotEmpty &&
      etiquetaRoles(roles).toLowerCase().replaceAll('ú', 'u') == t) {
    return textoRoles(l, roles);
  }
  return guardado;
}

/// Tope de pedidos que se muestran por sala (D-08 de REQUISITOS.md).
const int kMaximoPedidosVisibles = 200;

/// Topes de las demás escuchas en vivo de Firestore: cada documento que
/// llega cuenta como una lectura, así que ninguna escucha trae sin límite
/// (se cobra por lectura y cada integrante de la sala escucha lo mismo).
/// Son holgados: no se notan en el uso normal.
const int kMaximoSetlist = 200;
const int kMaximoSecuenciasSala = 100;
const int kMaximoBiblioteca = 1000;
const int kMaximoFrases = 100;
const int kMaximoSalasHistorial = 100;

/// Cuántas salas recientes ve en "Mis salas" una cuenta sin Pro. Las demás
/// quedan guardadas y vuelven si la cuenta pasa a Pro.
const int kMaxSalasGratis = 2;

/// Días sin actividad tras los cuales el servidor borra una sala (el mismo valor
/// que DIAS_INACTIVA_SALA en worker/wrangler.toml).
const int kDiasSalaCaducada = 180;

/// ¿Pasó tanto tiempo desde el último acceso que la sala pudo haberse borrado?
/// Sin fecha no se puede saber: se supone que no.
bool salaPudoCaducar(DateTime? ultimoAcceso, DateTime ahora,
    {int dias = kDiasSalaCaducada}) {
  if (ultimoAcceso == null) return false;
  return ahora.difference(ultimoAcceso).inDays >= dias;
}

/// Palabras COMPLETAS que indican un rol de sonido: sonidista, sonido, FOH,
/// monitorista, audio, sound (sound engineer), som (portugués), fónico
/// (italiano), Tontechniker (alemán), "du son" (francés) y "del suono"
/// (italiano). Se busca por palabra entera para que "Somos Mil" no cuente.
final RegExp _palabrasSonido = RegExp(
  r'\b(?:sonidista|sonido|foh|monitorista|sound|audio|som|fonico|tontechniker|du son|del suono)\b',
);

/// Funciones musicales: si el rol nombra alguna junto con una de sonido
/// ("músico y sonidista") es ambiguo y se le pregunta a la persona.
final RegExp _palabrasMusica = RegExp(
  r'\b(?:musico|cantante|vocalista|corista|guitarrista|bajista|baterista|tecladista|pianista|percusionista|violinista|saxofonista|trompetista|director|musician|singer|guitarist|bassist|drummer|keyboardist|pianist|vocalist|musicien|chanteur|musicista)\b',
);

String _normalizarRol(String rol) {
  const de = 'áàäâéèëêíìïîóòöôúùüûñç';
  const a = 'aaaaeeeeiiiioooouuuunc';
  final t = StringBuffer();
  for (final c in rol.toLowerCase().trim().split('')) {
    final i = de.indexOf(c);
    t.write(i >= 0 ? a[i] : c);
  }
  return t.toString();
}

/// true si el rol escrito es SOLO de sonido (sonidista, técnico de sonido,
/// FOH, sound engineer...): esa persona entra directo al panel del sonidista.
bool esRolSonidista(String rol) {
  final t = _normalizarRol(rol);
  return _palabrasSonido.hasMatch(t) && !_palabrasMusica.hasMatch(t);
}

/// true si el rol menciona sonido Y otra función ("Músico y sonidista"):
/// hay que preguntar a dónde quiere entrar.
bool esRolSonidoAmbiguo(String rol) {
  final t = _normalizarRol(rol);
  return _palabrasSonido.hasMatch(t) && _palabrasMusica.hasMatch(t);
}

/// A dónde entra la persona según su rol: true = panel del sonidista, false =
/// pantalla de pedidos, null = canceló el diálogo (se queda donde está).
Future<bool?> decidirEntradaSonidista(BuildContext context, String rol) async {
  if (esRolSonidista(rol)) return true;
  if (!esRolSonidoAmbiguo(rol)) return false;
  final l = context.l10n;
  return showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      scrollable: true,
      title: Text(l.entrarComoSonidistaPregunta),
      content: Text(l.entrarComoSonidistaDetalle),
      actions: [
        TextButton(
            onPressed: () => Navigator.pop(ctx), child: Text(l.cancelar)),
        TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(l.pantallaDePedidos)),
        TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(l.panelDelSonidista)),
      ],
    ),
  );
}

/// Carpeta de las cachés de archivos (PDF y pistas). Es la de datos de la app y
/// NO la temporal: Android vacía la temporal cuando falta espacio, y entonces
/// toda la banda volvería a bajar los mismos archivos en cada ensayo.
Future<Directory> carpetaDeCache(String nombre) async {
  final base = await getApplicationSupportDirectory();
  final d = Directory('${base.path}/$nombre');
  if (!await d.exists()) await d.create(recursive: true);
  return d;
}

/// Nombre estable (16 caracteres hexadecimales) del archivo local de una pista,
/// calculado desde su URL. Dos hashes de 32 bits distintos para que sea casi
/// imposible que dos pistas distintas compartan archivo.
String claveCache(String url) {
  var a = 0x811c9dc5;
  var b = 0x01000193;
  for (final c in url.codeUnits) {
    a ^= c;
    a = (a + (a << 1) + (a << 4) + (a << 7) + (a << 8) + (a << 24)) &
        0xFFFFFFFF;
    b = ((b * 31) + c) & 0xFFFFFFFF;
  }
  return a.toRadixString(16).padLeft(8, '0') +
      b.toRadixString(16).padLeft(8, '0');
}

/// Qué archivos de la caché de pistas conviene borrar: las descargas a medias
/// (.part) con más de [parcialViejo], y las pistas que sobran por encima de
/// [maximo] (se borran primero las más viejas; las de [conservar] nunca).
List<String> archivosParaBorrar(
  List<({String nombre, DateTime fecha})> existentes,
  Set<String> conservar, {
  int maximo = 12,
  Duration parcialViejo = const Duration(days: 1),
  DateTime? ahora,
}) {
  final ahoraReal = ahora ?? DateTime.now();
  final borrar = <String>[];
  final pistas = <({String nombre, DateTime fecha})>[];
  for (final e in existentes) {
    if (e.nombre.endsWith('.part')) {
      if (ahoraReal.difference(e.fecha) > parcialViejo) borrar.add(e.nombre);
    } else {
      pistas.add(e);
    }
  }
  final protegidas = pistas.where((e) => conservar.contains(e.nombre)).length;
  var lugar = maximo - protegidas;
  final otras = pistas.where((e) => !conservar.contains(e.nombre)).toList()
    ..sort((x, y) => y.fecha.compareTo(x.fecha));
  for (final e in otras) {
    if (lugar > 0) {
      lugar--;
    } else {
      borrar.add(e.nombre);
    }
  }
  return borrar;
}

/// Texto entendible para un error técnico (excepción de Firebase, red...):
/// al usuario no se le muestra el código interno, solo qué pasó y qué hacer.
String mensajeError(AppLocalizations l, Object? e) {
  final t = '$e'.toLowerCase();
  if (t.contains('permission-denied') ||
      t.contains('insufficient permissions')) {
    return l.errorSinPermiso;
  }
  if (t.contains('network') ||
      t.contains('channel-error') ||
      t.contains('unavailable') ||
      t.contains('timeout') ||
      t.contains('socketexception') ||
      t.contains('failed host lookup')) {
    return l.errorSinConexion;
  }
  return l.errorGenerico;
}

/// Pregunta si de verdad quiere salir de la sala (un toque suelto en el
/// escenario no debería sacar a nadie). true = salir.
Future<bool> confirmarSalidaSala(BuildContext context) async {
  final l = context.l10n;
  final salir = await showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      scrollable: true,
      title: Text(l.salirDeLaSalaPregunta),
      content: Text(l.salirDeLaSalaDetalle),
      actions: [
        TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(l.cancelar)),
        TextButton(
            onPressed: () => Navigator.pop(ctx, true), child: Text(l.salir)),
      ],
    ),
  );
  return salir ?? false;
}

/// Después de salir de una sala: va al inicio o, si se entró desde "Mis
/// salas", vuelve a esa lista (con el inicio debajo) para elegir otra sala.
void irAlSalirDeSala(BuildContext context, {bool volverAMisSalas = false}) {
  final nav = Navigator.of(context);
  nav.pushAndRemoveUntil(
    MaterialPageRoute(builder: (_) => const IngressMenuScreen()),
    (route) => false,
  );
  if (volverAMisSalas) {
    nav.push(MaterialPageRoute(builder: (_) => const MisSalasScreen()));
  }
}

/// Versión de la app que se muestra en Configuración. Tiene que coincidir
/// con `version:` de pubspec.yaml (lo verifica una prueba).
const String kVersionApp = '1.4.0';

/// Dirección pública de la versión web (para armar el enlace de una sala).
const String kUrlWeb =
    'https://sound-check-pro-web.sound-check-pro-archivos.workers.dev/';

/// Largo máximo de un pedido escrito a mano (también se debería exigir en las reglas).
const int kMaxCaracteresPedido = 200;

/// Largo máximo del nombre con el que se entra a una sala. Las reglas de
/// Firestore aceptan hasta 80 (presencia) y 100 (pedido): este tope va por debajo.
const int kMaxCaracteresNombre = 60;

/// Cómo terminó el intento de enviar un pedido.
enum ResultadoEnvio { enviado, pendiente, fallo }

/// Espera la confirmación de un envío hasta [espera]. Sin red, Firestore deja
/// el envío en cola (no falla ni termina): ahí se devuelve [pendiente] para
/// avisar a la persona en vez de mostrarle un "Enviado" que todavía no es cierto.
Future<ResultadoEnvio> esperarEnvio(Future<void> envio,
    {Duration espera = const Duration(seconds: 4)}) async {
  try {
    await envio.timeout(espera);
    return ResultadoEnvio.enviado;
  } on TimeoutException {
    return ResultadoEnvio.pendiente;
  } catch (_) {
    return ResultadoEnvio.fallo;
  }
}

/// Hay que avisar "sin conexión" solo si alguna vez llegaron datos reales del
/// servidor y ahora lo que se ve viene de la memoria (la primera carga también
/// puede venir del caché y no es una caída).
bool mostrarAvisoSinConexion(
        {required bool vioServidor, required bool desdeCache}) =>
    vioServidor && desdeCache;

/// Código de sala de un enlace del tipo `.../?sala=ABCD2345` (null si no hay o no es válido).
String? codigoDeSalaDesdeUri(Uri uri) {
  final codigo = uri.queryParameters['sala']?.trim().toUpperCase();
  if (codigo == null || !RegExp(r'^[A-Z0-9]{8}$').hasMatch(codigo)) return null;
  return codigo;
}

/// Largo del código de una invitación a un cronograma.
const int kLargoCodigoInvitacion = 20;

/// Código al azar para invitar a un cronograma (no se puede adivinar).
String generarCodigoInvitacion() {
  const alfabeto =
      'ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789';
  final azar = Random.secure();
  return List.generate(kLargoCodigoInvitacion,
      (_) => alfabeto[azar.nextInt(alfabeto.length)]).join();
}

/// El enlace que se comparte para pedir unirse a un cronograma. Android lo abre
/// en la app (ver AndroidManifest.xml); si no, en la web.
String enlaceDeInvitacion(String codigo) => '${kUrlWeb}unirse?i=$codigo';

/// Código de invitación de un enlace `.../unirse?i=...`, o null.
String? codigoDeInvitacionDesdeUri(Uri uri) {
  final partes = uri.pathSegments.where((p) => p.isNotEmpty).toList();
  if (partes.isEmpty || partes.last != 'unirse') return null;
  final c = uri.queryParameters['i'] ?? '';
  return RegExp('^[A-Za-z0-9]{$kLargoCodigoInvitacion}\$').hasMatch(c)
      ? c
      : null;
}

/// La invitación que se abrió y todavía no se resolvió. Se recuerda en el
/// equipo porque antes puede hacer falta iniciar sesión o verificar el correo.
class InvitacionPendiente {
  static const _clave = 'invitacion_pendiente';
  static bool _abierta = false;

  static Future<void> guardar(String codigo) async {
    try {
      final p = await SharedPreferences.getInstance();
      await p.setString(_clave, codigo);
    } catch (_) {}
  }

  static Future<String?> leer() async {
    try {
      final p = await SharedPreferences.getInstance();
      return p.getString(_clave);
    } catch (_) {
      return null;
    }
  }

  static Future<void> olvidar() async {
    try {
      final p = await SharedPreferences.getInstance();
      await p.remove(_clave);
    } catch (_) {}
  }

  /// Abre la pantalla de la invitación si hay una pendiente y no está ya
  /// abierta. [pantallaNueva] indica que se acaba de rehacer la navegación
  /// (la anterior, si la había, ya no está).
  static Future<void> abrirSiHay({bool pantallaNueva = false}) async {
    if (pantallaNueva) _abierta = false;
    final codigo = await leer();
    if (codigo == null || _abierta) return;
    // Sin el correo verificado se espera: quedará pendiente.
    if (AuthService.correoSinVerificar) return;
    final nav = navegadorGlobal.currentState;
    if (nav == null) return;
    _abierta = true;
    await nav.push(
        MaterialPageRoute(builder: (_) => InvitacionScreen(codigo: codigo)));
    _abierta = false;
  }
}

/// Código de sala dentro de lo que leyó el escáner de QR: un enlace de sala
/// (`.../?sala=ABCD2345`) o el código suelto. Null si no es de una sala.
String? codigoDeSalaDesdeTexto(String? texto) {
  final t = texto?.trim() ?? '';
  if (t.isEmpty) return null;
  final suelto = t.toUpperCase();
  if (RegExp(r'^[A-Z0-9]{8}$').hasMatch(suelto)) return suelto;
  final uri = Uri.tryParse(t);
  return uri == null ? null : codigoDeSalaDesdeUri(uri);
}

/// Política de privacidad pública (Google Play exige un enlace dentro de la
/// app). Es una página de la web (frontend/web/privacidad.html).
const String kUrlPoliticaPrivacidad = '${kUrlWeb}privacidad';

/// Abre la política de privacidad en el navegador.
Future<void> abrirPoliticaPrivacidad(BuildContext context) async {
  final mensajero = ScaffoldMessenger.of(context);
  final fallo = context.l10n.noSePudoAbrirElEnlace;
  var abierto = false;
  try {
    abierto = await launchUrl(Uri.parse(kUrlPoliticaPrivacidad),
        mode: LaunchMode.externalApplication);
  } catch (_) {}
  if (!abierto) mensajero.showSnackBar(SnackBar(content: Text(fallo)));
}

/// Correo de soporte y de reportes de problemas.
const String kCorreoSoporte = 'checkprosound@gmail.com';

/// Datos técnicos que acompañan un reporte (versión, sistema, idioma y cuenta).
String datosTecnicosDeReporte(BuildContext context) {
  final sistema = kIsWeb ? 'web' : defaultTargetPlatform.name;
  final cuenta = AuthService.currentUser?.email ?? '-';
  return 'Sound Check Pro $kVersionApp\n'
      'Sistema: $sistema\n'
      'Idioma: ${Localizations.localeOf(context).languageCode}\n'
      'Cuenta: $cuenta';
}

/// Abre el correo del usuario dirigido a soporte. [conReporte] agrega el
/// asunto y los datos técnicos para reportar un problema.
Future<void> escribirASoporte(BuildContext context,
    {required bool conReporte}) async {
  final l = context.l10n;
  final mensajero = ScaffoldMessenger.of(context);
  final fallo = l.noSePudoAbrirElEnlace;
  var uri = 'mailto:$kCorreoSoporte';
  if (conReporte) {
    final cuerpo = '${l.acercaReporteIntro}\n\n\n---\n'
        '${l.acercaReporteTecnico}\n${datosTecnicosDeReporte(context)}';
    uri += '?subject=${Uri.encodeComponent(l.acercaReporteAsunto)}'
        '&body=${Uri.encodeComponent(cuerpo)}';
  }
  var abierto = false;
  try {
    abierto = await launchUrl(Uri.parse(uri));
  } catch (_) {}
  if (!abierto) mensajero.showSnackBar(SnackBar(content: Text(fallo)));
}

/// Pantalla "Acerca de": versión, novedades, reporte de problemas, soporte y
/// política de privacidad.
class AcercaDeScreen extends StatelessWidget {
  const AcercaDeScreen({super.key});

  Widget _fila(BuildContext context, IconData icono, String titulo, String sub,
      VoidCallback alTocar) {
    return Card(
      child: ListTile(
        leading: Icon(icono, color: context.acento),
        title: Text(titulo),
        subtitle: Text(sub),
        onTap: alTocar,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    return Scaffold(
      appBar: AppBarAtras(title: Text(l.acercaDe)),
      body: SafeArea(
        child: ListView(
          padding: rellenoFormulario(context),
          children: [
            const SizedBox(height: 8),
            const Center(
                child: Text('SOUND CHECK PRO',
                    style: TextStyle(fontSize: 20, letterSpacing: 1))),
            const SizedBox(height: 4),
            Center(child: Text(l.versionApp(kVersionApp))),
            const SizedBox(height: 16),
            _fila(context, Icons.auto_awesome, l.acercaNovedades,
                l.acercaNovedadesSub, () {
              showDialog<void>(
                context: context,
                builder: (_) => AlertDialog(
                  title: Text(l.acercaNovedades),
                  content: SingleChildScrollView(
                      child: Text(l.acercaNovedadesTexto)),
                  actions: [
                    TextButton(
                        onPressed: () => Navigator.pop(context),
                        child: Text(
                            MaterialLocalizations.of(context).okButtonLabel)),
                  ],
                ),
              );
            }),
            _fila(
                context,
                Icons.bug_report_outlined,
                l.acercaReportar,
                l.acercaReportarSub,
                () => escribirASoporte(context, conReporte: true)),
            _fila(
                context,
                Icons.mail_outline,
                l.acercaSoporte,
                l.acercaSoporteSub,
                () => escribirASoporte(context, conReporte: false)),
            _fila(context, Icons.shield_outlined, l.politicaDePrivacidad, '',
                () => abrirPoliticaPrivacidad(context)),
          ],
        ),
      ),
    );
  }
}

/// Enlace para unirse a una sala desde el navegador.
String enlaceDeSala(String codigo) => '$kUrlWeb?sala=$codigo';

/// Muestra el código QR y el enlace de la sala para que otros se unan: se
/// escanea con la cámara del celular y abre la web con el código cargado.
Future<void> mostrarCompartirSala(BuildContext context, String codigo) {
  return showDialog<void>(
    context: context,
    builder: (context) => AlertDialog(
      title: Text(context.l10n.compartirSalaTitulo),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Tamaño fijo: QrImageView usa un LayoutBuilder, que no se puede
            // medir dentro de un AlertDialog (falla en modo debug).
            SizedBox(
              width: 224,
              height: 224,
              child: ColoredBox(
                color: Colors.white,
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: QrImageView(
                    data: enlaceDeSala(codigo),
                    size: 200,
                    backgroundColor: Colors.white,
                    semanticsLabel: context.l10n.compartirSalaTitulo,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 12),
            Text(codigo,
                style: TextStyle(
                    fontSize: 28,
                    fontWeight: FontWeight.bold,
                    letterSpacing: 2,
                    color: context.acento)),
            const SizedBox(height: 8),
            Text(context.l10n.compartirSalaAyuda,
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 13)),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () {
            Clipboard.setData(ClipboardData(text: codigo));
            ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(content: Text(context.l10n.codigoDeSalaCopiado)));
          },
          child: Text(context.l10n.copiar),
        ),
        TextButton(
          onPressed: () =>
              Share.share(context.l10n.enlaceSalaTexto(enlaceDeSala(codigo))),
          child: Text(context.l10n.compartir),
        ),
        FilledButton(
          onPressed: () => Navigator.pop(context),
          child: Text(context.l10n.cerrar),
        ),
      ],
    ),
  );
}

/// Entra al panel del sonidista de la sala [codigo] (lo mismo que "Acceso
/// sonidista"), y lo deja guardado para volver a abrirlo al reabrir la app.
Future<void> entrarComoSonidista(BuildContext context, String codigo,
    {String? nombre,
    bool registrar = true,
    bool volverAMisSalas = false}) async {
  final prefs = await SharedPreferences.getInstance();
  await prefs.setString('tipo_login', 'sonidista');
  await prefs.setString('sala_id', codigo);
  // El nombre del sonidista también cuenta como "ocupado" en la sala: la
  // consola lo reserva al abrirse (ver _SonidistaPageState).
  if (nombre != null && nombre.trim().isNotEmpty) {
    await prefs.setString('nombre', nombre.trim());
  }
  if (registrar) {
    await _registrarSalaSiCorresponde(
        codigoSala: codigo, rolUsado: 'Sonidista');
  }
  if (!context.mounted) return;
  Navigator.pushAndRemoveUntil(
    context,
    MaterialPageRoute(
        builder: (_) => SonidistaPage(
            codigoSala: codigo, volverAMisSalas: volverAMisSalas)),
    (route) => false,
  );
}

/// Roles unidos para MOSTRAR ("Músico y Cantante" en el idioma de la app).
String textoRoles(AppLocalizations l, Set<UserRole> roles) {
  final nombres = [
    for (final r in UserRole.values)
      if (roles.contains(r)) r.nombre(l)
  ];
  if (nombres.isEmpty) return UserRole.musico.nombre(l);
  if (nombres.length == 1) return nombres.first;
  return l.rolesYUltimo(
      nombres.sublist(0, nombres.length - 1).join(', '), nombres.last);
}

/// Una persona puede tener varios roles a la vez (ej: canta y toca). Se
/// guardan en prefs/Firestore como un único texto legible ("Músico y
/// Cantante", siempre en español); para mostrarlo ver rolParaMostrar.
String etiquetaRoles(Set<UserRole> roles) {
  final nombres = [
    for (final r in UserRole.values)
      if (roles.contains(r)) r.etiqueta
  ];
  if (nombres.isEmpty) return UserRole.musico.etiqueta;
  if (nombres.length == 1) return nombres.first;
  return '${nombres.sublist(0, nombres.length - 1).join(', ')} y ${nombres.last}';
}

Set<UserRole> rolesDesdeEtiqueta(String? texto) {
  final t = (texto ?? '').toLowerCase().replaceAll('ú', 'u');
  final roles = {
    if (t.contains('musico')) UserRole.musico,
    if (t.contains('cantante')) UserRole.cantante,
  };
  return roles.isEmpty ? {UserRole.musico} : roles;
}

class AppConstants {
  /// Frases rápidas por defecto, en el idioma de la app. Quien envía el pedido
  /// manda este texto tal cual: el sonidista lo ve en el idioma de quien lo
  /// envió.
  static List<String> pedidosRapidos(AppLocalizations l) => [
        l.fraseNoMeEscucho,
        l.fraseHayAcople,
        l.fraseHayZumbido,
        l.fraseMicSinSonido,
        l.fraseListo,
      ];

  /// Las fuentes de los botones "Más / Menos" de Pedidos (en minúscula, para
  /// armar la frase: "Más voz", "Menos retorno"). Cada botón manda
  /// `pedirMas` o `pedirMenos` según el selector.
  static List<String> fuentesPedido(AppLocalizations l) => [
        l.fuenteVolumen,
        l.fuenteRetorno,
        l.fuenteVoz,
        l.fuenteGuitarra,
        l.fuenteTeclado,
        l.fuenteBajo,
        l.fuenteBateria,
        l.fuentePista,
        l.fuenteClick,
        l.fuenteReverb,
      ];
}

/// Primera letra en mayúscula (para el texto de un botón).
String capitalizar(String t) =>
    t.isEmpty ? t : t[0].toUpperCase() + t.substring(1);

/// Genera un código de sala de 8 caracteres alfanuméricos (excluye 0/O/1/I/L
/// para que no se confundan al leerlos en voz alta o escribirlos a mano).
/// 32^8 ≈ 1,1 billones de combinaciones, contra las 900.000 del PIN
/// numérico de 6 dígitos anterior.
String generarCodigoSala() {
  const alfabeto = '23456789ABCDEFGHJKMNPQRSTUVWXYZ';
  final random = Random.secure();
  return List.generate(8, (_) => alfabeto[random.nextInt(alfabeto.length)])
      .join();
}

// --- IDENTIDADES DE COLOR (PALETAS) ---

/// Una identidad visual completa de la app: acento y fondos para modo claro
/// y oscuro. Cada una está tomada de algo que existe en un escenario real
/// (la consola, el ámbar del VU, el wash de luces, la luz de trabajo).
class AppPalette {
  final String key;
  final String nombre;
  final String tag;
  final Color accentDark;
  final Color accentLight;
  final Color bgDark;
  final Color bgLight;
  final Color surfaceDark;
  final Color surfaceLight;

  const AppPalette({
    required this.key,
    required this.nombre,
    required this.tag,
    required this.accentDark,
    required this.accentLight,
    required this.bgDark,
    required this.bgLight,
    required this.surfaceDark,
    required this.surfaceLight,
  });

  static const consola = AppPalette(
    key: 'consola',
    nombre: 'Consola',
    tag: 'Violeta, refinado',
    accentDark: Color(0xFF7C5CFA),
    accentLight: Color(0xFF6C4FD4),
    bgDark: Color(0xFF15121C),
    bgLight: Color(0xFFFAF9FD),
    surfaceDark: Color(0xFF1E1A29),
    surfaceLight: Color(0xFFFFFFFF),
  );

  static const placa = AppPalette(
    key: 'placa',
    nombre: 'Placa',
    tag: 'Grafito + ámbar VU',
    accentDark: Color(0xFFE8A33D),
    accentLight: Color(0xFFC8862A),
    bgDark: Color(0xFF17140F),
    bgLight: Color(0xFFFAF7F0),
    surfaceDark: Color(0xFF211D16),
    surfaceLight: Color(0xFFFFFFFF),
  );

  static const wash = AppPalette(
    key: 'wash',
    nombre: 'Wash',
    tag: 'Teal de luz de escenario',
    accentDark: Color(0xFF1FBFB0),
    accentLight: Color(0xFF12928A),
    bgDark: Color(0xFF0C1618),
    bgLight: Color(0xFFF5FBFA),
    surfaceDark: Color(0xFF122326),
    surfaceLight: Color(0xFFFFFFFF),
  );

  static const worklight = AppPalette(
    key: 'worklight',
    nombre: 'Luz de trabajo',
    tag: 'Máximo contraste',
    accentDark: Color(0xFFFF4B6E),
    accentLight: Color(0xFFE22D53),
    bgDark: Color(0xFF0A0A0B),
    bgLight: Color(0xFFFFFFFF),
    surfaceDark: Color(0xFF141416),
    surfaceLight: Color(0xFFF7F7F8),
  );

  static const camarin = AppPalette(
    key: 'camarin',
    nombre: 'Camarín',
    tag: 'Rosa pastel, suave',
    accentDark: Color(0xFFFF9FC1),
    accentLight: Color(0xFFD9668F),
    bgDark: Color(0xFF1C1216),
    bgLight: Color(0xFFFDF6F8),
    surfaceDark: Color(0xFF261A1F),
    surfaceLight: Color(0xFFFFFFFF),
  );

  static const manzana = AppPalette(
    key: 'manzana',
    nombre: 'Manzana',
    tag: 'Verde manzana, fresco',
    accentDark: Color(0xFF7FDB5B),
    accentLight: Color(0xFF2F8F3A),
    bgDark: Color(0xFF0C1710),
    bgLight: Color(0xFFF2FAEC),
    surfaceDark: Color(0xFF152A1B),
    surfaceLight: Color(0xFFFFFFFF),
  );

  /// Estilo de la pantalla de presentación llevado a toda la app: fondo casi
  /// negro, celeste y violeta neón. Es siempre oscuro (ver
  /// _temaEscenario): el modo claro usa los mismos colores.
  static const escenario = AppPalette(
    key: 'escenario',
    nombre: 'Escenario',
    tag: 'Neón celeste y violeta',
    accentDark: Color(0xFF22D3EE),
    accentLight: Color(0xFF0891B2),
    bgDark: Color(0xFF07060F),
    bgLight: Color(0xFFF3F6FC),
    surfaceDark: Color(0xFF0F0D1F),
    surfaceLight: Color(0xFFFFFFFF),
  );

  /// Nombre y descripción para MOSTRAR, en el idioma de la app (los campos
  /// [nombre] y [tag] son la referencia en español).
  String nombreMostrar(AppLocalizations l) => switch (key) {
        'escenario' => l.paletaEscenarioNombre,
        'consola' => l.paletaConsolaNombre,
        'placa' => l.paletaPlacaNombre,
        'wash' => l.paletaWashNombre,
        'worklight' => l.paletaLuzDeTrabajoNombre,
        'camarin' => l.paletaCamarinNombre,
        'manzana' => l.paletaManzanaNombre,
        _ => nombre,
      };

  String tagMostrar(AppLocalizations l) => switch (key) {
        'escenario' => l.paletaEscenarioTag,
        'consola' => l.paletaConsolaTag,
        'placa' => l.paletaPlacaTag,
        'wash' => l.paletaWashTag,
        'worklight' => l.paletaLuzDeTrabajoTag,
        'camarin' => l.paletaCamarinTag,
        'manzana' => l.paletaManzanaTag,
        _ => tag,
      };

  static const List<AppPalette> todas = [
    escenario,
    consola,
    placa,
    wash,
    worklight,
    camarin,
    manzana
  ];

  /// La que se usa si el usuario nunca eligió una.
  static const porDefecto = escenario;

  static AppPalette porClave(String? clave) {
    return todas.firstWhere((p) => p.key == clave, orElse: () => porDefecto);
  }
}

/// Tema neón de "Escenario": mismo lenguaje visual que BienvenidaScreen
/// (bordes celestes finos, esquinas redondeadas, fondo muy oscuro).
ThemeData _temaEscenario() {
  const celeste = BienvenidaScreen._celeste;
  const violeta = BienvenidaScreen._violeta;
  const fondo = BienvenidaScreen._fondo;
  const superficie = Color(0xFF0F0D1F);
  const bordeSutil = Color(0x3322D3EE);
  final esquinas =
      RoundedRectangleBorder(borderRadius: BorderRadius.circular(14));

  final esquema = ColorScheme.fromSeed(
    seedColor: celeste,
    brightness: Brightness.dark,
  ).copyWith(
    primary: const Color(0xFF14C8DC),
    onPrimary: Colors.white,
    secondary: violeta,
    onSecondary: Colors.white,
    tertiary: violeta,
    surface: superficie,
    onSurface: Colors.white,
    surfaceContainerLowest: fondo,
    surfaceContainerLow: const Color(0xFF0C0A18),
    surfaceContainer: superficie,
    surfaceContainerHigh: const Color(0xFF15132A),
    surfaceContainerHighest: const Color(0xFF1B1933),
    outline: const Color(0x8022D3EE),
    outlineVariant: const Color(0x3322D3EE),
  );

  return ThemeData(
    useMaterial3: true,
    brightness: Brightness.dark,
    colorScheme: esquema,
    scaffoldBackgroundColor: fondo,
    canvasColor: fondo,
    dividerColor: Colors.white12,
    appBarTheme: const AppBarTheme(
      backgroundColor: Color(0xFF0B0A18),
      foregroundColor: Colors.white,
      elevation: 0,
      scrolledUnderElevation: 0,
      surfaceTintColor: Colors.transparent,
      shape: Border(bottom: BorderSide(color: bordeSutil)),
    ),
    cardTheme: CardThemeData(
      color: superficie,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: const BorderSide(color: bordeSutil),
      ),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: const Color(0xFF14C8DC),
        foregroundColor: Colors.white,
        shape: esquinas,
        textStyle: const TextStyle(fontWeight: FontWeight.w700),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: Colors.white,
        backgroundColor: const Color(0xCC07060F),
        side: const BorderSide(color: Color(0xB322D3EE), width: 1.3),
        shape: esquinas,
        textStyle: const TextStyle(fontWeight: FontWeight.w600),
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(foregroundColor: celeste),
    ),
    iconButtonTheme: IconButtonThemeData(
      style: IconButton.styleFrom(foregroundColor: Colors.white),
    ),
    floatingActionButtonTheme: FloatingActionButtonThemeData(
      backgroundColor: const Color(0xFF14C8DC),
      foregroundColor: Colors.white,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: const Color(0xFF0C0A18),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: Color(0x6622D3EE)),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: Color(0x6622D3EE)),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: celeste, width: 1.6),
      ),
      labelStyle: const TextStyle(color: Color(0xCCFFFFFF)),
    ),
    tabBarTheme: const TabBarThemeData(
      labelColor: celeste,
      unselectedLabelColor: Color(0xB3FFFFFF),
      indicatorColor: celeste,
      dividerColor: bordeSutil,
    ),
    dialogTheme: DialogThemeData(
      backgroundColor: superficie,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: const BorderSide(color: bordeSutil),
      ),
    ),
    bottomSheetTheme: const BottomSheetThemeData(
      backgroundColor: superficie,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
        side: BorderSide(color: bordeSutil),
      ),
    ),
    snackBarTheme: SnackBarThemeData(
      backgroundColor: const Color(0xFF1B1933),
      contentTextStyle: const TextStyle(color: Colors.white),
      behavior: SnackBarBehavior.floating,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
    ),
    sliderTheme: const SliderThemeData(
      activeTrackColor: celeste,
      thumbColor: celeste,
      inactiveTrackColor: Color(0x3322D3EE),
    ),
    chipTheme: ChipThemeData(
      backgroundColor: const Color(0xFF15132A),
      selectedColor: const Color(0x3322D3EE),
      side: const BorderSide(color: bordeSutil),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
    ),
    listTileTheme: const ListTileThemeData(iconColor: celeste),
    checkboxTheme: CheckboxThemeData(
      fillColor: WidgetStateProperty.resolveWith(
        (estados) => estados.contains(WidgetState.selected)
            ? const Color(0xFF14C8DC)
            : null,
      ),
    ),
    switchTheme: SwitchThemeData(
      thumbColor: WidgetStateProperty.resolveWith(
        (estados) =>
            estados.contains(WidgetState.selected) ? Colors.white : null,
      ),
      trackColor: WidgetStateProperty.resolveWith(
        (estados) => estados.contains(WidgetState.selected)
            ? const Color(0xFF14C8DC)
            : null,
      ),
    ),
    progressIndicatorTheme: const ProgressIndicatorThemeData(color: celeste),
  );
}

/// Versión clara de "Escenario": mismas formas (bordes celestes finos,
/// esquinas redondeadas) sobre fondo claro, con el celeste oscurecido para
/// que tenga contraste y el violeta como secundario.
ThemeData _temaEscenarioClaro() {
  const celeste = Color(0xFF0891B2);
  const violeta = Color(0xFF7C3AED);
  const fondo = Color(0xFFF3F6FC);
  const superficie = Colors.white;
  const texto = Color(0xFF0B1220);
  const bordeSutil = Color(0x4D0891B2);
  final esquinas =
      RoundedRectangleBorder(borderRadius: BorderRadius.circular(14));

  final esquema = ColorScheme.fromSeed(
    seedColor: celeste,
    brightness: Brightness.light,
  ).copyWith(
    primary: celeste,
    onPrimary: Colors.white,
    secondary: violeta,
    onSecondary: Colors.white,
    tertiary: violeta,
    surface: superficie,
    onSurface: texto,
    surfaceContainerLowest: Colors.white,
    surfaceContainerLow: const Color(0xFFF8FAFE),
    surfaceContainer: const Color(0xFFEEF2FA),
    surfaceContainerHigh: const Color(0xFFE6ECF7),
    surfaceContainerHighest: const Color(0xFFDDE5F3),
    outline: const Color(0x990891B2),
    outlineVariant: bordeSutil,
  );

  return ThemeData(
    useMaterial3: true,
    brightness: Brightness.light,
    colorScheme: esquema,
    scaffoldBackgroundColor: fondo,
    canvasColor: fondo,
    dividerColor: Colors.black12,
    appBarTheme: const AppBarTheme(
      backgroundColor: Colors.white,
      foregroundColor: texto,
      elevation: 0,
      scrolledUnderElevation: 0,
      surfaceTintColor: Colors.transparent,
      shape: Border(bottom: BorderSide(color: bordeSutil)),
    ),
    cardTheme: CardThemeData(
      color: superficie,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: const BorderSide(color: bordeSutil),
      ),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: celeste,
        foregroundColor: Colors.white,
        shape: esquinas,
        textStyle: const TextStyle(fontWeight: FontWeight.w700),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: texto,
        backgroundColor: Colors.white,
        side: const BorderSide(color: Color(0xB30891B2), width: 1.3),
        shape: esquinas,
        textStyle: const TextStyle(fontWeight: FontWeight.w600),
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(foregroundColor: celeste),
    ),
    iconButtonTheme: IconButtonThemeData(
      style: IconButton.styleFrom(foregroundColor: texto),
    ),
    floatingActionButtonTheme: FloatingActionButtonThemeData(
      backgroundColor: celeste,
      foregroundColor: Colors.white,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: Colors.white,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: Color(0x800891B2)),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: Color(0x800891B2)),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: celeste, width: 1.6),
      ),
      labelStyle: const TextStyle(color: Color(0xCC0B1220)),
    ),
    tabBarTheme: const TabBarThemeData(
      labelColor: celeste,
      unselectedLabelColor: Color(0x990B1220),
      indicatorColor: celeste,
      dividerColor: bordeSutil,
    ),
    dialogTheme: DialogThemeData(
      backgroundColor: superficie,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: const BorderSide(color: bordeSutil),
      ),
    ),
    bottomSheetTheme: const BottomSheetThemeData(
      backgroundColor: superficie,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
        side: BorderSide(color: bordeSutil),
      ),
    ),
    snackBarTheme: SnackBarThemeData(
      backgroundColor: const Color(0xFF1B2540),
      contentTextStyle: const TextStyle(color: Colors.white),
      behavior: SnackBarBehavior.floating,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
    ),
    sliderTheme: const SliderThemeData(
      activeTrackColor: celeste,
      thumbColor: celeste,
      inactiveTrackColor: Color(0x330891B2),
    ),
    chipTheme: ChipThemeData(
      backgroundColor: const Color(0xFFEEF2FA),
      selectedColor: const Color(0x330891B2),
      side: const BorderSide(color: bordeSutil),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
    ),
    listTileTheme: const ListTileThemeData(iconColor: celeste),
    checkboxTheme: CheckboxThemeData(
      fillColor: WidgetStateProperty.resolveWith(
        (estados) => estados.contains(WidgetState.selected) ? celeste : null,
      ),
    ),
    switchTheme: SwitchThemeData(
      thumbColor: WidgetStateProperty.resolveWith(
        (estados) =>
            estados.contains(WidgetState.selected) ? Colors.white : null,
      ),
      trackColor: WidgetStateProperty.resolveWith(
        (estados) => estados.contains(WidgetState.selected) ? celeste : null,
      ),
    ),
    progressIndicatorTheme: const ProgressIndicatorThemeData(color: celeste),
  );
}

/// Construye el ThemeData de Material 3 para una paleta y un brillo dados.
ThemeData construirTema(AppPalette paleta, Brightness brightness) {
  if (paleta.key == AppPalette.escenario.key) {
    return brightness == Brightness.dark
        ? _temaEscenario()
        : _temaEscenarioClaro();
  }
  final esOscuro = brightness == Brightness.dark;
  return ThemeData(
    useMaterial3: true,
    brightness: brightness,
    colorSchemeSeed: esOscuro ? paleta.accentDark : paleta.accentLight,
    scaffoldBackgroundColor: esOscuro ? paleta.bgDark : paleta.bgLight,
    appBarTheme: AppBarTheme(
      backgroundColor: esOscuro ? paleta.surfaceDark : paleta.surfaceLight,
      foregroundColor: esOscuro ? Colors.white : Colors.black87,
      elevation: 0,
    ),
  );
}

/// Acceso rápido al color de acento actual desde cualquier widget.
extension AppColorX on BuildContext {
  Color get acento => Theme.of(this).colorScheme.primary;
}

// --- IDIOMAS ---

/// Idiomas de la app, cada uno con su nombre en su propio idioma (para
/// elegirlo aunque no se entienda el idioma actual). El primero es la
/// plantilla (lib/l10n/app_es.arb); el orden es el de la lista de elegir.
class IdiomasApp {
  static const List<(Locale, String)> todos = [
    (Locale('es'), 'Español'),
    (Locale('en'), 'English'),
    (Locale('pt'), 'Português'),
    (Locale('fr'), 'Français'),
    (Locale('it'), 'Italiano'),
  ];

  /// Si el idioma del dispositivo no está entre los de la app, se usa español.
  static const Locale respaldo = Locale('es');

  /// Elige el idioma de la app para el idioma del dispositivo (o el que haya
  /// pedido el sistema): el mismo idioma si existe, si no el español.
  static Locale resolver(List<Locale>? pedidos, Iterable<Locale> soportados) {
    for (final pedido in pedidos ?? const <Locale>[]) {
      for (final s in soportados) {
        if (s.languageCode == pedido.languageCode) return s;
      }
    }
    return respaldo;
  }
}

/// Las traducciones del idioma actual, para el código que no tiene un
/// BuildContext a mano (por ejemplo los mensajes de error de AuthService).
/// MaterialApp.builder la actualiza en cada cambio de idioma. En widgets
/// usar siempre `context.l10n`: así se redibujan solos al cambiar el idioma.
class L10n {
  static late AppLocalizations t;
}

extension L10nContexto on BuildContext {
  AppLocalizations get l10n => AppLocalizations.of(this);
}

/// Detecta swipes de UN solo dedo a partir de eventos crudos de puntero (se
/// usa con Listener, no GestureDetector — ver notas de diseño en
/// CONTEXTO_PARA_IA.md). Si en algún momento del gesto hubo más de un dedo
/// apoyado (ej. un pellizco para hacer zoom) el gesto entero se descarta:
/// sin esto, al levantar un dedo el movimiento se medía contra el punto donde
/// había apoyado el otro y se interpretaba como un swipe, cambiando de tema.
class DetectorSwipe {
  final Set<int> _punteros = {};
  Offset? _inicio;
  bool _variosDedos = false;

  void alBajar(PointerDownEvent evento) {
    _punteros.add(evento.pointer);
    if (_punteros.length > 1) {
      _variosDedos = true;
      _inicio = null;
    } else {
      _variosDedos = false;
      _inicio = evento.position;
    }
  }

  /// Devuelve cuánto se movió el dedo si fue un swipe de un solo dedo, o
  /// null si el gesto no vale (varios dedos, o no hubo un inicio).
  Offset? alSubir(PointerUpEvent evento) {
    _punteros.remove(evento.pointer);
    final inicio = _inicio;
    if (_variosDedos) {
      if (_punteros.isEmpty) _variosDedos = false;
      return null;
    }
    _inicio = null;
    if (inicio == null) return null;
    return evento.position - inicio;
  }

  void alCancelar(PointerCancelEvent evento) {
    _punteros.remove(evento.pointer);
    _inicio = null;
    if (_punteros.isEmpty) _variosDedos = false;
  }
}

/// **Modo lanzamiento (15-nov-2026): `true`.** Todas las funciones Pro (Mi
/// repertorio y Mis secuencias sin cupo, tono, historial de salas) quedan abiertas
/// para cualquier cuenta mientras no haya cobro. Para volver a que solo las tenga
/// quien es Pro de verdad (`esPro` en su perfil o su mail en la lista Pro gratis,
/// menú ⋮ → Pro gratis), ponerlo en `false` **y** revertir los otros dos lados:
/// `tonoAbierto()` en `firestore.rules` (hay que publicarlas) y
/// `LIMITE_PDFS_GRATIS` / `LIMITE_SECUENCIAS_GRATIS` en `worker/wrangler.toml`.
const bool kFuncionesProGratisPorAhora = true;

// --- TRANSPOSICIÓN DE CIFRADOS (ACORDES EN TEXTO) ---

/// Transpone acordes en un texto plano ±semitonos. Soporta dos formatos:
/// - Acordes entre corchetes intercalados con la letra: "Ama[C]zing gra[G]ce".
/// - Líneas dedicadas a acordes (sueltos, separados por espacios) arriba de
///   la letra, como se ven en la mayoría de los cifrados de banda.
/// No modifica el PDF original: opera sobre un texto aparte que el usuario
/// carga o que se intenta extraer automáticamente del PDF al subirlo.
class ChordTransposer {
  static const List<String> _sostenidos = [
    'C',
    'C#',
    'D',
    'D#',
    'E',
    'F',
    'F#',
    'G',
    'G#',
    'A',
    'A#',
    'B',
  ];

  static const List<String> _bemoles = [
    'C',
    'Db',
    'D',
    'Eb',
    'E',
    'F',
    'Gb',
    'G',
    'Ab',
    'A',
    'Bb',
    'B',
  ];

  /// Acorde (notación inglesa) con su sufijo: acepta calificadores apilados
  /// ("C7sus4", "Dm7b5", "Cmaj7#11"), alteraciones entre paréntesis
  /// ("G7(b9)", "Am(add9)"), "C6/9", "A7M" y bajo ("D/F#"). Cada parte es de
  /// un solo carácter o palabra fija, así que no hay retroceso exponencial.
  static final RegExp _tokenAcorde = RegExp(
    r'^([A-G])(#|b)?((?:maj|min|dim|aug|sus|add|-[0-9]|[mM+°ºø#b0-9⁰¹²³⁴⁵⁶⁷⁸⁹])*(?:\([^)\s]*\))?(?:/[0-9]+)?)?(?:/([A-G])(#|b)?)?$',
  );

  static final RegExp _entreCorchetes = RegExp(r'\[([^\]]+)\]');

  // Notación latina (Do Re Mi Fa Sol La Si): se transpone conservando esa notación.
  static const List<String> _latinosSostenidos = [
    'Do',
    'Do#',
    'Re',
    'Re#',
    'Mi',
    'Fa',
    'Fa#',
    'Sol',
    'Sol#',
    'La',
    'La#',
    'Si',
  ];
  static const List<String> _latinosBemoles = [
    'Do',
    'Reb',
    'Re',
    'Mib',
    'Mi',
    'Fa',
    'Solb',
    'Sol',
    'Lab',
    'La',
    'Sib',
    'Si',
  ];
  static final RegExp _tokenLatino = RegExp(
    r'^(Do|Re|Mi|Fa|Sol|La|Si)(#|b)?((?:maj|min|dim|aug|sus|add|-[0-9]|[mM+°ºø#b0-9⁰¹²³⁴⁵⁶⁷⁸⁹])*(?:\([^)\s]*\))?(?:/[0-9]+)?)?(?:/(Do|Re|Mi|Fa|Sol|La|Si)(#|b)?)?$',
  );

  /// Cómo escribir las notas con alteración al transponer este texto: true =
  /// bemoles (Eb), false = sostenidos (D#), null = como estaban (cada nota
  /// conserva su signo). Se fija en [transponerTexto] mientras dura el cambio.
  static bool? _modoBemoles;

  /// Tonos mayores y menores que se escriben con bemoles (F, Bb, Eb, Ab, Db /
  /// Dm, Gm, Cm, Fm, Bbm, Ebm). El resto, con sostenidos.
  static const Set<int> _mayoresConBemoles = {5, 10, 3, 8, 1};
  static const Set<int> _menoresConBemoles = {2, 7, 0, 5, 10, 3};

  /// Decide la ortografía del resultado según el tono de destino. Solo cuando
  /// el cifrado original NO trae sostenidos escritos (si el autor los puso, se
  /// respetan). El tono se toma del primer acorde. Devuelve null si no hay
  /// nada que decidir.
  static bool? _decidirBemoles(String texto, int semitonos) {
    String? primero;
    var haySostenido = false;
    for (final linea in texto.split('\n')) {
      final tokens = <String>[];
      if (_entreCorchetes.hasMatch(linea)) {
        for (final mm in _entreCorchetes.allMatches(linea)) {
          tokens.add(mm.group(1)!);
        }
      } else if (_esLineaDeAcordes(linea)) {
        for (final mm in RegExp(r'\S+').allMatches(linea)) {
          tokens.add(mm.group(0)!);
        }
      }
      for (final t in tokens) {
        final a = _tokenAcorde.firstMatch(_sinSimbolos(t));
        if (a == null) continue;
        if (a.group(2) == '#' || a.group(5) == '#') haySostenido = true;
        primero ??= _sinSimbolos(t);
      }
    }
    if (primero == null || haySostenido) return null;
    final a = _tokenAcorde.firstMatch(primero)!;
    final nota = a.group(1)! + (a.group(2) ?? '');
    var indice = (nota.contains('b') ? _bemoles : _sostenidos).indexOf(nota);
    if (indice == -1) indice = _equivalentes[nota] ?? -1;
    if (indice == -1) return null;
    final destino = (indice + semitonos) % 12;
    final destinoPositivo = destino < 0 ? destino + 12 : destino;
    final sufijo = a.group(3) ?? '';
    final menor = (sufijo.startsWith('m') && !sufijo.startsWith('maj')) ||
        sufijo.startsWith('dim') ||
        sufijo.startsWith('°') ||
        sufijo.startsWith('º') ||
        sufijo.startsWith('ø');
    return (menor ? _menoresConBemoles : _mayoresConBemoles)
        .contains(destinoPositivo);
  }

  static String transponerTexto(String texto, int semitonos) {
    if (semitonos == 0) return texto;
    _modoBemoles = _decidirBemoles(texto, semitonos);
    try {
      return texto
          .split('\n')
          .map((linea) => _transponerLinea(linea, semitonos))
          .join('\n');
    } finally {
      _modoBemoles = null;
    }
  }

  static String _transponerLinea(String linea, int semitonos) {
    if (_entreCorchetes.hasMatch(linea)) {
      return linea.replaceAllMapped(_entreCorchetes, (m) {
        final adentro = m.group(1)!;
        return '[${_transponerToken(adentro, semitonos) ?? adentro}]';
      });
    }

    if (!_esLineaDeAcordes(linea)) return linea;

    // Cada acorde se vuelve a escribir en la misma columna donde estaba, así
    // que si "C" pasa a "C#" (o "Bb" a "B") no se corre lo que viene después
    // ni se desalinea respecto de la sílaba que tiene abajo. Solo se empuja
    // el acorde siguiente cuando no queda lugar (siempre queda 1 espacio).
    final salida = StringBuffer();
    for (final m in RegExp(r'\S+').allMatches(linea)) {
      final original = m.group(0)!;
      final nuevo = _transponerToken(original, semitonos) ?? original;
      while (salida.length < m.start) {
        salida.write(' ');
      }
      if (salida.length > 0 && salida.length >= m.start) {
        final texto = salida.toString();
        if (!texto.endsWith(' ')) salida.write(' ');
      }
      salida.write(nuevo);
    }
    // Lo que había al final de la línea (un "\r" de un archivo de Windows, por
    // ejemplo) se conserva tal cual.
    return salida.toString() + linea.substring(linea.trimRight().length);
  }

  /// True si la línea es solo de acordes (ej. "C#m   A   E/G#").
  static bool esLineaDeAcordes(String linea) => _esLineaDeAcordes(linea);

  static bool _esLineaDeAcordes(String linea) {
    final palabras =
        linea.trim().split(RegExp(r'\s+')).where((w) => w.isNotEmpty).toList();
    if (palabras.isEmpty) return false;
    // "Si", "Mi", "La" o "Sol" solos son palabras comunes: la notación latina
    // solo cuenta como acorde en una línea con al menos dos elementos.
    // Las marcas que acompañan a los acordes ("|", "%", "x2", "Coro:", "1:")
    // no cuentan ni a favor ni en contra: así "Coro: Am F C G" o "| G | D |"
    // siguen siendo líneas de acordes y se transponen.
    var reales = palabras.where((w) => !_esMarca(w)).toList();
    if (reales.isEmpty) return false;
    // Una etiqueta de sección al principio ("Intro E", "Instrumental D") tampoco
    // cuenta: lo que le sigue son los acordes de esa parte.
    var conEtiqueta = false;
    if (reales.length > 1 &&
        _etiquetasDeSeccion.contains(_claveEtiqueta(reales.first))) {
      reales = reales.sublist(1);
      conEtiqueta = true;
    }
    final acordes = reales
        .map((w) => _sinSimbolos(_sinParentesis(w)))
        .where((w) =>
            _tokenAcorde.hasMatch(w) ||
            (palabras.length >= 2 && _tokenLatino.hasMatch(w)))
        .length;
    // Con etiqueta de sección ("Intro violín ///Am///") se acepta hasta un par de
    // palabras sueltas entre la etiqueta y los acordes: son una aclaración.
    if (conEtiqueta && acordes > 0 && reales.length - acordes <= 2) return true;
    return acordes > 0 && acordes / reales.length >= 0.6;
  }

  /// Nombres de partes de una canción que suelen escribirse delante de sus
  /// acordes en la misma línea.
  static const Set<String> _etiquetasDeSeccion = {
    'intro',
    'instrumental',
    'puente',
    'coro',
    'verso',
    'estrofa',
    'estribillo',
    'precoro',
    'interludio',
    'solo',
    'final',
    'outro',
    'tag',
    'bridge',
    'chorus',
    'verse',
    'ending',
    'interlude',
    'refrain',
    'prechorus',
  };

  /// La etiqueta en minúscula, sin tildes ni guiones ("Pre-Coro" -> "precoro").
  static String _claveEtiqueta(String w) => w
      .toLowerCase()
      .replaceAll(RegExp(r'[^a-záéíóúñ]'), '')
      .replaceAll('á', 'a')
      .replaceAll('é', 'e')
      .replaceAll('í', 'i')
      .replaceAll('ó', 'o')
      .replaceAll('ú', 'u');

  static final RegExp _marca =
      RegExp(r'^(?:[|/\\\-–—.:;%*•·_~=<>]+|\(?[xX]\d+\)?|\d+[:.)]?|[^\s]*:)$');
  static bool _esMarca(String w) => _marca.hasMatch(w);

  /// true si el texto tiene al menos un acorde que se pueda transponer
  /// (entre corchetes o en una línea de acordes).
  static bool hayAcordes(String texto) {
    for (final linea in texto.split('\n')) {
      if (_entreCorchetes.hasMatch(linea)) {
        if (_entreCorchetes
            .allMatches(linea)
            .any((m) => _transponerToken(m.group(1)!, 1) != null)) {
          return true;
        }
      } else if (_esLineaDeAcordes(linea)) {
        return true;
      }
    }
    return false;
  }

  /// Un acorde puede venir envuelto: "(Bb)" (opcional) o dentro de un grupo
  /// que se repite, "(Am" ... "E)x2". Separa lo de adelante, el acorde y lo de
  /// atrás.
  static final RegExp _envuelto =
      RegExp(r'^([(/|\\]*)(.*?)([)/|\\]*(?:[xX]\d+)?)$');

  /// El acorde sin los paréntesis ni el "x2" que lo rodean ("E)x2" -> "E").
  static String _sinParentesis(String w) {
    if (_tokenAcorde.hasMatch(w) || _tokenLatino.hasMatch(w)) return w;
    final m = _envuelto.firstMatch(w);
    if (m == null || m.group(2)!.isEmpty) return w;
    return m.group(2)!;
  }

  /// ♯ y ♭ valen como # y b al transponer (el revisor de acordes los sigue
  /// proponiendo como "error de escritura", pero la transposición no los deja
  /// sin cambiar).
  static String _sinSimbolos(String c) =>
      c.replaceAll('♯', '#').replaceAll('♭', 'b');

  /// ¿Esta palabra es un acorde que se puede transponer? (no lo es "Intro",
  /// "violín" ni "x2").
  static bool esAcorde(String token) => _transponerToken(token, 0) != null;

  static String? _transponerToken(String token, int semitonos) {
    token = _sinSimbolos(token);
    final envuelto = (_tokenAcorde.hasMatch(token) ||
            _tokenLatino.hasMatch(token))
        ? null // "G7(b9)": los paréntesis son parte del acorde, no un envoltorio
        : _envuelto.firstMatch(token);
    if (envuelto != null &&
        envuelto.group(2)!.isNotEmpty &&
        (envuelto.group(1)!.isNotEmpty || envuelto.group(3)!.isNotEmpty)) {
      final dentro = _transponerToken(envuelto.group(2)!, semitonos);
      return dentro == null
          ? null
          : '${envuelto.group(1)}$dentro${envuelto.group(3)}';
    }
    final match = _tokenAcorde.firstMatch(token);
    if (match != null) {
      final raiz = match.group(1)!;
      final alteracion = match.group(2) ?? '';
      final sufijo = match.group(3) ?? '';
      final bajoRaiz = match.group(4);
      final bajoAlteracion = match.group(5) ?? '';
      var resultado = _transponerNota(raiz + alteracion, semitonos) + sufijo;
      if (bajoRaiz != null) {
        resultado +=
            '/${_transponerNota(bajoRaiz + bajoAlteracion, semitonos)}';
      }
      return resultado;
    }
    final latino = _tokenLatino.firstMatch(token);
    if (latino == null) return null;
    final sufijo = latino.group(3) ?? '';
    var resultado = _transponerNotaLatina(
            (latino.group(1)!) + (latino.group(2) ?? ''), semitonos) +
        sufijo;
    final bajo = latino.group(4);
    if (bajo != null) {
      resultado +=
          '/${_transponerNotaLatina(bajo + (latino.group(5) ?? ''), semitonos)}';
    }
    return resultado;
  }

  static String _transponerNotaLatina(String nota, int semitonos) {
    final normal = nota.replaceAll('♯', '#').replaceAll('♭', 'b');
    final tabla = normal.endsWith('b') ? _latinosBemoles : _latinosSostenidos;
    final indice = tabla.indexOf(normal);
    if (indice == -1) return nota;
    var nuevo = (indice + semitonos) % 12;
    if (nuevo < 0) nuevo += 12;
    final nueva = tabla[nuevo];
    return nueva; // siempre con # y b: el texto ya se normaliza así al importarlo
  }

  /// Notas poco usadas que equivalen a otra ("E#" es Fa, "Cb" es Si).
  static const Map<String, int> _equivalentes = {
    'E#': 5,
    'B#': 0,
    'Fb': 4,
    'Cb': 11,
  };

  static String _transponerNota(String nota, int semitonos) {
    // Con ♯ o ♭ se transpone igual (y el resultado queda con # y b).
    final normal = nota.replaceAll('♯', '#').replaceAll('♭', 'b');
    final tablaOrigen = normal.contains('b') ? _bemoles : _sostenidos;
    // Un acorde que ya traía bemol sigue con bemol; las demás notas siguen la
    // regla del tono de destino (ver _decidirBemoles).
    final usaBemoles = normal.contains('b') || (_modoBemoles ?? false);
    var indice = tablaOrigen.indexOf(normal);
    if (indice == -1) indice = _equivalentes[normal] ?? -1;
    if (indice == -1) return nota;

    var nuevoIndice = (indice + semitonos) % 12;
    if (nuevoIndice < 0) nuevoIndice += 12;

    final tablaDestino = usaBemoles ? _bemoles : _sostenidos;
    final nueva = tablaDestino[nuevoIndice];
    return nueva; // siempre con # y b: el texto ya se normaliza así al importarlo
  }
}

// --- IMPORTAR Y EXPORTAR CANCIONES (CHORDPRO Y COPIA DE RESPALDO) ---

/// Una canción como texto: título, tonalidad y el cifrado con los acordes
/// arriba de la letra (el formato que usa el visor de la app).
class CancionTexto {
  final String titulo;
  final String tonalidad;
  final String cifrado;
  const CancionTexto(this.titulo, this.tonalidad, this.cifrado);
}

/// ChordPro (.cho): formato abierto de cifrados que entienden muchas apps. Los
/// acordes van entre corchetes dentro de la letra ("Sublime [G]gracia") y
/// datos como el título en líneas "{title: ...}". Acá se convierte de y hacia
/// el cifrado con los acordes arriba de la letra.
class ChordPro {
  static final RegExp _acordeEntreCorchetes = RegExp(r'\[([^\]]*)\]');

  /// Una canción en ChordPro.
  static String exportar(CancionTexto c) {
    final b = StringBuffer('{title: ${c.titulo}}\n');
    if (c.tonalidad.isNotEmpty) b.write('{key: ${c.tonalidad}}\n');
    b.write(_desdeCifrado(c.cifrado));
    return b.toString();
  }

  /// Varias canciones en un solo archivo, separadas por {new_song}.
  static String exportarVarias(List<CancionTexto> canciones) =>
      canciones.map(exportar).join('\n{new_song}\n');

  /// El cifrado (acordes arriba de la letra) pasado a acordes dentro de la letra.
  static String _desdeCifrado(String cifrado) {
    final lineas = cifrado.replaceAll('\r\n', '\n').split('\n');
    final salida = <String>[];
    var i = 0;
    while (i < lineas.length) {
      final linea = lineas[i];
      if (!ChordTransposer.esLineaDeAcordes(linea)) {
        salida.add(linea);
        i++;
        continue;
      }
      final siguiente = i + 1 < lineas.length ? lineas[i + 1] : null;
      if (siguiente != null &&
          siguiente.trim().isNotEmpty &&
          !ChordTransposer.esLineaDeAcordes(siguiente)) {
        salida.add(_mezclar(linea, siguiente));
        i += 2;
      } else {
        salida.add(RegExp(r'\S+')
            .allMatches(linea)
            .map((m) => '[${m.group(0)}]')
            .join(' '));
        i++;
      }
    }
    return salida.join('\n');
  }

  static String _mezclar(String acordes, String letra) {
    final tokens = RegExp(r'\S+').allMatches(acordes).toList();
    final ancho = tokens.fold<int>(letra.length, (a, t) => max(a, t.start));
    final base = letra.padRight(ancho);
    final b = StringBuffer();
    var cursor = 0;
    for (final t in tokens) {
      if (t.start > cursor) {
        b.write(base.substring(cursor, t.start));
        cursor = t.start;
      }
      b.write('[${t.group(0)}]');
    }
    if (cursor < base.length) b.write(base.substring(cursor));
    return b.toString().replaceFirst(RegExp(r'\s+$'), '');
  }

  /// Las canciones de un archivo ChordPro. Entiende {title}, {key}, {comment},
  /// {new_song} y los acordes entre corchetes; ignora el resto de las
  /// directivas y los comentarios (#). [titulo] es el de respaldo si el
  /// archivo no dice uno.
  static List<CancionTexto> importar(String texto, {String titulo = ''}) {
    final canciones = <CancionTexto>[];
    var t = titulo;
    var key = '';
    var cuerpo = <String>[];

    void cerrar() {
      final cifrado = cuerpo.join('\n').trim();
      if (cifrado.isEmpty && t.isEmpty) return;
      canciones.add(CancionTexto(
          t.isEmpty ? titulo : t,
          key.isNotEmpty ? key : (DetectorTonalidad.detectar(cifrado) ?? ''),
          cifrado));
    }

    for (final cruda in texto.replaceAll('\r\n', '\n').split('\n')) {
      final linea = cruda.trimRight();
      if (linea.startsWith('#')) continue;
      final dir = RegExp(r'^\s*\{\s*([A-Za-z_]+)\s*(?::\s*(.*?))?\s*\}\s*$')
          .firstMatch(linea);
      if (dir != null) {
        final nombre = dir.group(1)!.toLowerCase();
        final valor = dir.group(2) ?? '';
        switch (nombre) {
          case 'new_song' || 'ns':
            cerrar();
            t = '';
            key = '';
            cuerpo = [];
          case 'title' || 't':
            t = valor;
          case 'key':
            key = valor;
          case 'comment' ||
                'c' ||
                'comment_italic' ||
                'ci' ||
                'comment_box' ||
                'cb':
            if (valor.isNotEmpty) cuerpo.add(valor);
        }
        continue;
      }
      cuerpo.addAll(_haciaCifrado(linea));
    }
    cerrar();
    return canciones;
  }

  /// Una línea de ChordPro como una o dos líneas de cifrado (acordes arriba).
  static List<String> _haciaCifrado(String linea) {
    if (!_acordeEntreCorchetes.hasMatch(linea)) return [linea];
    final letra = StringBuffer();
    final acordes = StringBuffer();
    var fin = 0;
    var cursor = 0;
    for (final m in _acordeEntreCorchetes.allMatches(linea)) {
      letra.write(linea.substring(cursor, m.start));
      cursor = m.end;
      final col = max(letra.length, fin == 0 ? 0 : fin + 1);
      while (acordes.length < col) {
        acordes.write(' ');
      }
      acordes.write(m.group(1)!);
      fin = acordes.length;
    }
    letra.write(linea.substring(cursor));
    final l = letra.toString().trimRight();
    return l.trim().isEmpty ? [acordes.toString()] : [acordes.toString(), l];
  }
}

/// Copia de respaldo del repertorio en JSON: título, tonalidad y cifrado de
/// cada canción (los PDF no van: quedan en la nube de cada cuenta).
class CopiaRepertorio {
  static String exportar(List<CancionTexto> canciones, {DateTime? ahora}) =>
      const JsonEncoder.withIndent('  ').convert({
        'app': 'Sound Check Pro',
        'version': 1,
        'exportado': (ahora ?? DateTime.now()).toUtc().toIso8601String(),
        'canciones': [
          for (final c in canciones)
            {'titulo': c.titulo, 'tonalidad': c.tonalidad, 'cifrado': c.cifrado}
        ],
      });

  /// Las canciones de una copia de respaldo, o null si el texto no lo es.
  static List<CancionTexto>? importar(String texto) {
    try {
      final d = jsonDecode(texto);
      if (d is! Map ||
          d['app'] != 'Sound Check Pro' ||
          d['canciones'] is! List) {
        return null;
      }
      return [
        for (final c in d['canciones'] as List)
          if (c is Map && (c['titulo'] as String? ?? '').trim().isNotEmpty)
            CancionTexto(
                (c['titulo'] as String).trim(),
                (c['tonalidad'] as String? ?? '').trim(),
                (c['cifrado'] as String? ?? ''))
      ];
    } catch (_) {
      return null;
    }
  }
}

/// Un PDF con el cifrado en letra monoespaciada (para que los acordes sigan
/// alineados con la letra). Sirve para subir al repertorio una canción que
/// llegó como texto.
Future<Uint8List> pdfDesdeCifrado(String titulo, String cifrado) async {
  final documento = sf_pdf.PdfDocument();
  try {
    documento.pageSettings.margins.all = 36;
    final fuente = sf_pdf.PdfStandardFont(sf_pdf.PdfFontFamily.courier, 10);
    final fuenteTitulo = sf_pdf.PdfStandardFont(
        sf_pdf.PdfFontFamily.helvetica, 16,
        style: sf_pdf.PdfFontStyle.bold);
    var pagina = documento.pages.add();
    final ancho = pagina.getClientSize().width;
    final alto = pagina.getClientSize().height;
    var y = 0.0;
    pagina.graphics.drawString(titulo, fuenteTitulo,
        bounds: Rect.fromLTWH(0, y, ancho, 22));
    y += 30;
    // Courier solo tiene los caracteres latinos habituales.
    final texto = cifrado
        .replaceAll('♯', '#')
        .replaceAll('♭', 'b')
        .replaceAll('\t', '    ');
    for (final linea in texto.replaceAll('\r\n', '\n').split('\n')) {
      if (y + 12 > alto) {
        pagina = documento.pages.add();
        y = 0;
      }
      pagina.graphics.drawString(linea.isEmpty ? ' ' : linea, fuente,
          bounds: Rect.fromLTWH(0, y, ancho, 12));
      y += 12;
    }
    return Uint8List.fromList(await documento.save());
  } finally {
    documento.dispose();
  }
}

// --- REVISIÓN DE ACORDES ---

/// Por qué se sugiere cambiar un acorde.
enum MotivoAcorde { minuscula, notacionAlemana, simbolos }

/// Un acorde que parece mal escrito y cómo quedaría.
class ProblemaAcorde {
  final int linea;
  final int columna;
  final String original;
  final String sugerencia;
  final MotivoAcorde motivo;
  const ProblemaAcorde(
      this.linea, this.columna, this.original, this.sugerencia, this.motivo);

  @override
  String toString() => '$original → $sugerencia';
}

/// Revisa los acordes de un cifrado y propone arreglos para los errores más
/// comunes al pasar un PDF a texto: raíz en minúscula ("am", "c#m"), "H" de la
/// notación alemana por "B" y los símbolos ♯ y ♭ en vez de # y b. Solo toca líneas que ya son claramente de
/// acordes (al menos el 60 % de sus elementos ya son acordes válidos), para no
/// "arreglar" por error una palabra de la letra. Nunca cambia la letra.
class RevisorDeAcordes {
  static bool _esAcorde(String c) =>
      ChordTransposer._tokenAcorde.hasMatch(c) ||
      ChordTransposer._tokenLatino.hasMatch(c);

  static String _sinSimbolos(String c) =>
      c.replaceAll('♯', '#').replaceAll('♭', 'b');

  /// Cómo se escribiría bien [token] (con sus paréntesis y "x2" si los tiene),
  /// o null si ya está bien o no parece un acorde mal escrito.
  static ({String sugerencia, MotivoAcorde motivo})? corregirToken(
      String token) {
    var antes = '';
    var despues = '';
    var nucleo = token;
    final envuelto = ChordTransposer._envuelto.firstMatch(token);
    if (envuelto != null && envuelto.group(2)!.isNotEmpty) {
      antes = envuelto.group(1)!;
      nucleo = envuelto.group(2)!;
      despues = envuelto.group(3)!;
    }
    if (_esAcorde(nucleo)) return null;

    ({String sugerencia, MotivoAcorde motivo})? resultado(
            String c, MotivoAcorde m) =>
        _esAcorde(c) ? (sugerencia: '$antes$c$despues', motivo: m) : null;

    // ♯ y ♭ por # y b (y después, si hace falta, la raíz en mayúscula)
    var c = nucleo;
    MotivoAcorde? motivo;
    final sinSimbolos = _sinSimbolos(c);
    if (sinSimbolos != c) {
      c = sinSimbolos;
      motivo = MotivoAcorde.simbolos;
      final r = resultado(c, motivo);
      if (r != null) return r;
    }
    // Raíz en minúscula (solo notación inglesa: "la" y "mi" son palabras)
    if (RegExp(r'^[a-g]').hasMatch(c)) {
      final r = resultado(c[0].toUpperCase() + c.substring(1),
          motivo ?? MotivoAcorde.minuscula);
      if (r != null) return r;
    }
    // "H" alemán es el Si natural
    if (c.startsWith('H')) {
      final r = resultado('B${c.substring(1)}', MotivoAcorde.notacionAlemana);
      if (r != null) return r;
    }
    return null;
  }

  static bool _esLineaClaraDeAcordes(List<String> palabras) {
    if (palabras.isEmpty) return false;
    final validas = palabras
        .where(
            (p) => _esAcorde(_sinSimbolos(ChordTransposer._sinParentesis(p))))
        .length;
    return validas >= 1 && validas / palabras.length >= 0.6;
  }

  /// Los acordes que parecen mal escritos, línea por línea.
  static List<ProblemaAcorde> revisar(String texto) {
    final problemas = <ProblemaAcorde>[];
    final lineas = texto.split('\n');
    for (var i = 0; i < lineas.length; i++) {
      final linea = lineas[i];
      if (linea.contains('[')) continue; // acordes entre corchetes: no se toca
      final tokens = RegExp(r'\S+').allMatches(linea).toList();
      if (!_esLineaClaraDeAcordes([for (final t in tokens) t.group(0)!])) {
        continue;
      }
      for (final t in tokens) {
        final c = corregirToken(t.group(0)!);
        if (c != null) {
          problemas.add(
              ProblemaAcorde(i, t.start, t.group(0)!, c.sugerencia, c.motivo));
        }
      }
    }
    return problemas;
  }

  /// El texto con todos los arreglos aplicados. Cada acorde corregido queda en
  /// la misma columna; solo se empuja el siguiente si el nuevo es más largo.
  static String aplicar(String texto) {
    final porLinea = <int, List<ProblemaAcorde>>{};
    for (final p in revisar(texto)) {
      porLinea.putIfAbsent(p.linea, () => []).add(p);
    }
    if (porLinea.isEmpty) return texto;
    final lineas = texto.split('\n');
    for (final e in porLinea.entries) {
      final cambios = {for (final p in e.value) p.columna: p.sugerencia};
      final salida = StringBuffer();
      for (final m in RegExp(r'\S+').allMatches(lineas[e.key])) {
        final nuevo = cambios[m.start] ?? m.group(0)!;
        while (salida.length < m.start) {
          salida.write(' ');
        }
        if (salida.length > 0 && !salida.toString().endsWith(' ')) {
          salida.write(' ');
        }
        salida.write(nuevo);
      }
      lineas[e.key] = salida.toString();
    }
    return lineas.join('\n');
  }
}

// --- EXTRACCIÓN DE CIFRADO DESDE PDF (CON LA POSICIÓN DE LOS ACORDES) ---

/// Versión del formato del cifrado guardado (campo 'cifradoVersion' en
/// mi_repertorio y en setlist). 2 = armado con la posición real de los
/// acordes (CifradoPdfExtractor). 3 = además, respaldo por corridas para los
/// PDF en los que la extracción con posiciones mezclaba letras y acordes. Los documentos sin el campo vienen del
/// extractor viejo y CifradoViewerScreen los vuelve a extraer del PDF al
/// abrirlos. Si algún día cambia el formato otra vez, subir este número.
const int kVersionCifrado = 3;

/// Un carácter del PDF con su posición horizontal original.
class _GlifoPdf {
  final String texto;
  final double x0;
  final double x1;
  const _GlifoPdf(this.texto, this.x0, this.x1);
}

/// Una línea del PDF ya reconstruida como texto, guardando para cada
/// carácter la coordenada X que tenía en la página.
class _LineaPdf {
  final double top;
  final String texto;
  final List<double> xs;
  final bool esAcordes;
  const _LineaPdf(this.top, this.texto, this.xs, this.esAcordes);

  double get x0 => xs.first;
}

/// Convierte el PDF en texto monoespaciado conservando el layout: cada acorde
/// queda en la columna de la sílaba que tiene debajo en el PDF original (las
/// letras del PDF son de ancho variable, por eso no alcanza con copiar los
/// espacios: se mide la posición real de cada acorde contra cada letra).
class CifradoPdfExtractor {
  /// Devuelve el texto del cifrado, o '' si el PDF no tiene texto
  /// seleccionable (ej. un escaneo o una foto).
  static String extraer(sf_pdf.PdfDocument documento) {
    final extractor = sf_pdf.PdfTextExtractor(documento);
    final paginas = <String>[];
    for (var i = 0; i < documento.pages.count; i++) {
      final lineasPdf =
          extractor.extractTextLines(startPageIndex: i, endPageIndex: i);
      final texto = _armarPagina(lineasPdf);
      if (texto.trim().isNotEmpty) paginas.add(texto);
    }
    return paginas.join('\n\n').trim();
  }

  /// Caracteres sin espacios de un texto (para comparar dos extracciones).
  static String _sinEspacios(String t) => t.replaceAll(RegExp(r'\s'), '');

  /// ¿Las dos extracciones tienen casi los mismos caracteres? Se usa para
  /// detectar PDF en los que la extracción con posiciones pierde o cambia de
  /// lugar letras y acordes (el texto "plano" del PDF sí viene completo).
  static bool mismosCaracteres(String a, String b) {
    final ca = <String, int>{};
    final cb = <String, int>{};
    for (final c in _sinEspacios(a).split('')) {
      ca[c] = (ca[c] ?? 0) + 1;
    }
    for (final c in _sinEspacios(b).split('')) {
      cb[c] = (cb[c] ?? 0) + 1;
    }
    var diferencia = 0;
    var total = 0;
    for (final c in {...ca.keys, ...cb.keys}) {
      diferencia += ((ca[c] ?? 0) - (cb[c] ?? 0)).abs();
      total += max(ca[c] ?? 0, cb[c] ?? 0);
    }
    return total > 0 && diferencia <= total * 0.02;
  }

  /// Respaldo para esos PDF: los renglones salen del texto con "layout" del
  /// extractor (completo y en orden) y el espaciado de cada renglón, de las
  /// "corridas" de texto del PDF, que conservan los espacios exactos entre
  /// acordes y la sangría.
  static String extraerPorCorridas(sf_pdf.PdfDocument documento) {
    final extractor = sf_pdf.PdfTextExtractor(documento);
    final paginas = <String>[];
    for (var i = 0; i < documento.pages.count; i++) {
      final layout = extractor
          .extractText(startPageIndex: i, endPageIndex: i, layoutText: true)
          .split(RegExp(r'\r?\n'));
      final corridas = extractor
          .extractText(startPageIndex: i, endPageIndex: i)
          .split(RegExp(r'\r?\n'));
      final filas = reconstruirFilas(layout, corridas) ?? layout;
      final texto = filas.join('\n').trimRight();
      if (texto.trim().isNotEmpty) paginas.add(texto);
    }
    return paginas.join('\n\n').trim();
  }

  /// Arma los renglones: [filasLayout] dicen qué texto va en cada renglón y
  /// [corridas] (en el orden del PDF) con qué espaciado. Devuelve null si no
  /// coinciden los caracteres.
  static List<String>? reconstruirFilas(
      List<String> filasLayout, List<String> corridas) {
    var j = 0;
    final salida = <String>[];
    for (final fila in filasLayout) {
      final objetivo = _sinEspacios(fila);
      if (objetivo.isEmpty) {
        salida.add('');
        continue;
      }
      // Un espacio suelto antes del renglón es el que cierra el anterior.
      while (j < corridas.length &&
          corridas[j].isNotEmpty &&
          corridas[j].trim().isEmpty &&
          corridas[j].length <= 1) {
        j++;
      }
      while (j < corridas.length && corridas[j].isEmpty) {
        j++;
      }
      final sb = StringBuffer();
      var acumulado = 0;
      var coincide = true;
      while (j < corridas.length && acumulado < objetivo.length) {
        final c = corridas[j++];
        final sinEsp = _sinEspacios(c);
        if (!objetivo.startsWith(sinEsp, acumulado)) {
          coincide = false;
          break;
        }
        sb.write(c);
        acumulado += sinEsp.length;
      }
      if (!coincide || acumulado != objetivo.length) return null;
      salida.add(sb.toString().trimRight());
    }
    return salida;
  }

  static String _armarPagina(List<sf_pdf.TextLine> lineasPdf) {
    // Ancho promedio de un carácter, para convertir distancias en columnas.
    var sumaAnchos = 0.0;
    var cantidad = 0;
    for (final l in lineasPdf) {
      for (final p in l.wordCollection) {
        for (final g in p.glyphs) {
          final ancho = g.bounds.width;
          if (g.text.isNotEmpty && ancho > 0) {
            sumaAnchos += ancho;
            cantidad++;
          }
        }
      }
    }
    if (cantidad == 0) return '';
    final cw = sumaAnchos / cantidad;

    // El extractor a veces parte un mismo renglón en varios pedazos (misma
    // altura, ej. la última letra suelta): se juntan antes de armar la línea.
    final ordenadas = [...lineasPdf]
      ..sort((a, b) => a.bounds.top.compareTo(b.bounds.top));
    final grupos = <List<sf_pdf.TextLine>>[];
    for (final l in ordenadas) {
      if (grupos.isNotEmpty &&
          (l.bounds.top - grupos.last.first.bounds.top).abs() < 2.0) {
        grupos.last.add(l);
      } else {
        grupos.add([l]);
      }
    }

    final lineas = <_LineaPdf>[];
    for (final grupo in grupos) {
      final linea = _armarLinea(grupo, cw);
      if (linea != null) lineas.add(linea);
    }
    if (lineas.isEmpty) return '';
    lineas.sort((a, b) => a.top.compareTo(b.top));

    final margen = lineas.map((l) => l.x0).reduce(min);
    int columna(double x) => max(0, ((x - margen) / cw).round());

    // Separación normal entre renglones, para detectar renglones en blanco.
    final saltos = <double>[];
    for (var i = 1; i < lineas.length; i++) {
      final d = lineas[i].top - lineas[i - 1].top;
      if (d > 0.5) saltos.add(d);
    }
    saltos.sort();
    final paso = saltos.isEmpty ? 15.0 : saltos[saltos.length ~/ 2];

    final salida = <String>[];
    var i = 0;
    while (i < lineas.length) {
      final actual = lineas[i];

      if (i > 0) {
        final blancos = ((actual.top - lineas[i - 1].top) / paso).round() - 1;
        for (var b = 0; b < min(blancos, 3); b++) {
          salida.add('');
        }
      }

      final siguiente = i + 1 < lineas.length ? lineas[i + 1] : null;
      final hayLetraDebajo = actual.esAcordes &&
          siguiente != null &&
          !siguiente.esAcordes &&
          siguiente.texto.trim().isNotEmpty &&
          (siguiente.top - actual.top) <= paso * 1.5;

      if (hayLetraDebajo) {
        _acordesSobreLetra(actual, siguiente, cw, columna, salida);
        i += 2;
        continue;
      }

      if (actual.esAcordes) {
        salida.add(_ubicarFichas(actual, (x) => columna(x), 0).trimRight());
      } else {
        salida.add((' ' * columna(actual.x0)) + actual.texto);
      }
      i++;
    }

    return salida.join('\n').trimRight();
  }

  /// Escribe la línea de acordes y la de letra de abajo de modo que cada
  /// acorde caiga sobre la misma sílaba que en el PDF.
  static void _acordesSobreLetra(
    _LineaPdf acordes,
    _LineaPdf letra,
    double cw,
    int Function(double) columna,
    List<String> salida,
  ) {
    final sangria = columna(letra.x0);
    final finLetraX = letra.xs.last + cw;

    int columnaSobreLetra(double x) {
      if (x >= finLetraX) {
        return sangria + letra.texto.length + ((x - finLetraX) / cw).round();
      }
      var mejor = 0;
      var menorDistancia = double.infinity;
      for (var j = 0; j < letra.xs.length; j++) {
        final d = (letra.xs[j] - x).abs();
        if (d < menorDistancia) {
          menorDistancia = d;
          mejor = j;
        }
      }
      // Un acorde a la izquierda del primer carácter queda antes de la letra.
      if (x < letra.xs.first - cw / 2) {
        return sangria - ((letra.xs.first - x) / cw).round();
      }
      return sangria + mejor;
    }

    // Si algún acorde cae a la izquierda del margen, se corre todo a la derecha.
    var minimo = 0;
    for (final m in RegExp(r'\S+').allMatches(acordes.texto)) {
      minimo = min(minimo, columnaSobreLetra(acordes.xs[m.start]));
    }
    final corrimiento = -minimo;

    salida.add(
        _ubicarFichas(acordes, (x) => columnaSobreLetra(x) + corrimiento, 0)
            .trimRight());
    salida.add((' ' * (sangria + corrimiento)) + letra.texto);
  }

  /// Arma una línea poniendo cada "ficha" (acorde o palabra) en su columna,
  /// siempre con al menos un espacio entre una y otra.
  static String _ubicarFichas(
      _LineaPdf linea, int Function(double) columnaDe, int base) {
    final sb = StringBuffer();
    for (final m in RegExp(r'\S+').allMatches(linea.texto)) {
      final col = base + columnaDe(linea.xs[m.start]);
      while (sb.length < col) {
        sb.write(' ');
      }
      if (sb.length > 0 && !sb.toString().endsWith(' ')) sb.write(' ');
      sb.write(m.group(0));
    }
    return sb.toString();
  }

  static _LineaPdf? _armarLinea(List<sf_pdf.TextLine> pedazos, double cw) {
    final glifos = <_GlifoPdf>[];
    for (final l in pedazos) {
      for (final p in l.wordCollection) {
        for (final g in p.glyphs) {
          if (g.text.isEmpty) continue;
          glifos.add(_GlifoPdf(g.text, g.bounds.left, g.bounds.right));
        }
      }
    }
    if (glifos.isEmpty) return null;
    glifos.sort((a, b) => a.x0.compareTo(b.x0));

    final sb = StringBuffer();
    final xs = <double>[];
    double? finAnterior;
    for (final g in glifos) {
      if (finAnterior != null) {
        // Hueco que el PDF deja sin dibujar ningún carácter (típico entre
        // acordes): se rellena con espacios proporcionales a su ancho.
        final hueco = g.x0 - finAnterior;
        if (hueco > cw * 0.9) {
          final extra = (hueco / cw).round();
          for (var k = 0; k < extra; k++) {
            sb.write(' ');
            xs.add(finAnterior + k * cw);
          }
        }
      }
      for (var k = 0; k < g.texto.length; k++) {
        sb.write(g.texto[k]);
        xs.add(g.x0 + (g.x1 - g.x0) * k / g.texto.length);
      }
      finAnterior = g.x1;
    }

    // Sin espacios sobrantes al principio ni al final (el PDF suele dejar uno).
    final completo = sb.toString();
    final recortado = completo.trim();
    if (recortado.isEmpty) return null;
    final inicio = completo.length - completo.trimLeft().length;
    final xsRecortados = xs.sublist(inicio, inicio + recortado.length);

    return _LineaPdf(
      pedazos.first.bounds.top,
      recortado,
      xsRecortados,
      ChordTransposer.esLineaDeAcordes(recortado),
    );
  }
}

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

// --- ARCHIVOS: LÍMITES, CUOTAS, COMPRESIÓN Y ALMACENAMIENTO ---

/// Los archivos pesados (PDF y audios) se pagan por lo que se guarda y por lo
/// que se descarga, así que se achican y se limitan ANTES de subirlos. Estos
/// topes son una propuesta (ver PLAN_COSTOS.md): el servidor de archivos
/// (worker/) aplica los mismos, porque los de la app se pueden saltear.
const int kMaxBytesPdf = 5 * 1024 * 1024;
const int kMaxBytesAudio = 30 * 1024 * 1024;

/// Bitrate máximo de las secuencias: por encima de esto el MP3 pesa mucho y no
/// se nota la diferencia en un parlante de escenario.
const int kKbpsMaximoAudio = 192;

/// Espacio total por cuenta (PDF + audios).
const int kCuotaBytesPorUsuario = 500 * 1024 * 1024;

/// Espacio total por cuenta con la versión Pro (mismo valor que CUOTA_PRO_MB en
/// worker/wrangler.toml; el que manda es el servidor).
const int kCuotaProBytes = 2048 * 1024 * 1024;

/// Dirección del servidor de archivos de Cloudflare R2 (carpeta worker/). Se
/// puede cambiar al compilar: --dart-define=R2_WORKER_URL=https://...
const String kR2WorkerUrl = String.fromEnvironment('R2_WORKER_URL',
    defaultValue:
        'https://sound-check-pro-archivos.sound-check-pro-archivos.workers.dev');

/// El archivo pesa más de lo permitido.
class ArchivoDemasiadoGrande implements Exception {
  final int bytes;
  final int maximo;
  const ArchivoDemasiadoGrande(this.bytes, this.maximo);

  @override
  String toString() => L10n.t.archivoPesaMasDelMaximo(
      SecuenciasService.formatearMb(bytes),
      SecuenciasService.formatearMb(maximo));
}

/// Subir este archivo pasaría el espacio de la cuenta.
class EspacioInsuficiente implements Exception {
  final int usado;
  final int cuota;
  const EspacioInsuficiente(this.usado, this.cuota);

  @override
  String toString() => L10n.t.espacioInsuficiente(
      SecuenciasService.formatearMb(usado),
      SecuenciasService.formatearMb(cuota));
}

/// Bitrate en kbps del primer cuadro de un MP3, o null si no parece un MP3
/// (salta la etiqueta ID3 del principio). En MP3 de bitrate variable es solo
/// una referencia, que alcanza para saber si hace falta achicarlo.
int? kbpsDeMp3(Uint8List b) {
  var inicio = 0;
  if (b.length > 10 && b[0] == 0x49 && b[1] == 0x44 && b[2] == 0x33) {
    inicio = 10 +
        (((b[6] & 0x7f) << 21) |
            ((b[7] & 0x7f) << 14) |
            ((b[8] & 0x7f) << 7) |
            (b[9] & 0x7f));
  }
  const mpeg1 = [32, 40, 48, 56, 64, 80, 96, 112, 128, 160, 192, 224, 256, 320];
  const mpeg2 = [8, 16, 24, 32, 40, 48, 56, 64, 80, 96, 112, 128, 144, 160];
  final fin = min(b.length - 4, inicio + 65536);
  for (var j = inicio; j <= fin; j++) {
    if (b[j] != 0xFF || (b[j + 1] & 0xE0) != 0xE0) continue;
    final version = (b[j + 1] >> 3) & 3; // 3 = MPEG1, 2 = MPEG2, 0 = MPEG2.5
    final capa = (b[j + 1] >> 1) & 3; // 1 = capa III (la del MP3)
    final indice = (b[j + 2] >> 4) & 15;
    if (version == 1 || capa != 1 || indice == 0 || indice == 15) continue;
    return version == 3 ? mpeg1[indice - 1] : mpeg2[indice - 1];
  }
  return null;
}

/// ¿Este audio ya es un MP3 de hasta [kKbpsMaximoAudio] y de tamaño permitido?
/// Si es así se sube tal cual, sin recodificarlo.
bool audioYaEsEstandar(String nombre, Uint8List bytes) {
  if (!nombre.toLowerCase().endsWith('.mp3')) return false;
  final kbps = kbpsDeMp3(bytes);
  return kbps != null &&
      kbps <= kKbpsMaximoAudio &&
      bytes.length <= kMaxBytesAudio;
}

/// Lo más grande que se deja ELEGIR en Android antes de comprimir: un WAV de 10
/// minutos pesa unos 100 MB. Lo que finalmente se sube nunca pasa de
/// [kMaxBytesAudio].
const int kMaxBytesAudioOriginal = 200 * 1024 * 1024;

/// Bitrate al que Android comprime las secuencias (AAC de 128 kbps: suena como
/// un MP3 de 192 y pesa ~1 MB por minuto).
const int kKbpsAudioAndroid = 128;

/// El texto para quien eligió un audio que el compresor no pudo procesar.
/// [codigo] viene de CompresorAudio.kt: `muy_largo` (no entra en el tamaño
/// permitido ni con el bitrate más bajo) o cualquier otro (formato o frecuencia
/// que Android no sabe codificar).
String mensajeErrorAudio(AppLocalizations l, String codigo) =>
    codigo == 'muy_largo'
        ? l.audioMuyLargo(SecuenciasService.formatearMb(kMaxBytesAudio))
        : l.audioNoSoportado;

/// El compresor no pudo con este audio.
class ErrorCompresionAudio implements Exception {
  final String codigo;
  const ErrorCompresionAudio(this.codigo);

  @override
  String toString() => mensajeErrorAudio(L10n.t, codigo);
}

/// Qué hizo el compresor con un audio.
class AudioComprimido {
  /// Ya era liviano (con pérdidas y de bitrate bajo): no se tocó y se sube el original.
  final bool omitido;
  final int kbps;
  const AudioComprimido({required this.omitido, required this.kbps});
}

/// Compresor de audio de Android (CompresorAudio.kt): pasa WAV, MP3, M4A, OGG o
/// FLAC a AAC dentro de un .m4a con los codificadores del sistema. En la web lo
/// hace conversor_mp3.js; en otras plataformas no hay compresor.
class CompresorAudio {
  static const _canal = MethodChannel('soundcheckpro/audio');
  static void Function(double)? _alAvanzar;
  static bool _escuchando = false;

  static bool get disponible =>
      !kIsWeb && defaultTargetPlatform == TargetPlatform.android;

  /// Comprime [entrada] en [salida] (si no la omite). [maxBytes] es el tamaño
  /// al que apunta: baja el bitrate si hace falta para que entre.
  static Future<AudioComprimido> comprimir(
    String entrada,
    String salida, {
    required int maxBytes,
    int kbps = kKbpsAudioAndroid,
    void Function(double progreso)? alAvanzar,
  }) async {
    _alAvanzar = alAvanzar;
    if (!_escuchando) {
      _escuchando = true;
      _canal.setMethodCallHandler((llamada) async {
        if (llamada.method == 'progreso') {
          _alAvanzar?.call((llamada.arguments as num).toDouble());
        }
      });
    }
    try {
      final r = await _canal.invokeMapMethod<String, dynamic>('comprimir', {
        'entrada': entrada,
        'salida': salida,
        'kbps': kbps,
        'maxBytes': maxBytes,
      });
      return AudioComprimido(
          omitido: r?['omitido'] == true,
          kbps: (r?['kbps'] as num?)?.toInt() ?? kbps);
    } on PlatformException catch (e) {
      throw ErrorCompresionAudio(e.code);
    } finally {
      _alAvanzar = null;
    }
  }
}

/// Huella digital (SHA-256, en hexadecimal) del contenido de un archivo: dos
/// archivos idénticos byte a byte tienen la misma. Se guarda en los datos de
/// cada PDF y secuencia para poder medir cuántos se repiten y, más adelante,
/// guardar una sola copia (ver PLAN_COSTOS.md, sección 10). Por ahora no se
/// usa para nada más.
String huellaDeArchivo(Uint8List bytes) => sha256.convert(bytes).toString();

/// Respuesta al desafío del servidor para enlazar una copia ya existente: la
/// huella de cada trozo [desde, largo] pedido. Solo quien tiene el archivo
/// completo puede calcularlas.
List<String> respuestasAlDesafio(Uint8List bytes, List<List<int>> trozos) => [
      for (final t in trozos)
        huellaDeArchivo(Uint8List.sublistView(bytes, t[0], t[0] + t[1]))
    ];

/// Rechaza un PDF de más de [kMaxBytesPdf] con [ArchivoDemasiadoGrande].
/// No se intenta recomprimirlo: probado con Syncfusion, al volver a guardar un
/// PDF existente conserva sus flujos tal cual y el tamaño no baja. Los PDF que
/// pesan de más suelen ser escaneos o fotos; la forma de achicarlos es
/// exportarlos de nuevo con menos resolución.
void validarPesoPdf(Uint8List bytes) {
  if (bytes.length > kMaxBytesPdf) {
    throw ArchivoDemasiadoGrande(bytes.length, kMaxBytesPdf);
  }
}

/// Espacio que usa cada cuenta (suma del campo 'bytes' de sus canciones y
/// secuencias). Se lee una sola vez por sesión y después se va ajustando con
/// cada subida y cada borrado, para no leer toda la biblioteca en cada archivo.
/// Los documentos viejos sin 'bytes' cuentan 0. Esto avisa a quien usa la app;
/// el tope que no se puede saltear lo aplica el servidor de archivos (worker/).
class CuotaArchivos {
  static final Map<String, int> _uso = {};

  static bool excede(int usado, int nuevos,
          {int cuota = kCuotaBytesPorUsuario}) =>
      usado + nuevos > cuota;

  static int usoDe(Iterable<Map<String, dynamic>> documentos) {
    var total = 0;
    for (final d in documentos) {
      total += (d['bytes'] as num?)?.toInt() ?? 0;
    }
    return total;
  }

  static Future<int> uso(String uid) async {
    final memo = _uso[uid];
    if (memo != null) return memo;
    final perfil = FirebaseFirestore.instance.collection('usuarios').doc(uid);
    var total = 0;
    for (final c in ['mi_repertorio', 'mis_secuencias']) {
      final snap = await perfil.collection(c).get();
      total += usoDe(snap.docs.map((d) => d.data()));
    }
    return _uso[uid] = total;
  }

  /// Lanza [EspacioInsuficiente] si [nuevos] bytes no entran en la cuenta.
  static Future<void> verificar(String uid, int nuevos) async {
    final usado = await uso(uid);
    if (!excede(usado, nuevos)) return;
    // No entra en el espacio normal: con Pro vale el mayor. Si no se puede
    // saber, se deja que decida el servidor (que verifica lo mismo).
    var cuota = kCuotaBytesPorUsuario;
    try {
      if (await UsuarioService.streamEsPro(uid).first) cuota = kCuotaProBytes;
    } catch (_) {}
    if (excede(usado, nuevos, cuota: cuota)) {
      throw EspacioInsuficiente(usado, cuota);
    }
  }

  static void sumar(String uid, int bytes) {
    final actual = _uso[uid];
    if (actual != null) _uso[uid] = max(0, actual + bytes);
  }
}

/// Cuántos PDFs y secuencias puede tener en su biblioteca una cuenta sin Pro
/// (mismos valores que LIMITE_PDFS_GRATIS y LIMITE_SECUENCIAS_GRATIS en
/// worker/wrangler.toml; el que manda es el servidor).
const int kMaxPdfsGratis = 4;
const int kMaxSecuenciasGratis = 3;

/// Con la versión gratis solo se usan los primeros [limite] elementos (los más
/// viejos). Los demás NO se borran: quedan guardados y vuelven a usarse si la
/// cuenta recupera Pro. [items] son mapas con 'id' y 'createdAt'; los que
/// todavía no tienen fecha (recién creados) van al final.
Set<String> idsUsablesGratis(List<Map<String, dynamic>> items, int limite) {
  DateTime? fechaDe(Map<String, dynamic> m) {
    final c = m['createdAt'];
    if (c is Timestamp) return c.toDate();
    if (c is DateTime) return c;
    return null;
  }

  final orden = [...items]..sort((a, b) {
      final fa = fechaDe(a);
      final fb = fechaDe(b);
      if (fa == null && fb == null) return 0;
      if (fa == null) return 1;
      if (fb == null) return -1;
      return fa.compareTo(fb);
    });
  return {for (final m in orden.take(max(0, limite))) m['id'] as String};
}

/// Cuántos más puede subir una cuenta gratis que ya tiene [usados].
int lugaresLibresGratis(int usados, int limite) => max(0, limite - usados);

/// Entrega [esPro] (sí/no) a [builder]. Mientras todavía no se sabe cuenta
/// como Pro, para no bloquear nada por un instante.
class EsProBuilder extends StatelessWidget {
  final String uid;
  final Widget Function(BuildContext context, bool esPro) builder;
  const EsProBuilder({super.key, required this.uid, required this.builder});

  @override
  Widget build(BuildContext context) => StreamBuilder<bool>(
        stream: UsuarioService.streamEsPro(uid),
        builder: (context, snapshot) => builder(
            context,
            kFuncionesProGratisPorAhora ||
                !snapshot.hasData ||
                snapshot.data == true),
      );
}

/// Dónde está cada archivo: 'cloudflare_r2' (el único actual). Los documentos
/// más viejos dicen 'supabase' o 'firebase': esos archivos ya no existen (se
/// borraron al dejar esos servicios), así que solo se conserva su fila.
const String kProveedorR2 = 'cloudflare_r2';

/// Cliente del servidor de archivos (carpeta worker/): subir, borrar y bajar
/// en R2 con el token de Firebase de la persona. Ninguna clave de Cloudflare
/// vive en la app: las tiene el servidor. Descargar no cuesta ancho de banda.
class ArchivosR2 {
  static bool get disponible => kR2WorkerUrl.isNotEmpty;

  static Uri uri(String ruta) => Uri.parse(
      '$kR2WorkerUrl/o/${ruta.split('/').map(Uri.encodeComponent).join('/')}');

  static Future<Map<String, String>> _cabeceras([String? tipo]) async {
    final token = await AuthService.currentUser?.getIdToken();
    return {
      if (token != null) 'Authorization': 'Bearer $token',
      if (tipo != null) 'Content-Type': tipo,
    };
  }

  /// Convierte la respuesta de error del servidor en la excepción que
  /// corresponde (el servidor manda 413 si el archivo es grande y 507 si no
  /// queda espacio en la cuenta).
  static Exception errorDe(http.Response r) {
    if (r.statusCode == 413) {
      return ArchivoDemasiadoGrande(
          int.tryParse(r.headers['x-bytes'] ?? '') ?? 0,
          int.tryParse(r.headers['x-maximo'] ?? '') ?? 0);
    }
    if (r.statusCode == 507) {
      return EspacioInsuficiente(int.tryParse(r.headers['x-usado'] ?? '') ?? 0,
          int.tryParse(r.headers['x-cuota'] ?? '') ?? kCuotaBytesPorUsuario);
    }
    return Exception('R2 ${r.statusCode}: ${r.body}');
  }

  static Future<String> subir(String ruta, Uint8List bytes, String tipo) async {
    final r =
        await http.put(uri(ruta), headers: await _cabeceras(tipo), body: bytes);
    if (r.statusCode != 200 && r.statusCode != 201) throw errorDe(r);
    return (jsonDecode(r.body) as Map<String, dynamic>)['url'] as String;
  }

  /// Enlaza [ruta] a una copia que el servidor ya tiene del mismo archivo, sin
  /// volver a subirlo. El servidor pide la huella de unos trozos al azar del
  /// archivo: solo quien lo tiene puede responder. Devuelve la dirección de la
  /// copia, o null si no existe o algo falló (entonces se sube normalmente).
  /// Si la cuenta no tiene espacio lanza [EspacioInsuficiente].
  static Future<String?> vincular(
      String ruta, Uint8List bytes, String huella) async {
    try {
      final cabeceras = {
        ...await _cabeceras('application/json'),
      };
      final ini = await http.post(Uri.parse('$kR2WorkerUrl/vincular/iniciar'),
          headers: cabeceras,
          body: jsonEncode({'sha256': huella, 'ruta': ruta}));
      if (ini.statusCode != 200) return null; // 404: no existe, hay que subirlo
      final d = jsonDecode(ini.body) as Map<String, dynamic>;
      final trozos = [
        for (final t in d['rangos'] as List)
          [for (final n in t as List) (n as num).toInt()]
      ];
      final fin = await http.post(Uri.parse('$kR2WorkerUrl/vincular/confirmar'),
          headers: cabeceras,
          body: jsonEncode({
            'id': d['id'],
            'respuestas': respuestasAlDesafio(bytes, trozos)
          }));
      if (fin.statusCode == 507) throw errorDe(fin);
      if (fin.statusCode != 201) return null;
      return (jsonDecode(fin.body) as Map<String, dynamic>)['url'] as String;
    } on EspacioInsuficiente {
      rethrow;
    } catch (e) {
      debugPrint('No se pudo enlazar a una copia existente: $e');
      return null;
    }
  }

  static Future<void> borrar(String ruta) async {
    final r = await http.delete(uri(ruta), headers: await _cabeceras());
    if (r.statusCode != 200 && r.statusCode != 204 && r.statusCode != 404) {
      throw errorDe(r);
    }
  }

  static Future<Uint8List> bajar(String ruta) async {
    final r = await http.get(uri(ruta));
    if (r.statusCode != 200) throw errorDe(r);
    return r.bodyBytes;
  }
}

/// Sube un archivo a Cloudflare R2 y devuelve con qué proveedor quedó y su
/// dirección pública.
Future<({String proveedor, String url})> subirArchivo(
    String ruta, Uint8List bytes, String tipo) async {
  // Si el servidor ya tiene una copia idéntica no se sube nada: se enlaza.
  final copia = await ArchivosR2.vincular(ruta, bytes, huellaDeArchivo(bytes));
  return (
    proveedor: kProveedorR2,
    url: copia ?? await ArchivosR2.subir(ruta, bytes, tipo)
  );
}

/// Borra un archivo del proveedor con el que se subió (lanza si falla: cada
/// llamador decide si sigue igual).
Future<void> borrarArchivoDe(String proveedor, String ruta) async {
  // Los archivos de Supabase y Firebase ya no existen: no hay nada que borrar.
  if (proveedor == kProveedorR2) await ArchivosR2.borrar(ruta);
}

/// Baja los bytes de un archivo del proveedor con el que se subió.
Future<Uint8List?> bajarArchivoDe(String proveedor, String ruta) async {
  // Null si el archivo era de Supabase o Firebase (ya no existe).
  return proveedor == kProveedorR2 ? ArchivosR2.bajar(ruta) : null;
}

// --- SERVICIO DE REPERTORIO PERSONAL (BIBLIOTECA DE PARTITURAS) ---

/// Biblioteca de canciones/partituras propia de cada usuario.
/// PDFs en Cloudflare R2: usuarios/{uid}/canciones/{archivo}.pdf (ver
/// ArchivosR2). El documento de metadatos guarda 'storageProvider'.
/// Metadatos en Firestore: usuarios/{uid}/mi_repertorio/{cancionId}
class RepertorioService {
  static CollectionReference<Map<String, dynamic>> _ref(String uid) =>
      FirebaseFirestore.instance
          .collection('usuarios')
          .doc(uid)
          .collection('mi_repertorio');

  /// Cuántos PDFs hay en la biblioteca (una sola lectura de conteo).
  static Future<int> contar(String uid) async =>
      (await _ref(uid).count().get()).count ?? 0;

  static Stream<QuerySnapshot<Map<String, dynamic>>> streamRepertorio(
      String uid) {
    return _ref(uid)
        .orderBy('createdAt', descending: true)
        .limit(kMaximoBiblioteca)
        .snapshots();
  }

  /// Ordena alfabéticamente por título, ignorando mayúsculas/minúsculas.
  /// Firestore no puede hacer esto solo (ordena por código de carácter, así
  /// que un título en minúscula quedaría después de todos los que empiezan
  /// con mayúscula) — se ordena acá, del lado del cliente.
  static List<QueryDocumentSnapshot<Map<String, dynamic>>> ordenarPorTitulo(
    List<QueryDocumentSnapshot<Map<String, dynamic>>> docs,
  ) {
    final ordenados = [...docs];
    ordenados.sort((a, b) => (a.data()['titulo'] as String? ?? '')
        .toLowerCase()
        .compareTo((b.data()['titulo'] as String? ?? '').toLowerCase()));
    return ordenados;
  }

  /// Los nombres de archivo no deben llevar espacios, tildes, paréntesis, etc.
  /// (statusCode 400, error InvalidKey). Se sanitiza el nombre de archivo
  /// original antes de armar el storagePath — no afecta el 'titulo' que
  /// se muestra en la UI, solo el nombre interno del objeto en el bucket.
  static String _sanitizarNombreArchivo(String nombre) {
    return nombre.replaceAll(RegExp(r'[^A-Za-z0-9._-]'), '_');
  }

  /// Intenta extraer el texto embebido del PDF (best-effort). Si el PDF es
  /// un escaneo/foto no va a tener texto seleccionable y devuelve ''.
  static String extraerTextoPdf(Uint8List bytes) {
    sf_pdf.PdfDocument? documento;
    try {
      documento = sf_pdf.PdfDocument(inputBytes: bytes);
      try {
        // Reconstruye el layout con la posición real de cada acorde.
        final conPosiciones = CifradoPdfExtractor.extraer(documento);
        final plano = sf_pdf.PdfTextExtractor(documento).extractText();
        if (conPosiciones.isNotEmpty &&
            CifradoPdfExtractor.mismosCaracteres(conPosiciones, plano)) {
          return conPosiciones;
        }
        // La extracción con posiciones perdió o mezcló caracteres (pasa con
        // algunos PDF exportados de editores en línea): se arma por corridas.
        final porCorridas = CifradoPdfExtractor.extraerPorCorridas(documento);
        if (porCorridas.isNotEmpty) return porCorridas;
      } catch (e) {
        debugPrint(
            'No se pudo reconstruir el layout del PDF, uso extracción simple: $e');
      }
      // Respaldo: extracción simple (los acordes pueden quedar desalineados).
      return sf_pdf.PdfTextExtractor(documento)
          .extractText(layoutText: true)
          .trim();
    } catch (e) {
      debugPrint('No se pudo extraer texto del PDF: $e');
      return '';
    } finally {
      documento?.dispose();
    }
  }

  /// Vuelve a extraer el cifrado de cada PDF de la biblioteca con la posición
  /// real de los acordes (ver CifradoPdfExtractor) y reemplaza el texto
  /// guardado. Sirve para las canciones subidas antes de que existiera ese
  /// extractor, que quedaron con los acordes pegados a la izquierda. Las
  /// canciones cuyo PDF no tiene texto seleccionable conservan el cifrado que
  /// ya tenían. [alAvanzar] recibe (hechas, total).
  static Future<({int actualizadas, int sinTexto, int fallidas})>
      regenerarCifrados(
    String uid, {
    void Function(int hechas, int total)? alAvanzar,
  }) async {
    final snap = await _ref(uid).get();
    var actualizadas = 0;
    var sinTexto = 0;
    var fallidas = 0;
    var hechas = 0;

    for (final doc in snap.docs) {
      try {
        final data = doc.data();
        final storagePath = data['storagePath'] as String? ?? '';
        final proveedor = data['storageProvider'] as String? ?? 'firebase';
        if (storagePath.isEmpty) {
          fallidas++;
        } else {
          final Uint8List? bytes = await bajarArchivoDe(proveedor, storagePath);
          if (bytes == null) {
            fallidas++;
          } else {
            final texto = extraerTextoPdf(bytes);
            if (texto.isEmpty) {
              sinTexto++;
            } else {
              await _ref(uid).doc(doc.id).update(
                  {'cifradoTexto': texto, 'cifradoVersion': kVersionCifrado});
              actualizadas++;
            }
          }
        }
      } catch (e) {
        debugPrint('No se pudo regenerar el cifrado de ${doc.id}: $e');
        fallidas++;
      }
      hechas++;
      alAvanzar?.call(hechas, snap.docs.length);
    }

    return (actualizadas: actualizadas, sinTexto: sinTexto, fallidas: fallidas);
  }

  /// Sube el PDF a Cloudflare R2 y crea el documento de metadatos
  /// en Firestore. Devuelve el mapa con los datos guardados (incluye pdfUrl).
  static Future<Map<String, dynamic>> subirCancion({
    required String uid,
    required String titulo,
    required String tonalidad,
    required String nombreArchivo,
    required Uint8List bytes,
    String cifradoTexto = '',
  }) async {
    final nombreUnico =
        '${DateTime.now().millisecondsSinceEpoch}_${_sanitizarNombreArchivo(nombreArchivo)}';
    final storagePath = 'usuarios/$uid/canciones/$nombreUnico';

    validarPesoPdf(bytes);
    await CuotaArchivos.verificar(uid, bytes.length);
    final subido = await subirArchivo(storagePath, bytes, 'application/pdf');

    final data = {
      'titulo': titulo,
      'tonalidad': tonalidad,
      'pdfUrl': subido.url,
      'storagePath': storagePath,
      'storageProvider': subido.proveedor,
      'bytes': bytes.length,
      'sha256': huellaDeArchivo(bytes),
      'cifradoTexto': cifradoTexto,
      'cifradoVersion': kVersionCifrado,
      'createdAt': FieldValue.serverTimestamp(),
    };
    final doc = await _ref(uid).add(data);
    CuotaArchivos.sumar(uid, bytes.length);
    return {...data, 'id': doc.id};
  }

  static Future<void> editarCancion({
    required String uid,
    required String cancionId,
    required String titulo,
    required String tonalidad,
    String cifradoTexto = '',
  }) async {
    // Al guardar a mano se marca como versión actual: el texto es el que el
    // usuario quiere y no se debe pisar re-extrayendo del PDF.
    await _ref(uid).doc(cancionId).update({
      'titulo': titulo,
      'tonalidad': tonalidad,
      'cifradoTexto': cifradoTexto,
      'cifradoVersion': kVersionCifrado,
    });
  }

  /// Guarda el cifrado re-extraído del PDF (lo llama CifradoViewerScreen).
  static Future<void> guardarCifradoRegenerado(
      String uid, String cancionId, String texto) async {
    await _ref(uid)
        .doc(cancionId)
        .update({'cifradoTexto': texto, 'cifradoVersion': kVersionCifrado});
  }

  /// Borra el archivo del backend de Storage que corresponda (lee
  /// 'storageProvider' del propio documento, ya que la firma del método no
  /// cambió para no tocar el call site en MiRepertorioScreen) y el
  /// documento de metadatos.
  static Future<void> eliminarCancion({
    required String uid,
    required String cancionId,
    String? storagePath,
  }) async {
    if (storagePath != null && storagePath.isNotEmpty) {
      try {
        final doc = await _ref(uid).doc(cancionId).get();
        final storageProvider =
            doc.data()?['storageProvider'] as String? ?? 'firebase';
        await borrarArchivoDe(storageProvider, storagePath);
        CuotaArchivos.sumar(
            uid, -((doc.data()?['bytes'] as num?)?.toInt() ?? 0));
      } catch (e) {
        debugPrint('No se pudo borrar el archivo de Storage: $e');
      }
    }
    await _ref(uid).doc(cancionId).delete();
  }

  /// Cuántas canciones se borran por vuelta en [eliminarTodas].
  static const int loteDeBorrado = 100;

  /// Elimina TODAS las canciones de la biblioteca: primero sus archivos (los
  /// que fallen quedan sin borrar, igual que al eliminar de a una) y después
  /// los documentos, de a [loteDeBorrado]. Devuelve cuántas eliminó.
  static Future<int> eliminarTodas(String uid) async {
    var total = 0;
    for (;;) {
      final snap = await _ref(uid).limit(loteDeBorrado).get();
      if (snap.docs.isEmpty) break;
      var bytes = 0;
      for (final d in snap.docs) {
        final m = d.data();
        final ruta = m['storagePath'] as String? ?? '';
        if (ruta.isEmpty) continue;
        try {
          await borrarArchivoDe(
              m['storageProvider'] as String? ?? 'firebase', ruta);
          bytes += (m['bytes'] as num?)?.toInt() ?? 0;
        } catch (e) {
          debugPrint('No se pudo borrar el archivo de Storage: $e');
        }
      }
      final lote = FirebaseFirestore.instance.batch();
      for (final d in snap.docs) {
        lote.delete(d.reference);
      }
      await lote.commit();
      if (bytes > 0) CuotaArchivos.sumar(uid, -bytes);
      total += snap.docs.length;
      if (snap.docs.length < loteDeBorrado) break;
    }
    return total;
  }

  /// Trae TODAS las canciones de las bibliotecas de los compañeros de sala
  /// (ver MiembrosSalaService) de una sola vez — no en toda la app.
  /// Firestore no soporta "uid in [...]" combinado con full-text search, así
  /// que se hace una consulta por compañero (colección normal, sin falta de
  /// índice de collection group) y se combina del lado del cliente. El
  /// filtro por texto se hace aparte, en memoria, para poder sugerir en vivo
  /// mientras el usuario escribe sin volver a golpear Firestore por letra.
  static Future<List<Map<String, dynamic>>> cancionesDeCompaneros(
    List<Map<String, dynamic>> companeros,
  ) async {
    final resultados = <Map<String, dynamic>>[];
    for (final companero in companeros) {
      final uid = companero['uid'] as String;
      final nombreCompanero = companero['nombre'] as String? ?? '';
      final snap = await _ref(uid)
          .orderBy('createdAt', descending: true)
          .limit(50)
          .get();
      resultados.addAll(snap.docs.map((d) =>
          {...d.data(), 'id': d.id, 'propietarioNombre': nombreCompanero}));
    }
    return resultados;
  }

  /// Quita tildes/diéresis y pasa a minúsculas, para que buscar "glorioso
  /// dia" encuentre "Glorioso día" sin que el usuario tenga que tipear la
  /// tilde. Alcanza con los caracteres acentuados del español.
  static String _normalizar(String texto) => normalizarBusqueda(texto);

  /// Filtro en memoria por título Y tonalidad (campos independientes, ambos
  /// deben coincidir), usado para sugerencias en vivo. Ignora mayúsculas/
  /// minúsculas y tildes (ver _normalizar).
  static List<Map<String, dynamic>> filtrarPorTituloYTonalidad(
    List<Map<String, dynamic>> canciones, {
    required String titulo,
    required String tonalidad,
  }) {
    final tonalidadQuery = _normalizar(tonalidad.trim());
    if (palabrasDeBusqueda(titulo).isEmpty && tonalidadQuery.isEmpty) {
      return canciones;
    }
    return canciones.where((c) {
      // Todas las palabras del título, en cualquier orden y en cualquier
      // parte; una palabra que sea justo la tonalidad también vale.
      final coincideTitulo = coincideBusqueda(
        titulo: c['titulo'] as String? ?? '',
        tonalidad: c['tonalidad'] as String? ?? '',
        busqueda: titulo,
      );
      final coincideTonalidad = tonalidadQuery.isEmpty ||
          _normalizar(c['tonalidad'] as String? ?? '').contains(tonalidadQuery);
      return coincideTitulo && coincideTonalidad;
    }).toList();
  }
}

// --- SERVICIO DE SETLIST DE SALA (LISTA DE TEMAS DEL DÍA) ---

/// Largo máximo de la nota de sonido de un tema.
const int kMaxNotaSonido = 300;

/// Deja la nota lista para guardar: sin espacios de más y de hasta
/// [kMaxNotaSonido] caracteres.
String recortarNotaSonido(String texto) {
  final t = texto.trim();
  return t.length > kMaxNotaSonido ? t.substring(0, kMaxNotaSonido).trim() : t;
}

/// Estado de un tema del setlist ('pendiente', 'pausado' o 'tocado'); los
/// documentos viejos solo tienen el campo 'completado'.
String estadoDeTema(Map<String, dynamic> datos) =>
    (datos['estado'] as String?) ??
    ((datos['completado'] as bool? ?? false) ? 'tocado' : 'pendiente');

/// Posición del tema actual (el primero que todavía no se tocó, incluido uno en
/// pausa por un corte técnico) y del siguiente, dados los estados en orden.
({int? actual, int? siguiente}) temaActualYSiguiente(List<String> estados) {
  final actual = estados.indexWhere((e) => e != 'tocado');
  if (actual < 0) return (actual: null, siguiente: null);
  final sig = estados.indexWhere((e) => e != 'tocado', actual + 1);
  return (actual: actual, siguiente: sig < 0 ? null : sig);
}

/// Compara una canción [c] con los temas del setlist:
/// - apagada: es el mismo PDF, o el mismo título en el mismo tono (o sin tono
///   de un lado, que no se puede distinguir), así que no se vuelve a agregar;
/// - otroTono: el mismo título pero en otro tono (el de ese tema); se puede
///   agregar, avisando que ya está en ese tono.
({bool apagada, String? otroTono}) repetidaEnSetlist(
    Map<String, dynamic> c, Iterable<Map<String, dynamic>> setlist) {
  String clave(Object? t) => normalizarBusqueda('$t').replaceAll(' ', '');
  final url = c['pdfUrl'] as String? ?? '';
  final titulo = clave(c['titulo'] ?? '');
  final tono = clave(c['tonalidad'] ?? '');
  String? otro;
  for (final s in setlist) {
    final sUrl = s['pdfUrl'] as String? ?? '';
    if (url.isNotEmpty && sUrl == url) return (apagada: true, otroTono: null);
    if (titulo.isEmpty || clave(s['titulo'] ?? '') != titulo) continue;
    final sTono = clave(s['tonalidad'] ?? '');
    if (sTono.isEmpty || tono.isEmpty || sTono == tono) {
      return (apagada: true, otroTono: null);
    }
    otro ??= (s['tonalidad'] as String).trim();
  }
  return (apagada: false, otroTono: otro);
}

/// Igual que [temaActualYSiguiente], pero el tema actual es el que lleva el
/// cartel "próximo" en la lista (el marcado a mano o, si no hay, el primero sin
/// tocar), así la tarjeta de la consola y la lista siempre coinciden. El
/// siguiente es el primer tema sin tocar que viene después.
({int? actual, int? siguiente}) temaActualSegunProximo(
    List<Map<String, dynamic>> temas) {
  var actual = SetlistService.indiceProximo(temas);
  if (actual < 0) {
    actual = temas.indexWhere((t) => estadoDeTema(t) != 'tocado');
  }
  if (actual < 0) return (actual: null, siguiente: null);
  final sig = temas.indexWhere((t) => estadoDeTema(t) != 'tocado', actual + 1);
  return (actual: actual, siguiente: sig < 0 ? null : sig);
}

/// El setlist como texto para copiar o compartir: una línea por tema, con su
/// estado ([ ] pendiente, [~] en espera, [X] tocado) y, si la tiene, la
/// tonalidad entre paréntesis. [encabezado] va arriba, tal cual.
String setlistComoTexto(String encabezado, List<Map<String, dynamic>> temas) {
  final b = StringBuffer(encabezado);
  for (var i = 0; i < temas.length; i++) {
    final d = temas[i];
    final titulo = (d['titulo'] as String? ?? '').trim();
    final estado = (d['estado'] as String?) ??
        ((d['completado'] as bool? ?? false) ? 'tocado' : 'pendiente');
    final marca =
        estado == 'tocado' ? '[X]' : (estado == 'pausado' ? '[~]' : '[ ]');
    final tono = (d['tonalidad'] as String? ?? '').trim();
    b.writeln('${i + 1}. $marca $titulo${tono.isEmpty ? '' : ' ($tono)'}');
  }
  return b.toString();
}

class SetlistService {
  static CollectionReference<Map<String, dynamic>> _ref(String codigoSala) =>
      FirebaseFirestore.instance
          .collection('salas')
          .doc(codigoSala)
          .collection('setlist');

  static Stream<QuerySnapshot<Map<String, dynamic>>> streamSetlist(
      String codigoSala) {
    return _ref(codigoSala).orderBy('orden').limit(kMaximoSetlist).snapshots();
  }

  static Future<void> agregarAlSetlist({
    required String codigoSala,
    required String titulo,
    required String pdfUrl,
    required String subidoPor,
    required int orden,
    String cifradoTexto = '',
    int? cifradoVersion,
    bool esProximo = false,
    String tonalidad = '',
  }) async {
    await _ref(codigoSala).add({
      // Para poder avisar si la misma canción se vuelve a agregar en otro tono.
      if (tonalidad.trim().isNotEmpty) 'tonalidad': tonalidad.trim(),
      // 'pausado' es el estado que la app muestra como "Pendiente".
      'estado': esProximo ? 'pendiente' : 'pausado',
      if (esProximo) 'proximo': true,
      'titulo': titulo,
      'pdfUrl': pdfUrl,
      'subidoPor': subidoPor,
      'orden': orden,
      'cifradoTexto': cifradoTexto,
      // Se copia la versión de la canción de origen: si es vieja (sin
      // campo), el visor re-extrae del PDF la primera vez que se abre.
      if (cifradoVersion != null) 'cifradoVersion': cifradoVersion,
      'completado': false,
      'createdAt': FieldValue.serverTimestamp(),
    });
  }

  /// Guarda el cifrado re-extraído del PDF (lo llama CifradoViewerScreen).
  static Future<void> actualizarCifrado(
      String codigoSala, String itemId, String texto) async {
    await _ref(codigoSala)
        .doc(itemId)
        .update({'cifradoTexto': texto, 'cifradoVersion': kVersionCifrado});
  }

  static Future<void> eliminarDelSetlist(
      String codigoSala, String itemId) async {
    await _ref(codigoSala).doc(itemId).delete();
  }

  /// Actualiza el estado de un tema: 'pendiente', 'pausado' (corte técnico)
  /// o 'tocado'. Mantiene 'completado' (bool) en sync para no romper
  /// documentos/lecturas viejas que solo conocían ese campo binario.
  static Future<void> actualizarEstado(
      String codigoSala, String itemId, String estado) async {
    await _ref(codigoSala).doc(itemId).update({
      'estado': estado,
      'completado': estado == 'tocado',
      'completadoAt': estado == 'tocado'
          ? FieldValue.serverTimestamp()
          : FieldValue.delete(),
      // Un tema que se toca o se deja pendiente ya no es "el próximo".
      if (estado != 'pendiente') 'proximo': FieldValue.delete(),
    });
  }

  /// Marca [itemId] como el próximo tema (el que sea, aunque no sea el
  /// siguiente en la lista) y se lo saca a quien lo tenía. [idsConMarca] son
  /// los temas que hoy tienen la marca.
  static Future<void> marcarProximo(
      String codigoSala, String itemId, Iterable<String> idsConMarca) async {
    final batch = FirebaseFirestore.instance.batch();
    for (final id in idsConMarca) {
      if (id != itemId) {
        batch
            .update(_ref(codigoSala).doc(id), {'proximo': FieldValue.delete()});
      }
    }
    batch.update(_ref(codigoSala).doc(itemId), {
      'proximo': true,
      'estado': 'pendiente',
      'completado': false,
      'completadoAt': FieldValue.delete(),
    });
    await batch.commit();
  }

  /// Cambia el estado de un tema. Si era el próximo y deja de serlo (se toca o
  /// se pasa a "Pendiente"), el cartel avanza solo al siguiente tema pendiente
  /// de la lista (o al primero, si ya no quedan más abajo).
  static Future<void> cambiarEstadoYAvanzar(
      String codigoSala,
      String itemId,
      String estado,
      List<({String id, Map<String, dynamic> datos})> temas) async {
    final datos = [for (final t in temas) t.datos];
    final eraProximo = indiceProximo(datos);
    final idx = temas.indexWhere((t) => t.id == itemId);
    await actualizarEstado(codigoSala, itemId, estado);
    if (estado == 'pendiente' || idx < 0 || idx != eraProximo) return;
    final candidatos = [
      for (var i = idx + 1; i < temas.length; i++) i,
      for (var i = 0; i < idx; i++) i,
    ];
    for (final i in candidatos) {
      if (estadoDeTema(temas[i].datos) == 'pausado') {
        await marcarProximo(codigoSala, temas[i].id, [
          for (final t in temas)
            if (t.datos['proximo'] == true) t.id
        ]);
        return;
      }
    }
  }

  /// Posición del tema que lleva el cartel "próximo": el que se marcó a mano
  /// (si todavía está sin tocar) o, si no hay, el primero que falta tocar.
  /// Al tocar un tema el cartel baja solo al siguiente.
  static int indiceProximo(List<Map<String, dynamic>> temas) {
    final marcado = temas.indexWhere(
        (d) => d['proximo'] == true && estadoDeTema(d) == 'pendiente');
    if (marcado >= 0) return marcado;
    return temas.indexWhere((d) => estadoDeTema(d) == 'pendiente');
  }

  /// Guarda la nota de sonido de un tema (vacía = la borra). La puede editar
  /// cualquiera de la sala.
  static Future<void> guardarNotaSonido(
      String codigoSala, String itemId, String texto) async {
    final nota = recortarNotaSonido(texto);
    await _ref(codigoSala).doc(itemId).update({
      'notaSonido': nota.isEmpty ? FieldValue.delete() : nota,
    });
  }

  /// Actualiza la transposición (en semitonos) de un tema, para que se
  /// sincronice en vivo a todos los que estén viendo el cifrado de esa
  /// canción en la sala.
  static Future<void> actualizarTransposicion(
      String codigoSala, String itemId, int semitonos) async {
    await _ref(codigoSala).doc(itemId).update({'transposicion': semitonos});
  }

  /// Reescribe el campo 'orden' de todos los temas según su posición en
  /// [idsEnOrden] (ej. después de un drag & drop en vivo).
  static Future<void> reordenarSetlist(
      String codigoSala, List<String> idsEnOrden) async {
    final batch = FirebaseFirestore.instance.batch();
    for (var i = 0; i < idsEnOrden.length; i++) {
      batch.update(_ref(codigoSala).doc(idsEnOrden[i]), {'orden': i});
    }
    await batch.commit();
  }
}

// --- SERVICIO DE SECUENCIAS (PISTAS DE AUDIO: BIBLIOTECA Y SALA) ---

/// Secuencias = pistas de audio (backing tracks, clicks, loops) que cada
/// usuario guarda en su cuenta, sin límite de cantidad, y que después carga
/// en la sala para el show del día. Mismo esquema que el repertorio de PDFs:
/// archivo en Cloudflare R2 (carpeta usuarios/{uid}/secuencias/) y metadatos
/// en Firestore:
///   usuarios/{uid}/mis_secuencias/{id} — biblioteca personal
///   salas/{codigoSala}/secuencias/{id} — las elegidas para el show (copia
///     liviana: título + URL pública, igual que el setlist con los PDFs)
class SecuenciasService {
  static const extensionesPermitidas = ['mp3', 'wav', 'm4a', 'aac', 'ogg'];

  /// Máximo por archivo (ver kMaxBytesAudio). Un WAV de más de ~3 minutos ya
  /// lo supera; en la web se convierte a MP3, en Android hay que subir MP3.
  static const tamanoMaximoBytes = kMaxBytesAudio;

  static String formatearMb(int bytes) =>
      '${(bytes / (1024 * 1024)).toStringAsFixed(1)} MB';

  /// En la web todo audio que no sea ya un MP3 de hasta kKbpsMaximoAudio (o que
  /// pase tamanoMaximoBytes) se convierte a MP3 antes de subirlo
  /// (web/conversor_mp3.js). Se apunta un poco por debajo del límite.
  static const tamanoObjetivoMp3Bytes = 28 * 1024 * 1024;

  static CollectionReference<Map<String, dynamic>> _refUsuario(String uid) =>
      FirebaseFirestore.instance
          .collection('usuarios')
          .doc(uid)
          .collection('mis_secuencias');

  static CollectionReference<Map<String, dynamic>> _refSala(
          String codigoSala) =>
      FirebaseFirestore.instance
          .collection('salas')
          .doc(codigoSala)
          .collection('secuencias');

  /// Cuántas secuencias hay en la biblioteca (una sola lectura de conteo).
  static Future<int> contarMias(String uid) async =>
      (await _refUsuario(uid).count().get()).count ?? 0;

  static Stream<QuerySnapshot<Map<String, dynamic>>> streamMisSecuencias(
      String uid) {
    return _refUsuario(uid)
        .orderBy('createdAt', descending: true)
        .limit(kMaximoBiblioteca)
        .snapshots();
  }

  static Stream<QuerySnapshot<Map<String, dynamic>>> streamSecuenciasSala(
      String codigoSala) {
    return _refSala(codigoSala)
        .orderBy('orden')
        .limit(kMaximoSecuenciasSala)
        .snapshots();
  }

  /// Baja (y deja preparadas) las pistas de la sala apenas se entra a ella,
  /// para que suenen al instante aunque nadie haya abierto la pestaña
  /// Secuencias. Quien la llama cancela la suscripción al salir y llama a
  /// [ReproductorSecuencias.liberarListos].
  static StreamSubscription<QuerySnapshot<Map<String, dynamic>>>
      precargarDeSala(String codigoSala) {
    return streamSecuenciasSala(codigoSala).listen((s) {
      ReproductorSecuencias.precargar([
        for (final d in s.docs)
          if ((d.data()['audioUrl'] as String? ?? '').isNotEmpty)
            d.data()['audioUrl'] as String
      ]);
    }, onError: (_) {});
  }

  static String _contentType(String nombreArchivo) {
    switch (nombreArchivo.split('.').last.toLowerCase()) {
      case 'wav':
        return 'audio/wav';
      case 'm4a':
        return 'audio/mp4';
      case 'aac':
        return 'audio/aac';
      case 'ogg':
        return 'audio/ogg';
      default:
        return 'audio/mpeg';
    }
  }

  static Future<void> subirSecuencia({
    required String uid,
    required String titulo,
    required String nombreArchivo,
    required Uint8List bytes,
  }) async {
    final nombreUnico =
        '${DateTime.now().millisecondsSinceEpoch}_${RepertorioService._sanitizarNombreArchivo(nombreArchivo)}';
    final storagePath = 'usuarios/$uid/secuencias/$nombreUnico';

    if (bytes.length > kMaxBytesAudio) {
      throw ArchivoDemasiadoGrande(bytes.length, kMaxBytesAudio);
    }
    await CuotaArchivos.verificar(uid, bytes.length);
    final subido =
        await subirArchivo(storagePath, bytes, _contentType(nombreArchivo));
    final audioUrl = subido.url;

    // Quien la sube ya tiene el archivo: se guarda en el celular para que
    // suene al instante en la sala, sin bajarlo de nuevo.
    unawaited(ReproductorSecuencias.guardarLocal(audioUrl, bytes));

    await _refUsuario(uid).add({
      'titulo': titulo,
      'audioUrl': audioUrl,
      'storagePath': storagePath,
      'storageProvider': subido.proveedor,
      'bytes': bytes.length,
      'sha256': huellaDeArchivo(bytes),
      'createdAt': FieldValue.serverTimestamp(),
    });
    CuotaArchivos.sumar(uid, bytes.length);
  }

  static Future<void> renombrarSecuencia(
      String uid, String id, String titulo) async {
    await _refUsuario(uid).doc(id).update({'titulo': titulo});
  }

  /// Borra el archivo (best-effort) y el documento. Las copias que ya estén
  /// cargadas en alguna sala quedan apuntando a un audio que ya no existe;
  /// se ven en la lista pero no suenan, igual que un PDF borrado del setlist.
  static Future<void> eliminarSecuencia(
      String uid, String id, String? storagePath) async {
    if (storagePath != null && storagePath.isNotEmpty) {
      try {
        final doc = await _refUsuario(uid).doc(id).get();
        final proveedor =
            doc.data()?['storageProvider'] as String? ?? 'firebase';
        await borrarArchivoDe(proveedor, storagePath);
        CuotaArchivos.sumar(
            uid, -((doc.data()?['bytes'] as num?)?.toInt() ?? 0));
      } catch (e) {
        debugPrint('No se pudo borrar el audio de Storage: $e');
      }
    }
    await _refUsuario(uid).doc(id).delete();
  }

  /// Tono, tempo y volumen de una secuencia de la biblioteca (Mis secuencias):
  /// se guardan en su documento y se usan al reproducirla ahí. No viajan a las
  /// salas.
  static Future<void> actualizarAjustesBiblioteca(
    String uid,
    String id, {
    required int semitonos,
    required int tempoPorcentaje,
    required int volumenPorcentaje,
  }) async {
    await _refUsuario(uid).doc(id).update({
      'semitonos': semitonos,
      'tempoPorcentaje': tempoPorcentaje,
      'volumenPorcentaje': volumenPorcentaje,
    });
  }

  /// Elimina TODAS las secuencias de la biblioteca: sus archivos de audio (los
  /// que fallen quedan sin borrar) y después los documentos, de a
  /// [RepertorioService.loteDeBorrado]. Las ya cargadas en una sala quedan
  /// apuntando a un audio que no existe, igual que al eliminar de a una.
  /// Devuelve cuántas eliminó.
  static Future<int> eliminarTodas(String uid) async {
    const lote = RepertorioService.loteDeBorrado;
    var total = 0;
    for (;;) {
      final snap = await _refUsuario(uid).limit(lote).get();
      if (snap.docs.isEmpty) break;
      var bytes = 0;
      for (final d in snap.docs) {
        final m = d.data();
        final ruta = m['storagePath'] as String? ?? '';
        if (ruta.isEmpty) continue;
        try {
          await borrarArchivoDe(
              m['storageProvider'] as String? ?? 'firebase', ruta);
          bytes += (m['bytes'] as num?)?.toInt() ?? 0;
        } catch (e) {
          debugPrint('No se pudo borrar el audio de Storage: $e');
        }
      }
      final batch = FirebaseFirestore.instance.batch();
      for (final d in snap.docs) {
        batch.delete(d.reference);
      }
      await batch.commit();
      if (bytes > 0) CuotaArchivos.sumar(uid, -bytes);
      total += snap.docs.length;
      if (snap.docs.length < lote) break;
    }
    return total;
  }

  /// Carga varias secuencias de la biblioteca a la sala de una sola vez, al
  /// final de la lista (ordenInicial = cantidad que ya había).
  static Future<void> agregarASala({
    required String codigoSala,
    required List<Map<String, dynamic>> secuencias,
    required String subidoPor,
    required int ordenInicial,
  }) async {
    final batch = FirebaseFirestore.instance.batch();
    for (var i = 0; i < secuencias.length; i++) {
      batch.set(_refSala(codigoSala).doc(), {
        'titulo': secuencias[i]['titulo'] as String? ?? '',
        'audioUrl': secuencias[i]['audioUrl'] as String? ?? '',
        'subidoPor': subidoPor,
        'orden': ordenInicial + i,
        'createdAt': FieldValue.serverTimestamp(),
      });
    }
    await batch.commit();
  }

  static Future<void> quitarDeSala(String codigoSala, String id) async {
    await _refSala(codigoSala).doc(id).delete();
  }

  static Future<void> reordenarSala(
      String codigoSala, List<String> idsEnOrden) async {
    final batch = FirebaseFirestore.instance.batch();
    for (var i = 0; i < idsEnOrden.length; i++) {
      batch.update(_refSala(codigoSala).doc(idsEnOrden[i]), {'orden': i});
    }
    await batch.commit();
  }

  /// Tono (semitonos), tempo y volumen (porcentajes, 100 = como se subió) de
  /// una secuencia de la sala. Se guardan en el documento para que a todos
  /// les suene igual.
  static Future<void> actualizarAjustes(
    String codigoSala,
    String id, {
    required int semitonos,
    required int tempoPorcentaje,
    required int volumenPorcentaje,
    String? ajustadoPor,
  }) async {
    await _refSala(codigoSala).doc(id).update({
      'semitonos': semitonos,
      'tempoPorcentaje': tempoPorcentaje,
      'volumenPorcentaje': volumenPorcentaje,
      // Gana el último en escribir (D-06): se muestra quién fue.
      if (ajustadoPor != null && ajustadoPor.isNotEmpty)
        'ajustadoPor': ajustadoPor,
    });
  }
}

/// Versiones "no disponible" de lo que hay en puente_web.dart, para fuera
/// de la web: el import condicional `puente` apunta a este archivo cuando no
/// hay dart:js_interop. Se usan siempre con el prefijo `puente.`, nunca
/// directo.
const bool conversorMp3Disponible = false;

Future<({Uint8List bytes, int kbps})> convertirAMp3(
  Uint8List bytes,
  int limiteBytes,
  void Function(double progreso) alAvanzar, {
  int kbpsMaximo = 320,
}) =>
    throw UnsupportedError(
        'La conversión a MP3 solo está disponible en la versión web.');

const bool reproductorWebDisponible = false;

bool get cacheArchivosDisponible => false;
Future<List<String>> cachePrecargar(String nombre, List<String> urls) =>
    throw UnsupportedError('Solo en la versión web.');
Future<Uint8List?> cacheBytes(String nombre, String url) =>
    throw UnsupportedError('Solo en la versión web.');
Future<void> cacheBorrar(String nombre, String url) =>
    throw UnsupportedError('Solo en la versión web.');

Never _soloWeb() => throw UnsupportedError(
    'El reproductor con tono y tempo solo está disponible en la versión web.');
void rwDesbloquear() => _soloWeb();
Future<double> rwCargar(String url) => _soloWeb();
void rwReproducir() => _soloWeb();
void rwPausar() => _soloWeb();
void rwDetener() => _soloWeb();
void rwIrA(double segundos) => _soloWeb();
void rwTempo(double valor) => _soloWeb();
void rwSemitonos(int valor) => _soloWeb();
void rwRepetir(bool valor) => _soloWeb();
void rwVolumen(double valor) => _soloWeb();
void rwFadeOut(double segundos) => _soloWeb();
({double posicion, double duracion, bool sonando, bool termino}) rwEstado() =>
    _soloWeb();

// --- MOTORES DE AUDIO DE LAS SECUENCIAS (ANDROID) ---

/// Cuánto hay que multiplicar la frecuencia para subir [semitonos] (negativos
/// bajan): +12 es el doble (una octava), −12 la mitad.
double factorDeTono(int semitonos) => pow(2, semitonos / 12).toDouble();

/// El estado de just_audio expresado como el de audioplayers (el que usa el
/// resto del código). [detenido]: la pista se detuvo a propósito, así que no
/// cuenta como en pausa. Al terminar, just_audio deja `playing` en verdadero:
/// por eso "terminó" se mira primero.
PlayerState estadoDesdeJustAudio(ja.PlayerState s, {required bool detenido}) {
  if (s.processingState == ja.ProcessingState.completed) {
    return PlayerState.completed;
  }
  if (detenido || s.processingState == ja.ProcessingState.idle) {
    return PlayerState.stopped;
  }
  return s.playing ? PlayerState.playing : PlayerState.paused;
}

/// Lo que [ReproductorSecuencias] necesita de un reproductor nativo. Hay dos
/// motores: [MotorNativo] (audioplayers: arranca casi al instante con la pista
/// ya preparada, pero solo cambia el tempo) y [MotorConTono] (just_audio:
/// cambia el tono sin tocar el tempo, pero abre el archivo al dar play). Se usa
/// el segundo solo cuando se pide un tono distinto del original.
abstract class MotorAudio {
  Stream<PlayerState> get estados;
  Stream<Duration> get posiciones;
  Stream<Duration> get duraciones;
  Future<void> pausar();
  Future<void> reanudar();
  Future<void> detener();
  Future<void> irA(Duration destino);
  Future<void> volumen(double valor);
  Future<void> tempo(double valor);
  Future<void> repetir(bool si);
  Future<void> soltar();
}

/// El reproductor de siempre (audioplayers): pistas preparadas, tempo sin tono.
class MotorNativo implements MotorAudio {
  final AudioPlayer reproductor;
  MotorNativo(this.reproductor);

  @override
  Stream<PlayerState> get estados => reproductor.onPlayerStateChanged;
  @override
  Stream<Duration> get posiciones => reproductor.onPositionChanged;
  @override
  Stream<Duration> get duraciones => reproductor.onDurationChanged;
  @override
  Future<void> pausar() => reproductor.pause();
  @override
  Future<void> reanudar() => reproductor.resume();
  @override
  Future<void> detener() => reproductor.stop();
  @override
  Future<void> irA(Duration destino) => reproductor.seek(destino);
  @override
  Future<void> volumen(double valor) => reproductor.setVolume(valor);
  @override
  Future<void> tempo(double valor) => reproductor.setPlaybackRate(valor);
  @override
  Future<void> repetir(bool si) =>
      reproductor.setReleaseMode(si ? ReleaseMode.loop : ReleaseMode.stop);
  @override
  Future<void> soltar() => reproductor.dispose();
}

/// Reproductor con tono y tempo independientes (just_audio, ExoPlayer de
/// Android). Traduce sus estados a los de audioplayers para que el resto del
/// código no note la diferencia.
class MotorConTono implements MotorAudio {
  final ja.AudioPlayer _p = ja.AudioPlayer();
  final StreamController<PlayerState> _estados =
      StreamController<PlayerState>.broadcast();
  StreamSubscription<ja.PlayerState>? _sub;

  /// Después de detener la pista no se considera ni en pausa ni sonando.
  bool _detenido = true;
  bool _soltado = false;

  MotorConTono() {
    _sub = _p.playerStateStream.listen((s) => _estados.add(_traducir(s)));
  }

  PlayerState _traducir(ja.PlayerState s) =>
      estadoDesdeJustAudio(s, detenido: _detenido);

  /// Abre la pista (del celular si [ruta] no es null, si no por red) con todos
  /// los ajustes, en la posición [desde], y la hace sonar si [reproducir].
  /// Devuelve la duración.
  Future<Duration?> abrir(
    String? ruta,
    String url, {
    required double tempo,
    required int semitonos,
    required double volumen,
    required bool repetir,
    Duration desde = Duration.zero,
    bool reproducir = true,
  }) async {
    _detenido = false;
    final duracion =
        ruta != null ? await _p.setFilePath(ruta) : await _p.setUrl(url);
    await _p.setSpeed(tempo);
    await _p.setPitch(factorDeTono(semitonos));
    await _p.setVolume(volumen);
    await _p.setLoopMode(repetir ? ja.LoopMode.one : ja.LoopMode.off);
    if (desde > Duration.zero) await _p.seek(desde);
    if (reproducir) _tocar();
    return duracion;
  }

  /// `play()` de just_audio termina cuando la pista termina o se pausa: no se
  /// espera.
  void _tocar() {
    unawaited(_p.play().catchError((Object e) {
      debugPrint('Error al reproducir con tono: $e');
    }));
  }

  Future<void> tono(int semitonos) => _p.setPitch(factorDeTono(semitonos));

  @override
  Stream<PlayerState> get estados => _estados.stream;
  @override
  Stream<Duration> get posiciones => _p.positionStream;
  @override
  Stream<Duration> get duraciones =>
      _p.durationStream.where((d) => d != null).map((d) => d!);
  @override
  Future<void> pausar() => _p.pause();
  @override
  Future<void> reanudar() async {
    _detenido = false;
    // Si la pista había terminado o se detuvo, vuelve a empezar.
    if (_p.processingState == ja.ProcessingState.completed) {
      await _p.seek(Duration.zero);
    }
    _tocar();
  }

  @override
  Future<void> detener() async {
    _detenido = true;
    await _p.pause();
    await _p.seek(Duration.zero);
    _estados.add(PlayerState.stopped);
  }

  @override
  Future<void> irA(Duration destino) => _p.seek(destino);
  @override
  Future<void> volumen(double valor) => _p.setVolume(valor);
  @override
  Future<void> tempo(double valor) => _p.setSpeed(valor);
  @override
  Future<void> repetir(bool si) =>
      _p.setLoopMode(si ? ja.LoopMode.one : ja.LoopMode.off);

  @override
  Future<void> soltar() async {
    if (_soltado) return;
    _soltado = true;
    await _sub?.cancel();
    await _estados.close();
    await _p.dispose();
  }
}

/// Reproductor compartido por la pestaña Secuencias de la sala y por "Mis
/// secuencias": una sola pista a la vez (dar play a otra corta la anterior).
/// Cada dispositivo reproduce por su cuenta — no se sincroniza el play entre
/// los integrantes de la sala; quien maneja las secuencias en el show es el
/// que las dispara.
///
/// Tono y tempo independientes (como Music Speed Changer): en web se usa el
/// reproductor de web/reproductor_secuencias.js (reproduce mientras baja;
/// tempo del navegador, tono con SoundTouch), que es único para toda la
/// página; en Android, audioplayers (pistas preparadas, arranque casi
/// instantáneo, solo cambia el tempo) y, cuando se pide un tono distinto del
/// original, just_audio (tono y tempo independientes; ver [MotorConTono]).
class ReproductorSecuencias extends ChangeNotifier {
  static bool get soportaTono =>
      puente.reproductorWebDisponible ||
      (!kIsWeb && defaultTargetPlatform == TargetPlatform.android);

  /// En web hay un solo reproductor JS para toda la página: el último que
  /// cargó una pista es el "dueño"; si otro toma el control, este queda
  /// detenido en vez de seguir creyendo que suena.
  static ReproductorSecuencias? _duenoWeb;

  final bool _web = puente.reproductorWebDisponible;

  /// El motor que está a cargo de la pista actual.
  MotorAudio? _player;

  /// El motor de tono (se crea la primera vez que se pide un tono) y el
  /// nativo que se dejó guardado mientras suena el de tono.
  MotorConTono? _motorTono;
  MotorNativo? _motorNativoGuardado;
  final List<StreamSubscription> _subs = [];
  Timer? _sondeo;

  String? idActual;
  PlayerState estado = PlayerState.stopped;
  Duration posicion = Duration.zero;
  Duration duracion = Duration.zero;
  bool repetir = false;
  bool cargando = false;
  double tempo = 1.0;
  int semitonos = 0;

  /// 0 a 1.
  double volumen = 1.0;

  /// Mientras baja el volumen con "Fade" (después se detiene sola).
  bool enFadeOut = false;
  Timer? _fadeNativo;

  /// Duración del fade out para terminar una pista en vivo.
  static const duracionFadeOut = Duration(seconds: 4);

  ReproductorSecuencias() {
    _cambiosCache.addListener(notifyListeners);
    if (_web) return;
    final player = MotorNativo(AudioPlayer());
    _player = player;
    _suscribir(player);
  }

  /// Escucha los eventos de [player] (y deja de escuchar al anterior): es el
  /// reproductor que está a cargo de la pista actual.
  void _suscribir(MotorAudio player) {
    for (final s in _subs) {
      s.cancel();
    }
    _subs.clear();
    _subs.add(player.estados.listen((s) {
      estado = s;
      if (s == PlayerState.completed) posicion = Duration.zero;
      notifyListeners();
    }));
    _subs.add(player.posiciones.listen((p) {
      posicion = p;
      notifyListeners();
    }));
    _subs.add(player.duraciones.listen((d) {
      duracion = d;
      notifyListeners();
    }));
  }

  bool estaSonando(String id) =>
      idActual == id && estado == PlayerState.playing;

  // ---- Caché local de pistas ----
  // Las pistas de la sala se bajan al celular apenas se abre la sala (no
  // cuando se abre la pestaña Secuencias) y, ya bajadas, se dejan
  // "preparadas" en un reproductor cada una: al tocar play solo falta
  // arrancar, sin abrir ni decodificar el archivo. Es estático porque lo usa
  // la sala entera, no una sola pantalla.
  static final Map<String, Future<void>> _descargas = {};
  static final Set<String> _enCache = {};
  static final ValueNotifier<int> _cambiosCache = ValueNotifier(0);
  static bool _cacheLimpia = false;

  /// Reproductores ya preparados (archivo abierto) por pista, listos para
  /// sonar. Se toma uno al dar play y se repone en segundo plano.
  static final Map<String, AudioPlayer> _listos = {};
  static final Set<String> _preparando = {};

  /// Cuántas pistas se mantienen preparadas a la vez (cada una ocupa un
  /// reproductor del sistema).
  static const _maxListos = 8;

  /// Una pista más grande que esto no se guarda (el límite de subida es 50 MB).
  static const _maxBytesCache = 120 * 1024 * 1024;

  /// Cuántas pistas se guardan en el celular (las de la sala actual nunca se
  /// borran; sobran las más viejas de salas anteriores).
  static const _maxPistasGuardadas = 30;

  /// Cuántas pistas se bajan a la vez.
  static const _descargasSimultaneas = 3;

  /// Pistas de la sala, en orden, para saber cuáles dejar preparadas.
  static List<String> _urlsSala = const [];

  String? _urlActual;

  /// ¿Esta pista ya está guardada en el celular (suena sin red)?
  bool estaEnCache(String url) => _enCache.contains(url);

  static Future<Directory> _carpetaCache() => carpetaDeCache('sc_secuencias');

  static Future<File> _archivoDe(String url) async =>
      File('${(await _carpetaCache()).path}/${claveCache(url)}.audio');

  /// Ruta del archivo local de [url] si ya está completo (null en web o si falta).
  static Future<String?> _rutaEnCache(String url) async {
    if (puente.reproductorWebDisponible) return null;
    try {
      final f = await _archivoDe(url);
      if (await f.exists() && await f.length() > 0) return f.path;
    } catch (_) {}
    return null;
  }

  /// Baja las pistas de [urls] (de a [_descargasSimultaneas]) si todavía no
  /// están y deja preparadas las primeras. Es seguro llamarla muchas veces
  /// con la misma lista.
  static Future<void> precargar(List<String> urls) async {
    _urlsSala = urls;
    if (puente.reproductorWebDisponible) {
      if (!puente.cacheArchivosDisponible) return;
      try {
        final listas = await puente.cachePrecargar('sc-audio', urls);
        final antes = _enCache.length;
        _enCache.addAll(listas);
        if (_enCache.length != antes) _cambiosCache.value++;
      } catch (e) {
        debugPrint('No se pudieron guardar las pistas en el navegador: $e');
      }
      return;
    }
    var bajo = false;
    final pendientes = [
      for (final u in urls)
        if (u.isNotEmpty) u
    ];
    for (var i = 0; i < pendientes.length; i += _descargasSimultaneas) {
      final grupo = pendientes.skip(i).take(_descargasSimultaneas);
      final antes = grupo.where(_enCache.contains).toSet();
      await Future.wait(
          [for (final u in grupo) _descargas[u] ??= _descargar(u)]);
      if (grupo.any((u) => !antes.contains(u) && _enCache.contains(u))) {
        bajo = true;
      }
    }
    if (bajo || !_cacheLimpia) {
      _cacheLimpia = true;
      await _limpiarCache(urls.toSet());
    }
    await _prepararListos();
  }

  /// Si la pista que suena viene de la red, la guarda en el celular en segundo
  /// plano: la próxima vez suena de ahí y no vuelve a gastar datos ni cuota del
  /// servidor. Respeta el tope de pistas guardadas (se borran las más viejas).
  static void guardarSiFalta(String url) {
    if (kIsWeb || puente.reproductorWebDisponible || url.isEmpty) return;
    unawaited(() async {
      if (await _rutaEnCache(url) != null) return;
      await (_descargas[url] ??= _descargar(url));
      if (_enCache.contains(url)) await _limpiarCache({..._urlsSala, url});
    }());
  }

  /// Guarda en el celular una pista que ya está en memoria (la que se acaba
  /// de subir), como si se hubiera bajado.
  static Future<void> guardarLocal(String url, Uint8List bytes) async {
    if (puente.reproductorWebDisponible || bytes.length > _maxBytesCache) {
      return;
    }
    try {
      final destino = await _archivoDe(url);
      final parcial = File('${destino.path}.part');
      await parcial.writeAsBytes(bytes, flush: true);
      await parcial.rename(destino.path);
      _enCache.add(url);
      _cambiosCache.value++;
    } catch (e) {
      debugPrint('No se pudo guardar la pista subida: $e');
    }
  }

  /// Deja preparado un reproductor por cada pista guardada (las primeras
  /// [_maxListos] de la sala) y suelta los de pistas que ya no están.
  static Future<void> _prepararListos() async {
    final deseadas = [
      for (final u in _urlsSala)
        if (u.isNotEmpty) u
    ].take(_maxListos).toSet();
    for (final u in _listos.keys.where((u) => !deseadas.contains(u)).toList()) {
      _listos.remove(u)?.dispose();
    }
    for (final u in deseadas) {
      await _prepararListo(u);
    }
  }

  static Future<void> _prepararListo(String url) async {
    if (_listos.containsKey(url) || !_preparando.add(url)) return;
    AudioPlayer? p;
    try {
      final ruta = await _rutaEnCache(url);
      if (ruta == null) return;
      p = AudioPlayer();
      await p.setReleaseMode(ReleaseMode.stop);
      await p.setSource(DeviceFileSource(ruta));
      if (_urlsSala.contains(url)) {
        _listos[url] = p;
        p = null;
      }
    } catch (e) {
      debugPrint('No se pudo preparar la pista: $e');
    } finally {
      _preparando.remove(url);
      await p?.dispose();
    }
  }

  /// Suelta los reproductores preparados (al salir de la sala).
  static Future<void> liberarListos() async {
    _urlsSala = const [];
    final todos = _listos.values.toList();
    _listos.clear();
    for (final p in todos) {
      await p.dispose();
    }
  }

  static Future<void> _descargar(String url) async {
    File? parcial;
    try {
      final destino = await _archivoDe(url);
      if (await destino.exists() && await destino.length() > 0) {
        if (_enCache.add(url)) _cambiosCache.value++;
        return;
      }
      parcial = File('${destino.path}.part');
      final cliente = http.Client();
      try {
        final respuesta =
            await cliente.send(http.Request('GET', Uri.parse(url)));
        final largo = respuesta.contentLength;
        if (respuesta.statusCode != 200 ||
            (largo != null && largo > _maxBytesCache)) {
          return;
        }
        await respuesta.stream.pipe(parcial.openWrite());
        await parcial.rename(destino.path);
        parcial = null;
        _enCache.add(url);
        _cambiosCache.value++;
      } finally {
        cliente.close();
      }
    } catch (e) {
      debugPrint('No se pudo guardar la pista en el celular: $e');
    } finally {
      _descargas.remove(url);
      try {
        if (parcial != null && await parcial.exists()) await parcial.delete();
      } catch (_) {}
    }
  }

  static Future<void> _limpiarCache(Set<String> urlsActuales) async {
    try {
      final dir = await _carpetaCache();
      final existentes = <({String nombre, DateTime fecha})>[];
      await for (final e in dir.list()) {
        if (e is File) {
          existentes.add(
              (nombre: e.uri.pathSegments.last, fecha: await e.lastModified()));
        }
      }
      final conservar =
          urlsActuales.map((u) => '${claveCache(u)}.audio').toSet();
      for (final nombre in archivosParaBorrar(existentes, conservar,
          maximo: _maxPistasGuardadas)) {
        try {
          await File('${dir.path}/$nombre').delete();
        } catch (_) {}
      }
    } catch (e) {
      debugPrint('No se pudo limpiar la caché de pistas: $e');
    }
  }

  /// En web la posición se consulta al reproductor JS mientras suena.
  void _empezarSondeo() {
    _sondeo?.cancel();
    _sondeo = Timer.periodic(const Duration(milliseconds: 200), (_) {
      if (_duenoWeb != this) {
        _sondeo?.cancel();
        estado = PlayerState.stopped;
        posicion = Duration.zero;
        notifyListeners();
        return;
      }
      final e = puente.rwEstado();
      posicion = Duration(milliseconds: (e.posicion * 1000).round());
      if (e.termino) {
        _sondeo?.cancel();
        estado = PlayerState.completed;
        posicion = Duration.zero;
        enFadeOut = false;
      }
      notifyListeners();
    });
  }

  /// Corta un fade out en curso fuera de la web (en web lo cancela el propio
  /// reproductor JS al dar play/pausa) y deja el volumen como estaba.
  void _cancelarFadeNativo() {
    _fadeNativo?.cancel();
    _fadeNativo = null;
    if (!_web && enFadeOut) _player!.volumen(volumen);
    enFadeOut = false;
  }

  /// Play/pausa sobre la pista [id]. Si es otra distinta a la actual, corta
  /// la anterior y arranca la nueva desde el principio, con [tempo] (1 =
  /// normal), [semitonos] y [volumen] (0 a 1).
  Future<void> alternar(
    String id,
    String url, {
    double tempo = 1.0,
    int semitonos = 0,
    double volumen = 1.0,
  }) async {
    // Antes de cualquier await: los navegadores de celular solo dejan
    // arrancar audio dentro del toque del usuario.
    if (_web) puente.rwDesbloquear();
    _cancelarFadeNativo();
    enFadeOut = false;
    if (idActual == id && (!_web || _duenoWeb == this)) {
      if (estado == PlayerState.playing) {
        if (_web) {
          puente.rwPausar();
          _sondeo?.cancel();
          estado = PlayerState.paused;
          notifyListeners();
        } else {
          await _player!.pausar();
        }
      } else {
        if (_web) {
          puente.rwReproducir();
          estado = PlayerState.playing;
          _empezarSondeo();
          notifyListeners();
        } else {
          await _player!.reanudar();
        }
      }
      return;
    }
    idActual = id;
    posicion = Duration.zero;
    duracion = Duration.zero;
    this.tempo = tempo;
    this.semitonos = semitonos;
    this.volumen = volumen;
    cargando = true;
    notifyListeners();
    try {
      if (_web) {
        _duenoWeb = this;
        _sondeo?.cancel();
        // Ajustes antes de cargar: rwCargar ya arranca a sonar apenas hay
        // datos (sin esperar a bajar la pista entera).
        puente.rwTempo(this.tempo);
        puente.rwSemitonos(this.semitonos);
        puente.rwVolumen(this.volumen);
        puente.rwRepetir(repetir);
        final segundos = await puente.rwCargar(url);
        // Se pidió otra pista (o la tomó otra pantalla) mientras cargaba.
        if (segundos < 0 || idActual != id || _duenoWeb != this) return;
        duracion = Duration(milliseconds: (segundos * 1000).round());
        estado = PlayerState.playing;
        _empezarSondeo();
      } else if (soportaTono && this.semitonos != 0) {
        // Un tono distinto del original: lo hace just_audio, que abre el
        // archivo al dar play (tarda un poco más que una pista preparada).
        _urlActual = url;
        await _pasarAMotorConTono();
        final d = await _motorTono!.abrir(
          await _rutaEnCache(url),
          url,
          tempo: this.tempo,
          semitonos: this.semitonos,
          volumen: this.volumen,
          repetir: repetir,
        );
        duracion = d ?? duracion;
        guardarSiFalta(url);
      } else {
        await _pasarAMotorNativo();
        final listo = _listos.remove(url);
        final urlAnterior = _urlActual;
        _urlActual = url;
        if (listo != null) {
          // Ya está abierta y preparada: solo falta arrancar. La anterior se
          // corta sin esperarla y se repone en segundo plano.
          final anterior = _player!;
          final nuevo = MotorNativo(listo);
          _player = nuevo;
          _suscribir(nuevo);
          unawaited(() async {
            await anterior.detener();
            await anterior.soltar();
            if (urlAnterior != null) await _prepararListo(urlAnterior);
          }());
          await nuevo.repetir(repetir);
          await nuevo.volumen(this.volumen);
          await nuevo.tempo(this.tempo);
          await nuevo.reanudar();
          duracion = await listo.getDuration() ?? Duration.zero;
        } else {
          final nativo = _player! as MotorNativo;
          await nativo.detener();
          await nativo.repetir(repetir);
          await nativo.volumen(this.volumen);
          // Si la pista ya está en el celular suena de ahí (sin red).
          final local = await _rutaEnCache(url);
          await nativo.reproductor
              .play(local != null ? DeviceFileSource(local) : UrlSource(url));
          await nativo.tempo(this.tempo);
          if (local == null) guardarSiFalta(url);
        }
      }
    } finally {
      cargando = false;
      notifyListeners();
    }
  }

  /// Aplica tono, tempo y volumen a la pista [id] si es la que está cargada
  /// (si no, se toman la próxima vez que se le dé play). Se llama al mover
  /// los controles y cuando llega el cambio de otro integrante de la sala.
  Future<void> aplicarAjustes(
    String id, {
    required double tempo,
    required int semitonos,
    required double volumen,
  }) async {
    if (idActual != id) return;
    if (this.tempo == tempo &&
        this.semitonos == semitonos &&
        this.volumen == volumen) {
      return;
    }
    final cambioTempo = this.tempo != tempo;
    final cambioTono = this.semitonos != semitonos;
    final cambioVolumen = this.volumen != volumen;
    this.tempo = tempo;
    this.semitonos = semitonos;
    this.volumen = volumen;
    // Cada ajuste se aplica solo si cambió: mover el tono no toca el tempo
    // ni el volumen, y viceversa.
    if (_web) {
      if (_duenoWeb == this) {
        if (cambioTempo) puente.rwTempo(tempo);
        if (cambioTono) puente.rwSemitonos(semitonos);
        if (cambioVolumen) puente.rwVolumen(volumen);
      }
    } else if (cambioTono && soportaTono && _player is! MotorConTono) {
      // Es la primera vez que se pide un tono para esta pista: pasa al motor
      // de tono en el mismo punto, y suena o queda en pausa como estaba.
      await _cambiarAMotorConTono();
    } else {
      if (cambioTono && _player is MotorConTono) {
        await _motorTono!.tono(semitonos);
      }
      if (cambioTempo) await _player!.tempo(tempo);
      if (cambioVolumen && !enFadeOut) await _player!.volumen(volumen);
    }
    notifyListeners();
  }

  /// Pasa a sonar con [MotorConTono] (si no lo estaba): corta el motor nativo
  /// y deja listo el de tono.
  Future<void> _pasarAMotorConTono() async {
    if (_player is MotorConTono) return;
    final nativo = _player;
    await nativo?.detener();
    if (nativo is MotorNativo) _motorNativoGuardado = nativo;
    final tono = _motorTono ??= MotorConTono();
    _player = tono;
    _suscribir(tono);
  }

  /// Vuelve al motor nativo (si sonaba el de tono) para una pista nueva sin
  /// tono.
  Future<void> _pasarAMotorNativo() async {
    if (_player is! MotorConTono) return;
    await _player!.detener();
    final nativo = _motorNativoGuardado ?? MotorNativo(AudioPlayer());
    _motorNativoGuardado = null;
    _player = nativo;
    _suscribir(nativo);
  }

  /// La pista actual ya estaba sonando (o en pausa) con el motor nativo y se
  /// pidió un tono: sigue en la misma posición con el motor de tono.
  Future<void> _cambiarAMotorConTono() async {
    final url = _urlActual;
    if (url == null) return;
    final desde = posicion;
    final sonaba = estado == PlayerState.playing;
    _cancelarFadeNativo();
    await _pasarAMotorConTono();
    cargando = true;
    notifyListeners();
    try {
      await _motorTono!.abrir(
        await _rutaEnCache(url),
        url,
        tempo: tempo,
        semitonos: semitonos,
        volumen: volumen,
        repetir: repetir,
        desde: desde,
        reproducir: sonaba,
      );
    } finally {
      cargando = false;
    }
  }

  /// Baja el volumen hasta silencio en [duracionFadeOut] y frena, para
  /// terminar una pista en vivo sin cortarla en seco.
  Future<void> fadeOut() async {
    if (estado != PlayerState.playing || enFadeOut) return;
    enFadeOut = true;
    notifyListeners();
    if (_web) {
      if (_duenoWeb == this) {
        puente.rwFadeOut(duracionFadeOut.inMilliseconds / 1000);
      }
      return;
    }
    const pasos = 40;
    var paso = 0;
    _fadeNativo = Timer.periodic(duracionFadeOut ~/ pasos, (t) async {
      paso++;
      await _player!.volumen(volumen * (1 - paso / pasos));
      if (paso >= pasos) {
        t.cancel();
        _fadeNativo = null;
        await _player!.detener();
        await _player!.volumen(volumen);
        enFadeOut = false;
        posicion = Duration.zero;
        notifyListeners();
      }
    });
  }

  Future<void> detener() async {
    _cancelarFadeNativo();
    if (_web) {
      if (_duenoWeb == this) puente.rwDetener();
      _sondeo?.cancel();
      estado = PlayerState.stopped;
    } else {
      await _player!.detener();
    }
    posicion = Duration.zero;
    notifyListeners();
  }

  Future<void> irA(Duration destino) async {
    if (_web) {
      if (_duenoWeb == this) puente.rwIrA(destino.inMilliseconds / 1000);
      posicion = destino;
      notifyListeners();
    } else {
      await _player!.irA(destino);
    }
  }

  Future<void> alternarRepetir() async {
    repetir = !repetir;
    if (_web) {
      if (_duenoWeb == this) puente.rwRepetir(repetir);
    } else {
      await _player!.repetir(repetir);
    }
    notifyListeners();
  }

  static String formatear(Duration d) {
    final minutos = d.inMinutes;
    final segundos = d.inSeconds % 60;
    return '$minutos:${segundos.toString().padLeft(2, '0')}';
  }

  @override
  void dispose() {
    _cambiosCache.removeListener(notifyListeners);
    _sondeo?.cancel();
    _fadeNativo?.cancel();
    if (_web && _duenoWeb == this) {
      puente.rwDetener();
      _duenoWeb = null;
    }
    for (final s in _subs) {
      s.cancel();
    }
    for (final motor in {_player, _motorTono, _motorNativoGuardado}) {
      motor?.soltar();
    }
    super.dispose();
  }
}

/// Fila de una secuencia con play/pausa y, si es la que está sonando, barra
/// de progreso con tiempo. La usan la pestaña de la sala y "Mis secuencias".
class FilaSecuencia extends StatelessWidget {
  final ReproductorSecuencias reproductor;
  final String id;
  final String titulo;
  final String audioUrl;
  final String? subtitulo;
  final Widget? acciones;

  /// Con qué tempo (1 = normal), tono y volumen (0 a 1) arranca la pista al
  /// darle play.
  final double tempo;
  final int semitonos;
  final double volumen;

  const FilaSecuencia({
    super.key,
    required this.reproductor,
    required this.id,
    required this.titulo,
    required this.audioUrl,
    this.subtitulo,
    this.acciones,
    this.tempo = 1.0,
    this.semitonos = 0,
    this.volumen = 1.0,
  });

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: reproductor,
      builder: (context, _) {
        final esActual = reproductor.idActual == id;
        final sonando = reproductor.estaSonando(id);
        final maxMs = reproductor.duracion.inMilliseconds.toDouble();
        final posMs = reproductor.posicion.inMilliseconds
            .toDouble()
            .clamp(0.0, maxMs > 0 ? maxMs : 0.0);
        return Container(
          color: esActual ? context.acento.withValues(alpha: 0.08) : null,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ListTile(
                leading: IconButton.filledTonal(
                  iconSize: 32,
                  icon: (esActual && reproductor.cargando)
                      ? const SizedBox(
                          width: 24,
                          height: 24,
                          child: CircularProgressIndicator(strokeWidth: 2))
                      : Icon(sonando ? Icons.pause : Icons.play_arrow),
                  tooltip:
                      sonando ? context.l10n.pausar : context.l10n.reproducir,
                  onPressed: audioUrl.isEmpty
                      ? null
                      : () => reproductor
                              .alternar(id, audioUrl,
                                  tempo: tempo,
                                  semitonos: semitonos,
                                  volumen: volumen)
                              .catchError((e) {
                            if (context.mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                    content: Text(
                                        context.l10n.noSePudoReproducir(e)),
                                    backgroundColor: Colors.redAccent),
                              );
                            }
                          }),
                ),
                title: Text(titulo,
                    style: const TextStyle(fontWeight: FontWeight.w600)),
                subtitle: subtitulo == null
                    ? null
                    : Text(subtitulo!, style: const TextStyle(fontSize: 12)),
                trailing: acciones,
              ),
              if (esActual &&
                  maxMs > 0 &&
                  reproductor.estado != PlayerState.stopped &&
                  reproductor.estado != PlayerState.completed)
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
                  child: Row(
                    children: [
                      Text(
                          ReproductorSecuencias.formatear(reproductor.posicion),
                          style: const TextStyle(fontSize: 12)),
                      Expanded(
                        child: Slider(
                          value: posMs,
                          max: maxMs,
                          onChanged: (v) => reproductor
                              .irA(Duration(milliseconds: v.round())),
                        ),
                      ),
                      Text(
                          ReproductorSecuencias.formatear(reproductor.duracion),
                          style: const TextStyle(fontSize: 12)),
                      IconButton(
                        icon: Icon(Icons.trending_down,
                            color:
                                reproductor.enFadeOut ? context.acento : null),
                        tooltip: reproductor.enFadeOut
                            ? context.l10n.bajandoElVolumen
                            : context.l10n.fadeOutS(ReproductorSecuencias
                                .duracionFadeOut.inSeconds),
                        onPressed: sonando && !reproductor.enFadeOut
                            ? reproductor.fadeOut
                            : null,
                      ),
                      IconButton(
                        icon: const Icon(Icons.stop),
                        tooltip: context.l10n.detener,
                        onPressed: reproductor.detener,
                      ),
                    ],
                  ),
                ),
            ],
          ),
        );
      },
    );
  }
}

// --- MENSAJES DE LA CONSOLA A LA SALA ---

/// Una persona en la sala (con o sin cuenta), para elegir a quién escribirle.
class PresenteEnSala {
  final String uid;
  final String nombre;
  final String rol;
  const PresenteEnSala(this.uid, this.nombre, this.rol);
}

/// El sonidista puede escribirle a todos los de la sala o a uno. Cada persona
/// anota su presencia al entrar (colección `presentes`, ver firestore.rules) y
/// los mensajes viajan en `mensajes`: "para" es 'todos' o el nombre de la persona.
class MensajesSalaService {
  static const String paraTodos = 'todos';

  static DocumentReference<Map<String, dynamic>> _sala(String codigo) =>
      FirebaseFirestore.instance.collection('salas').doc(codigo);

  /// La llave del nombre en la sala: en minúsculas y sin "/" (no entra en un id).
  static String claveDeNombre(String nombre) =>
      nombre.trim().toLowerCase().replaceAll('/', '-');

  /// Anota (o refresca) que esta persona está en la sala con ese nombre. Como el
  /// documento se llama como el nombre, si otra persona ya lo tiene las reglas lo
  /// rechazan: devuelve false. Sin red u otros fallos devuelve true (no se
  /// bloquea el ingreso por eso).
  static Future<bool> reservarNombre(
      String codigo, String nombre, String rol) async {
    final n = nombre.trim();
    final uid = AuthService.currentUser?.uid;
    if (uid == null || n.isEmpty) return true;
    final clave = claveDeNombre(n);
    if (clave.isEmpty || clave.length > 80) return true;
    try {
      await _sala(codigo).collection('presentes').doc(clave).set({
        'nombre': n,
        'rol': rol,
        'uid': uid,
        'clave': clave,
        'ultimaConexion': FieldValue.serverTimestamp(),
      });
      return true;
    } on FirebaseException catch (e) {
      if (e.code == 'permission-denied') return false;
      debugPrint('No se pudo anotar la presencia en la sala: $e');
      return true;
    } catch (e) {
      debugPrint('No se pudo anotar la presencia en la sala: $e');
      return true;
    }
  }

  /// Al salir de la sala se libera el nombre para que otro lo pueda usar.
  static Future<void> liberarNombre(String codigo, String nombre) async {
    try {
      await _sala(codigo)
          .collection('presentes')
          .doc(claveDeNombre(nombre))
          .delete();
    } catch (_) {}
  }

  /// Quienes pasaron por la sala, sin repetir nombres y ordenados.
  static Stream<List<PresenteEnSala>> presentes(String codigo) =>
      _sala(codigo).collection('presentes').snapshots().map((s) {
        final porNombre = <String, PresenteEnSala>{};
        for (final d in s.docs) {
          final n = (d.data()['nombre'] as String? ?? '').trim();
          if (n.isEmpty) continue;
          porNombre[n.toLowerCase()] =
              PresenteEnSala(d.id, n, d.data()['rol'] as String? ?? '');
        }
        final lista = porNombre.values.toList()
          ..sort((a, b) =>
              a.nombre.toLowerCase().compareTo(b.nombre.toLowerCase()));
        return lista;
      });

  static Future<void> enviar(String codigo, String texto, String para) async {
    final t = texto.trim();
    if (t.isEmpty) return;
    await _sala(codigo).collection('mensajes').add({
      'texto': t.length > 300 ? t.substring(0, 300) : t,
      'para': para,
      'createdAt': FieldValue.serverTimestamp(),
    });
  }

  /// ¿Este mensaje es para la persona de nombre [miNombre]?
  static bool esParaMi(String para, String miNombre) =>
      para == paraTodos ||
      para.trim().toLowerCase() == miNombre.trim().toLowerCase();
}

// --- SERVICIO DE BASE DE DATOS ---

class FirestoreService {
  static CollectionReference<Map<String, dynamic>> _pedidosRef(String codigo) {
    return FirebaseFirestore.instance
        .collection('salas')
        .doc(codigo)
        .collection('pedidos');
  }

  static Future<void> enviarPedido({
    required String codigo,
    required String nombre,
    required String rol,
    required String pedido,
    bool urgente = false,
  }) async {
    await _pedidosRef(codigo).add({
      'sala_id': codigo, // Ajustado para coincidir con tu índice de Firebase

      'nombre': nombre,

      'rol': rol,

      'pedido': pedido,

      'atendido': false,

      'urgente': urgente,

      'respuesta': '', // Campo nuevo inicializado vacío

      'createdAt':
          FieldValue.serverTimestamp(), // Cambiado 'creadoEn' por 'createdAt'
    });
    EstadisticasService.evento('pedido_enviado');
  }

  static Future<void> responderPedido(
      String codigoSala, String pedidoId, String textoRespuesta) async {
    try {
      await _pedidosRef(codigoSala).doc(pedidoId).update({
        'respuesta': textoRespuesta,
      });
    } catch (e) {
      debugPrint("Error al responder pedido: $e");
    }
  }

  static Future<void> eliminarPedidoIndividual(
      String codigoSala, String pedidoId) async {
    try {
      await _pedidosRef(codigoSala).doc(pedidoId).delete();
    } catch (e) {
      debugPrint("Error al eliminar pedido: $e");
    }
  }

  static Future<void> borrarTodo(String codigo) async {
    final snapshots = await _pedidosRef(codigo).get();

    final batch = FirebaseFirestore.instance.batch();

    for (var doc in snapshots.docs) {
      batch.delete(doc.reference);
    }

    await batch.commit();
  }
}

// --- APLICACIÓN PRINCIPAL ---

class SoundCheckProApp extends StatefulWidget {
  const SoundCheckProApp({super.key});

  @override
  State<SoundCheckProApp> createState() => _SoundCheckProAppState();

  // ignore: library_private_types_in_public_api
  static _SoundCheckProAppState of(BuildContext context) =>
      context.findAncestorStateOfType<_SoundCheckProAppState>()!;
}

class _SoundCheckProAppState extends State<SoundCheckProApp> {
  /// Oscuro por defecto (la paleta por defecto, Escenario, es oscura). El
  /// modo elegido se guarda en 'modo_oscuro' y NO cambia al cambiar de
  /// paleta: solo cambia si el usuario toca el botón claro/oscuro.
  ThemeMode _themeMode = ThemeMode.dark;

  AppPalette _paleta = AppPalette.porDefecto;

  /// Idioma elegido a mano. null = automático: el del dispositivo (ver
  /// IdiomasApp.resolver). Se guarda en 'idioma_app'.
  Locale? _idioma;

  @override
  void initState() {
    super.initState();

    _cargarPaletaGuardada();

    _cargarIdiomaGuardado();
  }

  Future<void> _cargarIdiomaGuardado() async {
    final prefs = await SharedPreferences.getInstance();
    final codigo = prefs.getString('idioma_app');
    final elegido = IdiomasApp.todos
        .where((i) => i.$1.languageCode == codigo)
        .map((i) => i.$1)
        .firstOrNull;
    if (elegido != null && mounted) setState(() => _idioma = elegido);
  }

  /// Cambia el idioma de toda la app al instante. null = automático.
  Future<void> setIdioma(Locale? idioma) async {
    setState(() => _idioma = idioma);
    final prefs = await SharedPreferences.getInstance();
    if (idioma == null) {
      await prefs.remove('idioma_app');
    } else {
      await prefs.setString('idioma_app', idioma.languageCode);
    }
  }

  /// null si el idioma es automático.
  Locale? get idiomaElegido => _idioma;

  Future<void> _cargarPaletaGuardada() async {
    final prefs = await SharedPreferences.getInstance();

    final clave = prefs.getString('paleta_app');

    final oscuro = prefs.getBool('modo_oscuro');

    if (mounted) {
      setState(() {
        if (clave != null) _paleta = AppPalette.porClave(clave);

        if (oscuro != null) {
          _themeMode = oscuro ? ThemeMode.dark : ThemeMode.light;
        }
      });
    }
  }

  Future<void> toggleTheme() async {
    final nuevo =
        _themeMode == ThemeMode.light ? ThemeMode.dark : ThemeMode.light;

    setState(() => _themeMode = nuevo);

    final prefs = await SharedPreferences.getInstance();

    await prefs.setBool('modo_oscuro', nuevo == ThemeMode.dark);
  }

  Future<void> setPaleta(AppPalette paleta) async {
    setState(() => _paleta = paleta);

    final prefs = await SharedPreferences.getInstance();

    await prefs.setString('paleta_app', paleta.key);
  }

  AppPalette get paletaActual => _paleta;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      navigatorKey: navegadorGlobal,
      debugShowCheckedModeBanner: false,

      title: 'Sound Check Pro',

      theme: construirTema(_paleta, Brightness.light),

      darkTheme: construirTema(_paleta, Brightness.dark),

      themeMode: _themeMode,

      // Idiomas: los textos salen de lib/l10n/*.arb. Con _idioma == null se
      // sigue el del dispositivo y, si no es uno de los de la app, inglés.
      localizationsDelegates: const [
        AppLocalizations.delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      supportedLocales: AppLocalizations.supportedLocales,
      locale: _idioma,
      localeListResolutionCallback: IdiomasApp.resolver,
      onGenerateTitle: (context) => context.l10n.nombreApp,
      builder: (context, child) {
        L10n.t = AppLocalizations.of(context);
        return EscuchaCompartidos(
            child: CapasGlobales(
                child: ColoredBox(
                    color: Theme.of(context).scaffoldBackgroundColor,
                    child: Align(
                      alignment: Alignment.topCenter,
                      child: ValueListenableBuilder<double>(
                        valueListenable: AnchoContenido.maximo,
                        child: child ?? const SizedBox.shrink(),
                        builder: (context, maximo, hijo) => ConstrainedBox(
                          constraints: BoxConstraints(maxWidth: maximo),
                          child: hijo,
                        ),
                      ),
                    ))));
      },

      home: const SplashScreen(),
    );
  }
}

// --- PANTALLA DE CARGA Y REDIRECCIÓN INICIAL ---

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {
  @override
  void initState() {
    super.initState();

    _evaluarRutaInicial();
  }

  Future<void> _evaluarRutaInicial() async {
    final invitacion = codigoDeInvitacionDesdeUri(Uri.base);
    if (invitacion != null) await InvitacionPendiente.guardar(invitacion);
    // Quien estaba como invitado (versiones anteriores) tiene que registrarse.
    await AuthService.descartarInvitado();
    if (!mounted) return;
    // Sin el correo verificado no se entra a la app (ni a una sala guardada).
    if (await AuthService.faltaVerificarCorreo()) {
      if (!mounted) return;
      AuthService.salaPendiente ??= codigoDeSalaDesdeUri(Uri.base);
      Navigator.pushReplacement(context,
          MaterialPageRoute(builder: (_) => const VerificarCorreoScreen()));
      return;
    }
    if (!mounted) return;
    try {
      final prefs = await SharedPreferences.getInstance();

      final tipoLogin = prefs.getString('tipo_login');

      final salaId = prefs.getString('sala_id');

      if (!mounted) return;

      if (salaId != null && tipoLogin != null && salaId.isNotEmpty) {
        if (!AuthService.esUsuarioRegistrado) {
          // Sala guardada de cuando era invitado: ya no se puede retomar.
          await borrarSesionDeSala();
          throw StateError('sin cuenta');
        }

        if (!mounted) return;

        // La invitación pendiente se abre encima de la sala que se retoma.
        WidgetsBinding.instance
            .addPostFrameCallback((_) => InvitacionPendiente.abrirSiHay());

        if (tipoLogin == 'sonidista') {
          Navigator.pushReplacement(
            context,
            MaterialPageRoute(
                builder: (_) => SonidistaPage(codigoSala: salaId)),
          );

          return;
        } else {
          final nombre = prefs.getString('nombre') ?? 'Músico';

          final rolStr = prefs.getString('rol') ?? 'Músico';

          Navigator.pushReplacement(
            context,
            MaterialPageRoute(
              builder: (_) => RequestScreen(
                userName: nombre,
                rol: rolStr,
                codigoSala: salaId,
              ),
            ),
          );

          return;
        }
      }
    } catch (e) {
      debugPrint("Error leyendo sesión guardada: $e");
    }

    // Firebase restaura la sesión guardada con un retraso (más largo en
    // celulares lentos): sin esperar, una cuenta ya iniciada caía en la
    // pantalla de bienvenida y parecía que la app había cerrado la sesión.
    await AuthService.esperarSesionRestaurada();
    if (!mounted) return;

    final destino = AuthService.esUsuarioRegistrado
        ? const IngressMenuScreen()
        : const BienvenidaScreen();

    Navigator.pushReplacement(
      context,
      MaterialPageRoute(builder: (_) => destino),
    );
    // Enlace del tipo .../?sala=ABCD2345: lleva directo a "Unirme a sala" con el
    // código cargado. Sin cuenta, se anota la sala y se la pide en la bienvenida:
    // al iniciar sesión o registrarse se sigue hacia esa sala.
    final codigoEnlace = codigoDeSalaDesdeUri(Uri.base);
    if (codigoEnlace != null && mounted) {
      if (AuthService.esUsuarioRegistrado) {
        Navigator.push(
            context,
            MaterialPageRoute(
                builder: (_) => UnirmeSalaScreen(codigoInicial: codigoEnlace)));
      } else {
        AuthService.salaPendiente = codigoEnlace;
      }
    }
    InvitacionPendiente.abrirSiHay(pantallaNueva: true);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(
        child: CircularProgressIndicator(color: context.acento),
      ),
    );
  }
}

// --- PANTALLA DE PRESENTACIÓN (BIENVENIDA) ---

/// Primera pantalla para quien no tiene sesión: logo, tres accesos y las
/// funciones principales. Siempre oscura, con colores propios (no sigue la
/// paleta elegida ni el modo claro/oscuro: es la identidad de la marca).
///
/// El fondo es la foto assets/images/fondo_bienvenida.jpg (micrófono,
/// consola, guitarra; sin textos ni botones). Si el archivo no está, se
/// dibuja un fondo oscuro con luces de escenario.
class BienvenidaScreen extends StatelessWidget {
  const BienvenidaScreen({super.key});

  static const _celeste = Color(0xFF22D3EE);
  static const _violeta = Color(0xFFA855F7);
  static const _fondo = Color(0xFF07060F);

  @override
  Widget build(BuildContext context) {
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Scaffold(
        backgroundColor: _fondo,
        body: Stack(
          fit: StackFit.expand,
          children: [
            Image.asset(
              'assets/images/fondo_bienvenida.jpg',
              fit: BoxFit.cover,
              alignment: Alignment.center,
              errorBuilder: (_, __, ___) => const _FondoEscenario(),
            ),
            // Oscurece apenas arriba y abajo (el centro de la foto ya es
            // oscuro y liso) para que se lean los textos y la tarjeta.
            const DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    Color(0x33000000),
                    Color(0x00000000),
                    Color(0x00000000),
                    Color(0x99000000)
                  ],
                  stops: [0, 0.25, 0.7, 1],
                ),
              ),
            ),
            SafeArea(
              child: LayoutBuilder(
                builder: (context, constraints) => SingleChildScrollView(
                  child: ConstrainedBox(
                    constraints:
                        BoxConstraints(minHeight: constraints.maxHeight),
                    child: Center(
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 440),
                        child: Padding(
                          padding: const EdgeInsets.fromLTRB(24, 8, 24, 24),
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: [
                                  IconButton(
                                    icon: const Icon(Icons.wb_sunny_outlined,
                                        color: Colors.white),
                                    tooltip: context.l10n.modoClaroOscuroParaEl,
                                    onPressed: () =>
                                        SoundCheckProApp.of(context)
                                            .toggleTheme(),
                                  ),
                                  const MenuHamburguesa(
                                      colorIcono: Colors.white),
                                ],
                              ),
                              const SizedBox(height: 8),
                              const _LogoOnda(),
                              const SizedBox(height: 20),
                              const Text(
                                'SOUND',
                                style: TextStyle(
                                  fontSize: 44,
                                  height: 1.0,
                                  fontWeight: FontWeight.w900,
                                  color: Colors.white,
                                  letterSpacing: 1,
                                  shadows: [
                                    Shadow(
                                        color: Color(0x8022D3EE),
                                        blurRadius: 18)
                                  ],
                                ),
                              ),
                              const Text.rich(
                                TextSpan(
                                  children: [
                                    TextSpan(
                                        text: 'CHECK ',
                                        style: TextStyle(color: Colors.white)),
                                    TextSpan(
                                        text: 'PRO',
                                        style: TextStyle(color: _celeste)),
                                  ],
                                ),
                                style: TextStyle(
                                  fontSize: 44,
                                  height: 1.05,
                                  fontWeight: FontWeight.w900,
                                  letterSpacing: 1,
                                  shadows: [
                                    Shadow(
                                        color: Color(0x8022D3EE),
                                        blurRadius: 18)
                                  ],
                                ),
                              ),
                              const SizedBox(height: 18),
                              Text(
                                context.l10n.comunicacionEnVivoEntreMusicos,
                                textAlign: TextAlign.center,
                                style: const TextStyle(
                                    fontSize: 17,
                                    height: 1.35,
                                    color: Colors.white),
                              ),
                              const SizedBox(height: 32),
                              if (AuthService.salaPendiente != null) ...[
                                Container(
                                  padding: const EdgeInsets.all(12),
                                  decoration: BoxDecoration(
                                    color: const Color(0x3322D3EE),
                                    borderRadius: BorderRadius.circular(12),
                                    border: Border.all(
                                        color: const Color(0xFF22D3EE)),
                                  ),
                                  child: Text(
                                    context.l10n.entrarSalaNecesitaCuenta(
                                        AuthService.salaPendiente!),
                                    textAlign: TextAlign.center,
                                    style: const TextStyle(
                                        fontSize: 15, color: Colors.white),
                                  ),
                                ),
                                const SizedBox(height: 14),
                              ],
                              _BotonBienvenida(
                                texto: context.l10n.iniciarSesion,
                                icono: Icons.monitor_heart_outlined,
                                estilo: _EstiloBoton.principal,
                                onPressed: () => Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                      builder: (_) => const AuthScreen()),
                                ),
                              ),
                              const SizedBox(height: 14),
                              _BotonBienvenida(
                                texto: context.l10n.crearCuenta,
                                icono: Icons.person_outline,
                                estilo: _EstiloBoton.celeste,
                                onPressed: () => Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                      builder: (_) => const AuthScreen(
                                          modoRegistroInicial: true)),
                                ),
                              ),
                              const SizedBox(height: 26),
                              const _FuncionesDestacadas(),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Fondo de respaldo: oscuro con luces de escenario violeta y celeste.
class _FondoEscenario extends StatelessWidget {
  const _FondoEscenario();

  @override
  Widget build(BuildContext context) {
    Widget luz(Alignment alineacion, Color color, double radio) => Align(
          alignment: alineacion,
          child: Container(
            width: radio * 2,
            height: radio * 2,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: RadialGradient(colors: [
                color.withValues(alpha: 0.55),
                color.withValues(alpha: 0)
              ]),
            ),
          ),
        );
    return Stack(
      fit: StackFit.expand,
      children: [
        const DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [Color(0xFF14102B), Color(0xFF0A0818), Color(0xFF05040C)],
            ),
          ),
        ),
        luz(const Alignment(-0.9, -0.95), BienvenidaScreen._violeta, 150),
        luz(const Alignment(-0.45, -0.8), BienvenidaScreen._celeste, 110),
        luz(const Alignment(0.55, -0.9), BienvenidaScreen._celeste, 130),
        luz(const Alignment(1.0, -0.55), BienvenidaScreen._violeta, 120),
        luz(const Alignment(-1.0, 0.25), BienvenidaScreen._celeste, 140),
        luz(const Alignment(1.0, 0.35), BienvenidaScreen._violeta, 150),
      ],
    );
  }
}

/// Logo: barras verticales de onda de sonido con degradé celeste → violeta.
class _LogoOnda extends StatelessWidget {
  const _LogoOnda();

  @override
  Widget build(BuildContext context) {
    return const SizedBox(
      width: 190,
      height: 120,
      child: CustomPaint(painter: _PintorOnda()),
    );
  }
}

class _PintorOnda extends CustomPainter {
  const _PintorOnda();

  // Alto de cada barra (0 a 1), de izquierda a derecha, como en el diseño.
  static const _alturas = [0.28, 0.55, 0.78, 1.0, 0.78, 0.55, 0.28];

  @override
  void paint(Canvas canvas, Size size) {
    final ancho = size.width / (_alturas.length * 2 - 1);
    final degrade = const LinearGradient(
      begin: Alignment.topCenter,
      end: Alignment.bottomCenter,
      colors: [
        BienvenidaScreen._celeste,
        Color(0xFF6366F1),
        BienvenidaScreen._violeta
      ],
    ).createShader(Offset.zero & size);
    final pincel = Paint()..shader = degrade;
    final brillo = Paint()
      ..shader = degrade
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 8);
    for (var i = 0; i < _alturas.length; i++) {
      final alto = size.height * _alturas[i];
      final rect = RRect.fromRectAndRadius(
        Rect.fromLTWH(i * ancho * 2, (size.height - alto) / 2, ancho, alto),
        Radius.circular(ancho / 2),
      );
      canvas.drawRRect(rect, brillo);
      canvas.drawRRect(rect, pincel);
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

enum _EstiloBoton { principal, celeste, violeta }

class _BotonBienvenida extends StatelessWidget {
  final String texto;
  final IconData icono;
  final _EstiloBoton estilo;
  final VoidCallback onPressed;

  const _BotonBienvenida({
    required this.texto,
    required this.icono,
    required this.estilo,
    required this.onPressed,
  });

  @override
  Widget build(BuildContext context) {
    final principal = estilo == _EstiloBoton.principal;
    final color = estilo == _EstiloBoton.violeta
        ? BienvenidaScreen._violeta
        : BienvenidaScreen._celeste;
    return Semantics(
      button: true,
      label: texto,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: onPressed,
          child: Ink(
            height: 62,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(16),
              color: principal ? null : const Color(0xCC07060F),
              gradient: principal
                  ? const LinearGradient(
                      colors: [Color(0xFF22D3EE), Color(0xFF06B6D4)])
                  : null,
              border: Border.all(
                  color: principal
                      ? const Color(0xFFA5F3FC)
                      : color.withValues(alpha: 0.7),
                  width: 1.3),
              boxShadow: [
                BoxShadow(
                    color: color.withValues(alpha: principal ? 0.55 : 0.25),
                    blurRadius: principal ? 22 : 14)
              ],
            ),
            padding: const EdgeInsets.symmetric(horizontal: 14),
            child: Row(
              children: [
                Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: principal ? null : const Color(0x33FFFFFF),
                    border: principal
                        ? Border.all(color: Colors.white, width: 1.5)
                        : null,
                  ),
                  child: Icon(icono,
                      color: principal ? Colors.white : color, size: 24),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Text(
                    texto,
                    style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w600,
                        color: Colors.white),
                  ),
                ),
                const Icon(Icons.chevron_right, color: Colors.white, size: 28),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Tarjeta con las cuatro funciones principales de la app.
class _FuncionesDestacadas extends StatelessWidget {
  const _FuncionesDestacadas();

  @override
  Widget build(BuildContext context) {
    final items = [
      (
        Icons.bolt,
        BienvenidaScreen._celeste,
        context.l10n.tiempoReal,
        context.l10n.sincronizacionInstantanea
      ),
      (
        Icons.notifications_none,
        BienvenidaScreen._violeta,
        context.l10n.urgente,
        context.l10n.alertasVisualesYSonoras
      ),
      (
        Icons.groups_outlined,
        BienvenidaScreen._celeste,
        context.l10n.multiSala,
        context.l10n.manejaVariasBandasYShows
      ),
      (
        Icons.music_note_outlined,
        BienvenidaScreen._violeta,
        context.l10n.setlistEnVivo,
        context.l10n.listaDeTemasCompartida
      ),
    ];
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 6),
      decoration: BoxDecoration(
        color: const Color(0xB307060F),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: const Color(0x3322D3EE)),
      ),
      child: IntrinsicHeight(
        child: Row(
          children: [
            for (var i = 0; i < items.length; i++) ...[
              if (i > 0)
                VerticalDivider(
                    color: Colors.white.withValues(alpha: 0.12),
                    width: 1,
                    thickness: 1),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 3),
                  child: Column(
                    children: [
                      Icon(items[i].$1, color: items[i].$2, size: 34),
                      const SizedBox(height: 8),
                      Text(
                        items[i].$3,
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            color: Colors.white),
                      ),
                      const SizedBox(height: 4),
                      // Se achica si no entra, en vez de partir una palabra
                      // ("Sincronizació/n") en pantallas angostas.
                      FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text(
                          items[i].$4,
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                              fontSize: 12,
                              height: 1.3,
                              color: Color(0xCCFFFFFF)),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

// --- PANTALLA DE LOGIN / REGISTRO ---

class AuthScreen extends StatefulWidget {
  /// Abre el formulario ya en modo "Crear cuenta" (botón de la pantalla de
  /// presentación).
  final bool modoRegistroInicial;

  const AuthScreen({super.key, this.modoRegistroInicial = false});

  @override
  State<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends State<AuthScreen> {
  @override
  void initState() {
    super.initState();
    _modoRegistro = widget.modoRegistroInicial;
  }

  final _formKey = GlobalKey<FormState>();

  final _nombreController = TextEditingController();

  final _rolController = TextEditingController();

  final _emailController = TextEditingController();

  final _passwordController = TextEditingController();

  bool _modoRegistro = false;

  bool _procesando = false;

  Future<void> _irAIngreso() async {
    if (!mounted) return;
    final nav = Navigator.of(context);
    if (await AuthService.faltaVerificarCorreo()) {
      nav.pushAndRemoveUntil(
        MaterialPageRoute(builder: (_) => const VerificarCorreoScreen()),
        (route) => false,
      );
      return;
    }
    irAlInicioConCuenta(nav);
  }

  void _mostrarError(Object error) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
          content: Text(AuthService.mensajeError(error)),
          backgroundColor: Colors.redAccent),
    );
  }

  Future<void> _enviarFormulario() async {
    if (_procesando) return;

    if (_modoRegistro && !(_formKey.currentState?.validate() ?? false)) return;

    if (!_modoRegistro &&
        (_emailController.text.trim().isEmpty ||
            _passwordController.text.isEmpty)) {
      _mostrarError(Exception(context.l10n.completaEmailYContrasena));

      return;
    }

    setState(() => _procesando = true);

    try {
      if (_modoRegistro) {
        final credential = await AuthService.registerWithEmail(
          _emailController.text,
          _passwordController.text,
        );

        final uid = credential.user?.uid;

        if (uid != null) {
          await UsuarioService.guardarPerfil(
            uid: uid,
            nombre: _nombreController.text.trim(),
            rol: _rolController.text.trim(),
            email: credential.user?.email,
          );

          await FrasesService.copiarFrasesBaseParaUsuario(uid);

          // Sin el correo verificado no se ven los cronogramas donde te
          // agregaron: se manda el aviso de verificación desde el registro.
          unawaited(AuthService.enviarVerificacionDeCorreo());
        }
      } else {
        await AuthService.signInWithEmail(
            _emailController.text, _passwordController.text);
      }

      await _irAIngreso();
    } catch (e) {
      if (mounted) _mostrarError(e);
    } finally {
      if (mounted) setState(() => _procesando = false);
    }
  }

  Future<void> _continuarConGoogle() async {
    if (_procesando) return;

    setState(() => _procesando = true);

    try {
      await entrarConGoogle(context);

      await _irAIngreso();
    } catch (e) {
      if (mounted) _mostrarError(e);
    } finally {
      if (mounted) setState(() => _procesando = false);
    }
  }

  Future<void> _olvideMiContrasena() async {
    final controller = TextEditingController(text: _emailController.text);

    final email = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        scrollable: true,
        title: Text(context.l10n.recuperarContrasena),
        content: TextField(
          controller: controller,
          keyboardType: TextInputType.emailAddress,
          decoration: InputDecoration(
              labelText: context.l10n.tuEmail,
              border: const OutlineInputBorder()),
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context),
              child: Text(context.l10n.cancelar)),
          TextButton(
            onPressed: () => Navigator.pop(context, controller.text.trim()),
            child: Text(context.l10n.enviarEmail),
          ),
        ],
      ),
    );

    if (email == null || email.isEmpty) return;

    try {
      await AuthService.sendPasswordResetEmail(email);

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(context.l10n.teEnviamosUnEmailPara)),
      );
    } catch (e) {
      _mostrarError(e);
    }
  }

  @override
  void dispose() {
    _nombreController.dispose();

    _rolController.dispose();

    _emailController.dispose();

    _passwordController.dispose();

    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: const AppBarAtras(title: Text('Sound Check Pro')),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: rellenoFormulario(context),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const LogoApp(tamano: 72),
                const SizedBox(height: 16),
                Text(
                  _modoRegistro
                      ? context.l10n.crearCuenta
                      : context.l10n.iniciarSesion,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                      fontSize: 22, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 16),
                if (AuthService.salaPendiente != null) ...[
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: const Color(0x3322D3EE),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: const Color(0xFF22D3EE)),
                    ),
                    child: Text(
                      context.l10n
                          .entrarSalaNecesitaCuenta(AuthService.salaPendiente!),
                      textAlign: TextAlign.center,
                      style: const TextStyle(fontSize: 15),
                    ),
                  ),
                  const SizedBox(height: 16),
                ],
                FilledButton.icon(
                  onPressed: _procesando ? null : _continuarConGoogle,
                  icon: const Icon(Icons.g_mobiledata, size: 28),
                  label: Text(context.l10n.continuarConGoogle),
                  style:
                      FilledButton.styleFrom(padding: const EdgeInsets.all(16)),
                ),
                const SizedBox(height: 16),
                Row(children: [
                  const Expanded(child: Divider()),
                  Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 8),
                      child: Text(context.l10n.oConTuCorreo)),
                  const Expanded(child: Divider())
                ]),
                const SizedBox(height: 16),
                if (_modoRegistro) ...[
                  TextFormField(
                    controller: _nombreController,
                    decoration: InputDecoration(
                        labelText: context.l10n.tuNombre,
                        border: const OutlineInputBorder()),
                    validator: (v) => (v == null || v.trim().isEmpty)
                        ? context.l10n.requerido
                        : null,
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: _rolController,
                    decoration: InputDecoration(
                      labelText: context.l10n.tuRolEjSonidistaGuitarrista2,
                      border: const OutlineInputBorder(),
                    ),
                    validator: (v) => (v == null || v.trim().isEmpty)
                        ? context.l10n.requerido
                        : null,
                  ),
                  const SizedBox(height: 12),
                ],
                TextFormField(
                  controller: _emailController,
                  keyboardType: TextInputType.emailAddress,
                  decoration: InputDecoration(
                      labelText: context.l10n.email,
                      border: const OutlineInputBorder()),
                  validator: (v) => (v == null || !v.contains('@'))
                      ? context.l10n.emailInvalido
                      : null,
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _passwordController,
                  obscureText: true,
                  decoration: InputDecoration(
                      labelText: context.l10n.contrasena,
                      border: const OutlineInputBorder()),
                  validator: (v) => (v == null || v.length < 6)
                      ? context.l10n.minimo6Caracteres
                      : null,
                ),
                if (!_modoRegistro)
                  Align(
                    alignment: AlignmentDirectional.centerEnd,
                    child: TextButton(
                      onPressed: _procesando ? null : _olvideMiContrasena,
                      child: Text(context.l10n.olvidasteTuContrasena),
                    ),
                  ),
                const SizedBox(height: 12),
                OutlinedButton(
                  onPressed: _procesando ? null : _enviarFormulario,
                  style: OutlinedButton.styleFrom(
                      padding: const EdgeInsets.all(16)),
                  child: _procesando
                      ? const SizedBox(
                          height: 20,
                          width: 20,
                          child: CircularProgressIndicator(strokeWidth: 2))
                      : Text(_modoRegistro
                          ? context.l10n.registrarme
                          : context.l10n.iniciarSesion2),
                ),
                TextButton(
                  onPressed: _procesando
                      ? null
                      : () => setState(() => _modoRegistro = !_modoRegistro),
                  child: Text(_modoRegistro
                      ? context.l10n.yaTenesCuentaIniciarSesion
                      : context.l10n.noTenesCuentaRegistrarme),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// --- USO EN VIVO: ALERTAS, MODO SHOW Y CACHÉ DE PDFS ---

/// Cómo avisa la consola cuando llega un pedido (ver AlertasScreen).
class AlertasConfig {
  final bool sonido;
  final double volumen;
  final bool vibracion;
  final bool destello;

  const AlertasConfig({
    this.sonido = true,
    this.volumen = 1.0,
    this.vibracion = true,
    this.destello = true,
  });

  AlertasConfig copyWith(
          {bool? sonido, double? volumen, bool? vibracion, bool? destello}) =>
      AlertasConfig(
        sonido: sonido ?? this.sonido,
        volumen: volumenValido(volumen ?? this.volumen),
        vibracion: vibracion ?? this.vibracion,
        destello: destello ?? this.destello,
      );

  /// El volumen queda siempre entre 0 y 1: un valor guardado roto no debe
  /// silenciar ni romper el aviso.
  static double volumenValido(double v) =>
      v.isNaN ? 1.0 : v.clamp(0.0, 1.0).toDouble();
}

/// Vibración (en ms: pausa, vibra, pausa, vibra…) del aviso de un pedido
/// nuevo. Los urgentes vibran más y más tiempo.
List<int> patronVibracion({required bool urgente}) =>
    urgente ? const [0, 400, 150, 400, 150, 400] : const [0, 200];

class AlertasService {
  static final AudioPlayer _player = AudioPlayer();

  /// Destello rojo de pantalla completa para los pedidos urgentes (lo dibuja
  /// CapasGlobales por encima de todo, incluso del modo show).
  static final ValueNotifier<bool> destelloRojo = ValueNotifier(false);

  static Future<AlertasConfig> cargar() async {
    try {
      final p = await SharedPreferences.getInstance();
      return AlertasConfig(
        sonido: p.getBool('alerta_sonido') ?? true,
        volumen:
            AlertasConfig.volumenValido(p.getDouble('alerta_volumen') ?? 1.0),
        vibracion: p.getBool('alerta_vibracion') ?? true,
        destello: p.getBool('alerta_destello') ?? true,
      );
    } catch (_) {
      return const AlertasConfig();
    }
  }

  static Future<void> guardar(AlertasConfig c) async {
    try {
      final p = await SharedPreferences.getInstance();
      await p.setBool('alerta_sonido', c.sonido);
      await p.setDouble('alerta_volumen', c.volumen);
      await p.setBool('alerta_vibracion', c.vibracion);
      await p.setBool('alerta_destello', c.destello);
    } catch (e) {
      debugPrint('No se pudieron guardar las alertas: $e');
    }
  }

  /// Sonido y vibración del aviso (el destello lo pide quien llama).
  static Future<void> avisar(AlertasConfig c, {required bool urgente}) async {
    if (c.vibracion) {
      try {
        if (await Vibration.hasVibrator() == true) {
          Vibration.vibrate(pattern: patronVibracion(urgente: urgente));
        } else {
          HapticFeedback.vibrate();
        }
      } catch (_) {}
    }
    if (c.sonido && c.volumen > 0) {
      try {
        await _player.setVolume(c.volumen);
        await _player.play(AssetSource('sounds/pedido_nuevo.wav'));
        if (urgente) {
          await Future.delayed(const Duration(milliseconds: 700));
          await _player.play(AssetSource('sounds/pedido_nuevo.wav'));
        }
      } catch (e) {
        debugPrint('No se pudo reproducir la alerta: $e');
      }
    }
  }

  static Future<void> destellar() async {
    for (var i = 0; i < 3; i++) {
      destelloRojo.value = true;
      await Future.delayed(const Duration(milliseconds: 250));
      destelloRojo.value = false;
      await Future.delayed(const Duration(milliseconds: 200));
    }
  }
}

/// Pantalla "Alertas de pedidos": cómo avisa la consola de un pedido nuevo.
class AlertasScreen extends StatefulWidget {
  const AlertasScreen({super.key});

  @override
  State<AlertasScreen> createState() => _AlertasScreenState();
}

class _AlertasScreenState extends State<AlertasScreen> {
  AlertasConfig _c = const AlertasConfig();

  @override
  void initState() {
    super.initState();
    AlertasService.cargar().then((c) {
      if (mounted) setState(() => _c = c);
    });
  }

  void _cambiar(AlertasConfig nueva) {
    setState(() => _c = nueva);
    AlertasService.guardar(nueva);
  }

  Future<void> _probar({required bool urgente}) async {
    // El destello va a la vez que el sonido y la vibración, como en un pedido real.
    final aviso = AlertasService.avisar(_c, urgente: urgente);
    if (urgente && _c.destello) await AlertasService.destellar();
    await aviso;
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    return Scaffold(
      appBar: AppBarAtras(title: Text(l.alertas)),
      body: ListView(
        padding: rellenoFormulario(context),
        children: [
          Text(l.alertasExplicacion,
              style: TextStyle(
                  fontSize: 13,
                  color: Theme.of(context).colorScheme.onSurfaceVariant)),
          const SizedBox(height: 12),
          SwitchListTile(
            title: Text(l.alertaSonido),
            value: _c.sonido,
            onChanged: (v) => _cambiar(_c.copyWith(sonido: v)),
          ),
          ListTile(
            enabled: _c.sonido,
            title: Text(l.alertaVolumen),
            subtitle: Slider(
              value: _c.volumen,
              divisions: 10,
              label: '${(_c.volumen * 100).round()}%',
              onChanged:
                  _c.sonido ? (v) => _cambiar(_c.copyWith(volumen: v)) : null,
            ),
          ),
          SwitchListTile(
            title: Text(l.alertaVibracion),
            value: _c.vibracion,
            onChanged: (v) => _cambiar(_c.copyWith(vibracion: v)),
          ),
          SwitchListTile(
            title: Text(l.alertaDestello),
            value: _c.destello,
            onChanged: (v) => _cambiar(_c.copyWith(destello: v)),
          ),
          const SizedBox(height: 12),
          OutlinedButton.icon(
            icon: const Icon(Icons.notifications_active_outlined),
            label: Text(l.probarAlerta),
            onPressed: () => _probar(urgente: false),
          ),
          const SizedBox(height: 8),
          OutlinedButton.icon(
            icon: const Icon(Icons.warning_amber_rounded, color: Colors.red),
            label: Text(l.probarAlertaUrgente),
            onPressed: () => _probar(urgente: true),
          ),
        ],
      ),
    );
  }
}

/// Estado de un pedido para quien lo mandó: enviado, visto por el sonidista
/// (su consola lo mostró en pantalla) o atendido.
enum EstadoPedido { enviado, visto, atendido }

EstadoPedido estadoDePedido(Map<String, dynamic> data) {
  if (data['atendido'] == true) return EstadoPedido.atendido;
  if (data['visto'] == true) return EstadoPedido.visto;
  return EstadoPedido.enviado;
}

/// Respuestas de un toque del sonidista (ver _mostrarDialogoRespuesta).
List<String> respuestasRapidas(AppLocalizations l) => [
      l.respRapidaYaEsta,
      l.respRapidaLoVeo,
      l.respRapidaUnMomento,
      l.respRapidaNoPuedoAhora,
      l.respRapidaRevisaCable,
    ];

/// Modo show: oscurece la pantalla y ignora los toques para que nada se
/// toque sin querer en el escenario. Se sale manteniendo apretado el candado.
class ModoShow {
  static final ValueNotifier<bool> bloqueado = ValueNotifier(false);

  static void activar() {
    WakelockPlus.enable();
    bloqueado.value = true;
  }

  static void desactivar() => bloqueado.value = false;
}

/// Impide salir de la sala con el botón "atrás" mientras está el modo show.
/// Se pone dentro de la barra de la sala (ocupa 0 de espacio).
class BloqueoSalida extends StatelessWidget {
  const BloqueoSalida({super.key});

  @override
  Widget build(BuildContext context) => ValueListenableBuilder<bool>(
        valueListenable: ModoShow.bloqueado,
        builder: (_, bloqueado, __) =>
            PopScope(canPop: !bloqueado, child: const SizedBox.shrink()),
      );
}

/// Zoom y posición de un visor, guardados fuera de su estado.
class PosicionVisor {
  double zoom = 1.0;
  Offset scroll = Offset.zero;
}

/// Botón chico y translúcido de los visores de PDF/cifrado que lleva a la
/// pestaña Pedidos (lo mismo que deslizar hacia arriba, pero también en un
/// PDF largo, donde ese gesto solo hace scroll).
class BotonIrAPedidos extends StatelessWidget {
  final VoidCallback onPressed;
  const BotonIrAPedidos({super.key, required this.onPressed});

  @override
  Widget build(BuildContext context) => FloatingActionButton.small(
        heroTag: null,
        elevation: 0,
        highlightElevation: 0,
        backgroundColor: context.acento.withValues(alpha: 0.35),
        foregroundColor: Colors.white,
        tooltip: PestanaSala.pedidos.etiqueta(context.l10n),
        onPressed: onPressed,
        child: const Icon(Icons.keyboard_double_arrow_up),
      );
}

/// Botón de desplazamiento automático de los visores: activa o pausa el
/// avance y deja elegir la velocidad (lento, normal o rápido).
class BotonAutoDesplazar extends StatelessWidget {
  final bool activo;
  final double velocidad;
  final VoidCallback alAlternar;
  final ValueChanged<double> alElegirVelocidad;
  const BotonAutoDesplazar({
    super.key,
    required this.activo,
    required this.velocidad,
    required this.alAlternar,
    required this.alElegirVelocidad,
  });

  /// Puntos por segundo de cada velocidad.
  static const lenta = 12.0;
  static const normal = 24.0;
  static const rapida = 48.0;

  @override
  Widget build(BuildContext context) => Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          IconButton(
            icon: Icon(activo ? Icons.pause_circle : Icons.play_circle),
            tooltip: context.l10n.autoDesplazamiento,
            color: activo ? context.acento : null,
            onPressed: alAlternar,
          ),
          PopupMenuButton<double>(
            tooltip: context.l10n.autoDesplazamiento,
            icon: const Icon(Icons.speed),
            initialValue: velocidad,
            onSelected: alElegirVelocidad,
            itemBuilder: (context) => [
              PopupMenuItem(
                  value: lenta, child: Text(context.l10n.velocidadLenta)),
              PopupMenuItem(
                  value: normal, child: Text(context.l10n.velocidadNormal)),
              PopupMenuItem(
                  value: rapida, child: Text(context.l10n.velocidadRapida)),
            ],
          ),
        ],
      );
}

/// Antes ponía el botón de "volver al visor" encima de Pedidos con un Stack, y
/// los avisos (por ejemplo "Atendido: Volumen al 2") se le ponían encima y lo
/// tapaban. Ahora el botón es el flotante del Scaffold de la sala
/// ([botonVolverAlVisor]), que los avisos respetan; esto solo deja pasar el
/// contenido.
class ConBotonVolverAlVisor extends StatelessWidget {
  final Widget? visor;
  final Widget child;

  /// Algo fijo arriba del contenido (la consola del sonidista muestra el tema
  /// actual).
  final Widget? arriba;
  const ConBotonVolverAlVisor(
      {super.key, this.visor, required this.child, this.arriba});

  @override
  Widget build(BuildContext context) => arriba == null
      ? child
      : Column(children: [arriba!, Expanded(child: child)]);
}

/// Botón flotante para volver al último PDF/cifrado que se estaba viendo (lo
/// mismo que deslizar hacia abajo). Se muestra solo sobre la pestaña Pedidos
/// (o siempre, en pantallas anchas donde Pedidos está a la vista) y si hay un
/// visor al que volver. Va en el `floatingActionButton` del Scaffold de la
/// sala para que los avisos aparezcan por encima y no lo tapen.
Widget? botonVolverAlVisor({
  required Widget? visor,
  required TabController controlador,
  required List<PestanaSala> pestanas,
}) {
  final destino = visor;
  if (destino == null) return null;
  return ListenableBuilder(
    listenable: controlador,
    builder: (context, _) {
      final iPedidos = pestanas.indexOf(PestanaSala.pedidos);
      final visible = iPedidos >= 0 &&
          (esSalaAncha(context, pestanas) || controlador.index == iPedidos);
      if (!visible) return const SizedBox.shrink();
      return FloatingActionButton.small(
        heroTag: null,
        elevation: 0,
        highlightElevation: 0,
        backgroundColor: context.acento.withValues(alpha: 0.35),
        foregroundColor: Colors.white,
        tooltip: context.l10n.volverAlVisor,
        onPressed: () =>
            Navigator.push(context, MaterialPageRoute(builder: (_) => destino)),
        child: const Icon(Icons.keyboard_double_arrow_down),
      );
    },
  );
}

/// Capas que van por encima de todas las pantallas: el modo show y el
/// destello rojo de los pedidos urgentes.
class CapasGlobales extends StatelessWidget {
  final Widget child;
  const CapasGlobales({super.key, required this.child});

  @override
  Widget build(BuildContext context) => Stack(
        fit: StackFit.expand,
        children: [
          child,
          ValueListenableBuilder<bool>(
            valueListenable: ModoShow.bloqueado,
            builder: (_, activo, __) =>
                activo ? const _CapaModoShow() : const SizedBox.shrink(),
          ),
          ValueListenableBuilder<bool>(
            valueListenable: AlertasService.destelloRojo,
            builder: (_, encendido, __) => IgnorePointer(
              child: AnimatedOpacity(
                opacity: encendido ? 0.45 : 0,
                duration: const Duration(milliseconds: 80),
                child: const ColoredBox(color: Colors.red),
              ),
            ),
          ),
        ],
      );
}

class _CapaModoShow extends StatelessWidget {
  const _CapaModoShow();

  @override
  Widget build(BuildContext context) {
    return Material(
      type: MaterialType.transparency,
      child: Stack(
        fit: StackFit.expand,
        children: [
          AbsorbPointer(
            child: ColoredBox(color: Colors.black.withValues(alpha: 0.8)),
          ),
          SafeArea(
            child: Align(
              alignment: Alignment.bottomCenter,
              child: Padding(
                padding: const EdgeInsets.only(bottom: 24, left: 24, right: 24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      context.l10n.modoShowDesbloquear,
                      textAlign: TextAlign.center,
                      style: const TextStyle(color: Colors.white70),
                    ),
                    const SizedBox(height: 12),
                    GestureDetector(
                      onLongPress: ModoShow.desactivar,
                      child: Container(
                        width: 72,
                        height: 72,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          border: Border.all(color: Colors.white54, width: 2),
                        ),
                        child: const Icon(Icons.lock,
                            color: Colors.white, size: 32),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Guarda en el celular los PDF del setlist de la sala para que se abran sin
/// red (mismo criterio que la caché de secuencias; en web no hace nada).
/// Los cifrados (texto) ya quedan guardados por Firestore en el celular.
class CachePdfs {
  /// URLs que ya están completas en el celular.
  static final ValueNotifier<Set<String>> listos = ValueNotifier({});

  static final Map<String, Future<void>> _descargas = {};
  static bool _limpia = false;
  static const _maxBytes = 80 * 1024 * 1024;
  static const _maxArchivos = 100;

  static Future<Directory> _carpeta() => carpetaDeCache('sc_setlist');

  static Future<File> _archivo(String url) async =>
      File('${(await _carpeta()).path}/${claveCache(url)}.pdf');

  /// Ruta del PDF guardado de [url], o null si no está (o en web).
  /// Solo web: el PDF guardado en el navegador, o null si no está.
  static Future<Uint8List?> bytes(String url) async {
    if (!kIsWeb || url.isEmpty || !puente.cacheArchivosDisponible) return null;
    try {
      return await puente.cacheBytes('sc-pdfs', url);
    } catch (_) {
      return null;
    }
  }

  static Future<String?> ruta(String url) async {
    if (kIsWeb || url.isEmpty) return null;
    try {
      final f = await _archivo(url);
      if (await f.exists() && await f.length() > 0) return f.path;
    } catch (_) {}
    return null;
  }

  static Future<void> borrar(String url) async {
    if (kIsWeb) {
      try {
        if (puente.cacheArchivosDisponible) {
          await puente.cacheBorrar('sc-pdfs', url);
        }
        listos.value = {...listos.value}..remove(url);
      } catch (_) {}
      return;
    }
    try {
      final f = await _archivo(url);
      if (await f.exists()) await f.delete();
      listos.value = {...listos.value}..remove(url);
    } catch (_) {}
  }

  static Future<void> precargar(List<String> urls) async {
    if (kIsWeb) {
      if (!puente.cacheArchivosDisponible) return;
      try {
        final guardadas = await puente.cachePrecargar('sc-pdfs', urls);
        listos.value = {...listos.value, ...guardadas};
      } catch (e) {
        debugPrint('No se pudieron guardar los PDF en el navegador: $e');
      }
      return;
    }
    var bajo = false;
    for (final url in urls) {
      final antes = listos.value.contains(url);
      await (_descargas[url] ??= _descargar(url));
      if (!antes && listos.value.contains(url)) bajo = true;
    }
    if (bajo || !_limpia) {
      _limpia = true;
      await _limpiar(urls.toSet());
    }
  }

  static Future<void> _descargar(String url) async {
    File? parcial;
    try {
      final destino = await _archivo(url);
      if (await destino.exists() && await destino.length() > 0) {
        listos.value = {...listos.value, url};
        return;
      }
      parcial = File('${destino.path}.part');
      final cliente = http.Client();
      try {
        final r = await cliente.send(http.Request('GET', Uri.parse(url)));
        final largo = r.contentLength;
        if (r.statusCode != 200 || (largo != null && largo > _maxBytes)) return;
        await r.stream.pipe(parcial.openWrite());
        await parcial.rename(destino.path);
        parcial = null;
        listos.value = {...listos.value, url};
      } finally {
        cliente.close();
      }
    } catch (e) {
      debugPrint('No se pudo guardar el PDF en el celular: $e');
    } finally {
      _descargas.remove(url);
      try {
        if (parcial != null && await parcial.exists()) await parcial.delete();
      } catch (_) {}
    }
  }

  static Future<void> _limpiar(Set<String> actuales) async {
    try {
      final dir = await _carpeta();
      final existentes = <({String nombre, DateTime fecha})>[];
      await for (final e in dir.list()) {
        if (e is File) {
          existentes.add(
              (nombre: e.uri.pathSegments.last, fecha: await e.lastModified()));
        }
      }
      final conservar = actuales.map((u) => '${claveCache(u)}.pdf').toSet();
      for (final nombre
          in archivosParaBorrar(existentes, conservar, maximo: _maxArchivos)) {
        try {
          await File('${dir.path}/$nombre').delete();
        } catch (_) {}
      }
    } catch (e) {
      debugPrint('No se pudo limpiar la caché de PDFs: $e');
    }
  }
}

/// "Sin conexión: 3 de 5 temas listos" sobre el setlist (solo fuera de la web).
class EstadoSinConexion extends StatelessWidget {
  final List<String> urls;
  const EstadoSinConexion({super.key, required this.urls});

  @override
  Widget build(BuildContext context) {
    if (urls.isEmpty || (kIsWeb && !puente.cacheArchivosDisponible)) {
      return const SizedBox.shrink();
    }
    return ValueListenableBuilder<Set<String>>(
      valueListenable: CachePdfs.listos,
      builder: (context, listos, _) {
        final n = urls.where(listos.contains).length;
        final completo = n == urls.length;
        return Padding(
          padding: const EdgeInsets.fromLTRB(16, 6, 16, 2),
          child: Row(
            children: [
              Icon(completo ? Icons.offline_pin : Icons.downloading,
                  size: 16, color: completo ? Colors.green : Colors.orange),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  context.l10n.listosSinConexion(n, urls.length),
                  style: TextStyle(
                      fontSize: 12,
                      color: Theme.of(context).colorScheme.onSurfaceVariant),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

/// Logo de la app (barras de sonido): el mismo dibujo del ícono, sin fondo.
class LogoApp extends StatelessWidget {
  final double tamano;
  const LogoApp({super.key, required this.tamano});

  @override
  Widget build(BuildContext context) => Center(
        child: Image.asset(
          'assets/images/logo.png',
          width: tamano,
          height: tamano,
          semanticLabel: 'Sound Check Pro',
        ),
      );
}

/// Ancho máximo del contenido de la app: en una tablet o un monitor el
/// contenido se centra en vez de estirarse de borde a borde.
const double kAnchoMaximoContenido = 720;

/// El ancho máximo que se aplica ahora. Las pantallas de sala (músico y
/// sonidista) lo amplían para aprovechar una tablet horizontal, un monitor o
/// una notebook, y lo devuelven al salir.
class AnchoContenido {
  static const double normal = kAnchoMaximoContenido;
  static const double sala = 1600;
  static final ValueNotifier<double> maximo = ValueNotifier<double>(normal);
  static int _salas = 0;

  static void ampliar() {
    _salas++;
    scheduleMicrotask(() => maximo.value = sala);
  }

  static void restaurar() {
    _salas = max(0, _salas - 1);
    scheduleMicrotask(() {
      if (_salas == 0) maximo.value = normal;
    });
  }
}

/// Ancho máximo de los formularios y menús (botones, campos de texto).
const double kAnchoMaximoFormulario = 480;

/// Relleno de las pantallas tipo formulario: 24 en un celular y, en pantallas
/// anchas, el margen necesario para que el contenido quede centrado y no pase
/// de [kAnchoMaximoFormulario].
EdgeInsets rellenoFormulario(BuildContext context) {
  // El ancho disponible es el de la ventana, pero la app lo limita a una
  // columna centrada (AnchoContenido): sin esto, en un monitor ancho el margen
  // calculado dejaba el contenido sin lugar.
  final ancho =
      min(MediaQuery.sizeOf(context).width, AnchoContenido.maximo.value);
  final lateral = ancho > kAnchoMaximoFormulario + 48
      ? (ancho - kAnchoMaximoFormulario) / 2
      : 24.0;
  return EdgeInsets.symmetric(horizontal: lateral, vertical: 24);
}

/// Detecta la tonalidad de un cifrado (texto con acordes) para sugerirla al
/// subir una canción. Solo devuelve una tonalidad cuando está bastante segura:
/// 1) si el texto la declara ("Tono: G", "Key of Am") o la trae al final del
/// título ("Jesús es el nombre (Dm)"); 2) si no, la deduce de los acordes
/// (cuántos encajan en cada tonalidad, y si arranca o termina en el acorde de
/// la tonalidad). Si no alcanza la evidencia devuelve null y se deja vacío.
class DetectorTonalidad {
  static const _mayores = [
    'C', 'Db', 'D', 'Eb', 'E', 'F', 'F#', 'G', 'Ab', 'A', 'Bb', 'B' //
  ];
  static const _menores = [
    'Cm', 'C#m', 'Dm', 'Ebm', 'Em', 'Fm', 'F#m', 'Gm', 'G#m', 'Am', 'Bbm',
    'Bm' //
  ];
  static const _notas = {
    'C': 0, 'D': 2, 'E': 4, 'F': 5, 'G': 7, 'A': 9, 'B': 11, //
    'Do': 0, 'Re': 2, 'Mi': 4, 'Fa': 5, 'Sol': 7, 'La': 9, 'Si': 11,
  };

  static final RegExp _acorde = RegExp(
    r'^(Do|Re|Mi|Fa|Sol|La|Si|[A-G])(#|b)?(maj|min|dim|aug|sus|add|m)?[0-9⁰¹²³⁴⁵⁶⁷⁸⁹]*(?:[#b][0-9]+)?(?:sus[0-9]*|add[0-9]+|\+)?(?:/(?:Do|Re|Mi|Fa|Sol|La|Si|[A-G])(?:#|b)?)?$',
  );
  static final RegExp _declarada = RegExp(
    r'\b(?:tonalidad|tono|key)\b\s*(?:de|of)?\s*[:=\-–]?\s*([A-Za-z#♯♭]+)',
    caseSensitive: false,
  );
  // "Jesús es el nombre (Dm)": solo en la primera línea y con texto delante;
  // una línea que es solo "(Bb)" es un acorde opcional, no la tonalidad.
  static final RegExp _enTitulo =
      RegExp(r'^\s*\S.*[A-Za-zÁ-ú]{3}.*\s\(([A-G][#b]?m?)\)\s*$');
  static final RegExp _entreCorchetes = RegExp(r'\[([^\]]+)\]');

  /// Acorde -> (nota 0..11, tipo): 'M' mayor, 'm' menor, 'd' disminuido.
  static ({int nota, String tipo})? _parsear(String token) {
    final m = _acorde.firstMatch(token);
    if (m == null) return null;
    var nota = _notas[m.group(1)!]!;
    if (m.group(2) == '#') nota++;
    if (m.group(2) == 'b') nota--;
    final suf = m.group(3);
    final tipo = suf == 'dim'
        ? 'd'
        : (suf == 'm' || suf == 'min')
            ? 'm'
            : 'M';
    return (nota: (nota + 12) % 12, tipo: tipo);
  }

  static String? _nombre(int nota, bool menor) =>
      menor ? _menores[nota % 12] : _mayores[nota % 12];

  /// La tonalidad que declara el propio texto, normalizada ("Am", "Bb").
  static String? _declaradaEnTexto(String texto) {
    final lineas =
        texto.split('\n').where((l) => l.trim().isNotEmpty).take(4).toList();
    for (final l in lineas) {
      final t = _declarada.firstMatch(l);
      if (t != null) {
        final a = _parsear(t.group(1)!);
        if (a != null && a.tipo != 'd') return _nombre(a.nota, a.tipo == 'm');
      }
    }
    for (final l in lineas.take(1)) {
      final t = ChordTransposer.esLineaDeAcordes(l)
          ? null
          : _enTitulo.firstMatch(l.trim());
      if (t != null) {
        final a = _parsear(t.group(1)!)!;
        return _nombre(a.nota, a.tipo == 'm');
      }
    }
    return null;
  }

  static List<({int nota, String tipo})> _acordesDe(String texto) {
    final lista = <({int nota, String tipo})>[];
    for (final linea in texto.split('\n')) {
      final corchetes = _entreCorchetes.allMatches(linea).toList();
      final tokens = corchetes.isNotEmpty
          ? corchetes.map((m) => m.group(1)!)
          : (ChordTransposer.esLineaDeAcordes(linea)
              ? linea.trim().split(RegExp(r'\s+'))
              : <String>[]);
      for (final t in tokens) {
        final a = _parsear(ChordTransposer._sinParentesis(t));
        if (a != null) lista.add(a);
      }
    }
    return lista;
  }

  /// ¿El acorde [a] encaja en la tonalidad de tónica [t] (mayor o menor)?
  static bool _encaja(({int nota, String tipo}) a, int t, bool menor) {
    final g = (a.nota - t + 12) % 12;
    if (!menor) {
      return switch (g) {
        0 || 5 || 7 => a.tipo == 'M',
        2 || 4 || 9 => a.tipo == 'm',
        11 => a.tipo == 'd' || a.tipo == 'm',
        _ => false,
      };
    }
    return switch (g) {
      0 || 5 => a.tipo == 'm',
      7 => a.tipo == 'm' || a.tipo == 'M',
      3 || 8 || 10 => a.tipo == 'M',
      2 => a.tipo == 'd' || a.tipo == 'm',
      _ => false,
    };
  }

  static int _nota(String nombre) {
    final i = _mayores.indexOf(nombre);
    return i >= 0 ? i : _menores.indexOf(nombre);
  }

  /// ¿Una es la mayor y la otra su relativa menor (3 semitonos más abajo)?
  static bool _sonRelativas(String a, String b) {
    final aMenor = a.endsWith('m');
    final bMenor = b.endsWith('m');
    if (aMenor == bMenor) return false;
    final mayor = aMenor ? _nota(b) : _nota(a);
    final menor = aMenor ? _nota(a) : _nota(b);
    return (mayor - menor + 12) % 12 == 3;
  }

  /// Tonalidad del cifrado ("Dm", "Bb", "G"…) o null si no se puede asegurar.
  static String? detectar(String texto) {
    final declarada = _declaradaEnTexto(texto);
    if (declarada != null) return declarada;

    final acordes = _acordesDe(texto);
    if (acordes.length < 4) return null;

    final puntajes = <(String, double)>[];
    for (var t = 0; t < 12; t++) {
      for (final menor in [false, true]) {
        var p = 0.0;
        var tonicas = 0;
        for (final a in acordes) {
          p += _encaja(a, t, menor) ? 1 : -1;
          if (a.nota == t && (a.tipo == 'm') == menor && a.tipo != 'd') {
            tonicas++;
          }
        }
        bool esTonica(({int nota, String tipo}) a) =>
            a.nota == t && (a.tipo == 'm') == menor && a.tipo != 'd';
        if (esTonica(acordes.first)) p += 2;
        if (esTonica(acordes.last)) p += 3;
        p += tonicas / acordes.length * 4;
        puntajes.add((_nombre(t, menor)!, p));
      }
    }
    puntajes.sort((x, y) => y.$2.compareTo(x.$2));
    final mejor = puntajes[0];
    final segundo = puntajes[1];
    final minimo = acordes.length * 0.7;
    if (mejor.$2 < minimo) return null;
    // Una tonalidad mayor y su relativa menor (Do y La menor) usan los mismos
    // acordes: ahí se pide más ventaja antes de arriesgar.
    final relativas = _sonRelativas(mejor.$1, segundo.$1);
    final ventaja = relativas ? 4.0 : 1.5;
    if (mejor.$2 - segundo.$2 >= ventaja) return mejor.$1;
    // Mayor y relativa menor se reparten los mismos acordes (Mi mayor / Do#
    // menor): si las dos destacan claramente sobre el resto, se elige la que
    // tiene como tónica el primer acorde de la canción.
    if (relativas && segundo.$2 - puntajes[2].$2 >= 3) {
      final primero = acordes.first;
      for (final candidata in [mejor.$1, segundo.$1]) {
        final menor = candidata.endsWith('m');
        if (primero.nota == _nota(candidata) &&
            (primero.tipo == 'm') == menor &&
            primero.tipo != 'd') {
          return candidata;
        }
      }
    }
    return null;
  }
}

/// Qué decide la persona sobre un archivo de la cola de subida.
enum AccionCola { aceptar, omitir, cancelarTodos }

/// Cuántos archivos terminaron cada cosa al acabar la cola.
class ResumenCola {
  final int subidos;
  final int omitidos;

  /// Los que quedaron sin tratar porque se canceló todo.
  final int sinProcesar;
  const ResumenCola(this.subidos, this.omitidos, this.sinProcesar);

  @override
  String toString() =>
      'ResumenCola(subidos: $subidos, omitidos: $omitidos, sinProcesar: $sinProcesar)';
}

/// Procesa [elementos] en dos pasos: primero se pregunta qué hacer con cada uno
/// ([confirmar]), uno atrás de otro y sin esperar subidas; recién cuando se
/// respondió por todos se suben los aceptados ([subir]), de a uno. Si una
/// subida falla se pregunta ([reintentarAlFallar]) si se reintenta (true) o se
/// omite (false), sin perder el resto. Cancelar todo deja de preguntar por los
/// que quedan, pero igual se suben los que ya se habían aceptado.
Future<ResumenCola> procesarColaDeSubida<T>(
  List<T> elementos, {
  required Future<AccionCola> Function(T elemento, int indice, int total)
      confirmar,
  required Future<void> Function(T elemento) subir,
  required Future<bool> Function(T elemento, Object error) reintentarAlFallar,
}) async {
  final aceptados = <T>[];
  var omitidos = 0;
  var sinProcesar = 0;
  for (var i = 0; i < elementos.length; i++) {
    final elemento = elementos[i];
    final accion = await confirmar(elemento, i, elementos.length);
    if (accion == AccionCola.cancelarTodos) {
      sinProcesar = elementos.length - i;
      break;
    }
    if (accion == AccionCola.omitir) {
      omitidos++;
      continue;
    }
    aceptados.add(elemento);
  }
  var subidos = 0;
  for (final elemento in aceptados) {
    var terminado = false;
    while (!terminado) {
      try {
        await subir(elemento);
        subidos++;
        terminado = true;
      } catch (e) {
        if (await reintentarAlFallar(elemento, e)) continue;
        omitidos++;
        terminado = true;
      }
    }
  }
  return ResumenCola(subidos, omitidos, sinProcesar);
}

/// Un PDF elegido para subir, con lo que se va a guardar de él.
class PdfPorSubir {
  final String nombre;
  final Uint8List bytes;
  String titulo;
  String tonalidad = '';
  String cifrado = '';
  bool preparado = false;

  PdfPorSubir(this.nombre, this.bytes) : titulo = tituloDesdeArchivo(nombre);

  /// Extrae el cifrado y sugiere título y tonalidad. Se hace recién cuando le
  /// toca el turno (extraer el texto de un PDF es lo que más tarda).
  void preparar() {
    if (preparado) return;
    preparado = true;
    cifrado = RepertorioService.extraerTextoPdf(bytes);
    tonalidad = DetectorTonalidad.detectar(cifrado) ?? '';
  }
}

/// Texto para comparar en las búsquedas: minúsculas y sin tildes. Cada
/// carácter se reemplaza por uno solo, así que las posiciones del resultado
/// coinciden con las del texto original (se usa para resaltar lo encontrado).
String normalizarBusqueda(String texto) {
  const conTilde = 'áàâäãéèêëíìîïóòôöõúùûüñç';
  const sinTilde = 'aaaaaeeeeiiiiooooouuuunc';
  final sb = StringBuffer();
  for (var i = 0; i < texto.length; i++) {
    final c = texto[i];
    var minuscula = c.toLowerCase();
    if (minuscula.length != 1) minuscula = c;
    final k = conTilde.indexOf(minuscula);
    sb.write(k >= 0 ? sinTilde[k] : minuscula);
  }
  return sb.toString();
}

/// Las palabras de lo que se escribió en el buscador, ya normalizadas.
List<String> palabrasDeBusqueda(String busqueda) => normalizarBusqueda(busqueda)
    .split(RegExp(r'\s+'))
    .where((p) => p.isNotEmpty)
    .toList();

/// ¿La canción coincide con lo buscado? Cada palabra tiene que aparecer en
/// cualquier parte del título (en cualquier orden) o ser justo la tonalidad
/// ("dm" encuentra también las canciones que están en Dm). La tonalidad solo
/// cuenta si coincide entera, para que una letra suelta no traiga cualquier
/// canción.
bool coincideBusqueda({
  required String titulo,
  String tonalidad = '',
  required String busqueda,
}) {
  final palabras = palabrasDeBusqueda(busqueda);
  if (palabras.isEmpty) return true;
  final t = normalizarBusqueda(titulo);
  final k = normalizarBusqueda(tonalidad).trim();
  return palabras.every((p) => t.contains(p) || (k.isNotEmpty && k == p));
}

/// Partes del [titulo] (posición inicial y final) que coincidieron con las
/// palabras buscadas, sin solaparse y en orden.
List<(int, int)> rangosCoincidentes(String titulo, String busqueda) {
  final t = normalizarBusqueda(titulo);
  final rangos = <(int, int)>[];
  for (final p in palabrasDeBusqueda(busqueda)) {
    var desde = 0;
    while (true) {
      final i = t.indexOf(p, desde);
      if (i < 0) break;
      rangos.add((i, i + p.length));
      desde = i + p.length;
    }
  }
  rangos.sort((a, b) => a.$1.compareTo(b.$1));
  final unidos = <(int, int)>[];
  for (final r in rangos) {
    if (unidos.isNotEmpty && r.$1 <= unidos.last.$2) {
      final ultimo = unidos.removeLast();
      unidos.add((ultimo.$1, r.$2 > ultimo.$2 ? r.$2 : ultimo.$2));
    } else {
      unidos.add(r);
    }
  }
  return unidos;
}

/// Título con en negrita y de color lo que coincidió con la búsqueda.
class TituloResaltado extends StatelessWidget {
  final String titulo;
  final String busqueda;
  final TextStyle? estilo;
  const TituloResaltado(
      {super.key, required this.titulo, required this.busqueda, this.estilo});

  @override
  Widget build(BuildContext context) {
    final rangos = rangosCoincidentes(titulo, busqueda);
    if (rangos.isEmpty) return Text(titulo, style: estilo);
    final resaltado =
        TextStyle(fontWeight: FontWeight.bold, color: context.acento);
    final partes = <TextSpan>[];
    var cursor = 0;
    for (final (ini, fin) in rangos) {
      if (ini > cursor) {
        partes.add(TextSpan(text: titulo.substring(cursor, ini)));
      }
      partes.add(TextSpan(text: titulo.substring(ini, fin), style: resaltado));
      cursor = fin;
    }
    if (cursor < titulo.length) {
      partes.add(TextSpan(text: titulo.substring(cursor)));
    }
    return Text.rich(
      TextSpan(
          style: estilo ?? DefaultTextStyle.of(context).style,
          children: partes),
    );
  }
}

/// "3 canciones" sobre una lista filtrada.
class CantidadResultados extends StatelessWidget {
  final int cantidad;
  const CantidadResultados(this.cantidad, {super.key});

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 4),
        child: Align(
          alignment: AlignmentDirectional.centerStart,
          child: Text(
            context.l10n.cantidadCanciones(cantidad),
            style: TextStyle(
                fontSize: 12,
                color: Theme.of(context).colorScheme.onSurfaceVariant),
          ),
        ),
      );
}

/// Mensaje cuando la búsqueda no encontró nada, con botón para limpiarla.
class SinResultadosBusqueda extends StatelessWidget {
  final String busqueda;
  final VoidCallback alLimpiar;
  const SinResultadosBusqueda(
      {super.key, required this.busqueda, required this.alLimpiar});

  @override
  Widget build(BuildContext context) => Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                context.l10n.noSeEncontraronCanciones(busqueda.trim()),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 8),
              TextButton.icon(
                onPressed: alLimpiar,
                icon: const Icon(Icons.clear, size: 18),
                label: Text(context.l10n.borrarBusqueda),
              ),
            ],
          ),
        ),
      );
}

/// Título sugerido para un archivo que se sube: su nombre sin la extensión
/// (la persona puede cambiarlo antes de guardar).
String tituloDesdeArchivo(String nombreArchivo) {
  final nombre = nombreArchivo.trim();
  final punto = nombre.lastIndexOf('.');
  return punto > 0 ? nombre.substring(0, punto).trim() : nombre;
}

/// Mensaje centrado de "hace falta iniciar sesión" para las pantallas de cuenta.
Widget mensajeNecesitaCuenta(String texto) => Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Text(texto, textAlign: TextAlign.center),
      ),
    );

/// ¿Los nombres de las pestañas no entran en el ancho disponible? Con más de
/// 3 pestañas, o con pantalla angosta y letra grande, la barra se desliza en
/// vez de cortar los nombres.
bool pestanasApretadas(BuildContext context, int cantidad) {
  if (cantidad > 3) return true;
  final ancho = MediaQuery.sizeOf(context).width;
  final escala = MediaQuery.textScalerOf(context).scale(1);
  return ancho / escala < 330;
}

/// Un código de sala propio: 8 caracteres del mismo alfabeto que los generados
/// (sin 0, 1, I, L ni O, que se confunden al leerlos o escanearlos).
bool codigoDeSalaPropioValido(String codigo) =>
    RegExp(r'^[2-9A-HJKMNP-Z]{8}$').hasMatch(codigo);

/// ¿Nadie usó todavía este código? Una sala existe mientras tenga pedidos,
/// presentes o setlist; una sala sin ninguna actividad figura como libre.
Future<bool> salaLibre(String codigo) async {
  try {
    await AuthService.asegurarSesion();
    final sala = FirebaseFirestore.instance.collection('salas').doc(codigo);
    for (final sub in ['presentes', 'pedidos', 'setlist']) {
      final s = await sala.collection(sub).limit(1).get();
      if (s.docs.isNotEmpty) return false;
    }
    return true;
  } catch (_) {
    return true; // sin red no se bloquea; las reglas ya protegen los nombres
  }
}

// --- NOMBRE Y ROL RECORDADOS, Y SELECTOR DE ROL ---

/// Lo último que la persona usó al entrar o crear una sala (nombre y rol), para
/// mostrarlo ya cargado la próxima vez (se puede editar). Con cuenta, si nunca
/// entró a una sala, se toma el nombre y el rol de su perfil.
class DatosDeSalaRecordados {
  static const _kNombre = 'ultimo_nombre_sala';
  static String _kRol(bool crear) =>
      crear ? 'ultimo_rol_crear_sala' : 'ultimo_rol_unirse_sala';

  static Future<({String nombre, String rol})> cargar(
      {required bool crear}) async {
    var nombre = '';
    var rol = '';
    try {
      final prefs = await SharedPreferences.getInstance();
      nombre = prefs.getString(_kNombre) ?? '';
      rol = prefs.getString(_kRol(crear)) ?? '';
    } catch (_) {}
    if ((nombre.isEmpty || rol.isEmpty) && AuthService.esUsuarioRegistrado) {
      try {
        final perfil =
            await UsuarioService.obtenerPerfil(AuthService.currentUser!.uid);
        if (nombre.isEmpty) {
          nombre = (perfil?['nombre'] as String? ?? '').trim();
        }
        // El rol del perfil es el de la persona en la banda, no sirve para
        // crear una sala: ahí por defecto se entra como sonidista.
        if (rol.isEmpty && !crear) {
          rol = (perfil?['rol'] as String? ?? '').trim();
        }
      } catch (_) {}
    }
    if (crear && rol.isEmpty) rol = 'Sonidista';
    return (nombre: nombre, rol: rol);
  }

  static Future<void> guardar(
      {required String nombre,
      required String rol,
      required bool crear}) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      if (nombre.trim().isNotEmpty) {
        await prefs.setString(_kNombre, nombre.trim());
      }
      if (rol.trim().isNotEmpty) {
        await prefs.setString(_kRol(crear), rol.trim());
      }
    } catch (_) {}
  }
}

enum TipoRolSala { sonidista, musico, cantante, otro }

/// A qué ficha corresponde un rol ya escrito. Lo que no se reconoce (por ejemplo
/// "guitarra") se muestra como Músico con ese instrumento.
({TipoRolSala? tipo, String extra}) fichaDeRol(String rol) {
  final t = rol.trim();
  if (t.isEmpty) return (tipo: null, extra: '');
  if (esRolSonidista(t)) return (tipo: TipoRolSala.sonidista, extra: '');
  final n = _normalizarRol(t);
  if (n == 'musico') return (tipo: TipoRolSala.musico, extra: '');
  if (n == 'cantante') return (tipo: TipoRolSala.cantante, extra: '');
  return (tipo: TipoRolSala.musico, extra: t);
}

/// El rol que se guarda según la ficha elegida: el instrumento escrito, o el
/// nombre del rol si no escribió ninguno. Siempre en español (es lo que se
/// guarda y lee el resto de la app).
String rolSegunFicha(TipoRolSala? tipo, String extra) {
  final e = extra.trim();
  switch (tipo) {
    case TipoRolSala.sonidista:
      return 'Sonidista';
    case TipoRolSala.musico:
      return e.isEmpty ? 'Músico' : e;
    case TipoRolSala.cantante:
      return e.isEmpty ? 'Cantante' : e;
    case TipoRolSala.otro:
      return e;
    case null:
      return '';
  }
}

/// Fichas para elegir el rol (Sonidista, Músico, Cantante, Otro) y, según la
/// ficha, el instrumento o el rol a mano. Escribe el resultado en [controller].
class SelectorDeRol extends StatefulWidget {
  final TextEditingController controller;
  final bool intentado;
  final VoidCallback? alCambiar;
  const SelectorDeRol(
      {super.key,
      required this.controller,
      this.intentado = false,
      this.alCambiar});

  @override
  State<SelectorDeRol> createState() => _SelectorDeRolState();
}

class _SelectorDeRolState extends State<SelectorDeRol> {
  TipoRolSala? _tipo;
  final _extra = TextEditingController();

  @override
  void initState() {
    super.initState();
    final f = fichaDeRol(widget.controller.text);
    _tipo = f.tipo;
    _extra.text = f.extra;
    widget.controller.addListener(_desdeControlador);
  }

  /// Si desde afuera se cargó el rol (por ejemplo el último usado), se refleja.
  void _desdeControlador() {
    if (widget.controller.text == rolSegunFicha(_tipo, _extra.text)) return;
    final f = fichaDeRol(widget.controller.text);
    setState(() {
      _tipo = f.tipo;
      _extra.text = f.extra;
    });
  }

  @override
  void dispose() {
    widget.controller.removeListener(_desdeControlador);
    _extra.dispose();
    super.dispose();
  }

  void _publicar() {
    widget.controller.removeListener(_desdeControlador);
    widget.controller.text = rolSegunFicha(_tipo, _extra.text);
    widget.controller.addListener(_desdeControlador);
    widget.alCambiar?.call();
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final fichas = <(TipoRolSala, String)>[
      (TipoRolSala.sonidista, l.rolSonidista),
      (TipoRolSala.musico, l.rolMusico),
      (TipoRolSala.cantante, l.rolCantante),
      (TipoRolSala.otro, l.rolOtro),
    ];
    final falta = widget.intentado && widget.controller.text.trim().isEmpty;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(l.tuRolEnEstaSala, style: Theme.of(context).textTheme.bodySmall),
        const SizedBox(height: 6),
        Wrap(
          spacing: 8,
          runSpacing: 4,
          children: [
            for (final (tipo, nombre) in fichas)
              ChoiceChip(
                label: Text(nombre),
                selected: _tipo == tipo,
                onSelected: (_) {
                  // Al cambiar de ficha, el instrumento o rol escrito se limpia.
                  if (_tipo != tipo) _extra.clear();
                  setState(() => _tipo = tipo);
                  _publicar();
                },
              ),
          ],
        ),
        if (_tipo == TipoRolSala.musico ||
            _tipo == TipoRolSala.cantante ||
            _tipo == TipoRolSala.otro) ...[
          const SizedBox(height: 10),
          TextField(
            controller: _extra,
            textCapitalization: TextCapitalization.sentences,
            maxLength: 40,
            onChanged: (_) => _publicar(),
            decoration: InputDecoration(
              labelText: _tipo == TipoRolSala.otro
                  ? l.tuRolEscribilo
                  : l.instrumentoOpcional,
              counterText: '',
              border: const OutlineInputBorder(),
            ),
          ),
        ],
        const SizedBox(height: 6),
        Text(
          falta
              ? l.escribiTuRol
              : _tipo == null
                  ? ''
                  : _tipo == TipoRolSala.sonidista
                      ? l.rolEntraConsola
                      : l.rolEntraPedidos,
          style: Theme.of(context).textTheme.bodySmall?.copyWith(
              color: falta ? Theme.of(context).colorScheme.error : null),
        ),
      ],
    );
  }
}

// --- MENÚ DE INGRESO ---

class IngressMenuScreen extends StatelessWidget {
  const IngressMenuScreen({super.key});

  Future<void> _cerrarSesionCuenta(BuildContext context) async {
    await AuthService.signOut();

    if (!context.mounted) return;

    Navigator.pushAndRemoveUntil(
      context,
      MaterialPageRoute(builder: (_) => const BienvenidaScreen()),
      (route) => false,
    );
  }

  /// Se rehace cuando Firebase termina de restaurar la sesión: al abrir la app
  /// puede tardar un instante y la persona no cerró sesión (en celulares
  /// lentos parecía que la app la había cerrado sola).
  @override
  Widget build(BuildContext context) => StreamBuilder<User?>(
        stream: AuthService.authStateChanges(),
        initialData: AuthService.currentUser,
        builder: (context, _) => _construir(context),
      );

  Widget _construir(BuildContext context) {
    final isLight = Theme.of(context).brightness == Brightness.light;

    final user = AuthService.currentUser;

    final registrado = AuthService.esUsuarioRegistrado;

    return Scaffold(
      appBar: AppBarAtras(
        backgroundColor: Colors.transparent,
        leading: IconButton(
          icon: Icon(isLight ? Icons.wb_sunny : Icons.nightlight_round),
          tooltip: context.l10n.modoClaroOscuroParaEl,
          onPressed: () => SoundCheckProApp.of(context).toggleTheme(),
        ),
        actions: [
          if (!registrado)
            IconButton(
              icon: const Icon(Icons.login),
              tooltip: context.l10n.iniciarSesion,
              onPressed: () => Navigator.push(context,
                  MaterialPageRoute(builder: (_) => const AuthScreen())),
            ),
          MenuHamburguesa(
            conCuenta: registrado,
            alSalir: () => _cerrarSesionCuenta(context),
          ),
        ],
      ),
      body: GuiaPrimeraVez(
        child: SafeArea(
          child: LayoutBuilder(
            builder: (context, constraints) => SingleChildScrollView(
              padding: rellenoFormulario(context),
              child: ConstrainedBox(
                constraints:
                    BoxConstraints(minHeight: constraints.maxHeight - 48),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const LogoApp(tamano: 96),
                    const SizedBox(height: 24),
                    const Text(
                      'SOUND CHECK PRO',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                          fontSize: 28,
                          fontWeight: FontWeight.bold,
                          letterSpacing: 2),
                    ),
                    if (registrado) ...[
                      const SizedBox(height: 8),
                      Text(
                        context.l10n.sesion(
                            user!.email ?? user.displayName ?? user.uid),
                        textAlign: TextAlign.center,
                        style:
                            const TextStyle(fontSize: 12, color: Colors.grey),
                      ),
                    ],
                    const SizedBox(height: 48),
                    FilledButton.icon(
                      icon: const Icon(Icons.add),
                      label: Text(context.l10n.crearNuevaSala),
                      onPressed: () => Navigator.push(
                          context,
                          MaterialPageRoute(
                              builder: (_) => const CrearSalaScreen())),
                      style: FilledButton.styleFrom(
                          padding: const EdgeInsets.all(16)),
                    ),
                    const SizedBox(height: 12),
                    OutlinedButton.icon(
                      icon: const Icon(Icons.login),
                      label: Text(context.l10n.unirmeASala),
                      onPressed: () => Navigator.push(
                          context,
                          MaterialPageRoute(
                              builder: (_) => const UnirmeSalaScreen())),
                      style: OutlinedButton.styleFrom(
                          padding: const EdgeInsets.all(16)),
                    ),
                    const SizedBox(height: 12),
                    if (registrado) _AccesosDeCuenta(uid: user!.uid),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

// --- ACCESOS DEL INICIO PERSONALIZABLES (PRO) ---

/// Los botones de la pantalla de inicio que una cuenta Pro puede mandar al menú
/// ☰ y ordenar ahí. "Crear nueva sala" y "Unirme a sala" siempre están en el
/// inicio. Este es el orden en que se ven en el inicio.
const List<String> kAccesosDelInicio = [
  'salas',
  'cronograma',
  'frases',
  'repertorio',
  'secuencias',
];

/// Lo que viene guardado (de la cuenta o del dispositivo) pasado a una lista
/// limpia: solo accesos que existen, sin repetidos y en el mismo orden.
List<String> accesosMenuValidos(Object? crudo) {
  if (crudo is! List) return const [];
  final salida = <String>[];
  for (final x in crudo) {
    if (x is String && kAccesosDelInicio.contains(x) && !salida.contains(x)) {
      salida.add(x);
    }
  }
  return salida;
}

/// Los que quedan en el inicio, en el orden que eligió la persona ([orden]):
/// todos menos los que están en el menú. Los que no figuran en [orden] van al
/// final, en su orden de siempre.
List<String> accesosEnInicio(List<String> menu,
    [List<String> orden = const []]) {
  final salida = <String>[];
  for (final id in [...orden, ...kAccesosDelInicio]) {
    if (kAccesosDelInicio.contains(id) &&
        !menu.contains(id) &&
        !salida.contains(id)) {
      salida.add(id);
    }
  }
  return salida;
}

/// Pone [id] en la lista [destino] (la del inicio o la del menú) antes de lo
/// que hoy está en la posición [posicion] (o al final si es la última o más),
/// sacándolo de donde estaba. Devuelve las dos listas nuevas: (inicio, menú).
({List<String> inicio, List<String> menu}) colocarAcceso({
  required List<String> inicio,
  required List<String> menu,
  required String id,
  required bool enMenu,
  required int posicion,
}) {
  final destinoActual = enMenu ? menu : inicio;
  var pos = posicion.clamp(0, destinoActual.length);
  // Si ya estaba en esa lista y más arriba que el lugar elegido, al sacarlo
  // todo lo de abajo sube un puesto.
  final antes = destinoActual.indexOf(id);
  if (antes >= 0 && antes < pos) pos--;
  final nuevoInicio = [...inicio]..remove(id);
  final nuevoMenu = [...menu]..remove(id);
  final lista = enMenu ? nuevoMenu : nuevoInicio;
  lista.insert(pos.clamp(0, lista.length), id);
  return (inicio: nuevoInicio, menu: nuevoMenu);
}

/// Pone [id] en la posición [destino] de [lista] (los demás se corren).
List<String> moverAcceso(List<String> lista, String id, int destino) {
  final de = lista.indexOf(id);
  if (de < 0 || destino < 0 || destino >= lista.length) return lista;
  return [...lista]
    ..removeAt(de)
    ..insert(destino, id);
}

/// Texto con la primera letra en mayúscula y el resto en minúscula ("MIS SALAS"
/// -> "Mis salas"), para los accesos dentro del menú.
String capitalizarTexto(String s) =>
    s.isEmpty ? s : s[0].toUpperCase() + s.substring(1).toLowerCase();

IconData iconoDeAcceso(String id) => switch (id) {
      'salas' => Icons.history,
      'cronograma' => Icons.calendar_month,
      'frases' => Icons.chat_bubble_outline,
      'repertorio' => Icons.library_music,
      _ => Icons.graphic_eq,
    };

/// El texto de un acceso: en mayúsculas para el botón del inicio, normal para
/// el menú y los ajustes.
String etiquetaDeAcceso(AppLocalizations l, String id, {bool boton = false}) {
  final t = switch (id) {
    'salas' => l.misSalas,
    'cronograma' => l.cronograma,
    'frases' => l.misFrases,
    'repertorio' => l.miRepertorio,
    _ => l.misSecuencias,
  };
  return boton ? t.toUpperCase() : capitalizarTexto(t);
}

Widget pantallaDeAcceso(String id) => switch (id) {
      'salas' => const MisSalasScreen(),
      'cronograma' => const GruposScreen(),
      'frases' => const FrasesAdminScreen(),
      'repertorio' => const MiRepertorioScreen(),
      _ => const MisSecuenciasScreen(),
    };

/// Qué accesos mandó cada persona al menú ☰, y en qué orden. Se guarda en la
/// cuenta (para que la acompañe en el celular y en la web) y también en este
/// dispositivo (para verse de inmediato y sin conexión). Es una función Pro.
class AccesosPersonales {
  static const _clave = 'accesos_menu';
  static const _claveVieja = 'accesos_en_inicio';
  static const _claveAviso = 'aviso_accesos_visto';

  static final ValueNotifier<List<String>> menu =
      ValueNotifier<List<String>>(const []);

  /// El orden de los botones que están en el inicio (los que se ven ahí son
  /// [accesosEnInicio] de [menu] y de este orden).
  static final ValueNotifier<List<String>> inicioOrden =
      ValueNotifier<List<String>>(const []);

  static const _claveInicio = 'accesos_inicio_orden';

  static bool _iguales(List<String> a, List<String> b) {
    if (a.length != b.length) return false;
    for (var i = 0; i < a.length; i++) {
      if (a[i] != b[i]) return false;
    }
    return true;
  }

  /// Lee lo guardado en este dispositivo. Quien había sacado del inicio los tres
  /// accesos con el interruptor anterior los conserva en el menú.
  static Future<void> cargar() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final guardado = prefs.getStringList(_clave);
      if (guardado != null) {
        menu.value = accesosMenuValidos(guardado);
      } else if (prefs.getBool(_claveVieja) == false) {
        menu.value = const ['frases', 'repertorio', 'secuencias'];
      }
      final orden = prefs.getStringList(_claveInicio);
      if (orden != null) inicioOrden.value = accesosMenuValidos(orden);
    } catch (_) {}
  }

  static Future<void> _guardarLocal(List<String> ids,
      [List<String>? inicio]) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setStringList(_clave, ids);
      if (inicio != null) await prefs.setStringList(_claveInicio, inicio);
    } catch (_) {}
  }

  /// El orden del inicio que dice la cuenta (si no tiene nada guardado, no se
  /// toca lo de este dispositivo).
  static void aplicarInicioDeLaCuenta(Object? crudo) {
    if (crudo is! List) return;
    final nuevo = accesosMenuValidos(crudo);
    if (_iguales(nuevo, inicioOrden.value)) return;
    inicioOrden.value = nuevo;
    _guardarLocal(menu.value, nuevo);
  }

  /// Guarda las dos listas: qué hay en el menú ☰ y el orden del inicio.
  static Future<void> guardarTodo(
      List<String> nuevoMenu, List<String> nuevoInicio) async {
    final m = accesosMenuValidos(nuevoMenu);
    final i = accesosMenuValidos(nuevoInicio);
    menu.value = m;
    inicioOrden.value = i;
    await _guardarLocal(m, i);
    try {
      if (AuthService.esUsuarioRegistrado) {
        final uid = AuthService.currentUser?.uid;
        if (uid != null) await UsuarioService.guardarAccesos(uid, m, i);
      }
    } catch (_) {}
  }

  /// Pone [id] en el inicio o en el menú, en la posición [posicion] de esa lista
  /// (antes de lo que está ahí), desde donde esté. Sirve para ordenar dentro de
  /// una lista y para pasar de una a la otra arrastrando.
  static Future<void> colocar(String id,
      {required bool enMenu, required int posicion}) {
    final r = colocarAcceso(
      inicio: accesosEnInicio(menu.value, inicioOrden.value),
      menu: menu.value,
      id: id,
      enMenu: enMenu,
      posicion: posicion,
    );
    return guardarTodo(r.menu, r.inicio);
  }

  /// Lo que dice la cuenta manda sobre lo de este dispositivo; si la cuenta
  /// todavía no tiene nada guardado, no se toca.
  static void aplicarDeLaCuenta(Object? crudo) {
    if (crudo is! List) return;
    final nuevo = accesosMenuValidos(crudo);
    if (_iguales(nuevo, menu.value)) return;
    menu.value = nuevo;
    _guardarLocal(nuevo);
  }

  /// Guarda qué hay en el menú ☰ (y su orden); el orden del inicio queda como
  /// está.
  static Future<void> guardar(List<String> nuevo) =>
      guardarTodo(nuevo, inicioOrden.value);

  static Future<void> alMenu(String id) =>
      guardar([...menu.value.where((x) => x != id), id]);

  static Future<void> alInicio(String id) =>
      guardar([...menu.value.where((x) => x != id)]);

  /// Todo como al principio: nada en el menú y el inicio en su orden de siempre.
  static Future<void> reiniciar() => guardarTodo(const [], const []);

  /// Al cerrar sesión no se arrastra el orden de la cuenta anterior.
  static Future<void> limpiarLocal() async {
    menu.value = const [];
    inicioOrden.value = const [];
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove(_clave);
      await prefs.remove(_claveVieja);
      await prefs.remove(_claveInicio);
    } catch (_) {}
  }

  static Future<bool> avisoVisto() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      return prefs.getBool(_claveAviso) ?? false;
    } catch (_) {
      return true;
    }
  }

  static Future<void> marcarAvisoVisto() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool(_claveAviso, true);
    } catch (_) {}
  }
}

/// Configuración → Pantalla de inicio: qué botones están en el inicio y cuáles
/// en el menú ☰, para devolverlos al inicio y ordenar los del menú.
class AccesosInicioScreen extends StatelessWidget {
  const AccesosInicioScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final uid = AuthService.currentUser?.uid;
    return Scaffold(
      appBar: AppBarAtras(title: Text(l.accesosInicioTitulo)),
      body: SafeArea(
        child: StreamBuilder<bool>(
          stream: uid == null
              ? const Stream<bool>.empty()
              : UsuarioService.streamEsPro(uid),
          builder: (context, snapshot) {
            final puede = kFuncionesProGratisPorAhora || snapshot.data == true;
            if (!puede) {
              return ListView(
                padding: rellenoFormulario(context),
                children: [
                  Text(l.accesosProAviso),
                  const SizedBox(height: 16),
                  FilledButton(
                      onPressed: () => Navigator.push(
                          context,
                          MaterialPageRoute(
                              builder: (_) => const PlanProScreen())),
                      child: Text(l.planPro)),
                ],
              );
            }
            return ListenableBuilder(
              listenable: Listenable.merge(
                  [AccesosPersonales.menu, AccesosPersonales.inicioOrden]),
              builder: (context, _) {
                final menu = AccesosPersonales.menu.value;
                final enInicio =
                    accesosEnInicio(menu, AccesosPersonales.inicioOrden.value);
                final anchoArrastre =
                    min(MediaQuery.sizeOf(context).width - 32, 380.0);

                Widget borde(bool candidato, Widget hijo,
                        {double alto = 0, Alignment? alinear}) =>
                    Container(
                      constraints: BoxConstraints(minHeight: alto),
                      alignment: alinear,
                      decoration: BoxDecoration(
                        border: Border(
                            top: BorderSide(
                                color: candidato
                                    ? context.acento
                                    : Colors.transparent,
                                width: 3)),
                      ),
                      child: hijo,
                    );

                // Una fila que se mantiene apretada y se arrastra, y a la vez
                // es un lugar donde soltar a otra (queda justo arriba).
                Widget fila(String id, {required bool enMenu, required int i}) {
                  final contenido = ListTile(
                    leading: Icon(iconoDeAcceso(id)),
                    title: Text(etiquetaDeAcceso(l, id)),
                    trailing: Row(mainAxisSize: MainAxisSize.min, children: [
                      IconButton(
                        tooltip: enMenu
                            ? l.accesosVolverAlInicio
                            : l.accesosMandarAlMenu,
                        icon: Icon(
                            enMenu ? Icons.arrow_back : Icons.arrow_forward),
                        onPressed: () => enMenu
                            ? AccesosPersonales.alInicio(id)
                            : AccesosPersonales.alMenu(id),
                      ),
                      Icon(Icons.drag_handle,
                          color:
                              Theme.of(context).colorScheme.onSurfaceVariant),
                    ]),
                  );
                  return DragTarget<String>(
                    onWillAcceptWithDetails: (d) =>
                        d.data != id && kAccesosDelInicio.contains(d.data),
                    onAcceptWithDetails: (d) => AccesosPersonales.colocar(
                        d.data,
                        enMenu: enMenu,
                        posicion: i),
                    builder: (context, candidatos, _) => borde(
                      candidatos.isNotEmpty,
                      LongPressDraggable<String>(
                        data: id,
                        feedback: Material(
                          elevation: 6,
                          borderRadius: BorderRadius.circular(8),
                          child:
                              SizedBox(width: anchoArrastre, child: contenido),
                        ),
                        childWhenDragging:
                            Opacity(opacity: 0.3, child: contenido),
                        child: contenido,
                      ),
                    ),
                  );
                }

                // El espacio de abajo de cada lista, para soltar al final (y,
                // si la lista está vacía, para soltar el primero).
                Widget alFinal(
                        {required bool enMenu,
                        required int n,
                        String? vacio}) =>
                    DragTarget<String>(
                      onWillAcceptWithDetails: (d) =>
                          kAccesosDelInicio.contains(d.data),
                      onAcceptWithDetails: (d) => AccesosPersonales.colocar(
                          d.data,
                          enMenu: enMenu,
                          posicion: n),
                      builder: (context, candidatos, _) => borde(
                        candidatos.isNotEmpty,
                        vacio == null
                            ? const SizedBox.shrink()
                            : Padding(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 16, vertical: 8),
                                child: Text(vacio,
                                    style:
                                        Theme.of(context).textTheme.bodySmall),
                              ),
                        alto: 44,
                        alinear: Alignment.centerLeft,
                      ),
                    );

                return ListView(
                  padding: rellenoFormulario(context),
                  children: [
                    Text(l.accesosArrastrarAyuda,
                        style: Theme.of(context).textTheme.bodySmall),
                    const SizedBox(height: 12),
                    Text(l.accesosEnElInicio,
                        style: Theme.of(context).textTheme.titleSmall),
                    for (var i = 0; i < enInicio.length; i++)
                      fila(enInicio[i], enMenu: false, i: i),
                    alFinal(
                        enMenu: false,
                        n: enInicio.length,
                        vacio: enInicio.isEmpty ? l.accesosInicioVacio : null),
                    const SizedBox(height: 8),
                    Text(l.accesosEnElMenu,
                        style: Theme.of(context).textTheme.titleSmall),
                    for (var i = 0; i < menu.length; i++)
                      fila(menu[i], enMenu: true, i: i),
                    alFinal(
                        enMenu: true,
                        n: menu.length,
                        vacio: menu.isEmpty ? l.accesosMenuVacio : null),
                    const SizedBox(height: 16),
                    Align(
                      alignment: AlignmentDirectional.centerStart,
                      child: TextButton(
                          onPressed: (menu.isEmpty &&
                                  AccesosPersonales.inicioOrden.value.isEmpty)
                              ? null
                              : AccesosPersonales.reiniciar,
                          child: Text(l.accesosVolverATodo)),
                    ),
                  ],
                );
              },
            );
          },
        ),
      ),
    );
  }
}

/// Cuánto de la pantalla de pedidos ocupan las frases; el resto es "Mis
/// últimos pedidos". La persona lo ajusta arrastrando la barrita que las
/// separa y queda guardado en este dispositivo.
class DivisionPedidos {
  static const _clave = 'division_pedidos';
  static const double minimo = 0.2;
  static const double maximo = 0.85;
  static const double inicial = 0.6;
  static final ValueNotifier<double> frases = ValueNotifier<double>(inicial);

  static double limitar(double v) => v.clamp(minimo, maximo).toDouble();

  static Future<void> cargar() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      frases.value = limitar(prefs.getDouble(_clave) ?? inicial);
    } catch (_) {}
  }

  static Future<void> guardar(double valor) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setDouble(_clave, limitar(valor));
    } catch (_) {}
  }
}

/// Un candado para los botones que son de la versión paga. Al mantenerlo
/// apretado dice "Solo app paga".
class IconoSoloPago extends StatelessWidget {
  const IconoSoloPago({super.key});

  @override
  Widget build(BuildContext context) => Tooltip(
        message: context.l10n.soloAppPaga,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: () => Navigator.push(context,
              MaterialPageRoute(builder: (_) => const PlanProScreen())),
          child: const Padding(
            padding: EdgeInsets.all(4),
            child: Icon(Icons.lock_outline, size: 18),
          ),
        ),
      );
}

/// Qué incluye el plan Pro y en qué estado está tu cuenta. Todavía no cobra:
/// el precio se define más adelante (ver BACKLOG.md). En Android no lleva
/// ningún enlace a otro medio de pago (política de Google Play).
class PlanProScreen extends StatelessWidget {
  const PlanProScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final uid = AuthService.currentUser?.uid;
    Widget beneficio(IconData icono, String texto) => Padding(
          padding: const EdgeInsets.symmetric(vertical: 8),
          child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Icon(icono, color: context.acento),
            const SizedBox(width: 12),
            Expanded(child: Text(texto, style: const TextStyle(fontSize: 15))),
          ]),
        );
    return Scaffold(
      appBar: AppBarAtras(title: Text(l.planPro)),
      body: SafeArea(
        child: ListView(
          padding: rellenoFormulario(context),
          children: [
            Icon(Icons.workspace_premium, size: 56, color: context.acento),
            const SizedBox(height: 12),
            Text(l.planProSubtitulo,
                textAlign: TextAlign.center,
                style:
                    const TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
            if (kFuncionesProGratisPorAhora) ...[
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: context.acento.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(10),
                  border:
                      Border.all(color: context.acento.withValues(alpha: 0.4)),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(Icons.celebration_outlined, color: context.acento),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(l.planProLanzamiento,
                          style: const TextStyle(fontSize: 14)),
                    ),
                  ],
                ),
              ),
            ],
            const SizedBox(height: 20),
            beneficio(Icons.library_music, l.planProRepertorio),
            beneficio(Icons.graphic_eq, l.planProSecuencias),
            beneficio(Icons.history, l.planProSalas),
            beneficio(Icons.swap_vert, l.planProTono),
            beneficio(Icons.cloud_upload_outlined, l.planProEspacio),
            const SizedBox(height: 16),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Text(l.planProPrecio,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                        fontSize: 16, fontWeight: FontWeight.bold)),
              ),
            ),
            if (uid != null)
              StreamBuilder<bool>(
                stream: UsuarioService.streamEsPro(uid),
                builder: (context, snapshot) => Padding(
                  padding: const EdgeInsets.only(top: 12),
                  child: Text(
                      snapshot.data == true
                          ? l.planProTuPlanPro
                          : l.planProTuPlanGratis,
                      textAlign: TextAlign.center,
                      style: const TextStyle(color: Colors.grey)),
                ),
              ),
            const SizedBox(height: 24),
            Text(l.planProSiempreGratis,
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 13, color: Colors.grey)),
          ],
        ),
      ),
    );
  }
}

/// Los botones de la cuenta en la pantalla de inicio (Mis salas, Cronograma,
/// Mis frases, Mi repertorio, Mis secuencias y Acceso sonidista). Con la versión
/// Pro se mantienen apretados y se arrastran al ícono ☰ para dejarlos en el
/// menú; quien no la tiene los ve siempre en el inicio, con el candado en los
/// de la app paga (mientras [kFuncionesProGratisPorAhora] sea true se ven
/// normales).
class _AccesosDeCuenta extends StatefulWidget {
  final String uid;
  const _AccesosDeCuenta({required this.uid});

  @override
  State<_AccesosDeCuenta> createState() => _AccesosDeCuentaState();
}

class _AccesosDeCuentaState extends State<_AccesosDeCuenta> {
  late final Stream<bool> _pro = UsuarioService.streamEsPro(widget.uid);
  StreamSubscription<Object?>? _cuenta;
  StreamSubscription<Object?>? _cuentaInicio;
  bool _avisoRevisado = false;

  @override
  void initState() {
    super.initState();
    _cuenta = UsuarioService.streamAccesosMenu(widget.uid)
        .listen(AccesosPersonales.aplicarDeLaCuenta, onError: (_) {});
    _cuentaInicio = UsuarioService.streamAccesosInicio(widget.uid)
        .listen(AccesosPersonales.aplicarInicioDeLaCuenta, onError: (_) {});
  }

  @override
  void dispose() {
    _cuenta?.cancel();
    _cuentaInicio?.cancel();
    super.dispose();
  }

  /// La primera vez que una cuenta Pro puede personalizar el inicio, se le
  /// cuenta cómo (después de la guía de bienvenida, para no encimar los dos).
  Future<void> _avisarSiHaceFalta() async {
    if (_avisoRevisado) return;
    _avisoRevisado = true;
    try {
      final prefs = await SharedPreferences.getInstance();
      if (!(prefs.getBool(kClaveGuiaVista) ?? false)) {
        _avisoRevisado = false;
        return;
      }
    } catch (_) {
      return;
    }
    if (await InvitacionPendiente.leer() != null) {
      _avisoRevisado = false;
      return;
    }
    if (await AccesosPersonales.avisoVisto() || !mounted) return;
    await AccesosPersonales.marcarAvisoVisto();
    if (!mounted) return;
    final l = context.l10n;
    await showDialog<void>(
      context: context,
      builder: (c) => AlertDialog(
        scrollable: true,
        icon: Icon(Icons.open_with, color: c.acento),
        title: Text(l.accesosPersonalizarTitulo),
        content: Text(l.accesosPersonalizarAviso),
        actions: [
          FilledButton(
              onPressed: () => Navigator.pop(c), child: Text(l.entendido)),
        ],
      ),
    );
  }

  void _avisoSoloPro() {
    final l = context.l10n;
    ScaffoldMessenger.of(context)
      ..clearSnackBars()
      ..showSnackBar(SnackBar(
        content: Text(l.accesosProAviso),
        action: SnackBarAction(
          label: l.planPro,
          onPressed: () => Navigator.push(context,
              MaterialPageRoute(builder: (_) => const PlanProScreen())),
        ),
      ));
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    return StreamBuilder<bool>(
      stream: _pro,
      builder: (context, snapshot) {
        final esPro = kFuncionesProGratisPorAhora || snapshot.data == true;
        // Mientras carga no se apaga el botón (evita un parpadeo); en el modo
        // lanzamiento no se apaga nunca.
        final noEsPro = !kFuncionesProGratisPorAhora &&
            snapshot.hasData &&
            snapshot.data != true;
        if (esPro) {
          WidgetsBinding.instance
              .addPostFrameCallback((_) => _avisarSiHaceFalta());
        }
        Widget boton(String id) {
          final soloPago = id == 'repertorio' || id == 'secuencias';
          final visual = Opacity(
            opacity: soloPago && noEsPro ? 0.5 : 1,
            child: OutlinedButton.icon(
              icon: Icon(iconoDeAcceso(id)),
              label: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Flexible(child: Text(etiquetaDeAcceso(l, id, boton: true))),
                  if (soloPago && noEsPro) ...[
                    const SizedBox(width: 8),
                    const IconoSoloPago(),
                  ],
                ],
              ),
              onPressed: () => Navigator.push(context,
                  MaterialPageRoute(builder: (_) => pantallaDeAcceso(id))),
              style:
                  OutlinedButton.styleFrom(padding: const EdgeInsets.all(16)),
            ),
          );
          if (!esPro) {
            return GestureDetector(
                behavior: HitTestBehavior.deferToChild,
                onLongPress: _avisoSoloPro,
                child: visual);
          }
          return LongPressDraggable<String>(
            data: id,
            feedback: Material(
              color: Colors.transparent,
              child: SizedBox(
                  width: min(MediaQuery.sizeOf(context).width - 48, 420.0),
                  child: Opacity(opacity: 0.9, child: visual)),
            ),
            childWhenDragging: Opacity(opacity: 0.3, child: visual),
            child: visual,
          );
        }

        return ListenableBuilder(
          listenable: Listenable.merge(
              [AccesosPersonales.menu, AccesosPersonales.inicioOrden]),
          builder: (context, _) {
            final ids = esPro
                ? accesosEnInicio(AccesosPersonales.menu.value,
                    AccesosPersonales.inicioOrden.value)
                : kAccesosDelInicio;
            // Con Pro cada botón también es un lugar donde soltar a otro: el que
            // se arrastra queda justo arriba. Abajo del último hay otro espacio
            // para dejarlo al final.
            Widget destino(int posicion, Widget hijo, {double alto = 0}) =>
                DragTarget<String>(
                  onWillAcceptWithDetails: (d) =>
                      kAccesosDelInicio.contains(d.data),
                  onAcceptWithDetails: (d) => AccesosPersonales.colocar(d.data,
                      enMenu: false, posicion: posicion),
                  builder: (context, candidatos, _) => Container(
                    constraints: BoxConstraints(minHeight: alto),
                    decoration: BoxDecoration(
                      border: Border(
                          top: BorderSide(
                              color: candidatos.isNotEmpty
                                  ? context.acento
                                  : Colors.transparent,
                              width: 3)),
                    ),
                    child: hijo,
                  ),
                );
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (var i = 0; i < ids.length; i++) ...[
                  if (i > 0) const SizedBox(height: 9),
                  esPro ? destino(i, boton(ids[i])) : boton(ids[i]),
                ],
                if (esPro)
                  destino(ids.length, const SizedBox.shrink(), alto: 24),
              ],
            );
          },
        );
      },
    );
  }
}

// --- ARCHIVOS COMPARTIDOS DESDE OTRAS APPS (ANDROID) ---

/// Navegador de toda la app: sirve para abrir pantallas desde fuera del árbol
/// de widgets (por ejemplo al recibir un archivo compartido).
final GlobalKey<NavigatorState> navegadorGlobal = GlobalKey<NavigatorState>();

/// Un archivo que otra app compartió con Sound Check Pro.
class ArchivoCompartido {
  final String nombre;
  final Uint8List bytes;

  /// Android no pudo leerlo o pesa más de lo permitido: solo se avisa.
  final bool ilegible;
  const ArchivoCompartido(this.nombre, this.bytes, {this.ilegible = false});
}

/// Recibe lo que otra app comparte ("Compartir → Sound Check Pro"): PDF,
/// archivos de texto y texto suelto. El lado Android es MainActivity.kt.
class ArchivosCompartidos {
  static const _canal = MethodChannel('soundcheckpro/compartir');

  /// El enlace con el que Android abrió la app (se entrega una sola vez).
  static Future<String?> tomarEnlace() async {
    if (kIsWeb) return null;
    try {
      return await _canal.invokeMethod<String>('tomarEnlace');
    } catch (_) {
      return null;
    }
  }

  /// Los archivos pendientes, que se entregan una sola vez.
  static Future<List<ArchivoCompartido>> tomar() async {
    if (kIsWeb) return const [];
    try {
      final r = await _canal.invokeMethod<List<dynamic>>('tomarArchivos');
      return [
        for (final e in r ?? const [])
          ArchivoCompartido((e as Map)['nombre'] as String,
              Uint8List.fromList((e['bytes'] as List).cast<int>()),
              ilegible: e['ilegible'] == true)
      ];
    } catch (_) {
      return const [];
    }
  }
}

/// Mientras la app está abierta, atiende lo que le comparten: al arrancar y
/// cada vez que Android avisa que llegó algo nuevo, abre "Mi repertorio" con
/// esos archivos para subirlos.
class EscuchaCompartidos extends StatefulWidget {
  final Widget child;
  const EscuchaCompartidos({super.key, required this.child});

  @override
  State<EscuchaCompartidos> createState() => _EscuchaCompartidosState();
}

class _EscuchaCompartidosState extends State<EscuchaCompartidos> {
  @override
  void initState() {
    super.initState();
    if (kIsWeb) return;
    ArchivosCompartidos._canal.setMethodCallHandler((llamada) async {
      if (llamada.method == 'hayArchivos') await _atender();
      if (llamada.method == 'hayEnlace') await _atenderEnlace();
    });
    // Después del primer cuadro, cuando la app ya eligió su pantalla inicial.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      Future.delayed(const Duration(milliseconds: 1500), () async {
        await _atenderEnlace();
        await _atender();
      });
    });
  }

  Future<void> _atenderEnlace() async {
    final enlace = await ArchivosCompartidos.tomarEnlace();
    final uri = enlace == null ? null : Uri.tryParse(enlace);
    final codigo = uri == null ? null : codigoDeInvitacionDesdeUri(uri);
    if (codigo == null) return;
    await InvitacionPendiente.guardar(codigo);
    await InvitacionPendiente.abrirSiHay();
  }

  Future<void> _atender() async {
    // Sin el correo verificado no se abre nada: quedan pendientes.
    if (AuthService.correoSinVerificar) return;
    final todos = await ArchivosCompartidos.tomar();
    if (todos.isEmpty) return;
    final contexto = navegadorGlobal.currentContext;
    for (final a in todos.where((a) => a.ilegible)) {
      if (contexto != null && contexto.mounted) {
        ScaffoldMessenger.maybeOf(contexto)?.showSnackBar(SnackBar(
            content: Text(L10n.t.archivoCompartidoIlegible(a.nombre))));
      }
    }
    final archivos = todos.where((a) => !a.ilegible).toList();
    if (archivos.isEmpty) return;
    navegadorGlobal.currentState?.push(MaterialPageRoute(
        builder: (_) => MiRepertorioScreen(compartidos: archivos)));
  }

  @override
  Widget build(BuildContext context) => widget.child;
}

// --- PRIMERA VEZ GUIADA Y ESTADOS VACÍOS ---

/// Clave donde se recuerda que la persona ya vio la guía de bienvenida.
const String kClaveGuiaVista = 'guia_primera_vez_vista';

/// Guía de bienvenida: cuatro tarjetas que se deslizan (qué es la app, cómo la
/// usa un músico, cómo la usa el sonidista y qué se guarda con una cuenta). Se
/// muestra sola la primera vez que se llega al menú principal y se puede volver
/// a abrir desde el menú ("Cómo funciona").
Future<void> mostrarGuiaDeBienvenida(BuildContext context) => showDialog<void>(
      context: context,
      builder: (_) => const _GuiaTarjetasDialog(),
    );

class _GuiaTarjetasDialog extends StatefulWidget {
  const _GuiaTarjetasDialog();

  @override
  State<_GuiaTarjetasDialog> createState() => _GuiaTarjetasDialogState();
}

class _GuiaTarjetasDialogState extends State<_GuiaTarjetasDialog> {
  final PageController _pagina = PageController();
  int _actual = 0;

  @override
  void dispose() {
    _pagina.dispose();
    super.dispose();
  }

  void _siguiente() => _pagina.nextPage(
      duration: const Duration(milliseconds: 250), curve: Curves.easeOut);

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final tarjetas = <({IconData icono, String titulo, String texto})>[
      (icono: Icons.graphic_eq, titulo: l.guiaT1Titulo, texto: l.guiaT1Texto),
      (icono: Icons.music_note, titulo: l.guiaT2Titulo, texto: l.guiaT2Texto),
      (icono: Icons.tune, titulo: l.guiaT3Titulo, texto: l.guiaT3Texto),
      (
        icono: Icons.library_music,
        titulo: l.guiaT4Titulo,
        texto: l.guiaT4Texto
      ),
    ];
    final ultima = _actual == tarjetas.length - 1;
    return Dialog(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 420),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 24, 20, 12),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              SizedBox(
                height: 250,
                child: PageView(
                  controller: _pagina,
                  onPageChanged: (i) => setState(() => _actual = i),
                  children: [
                    for (final t in tarjetas)
                      SingleChildScrollView(
                        child: Column(
                          children: [
                            Icon(t.icono, size: 56, color: context.acento),
                            const SizedBox(height: 16),
                            Text(t.titulo,
                                textAlign: TextAlign.center,
                                style: Theme.of(context).textTheme.titleLarge),
                            const SizedBox(height: 12),
                            Text(t.texto, textAlign: TextAlign.center),
                          ],
                        ),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: 8),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  for (var i = 0; i < tarjetas.length; i++)
                    AnimatedContainer(
                      duration: const Duration(milliseconds: 200),
                      margin: const EdgeInsets.symmetric(horizontal: 4),
                      width: i == _actual ? 20 : 8,
                      height: 8,
                      decoration: BoxDecoration(
                        color: i == _actual
                            ? context.acento
                            : Theme.of(context)
                                .colorScheme
                                .onSurface
                                .withValues(alpha: 0.25),
                        borderRadius: BorderRadius.circular(4),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 8),
              Wrap(
                alignment: WrapAlignment.spaceBetween,
                crossAxisAlignment: WrapCrossAlignment.center,
                runSpacing: 4,
                children: [
                  Opacity(
                    opacity: ultima ? 0 : 1,
                    child: TextButton(
                        onPressed: ultima ? null : () => Navigator.pop(context),
                        child: Text(l.guiaSaltar)),
                  ),
                  FilledButton(
                      onPressed:
                          ultima ? () => Navigator.pop(context) : _siguiente,
                      child: Text(ultima ? l.entendido : l.guiaSiguiente)),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Cómo instalar la web como app en el celular (en iPhone no hay un botón
/// automático: hay que usar "Agregar a pantalla de inicio" de Safari).
Future<void> mostrarComoInstalar(BuildContext context) => showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        scrollable: true,
        title: Text(context.l10n.instalarAppTitulo),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(context.l10n.instalarIphone),
            const SizedBox(height: 12),
            Text(context.l10n.instalarAndroid),
          ],
        ),
        actions: [
          FilledButton(
              onPressed: () => Navigator.pop(context),
              child: Text(context.l10n.entendido)),
        ],
      ),
    );

/// Muestra la guía de bienvenida una sola vez, la primera vez que se abre el
/// menú principal con sesión (o como invitado).
class GuiaPrimeraVez extends StatefulWidget {
  final Widget child;
  const GuiaPrimeraVez({super.key, required this.child});

  @override
  State<GuiaPrimeraVez> createState() => _GuiaPrimeraVezState();
}

class _GuiaPrimeraVezState extends State<GuiaPrimeraVez> {
  @override
  void initState() {
    super.initState();
    () async {
      // Con una invitación abierta no se le encima nada: queda para después.
      if (await InvitacionPendiente.leer() != null) return;
      await _mostrarSiHaceFalta();
      if (!mounted) return;
      await preguntarEstadisticasSiHaceFalta(context);
    }();
  }

  Future<void> _mostrarSiHaceFalta() async {
    try {
      // En el arranque en frío currentUser todavía es null: Firebase restaura
      // la sesión un instante después y el StreamBuilder vuelve a construir,
      // pero initState no se ejecuta otra vez. Sin esperar, la guía se marcaba
      // solo en el dispositivo y reaparecía al reiniciar aunque la cuenta ya
      // la hubiera visto en otro celular.
      if (AuthService.currentUser == null) {
        try {
          await AuthService.authStateChanges().first.timeout(
                const Duration(seconds: 5),
                onTimeout: () => null,
              );
        } catch (_) {}
      }
      final prefs = await SharedPreferences.getInstance();
      if (prefs.getBool(kClaveGuiaVista) ?? false) return;
      // Con cuenta, la guía vista queda guardada en la cuenta: si ya la vio en
      // otro momento o en otro celular, no se vuelve a mostrar.
      final uid =
          AuthService.esUsuarioRegistrado ? AuthService.currentUser?.uid : null;
      if (uid != null && await UsuarioService.guiaVistaEnCuenta(uid)) {
        await prefs.setBool(kClaveGuiaVista, true);
        return;
      }
      await prefs.setBool(kClaveGuiaVista, true);
      if (uid != null) await UsuarioService.marcarGuiaVistaEnCuenta(uid);
    } catch (_) {
      return; // sin almacenamiento no se insiste
    }
    if (!mounted) return;
    await mostrarGuiaDeBienvenida(context);
    // Después de la guía, y solo esta vez: ¿qué quiere hacer hoy?
    if (!mounted) return;
    await mostrarTarjetasDeInicio(context);
  }

  @override
  Widget build(BuildContext context) => widget.child;
}

/// Las tres tarjetas "¿Qué querés hacer hoy?": se muestran una sola vez, justo
/// después de la guía de bienvenida de la primera vez, y llevan directo a lo
/// que la persona quiere hacer. Quien cierra sin elegir ve el inicio de siempre.
Future<void> mostrarTarjetasDeInicio(BuildContext context) async {
  final eleccion = await showModalBottomSheet<String>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (c) {
      final l = c.l10n;
      Widget tarjeta(String id, IconData icono, String titulo, String sub) =>
          Card(
            margin: const EdgeInsets.only(bottom: 10),
            child: ListTile(
              contentPadding:
                  const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
              leading: Icon(icono, size: 30, color: c.acento),
              title: Text(titulo,
                  style: const TextStyle(fontWeight: FontWeight.w600)),
              subtitle: Text(sub),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => Navigator.pop(c, id),
            ),
          );
      return SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(l.inicioTarjetasTitulo,
                  textAlign: TextAlign.center,
                  style: Theme.of(c).textTheme.titleLarge),
              const SizedBox(height: 14),
              tarjeta('musico', Icons.mic_external_on, l.tarjetaMusicoTitulo,
                  l.tarjetaMusicoSub),
              tarjeta('sonidista', Icons.tune, l.tarjetaSonidistaTitulo,
                  l.tarjetaSonidistaSub),
              tarjeta('grupo', Icons.calendar_month, l.tarjetaGrupoTitulo,
                  l.tarjetaGrupoSub),
              tarjeta('ejemplo', Icons.school_outlined, l.ejemploTitulo,
                  l.ejemploTarjetaSub),
              TextButton(
                  onPressed: () => Navigator.pop(c),
                  child: Text(l.tarjetasAhoraNo)),
            ],
          ),
        ),
      );
    },
  );
  if (eleccion == null || !context.mounted) return;
  final Widget destino = switch (eleccion) {
    'musico' => const UnirmeSalaScreen(),
    'sonidista' => const CrearSalaScreen(),
    'ejemplo' => const SalaEjemploScreen(),
    _ => const GruposScreen(),
  };
  await Navigator.push(context, MaterialPageRoute(builder: (_) => destino));
}

/// Sala de ejemplo: una práctica guiada para quien recién llega. Funciona toda
/// en el celular (no usa el servidor): se elige Más o Menos, qué cambiar, y se
/// ve cómo respondería el sonidista. Nada se envía a nadie.
class SalaEjemploScreen extends StatefulWidget {
  const SalaEjemploScreen({super.key});

  @override
  State<SalaEjemploScreen> createState() => _SalaEjemploScreenState();
}

class _SalaEjemploScreenState extends State<SalaEjemploScreen> {
  bool? _mas; // true = Más, false = Menos, null = todavía no eligió
  String? _pedido; // el pedido ya enviado (simulado)
  bool _respondido = false;
  int _tanda = 0; // invalida respuestas pendientes al reiniciar

  void _elegirCosa(String cosa) {
    final l = context.l10n;
    final modo = (_mas ?? true) ? l.modoMas : l.modoMenos;
    final tanda = _tanda;
    setState(() {
      _pedido = '$modo ${cosa.toLowerCase()}';
      _respondido = false;
    });
    Future.delayed(const Duration(milliseconds: 1200), () {
      if (mounted && tanda == _tanda) {
        setState(() => _respondido = true);
        EstadisticasService.evento('ejemplo_completado');
      }
    });
  }

  void _reiniciar() => setState(() {
        _tanda++;
        _mas = null;
        _pedido = null;
        _respondido = false;
      });

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final paso = _pedido != null
        ? (_respondido ? l.ejemploFin : l.ejemploPaso3)
        : (_mas == null ? l.ejemploPaso1 : l.ejemploPaso2);
    final cosas = [l.cronoInstVoz, l.cronoInstGuitarra, l.cronoInstTeclado];
    return Scaffold(
      appBar: AppBarAtras(title: Text(l.ejemploTitulo)),
      body: SafeArea(
        child: ListView(
          padding: rellenoFormulario(context),
          children: [
            Card(
              color: context.acento.withValues(alpha: 0.15),
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Row(children: [
                  Icon(Icons.info_outline, color: context.acento),
                  const SizedBox(width: 10),
                  Expanded(child: Text(l.ejemploAviso)),
                ]),
              ),
            ),
            const SizedBox(height: 16),
            Row(children: [
              Expanded(
                child: (_mas == true)
                    ? FilledButton.icon(
                        onPressed: () => setState(() => _mas = true),
                        icon: const Icon(Icons.arrow_upward),
                        label: Text(l.modoMas))
                    : OutlinedButton.icon(
                        onPressed: () => setState(() => _mas = true),
                        icon: const Icon(Icons.arrow_upward),
                        label: Text(l.modoMas)),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: (_mas == false)
                    ? FilledButton.icon(
                        onPressed: () => setState(() => _mas = false),
                        icon: const Icon(Icons.arrow_downward),
                        label: Text(l.modoMenos))
                    : OutlinedButton.icon(
                        onPressed: () => setState(() => _mas = false),
                        icon: const Icon(Icons.arrow_downward),
                        label: Text(l.modoMenos)),
              ),
            ]),
            const SizedBox(height: 12),
            Wrap(spacing: 8, runSpacing: 8, children: [
              for (final c in cosas)
                OutlinedButton(
                    onPressed: _mas == null ? null : () => _elegirCosa(c),
                    child: Text(c)),
            ]),
            const SizedBox(height: 24),
            Center(
                child: Text(l.misUltimosPedidos,
                    style: Theme.of(context).textTheme.labelMedium)),
            const SizedBox(height: 8),
            if (_pedido != null) ...[
              Text(_pedido!),
              if (_respondido)
                Text(l.ejemploRespuesta,
                    style: TextStyle(
                        color: context.acento, fontWeight: FontWeight.bold)),
            ],
            const SizedBox(height: 24),
            Center(child: Text(paso, textAlign: TextAlign.center)),
            if (_respondido) ...[
              const SizedBox(height: 16),
              FilledButton(
                  onPressed: () => Navigator.pushReplacement(
                      context,
                      MaterialPageRoute(
                          builder: (_) => const UnirmeSalaScreen())),
                  child: Text(l.ejemploBotonReal)),
              TextButton(onPressed: _reiniciar, child: Text(l.ejemploRepetir)),
            ],
          ],
        ),
      ),
    );
  }
}

/// Ayuda de una pantalla: para qué sirve y hasta tres pasos. No se abre sola:
/// la abre quien toca el "?" de la barra.
class AyudaPantalla {
  final String titulo;
  final String intro;
  final List<String> pasos;
  const AyudaPantalla(this.titulo, this.intro, this.pasos);
}

Future<void> mostrarAyuda(BuildContext context, AyudaPantalla a) =>
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (c) => SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(a.titulo, style: Theme.of(c).textTheme.titleLarge),
              const SizedBox(height: 4),
              Text(a.intro, style: Theme.of(c).textTheme.bodyMedium),
              const SizedBox(height: 14),
              for (var i = 0; i < a.pasos.length; i++)
                Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      CircleAvatar(
                        radius: 12,
                        backgroundColor: c.acento,
                        child: Text('${i + 1}',
                            style: const TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
                                color: Colors.black)),
                      ),
                      const SizedBox(width: 12),
                      Expanded(child: Text(a.pasos[i])),
                    ],
                  ),
                ),
              const SizedBox(height: 6),
              Align(
                alignment: Alignment.centerRight,
                child: FilledButton(
                    onPressed: () => Navigator.pop(c),
                    child: Text(c.l10n.entendido)),
              ),
            ],
          ),
        ),
      ),
    );

/// Una tarjeta que aparece arriba de la pantalla unos segundos, encima de
/// cualquier pantalla (también de un cifrado o un PDF abiertos). Va pegada al
/// borde de arriba, sobre la barra, para no tapar la letra ni los acordes; se
/// va sola o al tocarla.
class AvisoSuperior {
  static OverlayEntry? _entrada;
  static Timer? _reloj;

  static void mostrar(String etiqueta, String texto,
      {Duration duracion = const Duration(seconds: 5)}) {
    final overlay = navegadorGlobal.currentState?.overlay;
    if (overlay == null) return;
    quitar();
    _entrada = OverlayEntry(
        builder: (context) => _TarjetaAvisoSuperior(
            etiqueta: etiqueta, texto: texto, alTocar: quitar));
    overlay.insert(_entrada!);
    _reloj = Timer(duracion, quitar);
  }

  static void quitar() {
    _reloj?.cancel();
    _reloj = null;
    _entrada?.remove();
    _entrada = null;
  }
}

class _TarjetaAvisoSuperior extends StatelessWidget {
  final String etiqueta;
  final String texto;
  final VoidCallback alTocar;
  const _TarjetaAvisoSuperior(
      {required this.etiqueta, required this.texto, required this.alTocar});

  @override
  Widget build(BuildContext context) {
    final arriba = MediaQuery.paddingOf(context).top;
    return Positioned(
      top: arriba + 4,
      left: 8,
      right: 8,
      child: TweenAnimationBuilder<double>(
        tween: Tween(begin: 0, end: 1),
        duration: const Duration(milliseconds: 220),
        curve: Curves.easeOut,
        builder: (context, t, hijo) => Opacity(
          opacity: t,
          child: Transform.translate(
              offset: Offset(0, -16 * (1 - t)), child: hijo),
        ),
        child: Material(
          color: const Color(0xFF1B3A44),
          elevation: 6,
          borderRadius: BorderRadius.circular(12),
          child: InkWell(
            borderRadius: BorderRadius.circular(12),
            onTap: alTocar,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: const Color(0xFF22D3EE), width: 0.8),
              ),
              child: Row(children: [
                const Icon(Icons.headset_mic,
                    color: Color(0xFF22D3EE), size: 22),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(etiqueta,
                          style: const TextStyle(
                              color: Color(0xFF22D3EE), fontSize: 11)),
                      Text(texto,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                              color: Colors.white,
                              fontSize: 14,
                              fontWeight: FontWeight.w600)),
                    ],
                  ),
                ),
              ]),
            ),
          ),
        ),
      ),
    );
  }
}

/// La barra de arriba de las pantallas: igual que [AppBar], pero el botón para
/// volver dice "Atrás" en vez de ser solo una flecha. Si la pantalla trae su
/// propio botón a la izquierda ([leading]), se respeta.
class AppBarAtras extends StatelessWidget implements PreferredSizeWidget {
  final Widget? title;
  final List<Widget>? actions;
  final PreferredSizeWidget? bottom;
  final Widget? leading;
  final bool? centerTitle;
  final Color? backgroundColor;
  final Color? foregroundColor;
  final double? elevation;
  final double? toolbarHeight;

  const AppBarAtras({
    super.key,
    this.title,
    this.actions,
    this.bottom,
    this.leading,
    this.centerTitle,
    this.backgroundColor,
    this.foregroundColor,
    this.elevation,
    this.toolbarHeight,
  });

  @override
  Size get preferredSize => Size.fromHeight(
      (toolbarHeight ?? kToolbarHeight) + (bottom?.preferredSize.height ?? 0));

  @override
  Widget build(BuildContext context) {
    final puedeVolver =
        leading == null && (ModalRoute.of(context)?.canPop ?? false);
    return AppBar(
      title: title,
      actions: actions,
      bottom: bottom,
      centerTitle: centerTitle,
      backgroundColor: backgroundColor,
      foregroundColor: foregroundColor,
      elevation: elevation,
      toolbarHeight: toolbarHeight,
      automaticallyImplyLeading: false,
      leadingWidth: puedeVolver ? 104 : null,
      leading: leading ??
          (puedeVolver
              ? Align(
                  alignment: AlignmentDirectional.centerStart,
                  child: TextButton.icon(
                    onPressed: () => Navigator.maybePop(context),
                    icon: const Icon(Icons.arrow_back, size: 22),
                    label: Text(context.l10n.atras),
                    style: TextButton.styleFrom(
                      foregroundColor: foregroundColor ??
                          Theme.of(context).appBarTheme.foregroundColor ??
                          Theme.of(context).colorScheme.onSurface,
                      padding: const EdgeInsets.symmetric(horizontal: 8),
                      textStyle: const TextStyle(fontSize: 15),
                    ),
                  ),
                )
              : null),
    );
  }
}

/// El "?" de la barra de una pantalla: abre su ayuda.
class BotonAyuda extends StatelessWidget {
  final AyudaPantalla Function(AppLocalizations l) ayuda;
  const BotonAyuda(this.ayuda, {super.key});

  @override
  Widget build(BuildContext context) => IconButton(
        icon: const Icon(Icons.help_outline),
        tooltip: context.l10n.ayudaDeEstaPantalla,
        onPressed: () => mostrarAyuda(context, ayuda(context.l10n)),
      );
}

AyudaPantalla ayudaSala(AppLocalizations l) => AyudaPantalla(l.ayudaSalaTitulo,
    l.ayudaSalaIntro, [l.ayudaSalaPaso1, l.ayudaSalaPaso2, l.ayudaSalaPaso3]);
AyudaPantalla ayudaConsola(AppLocalizations l) => AyudaPantalla(
    l.ayudaConsolaTitulo,
    l.ayudaConsolaIntro,
    [l.ayudaConsolaPaso1, l.ayudaConsolaPaso2, l.ayudaConsolaPaso3]);
AyudaPantalla ayudaRepertorio(AppLocalizations l) => AyudaPantalla(
    l.ayudaRepertorioTitulo,
    l.ayudaRepertorioIntro,
    [l.ayudaRepertorioPaso1, l.ayudaRepertorioPaso2, l.ayudaRepertorioPaso3]);
AyudaPantalla ayudaSecuencias(AppLocalizations l) => AyudaPantalla(
    l.ayudaSecuenciasTitulo,
    l.ayudaSecuenciasIntro,
    [l.ayudaSecuenciasPaso1, l.ayudaSecuenciasPaso2, l.ayudaSecuenciasPaso3]);
AyudaPantalla ayudaCronogramaLista(AppLocalizations l) =>
    AyudaPantalla(l.ayudaCronogramaListaTitulo, l.ayudaCronogramaListaIntro, [
      l.ayudaCronogramaListaPaso1,
      l.ayudaCronogramaListaPaso2,
      l.ayudaCronogramaListaPaso3
    ]);
AyudaPantalla ayudaGrupo(AppLocalizations l) => AyudaPantalla(
    l.ayudaGrupoTitulo,
    l.ayudaGrupoIntro,
    [l.ayudaGrupoPaso1, l.ayudaGrupoPaso2, l.ayudaGrupoPaso3]);

/// La primera vez que alguien entra a una sala: dos pasos para mandar su
/// primer pedido. Una sola vez (recordado en el celular y en la cuenta).
Future<void> mostrarPistaDeLaSala(BuildContext context) async {
  if (!await UsuarioService.esPrimeraVez('pista_sala_vista')) return;
  if (!context.mounted) return;
  final l = context.l10n;
  await showDialog<void>(
    context: context,
    builder: (c) => AlertDialog(
      scrollable: true,
      icon: Icon(Icons.touch_app, color: c.acento),
      title: Text(l.pistaSalaTitulo),
      content: Text(l.pistaSalaTexto),
      actions: [
        FilledButton(
            onPressed: () => Navigator.pop(c), child: Text(l.entendido)),
      ],
    ),
  );
}

/// Pantalla vacía con un ícono, un título, una ayuda corta y, si corresponde,
/// el botón que lleva a hacer lo que falta.
class EstadoVacio extends StatelessWidget {
  final IconData icono;
  final String titulo;
  final String? ayuda;
  final String? textoBoton;
  final VoidCallback? alTocarBoton;
  const EstadoVacio({
    super.key,
    required this.icono,
    required this.titulo,
    this.ayuda,
    this.textoBoton,
    this.alTocarBoton,
  });

  @override
  Widget build(BuildContext context) => Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icono,
                  size: 56, color: context.acento.withValues(alpha: 0.7)),
              const SizedBox(height: 16),
              Text(titulo,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                      fontSize: 18, fontWeight: FontWeight.w600)),
              if (ayuda != null) ...[
                const SizedBox(height: 8),
                Text(ayuda!,
                    textAlign: TextAlign.center,
                    style: const TextStyle(fontSize: 14, color: Colors.grey)),
              ],
              if (textoBoton != null && alTocarBoton != null) ...[
                const SizedBox(height: 20),
                FilledButton.icon(
                  icon: const Icon(Icons.upload_file),
                  label: Text(textoBoton!),
                  onPressed: alTocarBoton,
                ),
              ],
            ],
          ),
        ),
      );
}

// --- SELECTOR DE IDENTIDAD DE COLOR ---

/// Menú hamburguesa de la barra superior. Con cuenta registrada: los accesos
/// que la persona mandó al menú desde el inicio (con Pro, en el orden que
/// eligió y reordenables arrastrando), Plan Pro, Configuración, Cómo funciona,
/// Política de privacidad y Cerrar sesión. Sin cuenta: solo Configuración. Con
/// Pro también es el destino al que se arrastran los botones del inicio.
class MenuHamburguesa extends StatefulWidget {
  final Color? colorIcono;
  final bool conCuenta;
  final VoidCallback? alSalir;

  const MenuHamburguesa(
      {super.key, this.colorIcono, this.conCuenta = false, this.alSalir});

  @override
  State<MenuHamburguesa> createState() => _MenuHamburguesaState();
}

class _MenuHamburguesaState extends State<MenuHamburguesa> {
  late final Stream<bool>? _pro =
      widget.conCuenta && AuthService.currentUser?.uid != null
          ? UsuarioService.streamEsPro(AuthService.currentUser!.uid)
          : null;

  // El menú es un MenuAnchor (y no un PopupMenuButton) porque no es una ruta
  // de navegación: mientras está abierto la pantalla de atrás sigue viva, y así
  // un botón del menú se puede arrastrar hacia afuera, al inicio.
  final MenuController _controlador = MenuController();

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<bool>(
      future:
          widget.conCuenta ? ProGratisService.soyAdmin() : Future.value(false),
      builder: (context, admin) => StreamBuilder<bool>(
        stream: _pro,
        builder: (context, pro) => ValueListenableBuilder<List<String>>(
          valueListenable: AccesosPersonales.menu,
          builder: (context, menu, _) => _menu(context, admin.data == true,
              kFuncionesProGratisPorAhora || pro.data == true, menu),
        ),
      ),
    );
  }

  /// Lo que pasa al elegir algo del menú (el menú se cierra antes).
  void _elegir(String valor) {
    _controlador.close();
    if (!mounted) return;
    Widget? pantalla = valor.startsWith('acc:')
        ? pantallaDeAcceso(valor.substring(4))
        : switch (valor) {
            'progratis' => const ProGratisScreen(),
            'plan' => const PlanProScreen(),
            'inicio' => const AccesosInicioScreen(),
            'colores' => const PaletaPickerScreen(),
            'idioma' => const IdiomaPickerScreen(),
            'alertas' => const AlertasScreen(),
            'estadisticas' => const EstadisticasScreen(),
            'eliminar' => const EliminarCuentaScreen(),
            'acerca' => const AcercaDeScreen(),
            'ejemplo' => const SalaEjemploScreen(),
            _ => null,
          };
    if (pantalla != null) {
      Navigator.push(context, MaterialPageRoute(builder: (_) => pantalla));
    } else if (valor == 'salir') {
      widget.alSalir?.call();
    } else if (valor == 'privacidad') {
      abrirPoliticaPrivacidad(context);
    } else if (valor == 'guia') {
      mostrarGuiaDeBienvenida(context);
    } else if (valor == 'instalar') {
      mostrarComoInstalar(context);
    }
  }

  Widget _item(String valor, String texto) => MenuItemButton(
        onPressed: () => _elegir(valor),
        child: Text(texto),
      );

  Widget _menu(
      BuildContext context, bool esAdmin, bool esPro, List<String> menu) {
    final conCuenta = widget.conCuenta;
    final enMenu = conCuenta && esPro ? menu : const <String>[];
    final boton = MenuAnchor(
      controller: _controlador,
      alignmentOffset: const Offset(0, 4),
      builder: (context, controlador, _) => IconButton(
        icon: Icon(Icons.menu, color: widget.colorIcono),
        tooltip: MaterialLocalizations.of(context).showMenuTooltip,
        onPressed: () =>
            controlador.isOpen ? controlador.close() : controlador.open(),
      ),
      menuChildren: [
        if (conCuenta) ...[
          if (enMenu.isNotEmpty)
            _EntradaAccesosMenu(
                ids: enMenu, alElegir: _elegir, alCerrar: _controlador.close),
          _item('plan', context.l10n.planPro),
          if (esAdmin) _item('progratis', context.l10n.proGratisTitulo),
        ],
        _ItemConfiguracion(conCuenta: conCuenta, alElegir: _elegir),
        _item('guia', context.l10n.comoFunciona),
        _item('ejemplo', context.l10n.ejemploTitulo),
        _item('privacidad', context.l10n.politicaDePrivacidad),
        _item('acerca', context.l10n.acercaDe),
        if (kIsWeb) _item('instalar', context.l10n.instalarApp),
        if (conCuenta) _item('salir', context.l10n.cerrarSesion),
      ],
    );
    if (!conCuenta) return boton;
    // Con Pro, el ícono es el destino de los botones que se arrastran del inicio.
    return DragTarget<String>(
      onWillAcceptWithDetails: (d) =>
          esPro && kAccesosDelInicio.contains(d.data),
      onAcceptWithDetails: (d) => AccesosPersonales.alMenu(d.data),
      builder: (context, candidatos, _) => AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          border: Border.all(
              color:
                  candidatos.isNotEmpty ? context.acento : Colors.transparent,
              width: 2),
        ),
        child: boton,
      ),
    );
  }
}

/// Los accesos que la persona mandó al menú ☰, uno debajo del otro. Se tocan
/// para abrirlos y, manteniéndolos apretados, se arrastran para ordenarlos.
class _EntradaAccesosMenu extends StatefulWidget {
  final List<String> ids;

  /// Elegir algo del menú (abrir una pantalla): recibe "acc:" + el acceso.
  final void Function(String valor) alElegir;

  /// Cierra el menú.
  final VoidCallback alCerrar;
  const _EntradaAccesosMenu(
      {required this.ids, required this.alElegir, required this.alCerrar});

  @override
  State<_EntradaAccesosMenu> createState() => _EntradaAccesosMenuState();
}

class _EntradaAccesosMenuState extends State<_EntradaAccesosMenu> {
  late List<String> _ids = [...widget.ids];

  void _soltar(String arrastrado, int destino) {
    final nuevo = moverAcceso(_ids, arrastrado, destino);
    if (mounted) setState(() => _ids = nuevo);
    AccesosPersonales.guardar(nuevo);
  }

  bool _menuCerrado = false;

  /// Mientras se arrastra un botón dentro del menú se puede ordenar ahí mismo;
  /// en cuanto el dedo sale del menú, este se cierra y el arrastre sigue por el
  /// inicio, donde se puede soltar entre los botones para sacarlo del menú.
  void _alMoverArrastre(DragUpdateDetails d) {
    if (_menuCerrado || !mounted) return;
    // El rectángulo del menú entero (el panel de Material que lo contiene); si
    // no se encuentra, el de esta lista con un margen.
    final panel = context.findAncestorRenderObjectOfType<RenderPhysicalShape>();
    final propia = context.findRenderObject();
    Rect? menu;
    if (panel != null && panel.attached && panel.hasSize) {
      menu = panel.localToGlobal(Offset.zero) & panel.size;
    } else if (propia is RenderBox && propia.attached && propia.hasSize) {
      menu = (propia.localToGlobal(Offset.zero) & propia.size).inflate(24);
    }
    if (menu == null || menu.inflate(8).contains(d.globalPosition)) return;
    _menuCerrado = true;
    widget.alCerrar();
  }

  Widget _fila(BuildContext context, String id, {required bool asa}) {
    final l = context.l10n;
    return ConstrainedBox(
      constraints: const BoxConstraints(minWidth: 220),
      child: InkWell(
        onTap: () => widget.alElegir('acc:$id'),
        child: Container(
          height: kMinInteractiveDimension,
          padding: const EdgeInsetsDirectional.only(start: 12, end: 8),
          child: Row(
            children: [
              Icon(iconoDeAcceso(id), size: 20),
              const SizedBox(width: 12),
              Expanded(child: Text(etiquetaDeAcceso(l, id))),
              if (asa) ...[
                // Sacarlo del menú y devolverlo al inicio (al final de sus botones).
                InkResponse(
                  radius: 18,
                  onTap: () {
                    AccesosPersonales.alInicio(id);
                    widget.alCerrar();
                  },
                  child: Tooltip(
                    message: l.accesosVolverAlInicio,
                    child: Icon(Icons.arrow_back,
                        size: 20,
                        color: Theme.of(context).colorScheme.onSurfaceVariant),
                  ),
                ),
                const SizedBox(width: 10),
                Icon(Icons.drag_handle,
                    size: 20,
                    color: Theme.of(context).colorScheme.onSurfaceVariant),
              ],
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding:
              const EdgeInsetsDirectional.only(start: 12, top: 6, bottom: 4),
          child: Text(l.accesosTusAccesos,
              style: TextStyle(
                  fontSize: 12,
                  color: Theme.of(context).colorScheme.onSurfaceVariant)),
        ),
        for (var i = 0; i < _ids.length; i++)
          DragTarget<String>(
            onWillAcceptWithDetails: (d) =>
                d.data != _ids[i] && _ids.contains(d.data),
            onAcceptWithDetails: (d) => _soltar(d.data, i),
            builder: (context, candidatos, _) => Container(
              decoration: BoxDecoration(
                border: Border(
                    top: BorderSide(
                        color: candidatos.isNotEmpty
                            ? context.acento
                            : Colors.transparent,
                        width: 2)),
              ),
              child: LongPressDraggable<String>(
                data: _ids[i],
                onDragUpdate: _alMoverArrastre,
                feedback: Material(
                  elevation: 6,
                  borderRadius: BorderRadius.circular(8),
                  child: SizedBox(
                      width: 240, child: _fila(context, _ids[i], asa: true)),
                ),
                childWhenDragging: Opacity(
                    opacity: 0.3, child: _fila(context, _ids[i], asa: true)),
                child: _fila(context, _ids[i], asa: true),
              ),
            ),
          ),
      ],
    );
  }
}

/// "Configuración" dentro del menú hamburguesa: al tocarla se despliegan
/// debajo "Colores" e "Idioma" (con animación y una flecha que indica si
/// está abierta). Al elegir una, el menú se cierra devolviendo 'colores' o
/// 'idioma' (lo resuelve MenuHamburguesa.onSelected).
class _ItemConfiguracion extends StatefulWidget {
  /// Con cuenta real se agrega "Eliminar mi cuenta" dentro del desplegable.
  final bool conCuenta;

  /// Lo que pasa al elegir una opción (cierra el menú y abre esa pantalla).
  final void Function(String valor) alElegir;

  const _ItemConfiguracion({this.conCuenta = false, required this.alElegir});

  @override
  State<_ItemConfiguracion> createState() => _ItemConfiguracionState();
}

class _ItemConfiguracionState extends State<_ItemConfiguracion> {
  bool _abierto = false;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final color = Theme.of(context).colorScheme.primary;
    Widget opcion(String valor, String texto, {Color? colorTexto}) => InkWell(
          onTap: () => widget.alElegir(valor),
          child: Container(
            height: kMinInteractiveDimension,
            alignment: AlignmentDirectional.centerStart,
            padding: const EdgeInsetsDirectional.only(start: 28, end: 12),
            decoration: BoxDecoration(
              border: BorderDirectional(
                  start: BorderSide(
                      color: color.withValues(alpha: 0.5), width: 2)),
            ),
            child: Text(texto, style: TextStyle(color: colorTexto)),
          ),
        );
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        InkWell(
          onTap: () => setState(() => _abierto = !_abierto),
          child: Container(
            height: kMinInteractiveDimension,
            padding: const EdgeInsetsDirectional.only(start: 12, end: 8),
            child: Row(
              children: [
                Expanded(child: Text(l.configuracion)),
                AnimatedRotation(
                  turns: _abierto ? 0.5 : 0,
                  duration: const Duration(milliseconds: 200),
                  child: Icon(Icons.keyboard_arrow_down, color: color),
                ),
              ],
            ),
          ),
        ),
        AnimatedSize(
          duration: const Duration(milliseconds: 200),
          curve: Curves.easeInOut,
          alignment: Alignment.topCenter,
          child: _abierto
              ? Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    opcion('colores', l.colores),
                    opcion('idioma', l.idioma),
                    opcion('alertas', l.alertas),
                    if (EstadisticasService.disponible)
                      opcion('estadisticas', l.estadTitulo),
                    if (widget.conCuenta)
                      opcion('inicio', l.accesosInicioTitulo),
                    if (widget.conCuenta)
                      opcion('eliminar', l.eliminarCuenta,
                          colorTexto: Colors.red),
                    Padding(
                      padding: const EdgeInsetsDirectional.only(
                          start: 28, top: 8, bottom: 8, end: 12),
                      child: Text(
                        l.versionApp(kVersionApp),
                        style: TextStyle(
                            fontSize: 12,
                            color:
                                Theme.of(context).colorScheme.onSurfaceVariant),
                      ),
                    ),
                  ],
                )
              : const SizedBox(width: double.infinity),
        ),
      ],
    );
  }
}

class PaletaPickerScreen extends StatelessWidget {
  const PaletaPickerScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final actual = SoundCheckProApp.of(context).paletaActual;

    final esOscuro = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      appBar: AppBarAtras(title: Text(context.l10n.colorDeLaApp)),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            context.l10n.elegiLaIdentidadVisualDe,
            style: TextStyle(
                fontSize: 13,
                color: Theme.of(context).colorScheme.onSurfaceVariant),
          ),
          const SizedBox(height: 20),
          for (final paleta in AppPalette.todas) ...[
            _PaletaCard(
              paleta: paleta,
              seleccionada: paleta.key == actual.key,
              oscuro: esOscuro,
              onTap: () => SoundCheckProApp.of(context).setPaleta(paleta),
            ),
            const SizedBox(height: 12),
          ],
        ],
      ),
    );
  }
}

// --- SELECTOR DE IDIOMA ---

/// Elegir el idioma de la app a mano. Mientras no se elija ninguno se usa el
/// del dispositivo (o español si no es uno de los de la app) y es el que
/// aparece marcado. Cada idioma aparece con su nombre en su propio idioma, así
/// se puede encontrar el propio aunque la app esté en otro. Se guarda en este
/// dispositivo (ver _SoundCheckProAppState.setIdioma).
class IdiomaPickerScreen extends StatelessWidget {
  const IdiomaPickerScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final app = SoundCheckProApp.of(context);
    // El elegido a mano o, si nunca se eligió, el que está en uso.
    final elegido = app.idiomaElegido ?? Localizations.localeOf(context);
    final acento = context.acento;

    Widget opcion(
        {required String titulo,
        String? detalle,
        required bool seleccionada,
        required VoidCallback onTap}) {
      return Padding(
        padding: const EdgeInsets.only(bottom: 10),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(14),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(14),
              border: Border.all(
                color: seleccionada
                    ? acento
                    : Theme.of(context).colorScheme.outlineVariant,
                width: seleccionada ? 2 : 1,
              ),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(titulo,
                          style: const TextStyle(
                              fontWeight: FontWeight.bold, fontSize: 16)),
                      if (detalle != null)
                        Text(
                          detalle,
                          style: TextStyle(
                              fontSize: 12,
                              color: Theme.of(context)
                                  .colorScheme
                                  .onSurfaceVariant),
                        ),
                    ],
                  ),
                ),
                Icon(
                  seleccionada
                      ? Icons.check_circle
                      : Icons.radio_button_unchecked,
                  color: seleccionada
                      ? acento
                      : Theme.of(context).colorScheme.outlineVariant,
                ),
              ],
            ),
          ),
        ),
      );
    }

    return Scaffold(
      appBar: AppBarAtras(title: Text(l.idioma)),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Padding(
            padding: const EdgeInsets.only(bottom: 16),
            child: Text(l.idiomaDescripcion),
          ),
          for (final (locale, nombre) in IdiomasApp.todos)
            opcion(
              titulo: nombre,
              seleccionada: elegido.languageCode == locale.languageCode,
              onTap: () => app.setIdioma(locale),
            ),
        ],
      ),
    );
  }
}

class _PaletaCard extends StatelessWidget {
  final AppPalette paleta;

  final bool seleccionada;

  final bool oscuro;

  final VoidCallback onTap;

  const _PaletaCard({
    required this.paleta,
    required this.seleccionada,
    required this.oscuro,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final acento = oscuro ? paleta.accentDark : paleta.accentLight;

    final fondo = oscuro ? paleta.bgDark : paleta.bgLight;

    final superficie = oscuro ? paleta.surfaceDark : paleta.surfaceLight;

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: seleccionada
                ? acento
                : Theme.of(context).colorScheme.outlineVariant,
            width: seleccionada ? 2 : 1,
          ),
        ),
        child: Row(
          children: [
            Row(
              children: [fondo, superficie, acento].map((c) {
                return Container(
                  width: 20,
                  height: 32,
                  margin: const EdgeInsets.only(right: 3),
                  decoration: BoxDecoration(
                      color: c, borderRadius: BorderRadius.circular(4)),
                );
              }).toList(),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(paleta.nombreMostrar(context.l10n),
                      style: const TextStyle(
                          fontWeight: FontWeight.bold, fontSize: 15)),
                  Text(paleta.tagMostrar(context.l10n),
                      style: TextStyle(
                          fontSize: 12,
                          color:
                              Theme.of(context).colorScheme.onSurfaceVariant)),
                ],
              ),
            ),
            Icon(
              seleccionada ? Icons.check_circle : Icons.radio_button_unchecked,
              color: seleccionada
                  ? acento
                  : Theme.of(context).colorScheme.outlineVariant,
            ),
          ],
        ),
      ),
    );
  }
}

// --- PANTALLA DE CREACIÓN DE SALA ---

class CrearSalaScreen extends StatefulWidget {
  const CrearSalaScreen({super.key});

  @override
  State<CrearSalaScreen> createState() => _CrearSalaScreenState();
}

class _CrearSalaScreenState extends State<CrearSalaScreen> {
  final _nameController = TextEditingController();

  String _pin = generarCodigoSala();

  final _rolController = TextEditingController();

  /// En true desde el primer intento de continuar: recién ahí se marcan los campos que faltan.
  bool _intentado = false;

  bool _procesando = false;

  @override
  void initState() {
    super.initState();
    // Nombre y rol ya cargados con lo último que usó la persona (editables).
    DatosDeSalaRecordados.cargar(crear: true).then((d) {
      if (!mounted) return;
      if (_nameController.text.isEmpty) _nameController.text = d.nombre;
      if (_rolController.text.isEmpty) _rolController.text = d.rol;
      setState(() {});
    });
  }

  /// Elegir un código propio (para una sala fija, por ejemplo la de la iglesia).
  Future<void> _elegirCodigoPropio() async {
    final l = context.l10n;
    final ctrl = TextEditingController();
    String? estado; // null = sin comprobar, 'ok', 'uso', 'invalido'
    var comprobando = false;
    final elegido = await showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (c) => StatefulBuilder(
        builder: (c, setS) => Padding(
          padding: EdgeInsets.only(
              bottom: MediaQuery.viewInsetsOf(c).bottom, left: 20, right: 20),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(l.codigoPropioTitulo,
                    style: Theme.of(c).textTheme.titleLarge),
                const SizedBox(height: 4),
                Text(l.codigoPropioAyuda,
                    style: Theme.of(c).textTheme.bodyMedium),
                const SizedBox(height: 12),
                TextField(
                  controller: ctrl,
                  autofocus: true,
                  maxLength: 8,
                  textCapitalization: TextCapitalization.characters,
                  inputFormatters: [
                    FilteringTextInputFormatter.allow(RegExp('[A-Za-z0-9]')),
                  ],
                  onChanged: (_) => setS(() => estado = null),
                  decoration: InputDecoration(
                    border: const OutlineInputBorder(),
                    counterText: '',
                    helperText:
                        estado == 'ok' ? l.codigoPropioDisponible : null,
                    errorText: estado == 'uso'
                        ? l.codigoPropioEnUso
                        : estado == 'invalido'
                            ? l.codigoPropioInvalido
                            : null,
                  ),
                ),
                const SizedBox(height: 12),
                Align(
                  alignment: Alignment.centerRight,
                  child: Wrap(spacing: 8, children: [
                    TextButton(
                        onPressed: () => Navigator.pop(c),
                        child: Text(l.cancelar)),
                    FilledButton(
                      onPressed: comprobando
                          ? null
                          : () async {
                              final codigo = ctrl.text.trim().toUpperCase();
                              if (!codigoDeSalaPropioValido(codigo)) {
                                setS(() => estado = 'invalido');
                                return;
                              }
                              setS(() => comprobando = true);
                              final libre = await salaLibre(codigo);
                              if (!c.mounted) return;
                              if (libre) {
                                Navigator.pop(c, codigo);
                              } else {
                                setS(() {
                                  comprobando = false;
                                  estado = 'uso';
                                });
                              }
                            },
                      child: Text(l.codigoPropioUsar),
                    ),
                  ]),
                ),
                const SizedBox(height: 16),
              ],
            ),
          ),
        ),
      ),
    );
    _soltarDespues([ctrl]);
    if (elegido != null && mounted) setState(() => _pin = elegido);
  }

  Future<void> _crearYEntrar() async {
    final nombre = _nameController.text.trim();

    setState(() => _intentado = true);

    if (nombre.isEmpty || _rolController.text.trim().isEmpty || _procesando) {
      return;
    }

    setState(() => _procesando = true);

    try {
      await AuthService.asegurarSesion();

      if (!mounted) return;
      await DatosDeSalaRecordados.guardar(
          nombre: nombre, rol: _rolController.text, crear: true);
      if (!mounted) return;
      final comoSonidista =
          await decidirEntradaSonidista(context, _rolController.text);

      if (comoSonidista == null) {
        if (mounted) setState(() => _procesando = false);

        return;
      }

      EstadisticasService.evento('sala_creada');
      if (comoSonidista) {
        if (!mounted) return;
        await entrarComoSonidista(context, _pin, nombre: nombre);

        return;
      }

      final prefs = await SharedPreferences.getInstance();

      await prefs.setString('tipo_login', 'usuario');

      await prefs.setString('sala_id', _pin);

      await prefs.setString('nombre', nombre);

      await prefs.setString('rol', _rolController.text.trim());

      await _registrarSalaSiCorresponde(
        codigoSala: _pin,
        rolUsado: _rolController.text.trim(),
        nombre: nombre,
      );

      if (!mounted) return;

      Navigator.pushAndRemoveUntil(
        context,
        MaterialPageRoute(
          builder: (_) => RequestScreen(
            userName: nombre,
            rol: _rolController.text.trim(),
            codigoSala: _pin,
          ),
        ),
        (route) => false,
      );
    } catch (e) {
      setState(() => _procesando = false);

      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content:
            Text(context.l10n.errorAlIngresar(mensajeError(context.l10n, e))),
        action: SnackBarAction(
            label: context.l10n.reintentar, onPressed: _crearYEntrar),
      ));
    }
  }

  @override
  void dispose() {
    _nameController.dispose();

    _rolController.dispose();

    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBarAtras(title: Text(context.l10n.configurarSala)),
      body: SingleChildScrollView(
        padding: rellenoFormulario(context),
        child: Column(
          children: [
            Card(
              child: ListTile(
                title:
                    Text(context.l10n.tuPinDeSala, textAlign: TextAlign.center),
                subtitle: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(_pin,
                      maxLines: 1,
                      textAlign: TextAlign.center,
                      style: TextStyle(
                          fontSize: 32,
                          fontWeight: FontWeight.bold,
                          color: context.acento)),
                ),
                trailing: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    IconButton(
                      icon: const Icon(Icons.qr_code_2),
                      tooltip: context.l10n.compartirSalaTitulo,
                      onPressed: () => mostrarCompartirSala(context, _pin),
                    ),
                    IconButton(
                      icon: const Icon(Icons.share),
                      tooltip: context.l10n.compartirEnlaceSala,
                      onPressed: () => Share.share(
                          context.l10n.enlaceSalaTexto(enlaceDeSala(_pin))),
                    ),
                    IconButton(
                        icon: const Icon(Icons.copy),
                        tooltip: context.l10n.copiar,
                        onPressed: () {
                          Clipboard.setData(ClipboardData(text: _pin));

                          ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(content: Text(context.l10n.pinCopiado)));
                        }),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 24),
            TextField(
              controller: _nameController,
              inputFormatters: [
                LengthLimitingTextInputFormatter(kMaxCaracteresNombre)
              ],
              textInputAction: TextInputAction.next,
              onChanged: (_) {
                if (_intentado) setState(() {});
              },
              decoration: InputDecoration(
                labelText: context.l10n.tuNombre2,
                errorText: _intentado && _nameController.text.trim().isEmpty
                    ? context.l10n.escribiTuNombre
                    : null,
                border: const OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 16),
            SelectorDeRol(
              controller: _rolController,
              intentado: _intentado,
              alCambiar: () => setState(() {}),
            ),
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: TextButton.icon(
                icon: const Icon(Icons.edit_outlined, size: 18),
                label: Text(context.l10n.codigoPropioEnlace),
                onPressed: _elegirCodigoPropio,
              ),
            ),
            const SizedBox(height: 16),
            SizedBox(
              width: double.infinity,
              child: FilledButton(
                onPressed: _procesando ? null : _crearYEntrar,
                child: _procesando
                    ? const SizedBox(
                        height: 20,
                        width: 20,
                        child: CircularProgressIndicator(
                            color: Colors.white, strokeWidth: 2))
                    : Text(context.l10n.empezar),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// --- PANTALLA PARA UNIRSE A SALA ---

/// Abre la cámara, lee el QR de una sala y devuelve su código (con pop). Solo
/// en la app: en el navegador se escanea con la cámara del celular, que abre el
/// enlace.
class EscanearQrScreen extends StatefulWidget {
  const EscanearQrScreen({super.key});

  @override
  State<EscanearQrScreen> createState() => _EscanearQrScreenState();
}

class _EscanearQrScreenState extends State<EscanearQrScreen> {
  final _controlador = MobileScannerController(
    formats: const [BarcodeFormat.qrCode],
    detectionSpeed: DetectionSpeed.noDuplicates,
  );
  bool _listo = false;
  bool _avisado = false;

  @override
  void dispose() {
    _controlador.dispose();
    super.dispose();
  }

  void _alLeer(BarcodeCapture captura) {
    if (_listo) return;
    for (final b in captura.barcodes) {
      final codigo = codigoDeSalaDesdeTexto(b.rawValue);
      if (codigo != null) {
        _listo = true;
        Navigator.pop(context, codigo);
        return;
      }
    }
    // Un QR que no es de una sala: se avisa una vez y se sigue buscando.
    if (!_avisado && captura.barcodes.isNotEmpty) {
      _avisado = true;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(context.l10n.qrNoEsDeSala)));
      Future.delayed(const Duration(seconds: 3), () => _avisado = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBarAtras(title: Text(context.l10n.escanearQr)),
      body: Stack(
        children: [
          MobileScanner(
            controller: _controlador,
            onDetect: _alLeer,
            errorBuilder: (context, error) => Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Text(context.l10n.camaraNoDisponible,
                    textAlign: TextAlign.center),
              ),
            ),
          ),
          Align(
            alignment: Alignment.bottomCenter,
            child: Container(
              width: double.infinity,
              color: Colors.black54,
              padding: const EdgeInsets.all(16),
              child: SafeArea(
                top: false,
                child: Text(context.l10n.escanearQrAyuda,
                    textAlign: TextAlign.center,
                    style: const TextStyle(color: Colors.white)),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class UnirmeSalaScreen extends StatefulWidget {
  final String? codigoInicial;

  /// Si se entra a la sala de una fecha del cronograma: no se pide el código y
  /// el nombre y el rol vienen de la fecha.
  final SalaDeFecha? fecha;

  const UnirmeSalaScreen({super.key, this.codigoInicial, this.fecha});

  @override
  State<UnirmeSalaScreen> createState() => _UnirmeSalaScreenState();
}

class _UnirmeSalaScreenState extends State<UnirmeSalaScreen> {
  final _nameController = TextEditingController();

  late final _pinController =
      TextEditingController(text: widget.codigoInicial ?? '');

  final _rolController = TextEditingController();

  /// En true desde el primer intento de continuar: recién ahí se marcan los campos que faltan.
  bool _intentado = false;

  bool _procesando = false;

  @override
  void initState() {
    super.initState();
    // Nombre y rol ya cargados con lo último que usó la persona (editables).
    _nameController.text = widget.fecha?.nombre ?? '';
    _rolController.text = widget.fecha?.rol ?? '';
    // Si la fecha ya trae las dos cosas no hace falta buscar lo recordado.
    if (_nameController.text.isNotEmpty && _rolController.text.isNotEmpty) {
      return;
    }
    DatosDeSalaRecordados.cargar(crear: false).then((d) {
      if (!mounted) return;
      if (_nameController.text.isEmpty) _nameController.text = d.nombre;
      if (_rolController.text.isEmpty) _rolController.text = d.rol;
      setState(() {});
    });
  }

  Future<void> _unirmeASala() async {
    final pin = _pinController.text.trim().toUpperCase();

    final nombre = _nameController.text.trim();

    setState(() => _intentado = true);

    if (nombre.isEmpty ||
        pin.length != 8 ||
        _rolController.text.trim().isEmpty ||
        _procesando) {
      return;
    }

    setState(() => _procesando = true);

    try {
      await AuthService.asegurarSesion();

      if (!mounted) return;
      final comoSonidista =
          await decidirEntradaSonidista(context, _rolController.text);

      if (comoSonidista == null) {
        if (mounted) setState(() => _procesando = false);

        return;
      }

      final fecha = widget.fecha;
      // El rol de una fecha puntual no reemplaza el que la persona usa siempre.
      if (fecha == null) {
        await DatosDeSalaRecordados.guardar(
            nombre: nombre, rol: _rolController.text, crear: false);
      }

      if (comoSonidista) {
        if (!mounted) return;
        await entrarComoSonidista(context, pin,
            nombre: nombre,
            // Las salas del cronograma tienen su propia lista: no ocupan lugar
            // en el historial.
            registrar: fecha == null,
            volverAMisSalas: fecha?.desdeMisSalas ?? false);

        return;
      }

      // Dos personas no pueden tener el mismo nombre en una sala: los pedidos
      // y los mensajes se identifican por el nombre.
      final nombreLibre = await MensajesSalaService.reservarNombre(
          pin, nombre, _rolController.text.trim());
      if (!nombreLibre) {
        if (!mounted) return;
        setState(() => _procesando = false);
        ScaffoldMessenger.of(context)
          ..clearSnackBars()
          ..showSnackBar(
              SnackBar(content: Text(context.l10n.nombreYaEnLaSala(nombre))));
        return;
      }

      final prefs = await SharedPreferences.getInstance();

      await prefs.setString('tipo_login', 'usuario');

      await prefs.setString('sala_id', pin);

      await prefs.setString('nombre', nombre);

      await prefs.setString('rol', _rolController.text.trim());

      EstadisticasService.evento('sala_unida');
      if (fecha == null) {
        await _registrarSalaSiCorresponde(
          codigoSala: pin,
          rolUsado: _rolController.text.trim(),
          nombre: nombre,
        );
      }

      if (!mounted) return;

      Navigator.pushAndRemoveUntil(
        context,
        MaterialPageRoute(
          builder: (_) => RequestScreen(
            userName: nombre,
            rol: _rolController.text.trim(),
            codigoSala: pin,
            volverAMisSalas: fecha?.desdeMisSalas ?? false,
          ),
        ),
        (route) => false,
      );
    } catch (e) {
      setState(() => _procesando = false);

      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content:
            Text(context.l10n.errorAlIngresar(mensajeError(context.l10n, e))),
        action: SnackBarAction(
            label: context.l10n.reintentar, onPressed: _unirmeASala),
      ));
    }
  }

  @override
  void dispose() {
    _nameController.dispose();

    _rolController.dispose();

    _pinController.dispose();

    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final fecha = widget.fecha;
    return Scaffold(
      appBar:
          AppBarAtras(title: Text(fecha?.titulo ?? context.l10n.unirseASala)),
      body: SingleChildScrollView(
        padding: rellenoFormulario(context),
        child: Column(
          children: [
            if (fecha != null) ...[
              Text(fecha.subtitulo,
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.titleMedium),
              if (fecha.anotados.isNotEmpty)
                Card(
                  child: ListTile(
                    leading: const Icon(Icons.group),
                    title: Text(context.l10n.cronoAnotados),
                    subtitle: Text(fecha.anotados.join(', ')),
                  ),
                ),
              const SizedBox(height: 16),
            ] else ...[
              TextField(
                controller: _pinController,
                textCapitalization: TextCapitalization.characters,
                textInputAction: TextInputAction.next,
                onChanged: (_) {
                  if (_intentado) setState(() {});
                },
                decoration: InputDecoration(
                  labelText: context.l10n.codigoDeSala8Caracteres,
                  errorText:
                      _intentado && _pinController.text.trim().length != 8
                          ? context.l10n.pinDe8Caracteres
                          : null,
                  border: const OutlineInputBorder(),
                ),
              ),
              if (!kIsWeb) ...[
                const SizedBox(height: 8),
                Align(
                  alignment: AlignmentDirectional.centerStart,
                  child: TextButton.icon(
                    icon: const Icon(Icons.qr_code_scanner),
                    label: Text(context.l10n.escanearQr),
                    onPressed: () async {
                      final codigo = await Navigator.push<String>(
                          context,
                          MaterialPageRoute(
                              builder: (_) => const EscanearQrScreen()));
                      if (codigo != null && mounted) {
                        setState(() => _pinController.text = codigo);
                      }
                    },
                  ),
                ),
              ],
              const SizedBox(height: 16),
            ],
            TextField(
              controller: _nameController,
              inputFormatters: [
                LengthLimitingTextInputFormatter(kMaxCaracteresNombre)
              ],
              textInputAction: TextInputAction.next,
              onChanged: (_) {
                if (_intentado) setState(() {});
              },
              decoration: InputDecoration(
                labelText: context.l10n.tuNombre2,
                errorText: _intentado && _nameController.text.trim().isEmpty
                    ? context.l10n.escribiTuNombre
                    : null,
                border: const OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 16),
            SelectorDeRol(
              controller: _rolController,
              intentado: _intentado,
              alCambiar: () => setState(() {}),
            ),
            const SizedBox(height: 24),
            SizedBox(
              width: double.infinity,
              child: FilledButton(
                onPressed: _procesando ? null : _unirmeASala,
                child: _procesando
                    ? const SizedBox(
                        height: 20,
                        width: 20,
                        child: CircularProgressIndicator(
                            color: Colors.white, strokeWidth: 2))
                    : Text(fecha != null
                        ? context.l10n.cronoEntrarSala
                        : context.l10n.unirme),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// --- MIS SALAS (HISTORIAL MULTI-BANDA / MULTI-SALA, CUENTAS PRO) ---

class MisSalasScreen extends StatelessWidget {
  const MisSalasScreen({super.key});

  Future<void> _entrar(BuildContext context, String uid, String codigoSala,
      String rol, String nombre) async {
    await AuthService.asegurarSesion();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('sala_id', codigoSala);
    if (rol == 'Sonidista') {
      await prefs.setString('tipo_login', 'sonidista');
    } else {
      await prefs.setString('tipo_login', 'usuario');
      await prefs.setString('nombre', nombre);
      await prefs.setString('rol', rol);
    }
    await MisSalasService.registrarAcceso(
        uid: uid, codigoSala: codigoSala, rolUsado: rol, nombre: nombre);
    if (!context.mounted) return;
    if (rol == 'Sonidista') {
      Navigator.pushAndRemoveUntil(
        context,
        MaterialPageRoute(
            builder: (_) =>
                SonidistaPage(codigoSala: codigoSala, volverAMisSalas: true)),
        (route) => false,
      );
    } else {
      Navigator.pushAndRemoveUntil(
        context,
        MaterialPageRoute(
          builder: (_) => RequestScreen(
            userName: nombre,
            rol: rol,
            codigoSala: codigoSala,
            volverAMisSalas: true,
          ),
        ),
        (route) => false,
      );
    }
  }

  Future<void> _renombrar(BuildContext context, String uid, String codigoSala,
      String nombreActual) async {
    final controller = TextEditingController(text: nombreActual);
    final nuevo = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        scrollable: true,
        title: Text(context.l10n.nombreParaEstaSala),
        content: TextField(
          controller: controller,
          autofocus: true,
          decoration: InputDecoration(
              hintText: context.l10n.ejBandaXEnsayoJueves,
              border: const OutlineInputBorder()),
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context),
              child: Text(context.l10n.cancelar)),
          TextButton(
              onPressed: () => Navigator.pop(context, controller.text.trim()),
              child: Text(context.l10n.guardar)),
        ],
      ),
    );
    if (nuevo == null || nuevo.isEmpty) return;
    await MisSalasService.renombrar(uid, codigoSala, nuevo);
  }

  @override
  Widget build(BuildContext context) => StreamBuilder<User?>(
        stream: AuthService.authStateChanges(),
        initialData: AuthService.currentUser,
        builder: (context, sesion) => _construir(
            context,
            sesion.data,
            sesion.connectionState == ConnectionState.waiting &&
                sesion.data == null),
      );

  /// La pantalla se rehace cuando Firebase termina de restaurar la sesión: al
  /// abrir la app puede tardar un instante y no es que falte iniciar sesión.
  Widget _construir(BuildContext context, User? user, bool cargando) {
    return Scaffold(
      appBar: AppBarAtras(title: Text(context.l10n.misSalas2)),
      body: (user == null || user.isAnonymous)
          ? (cargando
              ? const Center(child: CircularProgressIndicator())
              : mensajeNecesitaCuenta(
                  context.l10n.necesitasIniciarSesionParaTener))
          : _ConProximasFechas(
              constructor: (proximas) => StreamBuilder<bool>(
                    stream: UsuarioService.streamEsPro(user.uid),
                    builder: (context, proSnapshot) {
                      final esPro = kFuncionesProGratisPorAhora ||
                          proSnapshot.data == true;
                      return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
                        stream: MisSalasService.streamMisSalas(user.uid,
                            limite: esPro
                                ? kMaximoSalasHistorial
                                : kMaxSalasGratis),
                        builder: (context, snapshot) {
                          if (!snapshot.hasData) {
                            return const Center(
                                child: CircularProgressIndicator());
                          }
                          final docs = snapshot.data!.docs;
                          if (docs.isEmpty && proximas == null) {
                            return EstadoVacio(
                                icono: Icons.history,
                                titulo: context.l10n.vacioSalasTitulo,
                                ayuda: context.l10n.vacioSalasAyuda);
                          }
                          final historial = ListView.separated(
                            shrinkWrap: proximas != null,
                            physics: proximas != null
                                ? const NeverScrollableScrollPhysics()
                                : null,
                            itemCount:
                                docs.length + (esPro || docs.isEmpty ? 0 : 1),
                            separatorBuilder: (_, __) =>
                                const Divider(height: 1),
                            itemBuilder: (context, i) {
                              if (i == docs.length) {
                                return Padding(
                                  padding: const EdgeInsets.all(16),
                                  child: Text(
                                      context.l10n.misSalasLimiteGratis(
                                          kMaxSalasGratis),
                                      textAlign: TextAlign.center,
                                      style: const TextStyle(
                                          fontSize: 13, color: Colors.grey)),
                                );
                              }
                              final doc = docs[i];
                              final data = doc.data();
                              final codigoSala = doc.id;
                              final rol =
                                  data['rolUsado'] as String? ?? 'Músico';
                              final nombre = data['nombre'] as String? ?? '';
                              final nombreSala = data['nombreSala'] as String?;
                              final tieneNombre =
                                  nombreSala != null && nombreSala.isNotEmpty;
                              return ListTile(
                                leading: Icon(
                                    rol == 'Sonidista'
                                        ? Icons.tune
                                        : Icons.mic_external_on,
                                    color: context.acento),
                                title:
                                    Text(tieneNombre ? nombreSala : codigoSala),
                                subtitle: Text(tieneNombre
                                    ? '$codigoSala · ${rolParaMostrar(context.l10n, rol)}'
                                    : rolParaMostrar(context.l10n, rol)),
                                onTap: () async {
                                  final mensajero =
                                      ScaffoldMessenger.of(context);
                                  final aviso = context.l10n.salaYaNoExiste;
                                  if (await MisSalasService.quitarSiCaduco(
                                      user.uid, codigoSala, data)) {
                                    mensajero.showSnackBar(
                                        SnackBar(content: Text(aviso)));
                                    return;
                                  }
                                  if (!context.mounted) return;
                                  await _entrar(context, user.uid, codigoSala,
                                      rol, nombre);
                                },
                                trailing: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    IconButton(
                                      icon: const Icon(Icons.edit, size: 18),
                                      tooltip: context.l10n.renombrar,
                                      onPressed: () => _renombrar(
                                          context,
                                          user.uid,
                                          codigoSala,
                                          nombreSala ?? ''),
                                    ),
                                    IconButton(
                                      icon: const Icon(Icons.delete_outline,
                                          size: 18, color: Colors.red),
                                      tooltip: context.l10n.quitarDelHistorial,
                                      onPressed: () async {
                                        final mensajero =
                                            ScaffoldMessenger.of(context);
                                        final aviso = context
                                            .l10n.salaQuitadaDelHistorial;
                                        final deshacer = context.l10n.deshacer;
                                        await MisSalasService.quitar(
                                            user.uid, codigoSala);
                                        mensajero.showSnackBar(SnackBar(
                                          content: Text(aviso),
                                          action: SnackBarAction(
                                            label: deshacer,
                                            onPressed: () => FirebaseFirestore
                                                .instance
                                                .collection('usuarios')
                                                .doc(user.uid)
                                                .collection('mis_salas')
                                                .doc(codigoSala)
                                                .set(data),
                                          ),
                                        ));
                                      },
                                    ),
                                  ],
                                ),
                              );
                            },
                          );
                          if (proximas == null) return historial;
                          return ListView(
                            padding: const EdgeInsets.only(bottom: 24),
                            children: [
                              proximas,
                              if (docs.isNotEmpty) ...[
                                _TituloDeLista(context.l10n.salasRecientes),
                                historial,
                              ],
                            ],
                          );
                        },
                      );
                    },
                  )),
    );
  }
}

class _TituloDeLista extends StatelessWidget {
  final String texto;
  const _TituloDeLista(this.texto);

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
        child: Text(texto, style: Theme.of(context).textTheme.titleMedium),
      );
}

/// Carga una vez las próximas fechas propias y le pasa a [constructor] el
/// bloque para mostrarlas, o null si no hay ninguna (o no se pudieron leer).
class _ConProximasFechas extends StatefulWidget {
  final Widget Function(Widget? proximas) constructor;
  const _ConProximasFechas({required this.constructor});

  @override
  State<_ConProximasFechas> createState() => _ConProximasFechasState();
}

class _ConProximasFechasState extends State<_ConProximasFechas> {
  List<ProximaFecha> _fechas = const [];

  @override
  void initState() {
    super.initState();
    _cargar();
  }

  Future<void> _cargar() async {
    try {
      final f = await GruposService.cargarProximasFechas(DateTime.now());
      if (mounted) setState(() => _fechas = f);
    } catch (e) {
      debugPrint('No se pudieron leer las próximas fechas: $e');
    }
  }

  @override
  Widget build(BuildContext context) => widget.constructor(_fechas.isEmpty
      ? null
      : ProximasFechas(fechas: _fechas, hoy: DateTime.now()));
}

/// "Mis próximas fechas": una tarjeta por fecha, con su botón para entrar.
class ProximasFechas extends StatelessWidget {
  final List<ProximaFecha> fechas;
  final DateTime hoy;
  const ProximasFechas({super.key, required this.fechas, required this.hoy});

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _TituloDeLista(l.misProximasFechas),
        for (final p in fechas) _tarjeta(context, p),
      ],
    );
  }

  Widget _tarjeta(BuildContext context, ProximaFecha p) {
    final l = context.l10n;
    final sala = SalaDeFecha.de(
        context, p.grupo, p.reunion, p.nombres, p.miIntegrante,
        desdeMisSalas: true);
    final f = fechaDesdeIso(p.reunion.fecha);
    final dias = f == null ? null : diasHasta(f, hoy);
    final cuando = dias == null
        ? ''
        : dias == 0
            ? l.fechaHoy
            : dias == 1
                ? l.fechaManana
                : l.fechaEnDias(dias);
    final rol = sala.rol.isEmpty ? '' : rolParaMostrar(l, sala.rol);
    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(
              width: double.infinity,
              child: Wrap(
                alignment: WrapAlignment.spaceBetween,
                crossAxisAlignment: WrapCrossAlignment.center,
                spacing: 8,
                children: [
                  Text(sala.titulo,
                      style: Theme.of(context).textTheme.titleSmall),
                  Text(cuando, style: Theme.of(context).textTheme.labelMedium),
                ],
              ),
            ),
            const SizedBox(height: 2),
            Text([sala.subtitulo, if (rol.isNotEmpty) rol].join(' · '),
                style: Theme.of(context).textTheme.bodySmall),
            const SizedBox(height: 8),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                icon: const Icon(Icons.login),
                label: Text(l.cronoEntrarSala),
                onPressed: () => abrirSalaDeFecha(context, sala),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// --- PESTAÑAS VISIBLES DE LA SALA ---

/// Pestañas que puede tener la pantalla de sala. Cada usuario elige cuáles
/// ver (botón de la barra de arriba), por separado para la pantalla de
/// músico/cantante (RequestScreen) y la del sonidista (SonidistaPage).
enum PestanaSala {
  pedidos,
  historial,
  setlist,
  secuencias,
  escenario;

  /// Texto en el selector, en el idioma de la app.
  String nombre(AppLocalizations l) => switch (this) {
        PestanaSala.pedidos => l.pestanaPedidos,
        PestanaSala.historial => l.pestanaHistorial,
        PestanaSala.setlist => l.pestanaSetlist,
        PestanaSala.secuencias => l.pestanaSecuencias,
        PestanaSala.escenario => l.escenarioPestana,
      };

  /// Texto de la pestaña (mayúsculas donde el idioma las tiene).
  String etiqueta(AppLocalizations l) => nombre(l).toUpperCase();
}

/// ¿La pantalla es lo bastante ancha (tablet horizontal, notebook, monitor)
/// para mostrar Pedidos a un lado y el resto de las pestañas al otro?
bool esSalaAncha(BuildContext context, List<PestanaSala> pestanas) =>
    MediaQuery.sizeOf(context).width >= 1000 &&
    pestanas.contains(PestanaSala.pedidos) &&
    pestanas.length >= 2;

/// El cuerpo de las pantallas de sala: pestañas en pantallas normales; en las
/// anchas, Pedidos queda siempre a la izquierda y las demás pestañas (con su
/// propia barra) a la derecha, así se ven pedidos y setlist a la vez.
Widget cuerpoDeSala({
  required BuildContext context,
  required TabController controller,
  required List<PestanaSala> pestanas,
  required List<Widget> contenido,
}) {
  if (!esSalaAncha(context, pestanas)) {
    return TabBarView(controller: controller, children: contenido);
  }
  final iPedidos = pestanas.indexOf(PestanaSala.pedidos);
  final otras = [
    for (var i = 0; i < pestanas.length; i++)
      if (i != iPedidos) i
  ];
  return Row(
    children: [
      Expanded(flex: 5, child: contenido[iPedidos]),
      const VerticalDivider(width: 1),
      Expanded(
        flex: 4,
        child: DefaultTabController(
          length: otras.length,
          child: Column(
            children: [
              TabBar(tabs: [
                for (final i in otras)
                  Tab(text: pestanas[i].etiqueta(context.l10n))
              ]),
              Expanded(
                child:
                    TabBarView(children: [for (final i in otras) contenido[i]]),
              ),
            ],
          ),
        ),
      ),
    ],
  );
}

/// Guarda en el dispositivo qué pestañas quiere ver el usuario (como la
/// paleta de colores: funciona también para invitados sin cuenta). No se
/// borra al salir de la sala (ver borrarSesionDeSala).
class PestanasSalaService {
  static String _clave(String pantalla) => 'pestanas_sala_$pantalla';

  /// Lo que se ve sin haber elegido nada: todo menos el Escenario, que se
  /// activa desde el selector de pestañas cuando se lo quiere usar.
  static List<PestanaSala> porDefecto(List<PestanaSala> todas) => [
        for (final p in todas)
          if (p != PestanaSala.escenario) p
      ];

  /// Las pestañas elegidas, en el orden de [todas]. Si nunca se eligió nada
  /// (o lo guardado ya no sirve), las de [porDefecto].
  static Future<List<PestanaSala>> cargar(
      String pantalla, List<PestanaSala> todas) async {
    final prefs = await SharedPreferences.getInstance();
    final guardadas = prefs.getStringList(_clave(pantalla));
    if (guardadas == null) return porDefecto(todas);
    final elegidas = todas.where((p) => guardadas.contains(p.name)).toList();
    return elegidas.isEmpty ? porDefecto(todas) : elegidas;
  }

  static Future<void> guardar(
      String pantalla, List<PestanaSala> elegidas) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList(
        _clave(pantalla), elegidas.map((p) => p.name).toList());
  }
}

/// Diálogo con casillas para elegir qué pestañas ver (al menos una).
/// Devuelve la elección, o null si se canceló.
Future<List<PestanaSala>?> elegirPestanasSala(
  BuildContext context, {
  required List<PestanaSala> todas,
  required List<PestanaSala> visibles,
}) {
  final elegidas = {...visibles};
  return showDialog<List<PestanaSala>>(
    context: context,
    builder: (context) => StatefulBuilder(
      builder: (context, setDialog) => AlertDialog(
        scrollable: true,
        title: Text(context.l10n.queQueresVerEnLa),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (final p in todas)
              CheckboxListTile(
                value: elegidas.contains(p),
                title: Text(p.nombre(context.l10n)),
                // La última que queda no se puede destildar.
                onChanged: elegidas.length == 1 && elegidas.contains(p)
                    ? null
                    : (v) => setDialog(
                        () => v == true ? elegidas.add(p) : elegidas.remove(p)),
              ),
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Text(
                context.l10n.seGuardaEnEsteDispositivo,
                style: const TextStyle(fontSize: 12, color: Colors.grey),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context),
              child: Text(context.l10n.cancelar)),
          FilledButton(
            onPressed: () =>
                Navigator.pop(context, todas.where(elegidas.contains).toList()),
            child: Text(context.l10n.guardar),
          ),
        ],
      ),
    ),
  );
}

/// Al salir de una sala se borra solo la sesión de la sala, no el resto de
/// lo guardado en el dispositivo (paleta de colores, pestañas elegidas).
/// Antes se hacía prefs.clear(), que también borraba eso.
Future<void> borrarSesionDeSala() async {
  final prefs = await SharedPreferences.getInstance();
  for (final clave in ['tipo_login', 'sala_id', 'nombre', 'rol']) {
    await prefs.remove(clave);
  }
}

// --- PANTALLA DE PEDIDOS INDIVIDUAL (MÚSICO/CANTANTE) ---

class RequestScreen extends StatefulWidget {
  final String userName;

  final String rol;

  final String codigoSala;

  /// true si se entró desde "Mis salas": al salir se vuelve a esa lista.
  final bool volverAMisSalas;

  const RequestScreen(
      {super.key,
      required this.userName,
      required this.rol,
      required this.codigoSala,
      this.volverAMisSalas = false});

  @override
  State<RequestScreen> createState() => _RequestScreenState();
}

class _RequestScreenState extends State<RequestScreen>
    with TickerProviderStateMixin {
  final _customPedidoController = TextEditingController();

  bool _pantallaEncendida = true;

  bool _esUrgente = false;

  /// Selector de Pedidos: false = "Más", true = "Menos". Vuelve solo a "Más"
  /// después de enviar un pedido, para no mandar un "Menos" sin querer.
  bool _modoMenos = false;
  StreamSubscription<DocumentSnapshot<Map<String, dynamic>>>? _conexionSub;
  StreamSubscription<QuerySnapshot<Map<String, dynamic>>>? _respuestasSub;
  StreamSubscription<QuerySnapshot<Map<String, dynamic>>>? _precargaSub;
  final _estadoRespuestas = <String, ({bool atendido, String respuesta})>{};
  bool _respuestasCargadas = false;
  ScaffoldMessengerState? _messenger;
  bool _vioServidor = false;
  bool _avisoSinConexion = false;

  /// Se vuelve a crear cuando el usuario cambia las pestañas visibles (por
  /// eso TickerProviderStateMixin y no SingleTicker...).
  late TabController _tabController;

  static const _todasLasPestanas = [
    PestanaSala.pedidos,
    PestanaSala.setlist,
    PestanaSala.secuencias,
    PestanaSala.escenario
  ];

  List<PestanaSala> _pestanas =
      PestanasSalaService.porDefecto(_todasLasPestanas);

  /// Último visor de PDF/cifrado abierto desde el setlist, para poder

  /// volver a él con un swipe hacia abajo desde la pestaña de Pedidos.

  Widget? _ultimoVisor;

  Offset? _inicioArrastrePedidos;

  @override
  void initState() {
    super.initState();

    WakelockPlus.enable();
    AnchoContenido.ampliar();
    _vigilarConexion();
    _vigilarRespuestas();
    _vigilarMensajes();
    MensajesSalaService.reservarNombre(
        widget.codigoSala, widget.userName, widget.rol);
    _precargaSub = SecuenciasService.precargarDeSala(widget.codigoSala);
    // Primera vez en una sala: dos pasos para mandar el primer pedido.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) mostrarPistaDeLaSala(context);
    });

    MiembrosSalaService.registrarPresencia(widget.codigoSala).catchError(
        (e) => debugPrint('No se pudo registrar presencia en la sala: $e'));

    _tabController = TabController(length: _pestanas.length, vsync: this);

    PestanasSalaService.cargar('musico', _todasLasPestanas).then((elegidas) {
      if (!mounted) return;
      _aplicarPestanas(elegidas);
      setState(() => _pestanasCargadas = true);
    });
  }

  /// Si ya se leyó qué pestañas eligió la persona.
  bool _pestanasCargadas = false;

  /// Activa la pestaña Escenario (desde el aviso de la sala) y va a ella.
  Future<void> _verEscenario() async {
    final nuevas = [
      for (final p in _todasLasPestanas)
        if (_pestanas.contains(p) || p == PestanaSala.escenario) p
    ];
    await PestanasSalaService.guardar('musico', nuevas);
    if (!mounted) return;
    _aplicarPestanas(nuevas);
    _tabController.animateTo(nuevas.indexOf(PestanaSala.escenario));
  }

  @override
  void dispose() {
    WakelockPlus.disable();
    AnchoContenido.restaurar();

    _customPedidoController.dispose();
    _conexionSub?.cancel();
    _respuestasSub?.cancel();
    _mensajesSub?.cancel();
    _precargaSub?.cancel();
    ReproductorSecuencias.liberarListos();
    _messenger?.hideCurrentMaterialBanner();

    _tabController.dispose();

    super.dispose();
  }

  /// Avisa (vibración, sonido y cartel) cuando la consola responde o atiende
  /// un pedido mío, aunque esté mirando un PDF o un cifrado.
  StreamSubscription<QuerySnapshot<Map<String, dynamic>>>? _mensajesSub;
  bool _mensajesCargados = false;

  /// Mensajes que el sonidista le escribe a la sala o a esta persona: se avisan
  /// apenas llegan. Lo que ya estaba escrito antes de entrar no se repite.
  void _vigilarMensajes() {
    _mensajesSub = FirebaseFirestore.instance
        .collection('salas')
        .doc(widget.codigoSala)
        .collection('mensajes')
        .orderBy('createdAt', descending: true)
        .limit(10)
        .snapshots()
        .listen((s) {
      final nuevos = <String>[];
      if (_mensajesCargados) {
        for (final c in s.docChanges) {
          if (c.type != DocumentChangeType.added) continue;
          final d = c.doc.data();
          if (d == null) continue;
          final texto = (d['texto'] as String? ?? '').trim();
          if (texto.isEmpty) continue;
          if (MensajesSalaService.esParaMi(
              d['para'] as String? ?? '', widget.userName)) {
            nuevos.add(texto);
          }
        }
      }
      _mensajesCargados = true;
      if (nuevos.isEmpty || !mounted) return;
      AlertasService.cargar()
          .then((c) => AlertasService.avisar(c, urgente: false));
      // Como las respuestas: una tarjeta arriba, que no tapa acordes ni letra.
      AvisoSuperior.mostrar(context.l10n.consolaMensaje, nuevos.join('\n'),
          duracion: const Duration(seconds: 10));
    }, onError: (_) {});
  }

  void _vigilarRespuestas() {
    _respuestasSub = FirebaseFirestore.instance
        .collection('salas')
        .doc(widget.codigoSala)
        .collection('pedidos')
        .where('nombre', isEqualTo: widget.userName)
        .orderBy('createdAt', descending: true)
        .limit(10)
        .snapshots()
        .listen((s) {
      final aviso = _avisoDeRespuesta(s);
      if (aviso == null || !mounted) return;
      // En Pedidos la respuesta ya se ve en la lista: ni tarjeta ni sonido.
      if (_estaEnPedidos()) return;
      AlertasService.cargar().then((c) {
        AlertasService.avisar(c, urgente: false);
      });
      AvisoSuperior.mostrar(aviso.etiqueta, aviso.texto);
    }, onError: (_) {});
  }

  /// ¿La persona está mirando la pantalla de Pedidos? (Con la sala en pantalla
  /// ancha, Pedidos siempre está a la vista.) Si hay un cifrado, un PDF u otra
  /// pantalla encima, no.
  bool _estaEnPedidos() {
    final ruta = ModalRoute.of(context);
    if (ruta != null && !ruta.isCurrent) return false;
    if (esSalaAncha(context, _pestanas)) return true;
    final i = _pestanas.indexOf(PestanaSala.pedidos);
    return i >= 0 && _tabController.index == i;
  }

  /// Texto del aviso si en este cambio la consola respondió o atendió un
  /// pedido; null si no hay nada nuevo (o es la primera carga).
  ({String etiqueta, String texto})? _avisoDeRespuesta(
      QuerySnapshot<Map<String, dynamic>> s) {
    final l = context.l10n;
    ({String etiqueta, String texto})? aviso;
    for (final cambio in s.docChanges) {
      final d = cambio.doc.data();
      if (d == null) continue;
      final nuevo = (
        atendido: d['atendido'] == true,
        respuesta: (d['respuesta'] ?? '') as String,
      );
      final antes = _estadoRespuestas[cambio.doc.id];
      _estadoRespuestas[cambio.doc.id] = nuevo;
      if (!_respuestasCargadas || antes == null) continue;
      if (nuevo.respuesta.isNotEmpty && nuevo.respuesta != antes.respuesta) {
        aviso = (etiqueta: l.consolaTeRespondio, texto: nuevo.respuesta);
      } else if (nuevo.atendido && !antes.atendido) {
        aviso = (etiqueta: l.pedidoAtendido, texto: '${d['pedido']}');
      }
    }
    _respuestasCargadas = true;
    return aviso;
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _messenger = ScaffoldMessenger.of(context);
  }

  /// Escucha si hay conexión con Firestore y muestra un aviso fijo cuando se
  /// pierde: así nadie cree que un pedido llegó cuando no hay red.
  void _vigilarConexion() {
    // Escucha el documento de presencia PROPIO, que casi nunca cambia (antes
    // escuchaba el último pedido de la sala, y cada pedido nuevo o cada cambio
    // en él costaba una lectura a todos los músicos). Si todavía no existe
    // (invitados) alcanza igual: solo importa si la respuesta vino del servidor.
    _conexionSub = FirebaseFirestore.instance
        .collection('salas')
        .doc(widget.codigoSala)
        .collection('miembros')
        .doc(AuthService.currentUser?.uid ?? 'sin-sesion')
        .snapshots(includeMetadataChanges: true)
        .listen((s) {
      final desdeCache = s.metadata.isFromCache;
      if (!desdeCache) _vioServidor = true;
      final sin = mostrarAvisoSinConexion(
          vioServidor: _vioServidor, desdeCache: desdeCache);
      if (sin == _avisoSinConexion || !mounted) return;
      _avisoSinConexion = sin;
      final messenger = ScaffoldMessenger.of(context);
      if (sin) {
        messenger.showMaterialBanner(MaterialBanner(
          content: Text(context.l10n.sinConexionAviso),
          leading: const Icon(Icons.wifi_off),
          actions: [
            TextButton(
                onPressed: messenger.hideCurrentMaterialBanner,
                child: Text(context.l10n.entendido))
          ],
        ));
      } else {
        messenger.hideCurrentMaterialBanner();
      }
    }, onError: (_) {});
  }

  /// Cambia las pestañas visibles quedándose, si sigue visible, en la que
  /// se estaba mirando.
  void _aplicarPestanas(List<PestanaSala> nuevas) {
    if (listEquals(nuevas, _pestanas)) return;
    final actual = _pestanas[_tabController.index];
    final indice = nuevas.indexOf(actual);
    _tabController.dispose();
    setState(() {
      _pestanas = nuevas;
      _tabController = TabController(
          length: nuevas.length,
          vsync: this,
          initialIndex: indice < 0 ? 0 : indice);
    });
  }

  Future<void> _elegirPestanas() async {
    final elegidas = await elegirPestanasSala(context,
        todas: _todasLasPestanas, visibles: _pestanas);
    if (elegidas == null || !mounted) return;
    await PestanasSalaService.guardar('musico', elegidas);
    _aplicarPestanas(elegidas);
  }

  /// Swipe hacia arriba en el visor de PDF/cifrado: vuelve a la sala y, si
  /// el usuario tiene la pestaña de Pedidos visible, la muestra.
  void _irAPedidos(Widget visorActual) {
    setState(() => _ultimoVisor = visorActual);

    Navigator.pop(context);

    final pedidos = _pestanas.indexOf(PestanaSala.pedidos);

    if (pedidos >= 0) _tabController.animateTo(pedidos);
  }

  /// Swipe hacia abajo sobre la pestaña de Pedidos vuelve al último

  /// PDF/cifrado que se estaba viendo. Se usa Listener (no GestureDetector)

  /// para no competir por el gesto con el scroll de las listas internas.

  void _manejarSwipeAbajoEnPedidos(PointerUpEvent evento) {
    if (_inicioArrastrePedidos == null || _ultimoVisor == null) return;

    final delta = evento.position - _inicioArrastrePedidos!;

    _inicioArrastrePedidos = null;

    if (delta.dy > 80 && delta.dy.abs() > delta.dx.abs()) {
      Navigator.push(context, MaterialPageRoute(builder: (_) => _ultimoVisor!));
    }
  }

  void _togglePantallaEncendida() {
    setState(() => _pantallaEncendida = !_pantallaEncendida);

    if (_pantallaEncendida) {
      WakelockPlus.enable();
    } else {
      WakelockPlus.disable();
    }
  }

  Future<void> _cerrarSesion(BuildContext context) async {
    // Se libera el nombre para que otra persona pueda usarlo en esta sala.
    await MensajesSalaService.liberarNombre(widget.codigoSala, widget.userName);
    await borrarSesionDeSala();

    if (!context.mounted) return;

    irAlSalirDeSala(context, volverAMisSalas: widget.volverAMisSalas);
  }

  Future<void> _enviarMensaje(String texto, {bool? urgenteForzado}) async {
    final limpio = texto.trim();
    if (limpio.isEmpty) return;
    // El texto ya salió armado con el modo elegido: el selector vuelve a "Más".
    if (_modoMenos) setState(() => _modoMenos = false);
    final urgente = urgenteForzado ?? _esUrgente;
    final l = context.l10n;
    final messenger = ScaffoldMessenger.of(context);
    if (_esUrgente) setState(() => _esUrgente = false);
    // "Enviado" solo cuando de verdad llegó (o se avisa que quedó en cola / falló).
    final resultado = await esperarEnvio(FirestoreService.enviarPedido(
      codigo: widget.codigoSala,
      nombre: widget.userName,
      rol: widget.rol,
      pedido: limpio,
      urgente: urgente,
    ));
    if (!mounted) return;
    messenger.hideCurrentSnackBar();
    switch (resultado) {
      case ResultadoEnvio.enviado:
        messenger.showSnackBar(SnackBar(
          content: Text(urgente ? l.urgenteEnviado(limpio) : l.enviado(limpio)),
          duration: const Duration(milliseconds: 600),
          backgroundColor: urgente ? Colors.redAccent : null,
        ));
      case ResultadoEnvio.pendiente:
        messenger.showSnackBar(SnackBar(
          content: Text(l.pedidoPendienteSinConexion),
          duration: const Duration(seconds: 6),
          backgroundColor: Colors.orange.shade800,
        ));
      case ResultadoEnvio.fallo:
        messenger.showSnackBar(SnackBar(
          content: Text(l.noSePudoEnviarPedido),
          duration: const Duration(seconds: 8),
          backgroundColor: Colors.redAccent,
          action: SnackBarAction(
              label: l.reintentar,
              onPressed: () => _enviarMensaje(limpio, urgenteForzado: urgente)),
        ));
    }
  }

  void _cambiarModoPedido(bool menos) {
    if (menos != _modoMenos) setState(() => _modoMenos = menos);
  }

  /// Un botón de pedido rápido (frase o fuente) con el color indicado.
  Widget _botonPedido(String texto, Color color, VoidCallback alTocar) {
    return ElevatedButton(
      style: ElevatedButton.styleFrom(
        padding: const EdgeInsets.symmetric(horizontal: 2),
        backgroundColor: color.withValues(alpha: 0.05),
        elevation: 0,
        shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(6),
            side: BorderSide(color: color.withValues(alpha: 0.2))),
      ),
      onPressed: alTocar,
      // Con la letra muy grande una palabra larga ("coordinador") no entra
      // en el botón y se cortaba: se limita cuánto crece solo acá.
      child: MediaQuery.withClampedTextScaling(
        maxScaleFactor: 1.15,
        child: Text(texto,
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w500)),
      ),
    );
  }

  /// Los dos botones grandes "Más" / "Menos": el que está elegido va relleno.
  Widget _selectorMasMenos() {
    final l = context.l10n;
    const colorMenos = Colors.deepOrangeAccent;
    Widget opcion(
        {required String texto,
        required IconData icono,
        required bool activo,
        required Color color,
        required VoidCallback alTocar}) {
      final contenido = Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(icono, size: 18),
          const SizedBox(width: 6),
          Flexible(
              child: Text(texto,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                      fontSize: 16, fontWeight: FontWeight.w600))),
        ],
      );
      return SizedBox(
        height: 44,
        child: activo
            ? FilledButton(
                style: FilledButton.styleFrom(
                    backgroundColor: color, foregroundColor: Colors.black),
                onPressed: alTocar,
                child: contenido)
            : OutlinedButton(
                style: OutlinedButton.styleFrom(
                    side: BorderSide(color: color.withValues(alpha: 0.5)),
                    foregroundColor: color),
                onPressed: alTocar,
                child: contenido),
      );
    }

    return Row(
      children: [
        Expanded(
          child: opcion(
              texto: l.modoMas,
              icono: Icons.arrow_upward,
              activo: !_modoMenos,
              color: context.acento,
              alTocar: () => _cambiarModoPedido(false)),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: opcion(
              texto: l.modoMenos,
              icono: Icons.arrow_downward,
              activo: _modoMenos,
              color: colorMenos,
              alTocar: () => _cambiarModoPedido(true)),
        ),
      ],
    );
  }

  /// Selector Más / Menos con una fuente por botón, y debajo las frases
  /// rápidas de la persona.
  Widget _construirGridFrases(List<String> pedidosRapidos,
      [List<String>? fuentesPropias]) {
    final l = context.l10n;
    // Los botones salen en el orden en que cada persona los acomodó.
    final fuentes = fuentesPropias ?? AppConstants.fuentesPedido(l);
    final colorModo = _modoMenos ? Colors.deepOrangeAccent : context.acento;
    const delegado = SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 3,
        childAspectRatio: 1.8,
        crossAxisSpacing: 6,
        mainAxisSpacing: 6);
    return CustomScrollView(
      slivers: [
        SliverToBoxAdapter(
          child: Padding(
              padding: const EdgeInsets.fromLTRB(8, 8, 8, 0),
              child: _selectorMasMenos()),
        ),
        SliverPadding(
          padding: const EdgeInsets.fromLTRB(8, 8, 8, 0),
          sliver: SliverGrid(
            gridDelegate: delegado,
            delegate: SliverChildBuilderDelegate(
              (context, i) => _botonPedido(
                capitalizar(fuentes[i]),
                colorModo,
                () => _enviarMensaje(_modoMenos
                    ? l.pedirMenos(fuentes[i].toLowerCase())
                    : l.pedirMas(fuentes[i].toLowerCase())),
              ),
              childCount: fuentes.length,
            ),
          ),
        ),
        SliverPadding(
          padding: const EdgeInsets.all(8),
          sliver: SliverGrid(
            gridDelegate: delegado,
            delegate: SliverChildBuilderDelegate(
              (context, i) => _botonPedido(pedidosRapidos[i], context.acento,
                  () => _enviarMensaje(pedidosRapidos[i])),
              childCount: pedidosRapidos.length,
            ),
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBarAtras(
        title: InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: () => mostrarCompartirSala(context, widget.codigoSala),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                '${widget.userName} (${rolParaMostrar(context.l10n, widget.rol)})',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontSize: 16),
              ),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  // Con más botones en la barra el título tiene poco lugar: se
                  // muestra solo el código (el ícono de QR ya dice que es la sala)
                  // y, si aun así no entra, se achica en vez de desbordar.
                  Flexible(
                    child: Text(
                      widget.codigoSala,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                          color: context.acento),
                    ),
                  ),
                  const SizedBox(width: 4),
                  Icon(Icons.qr_code_2, size: 16, color: context.acento),
                ],
              ),
            ],
          ),
        ),
        centerTitle: true,

        leading: IconButton(
          icon: const Icon(Icons.exit_to_app),
          tooltip: context.l10n.salirDeLaSala,
          onPressed: () async {
            if (await confirmarSalidaSala(context) && context.mounted) {
              _cerrarSesion(context);
            }
          },
        ),

        actions: [
          const BotonAyuda(ayudaSala),
          IconButton(
            icon: Icon(
                _pantallaEncendida ? Icons.lightbulb : Icons.lightbulb_outline),
            tooltip: _pantallaEncendida
                ? context.l10n.pantallaSiempreEncendidaActivado
                : context.l10n.pantallaSiempreEncendidaDesactivado,
            onPressed: _togglePantallaEncendida,
          ),
          IconButton(
            icon: const Icon(Icons.view_carousel_outlined),
            tooltip: context.l10n.elegirQueVerEnLa,
            onPressed: _elegirPestanas,
          ),
          IconButton(
            icon: const Icon(Icons.lock_outline),
            tooltip: context.l10n.modoShow,
            onPressed: ModoShow.activar,
          ),
          const BloqueoSalida(),
        ],

        // Con una sola pestaña elegida no hace falta la barra.
        bottom: (_pestanas.length < 2 || esSalaAncha(context, _pestanas))
            ? null
            : TabBar(
                controller: _tabController,
                isScrollable: pestanasApretadas(context, _pestanas.length),
                tabAlignment: pestanasApretadas(context, _pestanas.length)
                    ? TabAlignment.center
                    : null,
                tabs: [
                  for (final p in _pestanas) Tab(text: p.etiqueta(context.l10n))
                ],
              ),
      ),
      floatingActionButton: botonVolverAlVisor(
          visor: _ultimoVisor,
          controlador: _tabController,
          pestanas: _pestanas),
      body: AvisoEscenarioDeSala(
        codigoSala: widget.codigoSala,
        pestanaOculta:
            _pestanasCargadas && !_pestanas.contains(PestanaSala.escenario),
        alVer: _verEscenario,
        child: cuerpoDeSala(
          context: context,
          controller: _tabController,
          pestanas: _pestanas,
          contenido: _contenidoDePestanas({
            PestanaSala.pedidos: ConBotonVolverAlVisor(
              visor: _ultimoVisor,
              child: Listener(
                onPointerDown: (e) => _inicioArrastrePedidos = e.position,
                onPointerUp: _manejarSwipeAbajoEnPedidos,
                child: LayoutBuilder(builder: (context, caja) {
                  final grilla = Builder(builder: (context) {
                    final user = AuthService.currentUser;

                    if (user == null || user.isAnonymous) {
                      return _construirGridFrases(
                          AppConstants.pedidosRapidos(context.l10n));
                    }

                    return StreamBuilder<List<String>?>(
                      stream: FuentesService.streamFuentes(user.uid),
                      builder: (context, snapFuentes) =>
                          StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
                        stream: FrasesService.streamFrases(user.uid),
                        builder: (context, snapshot) {
                          final docs = snapshot.data?.docs;

                          final pedidosRapidos = (docs == null || docs.isEmpty)
                              ? AppConstants.pedidosRapidos(context.l10n)
                              : docs
                                  .map((d) => d.data()['texto'] as String)
                                  .toList();

                          return _construirGridFrases(
                              pedidosRapidos, snapFuentes.data);
                        },
                      ),
                    );
                  });
                  final entrada = Padding(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                    child: Row(
                      children: [
                        Expanded(
                          child: TextField(
                            controller: _customPedidoController,
                            style: const TextStyle(fontSize: 14),
                            inputFormatters: [
                              LengthLimitingTextInputFormatter(
                                  kMaxCaracteresPedido)
                            ],
                            textInputAction: TextInputAction.send,
                            onSubmitted: (t) {
                              _enviarMensaje(t);

                              _customPedidoController.clear();
                            },
                            decoration: InputDecoration(
                              hintText:
                                  context.l10n.escribirPedidoPersonalizado,
                              isDense: true,
                              contentPadding: const EdgeInsets.symmetric(
                                  horizontal: 12, vertical: 10),
                              border: const OutlineInputBorder(),
                            ),
                          ),
                        ),
                        const SizedBox(width: 4),
                        IconButton(
                          icon: Icon(Icons.priority_high,
                              color:
                                  _esUrgente ? Colors.redAccent : Colors.grey),
                          tooltip: _esUrgente
                              ? context.l10n.pedidoUrgenteActivado
                              : context.l10n.marcarElProximoPedidoComo,
                          onPressed: () =>
                              setState(() => _esUrgente = !_esUrgente),
                        ),
                        const SizedBox(width: 4),
                        IconButton.filled(
                          icon: const Icon(Icons.send, size: 18),
                          style: _esUrgente
                              ? IconButton.styleFrom(
                                  backgroundColor: Colors.redAccent)
                              : null,
                          onPressed: () {
                            _enviarMensaje(_customPedidoController.text);

                            _customPedidoController.clear();
                          },
                        ),
                      ],
                    ),
                  );
                  final etiqueta = Padding(
                      padding: const EdgeInsets.symmetric(vertical: 6),
                      child: Text(context.l10n.misUltimosPedidos,
                          style: const TextStyle(
                              fontSize: 12,
                              color: Colors.grey,
                              letterSpacing: 1.1)));
                  final historial = StreamBuilder<QuerySnapshot>(
                    stream: FirebaseFirestore.instance
                        .collection('salas')
                        .doc(widget.codigoSala)
                        .collection('pedidos')
                        .where('nombre', isEqualTo: widget.userName)
                        .orderBy('createdAt', descending: true)
                        .limit(10)
                        .snapshots(),
                    builder: (context, snapshot) {
                      if (snapshot.hasError) {
                        return Center(
                            child: Text(
                                context.l10n.error(
                                    mensajeError(context.l10n, snapshot.error)),
                                style: const TextStyle(fontSize: 14)));
                      }

                      if (!snapshot.hasData) {
                        return const Center(child: CircularProgressIndicator());
                      }

                      final docs = snapshot.data!.docs;

                      if (docs.isEmpty) {
                        return Center(
                            child: Text(context.l10n.sinPedidosPropios,
                                style: const TextStyle(
                                    color: Colors.grey, fontSize: 14)));
                      }

                      return ListView.builder(
                        itemCount: docs.length,
                        itemBuilder: (context, i) {
                          final doc = docs[i];

                          final data = doc.data() as Map<String, dynamic>;

                          final isAtendido = data['atendido'] ?? false;

                          final esUrgente = data['urgente'] ?? false;

                          final respuestaTecnico = data['respuesta'] ?? '';

                          return GestureDetector(
                            onLongPress: () async {
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text(context.l10n
                                      .eliminandoPedido(data['pedido'])),
                                  duration: const Duration(seconds: 2),
                                  backgroundColor: Colors.redAccent,
                                ),
                              );

                              await FirestoreService.eliminarPedidoIndividual(
                                  widget.codigoSala, doc.id);
                            },
                            child: ListTile(
                              dense: true,
                              visualDensity: VisualDensity.compact,
                              leading: Builder(builder: (context) {
                                final estado = estadoDePedido(data);
                                final l = context.l10n;
                                return Tooltip(
                                  message: switch (estado) {
                                    EstadoPedido.atendido => l.pedidoAtendido,
                                    EstadoPedido.visto => l.pedidoVisto,
                                    EstadoPedido.enviado => l.pedidoEnviado,
                                  },
                                  child: Icon(
                                    switch (estado) {
                                      EstadoPedido.atendido =>
                                        Icons.check_circle,
                                      EstadoPedido.visto => Icons.done_all,
                                      EstadoPedido.enviado => esUrgente
                                          ? Icons.priority_high
                                          : Icons.access_time_filled,
                                    },
                                    color: switch (estado) {
                                      EstadoPedido.atendido => Colors.green,
                                      EstadoPedido.visto => Colors.lightBlue,
                                      EstadoPedido.enviado => esUrgente
                                          ? Colors.redAccent
                                          : Colors.orange,
                                    },
                                    size: 16,
                                  ),
                                );
                              }),
                              title: Text(
                                "${data['pedido']}",
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: esUrgente && !isAtendido
                                      ? FontWeight.bold
                                      : null,
                                  decoration: isAtendido
                                      ? TextDecoration.lineThrough
                                      : null,
                                ),
                              ),
                              subtitle: respuestaTecnico.isNotEmpty
                                  ? Text(
                                      context.l10n.consola(respuestaTecnico),
                                      style: TextStyle(
                                          fontSize: 13,
                                          fontWeight: FontWeight.bold,
                                          color: context.acento),
                                    )
                                  : null,
                            ),
                          );
                        },
                      );
                    },
                  );
                  // En horizontal (poca altura) una sola columna no deja lugar para
                  // las frases: se ponen al costado del texto y del historial.
                  // Se decide con el alto de la pantalla, no con el de esta caja:
                  // al abrirse el teclado la caja se achica, el diseño cambiaría
                  // a mitad del toque, se recrearía el campo y se cerraría el
                  // teclado.
                  if (MediaQuery.sizeOf(context).height < 500 ||
                      caja.maxWidth >= 800) {
                    return Row(
                      children: [
                        Expanded(flex: 3, child: grilla),
                        Expanded(
                          flex: 2,
                          child: Column(
                            children: [
                              entrada,
                              const Divider(thickness: 1, height: 1),
                              etiqueta,
                              Expanded(child: historial),
                            ],
                          ),
                        ),
                      ],
                    );
                  }
                  // La barrita se arrastra hacia abajo o arriba para dar más lugar
                  // a las frases o a "Mis últimos pedidos".
                  return ValueListenableBuilder<double>(
                    valueListenable: DivisionPedidos.frases,
                    builder: (context, fraccion, _) => Column(
                      children: [
                        Expanded(
                            flex: (fraccion * 1000).round(), child: grilla),
                        entrada,
                        GestureDetector(
                          behavior: HitTestBehavior.opaque,
                          onVerticalDragStart: (_) =>
                              _inicioArrastrePedidos = null,
                          onVerticalDragUpdate: (d) {
                            final util = caja.maxHeight - 130;
                            if (util <= 0) return;
                            DivisionPedidos.frases.value =
                                DivisionPedidos.limitar(
                                    DivisionPedidos.frases.value +
                                        d.delta.dy / util);
                          },
                          onVerticalDragEnd: (_) => DivisionPedidos.guardar(
                              DivisionPedidos.frases.value),
                          child: Column(
                            children: [
                              const Divider(thickness: 1, height: 1),
                              Padding(
                                padding: const EdgeInsets.only(top: 6),
                                child: Container(
                                  width: 40,
                                  height: 4,
                                  decoration: BoxDecoration(
                                    color: Colors.grey.withValues(alpha: 0.6),
                                    borderRadius: BorderRadius.circular(2),
                                  ),
                                ),
                              ),
                              etiqueta,
                            ],
                          ),
                        ),
                        Expanded(
                            flex: ((1 - fraccion) * 1000).round(),
                            child: historial),
                      ],
                    ),
                  );
                }),
              ),
            ),
            PestanaSala.setlist: SetlistTab(
              codigoSala: widget.codigoSala,
              nombreUsuario: widget.userName,
              onIrAPedidos: _irAPedidos,
            ),
            PestanaSala.secuencias: SecuenciasTab(
              codigoSala: widget.codigoSala,
              nombreUsuario: widget.userName,
            ),
            PestanaSala.escenario: EscenarioTab(codigoSala: widget.codigoSala),
          }),
        ),
      ),
    );
  }

  /// El contenido de las pestañas elegidas, en orden.
  List<Widget> _contenidoDePestanas(Map<PestanaSala, Widget> contenido) =>
      [for (final p in _pestanas) contenido[p]!];
}

// --- LISTA DE TEMAS COMPARTIDA (SETLIST DE SALA) ---

/// Pide la nota de sonido de un tema y la guarda. El controlador se crea acá,
/// fuera del builder del diálogo (DF-23).
Future<void> editarNotaSonido(BuildContext context, String codigoSala,
    String itemId, String notaActual) async {
  final controlador = TextEditingController(text: notaActual);
  final texto = await showDialog<String>(
    context: context,
    builder: (c) => AlertDialog(
      scrollable: true,
      title: Text(c.l10n.notaDeSonido),
      content: TextField(
        controller: controlador,
        autofocus: true,
        maxLength: kMaxNotaSonido,
        maxLines: 4,
        minLines: 2,
        textCapitalization: TextCapitalization.sentences,
        decoration: InputDecoration(
            hintText: c.l10n.notaDeSonidoHint,
            border: const OutlineInputBorder()),
      ),
      actions: [
        TextButton(
            onPressed: () => Navigator.pop(c), child: Text(c.l10n.cancelar)),
        TextButton(
            onPressed: () => Navigator.pop(c, controlador.text),
            child: Text(c.l10n.guardar)),
      ],
    ),
  );
  // El diálogo sigue animando su cierre un instante más: liberar el
  // controlador recién después evita el error "usado tras dispose".
  Future.delayed(const Duration(milliseconds: 500), controlador.dispose);
  if (texto == null) return;
  try {
    await SetlistService.guardarNotaSonido(codigoSala, itemId, texto);
  } catch (_) {}
}

/// Tarjeta fija de la consola del sonidista: el tema actual del setlist, su
/// nota de sonido y el siguiente. Se actualiza en vivo y, si el tema nuevo
/// tiene nota, avisa con la alerta suave (según la configuración de cada uno).
class TarjetaTemaActual extends StatefulWidget {
  final String codigoSala;
  const TarjetaTemaActual({super.key, required this.codigoSala});

  @override
  State<TarjetaTemaActual> createState() => _TarjetaTemaActualState();
}

class _TarjetaTemaActualState extends State<TarjetaTemaActual> {
  AlertasConfig _alertas = const AlertasConfig();
  bool _primeraVez = true;
  String? _ultimoId;

  @override
  void initState() {
    super.initState();
    AlertasService.cargar().then((c) {
      if (mounted) _alertas = c;
    });
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: SetlistService.streamSetlist(widget.codigoSala),
      builder: (context, snapshot) {
        final docs = snapshot.data?.docs;
        if (docs == null || docs.isEmpty) return const SizedBox.shrink();
        final pos = temaActualSegunProximo(docs.map((d) => d.data()).toList());
        if (pos.actual == null) return const SizedBox.shrink();
        final actual = docs[pos.actual!];
        final titulo = actual.data()['titulo'] as String? ?? '';
        final nota = actual.data()['notaSonido'] as String? ?? '';
        final siguiente = pos.siguiente == null
            ? null
            : docs[pos.siguiente!].data()['titulo'] as String?;
        // Aviso suave al pasar a un tema con nota (no al abrir la pantalla).
        if (!_primeraVez && actual.id != _ultimoId && nota.isNotEmpty) {
          scheduleMicrotask(
              () => AlertasService.avisar(_alertas, urgente: false));
        }
        _primeraVez = false;
        _ultimoId = actual.id;
        return SizedBox(
            width: double.infinity,
            child: Card(
              margin: const EdgeInsets.fromLTRB(12, 8, 12, 4),
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(context.l10n.temaActualTitulo,
                        style: TextStyle(
                            fontSize: 12,
                            letterSpacing: 1,
                            color: Theme.of(context)
                                .colorScheme
                                .onSurfaceVariant)),
                    const SizedBox(height: 2),
                    Text(titulo,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                            fontSize: 18, fontWeight: FontWeight.bold)),
                    if (nota.isNotEmpty) ...[
                      const SizedBox(height: 6),
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Icon(Icons.graphic_eq,
                              size: 18, color: context.acento),
                          const SizedBox(width: 6),
                          Expanded(
                              child: Text(nota,
                                  style: TextStyle(
                                      fontSize: 15, color: context.acento))),
                        ],
                      ),
                    ],
                    if (siguiente != null) ...[
                      const SizedBox(height: 6),
                      Text(context.l10n.temaSiguiente(siguiente),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                              fontSize: 12,
                              color: Theme.of(context)
                                  .colorScheme
                                  .onSurfaceVariant)),
                    ],
                  ],
                ),
              ),
            ));
      },
    );
  }
}

class SetlistTab extends StatelessWidget {
  final String codigoSala;

  final String nombreUsuario;

  /// Swipe hacia arriba en el visor de PDF/cifrado llama esto para volver

  /// a la pestaña de Pedidos de la pantalla que contiene este SetlistTab

  /// (RequestScreen o SonidistaPage). Recibe el widget del visor actual

  /// para poder reabrirlo con un swipe hacia abajo desde Pedidos.

  final void Function(Widget visorActual)? onIrAPedidos;

  /// El sonidista puede ver el setlist y marcar temas como tocados/pausados,
  /// pero no reordenar, borrar, ni cambiar el tono (transposición) — eso
  /// queda a criterio de los músicos/cantantes que arman el repertorio.
  final bool esSonidista;

  const SetlistTab({
    super.key,
    required this.codigoSala,
    required this.nombreUsuario,
    this.onIrAPedidos,
    this.esSonidista = false,
  });

  Future<void> _agregarCancion(BuildContext context) async {
    // Si algún campo (ej. el de pedidos) tenía el foco, el teclado no debe
    // seguir abierto ni reaparecer al volver de las hojas de abajo.
    FocusManager.instance.primaryFocus?.unfocus();
    final opcion = await showModalBottomSheet<String>(
      context: context,
      builder: (context) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: Icon(Icons.library_music, color: context.acento),
              title: Text(context.l10n.desdeMiBiblioteca),
              onTap: () => Navigator.pop(context, 'biblioteca'),
            ),
            ListTile(
              leading: Icon(Icons.search, color: context.acento),
              title: Text(context.l10n.buscarEnBibliotecasDeLa),
              onTap: () => Navigator.pop(context, 'buscar'),
            ),
          ],
        ),
      ),
    );

    if (opcion == null || !context.mounted) return;

    if (opcion == 'biblioteca') {
      await _elegirDesdeBiblioteca(context);
    } else {
      await _buscarEntreCompaneros(context);
    }
    FocusManager.instance.primaryFocus?.unfocus();
  }

  /// Arma una función que compara una canción con el setlist de la sala (ver
  /// [repetidaEnSetlist]) para mostrarla apagada, o con un aviso de tono, y que
  /// no se agregue dos veces.
  Future<({bool apagada, String? otroTono}) Function(Map<String, dynamic>)>
      _detectorDeRepetidas() async {
    final lista = await SetlistService.streamSetlist(codigoSala).first;
    final temas = [for (final d in lista.docs) d.data()];
    return (c) => repetidaEnSetlist(c, temas);
  }

  /// Fila apagada de una canción que ya está en el setlist.
  Widget _filaYaEnSetlist(BuildContext context, String titulo) => ListTile(
        enabled: false,
        leading: const Icon(Icons.check_circle_outline, color: Colors.grey),
        title: Text(titulo, style: const TextStyle(color: Colors.grey)),
        subtitle: Text(context.l10n.yaEstaEnElSetlist,
            style: const TextStyle(color: Colors.grey)),
      );

  Future<void> _elegirDesdeBiblioteca(BuildContext context) async {
    final user = AuthService.currentUser;

    if (user == null || user.isAnonymous) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(context.l10n.necesitasIniciarSesionParaUsar)),
      );

      return;
    }

    // Los controladores se crean ANTES de abrir la hoja: si se crearan dentro
    // de builder, cada vez que aparece o se va el teclado la hoja se vuelve a
    // armar y lo escrito se perdía.
    final controllerTitulo = TextEditingController();

    final controllerTonalidad = TextEditingController();

    final esPro = kFuncionesProGratisPorAhora ||
        await UsuarioService.streamEsPro(user.uid).first;
    final yaEnLista = await _detectorDeRepetidas();
    if (!context.mounted) return;

    // Las canciones tildadas (por id), en el orden en que se fueron eligiendo.
    final elegidas = <String, Map<String, dynamic>>{};

    final seleccion = await showModalBottomSheet<List<Map<String, dynamic>>>(
      context: context,
      isScrollControlled: true,
      builder: (context) {
        // La hoja sube con el teclado para que los resultados se vean arriba.
        return Padding(
          padding:
              EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
          child: StatefulBuilder(
            builder: (context, setModalState) => DraggableScrollableSheet(
              expand: false,
              initialChildSize: 0.85,
              maxChildSize: 0.95,
              builder: (context, scrollController) =>
                  StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
                stream: RepertorioService.streamRepertorio(user.uid),
                builder: (context, snapshot) {
                  if (!snapshot.hasData) {
                    return const Center(child: CircularProgressIndicator());
                  }

                  final docs =
                      RepertorioService.ordenarPorTitulo(snapshot.data!.docs);

                  if (docs.isEmpty) {
                    return Center(
                        child: Text(context.l10n.tuBibliotecaEstaVacia));
                  }

                  final canciones =
                      docs.map((d) => {...d.data(), 'id': d.id}).toList();
                  final usables = esPro
                      ? null
                      : idsUsablesGratis(canciones, kMaxPdfsGratis);

                  final docsFiltrados =
                      RepertorioService.filtrarPorTituloYTonalidad(
                    canciones,
                    titulo: controllerTitulo.text,
                    tonalidad: controllerTonalidad.text,
                  );

                  return Column(
                    children: [
                      Padding(
                        padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
                        child: Row(
                          children: [
                            Expanded(
                              child: TextField(
                                controller: controllerTitulo,
                                onChanged: (_) => setModalState(() {}),
                                decoration: InputDecoration(
                                  hintText: context.l10n.titulo,
                                  isDense: true,
                                  prefixIcon:
                                      const Icon(Icons.search, size: 20),
                                  contentPadding: const EdgeInsets.symmetric(
                                      horizontal: 12, vertical: 10),
                                  border: OutlineInputBorder(
                                      borderRadius: BorderRadius.circular(8)),
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: TextField(
                                controller: controllerTonalidad,
                                onChanged: (_) => setModalState(() {}),
                                decoration: InputDecoration(
                                  hintText: context.l10n.tonalidad,
                                  isDense: true,
                                  prefixIcon:
                                      const Icon(Icons.music_note, size: 20),
                                  contentPadding: const EdgeInsets.symmetric(
                                      horizontal: 12, vertical: 10),
                                  border: OutlineInputBorder(
                                      borderRadius: BorderRadius.circular(8)),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      if (docsFiltrados.isNotEmpty &&
                          (controllerTitulo.text.trim().isNotEmpty ||
                              controllerTonalidad.text.trim().isNotEmpty))
                        CantidadResultados(docsFiltrados.length),
                      Expanded(
                        child: docsFiltrados.isEmpty
                            ? SinResultadosBusqueda(
                                busqueda:
                                    controllerTitulo.text.trim().isNotEmpty
                                        ? controllerTitulo.text
                                        : controllerTonalidad.text,
                                alLimpiar: () => setModalState(() {
                                  controllerTitulo.clear();
                                  controllerTonalidad.clear();
                                }),
                              )
                            : ListView.builder(
                                controller: scrollController,
                                itemCount: docsFiltrados.length,
                                itemBuilder: (context, i) {
                                  final data = docsFiltrados[i];

                                  if (usables != null &&
                                      !usables.contains(data['id'])) {
                                    return ListTile(
                                      leading: const Icon(Icons.lock_outline,
                                          color: Colors.grey),
                                      title: Text(
                                          data['titulo'] as String? ?? '',
                                          style: const TextStyle(
                                              color: Colors.grey)),
                                      subtitle:
                                          Text(context.l10n.fueraDelCupoGratis),
                                    );
                                  }

                                  final repetida = yaEnLista(data);
                                  if (repetida.apagada) {
                                    return _filaYaEnSetlist(context,
                                        data['titulo'] as String? ?? '');
                                  }

                                  final idCancion = '${data['id']}';
                                  final marcada =
                                      elegidas.containsKey(idCancion);
                                  return ListTile(
                                    leading: Icon(
                                        marcada
                                            ? Icons.check_circle
                                            : Icons.picture_as_pdf,
                                        color: context.acento),
                                    tileColor: marcada
                                        ? context.acento.withValues(alpha: 0.12)
                                        : null,
                                    title: TituloResaltado(
                                        titulo: data['titulo'] as String? ?? '',
                                        busqueda: controllerTitulo.text),
                                    subtitle: Text([
                                      data['tonalidad'] as String? ?? '',
                                      if (repetida.otroTono != null)
                                        context.l10n.yaEstaEnElSetlistEnTono(
                                            repetida.otroTono!)
                                    ].where((s) => s.isNotEmpty).join(' · ')),
                                    onTap: () => setModalState(() {
                                      if (marcada) {
                                        elegidas.remove(idCancion);
                                      } else {
                                        elegidas[idCancion] = data;
                                      }
                                    }),
                                  );
                                },
                              ),
                      ),
                      if (elegidas.isNotEmpty)
                        SafeArea(
                          top: false,
                          child: Padding(
                            padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
                            child: SizedBox(
                              width: double.infinity,
                              child: FilledButton.icon(
                                onPressed: () => Navigator.pop(
                                    context, elegidas.values.toList()),
                                icon: const Icon(Icons.playlist_add),
                                label: Text(context.l10n
                                    .agregarNCanciones(elegidas.length)),
                              ),
                            ),
                          ),
                        ),
                    ],
                  );
                },
              ),
            ),
          ),
        );
      },
    );

    if (seleccion == null || seleccion.isEmpty || !context.mounted) return;

    await _confirmarAgregarVarios(context, seleccion);
  }

  /// Trae de una sola vez todas las canciones de todos los que pasaron por
  /// esta sala (compañeros + la propia biblioteca, o null si nadie tiene
  /// biblioteca todavía) para poder filtrarlas en memoria mientras el
  /// usuario escribe, sin golpear Firestore por letra.
  Future<List<Map<String, dynamic>>?> _cargarCancionesDeCompaneros() async {
    final presentes = await MiembrosSalaService.obtenerPresentes(codigoSala);
    if (presentes.isEmpty) return null;
    return RepertorioService.cancionesDeCompaneros(presentes);
  }

  Future<void> _buscarEntreCompaneros(BuildContext context) async {
    final controllerTitulo = TextEditingController();
    final controllerTonalidad = TextEditingController();
    final yaEnLista = await _detectorDeRepetidas();
    if (!context.mounted) return;

    // Las canciones tildadas (por URL del PDF), en el orden en que se eligieron.
    final elegidas = ValueNotifier<Map<String, Map<String, dynamic>>>({});

    final seleccion = await showModalBottomSheet<List<Map<String, dynamic>>>(
      context: context,
      isScrollControlled: true,
      builder: (context) {
        return FutureBuilder<List<Map<String, dynamic>>?>(
          future: _cargarCancionesDeCompaneros(),
          builder: (context, snapshot) {
            return Padding(
              padding: EdgeInsets.only(
                bottom: MediaQuery.of(context).viewInsets.bottom,
                left: 16,
                right: 16,
                top: 16,
              ),
              child: SafeArea(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: TextField(
                            controller: controllerTitulo,
                            decoration: InputDecoration(
                              hintText: context.l10n.titulo,
                              prefixIcon: const Icon(Icons.search),
                              border: const OutlineInputBorder(),
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: TextField(
                            controller: controllerTonalidad,
                            decoration: InputDecoration(
                              hintText: context.l10n.tonalidad,
                              prefixIcon: const Icon(Icons.music_note),
                              border: const OutlineInputBorder(),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    if (snapshot.connectionState == ConnectionState.waiting)
                      const Padding(
                          padding: EdgeInsets.all(16),
                          child: CircularProgressIndicator()),
                    if (snapshot.connectionState != ConnectionState.waiting &&
                        snapshot.hasError)
                      Padding(
                        padding: const EdgeInsets.all(16),
                        child: Text(
                          context.l10n.noSePudoBuscarIntenta,
                          style: const TextStyle(color: Colors.red),
                        ),
                      ),
                    if (snapshot.connectionState != ConnectionState.waiting &&
                        !snapshot.hasError &&
                        snapshot.data == null)
                      Padding(
                        padding: const EdgeInsets.all(16),
                        child: Text(context.l10n.todaviaNoHayBibliotecasPara),
                      ),
                    if (snapshot.connectionState != ConnectionState.waiting &&
                        !snapshot.hasError &&
                        snapshot.data != null)
                      ListenableBuilder(
                        listenable: Listenable.merge(
                            [controllerTitulo, controllerTonalidad, elegidas]),
                        builder: (context, _) {
                          final sugerencias =
                              RepertorioService.filtrarPorTituloYTonalidad(
                            snapshot.data!,
                            titulo: controllerTitulo.text,
                            tonalidad: controllerTonalidad.text,
                          );

                          if (sugerencias.isEmpty) {
                            return SinResultadosBusqueda(
                              busqueda: controllerTitulo.text.trim().isNotEmpty
                                  ? controllerTitulo.text
                                  : controllerTonalidad.text,
                              alLimpiar: () {
                                controllerTitulo.clear();
                                controllerTonalidad.clear();
                              },
                            );
                          }

                          final hayBusqueda =
                              controllerTitulo.text.trim().isNotEmpty ||
                                  controllerTonalidad.text.trim().isNotEmpty;

                          return Flexible(
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                if (hayBusqueda)
                                  CantidadResultados(sugerencias.length),
                                Flexible(
                                  child: ListView.builder(
                                    shrinkWrap: true,
                                    itemCount: sugerencias.length,
                                    itemBuilder: (context, i) {
                                      final data = sugerencias[i];

                                      final tonalidad =
                                          data['tonalidad'] as String? ?? '';

                                      final propietario =
                                          data['propietarioNombre']
                                                  as String? ??
                                              '';

                                      final repetida = yaEnLista(data);
                                      if (repetida.apagada) {
                                        return _filaYaEnSetlist(context,
                                            data['titulo'] as String? ?? '');
                                      }

                                      final claveCancion = '${data['pdfUrl']}';
                                      final marcada = elegidas.value
                                          .containsKey(claveCancion);
                                      return ListTile(
                                        leading: Icon(
                                            marcada
                                                ? Icons.check_circle
                                                : Icons.picture_as_pdf,
                                            color: context.acento),
                                        tileColor: marcada
                                            ? context.acento
                                                .withValues(alpha: 0.12)
                                            : null,
                                        title: TituloResaltado(
                                            titulo:
                                                data['titulo'] as String? ?? '',
                                            busqueda: controllerTitulo.text),
                                        subtitle: Text(
                                          [
                                            tonalidad,
                                            if (propietario.isNotEmpty)
                                              context.l10n.de(propietario),
                                            if (repetida.otroTono != null)
                                              context.l10n
                                                  .yaEstaEnElSetlistEnTono(
                                                      repetida.otroTono!)
                                          ]
                                              .where((s) => s.isNotEmpty)
                                              .join(' · '),
                                        ),
                                        onTap: () {
                                          final nuevas = {...elegidas.value};
                                          if (marcada) {
                                            nuevas.remove(claveCancion);
                                          } else {
                                            nuevas[claveCancion] = data;
                                          }
                                          elegidas.value = nuevas;
                                        },
                                      );
                                    },
                                  ),
                                ),
                              ],
                            ),
                          );
                        },
                      ),
                    ValueListenableBuilder<Map<String, Map<String, dynamic>>>(
                      valueListenable: elegidas,
                      builder: (context, tildadas, _) => tildadas.isEmpty
                          ? const SizedBox.shrink()
                          : Padding(
                              padding: const EdgeInsets.only(top: 8),
                              child: SizedBox(
                                width: double.infinity,
                                child: FilledButton.icon(
                                  onPressed: () => Navigator.pop(
                                      context, tildadas.values.toList()),
                                  icon: const Icon(Icons.playlist_add),
                                  label: Text(context.l10n
                                      .agregarNCanciones(tildadas.length)),
                                ),
                              ),
                            ),
                    ),
                    const SizedBox(height: 12),
                  ],
                ),
              ),
            );
          },
        );
      },
    );

    if (seleccion == null || seleccion.isEmpty || !context.mounted) return;

    await _confirmarAgregarVarios(context, seleccion);
  }

  /// Arma un resumen en texto plano del setlist (orden, título, estado) y

  /// deja elegir entre copiarlo al portapapeles o compartirlo con el share

  /// sheet del sistema/navegador. No depende de Firebase Storage.

  Future<void> _exportarSetlist(BuildContext context) async {
    final snapshot = await SetlistService.streamSetlist(codigoSala).first;

    if (!context.mounted) return;

    final docs = snapshot.docs;

    if (docs.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(context.l10n.elSetlistEstaVacioNo)),
      );

      return;
    }

    final texto = setlistComoTexto(
        context.l10n.setlistSala(codigoSala), [for (final d in docs) d.data()]);

    if (!context.mounted) return;

    await showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(context.l10n.exportarSetlist),
        content: SingleChildScrollView(child: SelectableText(texto)),
        actions: [
          TextButton(
            onPressed: () async {
              await Clipboard.setData(ClipboardData(text: texto));

              if (dialogContext.mounted) {
                ScaffoldMessenger.of(dialogContext).showSnackBar(
                  SnackBar(
                      content: Text(context.l10n.copiadoAlPortapapeles),
                      duration: const Duration(seconds: 1)),
                );
              }
            },
            child: Text(context.l10n.copiar),
          ),
          TextButton(
            onPressed: () => Share.share(texto,
                subject: context.l10n.setlistSala2(codigoSala)),
            child: Text(context.l10n.compartir),
          ),
          TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: Text(context.l10n.cerrar)),
        ],
      ),
    );
  }

  /// Suma varias canciones de una vez, en el orden en que se eligieron. Todas
  /// entran como "Pendiente"; solo la primera queda como "Próximo" si la lista
  /// todavía no tenía uno.
  Future<void> _confirmarAgregarVarios(
      BuildContext context, List<Map<String, dynamic>> canciones) async {
    final validas = [
      for (final c in canciones)
        if ((c['titulo'] as String? ?? '').isNotEmpty &&
            (c['pdfUrl'] as String? ?? '').isNotEmpty)
          c
    ];
    if (validas.isEmpty) return;

    final actual = await SetlistService.streamSetlist(codigoSala).first;
    var hayProximo = SetlistService.indiceProximo(
            actual.docs.map((d) => d.data()).toList()) >=
        0;
    var orden = actual.docs.length;
    var agregadas = 0;
    for (final c in validas) {
      if (orden >= kMaximoSetlist) break;
      await SetlistService.agregarAlSetlist(
        codigoSala: codigoSala,
        titulo: c['titulo'] as String,
        pdfUrl: c['pdfUrl'] as String,
        subidoPor: nombreUsuario,
        orden: orden++,
        tonalidad: c['tonalidad'] as String? ?? '',
        cifradoTexto: c['cifradoTexto'] as String? ?? '',
        cifradoVersion: c['cifradoVersion'] as int?,
        esProximo: !hayProximo,
      );
      hayProximo = true;
      agregadas++;
    }

    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
            content: Text(agregadas == 1
                ? context.l10n.agregado(validas.first['titulo'] as String)
                : context.l10n.cancionesAgregadas(agregadas)),
            duration: const Duration(seconds: 2)),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
        stream: SetlistService.streamSetlist(codigoSala),
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return Center(
                child: Text(context.l10n
                    .error(mensajeError(context.l10n, snapshot.error))));
          }

          if (!snapshot.hasData) {
            return const Center(child: CircularProgressIndicator());
          }

          final docs = snapshot.data!.docs;

          if (docs.isEmpty) {
            return EstadoVacio(
                icono: Icons.queue_music,
                titulo: context.l10n.vacioSetlistTitulo,
                ayuda: context.l10n.vacioSetlistAyuda);
          }

          // Los PDF del setlist se guardan en el celular para abrirlos sin red.
          final urlsPdf = docs
              .map((d) => d.data()['pdfUrl'] as String? ?? '')
              .where((u) => u.isNotEmpty)
              .toSet()
              .toList();

          scheduleMicrotask(() => CachePdfs.precargar(urlsPdf));

          final setlistItems = docs.map((d) {
            final m = d.data();

            return {
              'id': d.id,
              'titulo': m['titulo'] as String? ?? '',
              'pdfUrl': m['pdfUrl'] as String? ?? '',
              'cifradoTexto': m['cifradoTexto'] as String? ?? '',
              'cifradoVersion': m['cifradoVersion'] as int?,
            };
          }).toList();

          String estadoDe(Map<String, dynamic> data) {
            return (data['estado'] as String?) ??
                ((data['completado'] as bool? ?? false)
                    ? 'tocado'
                    : 'pendiente');
          }

          final primerPendienteIndex =
              SetlistService.indiceProximo(docs.map((d) => d.data()).toList());

          Widget construirItem(BuildContext context, int i) {
            final doc = docs[i];

            final data = doc.data();

            final titulo = data['titulo'] as String? ?? '';

            final subidoPor = data['subidoPor'] as String? ?? '';

            final pdfUrl = data['pdfUrl'] as String? ?? '';

            final cifradoTexto = data['cifradoTexto'] as String? ?? '';

            final notaSonido = data['notaSonido'] as String? ?? '';

            final estado = estadoDe(data);

            final completado = estado == 'tocado';

            final pausado = estado == 'pausado';

            final esProximo =
                estado == 'pendiente' && i == primerPendienteIndex;

            const coloresEstado = {
              'pendiente': null,
              'pausado': Colors.orange,
              'tocado': Colors.green,
            };

            const iconosEstado = {
              'pendiente': Icons.check_circle_outline,
              'pausado': Icons.pause_circle_filled,
              'tocado': Icons.check_circle,
            };

            return ListTile(
              key: ValueKey(doc.id),
              tileColor:
                  esProximo ? context.acento.withValues(alpha: 0.06) : null,
              leading: PopupMenuButton<String>(
                tooltip: context.l10n.cambiarEstadoDelTema,
                icon: Icon(iconosEstado[estado],
                    color: coloresEstado[estado] ??
                        context.acento.withValues(alpha: 0.5)),
                onSelected: (nuevoEstado) => nuevoEstado == 'pendiente'
                    ? SetlistService.marcarProximo(
                        codigoSala,
                        doc.id,
                        docs
                            .where((d) => d.data()['proximo'] == true)
                            .map((d) => d.id))
                    : SetlistService.cambiarEstadoYAvanzar(
                        codigoSala,
                        doc.id,
                        nuevoEstado,
                        [for (final d in docs) (id: d.id, datos: d.data())]),
                itemBuilder: (context) => [
                  PopupMenuItem(
                      value: 'pendiente', child: Text(context.l10n.pendiente)),
                  PopupMenuItem(
                      value: 'pausado',
                      child: Text(context.l10n.pausadoCorteTecnico)),
                  PopupMenuItem(
                      value: 'tocado', child: Text(context.l10n.tocado)),
                ],
              ),
              title: Wrap(
                spacing: 8,
                runSpacing: 2,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  Text(
                    titulo,
                    style: TextStyle(
                      decoration:
                          completado ? TextDecoration.lineThrough : null,
                      color: completado ? Colors.grey : null,
                    ),
                  ),
                  if (esProximo || pausado)
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 6, vertical: 2),
                      decoration: BoxDecoration(
                        color: pausado ? Colors.orange : context.acento,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Text(
                        pausado ? context.l10n.pausado : context.l10n.proximo,
                        style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                            color: Colors.white),
                      ),
                    ),
                ],
              ),
              subtitle: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    context.l10n.subidoPor(subidoPor),
                    style: TextStyle(color: completado ? Colors.grey : null),
                  ),
                  if (notaSonido.isNotEmpty)
                    Padding(
                      padding: const EdgeInsets.only(top: 2),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Icon(Icons.graphic_eq,
                              size: 14, color: context.acento),
                          const SizedBox(width: 4),
                          Expanded(
                            child: Text(notaSonido,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                    fontSize: 12, color: context.acento)),
                          ),
                        ],
                      ),
                    ),
                ],
              ),
              onTap: pdfUrl.isEmpty
                  ? null
                  : () => Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => PdfViewerScreen(
                            titulo: titulo,
                            pdfUrl: pdfUrl,
                            setlistItems: setlistItems,
                            indiceEnSetlist: i,
                            codigoSala: codigoSala,
                            onIrAPedidos: onIrAPedidos,
                          ),
                        ),
                      ),
              trailing: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  IconButton(
                    visualDensity: VisualDensity.compact,
                    icon: Icon(
                        notaSonido.isEmpty
                            ? Icons.sticky_note_2_outlined
                            : Icons.sticky_note_2,
                        color: notaSonido.isEmpty ? null : context.acento),
                    tooltip: context.l10n.notaDeSonido,
                    onPressed: () => editarNotaSonido(
                        context, codigoSala, doc.id, notaSonido),
                  ),
                  if (cifradoTexto.isNotEmpty)
                    IconButton(
                      visualDensity: VisualDensity.compact,
                      icon: Icon(Icons.music_note, color: context.acento),
                      tooltip: context.l10n.verCifradoTransponer,
                      onPressed: () => Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => CifradoViewerScreen(
                            titulo: titulo,
                            cifradoOriginal: cifradoTexto,
                            codigoSala: codigoSala,
                            itemId: doc.id,
                            setlistItems: setlistItems,
                            indiceEnSetlist: i,
                            onIrAPedidos: onIrAPedidos,
                            puedeTransponer: !esSonidista,
                            pdfUrl: pdfUrl,
                            versionCifrado: data['cifradoVersion'] as int?,
                            alRegenerar: (texto) =>
                                SetlistService.actualizarCifrado(
                                    codigoSala, doc.id, texto),
                            alGuardarEdicion: esSonidista
                                ? null
                                : (texto) => SetlistService.actualizarCifrado(
                                    codigoSala, doc.id, texto),
                          ),
                        ),
                      ),
                    ),
                  if (!esSonidista)
                    IconButton(
                      visualDensity: VisualDensity.compact,
                      icon: const Icon(Icons.delete_outline, color: Colors.red),
                      tooltip: context.l10n.eliminar,
                      onPressed: () =>
                          SetlistService.eliminarDelSetlist(codigoSala, doc.id),
                    ),
                ],
              ),
            );
          }

          final Widget lista = esSonidista
              ? ListView.builder(
                  itemCount: docs.length, itemBuilder: construirItem)
              : ReorderableListView.builder(
                  itemCount: docs.length,
                  onReorder: (oldIndex, newIndex) {
                    final idsEnOrden = docs.map((d) => d.id).toList();

                    final ajustado =
                        newIndex > oldIndex ? newIndex - 1 : newIndex;

                    final id = idsEnOrden.removeAt(oldIndex);

                    idsEnOrden.insert(ajustado, id);

                    SetlistService.reordenarSetlist(codigoSala, idsEnOrden);
                  },
                  itemBuilder: construirItem,
                );

          return Column(
            children: [
              EstadoSinConexion(urls: urlsPdf),
              Expanded(child: lista),
            ],
          );
        },
      ),
      floatingActionButton: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          FloatingActionButton.small(
            heroTag: 'exportar_setlist_$codigoSala',
            onPressed: () => _exportarSetlist(context),
            tooltip: context.l10n.exportarCompartirSetlist,
            child: const Icon(Icons.ios_share),
          ),
          const SizedBox(height: 12),
          FloatingActionButton(
            heroTag: 'agregar_cancion_$codigoSala',
            onPressed: () => _agregarCancion(context),
            tooltip: context.l10n.agregarCancion,
            child: const Icon(Icons.add),
          ),
        ],
      ),
    );
  }
}

// --- SECUENCIAS DE LA SALA (PISTAS DEL SHOW) ---

/// Pestaña "Secuencias" de RequestScreen/SonidistaPage: las pistas que la
/// banda cargó para el show de hoy (desde "Mis secuencias" de cada uno), con
/// reproductor. Mantiene su estado vivo (AutomaticKeepAliveClientMixin) para
/// que la pista siga sonando al pasar a Pedidos o Setlist — TabBarView
/// destruye las pestañas que no se ven si no se le pide lo contrario.
/// Texto del tono de una secuencia ("Tono original", "+2 semitonos"…).
String textoSemitonosSecuencia(AppLocalizations l, int semitonos) {
  if (semitonos == 0) return l.tonoOriginal;
  return l.semitonosConSigno(semitonos > 0 ? '+' : '−', semitonos.abs());
}

/// "Tono +2 · Tempo 95% · Vol 80%", o null si la secuencia está como se subió.
String? resumenAjustesSecuencia(AppLocalizations l, int semitonos,
    int tempoPorcentaje, int volumenPorcentaje) {
  final partes = [
    if (semitonos != 0)
      l.semitonosConSigno(semitonos > 0 ? '+' : '−', semitonos.abs()),
    if (tempoPorcentaje != 100) l.ajusteTempo(tempoPorcentaje),
    if (volumenPorcentaje != 100) l.ajusteVolumen(volumenPorcentaje),
  ];
  return partes.isEmpty ? null : partes.join(' · ');
}

/// Hoja de tono (±12 semitonos), tempo (50-150%) y volumen (0-100%) de una
/// secuencia, como Music Speed Changer: ninguno cambia a los otros. Suena en
/// vivo mientras se mueve y se guarda con [alGuardar] (los deslizadores, al
/// soltarlos). El tono es solo para cuentas Pro. La usan la sala y Mis
/// secuencias.
Future<void> mostrarAjustesSecuencia(
  BuildContext contexto, {
  required ReproductorSecuencias reproductor,
  required String id,
  required String titulo,
  required int semitonosIniciales,
  required int tempoInicial,
  required int volumenInicial,
  required String textoGuardado,
  required Future<void> Function(int semitonos, int tempo, int volumen)
      alGuardar,
}) async {
  var semitonos = semitonosIniciales;
  var tempo = tempoInicial;
  var volumen = volumenInicial;
  final uid = AuthService.currentUser?.uid;
  final esPro = kFuncionesProGratisPorAhora ||
      (uid != null && await UsuarioService.streamEsPro(uid).first);
  if (!contexto.mounted) return;
  final mensajero = ScaffoldMessenger.of(contexto);
  final noSePudoGuardar = contexto.l10n.noSePudoGuardarEl;

  void guardar() {
    alGuardar(semitonos, tempo, volumen).catchError((e) {
      mensajero.showSnackBar(
        SnackBar(
            content: Text(noSePudoGuardar(e)),
            backgroundColor: Colors.redAccent),
      );
    });
  }

  await showModalBottomSheet<void>(
    context: contexto,
    isScrollControlled: true,
    builder: (context) => StatefulBuilder(
      builder: (context, setSheet) {
        void cambiar(
            {int? nuevoTono,
            int? nuevoTempo,
            int? nuevoVolumen,
            bool guardarYa = true}) {
          setSheet(() {
            if (nuevoTono != null) semitonos = nuevoTono;
            if (nuevoTempo != null) tempo = nuevoTempo;
            if (nuevoVolumen != null) volumen = nuevoVolumen;
          });
          reproductor.aplicarAjustes(id,
              tempo: tempo / 100, semitonos: semitonos, volumen: volumen / 100);
          if (guardarYa) guardar();
        }

        final soportaTono = ReproductorSecuencias.soportaTono;
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 12),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(titulo,
                    style: const TextStyle(
                        fontSize: 18, fontWeight: FontWeight.bold)),
                const SizedBox(height: 4),
                Text(
                  textoGuardado,
                  style: const TextStyle(fontSize: 12, color: Colors.grey),
                ),
                const SizedBox(height: 20),
                Text(context.l10n.tono,
                    style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                        letterSpacing: 1)),
                const SizedBox(height: 8),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    IconButton.filledTonal(
                      iconSize: 32,
                      icon: const Icon(Icons.remove),
                      tooltip: context.l10n.bajarUnSemitono,
                      onPressed: soportaTono && esPro && semitonos > -12
                          ? () => cambiar(nuevoTono: semitonos - 1)
                          : null,
                    ),
                    SizedBox(
                      width: 160,
                      child: Text(
                        textoSemitonosSecuencia(context.l10n, semitonos),
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                            fontSize: 20, fontWeight: FontWeight.bold),
                      ),
                    ),
                    IconButton.filledTonal(
                      iconSize: 32,
                      icon: const Icon(Icons.add),
                      tooltip: context.l10n.subirUnSemitono,
                      onPressed: soportaTono && esPro && semitonos < 12
                          ? () => cambiar(nuevoTono: semitonos + 1)
                          : null,
                    ),
                  ],
                ),
                if (!esPro)
                  Padding(
                    padding: const EdgeInsets.only(top: 4),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Icon(Icons.lock_outline, size: 14),
                        const SizedBox(width: 4),
                        Flexible(
                            child: Text(context.l10n.tonoSoloPro,
                                style: const TextStyle(fontSize: 12))),
                      ],
                    ),
                  ),
                if (!soportaTono)
                  Padding(
                    padding: const EdgeInsets.only(top: 4),
                    child: Text(
                      context.l10n.elCambioDeTonoPor,
                      textAlign: TextAlign.center,
                      style: const TextStyle(fontSize: 12, color: Colors.grey),
                    ),
                  ),
                const SizedBox(height: 20),
                Row(
                  children: [
                    Expanded(
                      child: Text(context.l10n.tempo,
                          style: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.bold,
                              letterSpacing: 1)),
                    ),
                    Text('$tempo%',
                        style: const TextStyle(
                            fontSize: 20, fontWeight: FontWeight.bold)),
                  ],
                ),
                Row(
                  children: [
                    IconButton(
                      icon: const Icon(Icons.remove),
                      tooltip: context.l10n.masLento1,
                      onPressed: tempo > 50
                          ? () => cambiar(nuevoTempo: tempo - 1)
                          : null,
                    ),
                    Expanded(
                      child: Slider(
                        value: tempo.toDouble(),
                        min: 50,
                        max: 150,
                        divisions: 100,
                        label: '$tempo%',
                        onChanged: (v) =>
                            cambiar(nuevoTempo: v.round(), guardarYa: false),
                        onChangeEnd: (_) => guardar(),
                      ),
                    ),
                    IconButton(
                      icon: const Icon(Icons.add),
                      tooltip: context.l10n.masRapido1,
                      onPressed: tempo < 150
                          ? () => cambiar(nuevoTempo: tempo + 1)
                          : null,
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: Text(context.l10n.volumen,
                          style: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.bold,
                              letterSpacing: 1)),
                    ),
                    Text('$volumen%',
                        style: const TextStyle(
                            fontSize: 20, fontWeight: FontWeight.bold)),
                  ],
                ),
                Row(
                  children: [
                    IconButton(
                      icon: const Icon(Icons.volume_down),
                      tooltip: context.l10n.bajar5,
                      onPressed: volumen > 0
                          ? () => cambiar(nuevoVolumen: max(0, volumen - 5))
                          : null,
                    ),
                    Expanded(
                      child: Slider(
                        value: volumen.toDouble(),
                        min: 0,
                        max: 100,
                        divisions: 100,
                        label: '$volumen%',
                        onChanged: (v) =>
                            cambiar(nuevoVolumen: v.round(), guardarYa: false),
                        onChangeEnd: (_) => guardar(),
                      ),
                    ),
                    IconButton(
                      icon: const Icon(Icons.volume_up),
                      tooltip: context.l10n.subir5,
                      onPressed: volumen < 100
                          ? () => cambiar(nuevoVolumen: min(100, volumen + 5))
                          : null,
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                TextButton.icon(
                  icon: const Icon(Icons.restart_alt),
                  label: Text(context.l10n.restablecerComoSeSubio),
                  onPressed: semitonos == 0 && tempo == 100 && volumen == 100
                      ? null
                      : () => cambiar(
                          nuevoTono: 0, nuevoTempo: 100, nuevoVolumen: 100),
                ),
              ],
            ),
          ),
        );
      },
    ),
  );
}

class SecuenciasTab extends StatefulWidget {
  final String codigoSala;
  final String nombreUsuario;

  /// Igual que en SetlistTab: el sonidista puede reproducir, pero no cargar,
  /// quitar ni reordenar — eso lo arman los músicos.
  final bool esSonidista;

  const SecuenciasTab({
    super.key,
    required this.codigoSala,
    required this.nombreUsuario,
    this.esSonidista = false,
  });

  @override
  State<SecuenciasTab> createState() => _SecuenciasTabState();
}

class _SecuenciasTabState extends State<SecuenciasTab>
    with AutomaticKeepAliveClientMixin {
  final _reproductor = ReproductorSecuencias();

  @override
  bool get wantKeepAlive => true;

  @override
  void dispose() {
    _reproductor.dispose();
    super.dispose();
  }

  /// Lista de "Mis secuencias" con casillas para elegir varias de una vez.
  /// Las que ya están cargadas en la sala (misma URL) aparecen tildadas y
  /// deshabilitadas, para no duplicarlas.
  Future<void> _cargarDesdeMisSecuencias(
      Set<String> urlsEnSala, int cantidadEnSala) async {
    final user = AuthService.currentUser;
    if (user == null || user.isAnonymous) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(context.l10n.necesitasIniciarSesionParaUsar2)),
      );
      return;
    }
    final esPro = kFuncionesProGratisPorAhora ||
        await UsuarioService.streamEsPro(user.uid).first;
    if (!mounted) return;
    final elegidas = <String, Map<String, dynamic>>{};
    final busqueda = TextEditingController();

    final confirmar = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      builder: (context) => StatefulBuilder(
        builder: (context, setModalState) => DraggableScrollableSheet(
          expand: false,
          initialChildSize: 0.75,
          builder: (context, scrollController) =>
              StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
            stream: SecuenciasService.streamMisSecuencias(user.uid),
            builder: (context, snapshot) {
              if (!snapshot.hasData) {
                return const Center(child: CircularProgressIndicator());
              }
              final docs =
                  RepertorioService.ordenarPorTitulo(snapshot.data!.docs);
              if (docs.isEmpty) {
                return Center(
                  child: Padding(
                    padding: const EdgeInsets.all(32),
                    child: Text(
                      context.l10n.noTenesSecuenciasTodaviaSubilas,
                      textAlign: TextAlign.center,
                    ),
                  ),
                );
              }
              final todas = docs.map((d) => {...d.data(), 'id': d.id}).toList();
              final usables =
                  esPro ? null : idsUsablesGratis(todas, kMaxSecuenciasGratis);
              final secuencias = RepertorioService.filtrarPorTituloYTonalidad(
                todas,
                titulo: busqueda.text,
                tonalidad: '',
              );
              return Column(
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
                    child: TextField(
                      controller: busqueda,
                      onChanged: (_) => setModalState(() {}),
                      decoration: InputDecoration(
                        hintText: context.l10n.buscarSecuencia,
                        isDense: true,
                        prefixIcon: const Icon(Icons.search, size: 20),
                        contentPadding: const EdgeInsets.symmetric(
                            horizontal: 12, vertical: 10),
                        border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(8)),
                      ),
                    ),
                  ),
                  Expanded(
                    child: ListView.builder(
                      controller: scrollController,
                      itemCount: secuencias.length,
                      itemBuilder: (context, i) {
                        final data = secuencias[i];
                        final id = data['id'] as String;
                        final yaCargada = urlsEnSala.contains(data['audioUrl']);
                        if (usables != null && !usables.contains(id)) {
                          return ListTile(
                            leading: const Icon(Icons.lock_outline,
                                color: Colors.grey),
                            title: Text(data['titulo'] as String? ?? '',
                                style: const TextStyle(color: Colors.grey)),
                            subtitle: Text(context.l10n.fueraDelCupoGratis),
                          );
                        }
                        return CheckboxListTile(
                          value: yaCargada || elegidas.containsKey(id),
                          onChanged: yaCargada
                              ? null
                              : (v) => setModalState(() => v == true
                                  ? elegidas[id] = data
                                  : elegidas.remove(id)),
                          secondary:
                              Icon(Icons.graphic_eq, color: context.acento),
                          title: Text(data['titulo'] as String? ?? ''),
                          subtitle: yaCargada
                              ? Text(context.l10n.yaEstaEnLaSala)
                              : null,
                        );
                      },
                    ),
                  ),
                  SafeArea(
                    child: Padding(
                      padding: const EdgeInsets.all(12),
                      child: SizedBox(
                        width: double.infinity,
                        child: FilledButton.icon(
                          icon: const Icon(Icons.playlist_add),
                          label: Text(elegidas.isEmpty
                              ? context.l10n.elegiLasSecuenciasDeHoy
                              : context.l10n.cargarALaSala(elegidas.length)),
                          onPressed: elegidas.isEmpty
                              ? null
                              : () => Navigator.pop(context, true),
                        ),
                      ),
                    ),
                  ),
                ],
              );
            },
          ),
        ),
      ),
    );
    busqueda.dispose();
    if (confirmar != true || elegidas.isEmpty) return;

    try {
      await SecuenciasService.agregarASala(
        codigoSala: widget.codigoSala,
        secuencias: elegidas.values.toList(),
        subidoPor: widget.nombreUsuario,
        ordenInicial: cantidadEnSala,
      );
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
              content: Text(context.l10n.noSePudieronCargar(e)),
              backgroundColor: Colors.redAccent),
        );
      }
    }
  }

  Future<void> _quitar(String id, String titulo) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        scrollable: true,
        title: Text(context.l10n.quitarDeLaSala),
        content: Text(context.l10n.quitarDeLasSecuenciasDe(titulo)),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: Text(context.l10n.cancelar)),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(context.l10n.quitar,
                style: const TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );
    if (ok != true) return;
    if (_reproductor.idActual == id) await _reproductor.detener();
    await SecuenciasService.quitarDeSala(widget.codigoSala, id);
  }

  /// Hoja de tono, tempo y volumen de una secuencia de la sala (se guarda para
  /// todos). Ver [mostrarAjustesSecuencia].
  Future<void> _ajustarTonoYTempo(
    String id,
    String titulo,
    int semitonosIniciales,
    int tempoInicial,
    int volumenInicial,
  ) =>
      mostrarAjustesSecuencia(
        context,
        reproductor: _reproductor,
        id: id,
        titulo: titulo,
        semitonosIniciales: semitonosIniciales,
        tempoInicial: tempoInicial,
        volumenInicial: volumenInicial,
        textoGuardado: context.l10n.seGuardaParaTodaLa,
        alGuardar: (semitonos, tempo, volumen) =>
            SecuenciasService.actualizarAjustes(
          widget.codigoSala,
          id,
          semitonos: semitonos,
          tempoPorcentaje: tempo,
          volumenPorcentaje: volumen,
          ajustadoPor: widget.nombreUsuario,
        ),
      );

  @override
  Widget build(BuildContext context) {
    super.build(context);
    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: SecuenciasService.streamSecuenciasSala(widget.codigoSala),
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Text(
                  context.l10n.noSePudieronCargarLas('${snapshot.error}'),
                  textAlign: TextAlign.center),
            ),
          );
        }
        if (!snapshot.hasData) {
          return const Center(child: CircularProgressIndicator());
        }
        final docs = snapshot.data!.docs;
        final urlsEnSala =
            docs.map((d) => d.data()['audioUrl'] as String? ?? '').toSet();
        scheduleMicrotask(() => ReproductorSecuencias.precargar(
            urlsEnSala.where((u) => u.isNotEmpty).toList()));

        Widget fila(QueryDocumentSnapshot<Map<String, dynamic>> doc, int i) {
          final data = doc.data();
          final titulo = data['titulo'] as String? ?? '';
          final semitonos = (data['semitonos'] as num?)?.toInt() ?? 0;
          final tempoPorcentaje =
              (data['tempoPorcentaje'] as num?)?.toInt() ?? 100;
          final volumenPorcentaje =
              (data['volumenPorcentaje'] as num?)?.toInt() ?? 100;
          // Si otro integrante cambió tono, tempo o volumen de la pista que
          // está cargada acá, se aplica en vivo (fuera del build).
          if (_reproductor.idActual == doc.id) {
            scheduleMicrotask(() => _reproductor.aplicarAjustes(
                  doc.id,
                  tempo: tempoPorcentaje / 100,
                  semitonos: semitonos,
                  volumen: volumenPorcentaje / 100,
                ));
          }
          final ajustes = resumenAjustesSecuencia(
              context.l10n, semitonos, tempoPorcentaje, volumenPorcentaje);
          return FilaSecuencia(
            key: ValueKey(doc.id),
            reproductor: _reproductor,
            id: doc.id,
            titulo: '${i + 1}. $titulo',
            audioUrl: data['audioUrl'] as String? ?? '',
            subtitulo: [
              context.l10n.cargadaPor(data['subidoPor'] ?? '—'),
              if (ajustes != null) ajustes,
              if (ajustes != null &&
                  (data['ajustadoPor'] as String? ?? '').isNotEmpty)
                context.l10n.ajustadoPor(data['ajustadoPor'] as String),
            ].join(' · '),
            tempo: tempoPorcentaje / 100,
            semitonos: semitonos,
            volumen: volumenPorcentaje / 100,
            acciones: widget.esSonidista
                ? null
                : Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      IconButton(
                        icon: Icon(Icons.tune,
                            color: ajustes != null ? context.acento : null),
                        tooltip: context.l10n.tonoTempoYVolumen,
                        onPressed: () => _ajustarTonoYTempo(doc.id, titulo,
                            semitonos, tempoPorcentaje, volumenPorcentaje),
                      ),
                      IconButton(
                        icon: const Icon(Icons.remove_circle_outline,
                            color: Colors.red),
                        tooltip: context.l10n.quitarDeLaSala,
                        onPressed: () => _quitar(doc.id, titulo),
                      ),
                      ReorderableDragStartListener(
                          index: i, child: const Icon(Icons.drag_handle)),
                    ],
                  ),
          );
        }

        return Scaffold(
          body: Column(
            children: [
              ListenableBuilder(
                listenable: _reproductor,
                builder: (context, _) => Padding(
                  padding: const EdgeInsets.fromLTRB(16, 8, 8, 0),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          docs.isEmpty
                              ? ''
                              : context.l10n.secuenciasParaHoy(docs.length),
                          style:
                              const TextStyle(fontSize: 12, color: Colors.grey),
                        ),
                      ),
                      FilterChip(
                        avatar: const Icon(Icons.repeat, size: 18),
                        label: Text(context.l10n.repetir),
                        selected: _reproductor.repetir,
                        onSelected: (_) => _reproductor.alternarRepetir(),
                      ),
                    ],
                  ),
                ),
              ),
              Expanded(
                child: docs.isEmpty
                    ? Center(
                        child: Padding(
                          padding: const EdgeInsets.all(32),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(Icons.graphic_eq,
                                  size: 64,
                                  color: context.acento.withValues(alpha: 0.5)),
                              const SizedBox(height: 12),
                              Text(
                                widget.esSonidista
                                    ? context
                                        .l10n.todaviaNoHaySecuenciasCargadas
                                    : context
                                        .l10n.todaviaNoHaySecuenciasCargadas2,
                                textAlign: TextAlign.center,
                              ),
                            ],
                          ),
                        ),
                      )
                    : widget.esSonidista
                        ? ListView.separated(
                            padding: const EdgeInsets.only(bottom: 88),
                            itemCount: docs.length,
                            separatorBuilder: (_, __) =>
                                const Divider(height: 1),
                            itemBuilder: (context, i) => fila(docs[i], i),
                          )
                        : ReorderableListView.builder(
                            padding: const EdgeInsets.only(bottom: 88),
                            buildDefaultDragHandles: false,
                            itemCount: docs.length,
                            itemBuilder: (context, i) => fila(docs[i], i),
                            onReorder: (viejo, nuevo) {
                              final ids = docs.map((d) => d.id).toList();
                              if (nuevo > viejo) nuevo--;
                              ids.insert(nuevo, ids.removeAt(viejo));
                              SecuenciasService.reordenarSala(
                                  widget.codigoSala, ids);
                            },
                          ),
              ),
            ],
          ),
          floatingActionButton: widget.esSonidista
              ? null
              : FloatingActionButton(
                  heroTag: 'agregar_secuencias',
                  tooltip: context.l10n.cargarSecuenciasDeHoy,
                  onPressed: () =>
                      _cargarDesdeMisSecuencias(urlsEnSala, docs.length),
                  child: const Icon(Icons.add),
                ),
        );
      },
    );
  }
}

// --- ADMINISTRACIÓN DE FRASES PREDEFINIDAS ---

class FrasesAdminScreen extends StatelessWidget {
  const FrasesAdminScreen({super.key});

  Future<void> _agregarFrase(
      BuildContext context, String uid, int siguienteOrden) async {
    final controller = TextEditingController();

    final texto = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        scrollable: true,
        title: Text(context.l10n.nuevaFrase),
        content: TextField(
          controller: controller,
          autofocus: true,
          decoration: InputDecoration(
              labelText: context.l10n.textoDeLaFrase,
              border: const OutlineInputBorder()),
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context),
              child: Text(context.l10n.cancelar)),
          TextButton(
              onPressed: () => Navigator.pop(context, controller.text.trim()),
              child: Text(context.l10n.agregar)),
        ],
      ),
    );

    if (texto == null || texto.isEmpty) return;

    await FrasesService.agregarFrase(uid, texto, siguienteOrden);
  }

  Future<void> _editarFrase(
      BuildContext context, String uid, String id, String textoActual) async {
    final controller = TextEditingController(text: textoActual);

    final texto = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        scrollable: true,
        title: Text(context.l10n.editarFrase),
        content: TextField(
          controller: controller,
          autofocus: true,
          decoration: const InputDecoration(border: OutlineInputBorder()),
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context),
              child: Text(context.l10n.cancelar)),
          TextButton(
              onPressed: () => Navigator.pop(context, controller.text.trim()),
              child: Text(context.l10n.guardar)),
        ],
      ),
    );

    if (texto == null || texto.isEmpty || texto == textoActual) return;

    await FrasesService.editarFrase(uid, id, texto);
  }

  @override
  Widget build(BuildContext context) {
    final user = AuthService.currentUser;

    if (user == null || user.isAnonymous) {
      return Scaffold(
        appBar: AppBarAtras(title: Text(context.l10n.misFrases2)),
        body:
            Center(child: Text(context.l10n.necesitasIniciarSesionParaEditar)),
      );
    }

    // Dos pestañas: las frases rápidas y las fuentes de los botones Más / Menos.
    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBarAtras(
          title: Text(context.l10n.misFrases2),
          bottom: TabBar(tabs: [
            Tab(text: context.l10n.pestanaFrases),
            Tab(text: context.l10n.pestanaFuentes),
          ]),
        ),
        body: TabBarView(children: [
          _pestanaFrases(context, user),
          _FuentesEditor(uid: user.uid),
        ]),
      ),
    );
  }

  Widget _pestanaFrases(BuildContext context, User user) {
    return Scaffold(
      body: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
        stream: FrasesService.streamFrases(user.uid),
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return Center(
                child: Text(context.l10n
                    .error(mensajeError(context.l10n, snapshot.error))));
          }

          if (!snapshot.hasData) {
            return const Center(child: CircularProgressIndicator());
          }

          final docs = snapshot.data!.docs;

          if (docs.isEmpty) {
            return Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(context.l10n.todaviaNoTenesFrasesPropias),
                  const SizedBox(height: 16),
                  FilledButton(
                    onPressed: () =>
                        FrasesService.copiarFrasesBaseParaUsuario(user.uid),
                    child: Text(context.l10n.cargarFrasesPorDefecto),
                  ),
                ],
              ),
            );
          }

          return Column(children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
              child: Align(
                alignment: AlignmentDirectional.centerStart,
                child: Text(context.l10n.frasesAyuda,
                    style: TextStyle(
                        fontSize: 12,
                        color: Theme.of(context).colorScheme.onSurfaceVariant)),
              ),
            ),
            Expanded(
              child: ReorderableListView.builder(
                padding: const EdgeInsets.only(bottom: 88),
                itemCount: docs.length,
                onReorder: (de, a) {
                  if (a > de) a -= 1;
                  final ids = [for (final d in docs) d.id];
                  ids.insert(a, ids.removeAt(de));
                  FrasesService.reordenarFrases(user.uid, ids);
                },
                itemBuilder: (context, i) {
                  final doc = docs[i];

                  final texto = doc.data()['texto'] as String? ?? '';

                  return ListTile(
                    key: ValueKey(doc.id),
                    leading: const Icon(Icons.drag_handle),
                    title: Text(texto),
                    trailing: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        IconButton(
                          icon: const Icon(Icons.edit, color: Colors.blue),
                          onPressed: () =>
                              _editarFrase(context, user.uid, doc.id, texto),
                        ),
                        IconButton(
                          icon: const Icon(Icons.delete, color: Colors.red),
                          tooltip: context.l10n.eliminar,
                          onPressed: () =>
                              FrasesService.eliminarFrase(user.uid, doc.id),
                        ),
                      ],
                    ),
                  );
                },
              ),
            ),
          ]);
        },
      ),
      floatingActionButton: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
        stream: FrasesService.streamFrases(user.uid),
        builder: (context, snapshot) {
          final siguienteOrden = snapshot.data?.docs.length ?? 0;

          return FloatingActionButton(
            onPressed: () => _agregarFrase(context, user.uid, siguienteOrden),
            child: const Icon(Icons.add),
          );
        },
      ),
    );
  }
}

/// Pestaña "Fuentes" de Mis frases: la lista de los botones Más / Menos de
/// Pedidos. Se pueden agregar, renombrar, borrar y reordenar; "Restablecer"
/// vuelve a las de siempre.
class _FuentesEditor extends StatefulWidget {
  final String uid;
  const _FuentesEditor({required this.uid});

  @override
  State<_FuentesEditor> createState() => _FuentesEditorState();
}

class _FuentesEditorState extends State<_FuentesEditor> {
  Future<String?> _pedirNombre(String titulo, String inicial) async {
    final c = TextEditingController(text: inicial);
    final r = await showDialog<String>(
      context: context,
      builder: (d) => AlertDialog(
        scrollable: true,
        title: Text(titulo),
        content: TextField(
          controller: c,
          autofocus: true,
          maxLength: kMaxCaracteresFuente,
          textCapitalization: TextCapitalization.sentences,
          decoration: InputDecoration(
              hintText: d.l10n.nombreDeLaFuenteHint,
              border: const OutlineInputBorder()),
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(d), child: Text(d.l10n.cancelar)),
          FilledButton(
              onPressed: () => Navigator.pop(d, c.text.trim()),
              child: Text(d.l10n.guardar)),
        ],
      ),
    );
    _soltarDespues([c]);
    return (r == null || r.isEmpty) ? null : r;
  }

  Future<void> _guardar(List<String> lista) async {
    try {
      await FuentesService.guardar(widget.uid, lista);
    } catch (e) {
      debugPrint('No se pudieron guardar las fuentes: $e');
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(context.l10n.errorGenerico)));
    }
  }

  Future<void> _agregar(List<String> actuales) async {
    if (actuales.length >= kMaximoFuentes) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text(context.l10n.maximoDeFuentes(kMaximoFuentes))));
      return;
    }
    final nombre = await _pedirNombre(context.l10n.nuevaFuente, '');
    if (nombre == null || !mounted) return;
    await _guardar([...actuales, nombre]);
  }

  Future<void> _renombrar(List<String> actuales, int i) async {
    final nombre = await _pedirNombre(context.l10n.editarFuente, actuales[i]);
    if (nombre == null || !mounted) return;
    final nueva = [...actuales]..[i] = nombre;
    await _guardar(nueva);
  }

  Future<void> _restablecer() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (d) => AlertDialog(
        scrollable: true,
        title: Text(d.l10n.restablecerFuentes),
        content: Text(d.l10n.restablecerFuentesPregunta),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(d, false),
              child: Text(d.l10n.cancelar)),
          FilledButton(
              onPressed: () => Navigator.pop(d, true),
              child: Text(d.l10n.restablecerFuentes)),
        ],
      ),
    );
    if (ok != true) return;
    try {
      await FuentesService.restablecer(widget.uid);
    } catch (e) {
      debugPrint('No se pudieron restablecer las fuentes: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<List<String>?>(
      stream: FuentesService.streamFuentes(widget.uid),
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return Center(
              child: Text(context.l10n
                  .error(mensajeError(context.l10n, snapshot.error))));
        }
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }
        final propias = snapshot.data;
        final lista = propias ??
            [for (final f in AppConstants.fuentesPedido(context.l10n)) f];

        return Scaffold(
          body: Column(children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
              child: Row(children: [
                Expanded(
                  child: Text(context.l10n.fuentesAyuda,
                      style: TextStyle(
                          fontSize: 12,
                          color:
                              Theme.of(context).colorScheme.onSurfaceVariant)),
                ),
                if (propias != null)
                  TextButton(
                      onPressed: _restablecer,
                      child: Text(context.l10n.restablecerFuentes)),
              ]),
            ),
            Expanded(
              child: ReorderableListView.builder(
                padding: const EdgeInsets.only(bottom: 88),
                itemCount: lista.length,
                onReorder: (de, a) {
                  if (a > de) a -= 1;
                  final nueva = [...lista];
                  nueva.insert(a, nueva.removeAt(de));
                  _guardar(nueva);
                },
                itemBuilder: (context, i) => ListTile(
                  key: ValueKey('fuente-$i-${lista[i]}'),
                  leading: const Icon(Icons.drag_handle),
                  title: Text(capitalizar(lista[i])),
                  trailing: Row(mainAxisSize: MainAxisSize.min, children: [
                    IconButton(
                      icon: const Icon(Icons.edit, color: Colors.blue),
                      tooltip: context.l10n.editarFuente,
                      onPressed: () => _renombrar(lista, i),
                    ),
                    IconButton(
                      icon: const Icon(Icons.delete, color: Colors.red),
                      tooltip: context.l10n.eliminar,
                      onPressed: () => _guardar([...lista]..removeAt(i)),
                    ),
                  ]),
                ),
              ),
            ),
          ]),
          floatingActionButton: FloatingActionButton(
            onPressed: () => _agregar(lista),
            child: const Icon(Icons.add),
          ),
        );
      },
    );
  }
}

// --- MI REPERTORIO (BIBLIOTECA PERSONAL DE PARTITURAS) ---

class MiRepertorioScreen extends StatefulWidget {
  /// Archivos que otra app compartió con Sound Check Pro (PDF o texto): al
  /// abrir la pantalla se ofrecen para subir.
  final List<ArchivoCompartido> compartidos;

  const MiRepertorioScreen({super.key, this.compartidos = const []});

  @override
  State<MiRepertorioScreen> createState() => _MiRepertorioScreenState();
}

class _MiRepertorioScreenState extends State<MiRepertorioScreen> {
  bool _subiendo = false;

  @override
  void initState() {
    super.initState();
    if (widget.compartidos.isNotEmpty) {
      WidgetsBinding.instance.addPostFrameCallback((_) async {
        final usuario = AuthService.currentUser;
        if (!mounted || usuario == null || usuario.isAnonymous) return;
        final cola = await _colaDeArchivos([
          for (final a in widget.compartidos) (nombre: a.nombre, bytes: a.bytes)
        ]);
        if (!mounted) return;
        if (cola.isEmpty) {
          ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(content: Text(context.l10n.importarSinCanciones)));
          return;
        }
        await _procesarCola(usuario.uid, cola);
      });
    }
  }

  final _busquedaTituloController = TextEditingController();

  final _busquedaTonalidadController = TextEditingController();

  @override
  void dispose() {
    _busquedaTituloController.dispose();

    _busquedaTonalidadController.dispose();

    super.dispose();
  }

  Future<void> _mostrarUpsellPro(BuildContext context) async {
    await showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        scrollable: true,
        title: Text(context.l10n.funcionPro),
        content: Text(context.l10n.limiteGratisPdfs(kMaxPdfsGratis)),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context),
              child: Text(context.l10n.entendido)),
        ],
      ),
    );
  }

  /// Cuántos PDFs más puede subir: null si es Pro (sin límite), o lo que le
  /// queda del cupo gratuito.
  Future<int?> _lugaresLibres(String uid) async {
    final esPro = kFuncionesProGratisPorAhora ||
        await UsuarioService.streamEsPro(uid).first;
    if (esPro) return null;
    try {
      return lugaresLibresGratis(
          await RepertorioService.contar(uid), kMaxPdfsGratis);
    } catch (e) {
      // Sin poder contar (sin red, cuota de Firestore agotada...): el botón no
      // debe quedar mudo. Se deja seguir y decide el servidor de archivos, que
      // aplica el mismo límite.
      debugPrint('No se pudo contar los PDFs: $e');
      return null;
    }
  }

  /// Recorta [cola] a lo que entra en el cupo gratuito y avisa si sobraron.
  List<T> _dentroDelCupo<T>(List<T> cola, int? libres) {
    if (libres == null || cola.length <= libres) return cola;
    ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(context.l10n.limiteGratisSubidos(libres))));
    return cola.take(libres).toList();
  }

  Future<void> _subirNuevaCancion(String uid) async {
    final libres = await _lugaresLibres(uid);
    if (libres == 0) {
      if (mounted) await _mostrarUpsellPro(context);
      return;
    }

    final result = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['pdf'],
      allowMultiple: true,
      withData: true,
    );

    if (result == null) return;

    final cola = [
      for (final f in result.files)
        if (f.bytes != null) PdfPorSubir(f.name, f.bytes!),
    ];

    if (cola.isEmpty || !mounted) return;

    await _procesarCola(uid, _dentroDelCupo(cola, libres));
  }

  /// Pregunta por cada canción de [cola] y, al terminar, las sube (ver
  /// procesarColaDeSubida), y avisa cuántas se subieron, omitieron o quedaron.
  Future<void> _procesarCola(String uid, List<PdfPorSubir> cola) async {
    final resumen = await procesarColaDeSubida<PdfPorSubir>(
      cola,
      confirmar: (pdf, indice, total) async {
        if (!mounted) return AccionCola.cancelarTodos;
        // Si pesa de más se descarta antes de pedir título.
        try {
          validarPesoPdf(pdf.bytes);
        } on ArchivoDemasiadoGrande catch (e) {
          if (mounted) {
            await showDialog<void>(
              context: context,
              builder: (context) => AlertDialog(
                scrollable: true,
                title: Text(pdf.nombre),
                content: Text('$e'),
                actions: [
                  TextButton(
                      onPressed: () => Navigator.pop(context),
                      child: Text(context.l10n.entendido))
                ],
              ),
            );
          }
          return AccionCola.omitir;
        }
        pdf.preparar();
        return _confirmarPdf(pdf, indice + 1, total);
      },
      subir: (pdf) async {
        if (mounted) setState(() => _subiendo = true);
        try {
          await RepertorioService.subirCancion(
            uid: uid,
            titulo: pdf.titulo,
            tonalidad: pdf.tonalidad,
            nombreArchivo: pdf.nombre,
            bytes: pdf.bytes,
            cifradoTexto: pdf.cifrado,
          );
        } finally {
          if (mounted) setState(() => _subiendo = false);
        }
      },
      reintentarAlFallar: (pdf, error) async {
        if (!mounted) return false;
        return await showDialog<bool>(
              context: context,
              barrierDismissible: false,
              builder: (context) => AlertDialog(
                scrollable: true,
                title: Text(pdf.nombre),
                content: Text(context.l10n.errorAlSubir(error)),
                actions: [
                  TextButton(
                      onPressed: () => Navigator.pop(context, false),
                      child: Text(context.l10n.omitirEste)),
                  FilledButton(
                      onPressed: () => Navigator.pop(context, true),
                      child: Text(context.l10n.reintentar)),
                ],
              ),
            ) ??
            false;
      },
    );

    if (!mounted) return;

    final l = context.l10n;
    final partes = [
      if (resumen.subidos > 0) l.resumenSubidos(resumen.subidos),
      if (resumen.omitidos > 0) l.resumenOmitidos(resumen.omitidos),
      if (resumen.sinProcesar > 0) l.resumenSinProcesar(resumen.sinProcesar),
    ];
    if (partes.isNotEmpty) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(partes.join(', '))));
    }
  }

  /// Copia el repertorio (título, tonalidad y cifrado de cada canción) en
  /// ChordPro o en una copia de respaldo y lo comparte; si no se puede
  /// compartir (por ejemplo en algunos navegadores) lo deja en el portapapeles.
  Future<void> _exportar(String uid, {required bool respaldo}) async {
    final snap = await FirebaseFirestore.instance
        .collection('usuarios')
        .doc(uid)
        .collection('mi_repertorio')
        .get();
    final canciones = [
      for (final d in snap.docs)
        if ((d.data()['cifradoTexto'] as String? ?? '').trim().isNotEmpty)
          CancionTexto(
              (d.data()['titulo'] as String? ?? '').trim(),
              (d.data()['tonalidad'] as String? ?? '').trim(),
              d.data()['cifradoTexto'] as String)
    ]..sort((a, b) =>
        normalizarBusqueda(a.titulo).compareTo(normalizarBusqueda(b.titulo)));
    if (!mounted) return;
    if (canciones.isEmpty) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(context.l10n.nadaParaExportar)));
      return;
    }
    final texto = respaldo
        ? CopiaRepertorio.exportar(canciones)
        : ChordPro.exportarVarias(canciones);
    final nombre =
        respaldo ? 'sound-check-pro-respaldo.json' : 'repertorio.cho';
    try {
      await Share.shareXFiles([
        XFile.fromData(Uint8List.fromList(utf8.encode(texto)),
            mimeType: respaldo ? 'application/json' : 'text/plain',
            name: nombre)
      ], fileNameOverrides: [
        nombre
      ]);
    } catch (_) {
      await Clipboard.setData(ClipboardData(text: texto));
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(context.l10n.copiadoAlPortapapeles)));
      }
    }
  }

  /// Pasa archivos a canciones para subir: los PDF van tal cual; los de texto
  /// (ChordPro, acordes arriba de la letra, copia de respaldo) se convierten en
  /// un PDF. Los que no se entienden se avisan y se saltean.
  Future<List<PdfPorSubir>> _colaDeArchivos(
      List<({String nombre, Uint8List bytes})> archivos) async {
    const extensiones = ['cho', 'crd', 'chopro', 'pro', 'txt', 'json'];
    final cola = <PdfPorSubir>[];
    for (final archivo in archivos) {
      final ext = archivo.nombre.contains('.')
          ? archivo.nombre.split('.').last.toLowerCase()
          : '';
      if (ext == 'pdf') {
        cola.add(PdfPorSubir(archivo.nombre, archivo.bytes));
        continue;
      }
      if (!extensiones.contains(ext)) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(SnackBar(
              content: Text(context.l10n.importarArchivoMal(archivo.nombre))));
        }
        continue;
      }
      final texto = utf8.decode(archivo.bytes, allowMalformed: true);
      final canciones = ext == 'json'
          ? CopiaRepertorio.importar(texto)
          : ChordPro.importar(texto,
              titulo: tituloDesdeArchivo(archivo.nombre));
      if (canciones == null) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(SnackBar(
              content: Text(context.l10n.importarArchivoMal(archivo.nombre))));
        }
        continue;
      }
      for (final c in canciones) {
        if (c.cifrado.trim().isEmpty) continue;
        final pdf = PdfPorSubir(
            '${c.titulo}.pdf', await pdfDesdeCifrado(c.titulo, c.cifrado));
        pdf.titulo = c.titulo;
        pdf.tonalidad = c.tonalidad;
        pdf.cifrado = c.cifrado;
        pdf.preparado = true;
        cola.add(pdf);
      }
    }
    return cola;
  }

  /// Importa canciones de archivos ChordPro, de texto con los acordes arriba
  /// de la letra o de una copia de respaldo: cada una se convierte en un PDF y
  /// entra por la misma cola de subida (se confirma título y tonalidad).
  Future<void> _importar(String uid) async {
    final libres = await _lugaresLibres(uid);
    if (libres == 0) {
      if (mounted) await _mostrarUpsellPro(context);
      return;
    }
    // Se piden todos los archivos: Android no deja elegir extensiones que no
    // conoce (.cho, .crd) si se filtra por extensión; se filtran acá.
    final result = await FilePicker.platform.pickFiles(
      type: FileType.any,
      allowMultiple: true,
      withData: true,
    );
    if (result == null || !mounted) return;

    final cola = await _colaDeArchivos([
      for (final archivo in result.files)
        if (archivo.bytes != null) (nombre: archivo.name, bytes: archivo.bytes!)
    ]);
    if (!mounted) return;
    if (cola.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(context.l10n.importarSinCanciones)));
      return;
    }
    await _procesarCola(uid, _dentroDelCupo(cola, libres));
  }

  /// Pregunta qué hacer con un PDF de la cola: ajustar título y tonalidad
  /// (ya vienen sugeridos) y subirlo, omitirlo o cancelar todos. Sin
  /// autofocus: el teclado solo se abre cuando se toca un campo.
  Future<AccionCola> _confirmarPdf(
      PdfPorSubir pdf, int actual, int total) async {
    final tituloController = TextEditingController(text: pdf.titulo);
    final tonalidadController = TextEditingController(text: pdf.tonalidad);
    final formKey = GlobalKey<FormState>();
    // Acordes que parecen mal escritos ("am", "Hm"...): se ofrece corregirlos.
    final problemas = RevisorDeAcordes.revisar(pdf.cifrado);
    var corregir = true;
    final accion = await showDialog<AccionCola>(
      context: context,
      barrierDismissible: false,
      builder: (context) => AlertDialog(
        title: Text(context.l10n.nuevaCancion),
        content: SizedBox(
          width: 400,
          child: Form(
            key: formKey,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (total > 1)
                    Text(context.l10n.progresoCola(actual, total),
                        style: TextStyle(
                            fontWeight: FontWeight.bold,
                            color: context.acento)),
                  Text(pdf.nombre,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                          fontSize: 12,
                          color:
                              Theme.of(context).colorScheme.onSurfaceVariant)),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: tituloController,
                    decoration: InputDecoration(
                        labelText: context.l10n.titulo2,
                        border: const OutlineInputBorder()),
                    validator: (v) => (v == null || v.trim().isEmpty)
                        ? context.l10n.requerido
                        : null,
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: tonalidadController,
                    decoration: InputDecoration(
                        labelText: context.l10n.tonalidadOpcional,
                        border: const OutlineInputBorder()),
                  ),
                  if (problemas.isNotEmpty)
                    StatefulBuilder(
                      builder: (context, setLocal) => CheckboxListTile(
                        contentPadding: EdgeInsets.zero,
                        controlAffinity: ListTileControlAffinity.leading,
                        value: corregir,
                        onChanged: (v) => setLocal(() => corregir = v ?? false),
                        title: Text(
                            context.l10n.corregirAcordes(
                                problemas.length,
                                problemas
                                    .take(3)
                                    .map((p) =>
                                        '${p.original} → ${p.sugerencia}')
                                    .join(', ')),
                            style: const TextStyle(fontSize: 13)),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context, AccionCola.cancelarTodos),
              child: Text(context.l10n.cancelarTodos)),
          TextButton(
              onPressed: () => Navigator.pop(context, AccionCola.omitir),
              child: Text(context.l10n.omitirEste)),
          FilledButton(
            onPressed: () {
              if (!(formKey.currentState?.validate() ?? false)) return;
              pdf.titulo = tituloController.text.trim();
              pdf.tonalidad = tonalidadController.text.trim();
              if (corregir && problemas.isNotEmpty) {
                pdf.cifrado = RevisorDeAcordes.aplicar(pdf.cifrado);
              }
              Navigator.pop(context, AccionCola.aceptar);
            },
            child: Text(context.l10n.aceptarYSubir),
          ),
        ],
      ),
    );
    // El diálogo sigue en pantalla mientras hace su animación de salida: los
    // controladores se sueltan recién después (soltarlos antes dejaba los
    // campos usando un controlador ya descartado).
    Future.delayed(const Duration(milliseconds: 600), () {
      tituloController.dispose();
      tonalidadController.dispose();
    });
    return accion ?? AccionCola.cancelarTodos;
  }

  Future<(String, String, String)?> _pedirDatosCancion(
    BuildContext context, {
    String? tituloInicial,
    String? tonalidadInicial,
    String? cifradoInicial,
    bool esNueva = false,
  }) async {
    final tituloController = TextEditingController(text: tituloInicial ?? '');

    final tonalidadController =
        TextEditingController(text: tonalidadInicial ?? '');

    final cifradoController = TextEditingController(text: cifradoInicial ?? '');

    final formKey = GlobalKey<FormState>();

    return showDialog<(String, String, String)>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(esNueva || tituloInicial == null
            ? context.l10n.nuevaCancion
            : context.l10n.editarCancion),
        content: SizedBox(
          width: 400,
          child: Form(
            key: formKey,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextFormField(
                    controller: tituloController,
                    decoration: InputDecoration(
                        labelText: context.l10n.titulo2,
                        border: const OutlineInputBorder()),
                    validator: (v) => (v == null || v.trim().isEmpty)
                        ? context.l10n.requerido
                        : null,
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: tonalidadController,
                    decoration: InputDecoration(
                        labelText: context.l10n.tonalidadOpcional,
                        border: const OutlineInputBorder()),
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: cifradoController,
                    maxLines: 8,
                    style:
                        const TextStyle(fontFamily: 'RobotoMono', fontSize: 12),
                    decoration: InputDecoration(
                      labelText: context.l10n.cifradoEnTextoOpcionalPara,
                      hintText: context.l10n.pegaLosAcordesAcaEj,
                      border: const OutlineInputBorder(),
                      alignLabelWithHint: true,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context),
              child: Text(context.l10n.cancelar)),
          TextButton(
            onPressed: () {
              if (!(formKey.currentState?.validate() ?? false)) return;

              Navigator.pop(context, (
                tituloController.text.trim(),
                tonalidadController.text.trim(),
                cifradoController.text.trim()
              ));
            },
            child: Text(context.l10n.guardar),
          ),
        ],
      ),
    );
  }

  Future<void> _editarCancion(String uid, String id, String tituloActual,
      String tonalidadActual, String cifradoActual) async {
    final datos = await _pedirDatosCancion(
      context,
      tituloInicial: tituloActual,
      tonalidadInicial: tonalidadActual,
      cifradoInicial: cifradoActual,
    );

    if (datos == null) return;

    await RepertorioService.editarCancion(
        uid: uid,
        cancionId: id,
        titulo: datos.$1,
        tonalidad: datos.$2,
        cifradoTexto: datos.$3);
  }

  Future<void> _regenerarCifrados(String uid) async {
    final confirmar = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        scrollable: true,
        title: Text(context.l10n.regenerarCifrados),
        content: Text(
          context.l10n.seVaAVolverA,
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: Text(context.l10n.cancelar)),
          FilledButton(
              onPressed: () => Navigator.pop(context, true),
              child: Text(context.l10n.regenerar)),
        ],
      ),
    );
    if (confirmar != true || !mounted) return;

    final progreso = ValueNotifier<String>(context.l10n.preparando);
    showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (context) => PopScope(
        canPop: false,
        child: AlertDialog(
          content: Row(
            children: [
              const CircularProgressIndicator(),
              const SizedBox(width: 20),
              Expanded(
                child: ValueListenableBuilder<String>(
                  valueListenable: progreso,
                  builder: (context, texto, _) => Text(texto),
                ),
              ),
            ],
          ),
        ),
      ),
    );

    final resultado = await RepertorioService.regenerarCifrados(
      uid,
      alAvanzar: (hechas, total) =>
          progreso.value = context.l10n.procesandoDe(hechas, total),
    );
    progreso.dispose();
    if (!mounted) return;
    Navigator.of(context, rootNavigator: true).pop();

    final partes = <String>[context.l10n.actualizadas(resultado.actualizadas)];
    if (resultado.sinTexto > 0) {
      partes.add(context.l10n.sinTextoEnElPdf(resultado.sinTexto));
    }
    if (resultado.fallidas > 0) {
      partes.add(context.l10n.conError(resultado.fallidas));
    }
    ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(context.l10n.cifrados(partes.join(', ')))));
  }

  Future<void> _confirmarEliminar(
      String uid, String id, String? storagePath) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        scrollable: true,
        title: Text(context.l10n.eliminarCancion),
        content: Text(context.l10n.seBorraDeTuBiblioteca),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(c, false),
              child: Text(context.l10n.cancelar)),
          TextButton(
              onPressed: () => Navigator.pop(c, true),
              child: Text(context.l10n.eliminar)),
        ],
      ),
    );

    if (confirm == true) {
      await RepertorioService.eliminarCancion(
          uid: uid, cancionId: id, storagePath: storagePath);
    }
  }

  Future<void> _confirmarEliminarTodo(String uid) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        scrollable: true,
        title: Text(c.l10n.eliminarTodoPregunta),
        content: Text(c.l10n.eliminarTodoAviso),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(c, false),
              child: Text(c.l10n.cancelar)),
          TextButton(
              onPressed: () => Navigator.pop(c, true),
              child: Text(c.l10n.eliminarTodoRepertorio,
                  style: const TextStyle(color: Colors.red))),
        ],
      ),
    );
    if (confirm != true || !mounted) return;

    final mensajero = ScaffoldMessenger.of(context);
    final navegador = Navigator.of(context, rootNavigator: true);
    final l = context.l10n;
    showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (_) => const PopScope(
        canPop: false,
        child: Center(child: CircularProgressIndicator()),
      ),
    );
    int? cantidad;
    try {
      cantidad = await RepertorioService.eliminarTodas(uid);
    } catch (e) {
      debugPrint('No se pudo eliminar todo el repertorio: $e');
    }
    navegador.pop();
    mensajero.showSnackBar(SnackBar(
        content: Text(cantidad == null
            ? l.error(mensajeError(l, 'eliminar'))
            : (cantidad == 0
                ? l.eliminarTodoNada
                : l.eliminarTodoHecho(cantidad)))));
  }

  @override
  Widget build(BuildContext context) => StreamBuilder<User?>(
        stream: AuthService.authStateChanges(),
        initialData: AuthService.currentUser,
        builder: (context, sesion) => _construir(
            context,
            sesion.data,
            sesion.connectionState == ConnectionState.waiting &&
                sesion.data == null),
      );

  /// La pantalla se rehace cuando Firebase termina de restaurar la sesión: al
  /// abrir la app puede tardar un instante y no es que falte iniciar sesión.
  Widget _construir(BuildContext context, User? user, bool cargando) {
    return Scaffold(
      appBar: AppBarAtras(
        title: Text(context.l10n.miRepertorio2),
        actions: [
          const BotonAyuda(ayudaRepertorio),
          if (user != null && !user.isAnonymous)
            IconButton(
              icon: const Icon(Icons.auto_fix_high),
              tooltip: context.l10n.regenerarCifradosDesdeLosPdf,
              onPressed: () => _regenerarCifrados(user.uid),
            ),
          if (user != null && !user.isAnonymous)
            PopupMenuButton<String>(
              icon: const Icon(Icons.import_export),
              onSelected: (v) {
                if (v == 'cho') _exportar(user.uid, respaldo: false);
                if (v == 'json') _exportar(user.uid, respaldo: true);
                if (v == 'importar') _importar(user.uid);
                if (v == 'borrar_todo') _confirmarEliminarTodo(user.uid);
              },
              itemBuilder: (context) => [
                PopupMenuItem(
                    value: 'cho', child: Text(context.l10n.exportarChordPro)),
                PopupMenuItem(
                    value: 'json', child: Text(context.l10n.exportarCopia)),
                PopupMenuItem(
                    value: 'importar', child: Text(context.l10n.importarTexto)),
                const PopupMenuDivider(),
                PopupMenuItem(
                    value: 'borrar_todo',
                    child: Text(context.l10n.eliminarTodoRepertorio,
                        style: const TextStyle(color: Colors.red))),
              ],
            ),
        ],
      ),
      body: (user == null || user.isAnonymous)
          ? (cargando
              ? const Center(child: CircularProgressIndicator())
              : mensajeNecesitaCuenta(
                  context.l10n.necesitasIniciarSesionParaTener2))
          : Column(
              children: [
                StreamBuilder<bool>(
                  stream: UsuarioService.streamEsPro(user.uid),
                  builder: (context, snapshot) {
                    if (kFuncionesProGratisPorAhora || snapshot.data == true) {
                      return const SizedBox.shrink();
                    }

                    return Container(
                      width: double.infinity,
                      color: context.acento.withValues(alpha: 0.08),
                      padding: const EdgeInsets.symmetric(
                          horizontal: 16, vertical: 10),
                      child: Row(
                        children: [
                          Icon(Icons.workspace_premium,
                              color: context.acento, size: 18),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              context.l10n.limiteGratisPdfs(kMaxPdfsGratis),
                              style: const TextStyle(fontSize: 12),
                            ),
                          ),
                          TextButton(
                            onPressed: () => _mostrarUpsellPro(context),
                            child: Text(context.l10n.masInfo,
                                style: const TextStyle(fontSize: 14)),
                          ),
                        ],
                      ),
                    );
                  },
                ),
                Padding(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  child: Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: _busquedaTituloController,
                          onChanged: (_) => setState(() {}),
                          decoration: InputDecoration(
                            hintText: context.l10n.titulo,
                            isDense: true,
                            prefixIcon: const Icon(Icons.search, size: 20),
                            suffixIcon: _busquedaTituloController.text.isEmpty
                                ? null
                                : IconButton(
                                    icon: const Icon(Icons.clear, size: 18),
                                    tooltip: context.l10n.borrarBusqueda,
                                    onPressed: () => setState(() =>
                                        _busquedaTituloController.clear()),
                                  ),
                            contentPadding: const EdgeInsets.symmetric(
                                horizontal: 12, vertical: 10),
                            border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(8)),
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: TextField(
                          controller: _busquedaTonalidadController,
                          onChanged: (_) => setState(() {}),
                          decoration: InputDecoration(
                            hintText: context.l10n.tonalidad,
                            isDense: true,
                            prefixIcon: const Icon(Icons.music_note, size: 20),
                            suffixIcon: _busquedaTonalidadController
                                    .text.isEmpty
                                ? null
                                : IconButton(
                                    icon: const Icon(Icons.clear, size: 18),
                                    tooltip: context.l10n.borrarBusqueda,
                                    onPressed: () => setState(() =>
                                        _busquedaTonalidadController.clear()),
                                  ),
                            contentPadding: const EdgeInsets.symmetric(
                                horizontal: 12, vertical: 10),
                            border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(8)),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                Expanded(
                  child: EsProBuilder(
                    uid: user.uid,
                    builder: (context, esPro) =>
                        StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
                      stream: RepertorioService.streamRepertorio(user.uid),
                      builder: (context, snapshot) {
                        if (snapshot.hasError) {
                          return Center(
                              child: Text(context.l10n.error(
                                  mensajeError(context.l10n, snapshot.error))));
                        }

                        if (!snapshot.hasData) {
                          return const Center(
                              child: CircularProgressIndicator());
                        }

                        final todasLasCanciones =
                            RepertorioService.ordenarPorTitulo(
                                    snapshot.data!.docs)
                                .map((d) => {...d.data(), 'id': d.id})
                                .toList();

                        final docs =
                            RepertorioService.filtrarPorTituloYTonalidad(
                          todasLasCanciones,
                          titulo: _busquedaTituloController.text,
                          tonalidad: _busquedaTonalidadController.text,
                        );

                        if (docs.isEmpty) {
                          if (todasLasCanciones.isEmpty) {
                            return EstadoVacio(
                              icono: Icons.library_music,
                              titulo: context.l10n.vacioRepertorioTitulo,
                              ayuda: context.l10n.vacioRepertorioAyuda,
                              textoBoton: context.l10n.subirUnPdf,
                              alTocarBoton: () => _subirNuevaCancion(user.uid),
                            );
                          }
                          return SinResultadosBusqueda(
                            busqueda:
                                _busquedaTituloController.text.trim().isNotEmpty
                                    ? _busquedaTituloController.text
                                    : _busquedaTonalidadController.text,
                            alLimpiar: () => setState(() {
                              _busquedaTituloController.clear();
                              _busquedaTonalidadController.clear();
                            }),
                          );
                        }

                        final usables = esPro
                            ? null
                            : idsUsablesGratis(
                                todasLasCanciones, kMaxPdfsGratis);
                        final lista = ListView.separated(
                          itemCount: docs.length,
                          separatorBuilder: (_, __) => const Divider(height: 1),
                          itemBuilder: (context, i) {
                            final data = docs[i];

                            final id = data['id'] as String;

                            final titulo = data['titulo'] as String? ?? '';

                            if (usables != null && !usables.contains(id)) {
                              return ListTile(
                                leading: const Icon(Icons.lock_outline,
                                    color: Colors.grey),
                                title: Text(titulo,
                                    style: const TextStyle(color: Colors.grey)),
                                subtitle: Text(context.l10n.fueraDelCupoGratis),
                                onTap: () => _mostrarUpsellPro(context),
                                trailing: IconButton(
                                  icon: const Icon(Icons.delete,
                                      color: Colors.red),
                                  tooltip: context.l10n.eliminar,
                                  onPressed: () => _confirmarEliminar(user.uid,
                                      id, data['storagePath'] as String?),
                                ),
                              );
                            }

                            final tonalidad =
                                data['tonalidad'] as String? ?? '';

                            final pdfUrl = data['pdfUrl'] as String? ?? '';

                            final cifradoTexto =
                                data['cifradoTexto'] as String? ?? '';

                            return ListTile(
                              leading: Icon(Icons.picture_as_pdf,
                                  color: context.acento),
                              title: TituloResaltado(
                                  titulo: titulo,
                                  busqueda: _busquedaTituloController.text),
                              subtitle: tonalidad.isNotEmpty
                                  ? Text(context.l10n.tonalidad2(tonalidad))
                                  : null,
                              onTap: () => Navigator.push(
                                context,
                                MaterialPageRoute(
                                    builder: (_) => PdfViewerScreen(
                                        titulo: titulo, pdfUrl: pdfUrl)),
                              ),
                              trailing: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  if (cifradoTexto.isNotEmpty)
                                    IconButton(
                                      icon: Icon(Icons.music_note,
                                          color: context.acento),
                                      tooltip:
                                          context.l10n.verCifradoTransponer,
                                      onPressed: () => Navigator.push(
                                        context,
                                        MaterialPageRoute(
                                          builder: (_) => CifradoViewerScreen(
                                            titulo: titulo,
                                            cifradoOriginal: cifradoTexto,
                                            pdfUrl: pdfUrl,
                                            versionCifrado:
                                                data['cifradoVersion'] as int?,
                                            alRegenerar: (texto) =>
                                                RepertorioService
                                                    .guardarCifradoRegenerado(
                                                        user.uid, id, texto),
                                            alGuardarEdicion: (texto) =>
                                                RepertorioService
                                                    .guardarCifradoRegenerado(
                                                        user.uid, id, texto),
                                          ),
                                        ),
                                      ),
                                    ),
                                  IconButton(
                                    icon: const Icon(Icons.edit,
                                        color: Colors.blue),
                                    onPressed: () => _editarCancion(user.uid,
                                        id, titulo, tonalidad, cifradoTexto),
                                  ),
                                  IconButton(
                                    icon: const Icon(Icons.delete,
                                        color: Colors.red),
                                    tooltip: context.l10n.eliminar,
                                    onPressed: () => _confirmarEliminar(
                                        user.uid,
                                        id,
                                        data['storagePath'] as String?),
                                  ),
                                ],
                              ),
                            );
                          },
                        );

                        return Column(
                          children: [
                            if (_busquedaTituloController.text
                                    .trim()
                                    .isNotEmpty ||
                                _busquedaTonalidadController.text
                                    .trim()
                                    .isNotEmpty)
                              CantidadResultados(docs.length),
                            Expanded(child: lista),
                          ],
                        );
                      },
                    ),
                  ),
                ),
              ],
            ),
      floatingActionButton: (user == null || user.isAnonymous || _subiendo)
          ? (_subiendo
              ? const FloatingActionButton(
                  onPressed: null,
                  child: CircularProgressIndicator(color: Colors.white))
              : null)
          : FloatingActionButton(
              onPressed: () => _subirNuevaCancion(user.uid),
              child: const Icon(Icons.upload_file),
            ),
    );
  }
}

// --- MIS SECUENCIAS (BIBLIOTECA PERSONAL DE PISTAS DE AUDIO) ---

class MisSecuenciasScreen extends StatefulWidget {
  const MisSecuenciasScreen({super.key});

  @override
  State<MisSecuenciasScreen> createState() => _MisSecuenciasScreenState();
}

class _MisSecuenciasScreenState extends State<MisSecuenciasScreen> {
  final _reproductor = ReproductorSecuencias();
  final _busquedaController = TextEditingController();
  bool _subiendo = false;
  String _progresoSubida = '';

  @override
  void dispose() {
    _reproductor.dispose();
    _busquedaController.dispose();
    super.dispose();
  }

  /// Permite elegir varios audios a la vez; el título de cada uno sale del
  /// nombre del archivo (se puede renombrar después).
  Future<void> _subirSecuencias(String uid) async {
    final esPro = kFuncionesProGratisPorAhora ||
        await UsuarioService.streamEsPro(uid).first;
    int? libres;
    if (!esPro) {
      try {
        libres = lugaresLibresGratis(
            await SecuenciasService.contarMias(uid), kMaxSecuenciasGratis);
      } catch (e) {
        // Sin poder contar: no se bloquea el botón; decide el servidor, que
        // aplica el mismo límite.
        debugPrint('No se pudo contar las secuencias: $e');
      }
    }
    if (libres == 0) {
      if (!mounted) return;
      await showDialog<void>(
        context: context,
        builder: (context) => AlertDialog(
          scrollable: true,
          title: Text(context.l10n.funcionPro),
          content:
              Text(context.l10n.limiteGratisSecuencias(kMaxSecuenciasGratis)),
          actions: [
            TextButton(
                onPressed: () => Navigator.pop(context),
                child: Text(context.l10n.entendido))
          ],
        ),
      );
      return;
    }

    final result = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: SecuenciasService.extensionesPermitidas,
      allowMultiple: true,
      // En Android el compresor lee el archivo por su ruta: no se carga entero
      // en memoria (un WAV de 10 minutos pesa ~100 MB).
      withData: !CompresorAudio.disponible,
    );
    if (result == null || result.files.isEmpty) return;

    // En web se convierten a MP3 antes de subirlos y en Android se
    // comprimen a AAC; fuera de eso (sin conversor) se avisa acá y se sigue con
    // los demás.
    const limite = SecuenciasService.tamanoMaximoBytes;
    final tope = CompresorAudio.disponible ? kMaxBytesAudioOriginal : limite;
    var aSubir = result.files;
    if (!puente.conversorMp3Disponible) {
      final grandes = result.files.where((a) => a.size > tope).toList();
      aSubir = result.files.where((a) => a.size <= tope).toList();
      if (grandes.isNotEmpty) {
        if (!mounted) return;
        await showDialog<void>(
          context: context,
          builder: (context) => AlertDialog(
            scrollable: true,
            title: Text(grandes.length == 1
                ? context.l10n.archivoDemasiadoGrande
                : context.l10n.archivosDemasiadoGrandes),
            content: Text(
              context.l10n.elMaximoPorArchivoEs(
                  grandes
                      .map((a) =>
                          '• ${a.name} (${SecuenciasService.formatearMb(a.size)})')
                      .join('\n'),
                  SecuenciasService.formatearMb(tope)),
            ),
            actions: [
              TextButton(
                  onPressed: () => Navigator.pop(context),
                  child: Text(context.l10n.entendido))
            ],
          ),
        );
      }
    }
    if (aSubir.isEmpty) return;
    if (libres != null && aSubir.length > libres) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(context.l10n.limiteGratisSubidos(libres))));
      }
      aSubir = aSubir.take(libres).toList();
    }

    setState(() => _subiendo = true);
    final errores = <String>[];
    final convertidos = <String>[];
    try {
      for (var i = 0; i < aSubir.length; i++) {
        final archivo = aSubir[i];
        final enAndroid = CompresorAudio.disponible;
        if (!enAndroid && archivo.bytes == null) continue;
        final contador =
            aSubir.length > 1 ? ' (${i + 1}/${aSubir.length})' : '';
        final titulo = tituloDesdeArchivo(archivo.name);
        var nombreArchivo = archivo.name;
        var bytes = archivo.bytes ?? Uint8List(0);
        try {
          if (enAndroid) {
            final listo = await _prepararAudioAndroid(
                archivo, titulo, contador, convertidos);
            bytes = listo.bytes;
            nombreArchivo = listo.nombre;
          } else if (!audioYaEsEstandar(archivo.name, bytes)) {
            setState(() =>
                _progresoSubida = context.l10n.convirtiendoAMp3(contador));
            final mp3 = await puente.convertirAMp3(
              bytes,
              SecuenciasService.tamanoObjetivoMp3Bytes,
              kbpsMaximo: kKbpsMaximoAudio,
              (p) {
                if (mounted) {
                  setState(() => _progresoSubida = context.l10n
                      .convirtiendoAMp32((p * 100).round(), contador));
                }
              },
            );
            bytes = mp3.bytes;
            nombreArchivo = '$titulo.mp3';
            convertidos.add(
                '$titulo (${SecuenciasService.formatearMb(archivo.size)} → '
                '${SecuenciasService.formatearMb(bytes.length)}, ${mp3.kbps} kbps)');
          }
          setState(() => _progresoSubida = context.l10n.subiendo(contador));
          await SecuenciasService.subirSecuencia(
            uid: uid,
            titulo: titulo,
            nombreArchivo: nombreArchivo,
            bytes: bytes,
          );
        } catch (e) {
          debugPrint('No se pudo subir ${archivo.name}: $e');
          errores.add('${archivo.name}: $e');
        }
      }
    } finally {
      if (mounted) setState(() => _subiendo = false);
      // Android: el selector deja una copia de cada archivo elegido.
      if (CompresorAudio.disponible) {
        unawaited(FilePicker.platform.clearTemporaryFiles());
      }
    }
    if (!mounted) return;
    if (convertidos.isNotEmpty || errores.isNotEmpty) {
      await showDialog<void>(
        context: context,
        builder: (context) => AlertDialog(
          title: Text(errores.isEmpty
              ? context.l10n.secuenciasSubidas
              : context.l10n.algunasSecuenciasNoSeSubieron),
          content: SingleChildScrollView(
            child: Text([
              if (convertidos.isNotEmpty && CompresorAudio.disponible)
                context.l10n.seComprimieronAudios(
                    convertidos.map((c) => '• $c').join('\n'))
              else if (convertidos.isNotEmpty)
                context.l10n.seConvirtieronAMp3Porque(
                    SecuenciasService.formatearMb(limite),
                    convertidos.map((c) => '• $c').join('\n')),
              if (errores.isNotEmpty)
                context.l10n
                    .noSePudieronSubir(errores.map((e) => '• $e').join('\n')),
            ].join('\n\n')),
          ),
          actions: [
            TextButton(
                onPressed: () => Navigator.pop(context),
                child: Text(context.l10n.entendido))
          ],
        ),
      );
    }
  }

  /// Android: deja el audio listo para subir. Un MP3 liviano se sube tal cual;
  /// cualquier otro se comprime a AAC (.m4a) con el codificador del sistema (un
  /// WAV de 80 MB queda en ~7 MB). Apunta a [SecuenciasService.tamanoObjetivoMp3Bytes].
  Future<({Uint8List bytes, String nombre})> _prepararAudioAndroid(
    PlatformFile archivo,
    String titulo,
    String contador,
    List<String> convertidos,
  ) async {
    final ruta = archivo.path;
    if (ruta == null) throw const ErrorCompresionAudio('error');
    final original = File(ruta);
    if (archivo.size <= kMaxBytesAudio) {
      final bytes = await original.readAsBytes();
      if (audioYaEsEstandar(archivo.name, bytes)) {
        return (bytes: bytes, nombre: archivo.name);
      }
    }
    if (mounted) {
      setState(
          () => _progresoSubida = context.l10n.comprimiendoAudio(contador));
    }
    final carpeta = await getTemporaryDirectory();
    final salida = File(
        '${carpeta.path}/scp_audio_${DateTime.now().microsecondsSinceEpoch}.m4a');
    try {
      final r = await CompresorAudio.comprimir(
        ruta,
        salida.path,
        maxBytes: SecuenciasService.tamanoObjetivoMp3Bytes,
        alAvanzar: (p) {
          if (mounted) {
            setState(() => _progresoSubida =
                context.l10n.comprimiendoAudio2((p * 100).round(), contador));
          }
        },
      );
      if (r.omitido) {
        // Ya era liviano: se sube el original (si no pasa del máximo).
        if (archivo.size > kMaxBytesAudio) {
          throw ArchivoDemasiadoGrande(archivo.size, kMaxBytesAudio);
        }
        return (bytes: await original.readAsBytes(), nombre: archivo.name);
      }
      final bytes = await salida.readAsBytes();
      if (bytes.length > kMaxBytesAudio) {
        throw ArchivoDemasiadoGrande(bytes.length, kMaxBytesAudio);
      }
      convertidos.add(
          '$titulo (${SecuenciasService.formatearMb(archivo.size)} → '
          '${SecuenciasService.formatearMb(bytes.length)}, ${r.kbps} kbps)');
      return (bytes: bytes, nombre: '$titulo.m4a');
    } finally {
      try {
        if (await salida.exists()) await salida.delete();
      } catch (_) {}
    }
  }

  Future<void> _renombrar(String uid, String id, String tituloActual) async {
    final controller = TextEditingController(text: tituloActual);
    final nuevo = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        scrollable: true,
        title: Text(context.l10n.renombrarSecuencia),
        content: TextField(
          controller: controller,
          autofocus: true,
          decoration: InputDecoration(labelText: context.l10n.titulo2),
          onSubmitted: (v) => Navigator.pop(context, v),
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context),
              child: Text(context.l10n.cancelar)),
          FilledButton(
              onPressed: () => Navigator.pop(context, controller.text),
              child: Text(context.l10n.guardar)),
        ],
      ),
    );
    if (nuevo == null || nuevo.trim().isEmpty) return;
    await SecuenciasService.renombrarSecuencia(uid, id, nuevo.trim());
  }

  Future<void> _confirmarEliminar(
      String uid, String id, String titulo, String? storagePath) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        scrollable: true,
        title: Text(context.l10n.eliminarSecuencia),
        content: Text(context.l10n.eliminarDeTuBiblioteca(titulo)),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: Text(context.l10n.cancelar)),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(context.l10n.eliminar,
                style: const TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );
    if (ok != true) return;
    if (_reproductor.idActual == id) await _reproductor.detener();
    await SecuenciasService.eliminarSecuencia(uid, id, storagePath);
  }

  Future<void> _confirmarEliminarTodas(String uid) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        scrollable: true,
        title: Text(c.l10n.eliminarTodasSecuenciasPregunta),
        content: Text(c.l10n.eliminarTodasSecuenciasAviso),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(c, false),
              child: Text(c.l10n.cancelar)),
          TextButton(
              onPressed: () => Navigator.pop(c, true),
              child: Text(c.l10n.eliminarTodasSecuencias,
                  style: const TextStyle(color: Colors.red))),
        ],
      ),
    );
    if (ok != true || !mounted) return;

    final mensajero = ScaffoldMessenger.of(context);
    final navegador = Navigator.of(context, rootNavigator: true);
    final l = context.l10n;
    await _reproductor.detener();
    if (!mounted) return;
    showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (_) => const PopScope(
        canPop: false,
        child: Center(child: CircularProgressIndicator()),
      ),
    );
    int? cantidad;
    try {
      cantidad = await SecuenciasService.eliminarTodas(uid);
    } catch (e) {
      debugPrint('No se pudieron eliminar todas las secuencias: $e');
    }
    navegador.pop();
    mensajero.showSnackBar(SnackBar(
        content: Text(cantidad == null
            ? l.error(mensajeError(l, 'eliminar'))
            : (cantidad == 0
                ? l.eliminarTodasSecuenciasNada
                : l.eliminarTodasSecuenciasHecho(cantidad)))));
  }

  @override
  Widget build(BuildContext context) => StreamBuilder<User?>(
        stream: AuthService.authStateChanges(),
        initialData: AuthService.currentUser,
        builder: (context, sesion) => _construir(
            context,
            sesion.data,
            sesion.connectionState == ConnectionState.waiting &&
                sesion.data == null),
      );

  /// La pantalla se rehace cuando Firebase termina de restaurar la sesión: al
  /// abrir la app puede tardar un instante y no es que falte iniciar sesión.
  Widget _construir(BuildContext context, User? user, bool cargando) {
    return Scaffold(
      appBar: AppBarAtras(
        title: Text(context.l10n.misSecuencias2),
        actions: [
          const BotonAyuda(ayudaSecuencias),
          if (user != null && !user.isAnonymous)
            PopupMenuButton<String>(
              onSelected: (v) {
                if (v == 'borrar_todas') _confirmarEliminarTodas(user.uid);
              },
              itemBuilder: (context) => [
                PopupMenuItem(
                    value: 'borrar_todas',
                    child: Text(context.l10n.eliminarTodasSecuencias,
                        style: const TextStyle(color: Colors.red))),
              ],
            ),
        ],
      ),
      body: (user == null || user.isAnonymous)
          ? (cargando
              ? const Center(child: CircularProgressIndicator())
              : mensajeNecesitaCuenta(
                  context.l10n.necesitasIniciarSesionParaTener3))
          : Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
                  child: TextField(
                    controller: _busquedaController,
                    onChanged: (_) => setState(() {}),
                    decoration: InputDecoration(
                      hintText: context.l10n.buscarSecuencia,
                      isDense: true,
                      prefixIcon: const Icon(Icons.search, size: 20),
                      contentPadding: const EdgeInsets.symmetric(
                          horizontal: 12, vertical: 10),
                      border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(8)),
                    ),
                  ),
                ),
                Expanded(
                  child: EsProBuilder(
                    uid: user.uid,
                    builder: (context, esPro) =>
                        StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
                      stream: SecuenciasService.streamMisSecuencias(user.uid),
                      builder: (context, snapshot) {
                        if (snapshot.hasError) {
                          return Center(
                              child: Text(context.l10n
                                  .errorAlCargar('${snapshot.error}')));
                        }
                        if (!snapshot.hasData) {
                          return const Center(
                              child: CircularProgressIndicator());
                        }
                        final docs = RepertorioService.ordenarPorTitulo(
                            snapshot.data!.docs);
                        if (docs.isEmpty) {
                          return Center(
                            child: Padding(
                              padding: const EdgeInsets.all(32),
                              child: Text(
                                context.l10n.todaviaNoSubisteSecuenciasToca,
                                textAlign: TextAlign.center,
                              ),
                            ),
                          );
                        }
                        final secuencias =
                            docs.map((d) => {...d.data(), 'id': d.id}).toList();
                        final filtradas =
                            RepertorioService.filtrarPorTituloYTonalidad(
                          secuencias,
                          titulo: _busquedaController.text,
                          tonalidad: '',
                        );
                        if (filtradas.isEmpty) {
                          return Center(
                              child: Text(context.l10n.sinResultados));
                        }
                        final usables = esPro
                            ? null
                            : idsUsablesGratis(
                                secuencias, kMaxSecuenciasGratis);
                        return ListView.separated(
                          padding: const EdgeInsets.only(bottom: 88),
                          itemCount: filtradas.length,
                          separatorBuilder: (_, __) => const Divider(height: 1),
                          itemBuilder: (context, i) {
                            final data = filtradas[i];
                            final id = data['id'] as String;
                            final titulo = data['titulo'] as String? ?? '';
                            if (usables != null && !usables.contains(id)) {
                              return ListTile(
                                leading: const Icon(Icons.lock_outline,
                                    color: Colors.grey),
                                title: Text(titulo,
                                    style: const TextStyle(color: Colors.grey)),
                                subtitle: Text(context.l10n.fueraDelCupoGratis),
                                onTap: () => showDialog<void>(
                                  context: context,
                                  builder: (context) => AlertDialog(
                                    scrollable: true,
                                    title: Text(context.l10n.funcionPro),
                                    content: Text(context.l10n
                                        .limiteGratisSecuencias(
                                            kMaxSecuenciasGratis)),
                                    actions: [
                                      TextButton(
                                          onPressed: () =>
                                              Navigator.pop(context),
                                          child: Text(context.l10n.entendido))
                                    ],
                                  ),
                                ),
                                trailing: IconButton(
                                  icon: const Icon(Icons.delete,
                                      color: Colors.red),
                                  tooltip: context.l10n.eliminar,
                                  onPressed: () => _confirmarEliminar(
                                      user.uid,
                                      id,
                                      titulo,
                                      data['storagePath'] as String?),
                                ),
                              );
                            }
                            final semitonos =
                                (data['semitonos'] as num?)?.toInt() ?? 0;
                            final tempoPorcentaje =
                                (data['tempoPorcentaje'] as num?)?.toInt() ??
                                    100;
                            final volumenPorcentaje =
                                (data['volumenPorcentaje'] as num?)?.toInt() ??
                                    100;
                            final ajustes = resumenAjustesSecuencia(
                                context.l10n,
                                semitonos,
                                tempoPorcentaje,
                                volumenPorcentaje);
                            return FilaSecuencia(
                              key: ValueKey(id),
                              reproductor: _reproductor,
                              id: id,
                              titulo: titulo,
                              audioUrl: data['audioUrl'] as String? ?? '',
                              subtitulo: ajustes,
                              tempo: tempoPorcentaje / 100,
                              semitonos: semitonos,
                              volumen: volumenPorcentaje / 100,
                              acciones: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  IconButton(
                                    icon: Icon(Icons.tune,
                                        color: ajustes != null
                                            ? context.acento
                                            : null),
                                    tooltip: context.l10n.tonoTempoYVolumen,
                                    onPressed: () => mostrarAjustesSecuencia(
                                      context,
                                      reproductor: _reproductor,
                                      id: id,
                                      titulo: titulo,
                                      semitonosIniciales: semitonos,
                                      tempoInicial: tempoPorcentaje,
                                      volumenInicial: volumenPorcentaje,
                                      textoGuardado:
                                          context.l10n.seGuardaEnTuBiblioteca,
                                      alGuardar: (s, t, v) => SecuenciasService
                                          .actualizarAjustesBiblioteca(
                                              user.uid, id,
                                              semitonos: s,
                                              tempoPorcentaje: t,
                                              volumenPorcentaje: v),
                                    ),
                                  ),
                                  IconButton(
                                    icon: const Icon(Icons.edit),
                                    tooltip: context.l10n.renombrar,
                                    onPressed: () =>
                                        _renombrar(user.uid, id, titulo),
                                  ),
                                  IconButton(
                                    icon: const Icon(Icons.delete,
                                        color: Colors.red),
                                    tooltip: context.l10n.eliminar,
                                    onPressed: () => _confirmarEliminar(
                                        user.uid,
                                        id,
                                        titulo,
                                        data['storagePath'] as String?),
                                  ),
                                ],
                              ),
                            );
                          },
                        );
                      },
                    ),
                  ),
                ),
              ],
            ),
      floatingActionButton: (user == null || user.isAnonymous)
          ? null
          : FloatingActionButton.extended(
              onPressed: _subiendo ? null : () => _subirSecuencias(user.uid),
              icon: _subiendo
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(strokeWidth: 2))
                  : const Icon(Icons.upload_file),
              label: Text(
                  _subiendo ? _progresoSubida : context.l10n.subirSecuencias),
            ),
    );
  }
}

// --- VISOR DE CIFRADO (TEXTO CON ACORDES TRANSPONIBLES) ---

// --- EDITOR VISUAL DEL CIFRADO ---

/// Un acorde (o una marca como "x2") sobre una línea, con la columna donde
/// empieza.
class AcordeEnLinea {
  String texto;
  int col;
  AcordeEnLinea(this.texto, this.col);
}

/// Una línea del cifrado: acordes arriba y letra abajo, o un texto suelto
/// (título de sección, nota, línea vacía) cuando [esTexto].
class LineaCifrado {
  final List<AcordeEnLinea> acordes;
  String letra;
  final bool esTexto;
  LineaCifrado(
      {List<AcordeEnLinea>? acordes, this.letra = '', this.esTexto = false})
      : acordes = acordes ?? [];
}

/// Pasa el texto del cifrado a líneas editables y de vuelta, sin perder la
/// columna de cada acorde.
class CifradoEditable {
  static List<LineaCifrado> parsear(String texto) {
    final filas = texto.replaceAll('\r\n', '\n').split('\n');
    final salida = <LineaCifrado>[];
    var i = 0;
    while (i < filas.length) {
      final fila = filas[i];
      if (ChordTransposer.esLineaDeAcordes(fila)) {
        final acordes = [
          for (final m in RegExp(r'\S+').allMatches(fila))
            AcordeEnLinea(m.group(0)!, m.start)
        ];
        var letra = '';
        if (i + 1 < filas.length &&
            filas[i + 1].trim().isNotEmpty &&
            !ChordTransposer.esLineaDeAcordes(filas[i + 1])) {
          letra = filas[i + 1];
          i++;
        }
        salida.add(LineaCifrado(acordes: acordes, letra: letra));
      } else {
        salida.add(LineaCifrado(letra: fila, esTexto: true));
      }
      i++;
    }
    return salida;
  }

  static String armar(List<LineaCifrado> lineas) {
    final filas = <String>[];
    for (final l in lineas) {
      if (l.esTexto) {
        filas.add(l.letra);
        continue;
      }
      final orden = [...l.acordes]..sort((a, b) => a.col.compareTo(b.col));
      final b = StringBuffer();
      var largo = 0;
      var terminaEnEspacio = true;
      for (final a in orden) {
        while (largo < a.col) {
          b.write(' ');
          largo++;
          terminaEnEspacio = true;
        }
        if (!terminaEnEspacio) {
          b.write(' ');
          largo++;
        }
        b.write(a.texto);
        largo += a.texto.length;
        terminaEnEspacio = false;
      }
      final acordes = b.toString();
      if (acordes.isEmpty) {
        filas.add(l.letra);
      } else {
        filas.add(acordes);
        if (l.letra.isNotEmpty) filas.add(l.letra);
      }
    }
    return filas.join('\n');
  }
}

/// Editor visual del cifrado: los acordes se arrastran sobre la letra, se
/// tocan para corregirlos o borrarlos, y un toque en el espacio de arriba
/// agrega uno nuevo. Devuelve el texto nuevo, o null si se cancela. Se edita
/// siempre en el tono original de la canción.
class EditorCifradoScreen extends StatefulWidget {
  final String titulo;
  final String texto;

  /// Si viene, se ofrece "Volver al original": se vuelve a extraer el cifrado
  /// de este PDF (los cambios se confirman igual con Guardar).
  final String? pdfUrl;

  /// El cambio lo van a ver todos en la sala: se pide confirmarlo al guardar.
  final bool paraTodos;
  const EditorCifradoScreen(
      {super.key,
      required this.titulo,
      required this.texto,
      this.pdfUrl,
      this.paraTodos = false});

  @override
  State<EditorCifradoScreen> createState() => _EditorCifradoScreenState();
}

class _EditorCifradoScreenState extends State<EditorCifradoScreen> {
  // Roboto Mono mide 0,6 veces su tamaño de ancho por carácter (igual que el
  // visor), así una columna de texto es siempre _ancho píxeles.
  static const _tamano = 14.0;
  static const _ancho = _tamano * 0.6;
  static const _altoAcordes = 30.0;

  late List<LineaCifrado> _lineas = CifradoEditable.parsear(widget.texto);
  bool _cambiado = false;
  bool _trabajando = false;

  Future<void> _guardar() async {
    if (widget.paraTodos) {
      final ok = await showDialog<bool>(
        context: context,
        builder: (d) => AlertDialog(
          scrollable: true,
          title: Text(d.l10n.editarCifrado),
          content: Text(d.l10n.avisoCambioParaTodos),
          actions: [
            TextButton(
                onPressed: () => Navigator.pop(d, false),
                child: Text(d.l10n.cancelar)),
            FilledButton(
                onPressed: () => Navigator.pop(d, true),
                child: Text(d.l10n.guardar)),
          ],
        ),
      );
      if (ok != true || !mounted) return;
    }
    // Se sale sin preguntar por los cambios: ya se guardan.
    setState(() => _cambiado = false);
    Navigator.pop(context, CifradoEditable.armar(_lineas));
  }

  /// Vuelve a extraer el cifrado del PDF original y lo deja en el editor (sin
  /// guardarlo todavía).
  Future<void> _volverAlOriginal() async {
    final url = widget.pdfUrl;
    if (url == null || url.isEmpty) return;
    final ok = await showDialog<bool>(
      context: context,
      builder: (d) => AlertDialog(
        scrollable: true,
        title: Text(d.l10n.volverAlOriginal),
        content: Text(d.l10n.volverAlOriginalPregunta),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(d, false),
              child: Text(d.l10n.cancelar)),
          FilledButton(
              onPressed: () => Navigator.pop(d, true),
              child: Text(d.l10n.volverAlOriginal)),
        ],
      ),
    );
    if (ok != true || !mounted) return;
    setState(() => _trabajando = true);
    String texto = '';
    try {
      final r = await http.get(Uri.parse(url));
      if (r.statusCode == 200) {
        texto = RepertorioService.extraerTextoPdf(r.bodyBytes);
      }
    } catch (e) {
      debugPrint('No se pudo leer el PDF original: $e');
    }
    if (!mounted) return;
    setState(() => _trabajando = false);
    if (texto.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(context.l10n.noSePudoLeerElPdf)));
      return;
    }
    _cambio(() => _lineas = CifradoEditable.parsear(texto));
  }

  int _colInicial = 0;
  double _arrastre = 0;

  void _cambio(VoidCallback f) => setState(() {
        f();
        _cambiado = true;
      });

  TextStyle get _mono =>
      const TextStyle(fontFamily: 'RobotoMono', fontSize: _tamano, height: 1.5);

  Future<String?> _pedirLetra(String inicial) async {
    final c = TextEditingController(text: inicial);
    final r = await showDialog<String>(
      context: context,
      builder: (d) => AlertDialog(
        scrollable: true,
        title: Text(d.l10n.textoDeLaLinea),
        content: TextField(
          controller: c,
          autofocus: true,
          style: _mono,
          decoration: const InputDecoration(border: OutlineInputBorder()),
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(d), child: Text(d.l10n.cancelar)),
          FilledButton(
              onPressed: () => Navigator.pop(d, c.text),
              child: Text(d.l10n.guardar)),
        ],
      ),
    );
    _soltarDespues([c]);
    return r;
  }

  /// Pide el texto de un acorde. Devuelve (texto, borrar) o null si se cancela.
  Future<({String texto, bool borrar})?> _pedirAcorde(String inicial,
      {bool puedeBorrar = false}) async {
    final c = TextEditingController(text: inicial);
    final r = await showDialog<({String texto, bool borrar})>(
      context: context,
      builder: (d) => AlertDialog(
        scrollable: true,
        content: TextField(
          controller: c,
          autofocus: true,
          autocorrect: false,
          enableSuggestions: false,
          style: _mono,
          decoration: InputDecoration(
              hintText: d.l10n.acordeHint, border: const OutlineInputBorder()),
        ),
        actions: [
          if (puedeBorrar)
            TextButton(
                onPressed: () => Navigator.pop(d, (texto: '', borrar: true)),
                child: Text(d.l10n.borrarAcorde,
                    style: const TextStyle(color: Colors.red))),
          TextButton(
              onPressed: () => Navigator.pop(d), child: Text(d.l10n.cancelar)),
          FilledButton(
              onPressed: () => Navigator.pop(d, (
                    texto: c.text.replaceAll(RegExp(r'\s+'), ''),
                    borrar: false
                  )),
              child: Text(d.l10n.guardar)),
        ],
      ),
    );
    _soltarDespues([c]);
    return r;
  }

  Future<void> _agregarAcorde(LineaCifrado l, int col) async {
    final r = await _pedirAcorde('');
    if (r == null || r.texto.isEmpty || !mounted) return;
    _cambio(() => l.acordes.add(AcordeEnLinea(r.texto, max(0, col))));
  }

  Future<void> _editarAcorde(LineaCifrado l, AcordeEnLinea a) async {
    final r = await _pedirAcorde(a.texto, puedeBorrar: true);
    if (r == null || !mounted) return;
    if (r.borrar || r.texto.isEmpty) {
      _cambio(() => l.acordes.remove(a));
    } else {
      _cambio(() => a.texto = r.texto);
    }
  }

  Future<void> _editarLetra(LineaCifrado l) async {
    final r = await _pedirLetra(l.letra);
    if (r == null || !mounted) return;
    _cambio(() => l.letra = r);
  }

  Future<void> _accionLinea(int i, String accion) async {
    switch (accion) {
      case 'letra':
        await _editarLetra(_lineas[i]);
      case 'debajo':
        _cambio(() => _lineas.insert(i + 1, LineaCifrado()));
      case 'nota':
        final nueva = LineaCifrado(esTexto: true);
        _cambio(() => _lineas.insert(i + 1, nueva));
        await _editarLetra(nueva);
      case 'borrar':
        _cambio(() => _lineas.removeAt(i));
    }
  }

  Widget _chip(LineaCifrado l, AcordeEnLinea a, int maxCol) {
    return Positioned(
      // 5 = relleno (4) + borde (1): el texto cae justo en su columna.
      left: a.col * _ancho - 5,
      top: 2,
      child: GestureDetector(
        onTap: () => _editarAcorde(l, a),
        onHorizontalDragStart: (_) {
          _colInicial = a.col;
          _arrastre = 0;
        },
        onHorizontalDragUpdate: (d) {
          _arrastre += d.delta.dx;
          final nueva =
              (_colInicial + (_arrastre / _ancho).round()).clamp(0, maxCol);
          if (nueva != a.col) _cambio(() => a.col = nueva);
        },
        child: Builder(builder: (context) {
          // Lo que no es un acorde ("Intro", "violín", "x2") se ve como texto
          // suelto y no como cajita; se puede mover y corregir igual.
          final esAcorde = ChordTransposer.esAcorde(a.texto);
          return Container(
            padding: const EdgeInsets.symmetric(horizontal: 4),
            decoration: BoxDecoration(
              color: esAcorde
                  ? context.acento.withValues(alpha: 0.15)
                  : Colors.transparent,
              border: Border.all(
                  color: esAcorde ? context.acento : Colors.transparent),
              borderRadius: BorderRadius.circular(6),
            ),
            child: Text(a.texto,
                style: esAcorde
                    ? _mono.copyWith(
                        color: context.acento, fontWeight: FontWeight.bold)
                    : _mono.copyWith(
                        color: Theme.of(context).colorScheme.onSurfaceVariant)),
          );
        }),
      ),
    );
  }

  Widget _fila(int i, double ancho, int maxCol) {
    final l = _lineas[i];
    final menu = PopupMenuButton<String>(
      icon: const Icon(Icons.more_vert, size: 18),
      padding: EdgeInsets.zero,
      onSelected: (v) => _accionLinea(i, v),
      itemBuilder: (c) => [
        if (!l.esTexto)
          PopupMenuItem(value: 'letra', child: Text(c.l10n.editarLetra)),
        PopupMenuItem(value: 'debajo', child: Text(c.l10n.agregarLineaDebajo)),
        PopupMenuItem(value: 'nota', child: Text(c.l10n.agregarNotaOSeccion)),
        PopupMenuItem(
            value: 'borrar',
            child: Text(c.l10n.borrarLinea,
                style: const TextStyle(color: Colors.red))),
      ],
    );

    final Widget contenido = l.esTexto
        ? GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: () => _editarLetra(l),
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 26),
              child: Text(l.letra.isEmpty ? ' ' : l.letra,
                  style: _mono.copyWith(
                      fontStyle: FontStyle.italic,
                      color: Theme.of(context).colorScheme.onSurfaceVariant)),
            ),
          )
        : Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTapUp: (d) =>
                  _agregarAcorde(l, (d.localPosition.dx / _ancho).floor()),
              child: SizedBox(
                height: _altoAcordes,
                width: ancho,
                child: Stack(children: [
                  for (final a in l.acordes) _chip(l, a, maxCol),
                ]),
              ),
            ),
            GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: () => _editarLetra(l),
              child: ConstrainedBox(
                constraints: const BoxConstraints(minHeight: 26),
                child: Text(l.letra.isEmpty ? ' ' : l.letra, style: _mono),
              ),
            ),
          ]);

    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        SizedBox(width: 32, height: 32, child: menu),
        SizedBox(width: ancho, child: contenido),
      ]),
    );
  }

  @override
  Widget build(BuildContext context) {
    var columnas = 20;
    for (final l in _lineas) {
      columnas = max(columnas, l.letra.length);
      for (final a in l.acordes) {
        columnas = max(columnas, a.col + a.texto.length);
      }
    }
    // Un margen a la derecha para poder llevar un acorde más allá del final.
    final maxCol = columnas + 6;
    final ancho = maxCol * _ancho;

    return PopScope(
      canPop: !_cambiado,
      onPopInvokedWithResult: (didPop, _) async {
        if (didPop) return;
        final salir = await showDialog<bool>(
          context: context,
          builder: (d) => AlertDialog(
            scrollable: true,
            title: Text(d.l10n.descartarCambiosPregunta),
            actions: [
              TextButton(
                  onPressed: () => Navigator.pop(d, false),
                  child: Text(d.l10n.seguirEditando)),
              TextButton(
                  onPressed: () => Navigator.pop(d, true),
                  child: Text(d.l10n.descartar,
                      style: const TextStyle(color: Colors.red))),
            ],
          ),
        );
        if (salir == true && context.mounted) Navigator.pop(context);
      },
      child: Scaffold(
        appBar: AppBarAtras(
          title: Text(context.l10n.editarCifrado),
          actions: [
            if (widget.pdfUrl != null && widget.pdfUrl!.isNotEmpty)
              IconButton(
                icon: const Icon(Icons.restore),
                tooltip: context.l10n.volverAlOriginal,
                onPressed: _trabajando ? null : _volverAlOriginal,
              ),
            TextButton(
              onPressed: _trabajando ? null : _guardar,
              child: Text(context.l10n.guardar),
            ),
          ],
        ),
        body: Column(children: [
          if (_trabajando) const LinearProgressIndicator(),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
            child: Text(context.l10n.editorCifradoAyuda,
                style: TextStyle(
                    fontSize: 12,
                    color: Theme.of(context).colorScheme.onSurfaceVariant)),
          ),
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(8),
              child: SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    for (var i = 0; i < _lineas.length; i++)
                      _fila(i, ancho, maxCol),
                  ],
                ),
              ),
            ),
          ),
        ]),
      ),
    );
  }
}

class CifradoViewerScreen extends StatefulWidget {
  final String titulo;

  final String cifradoOriginal;

  /// Si codigoSala e itemId vienen los dos, la transposición se sincroniza

  /// en vivo con todos los que estén viendo el mismo tema en esa sala

  /// (vía salas/{codigoSala}/setlist/{itemId}.transposicion). Si vienen

  /// null (ej. abierto desde Mi Repertorio, fuera de una sala), la

  /// transposición queda local a esta pantalla, como era antes.

  final String? codigoSala;

  final String? itemId;

  /// Lista ordenada de temas del setlist actual e índice de este tema en

  /// esa lista, para pasar al siguiente/anterior con un swipe horizontal.

  /// Igual que en PdfViewerScreen, quedan null fuera de un setlist de sala.

  final List<Map<String, dynamic>>? setlistItems;

  final int? indiceEnSetlist;

  /// Swipe hacia arriba: volver a la pestaña de Pedidos de la sala.

  final void Function(Widget visorActual)? onIrAPedidos;

  /// El sonidista puede ver el cifrado en el tono que esté sincronizado,
  /// pero no cambiarlo — eso queda a criterio de los músicos/cantantes.
  final bool puedeTransponer;

  /// Si el cifrado guardado viene del extractor viejo (versionCifrado nula o
  /// menor a kVersionCifrado) se vuelve a extraer del PDF al abrir el visor,
  /// con la posición real de los acordes, y se pide guardarlo con
  /// [alRegenerar] para que la próxima vez ya esté bien. Sin [pdfUrl] se
  /// muestra el texto guardado tal cual.
  final String? pdfUrl;

  final int? versionCifrado;

  final Future<void> Function(String texto)? alRegenerar;

  /// Si viene, el visor muestra el botón para editar el cifrado (acordes y
  /// letra) y guarda con esta función el texto que queda.
  final Future<void> Function(String texto)? alGuardarEdicion;

  CifradoViewerScreen({
    super.key,
    required this.titulo,
    required this.cifradoOriginal,
    this.codigoSala,
    this.itemId,
    this.setlistItems,
    this.indiceEnSetlist,
    this.onIrAPedidos,
    this.puedeTransponer = true,
    this.pdfUrl,
    this.versionCifrado,
    this.alRegenerar,
    this.alGuardarEdicion,
  });

  /// Zoom y posición para dejar el visor como estaba al volver de Pedidos
  /// (se vuelve a abrir esta misma instancia, con un estado nuevo).
  final posicion = PosicionVisor();

  bool get sincronizada => codigoSala != null && itemId != null;

  @override
  State<CifradoViewerScreen> createState() => _CifradoViewerScreenState();
}

class _CifradoViewerScreenState extends State<CifradoViewerScreen> {
  /// Cifrado re-extraído del PDF (ver CifradoViewerScreen.pdfUrl); mientras
  /// es null o no llegó, se muestra el texto guardado.
  String? _cifradoRegenerado;

  /// Cifrado editado a mano en esta pantalla: manda sobre el guardado y sobre
  /// el que se re-extrae del PDF.
  String? _cifradoEditado;

  /// Colores del visor: por defecto fondo blanco y letras negras, como un PDF
  /// común; invertidos, fondo negro y letras blancas. Se recuerda en el
  /// dispositivo.
  bool _invertido = false;

  Future<void> _cargarColores() async {
    try {
      final p = await SharedPreferences.getInstance();
      final v = p.getBool(kClaveCifradoInvertido);
      if (v != null && mounted) setState(() => _invertido = v);
    } catch (_) {}
  }

  Future<void> _invertirColores() async {
    setState(() => _invertido = !_invertido);
    try {
      final p = await SharedPreferences.getInstance();
      await p.setBool(kClaveCifradoInvertido, _invertido);
    } catch (_) {}
  }

  String get _cifradoBase =>
      _cifradoEditado ?? _cifradoRegenerado ?? widget.cifradoOriginal;

  Future<void> _editarCifrado() async {
    final nuevo = await Navigator.push<String>(
      context,
      MaterialPageRoute(
          builder: (_) => EditorCifradoScreen(
                titulo: widget.titulo,
                texto: _cifradoBase,
                pdfUrl: widget.pdfUrl,
                paraTodos: widget.sincronizada,
              )),
    );
    if (nuevo == null || !mounted) return;
    try {
      await widget.alGuardarEdicion!(nuevo);
      if (!mounted) return;
      // Para que al pasar a otro tema y volver se vea lo editado.
      final i = widget.indiceEnSetlist;
      if (i != null && widget.setlistItems != null) {
        try {
          widget.setlistItems![i]['cifradoTexto'] = nuevo;
        } catch (_) {}
      }
      setState(() => _cifradoEditado = nuevo);
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text(context.l10n.cifradoGuardado),
          duration: const Duration(seconds: 2)));
    } catch (e) {
      debugPrint('No se pudo guardar el cifrado editado: $e');
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(context.l10n.errorGenerico)));
    }
  }

  /// ¿Esta cuenta puede cambiar el tono? Solo con Pro; mientras no se sabe se
  /// deja (las reglas de Firestore son las que realmente lo impiden).
  bool _esPro = true;
  StreamSubscription<bool>? _proSub;

  @override
  void initState() {
    super.initState();

    if (!kFuncionesProGratisPorAhora) {
      try {
        final uid = AuthService.currentUser?.uid;
        if (uid == null) {
          _esPro = false;
        } else {
          _proSub = UsuarioService.streamEsPro(uid).listen((v) {
            if (mounted && v != _esPro) setState(() => _esPro = v);
          }, onError: (_) {});
        }
      } catch (_) {
        // Sin Firebase (pruebas): no se bloquea nada.
      }
    }

    _cargarColores();
    _regenerarSiHaceFalta();
  }

  Future<void> _regenerarSiHaceFalta() async {
    final url = widget.pdfUrl;

    if (url == null || url.isEmpty) return;

    if ((widget.versionCifrado ?? 1) >= kVersionCifrado) return;

    try {
      final respuesta = await http.get(Uri.parse(url));

      if (respuesta.statusCode != 200) return;

      final texto = RepertorioService.extraerTextoPdf(respuesta.bodyBytes);

      // Un PDF sin texto seleccionable (escaneo/foto) no pisa lo guardado.
      if (texto.isEmpty) return;

      // Si mientras tanto se editó a mano, eso es lo que vale.
      if (_cifradoEditado != null) return;

      if (mounted) setState(() => _cifradoRegenerado = texto);

      await widget.alRegenerar?.call(texto);
    } catch (e) {
      debugPrint('No se pudo regenerar el cifrado desde el PDF: $e');
    }
  }

  int _semitonosLocal = 0;

  /// Solo tiene sentido cuando widget.sincronizada es true: permite que

  /// esta pantalla puntual deje de seguir/escribir la transposición

  /// compartida de la sala sin afectar a los demás (ej. para mirar la

  /// canción en otro tono un momento sin descuadrar al resto de la banda).

  bool _sincronizado = true;

  void _toggleSincronizado(int semitonosActuales) {
    setState(() {
      _sincronizado = !_sincronizado;

      if (!_sincronizado) _semitonosLocal = semitonosActuales;
    });
  }

  void _cambiarSemitonos(int nuevo) {
    if (!_esPro) return; // sin Pro no se cambia el tono (ver el candado)
    if (widget.sincronizada && _sincronizado) {
      SetlistService.actualizarTransposicion(
          widget.codigoSala!, widget.itemId!, nuevo);
    } else {
      setState(() => _semitonosLocal = nuevo);
    }
  }

  final _swipe = DetectorSwipe();

  late final _scrollVertical =
      ScrollController(initialScrollOffset: widget.posicion.scroll.dy);

  late final _scrollHorizontal =
      ScrollController(initialScrollOffset: widget.posicion.scroll.dx);

  void _irAPedidos() {
    widget.posicion.scroll = _posicionScroll;
    widget.onIrAPedidos?.call(widget);
  }

  // ---- Desplazamiento automático y teclas (pedal Bluetooth) ----
  Timer? _auto;
  double _puntosPorSegundo = BotonAutoDesplazar.normal;

  void _alternarAuto() {
    if (_auto != null) {
      _auto!.cancel();
      if (mounted) setState(() => _auto = null);
      return;
    }
    setState(() {
      _auto = Timer.periodic(const Duration(milliseconds: 33), (_) {
        if (!_scrollVertical.hasClients) return;
        final p = _scrollVertical.position;
        final nuevo = p.pixels + _puntosPorSegundo * 0.033;
        if (nuevo >= p.maxScrollExtent) {
          _scrollVertical.jumpTo(p.maxScrollExtent);
          _alternarAuto();
        } else {
          _scrollVertical.jumpTo(nuevo);
        }
      });
    });
  }

  /// Teclas de un pedal Bluetooth (o de un teclado): abajo, página abajo o
  /// espacio avanzan; arriba y página arriba retroceden; derecha e izquierda
  /// pasan al tema siguiente o anterior del setlist.
  KeyEventResult _alTeclado(FocusNode nodo, KeyEvent evento) {
    if (evento is! KeyDownEvent) return KeyEventResult.ignored;
    final k = evento.logicalKey;
    Future<void> mover(int signo) async {
      if (!_scrollVertical.hasClients) return;
      final p = _scrollVertical.position;
      final destino = (p.pixels + signo * p.viewportDimension * 0.85)
          .clamp(0.0, p.maxScrollExtent);
      await _scrollVertical.animateTo(destino,
          duration: const Duration(milliseconds: 250), curve: Curves.easeOut);
    }

    void cambiarTema(int delta) {
      final lista = widget.setlistItems;
      final indice = widget.indiceEnSetlist;
      if (lista == null || indice == null) return;
      final nuevo = indice + delta;
      if (nuevo < 0 || nuevo >= lista.length) return;
      _navegarAIndice(nuevo);
    }

    if (k == LogicalKeyboardKey.arrowDown ||
        k == LogicalKeyboardKey.pageDown ||
        k == LogicalKeyboardKey.space) {
      mover(1);
    } else if (k == LogicalKeyboardKey.arrowUp ||
        k == LogicalKeyboardKey.pageUp) {
      mover(-1);
    } else if (k == LogicalKeyboardKey.arrowRight) {
      cambiarTema(1);
    } else if (k == LogicalKeyboardKey.arrowLeft) {
      cambiarTema(-1);
    } else {
      return KeyEventResult.ignored;
    }
    return KeyEventResult.handled;
  }

  /// Posición del scroll cuando se apoyó el dedo: si al levantarlo cambió,
  /// el gesto fue para desplazarse por la letra, no un swipe (sin esto,
  /// bajar por la letra arrastrando hacia arriba volvía a Pedidos).
  Offset _scrollAlBajar = Offset.zero;

  Offset get _posicionScroll => Offset(
        _scrollHorizontal.hasClients ? _scrollHorizontal.offset : 0,
        _scrollVertical.hasClients ? _scrollVertical.offset : 0,
      );

  @override
  void dispose() {
    _auto?.cancel();
    _proSub?.cancel();
    _scrollVertical.dispose();
    _scrollHorizontal.dispose();
    super.dispose();
  }

  void _navegarAIndice(int indice) {
    final item = widget.setlistItems![indice];

    Navigator.pushReplacement(
      context,
      MaterialPageRoute(
        builder: (_) => CifradoViewerScreen(
          titulo: item['titulo'] as String,
          cifradoOriginal: item['cifradoTexto'] as String? ?? '',
          codigoSala: widget.codigoSala,
          itemId: item['id'] as String?,
          setlistItems: widget.setlistItems,
          indiceEnSetlist: indice,
          onIrAPedidos: widget.onIrAPedidos,
          puedeTransponer: widget.puedeTransponer,
          pdfUrl: item['pdfUrl'] as String?,
          versionCifrado: item['cifradoVersion'] as int?,
          alRegenerar: widget.sincronizada && item['id'] != null
              ? (texto) => SetlistService.actualizarCifrado(
                  widget.codigoSala!, item['id'] as String, texto)
              : null,
          alGuardarEdicion: widget.alGuardarEdicion != null &&
                  widget.sincronizada &&
                  item['id'] != null
              ? (texto) => SetlistService.actualizarCifrado(
                  widget.codigoSala!, item['id'] as String, texto)
              : null,
        ),
      ),
    );
  }

  void _manejarSwipe(PointerUpEvent evento) {
    final delta = _swipe.alSubir(evento);

    if (delta == null) return;

    // Si la letra se desplazó, el usuario estaba haciendo scroll. El swipe
    // vale solo cuando no había más para desplazar en esa dirección.
    if ((_posicionScroll - _scrollAlBajar).distance > 2) return;

    const umbral = 80.0;

    if (delta.dx.abs() > delta.dy.abs()) {
      if (delta.dx.abs() < umbral ||
          widget.setlistItems == null ||
          widget.indiceEnSetlist == null) {
        return;
      }

      final nuevoIndice = widget.indiceEnSetlist! + (delta.dx < 0 ? 1 : -1);

      if (nuevoIndice < 0 || nuevoIndice >= widget.setlistItems!.length) return;

      _navegarAIndice(nuevoIndice);
    } else {
      if (delta.dy >= 0 || delta.dy.abs() < umbral) return;

      _irAPedidos();
    }
  }

  Widget _construirVisor(BuildContext context, int semitonos) {
    final texto = ChordTransposer.transponerTexto(_cifradoBase, semitonos);

    final etiquetaSemitonos =
        semitonos == 0 ? '0' : (semitonos > 0 ? '+$semitonos' : '$semitonos');

    final fondo = _invertido ? Colors.black : Colors.white;
    final tinta = _invertido ? Colors.white : Colors.black;

    // Los controles de abajo de la barra (desplazamiento y tono): en una fila
    // aparte para que entren junto al botón "Atrás", el título y los de arriba.
    final controles = <Widget>[
      BotonAutoDesplazar(
        activo: _auto != null,
        velocidad: _puntosPorSegundo,
        alAlternar: _alternarAuto,
        alElegirVelocidad: (v) => setState(() => _puntosPorSegundo = v),
      ),
      if (widget.puedeTransponer && _esPro)
        IconButton(
          icon: const Icon(Icons.remove_circle_outline),
          tooltip: context.l10n.bajarUnSemitono,
          onPressed: () => _cambiarSemitonos(semitonos - 1),
        ),
      Padding(
        padding: const EdgeInsets.symmetric(horizontal: 4),
        child: Center(
          child: Text(etiquetaSemitonos,
              style:
                  const TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
        ),
      ),
      if (widget.puedeTransponer && !_esPro)
        IconButton(
          icon: const Icon(Icons.lock_outline),
          tooltip: context.l10n.tonoSoloPro,
          onPressed: () => Navigator.push(context,
              MaterialPageRoute(builder: (_) => const PlanProScreen())),
        ),
      if (widget.puedeTransponer && _esPro) ...[
        IconButton(
          icon: const Icon(Icons.add_circle_outline),
          tooltip: context.l10n.subirUnSemitono,
          onPressed: () => _cambiarSemitonos(semitonos + 1),
        ),
        IconButton(
          icon: const Icon(Icons.refresh),
          tooltip: context.l10n.restablecerTonoOriginal,
          onPressed: semitonos == 0 ? null : () => _cambiarSemitonos(0),
        ),
        if (widget.sincronizada)
          IconButton(
            icon: Icon(_sincronizado ? Icons.sync : Icons.sync_disabled),
            color: _sincronizado ? Colors.green : Colors.red,
            tooltip: _sincronizado
                ? context.l10n.sincronizadoConTodaLaSala
                : context.l10n.desincronizadoCambiosSoloLocalesToca,
            onPressed: () => _toggleSincronizado(semitonos),
          ),
      ],
    ];

    return Scaffold(
      backgroundColor: fondo,
      appBar: AppBarAtras(
        backgroundColor: fondo,
        foregroundColor: tinta,
        title: Text(widget.titulo, overflow: TextOverflow.ellipsis),
        actions: [
          if (widget.alGuardarEdicion != null)
            IconButton(
              icon: const Icon(Icons.edit_note),
              tooltip: context.l10n.editarCifrado,
              onPressed: _editarCifrado,
            ),
          IconButton(
            icon: const Icon(Icons.invert_colors),
            tooltip: context.l10n.invertirColores,
            onPressed: _invertirColores,
          ),
        ],
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(48),
          child: IconTheme(
            data: IconThemeData(color: tinta),
            child: IconButtonTheme(
              data: IconButtonThemeData(
                  style: IconButton.styleFrom(foregroundColor: tinta)),
              child: DefaultTextStyle(
                style: TextStyle(color: tinta),
                child: SizedBox(
                  height: 48,
                  width: double.infinity,
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                    children: controles,
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
      floatingActionButton: widget.onIrAPedidos == null
          ? null
          : BotonIrAPedidos(onPressed: _irAPedidos),
      body: Focus(
        autofocus: true,
        onKeyEvent: _alTeclado,
        child: Listener(
          onPointerDown: (evento) {
            _swipe.alBajar(evento);
            _scrollAlBajar = _posicionScroll;
          },

          onPointerUp: _manejarSwipe,

          onPointerCancel: _swipe.alCancelar,

          // Los acordes quedan alineados con la letra solo si ninguna línea se
          // parte en dos: se achica la letra para que entre el renglón más
          // largo (Roboto Mono mide 0,6 veces su tamaño de ancho por carácter)
          // y, si aun así no entra, se puede desplazar hacia el costado.
          child: LayoutBuilder(
            builder: (context, constraints) {
              final columnas =
                  texto.split('\n').fold<int>(0, (m, l) => max(m, l.length));

              final disponible = constraints.maxWidth - 32;

              final tamano = columnas == 0
                  ? 14.0
                  : (disponible / (columnas * 0.6)).clamp(9.0, 14.0);

              // Ocupa toda la pantalla aunque la letra sea corta: si no, el
              // scroll medía solo lo que el texto y el swipe no funcionaba
              // sobre el espacio vacío de abajo.
              return SizedBox.expand(
                child: SingleChildScrollView(
                  controller: _scrollVertical,
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (widget.puedeTransponer &&
                          !ChordTransposer.hayAcordes(texto))
                        Padding(
                          padding: const EdgeInsets.only(bottom: 12),
                          child: Text(
                            context.l10n.noHayAcordesParaTransponer,
                            style: TextStyle(
                                color: context.acento,
                                fontWeight: FontWeight.w600),
                          ),
                        ),
                      SingleChildScrollView(
                        controller: _scrollHorizontal,
                        scrollDirection: Axis.horizontal,
                        child: SelectableText(
                          texto,
                          style: TextStyle(
                              fontFamily: 'RobotoMono',
                              fontSize: tamano,
                              height: 1.6,
                              color: tinta),
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (!widget.sincronizada || !_sincronizado) {
      return _construirVisor(context, _semitonosLocal);
    }

    return StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
      stream: FirebaseFirestore.instance
          .collection('salas')
          .doc(widget.codigoSala)
          .collection('setlist')
          .doc(widget.itemId)
          .snapshots(),
      builder: (context, snapshot) {
        final semitonos = snapshot.data?.data()?['transposicion'] as int? ?? 0;

        return _construirVisor(context, semitonos);
      },
    );
  }
}

// --- VISOR DE PDF ---

class PdfViewerScreen extends StatefulWidget {
  final String titulo;

  final String pdfUrl;

  /// Lista ordenada de temas del setlist actual ([{id, titulo, pdfUrl,

  /// cifradoTexto}]) e índice de este tema en esa lista, para poder pasar

  /// al siguiente/anterior con un swipe horizontal. Quedan null si se

  /// abrió fuera de un setlist de sala (ej. desde Mi Repertorio).

  final List<Map<String, dynamic>>? setlistItems;

  final int? indiceEnSetlist;

  final String? codigoSala;

  /// Swipe hacia arriba: volver a la pestaña de Pedidos de la sala.

  final void Function(Widget visorActual)? onIrAPedidos;

  PdfViewerScreen({
    super.key,
    required this.titulo,
    required this.pdfUrl,
    this.setlistItems,
    this.indiceEnSetlist,
    this.codigoSala,
    this.onIrAPedidos,
  });

  /// Zoom y posición para dejar el visor como estaba al volver de Pedidos.
  final posicion = PosicionVisor();

  @override
  State<PdfViewerScreen> createState() => _PdfViewerScreenState();
}

class _PdfViewerScreenState extends State<PdfViewerScreen> {
  String? _error;

  /// Copia del PDF guardada en el celular (se abre sin red) y si ya se buscó.
  String? _rutaLocal;

  /// Lo mismo en la web: el PDF guardado en el navegador.
  Uint8List? _bytesLocal;

  bool _resuelto = false;

  @override
  void initState() {
    super.initState();
    Future(() async {
      var ruta = await CachePdfs.ruta(widget.pdfUrl);
      var bytes = ruta == null ? await CachePdfs.bytes(widget.pdfUrl) : null;
      if (ruta == null && bytes == null && widget.pdfUrl.isNotEmpty) {
        // No estaba guardado (p. ej. viene de Mi repertorio): se baja una sola
        // vez al celular y las próximas veces se abre de ahí, sin gastar cuota
        // del servidor. Si falla, se abre por la red como antes.
        await CachePdfs.precargar([widget.pdfUrl]);
        ruta = await CachePdfs.ruta(widget.pdfUrl);
        bytes = ruta == null ? await CachePdfs.bytes(widget.pdfUrl) : null;
      }
      if (mounted) {
        setState(() {
          _rutaLocal = ruta;
          _bytesLocal = bytes;
          _resuelto = true;
        });
      }
    });
  }

  final _swipe = DetectorSwipe();

  /// Nivel de zoom actual del PDF. Con zoom, un dedo que arrastra sirve para
  /// moverse por la página, no para cambiar de tema.
  double _zoom = 1.0;

  final _pdfController = PdfViewerController();

  void _irAPedidos() {
    widget.posicion.zoom = _pdfController.zoomLevel;
    widget.posicion.scroll = _pdfController.scrollOffset;
    widget.onIrAPedidos?.call(widget);
  }

  // ---- Desplazamiento automático y teclas (pedal Bluetooth) ----
  Timer? _auto;
  double _puntosPorSegundo = BotonAutoDesplazar.normal;
  int _quietos = 0;

  void _alternarAuto() {
    if (_auto != null) {
      _auto!.cancel();
      if (mounted) setState(() => _auto = null);
      return;
    }
    _quietos = 0;
    setState(() {
      _auto = Timer.periodic(const Duration(milliseconds: 33), (_) {
        final antes = _pdfController.scrollOffset;
        _pdfController.jumpTo(
            xOffset: antes.dx, yOffset: antes.dy + _puntosPorSegundo * 0.033);
        // Si ya no avanza es que se llegó al final: se detiene sola.
        _quietos = (_pdfController.scrollOffset.dy - antes.dy).abs() < 0.01
            ? _quietos + 1
            : 0;
        if (_quietos >= 15) _alternarAuto();
      });
    });
  }

  /// Teclas de un pedal Bluetooth (o de un teclado): abajo, página abajo o
  /// espacio pasan de página; arriba y página arriba vuelven; derecha e
  /// izquierda pasan al tema siguiente o anterior del setlist.
  KeyEventResult _alTeclado(FocusNode nodo, KeyEvent evento) {
    if (evento is! KeyDownEvent) return KeyEventResult.ignored;
    final k = evento.logicalKey;
    void cambiarTema(int delta) {
      final lista = widget.setlistItems;
      final indice = widget.indiceEnSetlist;
      if (lista == null || indice == null) return;
      final nuevo = indice + delta;
      if (nuevo < 0 || nuevo >= lista.length) return;
      _navegarAIndice(nuevo);
    }

    if (k == LogicalKeyboardKey.arrowDown ||
        k == LogicalKeyboardKey.pageDown ||
        k == LogicalKeyboardKey.space) {
      _pdfController.nextPage();
    } else if (k == LogicalKeyboardKey.arrowUp ||
        k == LogicalKeyboardKey.pageUp) {
      _pdfController.previousPage();
    } else if (k == LogicalKeyboardKey.arrowRight) {
      cambiarTema(1);
    } else if (k == LogicalKeyboardKey.arrowLeft) {
      cambiarTema(-1);
    } else {
      return KeyEventResult.ignored;
    }
    return KeyEventResult.handled;
  }

  /// Al volver de Pedidos, deja el PDF con el zoom y la posición de antes.
  void _restaurarPosicion(PdfDocumentLoadedDetails _) {
    final p = widget.posicion;
    if (p.zoom == 1.0 && p.scroll == Offset.zero) return;
    _zoom = p.zoom;
    _pdfController.zoomLevel = p.zoom;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _pdfController.jumpTo(xOffset: p.scroll.dx, yOffset: p.scroll.dy);
    });
  }

  /// Posición del scroll del PDF cuando se apoyó el dedo: si al levantarlo
  /// cambió, el gesto fue para pasar de página, no un swipe (sin esto,
  /// bajar por un PDF de varias páginas volvía a Pedidos).
  Offset _scrollAlBajar = Offset.zero;

  @override
  void dispose() {
    _auto?.cancel();
    _pdfController.dispose();
    super.dispose();
  }

  void _navegarAIndice(int indice) {
    final item = widget.setlistItems![indice];

    Navigator.pushReplacement(
      context,
      MaterialPageRoute(
        builder: (_) => PdfViewerScreen(
          titulo: item['titulo'] as String,
          pdfUrl: item['pdfUrl'] as String,
          setlistItems: widget.setlistItems,
          indiceEnSetlist: indice,
          codigoSala: widget.codigoSala,
          onIrAPedidos: widget.onIrAPedidos,
        ),
      ),
    );
  }

  /// Detecta el swipe con Listener (no GestureDetector) para que no

  /// compita por el gesto con el pan/zoom interno de SfPdfViewer.

  void _manejarSwipe(PointerUpEvent evento) {
    final delta = _swipe.alSubir(evento);

    if (delta == null || _zoom > 1.05) return;

    // Si el PDF se desplazó, el usuario estaba haciendo scroll. El swipe
    // vale solo cuando no había más para desplazar en esa dirección.
    if ((_pdfController.scrollOffset - _scrollAlBajar).distance > 2) return;

    const umbral = 80.0;

    if (delta.dx.abs() > delta.dy.abs()) {
      if (delta.dx.abs() < umbral ||
          widget.setlistItems == null ||
          widget.indiceEnSetlist == null) {
        return;
      }

      final nuevoIndice = widget.indiceEnSetlist! + (delta.dx < 0 ? 1 : -1);

      if (nuevoIndice < 0 || nuevoIndice >= widget.setlistItems!.length) return;

      _navegarAIndice(nuevoIndice);
    } else {
      if (delta.dy >= 0 || delta.dy.abs() < umbral) return;

      _irAPedidos();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBarAtras(
        title: Text(widget.titulo, overflow: TextOverflow.ellipsis),
        actions: [
          BotonAutoDesplazar(
            activo: _auto != null,
            velocidad: _puntosPorSegundo,
            alAlternar: _alternarAuto,
            alElegirVelocidad: (v) => setState(() => _puntosPorSegundo = v),
          ),
        ],
      ),
      floatingActionButton: widget.onIrAPedidos == null
          ? null
          : BotonIrAPedidos(onPressed: _irAPedidos),
      body: Focus(
        autofocus: true,
        onKeyEvent: _alTeclado,
        child: Listener(
          onPointerDown: (evento) {
            _swipe.alBajar(evento);
            _scrollAlBajar = _pdfController.scrollOffset;
          },
          onPointerUp: _manejarSwipe,
          onPointerCancel: _swipe.alCancelar,
          child: _error != null
              ? Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(Icons.error_outline,
                            color: Colors.redAccent, size: 48),
                        const SizedBox(height: 12),
                        Text(
                          context.l10n.noSePudoCargarEl('$_error'),
                          textAlign: TextAlign.center,
                          style: const TextStyle(color: Colors.white),
                        ),
                      ],
                    ),
                  ),
                )
              : !_resuelto
                  ? const Center(child: CircularProgressIndicator())
                  : _bytesLocal != null
                      ? SfPdfViewer.memory(
                          _bytesLocal!,
                          controller: _pdfController,
                          onDocumentLoaded: _restaurarPosicion,
                          onZoomLevelChanged: (details) =>
                              _zoom = details.newZoomLevel,
                          onDocumentLoadFailed: (details) {
                            CachePdfs.borrar(widget.pdfUrl);
                            setState(() => _bytesLocal = null);
                          },
                        )
                      : _rutaLocal != null
                          ? SfPdfViewer.file(
                              File(_rutaLocal!),
                              controller: _pdfController,
                              onDocumentLoaded: _restaurarPosicion,
                              onZoomLevelChanged: (details) =>
                                  _zoom = details.newZoomLevel,
                              onDocumentLoadFailed: (details) {
                                // Copia dañada: se descarta y se abre por la red.
                                CachePdfs.borrar(widget.pdfUrl);
                                setState(() => _rutaLocal = null);
                              },
                            )
                          : SfPdfViewer.network(
                              widget.pdfUrl,
                              controller: _pdfController,
                              onDocumentLoaded: _restaurarPosicion,
                              onZoomLevelChanged: (details) =>
                                  _zoom = details.newZoomLevel,
                              onDocumentLoadFailed: (details) {
                                setState(() => _error = details.description);
                              },
                            ),
        ),
      ),
    );
  }
}

// --- PANEL DE CONTROL DEL SONIDISTA ---

/// Envuelve un pedido urgente sin atender con un fondo rojo que
/// parpadea, para que se note aunque el sonidista no esté mirando
/// la pantalla en el momento exacto en que llegó.
class _UrgentBlink extends StatefulWidget {
  final Widget child;

  const _UrgentBlink({required this.child});

  @override
  State<_UrgentBlink> createState() => _UrgentBlinkState();
}

class _UrgentBlinkState extends State<_UrgentBlink>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();

    _controller = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 700))
      ..repeat(reverse: true);
  }

  @override
  void dispose() {
    _controller.dispose();

    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      child: widget.child,
      builder: (context, child) => Container(
        color:
            Colors.redAccent.withValues(alpha: 0.08 + _controller.value * 0.22),
        child: child,
      ),
    );
  }
}

class SonidistaPage extends StatefulWidget {
  final String codigoSala;

  /// true si se entró desde "Mis salas": al salir se vuelve a esa lista.
  final bool volverAMisSalas;

  const SonidistaPage(
      {super.key, required this.codigoSala, this.volverAMisSalas = false});

  @override
  State<SonidistaPage> createState() => _SonidistaPageState();
}

class _SonidistaPageState extends State<SonidistaPage>
    with TickerProviderStateMixin, WidgetsBindingObserver {
  bool _pantallaEncendida = true;

  bool _agruparPorRol = false;

  AlertasConfig _alertas = const AlertasConfig();

  /// Últimos pedidos recibidos, para marcarlos como vistos cuando la pestaña
  /// de Pedidos está a la vista.
  List<QueryDocumentSnapshot> _ultimosPedidos = [];

  StreamSubscription<QuerySnapshot>? _pedidosSub;

  StreamSubscription<QuerySnapshot<Map<String, dynamic>>>? _precargaSub;

  // Aviso fijo de "sin conexión" (B-04): igual que en la pantalla de los músicos.
  StreamSubscription<DocumentSnapshot<Map<String, dynamic>>>? _conexionSub;
  ScaffoldMessengerState? _mensajero;
  bool _vioServidor = false;
  bool _avisoSinConexion = false;

  bool _primerSnapshotPedidos = true;

  /// Se vuelve a crear cuando el usuario cambia las pestañas visibles (por
  /// eso TickerProviderStateMixin y no SingleTicker...).
  late TabController _tabController;

  static const _todasLasPestanas = [
    PestanaSala.pedidos,
    PestanaSala.historial,
    PestanaSala.setlist,
    PestanaSala.secuencias,
    PestanaSala.escenario,
  ];

  List<PestanaSala> _pestanas =
      PestanasSalaService.porDefecto(_todasLasPestanas);

  /// Último visor de PDF/cifrado abierto desde el setlist, para poder

  /// volver a él con un swipe hacia abajo desde la pestaña de Pedidos.

  Widget? _ultimoVisor;

  Offset? _inicioArrastrePedidos;

  @override
  void initState() {
    super.initState();

    WakelockPlus.enable();
    AnchoContenido.ampliar();

    WidgetsBinding.instance.addObserver(this);

    AlertasService.cargar().then((c) {
      if (mounted) setState(() => _alertas = c);
    });

    MiembrosSalaService.registrarPresencia(widget.codigoSala).catchError(
        (e) => debugPrint('No se pudo registrar presencia en la sala: $e'));

    _reservarNombreDelSonidista();
    _escucharPedidosNuevos();
    _vigilarConexion();
    _precargaSub = SecuenciasService.precargarDeSala(widget.codigoSala);

    _tabController = TabController(length: _pestanas.length, vsync: this)
      ..addListener(_alCambiarPestana);

    PestanasSalaService.cargar('sonidista', _todasLasPestanas).then((elegidas) {
      if (!mounted) return;
      _aplicarPestanas(elegidas);
      setState(() => _pestanasCargadas = true);
    });
  }

  /// Si ya se leyó qué pestañas eligió la persona.
  bool _pestanasCargadas = false;

  /// Activa la pestaña Escenario (desde el aviso de la sala) y va a ella.
  Future<void> _verEscenario() async {
    final nuevas = [
      for (final p in _todasLasPestanas)
        if (_pestanas.contains(p) || p == PestanaSala.escenario) p
    ];
    await PestanasSalaService.guardar('sonidista', nuevas);
    if (!mounted) return;
    _aplicarPestanas(nuevas);
    _tabController.animateTo(nuevas.indexOf(PestanaSala.escenario));
  }

  @override
  void dispose() {
    WakelockPlus.disable();
    AnchoContenido.restaurar();

    WidgetsBinding.instance.removeObserver(this);

    _pedidosSub?.cancel();
    _precargaSub?.cancel();
    _conexionSub?.cancel();
    _mensajero?.hideCurrentMaterialBanner();
    ReproductorSecuencias.liberarListos();

    _tabController.dispose();

    super.dispose();
  }

  /// Avisa con un cartel fijo cuando se pierde la conexión con Firestore: así
  /// el sonidista no cree que no hay pedidos cuando en realidad no le llegan.
  void _vigilarConexion() {
    _conexionSub = FirebaseFirestore.instance
        .collection('salas')
        .doc(widget.codigoSala)
        .collection('miembros')
        .doc(AuthService.currentUser?.uid ?? 'sin-sesion')
        .snapshots(includeMetadataChanges: true)
        .listen((s) {
      final desdeCache = s.metadata.isFromCache;
      if (!desdeCache) _vioServidor = true;
      final sin = mostrarAvisoSinConexion(
          vioServidor: _vioServidor, desdeCache: desdeCache);
      if (sin == _avisoSinConexion || !mounted) return;
      _avisoSinConexion = sin;
      final mensajero = _mensajero = ScaffoldMessenger.of(context);
      if (sin) {
        mensajero.showMaterialBanner(MaterialBanner(
          content: Text(context.l10n.sinConexionAvisoConsola),
          leading: const Icon(Icons.wifi_off),
          actions: [
            TextButton(
                onPressed: mensajero.hideCurrentMaterialBanner,
                child: Text(context.l10n.entendido))
          ],
        ));
      } else {
        mensajero.hideCurrentMaterialBanner();
      }
    }, onError: (_) {});
  }

  /// Cambia las pestañas visibles quedándose, si sigue visible, en la que
  /// se estaba mirando. El aviso sonoro de pedidos nuevos sigue andando
  /// aunque la pestaña de Pedidos esté oculta.
  void _aplicarPestanas(List<PestanaSala> nuevas) {
    if (listEquals(nuevas, _pestanas)) return;
    final actual = _pestanas[_tabController.index];
    final indice = nuevas.indexOf(actual);
    _tabController.dispose();
    setState(() {
      _pestanas = nuevas;
      _tabController = TabController(
          length: nuevas.length,
          vsync: this,
          initialIndex: indice < 0 ? 0 : indice)
        ..addListener(_alCambiarPestana);
    });
  }

  Future<void> _elegirPestanas() async {
    final elegidas = await elegirPestanasSala(context,
        todas: _todasLasPestanas, visibles: _pestanas);
    if (elegidas == null || !mounted) return;
    await PestanasSalaService.guardar('sonidista', elegidas);
    _aplicarPestanas(elegidas);
  }

  /// Swipe hacia arriba en el visor de PDF/cifrado: vuelve a la sala y, si
  /// la pestaña de Pedidos está visible, la muestra.
  void _irAPedidos(Widget visorActual) {
    setState(() => _ultimoVisor = visorActual);

    Navigator.pop(context);

    final pedidos = _pestanas.indexOf(PestanaSala.pedidos);

    if (pedidos >= 0) _tabController.animateTo(pedidos);
  }

  void _manejarSwipeAbajoEnPedidos(PointerUpEvent evento) {
    if (_inicioArrastrePedidos == null || _ultimoVisor == null) return;

    final delta = evento.position - _inicioArrastrePedidos!;

    _inicioArrastrePedidos = null;

    if (delta.dy > 80 && delta.dy.abs() > delta.dx.abs()) {
      Navigator.push(context, MaterialPageRoute(builder: (_) => _ultimoVisor!));
    }
  }

  /// Escucha la misma colección que el StreamBuilder de abajo, pero solo

  /// para detectar altas (DocumentChangeType.added) y disparar la alerta.

  /// El primer snapshot (carga inicial de la sala) no cuenta como "nuevo".

  void _escucharPedidosNuevos() {
    _pedidosSub = FirebaseFirestore.instance
        .collection('salas')
        .doc(widget.codigoSala)
        .collection('pedidos')
        .orderBy('createdAt', descending: true)
        .limit(kMaximoPedidosVisibles)
        .snapshots()
        .listen((snapshot) {
      _ultimosPedidos = snapshot.docs;

      _marcarVistos();

      if (_primerSnapshotPedidos) {
        _primerSnapshotPedidos = false;

        return;
      }

      final nuevos = snapshot.docChanges
          .where((c) => c.type == DocumentChangeType.added)
          .toList();

      if (nuevos.isNotEmpty) {
        final urgente = nuevos.any((c) => c.doc.data()?['urgente'] == true);

        _notificarPedidoNuevo(urgente: urgente);
      }
    });
  }

  void _notificarPedidoNuevo({required bool urgente}) {
    AlertasService.avisar(_alertas, urgente: urgente);

    if (urgente && _alertas.destello) AlertasService.destellar();
  }

  void _alCambiarPestana() {
    if (!_tabController.indexIsChanging) _marcarVistos();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState estado) {
    if (estado == AppLifecycleState.resumed) _marcarVistos();
  }

  /// Marca como "vistos" los pedidos que la consola ya muestra en pantalla
  /// (pestaña de Pedidos a la vista y app en primer plano), para que el
  /// músico sepa que el sonidista los vio.
  Future<void> _marcarVistos() async {
    if (!mounted) return;

    final ciclo = WidgetsBinding.instance.lifecycleState;

    if (ciclo != null && ciclo != AppLifecycleState.resumed) return;

    final pedidos = _pestanas.indexOf(PestanaSala.pedidos);

    if (pedidos < 0 || _tabController.index != pedidos) return;

    final sinVer = _ultimosPedidos.where((d) {
      final m = d.data() as Map<String, dynamic>;

      return m['visto'] != true && m['atendido'] != true;
    }).toList();

    if (sinVer.isEmpty) return;

    try {
      final lote = FirebaseFirestore.instance.batch();

      for (final d in sinVer.take(400)) {
        lote.update(d.reference, {'visto': true});
      }

      await lote.commit();
    } catch (e) {
      debugPrint('No se pudieron marcar los pedidos como vistos: $e');
    }
  }

  Future<void> _abrirAlertas() async {
    await Navigator.push(
        context, MaterialPageRoute(builder: (_) => const AlertasScreen()));

    final c = await AlertasService.cargar();

    if (mounted) setState(() => _alertas = c);
  }

  void _togglePantallaEncendida() {
    setState(() => _pantallaEncendida = !_pantallaEncendida);

    if (_pantallaEncendida) {
      WakelockPlus.enable();
    } else {
      WakelockPlus.disable();
    }
  }

  /// El nombre del sonidista en esta sala (el de la sesión guardada), para que
  /// nadie más entre con el mismo.
  String? _nombreSonidista;

  Future<void> _reservarNombreDelSonidista() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final nombre = prefs.getString('nombre')?.trim() ?? '';
      if (nombre.isEmpty) return;
      _nombreSonidista = nombre;
      await MensajesSalaService.reservarNombre(
          widget.codigoSala, nombre, 'Sonidista');
    } catch (e) {
      debugPrint('No se pudo reservar el nombre del sonidista: $e');
    }
  }

  Future<void> _cerrarSesion(BuildContext context) async {
    final nombre = _nombreSonidista;
    if (nombre != null) {
      await MensajesSalaService.liberarNombre(widget.codigoSala, nombre);
    }
    await borrarSesionDeSala();

    if (!context.mounted) return;

    irAlSalirDeSala(context, volverAMisSalas: widget.volverAMisSalas);
  }

  static const List<Color> _paletaRemitentes = [
    Colors.blue,
    Colors.teal,
    Colors.deepOrange,
    Colors.purple,
    Colors.brown,
    Colors.indigo,
    Colors.pink,
    Colors.green,
  ];

  /// Color determinístico por remitente (nombre + rol), así cada persona

  /// se ve siempre con el mismo color mientras dura la sala.

  Color _colorPorRemitente(String nombre, String rol) {
    final clave = '$nombre|$rol';

    final hash = clave.codeUnits.fold<int>(0, (acc, c) => acc + c);

    return _paletaRemitentes[hash % _paletaRemitentes.length];
  }

  Widget _buildPedidoTile(QueryDocumentSnapshot d) {
    final data = d.data() as Map<String, dynamic>;

    final isAtendido = data['atendido'] ?? false;

    final pedidoTexto = data['pedido'] ?? '';

    final respuestaActual = data['respuesta'] ?? '';

    final esUrgente = data['urgente'] ?? false;

    final nombre = (data['nombre'] ?? '').toString();

    final rol = (data['rol'] ?? '').toString();

    final tile = ListTile(
      tileColor: isAtendido
          ? Colors.transparent
          : (esUrgente
              ? Colors.redAccent.withValues(alpha: 0.12)
              : context.acento.withValues(alpha: 0.05)),
      leading: esUrgente && !isAtendido
          ? const Icon(Icons.warning_amber_rounded, color: Colors.redAccent)
          : CircleAvatar(
              radius: 15,
              backgroundColor: _colorPorRemitente(nombre, rol),
              child: Text(
                nombre.isNotEmpty ? nombre[0].toUpperCase() : '?',
                style: const TextStyle(
                    color: Colors.white,
                    fontSize: 13,
                    fontWeight: FontWeight.bold),
              ),
            ),
      title: Text(
        pedidoTexto,
        style: TextStyle(
          fontWeight: isAtendido ? FontWeight.normal : FontWeight.bold,
          fontSize: 16,
          color: esUrgente && !isAtendido ? Colors.redAccent.shade700 : null,
        ),
      ),
      subtitle: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('$nombre (${rolParaMostrar(context.l10n, rol)})'),
          if (respuestaActual.isNotEmpty)
            Text(context.l10n.tuRespuesta(respuestaActual),
                style: TextStyle(
                    color: context.acento,
                    fontSize: 12,
                    fontWeight: FontWeight.w500)),
        ],
      ),
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          IconButton(
            icon: Icon(
                respuestaActual.isNotEmpty
                    ? Icons.chat
                    : Icons.chat_bubble_outline,
                color: Colors.blue),
            tooltip: context.l10n.responderPrivado,
            onPressed: () => _mostrarDialogoRespuesta(
                context, d.id, pedidoTexto, nombre.isEmpty ? 'Músico' : nombre),
          ),
          IconButton(
            icon: Icon(
                isAtendido ? Icons.check_circle : Icons.radio_button_unchecked,
                color: isAtendido ? Colors.green : Colors.grey),
            tooltip: context.l10n.marcarAtendido,
            onPressed: () async {
              try {
                await d.reference.update({'atendido': !isAtendido});
              } catch (e) {
                if (!mounted) return;
                final yaNoExiste = '$e'.contains('not-found');
                ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                  content: Text(yaNoExiste
                      ? context.l10n.pedidoYaNoExiste
                      : mensajeError(context.l10n, e)),
                ));
              }
            },
          ),
          const SizedBox(width: 16),
          IconButton(
            icon: const Icon(Icons.delete_outline, color: Colors.red),
            tooltip: context.l10n.eliminar,
            onPressed: () async {
              // Se borra enseguida pero se puede deshacer. El pedido se vuelve a
              // leer ANTES de borrarlo: la copia de la pantalla puede estar vieja
              // si otro sonidista lo cambió (ver D-07 en REQUISITOS.md).
              final ref = d.reference;
              final messenger = ScaffoldMessenger.of(context);
              final l = context.l10n;
              Map<String, dynamic> actual = data;
              try {
                final snap = await ref.get();
                if (!snap.exists) {
                  messenger.showSnackBar(
                      SnackBar(content: Text(l.pedidoYaNoExiste)));
                  return;
                }
                actual = (snap.data() as Map<String, dynamic>?) ?? data;
                await ref.delete();
              } catch (e) {
                messenger
                    .showSnackBar(SnackBar(content: Text(mensajeError(l, e))));
                return;
              }
              messenger.hideCurrentSnackBar();
              messenger.showSnackBar(SnackBar(
                content: Text(l.pedidoEliminado),
                duration: const Duration(seconds: 6),
                action: SnackBarAction(
                  label: l.deshacer,
                  onPressed: () async {
                    // Si otro sonidista ya lo volvió a crear, no se pisa.
                    if (!(await ref.get()).exists) await ref.set(actual);
                  },
                ),
              ));
            },
          ),
        ],
      ),
    );

    return esUrgente && !isAtendido ? _UrgentBlink(child: tile) : tile;
  }

  /// Escribirle a todos los de la sala o a una persona, sin esperar un pedido.
  Future<void> _escribirALaSala() async {
    final l = context.l10n;
    final texto = TextEditingController();
    var para = MensajesSalaService.paraTodos;
    final enviado = await showDialog<bool>(
      context: context,
      builder: (c) => StreamBuilder<List<PresenteEnSala>>(
        stream: MensajesSalaService.presentes(widget.codigoSala),
        builder: (c, snap) {
          final presentes = snap.data ?? const <PresenteEnSala>[];
          // Si quien estaba elegido se fue de la lista, se vuelve a "Todos".
          if (para != MensajesSalaService.paraTodos &&
              !presentes.any((p) => p.nombre == para)) {
            para = MensajesSalaService.paraTodos;
          }
          return StatefulBuilder(
            builder: (c, setD) => AlertDialog(
              scrollable: true,
              title: Text(l.escribirALaSala),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  DropdownButtonFormField<String>(
                    initialValue: para,
                    isExpanded: true,
                    decoration: InputDecoration(labelText: l.mensajePara),
                    items: [
                      DropdownMenuItem(
                          value: MensajesSalaService.paraTodos,
                          child: Text(l.mensajeParaTodos)),
                      for (final p in presentes)
                        DropdownMenuItem(
                            value: p.nombre,
                            child: Text(p.rol.isEmpty
                                ? p.nombre
                                : '${p.nombre} (${rolParaMostrar(l, p.rol)})')),
                    ],
                    onChanged: (v) =>
                        setD(() => para = v ?? MensajesSalaService.paraTodos),
                  ),
                  if (presentes.isEmpty)
                    Padding(
                      padding: const EdgeInsets.only(top: 6),
                      child: Text(l.sinOtrosEnLaSala,
                          style: Theme.of(c).textTheme.bodySmall),
                    ),
                  const SizedBox(height: 12),
                  Wrap(
                    spacing: 8,
                    runSpacing: 4,
                    children: [
                      for (final r in respuestasRapidas(l))
                        ActionChip(
                            label: Text(r), onPressed: () => texto.text = r),
                    ],
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: texto,
                    autofocus: true,
                    maxLength: 300,
                    minLines: 1,
                    maxLines: 4,
                    textCapitalization: TextCapitalization.sentences,
                    decoration: InputDecoration(
                      labelText: l.escribirMensaje,
                      border: const OutlineInputBorder(),
                    ),
                  ),
                ],
              ),
              actions: [
                TextButton(
                    onPressed: () => Navigator.pop(c, false),
                    child: Text(l.cancelar)),
                FilledButton(
                    onPressed: () async {
                      if (texto.text.trim().isEmpty) return;
                      try {
                        await MensajesSalaService.enviar(
                            widget.codigoSala, texto.text, para);
                        if (c.mounted) Navigator.pop(c, true);
                      } catch (e) {
                        if (c.mounted) {
                          ScaffoldMessenger.of(c).showSnackBar(
                              SnackBar(content: Text(l.errorGenerico)));
                        }
                      }
                    },
                    child: Text(l.enviar)),
              ],
            ),
          );
        },
      ),
    );
    _soltarDespues([texto]);
    if (enviado == true && mounted) {
      ScaffoldMessenger.of(context)
        ..clearSnackBars()
        ..showSnackBar(SnackBar(content: Text(l.mensajeEnviado)));
    }
  }

  void _mostrarDialogoRespuesta(BuildContext context, String pedidoId,
      String pedidoTexto, String musico) {
    final controller = TextEditingController();

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(context.l10n.responderA(musico),
            style: const TextStyle(fontSize: 16)),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(context.l10n.pedido(pedidoTexto),
                  style: const TextStyle(
                      fontStyle: FontStyle.italic,
                      color: Colors.grey,
                      fontSize: 13)),
              const SizedBox(height: 12),
              Text(context.l10n.respuestasRapidas,
                  style: const TextStyle(fontSize: 12, color: Colors.grey)),
              const SizedBox(height: 6),
              Wrap(
                spacing: 8,
                runSpacing: 4,
                children: [
                  for (final r in respuestasRapidas(context.l10n))
                    ActionChip(
                      label: Text(r),
                      onPressed: () async {
                        await FirestoreService.responderPedido(
                            widget.codigoSala, pedidoId, r);

                        if (context.mounted) Navigator.pop(context);
                      },
                    ),
                ],
              ),
              const SizedBox(height: 12),
              TextField(
                controller: controller,
                decoration: InputDecoration(
                  labelText: context.l10n.escribirRespuestaPrivada,
                  border: const OutlineInputBorder(),
                ),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context),
              child: Text(context.l10n.cancelar)),
          TextButton(
            onPressed: () async {
              if (controller.text.trim().isNotEmpty) {
                await FirestoreService.responderPedido(
                    widget.codigoSala, pedidoId, controller.text.trim());
              }

              if (context.mounted) Navigator.pop(context);
            },
            child: Text(context.l10n.enviar),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBarAtras(
        // Dos líneas ("Consola" arriba, el PIN abajo): en un celular no entra
        // "Consola: PIN" en una sola línea con los cuatro íconos de la derecha.
        title: InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: () => mostrarCompartirSala(context, widget.codigoSala),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                context.l10n
                    .consola2('')
                    .replaceAll(RegExp(r'\s*[:：]\s*$'), '')
                    .trim(),
                style: TextStyle(
                    fontSize: 12,
                    color: Theme.of(context).colorScheme.onSurfaceVariant),
              ),
              FittedBox(
                fit: BoxFit.scaleDown,
                alignment: AlignmentDirectional.centerStart,
                child: Text(
                  widget.codigoSala,
                  maxLines: 1,
                  style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      letterSpacing: 1),
                ),
              ),
            ],
          ),
        ),

        leading: IconButton(
          icon: const Icon(Icons.exit_to_app),
          tooltip: context.l10n.salirDeLaSala,
          onPressed: () async {
            if (await confirmarSalidaSala(context) && context.mounted) {
              _cerrarSesion(context);
            }
          },
        ),

        actions: [
          IconButton(
              icon: const Icon(Icons.delete_sweep, color: Colors.redAccent),
              tooltip: context.l10n.borrarTodosLosPedidos,
              onPressed: () async {
                final confirm = await showDialog<bool>(
                    context: context,
                    builder: (c) => AlertDialog(
                            scrollable: true,
                            title: Text(context.l10n.borrarTodo),
                            actions: [
                              TextButton(
                                  onPressed: () => Navigator.pop(c, false),
                                  child: Text(context.l10n.no)),
                              TextButton(
                                  onPressed: () => Navigator.pop(c, true),
                                  child: Text(context.l10n.si)),
                            ]));

                if (confirm == true) {
                  await FirestoreService.borrarTodo(widget.codigoSala);
                }
              }),
          IconButton(
            icon: Icon(
                _pantallaEncendida ? Icons.lightbulb : Icons.lightbulb_outline),
            tooltip: _pantallaEncendida
                ? context.l10n.pantallaSiempreEncendidaActivado
                : context.l10n.pantallaSiempreEncendidaDesactivado,
            onPressed: _togglePantallaEncendida,
          ),
          PopupMenuButton<String>(
            tooltip: context.l10n.masOpciones,
            onSelected: (v) {
              switch (v) {
                case 'compartir':
                  mostrarCompartirSala(context, widget.codigoSala);
                case 'alertas':
                  _abrirAlertas();
                case 'show':
                  ModoShow.activar();
                case 'agrupar':
                  setState(() => _agruparPorRol = !_agruparPorRol);
                case 'pestanas':
                  _elegirPestanas();
                case 'escribir':
                  _escribirALaSala();
                case 'ayuda':
                  mostrarAyuda(context, ayudaConsola(context.l10n));
              }
            },
            itemBuilder: (c) => [
              PopupMenuItem(
                  value: 'compartir',
                  child: Row(children: [
                    const Icon(Icons.qr_code_2, size: 20),
                    const SizedBox(width: 12),
                    Text(c.l10n.compartirSalaTitulo),
                  ])),
              PopupMenuItem(value: 'alertas', child: Text(c.l10n.alertas)),
              PopupMenuItem(value: 'show', child: Text(c.l10n.modoShow)),
              PopupMenuItem(
                  value: 'agrupar',
                  child: Text(_agruparPorRol
                      ? c.l10n.agrupadoPorRolActivado
                      : c.l10n.verAgrupadoPorRol)),
              PopupMenuItem(
                  value: 'pestanas', child: Text(c.l10n.elegirQueVerEnLa)),
              PopupMenuItem(
                  value: 'escribir', child: Text(c.l10n.escribirALaSala)),
              PopupMenuItem(
                  value: 'ayuda', child: Text(c.l10n.ayudaDeEstaPantalla)),
            ],
          ),
          const BloqueoSalida(),
        ],

        // Con una sola pestaña elegida no hace falta la barra.
        bottom: (_pestanas.length < 2 || esSalaAncha(context, _pestanas))
            ? null
            : TabBar(
                controller: _tabController,
                isScrollable: pestanasApretadas(context, _pestanas.length),
                tabAlignment: pestanasApretadas(context, _pestanas.length)
                    ? TabAlignment.center
                    : null,
                tabs: [
                  for (final p in _pestanas) Tab(text: p.etiqueta(context.l10n))
                ],
              ),
      ),
      floatingActionButton: ListenableBuilder(
        listenable: _tabController,
        builder: (context, _) {
          final iPedidos = _pestanas.indexOf(PestanaSala.pedidos);
          final enPedidos = iPedidos >= 0 &&
              (esSalaAncha(context, _pestanas) ||
                  _tabController.index == iPedidos);
          final visor = botonVolverAlVisor(
              visor: _ultimoVisor,
              controlador: _tabController,
              pestanas: _pestanas);
          if (!enPedidos) return visor ?? const SizedBox.shrink();
          return Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              if (visor != null) ...[visor, const SizedBox(height: 10)],
              FloatingActionButton(
                heroTag: 'escribir_a_la_sala',
                tooltip: context.l10n.escribirALaSala,
                onPressed: _escribirALaSala,
                child: const Icon(Icons.chat_bubble_outline),
              ),
            ],
          );
        },
      ),
      body: AvisoEscenarioDeSala(
        codigoSala: widget.codigoSala,
        pestanaOculta:
            _pestanasCargadas && !_pestanas.contains(PestanaSala.escenario),
        alVer: _verEscenario,
        child: cuerpoDeSala(
          context: context,
          controller: _tabController,
          pestanas: _pestanas,
          contenido: _contenidoDePestanas({
            PestanaSala.pedidos: ConBotonVolverAlVisor(
              visor: _ultimoVisor,
              arriba: TarjetaTemaActual(codigoSala: widget.codigoSala),
              child: Listener(
                onPointerDown: (e) => _inicioArrastrePedidos = e.position,
                onPointerUp: _manejarSwipeAbajoEnPedidos,
                child: StreamBuilder<QuerySnapshot>(
                  stream: FirebaseFirestore.instance
                      .collection('salas')
                      .doc(widget.codigoSala)
                      .collection('pedidos')
                      .orderBy('createdAt', descending: true)
                      .limit(kMaximoPedidosVisibles)
                      .snapshots(),
                  builder: (context, snapshot) {
                    if (snapshot.hasError) {
                      return Center(
                          child: Text(context.l10n
                              .errorDeConexion('${snapshot.error}')));
                    }

                    if (!snapshot.hasData) {
                      return const Center(child: CircularProgressIndicator());
                    }

                    final docs = snapshot.data!.docs;

                    if (docs.isEmpty) {
                      return Center(child: Text(context.l10n.esperandoPedidos));
                    }

                    if (!_agruparPorRol) {
                      return ListView.separated(
                        itemCount: docs.length,
                        separatorBuilder: (_, __) => const Divider(height: 1),
                        itemBuilder: (context, i) => _buildPedidoTile(docs[i]),
                      );
                    }

                    final grupos = <String, List<QueryDocumentSnapshot>>{};

                    for (final d in docs) {
                      final rol =
                          ((d.data() as Map<String, dynamic>)['rol'] ?? 'Otro')
                              .toString();

                      grupos.putIfAbsent(rol, () => []).add(d);
                    }

                    final rolesOrdenados = grupos.keys.toList()..sort();

                    return ListView(
                      children: [
                        for (final rol in rolesOrdenados) ...[
                          Container(
                            width: double.infinity,
                            color: _colorPorRemitente(rol, rol)
                                .withValues(alpha: 0.15),
                            padding: const EdgeInsets.symmetric(
                                horizontal: 12, vertical: 6),
                            child: Text(
                              '${rolParaMostrar(context.l10n, rol)} (${grupos[rol]!.length})',
                              style: const TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 12,
                                  letterSpacing: 1),
                            ),
                          ),
                          for (final d in grupos[rol]!) _buildPedidoTile(d),
                        ],
                      ],
                    );
                  },
                ),
              ),
            ),
            PestanaSala.historial: StreamBuilder<QuerySnapshot>(
              stream: FirebaseFirestore.instance
                  .collection('salas')
                  .doc(widget.codigoSala)
                  .collection('pedidos')
                  .where('atendido', isEqualTo: true)
                  // Solo los últimos: sin tope, cada pedido atendido nuevo
                  // releía todo el historial. Usa el índice (atendido,
                  // createdAt desc) de firestore.indexes.json.
                  .orderBy('createdAt', descending: true)
                  .limit(kMaximoPedidosVisibles)
                  .snapshots(),
              builder: (context, snapshot) {
                if (snapshot.hasError) {
                  return Center(
                      child: Text(
                          context.l10n.errorDeConexion('${snapshot.error}')));
                }

                if (!snapshot.hasData) {
                  return const Center(child: CircularProgressIndicator());
                }

                final docs = snapshot.data!.docs.toList()
                  ..sort((a, b) {
                    final ta = (a.data() as Map<String, dynamic>)['createdAt']
                        as Timestamp?;

                    final tb = (b.data() as Map<String, dynamic>)['createdAt']
                        as Timestamp?;

                    if (ta == null || tb == null) return 0;

                    return tb.compareTo(ta);
                  });

                if (docs.isEmpty) {
                  return Center(
                      child: Text(context.l10n.todaviaNoAtendisteNingunPedido,
                          style: const TextStyle(color: Colors.grey)));
                }

                return ListView.separated(
                  itemCount: docs.length,
                  separatorBuilder: (_, __) => const Divider(height: 1),
                  itemBuilder: (context, i) {
                    final data = docs[i].data() as Map<String, dynamic>;

                    final respuestaActual = data['respuesta'] ?? '';

                    return ListTile(
                      leading:
                          const Icon(Icons.check_circle, color: Colors.green),
                      title: Text('${data['pedido']}',
                          style: const TextStyle(
                              decoration: TextDecoration.lineThrough)),
                      subtitle: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                              '${data['nombre']} (${rolParaMostrar(context.l10n, '${data['rol']}')})'),
                          if (respuestaActual.isNotEmpty)
                            Text(context.l10n.tuRespuesta(respuestaActual),
                                style: TextStyle(
                                    color: context.acento,
                                    fontSize: 12,
                                    fontWeight: FontWeight.w500)),
                        ],
                      ),
                    );
                  },
                );
              },
            ),
            PestanaSala.setlist: SetlistTab(
              codigoSala: widget.codigoSala,
              nombreUsuario: 'Sonidista',
              onIrAPedidos: _irAPedidos,
              esSonidista: true,
            ),
            PestanaSala.secuencias: SecuenciasTab(
              codigoSala: widget.codigoSala,
              nombreUsuario: 'Sonidista',
              esSonidista: true,
            ),
            PestanaSala.escenario: EscenarioTab(codigoSala: widget.codigoSala),
          }),
        ),
      ),
    );
  }

  /// El contenido de las pestañas elegidas, en orden.
  List<Widget> _contenidoDePestanas(Map<PestanaSala, Widget> contenido) =>
      [for (final p in _pestanas) contenido[p]!];
}

// =====================================================================
// CRONOGRAMA DE GRUPOS (19-nov-2026)
//
// Un grupo (una iglesia, una banda) arma un cronograma por fechas: en cada
// fecha, una lista de personas con las columnas que ese grupo definió
// (quién dirige, qué canal de la consola, qué instrumento, lo que haga falta).
// El líder y los editores arman; los integrantes (identificados por su correo
// de Google) lo ven entero o "solo lo mío".
//
// Datos: ver los comentarios de firestore.rules (colección grupos/ y
// acceso_grupos/). Los correos de los integrantes los ven solo los editores.
// Las pruebas de la lógica pura están en test/logica_pura_test.dart.
// =====================================================================

/// Qué tipo de dato lleva una columna. [persona] y [canal] son los que la app
/// entiende (para "solo lo mío" y para los avisos); el resto es libre.
enum TipoColumna { persona, canal, siNo, texto, numero, hora, lista }

TipoColumna tipoColumnaDe(Object? s) {
  for (final t in TipoColumna.values) {
    if (t.name == s) return t;
  }
  return TipoColumna.texto;
}

String _idCorto([int largo = 8]) {
  const alfabeto = 'abcdefghijkmnpqrstuvwxyz23456789';
  final r = Random.secure();
  return List.generate(largo, (_) => alfabeto[r.nextInt(alfabeto.length)])
      .join();
}

Map<String, dynamic> _mapaDe(Object? o) =>
    o is Map ? Map<String, dynamic>.from(o) : <String, dynamic>{};

class ColumnaCronograma {
  final String id;
  final String nombre;
  final TipoColumna tipo;

  /// Si la ven todos los integrantes. Las que no, solo las ve quien edita.
  final bool visible;
  final List<String> opciones;

  const ColumnaCronograma({
    required this.id,
    required this.nombre,
    required this.tipo,
    this.visible = true,
    this.opciones = const [],
  });

  factory ColumnaCronograma.nueva(String nombre, TipoColumna tipo,
          {bool visible = true, List<String> opciones = const []}) =>
      ColumnaCronograma(
          id: _idCorto(),
          nombre: nombre,
          tipo: tipo,
          visible: visible,
          opciones: opciones);

  factory ColumnaCronograma.deMapa(Map<String, dynamic> m) => ColumnaCronograma(
        id: m['id'] as String? ?? _idCorto(),
        nombre: m['nombre'] as String? ?? '',
        tipo: tipoColumnaDe(m['tipo']),
        visible: m['visible'] != false,
        opciones: [
          for (final o in (m['opciones'] as List? ?? const [])) o.toString()
        ],
      );

  Map<String, dynamic> aMapa() => {
        'id': id,
        'nombre': nombre,
        'tipo': tipo.name,
        'visible': visible,
        'opciones': opciones,
      };

  ColumnaCronograma copiar(
          {String? nombre,
          TipoColumna? tipo,
          bool? visible,
          List<String>? opciones}) =>
      ColumnaCronograma(
        id: id,
        nombre: nombre ?? this.nombre,
        tipo: tipo ?? this.tipo,
        visible: visible ?? this.visible,
        opciones: opciones ?? this.opciones,
      );
}

class TipoReunionGrupo {
  final String id;
  final String nombre;
  const TipoReunionGrupo({required this.id, required this.nombre});

  factory TipoReunionGrupo.deMapa(Map<String, dynamic> m) => TipoReunionGrupo(
      id: m['id'] as String? ?? _idCorto(),
      nombre: m['nombre'] as String? ?? '');

  Map<String, dynamic> aMapa() => {'id': id, 'nombre': nombre};
}

class GrupoCronograma {
  final String id;
  final String nombre;
  final String duenoUid;

  /// Correos (en minúsculas) de quienes pueden editar, además del dueño.
  final List<String> editores;
  final List<ColumnaCronograma> columnas;
  final List<TipoReunionGrupo> tipos;
  final String aviso;

  /// Si cada fecha ofrece su sala a quienes figuran en ella. Lo decide quien
  /// creó el cronograma; apagado de entrada.
  final bool salasAutomaticas;

  const GrupoCronograma({
    required this.id,
    required this.nombre,
    required this.duenoUid,
    this.editores = const [],
    this.columnas = const [],
    this.tipos = const [],
    this.aviso = '',
    this.salasAutomaticas = false,
  });

  factory GrupoCronograma.deDatos(String id, Map<String, dynamic> d) =>
      GrupoCronograma(
        id: id,
        nombre: d['nombre'] as String? ?? '',
        duenoUid: d['duenoUid'] as String? ?? '',
        editores: [
          for (final e in (d['editores'] as List? ?? const [])) e.toString()
        ],
        columnas: [
          for (final c in (d['columnas'] as List? ?? const []))
            ColumnaCronograma.deMapa(_mapaDe(c))
        ],
        tipos: [
          for (final t in (d['tiposReunion'] as List? ?? const []))
            TipoReunionGrupo.deMapa(_mapaDe(t))
        ],
        aviso: d['aviso'] as String? ?? '',
        salasAutomaticas: d['salasAutomaticas'] == true,
      );

  bool esDueno(String uid) => duenoUid == uid;

  bool puedeEditar(String uid, String? correo) =>
      esDueno(uid) ||
      (correo != null && editores.contains(correo.trim().toLowerCase()));

  GrupoCronograma copiar({
    String? nombre,
    List<String>? editores,
    List<ColumnaCronograma>? columnas,
    List<TipoReunionGrupo>? tipos,
    String? aviso,
    bool? salasAutomaticas,
  }) =>
      GrupoCronograma(
        id: id,
        nombre: nombre ?? this.nombre,
        duenoUid: duenoUid,
        editores: editores ?? this.editores,
        columnas: columnas ?? this.columnas,
        tipos: tipos ?? this.tipos,
        aviso: aviso ?? this.aviso,
        salasAutomaticas: salasAutomaticas ?? this.salasAutomaticas,
      );
}

class IntegranteGrupo {
  final String id;
  final String nombre;

  /// Solo lo conocen los editores; para los demás es ''.
  final String correo;
  final int orden;
  const IntegranteGrupo(
      {required this.id,
      required this.nombre,
      this.correo = '',
      this.orden = 0});
}

class FilaCronograma {
  final String id;
  final Map<String, dynamic> valores;
  FilaCronograma({String? id, Map<String, dynamic>? valores})
      : id = id ?? _idCorto(6),
        valores = valores ?? <String, dynamic>{};

  factory FilaCronograma.deMapa(Map<String, dynamic> m) =>
      FilaCronograma(id: m['id'] as String?, valores: _mapaDe(m['v']));

  Map<String, dynamic> aMapa() => {'id': id, 'v': valores};
}

class ReunionCronograma {
  final String id;

  /// Fecha como 'AAAA-MM-DD': así se ordena y se filtra por mes como texto.
  final String fecha;
  final String tipoId;
  final String nota;
  final List<FilaCronograma> filas;

  /// Si es true, solo quienes figuran en esta fecha (y quienes editan) la
  /// pueden abrir; los demás ven que hay reunión, pero no el detalle.
  final bool soloParticipantes;

  /// Si es true, el mes de esta fecha es solo para quienes figuran en alguna
  /// fecha de ese mes: los demás ven el mes pero no lo pueden abrir. Se guarda
  /// en todas las fechas del mes.
  final bool soloDelMes;
  const ReunionCronograma({
    required this.id,
    required this.fecha,
    this.tipoId = '',
    this.nota = '',
    this.filas = const [],
    this.soloParticipantes = false,
    this.soloDelMes = false,
  });

  factory ReunionCronograma.deDatos(String id, Map<String, dynamic> d) =>
      ReunionCronograma(
        id: id,
        fecha: d['fecha'] as String? ?? '',
        tipoId: d['tipoId'] as String? ?? '',
        nota: d['nota'] as String? ?? '',
        filas: [
          for (final f in (d['filas'] as List? ?? const []))
            FilaCronograma.deMapa(_mapaDe(f))
        ],
        soloParticipantes: d['soloParticipantes'] == true,
        soloDelMes: d['soloDelMes'] == true,
      );
}

// --- Lógica pura del cronograma ---

String fechaIso(DateTime d) =>
    '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

/// Lee 'AAAA-MM-DD'; devuelve null si no es una fecha real.
DateTime? fechaDesdeIso(String s) {
  final m = RegExp(r'^(\d{4})-(\d{2})-(\d{2})$').firstMatch(s);
  if (m == null) return null;
  final a = int.parse(m.group(1)!);
  final me = int.parse(m.group(2)!);
  final d = int.parse(m.group(3)!);
  final f = DateTime(a, me, d);
  if (f.year != a || f.month != me || f.day != d) return null;
  return f;
}

/// Las fechas de una repetición semanal: la inicial y `semanasMas` más, cada 7
/// días (calendario, no horas: no se corre con el cambio de hora).
List<DateTime> fechasSemanales(DateTime inicio, int semanasMas) => [
      for (var i = 0; i <= semanasMas.clamp(0, 52); i++)
        DateTime(inicio.year, inicio.month, inicio.day + 7 * i)
    ];

/// Copia las filas con identificadores nuevos (para que cada fecha tenga las
/// suyas) y los mismos valores.
List<FilaCronograma> copiarFilas(List<FilaCronograma> filas) => [
      for (final f in filas) FilaCronograma(valores: {...f.valores})
    ];

/// Texto en minúsculas y sin tildes, para comparar nombres.
String _simplificar(String s) {
  const de = 'áàäâãéèëêíìïîóòöôõúùüûñç';
  const a = 'aaaaaeeeeiiiiooooouuuunc';
  final b = StringBuffer();
  for (final r in s.toLowerCase().runes) {
    final ch = String.fromCharCode(r);
    final i = de.indexOf(ch);
    b.write(i >= 0 ? a[i] : ch);
  }
  return b.toString().trim();
}

/// El tipo de reunión que corresponde a un día de la semana ("sábado"), si el
/// grupo tiene uno con ese nombre ("Sábado", "Sáb" o "Sábado noche"); si no, ''.
String tipoParaDia(String nombreDia, List<TipoReunionGrupo> tipos) {
  final d = _simplificar(nombreDia);
  if (d.length < 3) return '';
  for (final t in tipos) {
    final n = _simplificar(t.nombre);
    if (n.length < 3) continue;
    if (d.startsWith(n) || n.contains(d)) return t.id;
  }
  return '';
}

const List<Color> _coloresTipo = [
  Color(0xFF26C6DA),
  Color(0xFFFFB74D),
  Color(0xFFBA68C8),
  Color(0xFFF06292),
  Color(0xFFAED581),
  Color(0xFF64B5F6),
];

/// El color de la etiqueta de un tipo de reunión, según su lugar en la lista.
Color colorDeTipo(int indice) =>
    _coloresTipo[indice.abs() % _coloresTipo.length];

/// Una persona de una fecha en una sola línea: "Rocío ★ · 1" (estrella si es
/// un sí/no verdadero; después, canales y demás columnas).
String resumenFila(List<ColumnaCronograma> columnas,
    Map<String, String> nombres, FilaCronograma f) {
  final colPersona = columnaDePersona(columnas);
  var s = colPersona == null ? '' : (nombres[f.valores[colPersona]] ?? '—');
  final otros = <String>[];
  for (final c in columnas) {
    if (c.tipo == TipoColumna.persona) continue;
    final t = valorComoTexto(c, f.valores[c.id]);
    if (t.isEmpty) continue;
    if (c.tipo == TipoColumna.siNo) {
      s += ' ★';
    } else if (c.tipo == TipoColumna.canal || c.tipo == TipoColumna.lista) {
      otros.add(t);
    } else {
      otros.add('${c.nombre}: $t');
    }
  }
  if (otros.isNotEmpty) s += ' · ${otros.join(' · ')}';
  return s.trim();
}

/// Cuántos meses después del día de la reunión se borra sola la fecha.
const int kMesesDeVidaDeUnaFecha = 4;

/// La fecha [d] más [meses] meses; si el día no existe en ese mes (31 de
/// octubre + 4 meses = "31 de febrero") queda en el último día del mes.
DateTime fechaMasMeses(DateTime d, int meses) {
  final total = d.year * 12 + (d.month - 1) + meses;
  final anio = total ~/ 12;
  final mes = total % 12 + 1;
  final ultimo = DateTime(anio, mes + 1, 0).day;
  return DateTime(anio, mes, d.day > ultimo ? ultimo : d.day);
}

/// Cuándo vence la reunión del día [fechaIso] ('AAAA-MM-DD'), o null si la
/// fecha no es válida. Firestore la borra sola desde ese momento.
DateTime? vencimientoDeFecha(String fechaIso,
    {int meses = kMesesDeVidaDeUnaFecha}) {
  final f = fechaDesdeIso(fechaIso);
  return f == null ? null : fechaMasMeses(f, meses);
}

/// El correo en minúsculas y sin espacios, o null si no parece un correo.
String? normalizarCorreo(String s) {
  final c = s.trim().toLowerCase();
  if (c.length > 200) return null;
  return RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$').hasMatch(c) ? c : null;
}

int _distanciaEdicion(String a, String b) {
  var previa = List<int>.generate(b.length + 1, (j) => j);
  for (var i = 1; i <= a.length; i++) {
    final actual = List<int>.filled(b.length + 1, 0)..[0] = i;
    for (var j = 1; j <= b.length; j++) {
      final costo = a[i - 1] == b[j - 1] ? 0 : 1;
      actual[j] = [previa[j] + 1, actual[j - 1] + 1, previa[j - 1] + costo]
          .reduce((x, y) => x < y ? x : y);
    }
    previa = actual;
  }
  return previa[b.length];
}

/// Dominios de correo muy usados, para avisar de errores de tipeo.
const List<String> _dominiosComunes = [
  'gmail.com',
  'hotmail.com',
  'outlook.com',
  'yahoo.com',
  'icloud.com',
  'live.com',
  'yahoo.com.ar',
  'hotmail.com.ar',
];

/// Si el correo parece tener mal escrito un dominio conocido ("gmial.com",
/// "gmail.con", "hotmial.com"), devuelve el correo corregido; si no, null.
/// Solo sugiere; la persona decide.
String? sugerirCorreo(String correo) {
  final norm = normalizarCorreo(correo);
  if (norm == null) return null;
  final arroba = norm.lastIndexOf('@');
  final dominio = norm.substring(arroba + 1);
  if (_dominiosComunes.contains(dominio)) return null;
  String? mejor;
  var mejorD = 3;
  for (final d in _dominiosComunes) {
    final dist = _distanciaEdicion(dominio, d);
    if (dist < mejorD && dist <= 2 && (dominio.length - d.length).abs() <= 2) {
      mejorD = dist;
      mejor = d;
    }
  }
  return mejor == null ? null : '${norm.substring(0, arroba)}@$mejor';
}

/// "5 guitarra, 6 talkback" -> [{n: 5, e: 'guitarra'}, {n: 6, e: 'talkback'}].
/// Lo que no empieza con un número se ignora.
List<Map<String, dynamic>> parsearCanales(String texto) {
  final salida = <Map<String, dynamic>>[];
  for (final trozo in texto.split(RegExp(r'[,;\n]'))) {
    final m = RegExp(r'^\s*(\d{1,3})\s*(.*?)\s*$').firstMatch(trozo);
    if (m == null) continue;
    final n = int.parse(m.group(1)!);
    if (n < 1) continue;
    salida.add({'n': n, 'e': m.group(2) ?? ''});
  }
  return salida;
}

String formatearCanales(Object? valor) {
  if (valor is! List) return '';
  final partes = <String>[];
  for (final c in valor) {
    final m = _mapaDe(c);
    final n = m['n'];
    if (n == null) continue;
    final e = (m['e'] as String? ?? '').trim();
    partes.add(e.isEmpty ? '$n' : '$n $e');
  }
  return partes.join(', ');
}

List<int> numerosDeCanales(Object? valor) {
  if (valor is! List) return const [];
  return [
    for (final c in valor)
      if (_mapaDe(c)['n'] is int) _mapaDe(c)['n'] as int
  ];
}

/// Los instrumentos que se ofrecen en una fila de canal: las opciones de la
/// propia columna de canal o, si no tiene, las de la primera columna de lista
/// (grupos creados antes de que el canal llevara su instrumento).
List<String> instrumentosParaCanal(
    ColumnaCronograma canal, List<ColumnaCronograma> columnas) {
  if (canal.opciones.isNotEmpty) return canal.opciones;
  for (final c in columnas) {
    if (c.tipo == TipoColumna.lista && c.opciones.isNotEmpty) return c.opciones;
  }
  return const [];
}

/// Deja una lista de canales lista para guardar: sin filas sin número y
/// ordenada por número. Los números repetidos NO se descartan (se perdería lo
/// que la persona escribió): la pantalla los marca con el aviso de canal
/// repetido y ella decide.
List<Map<String, dynamic>> normalizarCanales(
    Iterable<Map<String, dynamic>> filas) {
  final validas = <Map<String, dynamic>>[];
  for (final f in filas) {
    final n = f['n'];
    if (n is! int || n < 1 || n > 999) continue;
    validas.add({'n': n, 'e': (f['e'] as String? ?? '').trim()});
  }
  // El orden de Dart no es estable: se desempata por el orden de carga.
  final indices = List<int>.generate(validas.length, (i) => i)
    ..sort((x, y) {
      final c = (validas[x]['n'] as int).compareTo(validas[y]['n'] as int);
      return c != 0 ? c : x.compareTo(y);
    });
  return [for (final i in indices) validas[i]];
}

enum TipoAviso { personaRepetida, canalRepetido, filaSinPersona }

class AvisoCronograma {
  final TipoAviso tipo;

  /// El nombre de la persona o el número de canal al que se refiere.
  final String detalle;
  const AvisoCronograma(this.tipo, [this.detalle = '']);
}

/// La primera columna de tipo persona (la que dice "quién").
String? columnaDePersona(List<ColumnaCronograma> columnas) {
  for (final c in columnas) {
    if (c.tipo == TipoColumna.persona) return c.id;
  }
  return null;
}

/// Errores comunes al armar una fecha: la misma persona dos veces, un canal
/// repetido o una fila con datos pero sin persona. [nombres] traduce el id de
/// cada integrante a su nombre.
List<AvisoCronograma> avisosDeFilas(List<ColumnaCronograma> columnas,
    List<FilaCronograma> filas, Map<String, String> nombres) {
  final avisos = <AvisoCronograma>[];
  final colPersona = columnaDePersona(columnas);
  if (colPersona != null) {
    final vistas = <String>{};
    final yaAvisadas = <String>{};
    for (final f in filas) {
      final p = f.valores[colPersona] as String? ?? '';
      final hayOtrosDatos = f.valores.entries.any((e) =>
          e.key != colPersona &&
          e.value != null &&
          e.value != '' &&
          e.value != false &&
          !(e.value is List && (e.value as List).isEmpty));
      if (p.isEmpty) {
        if (hayOtrosDatos) {
          avisos.add(const AvisoCronograma(TipoAviso.filaSinPersona));
        }
        continue;
      }
      if (!vistas.add(p) && yaAvisadas.add(p)) {
        avisos.add(AvisoCronograma(TipoAviso.personaRepetida, nombres[p] ?? p));
      }
    }
  }
  final colsCanal = [
    for (final c in columnas)
      if (c.tipo == TipoColumna.canal) c.id
  ];
  if (colsCanal.isNotEmpty) {
    final vistos = <int>{};
    final yaAvisados = <int>{};
    for (final f in filas) {
      for (final cid in colsCanal) {
        for (final n in numerosDeCanales(f.valores[cid])) {
          if (!vistos.add(n) && yaAvisados.add(n)) {
            avisos.add(AvisoCronograma(TipoAviso.canalRepetido, '$n'));
          }
        }
      }
    }
  }
  return avisos;
}

/// True si la persona [integranteId] figura en alguna fila de la reunión.
bool reunionIncluye(
    ReunionCronograma r, String? colPersona, String integranteId) {
  if (colPersona == null) return false;
  return r.filas.any((f) => f.valores[colPersona] == integranteId);
}

/// ¿Esta persona puede abrir la fecha? Sí si no es "solo participantes", si
/// edita el grupo, o si figura en alguna fila de esa fecha.
bool puedeAbrirReunion(ReunionCronograma r,
    {required bool puedeEditar,
    required String? colPersona,
    required String? miIntegrante}) {
  if (!r.soloParticipantes || puedeEditar) return true;
  if (miIntegrante == null) return false;
  return reunionIncluye(r, colPersona, miIntegrante);
}

/// True si el mes tiene fechas y todas llevan la marca de "mes solo para
/// quienes figuran en él".
bool mesSoloDelMes(List<ReunionCronograma> rs) =>
    rs.isNotEmpty && rs.every((r) => r.soloDelMes);

/// ¿Este mes está cerrado para esta persona? Lo está si el mes es "solo para
/// quienes figuran" y ella no figura en ninguna de sus fechas (y no edita).
/// Quien figura en alguna fecha ve el mes entero.
bool mesBloqueadoPara(List<ReunionCronograma> mes,
    {required bool puedeEditar,
    required String? colPersona,
    required String? miIntegrante}) {
  if (puedeEditar || !mes.any((r) => r.soloDelMes)) return false;
  if (miIntegrante == null) return true;
  return !mes.any((r) => reunionIncluye(r, colPersona, miIntegrante));
}

/// Reuniones ordenadas por fecha.
List<ReunionCronograma> ordenarReuniones(Iterable<ReunionCronograma> rs) {
  final lista = rs.toList();
  lista.sort((a, b) {
    final c = a.fecha.compareTo(b.fecha);
    return c != 0 ? c : a.id.compareTo(b.id);
  });
  return lista;
}

/// "Solo lo mío": las reuniones donde figura [integranteId].
List<ReunionCronograma> soloLasDe(List<ReunionCronograma> rs,
    List<ColumnaCronograma> columnas, String integranteId) {
  final col = columnaDePersona(columnas);
  return [
    for (final r in rs)
      if (reunionIncluye(r, col, integranteId)) r
  ];
}

// --- Salas de las fechas ---

/// El código de la sala de una fecha. Se calcula a partir del grupo y de la
/// fecha (identificadores al azar que solo leen quienes tienen acceso al
/// grupo): no hay que guardarlo, las fechas ya cargadas también tienen sala y
/// cambiar el día no la pierde. Mismo formato que [generarCodigoSala].
String codigoDeSalaDeFecha(String grupoId, String reunionId) {
  const alfabeto = '23456789ABCDEFGHJKMNPQRSTUVWXYZ';
  final huella =
      sha256.convert(utf8.encode('sala-cronograma|$grupoId|$reunionId')).bytes;
  return [for (var i = 0; i < 8; i++) alfabeto[huella[i] % alfabeto.length]]
      .join();
}

/// ¿Se le ofrece a esta persona la sala de la fecha? Solo si el cronograma
/// tiene las salas activadas y ella figura en la fecha o edita el grupo.
bool ofreceSalaDeFecha(GrupoCronograma g, ReunionCronograma r,
    {required bool puedeEditar, required String? miIntegrante}) {
  if (!g.salasAutomaticas) return false;
  if (puedeEditar) return true;
  if (miIntegrante == null) return false;
  return reunionIncluye(r, columnaDePersona(g.columnas), miIntegrante);
}

final RegExp _columnaDeRol =
    RegExp(r'\b(?:rol|role|ruolo|funcao|funcion|tarea|task|instrumento)\b');

/// Con qué rol entraría a la sala según lo que dice su fila de la fecha:
/// 'Sonidista' si figura en sonido, su instrumento o tarea si la hay, o
/// 'Músico'. Vacío si no figura en la fecha. La persona puede cambiarlo.
String rolEnFecha(ReunionCronograma r, List<ColumnaCronograma> columnas,
    String? miIntegrante) {
  final colPersona = columnaDePersona(columnas);
  if (colPersona == null || miIntegrante == null) return '';
  final mias = [
    for (final f in r.filas)
      if (f.valores[colPersona] == miIntegrante) f
  ];
  if (mias.isEmpty) return '';
  final marcas = <String>[];
  final funciones = <String>[];
  for (final f in mias) {
    for (final c in columnas) {
      if (!c.visible) continue;
      final v = f.valores[c.id];
      switch (c.tipo) {
        case TipoColumna.canal:
          if (v is List) {
            for (final x in v) {
              final e = (_mapaDe(x)['e'] as String? ?? '').trim();
              if (e.isNotEmpty) funciones.add(e);
            }
          }
        case TipoColumna.lista:
          final s = (v as String? ?? '').trim();
          if (s.isNotEmpty) funciones.add(s);
        case TipoColumna.texto:
          final s = (v as String? ?? '').trim();
          if (s.isNotEmpty && _columnaDeRol.hasMatch(_simplificar(c.nombre))) {
            funciones.add(s);
          }
        case TipoColumna.siNo:
          if (v == true) marcas.add(c.nombre);
        default:
          break;
      }
    }
  }
  for (final s in [...funciones, ...marcas]) {
    if (esRolSonidista(s)) return 'Sonidista';
    if (esRolSonidoAmbiguo(s)) return s;
  }
  if (funciones.isEmpty) return 'Músico';
  final primera = funciones.first;
  return primera.length > 60 ? primera.substring(0, 60) : primera;
}

/// Los nombres de quienes figuran en la fecha, sin repetir y en su orden.
List<String> anotadosEnFecha(ReunionCronograma r,
    List<ColumnaCronograma> columnas, Map<String, String> nombres) {
  final colPersona = columnaDePersona(columnas);
  if (colPersona == null) return const [];
  return {
    for (final f in r.filas)
      if (nombres[f.valores[colPersona]] != null)
        nombres[f.valores[colPersona]]!
  }.toList();
}

/// Cuántos días faltan desde [hoy] hasta la fecha (calendario, no horas).
int diasHasta(DateTime fecha, DateTime hoy) =>
    DateTime.utc(fecha.year, fecha.month, fecha.day)
        .difference(DateTime.utc(hoy.year, hoy.month, hoy.day))
        .inDays;

/// Cuántas fechas propias se muestran en "Mis salas".
const int kMaximoProximasFechas = 5;

/// Una fecha propia que viene, con lo necesario para entrar a su sala.
class ProximaFecha {
  final GrupoCronograma grupo;
  final ReunionCronograma reunion;
  final String miIntegrante;
  final Map<String, String> nombres;
  const ProximaFecha(
      {required this.grupo,
      required this.reunion,
      required this.miIntegrante,
      required this.nombres});
}

/// Datos con los que se entra a la sala de una fecha del cronograma.
class SalaDeFecha {
  final String codigo;
  final String titulo;
  final String subtitulo;
  final List<String> anotados;
  final String nombre;
  final String rol;

  /// true si se entra desde "Mis salas": al salir se vuelve ahí.
  final bool desdeMisSalas;
  const SalaDeFecha(
      {required this.codigo,
      required this.titulo,
      required this.subtitulo,
      this.anotados = const [],
      this.nombre = '',
      this.rol = '',
      this.desdeMisSalas = false});

  factory SalaDeFecha.de(BuildContext context, GrupoCronograma g,
      ReunionCronograma r, Map<String, String> nombres, String? miIntegrante,
      {bool desdeMisSalas = false}) {
    final f = fechaDesdeIso(r.fecha);
    final tipo = [
      for (final t in g.tipos)
        if (t.id == r.tipoId) t.nombre
    ];
    return SalaDeFecha(
      codigo: codigoDeSalaDeFecha(g.id, r.id),
      titulo: f == null
          ? r.fecha
          : MaterialLocalizations.of(context).formatMediumDate(f),
      subtitulo: [g.nombre, ...tipo].join(' · '),
      anotados: anotadosEnFecha(r, g.columnas, nombres),
      nombre: nombres[miIntegrante] ?? '',
      rol: rolEnFecha(r, g.columnas, miIntegrante),
      desdeMisSalas: desdeMisSalas,
    );
  }
}

Future<void> abrirSalaDeFecha(BuildContext context, SalaDeFecha sala) =>
    Navigator.push(
        context,
        MaterialPageRoute(
            builder: (_) =>
                UnirmeSalaScreen(codigoInicial: sala.codigo, fecha: sala)));

/// Los límites 'AAAA-MM-DD' de un mes, para consultar por fecha.
({String desde, String hasta}) limitesDelMes(int anio, int mes) {
  final sig = mes == 12 ? DateTime(anio + 1, 1, 1) : DateTime(anio, mes + 1, 1);
  return (desde: fechaIso(DateTime(anio, mes, 1)), hasta: fechaIso(sig));
}

/// El valor de una celda como texto (para mostrarlo). Los "sí o no" y las
/// personas se resuelven aparte.
String valorComoTexto(ColumnaCronograma c, Object? v) {
  switch (c.tipo) {
    case TipoColumna.canal:
      return formatearCanales(v);
    case TipoColumna.siNo:
      return v == true ? c.nombre : '';
    case TipoColumna.persona:
      return '';
    case TipoColumna.numero:
      return v == null ? '' : '$v';
    default:
      return (v as String? ?? '').trim();
  }
}

/// Columnas con las que arranca un grupo nuevo, según la plantilla elegida:
/// 'banda' (con consola de sonido), 'iglesia', 'equipo' o 'blanco'.
List<ColumnaCronograma> plantillaColumnas(String clave, AppLocalizations l) {
  final persona =
      ColumnaCronograma.nueva(l.cronoColIntegrante, TipoColumna.persona);
  switch (clave) {
    case 'banda':
      return [
        persona,
        ColumnaCronograma.nueva(l.cronoColDirige, TipoColumna.siNo),
        ColumnaCronograma.nueva(l.cronoColCanal, TipoColumna.canal, opciones: [
          l.cronoInstBateria,
          l.cronoInstBajo,
          l.cronoInstTeclado,
          l.cronoInstGuitarra,
          l.cronoInstVoz,
        ]),
        ColumnaCronograma.nueva(l.cronoColNotaPrivada, TipoColumna.texto,
            visible: false),
      ];
    case 'iglesia':
      return [
        persona,
        ColumnaCronograma.nueva(l.cronoColRol, TipoColumna.texto),
        ColumnaCronograma.nueva(l.cronoColDirige, TipoColumna.siNo),
      ];
    case 'equipo':
      return [
        persona,
        ColumnaCronograma.nueva(l.cronoColTarea, TipoColumna.texto),
      ];
    default:
      return [persona];
  }
}

/// Cómo nombra la app el rol de [uid]/[correo] en el grupo.
String rolEnGrupo(
    GrupoCronograma g, AppLocalizations l, String uid, String? correo) {
  if (g.esDueno(uid)) return l.cronoRolDueno;
  if (g.puedeEditar(uid, correo)) return l.cronoRolEditor;
  return l.cronoRolMiembro;
}

// --- Servicio ---

class GruposService {
  static FirebaseFirestore get _fs => FirebaseFirestore.instance;
  static CollectionReference<Map<String, dynamic>> get _grupos =>
      _fs.collection('grupos');

  static User? get _usuario => AuthService.currentUser;
  static String? get correoActual => _usuario?.email?.trim().toLowerCase();

  /// True si hay una cuenta real (no anónima): solo esas usan grupos.
  static bool get hayCuentaReal {
    final u = _usuario;
    return u != null && !u.isAnonymous;
  }

  static DocumentReference<Map<String, dynamic>> _acceso(
          String correo, String grupoId) =>
      _fs
          .collection('acceso_grupos')
          .doc(correo)
          .collection('grupos')
          .doc(grupoId);

  /// Los grupos donde la persona es dueña, editora o miembro.
  static Future<List<GrupoCronograma>> cargarMisGrupos() async {
    final u = _usuario;
    if (u == null || u.isAnonymous) return [];
    // Si ya verificó el correo (por ejemplo desde el mail que le llegó) pero
    // esta sesión todavía no lo sabe, se actualiza antes de buscar sus grupos.
    if (AuthService.correoSinVerificar) {
      await AuthService.refrescarVerificacion();
    }
    final porId = <String, GrupoCronograma>{};
    final propios = await _grupos.where('duenoUid', isEqualTo: u.uid).get();
    for (final d in propios.docs) {
      porId[d.id] = GrupoCronograma.deDatos(d.id, d.data());
    }
    final correo = correoActual;
    // Si falla la lectura de editor/miembro y no hay nada que mostrar, se avisa
    // con error y "Reintentar" en vez de dejar una lista vacía engañosa.
    var fallos = 0;
    if (correo != null) {
      try {
        final comoEditor =
            await _grupos.where('editores', arrayContains: correo).get();
        for (final d in comoEditor.docs) {
          porId[d.id] = GrupoCronograma.deDatos(d.id, d.data());
        }
      } catch (e) {
        fallos++;
        debugPrint('No se pudieron leer los grupos como editor: $e');
      }
      try {
        final accesos = await _fs
            .collection('acceso_grupos')
            .doc(correo)
            .collection('grupos')
            .get();
        for (final a in accesos.docs) {
          if (porId.containsKey(a.id)) continue;
          try {
            final g = await _grupos.doc(a.id).get();
            if (g.exists) {
              porId[a.id] = GrupoCronograma.deDatos(g.id, g.data()!);
            }
          } catch (e) {
            fallos++;
            debugPrint('No se pudo leer el grupo ${a.id}: $e');
          }
        }
      } catch (e) {
        fallos++;
        debugPrint('No se pudo leer el acceso a grupos: $e');
      }
    }
    if (fallos > 0 && porId.isEmpty) {
      throw StateError('No se pudieron leer los grupos');
    }
    final lista = porId.values.toList()
      ..sort(
          (a, b) => a.nombre.toLowerCase().compareTo(b.nombre.toLowerCase()));
    return lista;
  }

  static Future<GrupoCronograma?> cargarGrupo(String id) async {
    final d = await _grupos.doc(id).get();
    if (!d.exists) return null;
    return GrupoCronograma.deDatos(d.id, d.data()!);
  }

  /// El id con el que figura la persona en la lista de integrantes (si su
  /// correo está), para "solo lo mío".
  static Future<String?> miIntegrante(String grupoId) async {
    final correo = correoActual;
    if (correo == null) return null;
    try {
      final d = await _acceso(correo, grupoId).get();
      return d.data()?['integranteId'] as String?;
    } catch (_) {
      return null;
    }
  }

  static Future<String> crearGrupo({
    required String nombre,
    required List<ColumnaCronograma> columnas,
  }) async {
    final ref = _grupos.doc();
    await ref.set({
      'nombre': nombre.trim(),
      'duenoUid': _usuario!.uid,
      'editores': <String>[],
      'columnas': [for (final c in columnas) c.aMapa()],
      'tiposReunion': <Map<String, dynamic>>[],
      'aviso': '',
      'creado': FieldValue.serverTimestamp(),
    });
    return ref.id;
  }

  static Future<void> actualizar(String id, Map<String, dynamic> cambios) =>
      _grupos.doc(id).update(cambios);

  // Integrantes

  static Future<List<IntegranteGrupo>> cargarIntegrantes(String grupoId,
      {required bool conCorreos}) async {
    final base = _grupos.doc(grupoId);
    final snap = await base.collection('integrantes').get();
    final correos = <String, String>{};
    if (conCorreos) {
      final c = await base.collection('correos').get();
      for (final d in c.docs) {
        correos[d.id] = d.data()['email'] as String? ?? '';
      }
    }
    final lista = [
      for (final d in snap.docs)
        IntegranteGrupo(
          id: d.id,
          nombre: d.data()['nombre'] as String? ?? '',
          correo: correos[d.id] ?? '',
          orden: (d.data()['orden'] as num?)?.toInt() ?? 0,
        )
    ]..sort((a, b) {
        final c = a.orden.compareTo(b.orden);
        return c != 0
            ? c
            : a.nombre.toLowerCase().compareTo(b.nombre.toLowerCase());
      });
    return lista;
  }

  /// Crea o actualiza a un integrante. Si tiene correo, le da acceso al grupo
  /// (documento en acceso_grupos); si cambia o se borra el correo, le quita el
  /// acceso al correo anterior.
  static Future<String> guardarIntegrante(
    String grupoId, {
    String? id,
    required String nombre,
    String? correo,
    String? correoAnterior,
    required String nombreGrupo,
    int? orden,
  }) async {
    final base = _grupos.doc(grupoId);
    final iid = id ?? base.collection('integrantes').doc().id;
    final nuevo = (correo == null || correo.trim().isEmpty)
        ? null
        : normalizarCorreo(correo);
    final lote = _fs.batch();
    lote.set(base.collection('integrantes').doc(iid), {
      'nombre': nombre.trim(),
      'orden': orden ?? DateTime.now().millisecondsSinceEpoch ~/ 1000,
    });
    if (nuevo != null) {
      lote.set(base.collection('correos').doc(iid), {'email': nuevo});
      lote.set(_acceso(nuevo, grupoId),
          {'integranteId': iid, 'nombreGrupo': nombreGrupo});
    } else {
      lote.delete(base.collection('correos').doc(iid));
    }
    if (correoAnterior != null &&
        correoAnterior.isNotEmpty &&
        correoAnterior != nuevo) {
      lote.delete(_acceso(correoAnterior, grupoId));
    }
    await lote.commit();
    return iid;
  }

  static Future<void> eliminarIntegrante(
      String grupoId, IntegranteGrupo i) async {
    final base = _grupos.doc(grupoId);
    final lote = _fs.batch();
    lote.delete(base.collection('integrantes').doc(i.id));
    lote.delete(base.collection('correos').doc(i.id));
    if (i.correo.isNotEmpty) lote.delete(_acceso(i.correo, grupoId));
    await lote.commit();
  }

  // Reuniones

  static Stream<List<ReunionCronograma>> streamReunionesDelMes(
      String grupoId, int anio, int mes) {
    final l = limitesDelMes(anio, mes);
    return _grupos
        .doc(grupoId)
        .collection('reuniones')
        .where('fecha', isGreaterThanOrEqualTo: l.desde)
        .where('fecha', isLessThan: l.hasta)
        .orderBy('fecha')
        .snapshots()
        .map((s) => ordenarReuniones([
              for (final d in s.docs) ReunionCronograma.deDatos(d.id, d.data())
            ]));
  }

  /// Las próximas fechas (desde hoy) en las que figura la persona, en los
  /// cronogramas que tienen las salas activadas. Un grupo que no se puede leer
  /// se saltea.
  static Future<List<ProximaFecha>> cargarProximasFechas(DateTime hoy) async {
    final salida = <ProximaFecha>[];
    for (final g in await cargarMisGrupos()) {
      if (!g.salasAutomaticas) continue;
      try {
        final yo = await miIntegrante(g.id);
        if (yo == null) continue;
        final s = await _grupos
            .doc(g.id)
            .collection('reuniones')
            .where('fecha', isGreaterThanOrEqualTo: fechaIso(hoy))
            .orderBy('fecha')
            .limit(40)
            .get();
        final mias = soloLasDe([
          for (final d in s.docs) ReunionCronograma.deDatos(d.id, d.data())
        ], g.columnas, yo)
            .take(kMaximoProximasFechas)
            .toList();
        if (mias.isEmpty) continue;
        final nombres = {
          for (final i in await cargarIntegrantes(g.id, conCorreos: false))
            i.id: i.nombre
        };
        for (final r in mias) {
          salida.add(ProximaFecha(
              grupo: g, reunion: r, miIntegrante: yo, nombres: nombres));
        }
      } catch (e) {
        debugPrint('No se pudieron leer las fechas de ${g.id}: $e');
      }
    }
    salida.sort((a, b) => a.reunion.fecha.compareTo(b.reunion.fecha));
    return salida.take(kMaximoProximasFechas).toList();
  }

  /// Pone (o saca) "mes solo para quienes figuran" a todas las fechas de un mes.
  static Future<void> guardarSoloDelMes(
      String grupoId, int anio, int mes, bool valor) async {
    final l = limitesDelMes(anio, mes);
    final base = _grupos.doc(grupoId).collection('reuniones');
    final s = await base
        .where('fecha', isGreaterThanOrEqualTo: l.desde)
        .where('fecha', isLessThan: l.hasta)
        .get();
    final lote = _fs.batch();
    for (final d in s.docs) {
      if ((d.data()['soloDelMes'] == true) != valor) {
        lote.update(d.reference, {'soloDelMes': valor});
      }
    }
    await lote.commit();
  }

  /// Las reuniones de un mes, una sola vez (para copiar de otra fecha).
  static Future<List<ReunionCronograma>> cargarReunionesDelMes(
      String grupoId, int anio, int mes) async {
    final l = limitesDelMes(anio, mes);
    final s = await _grupos
        .doc(grupoId)
        .collection('reuniones')
        .where('fecha', isGreaterThanOrEqualTo: l.desde)
        .where('fecha', isLessThan: l.hasta)
        .orderBy('fecha')
        .get();
    return ordenarReuniones(
        [for (final d in s.docs) ReunionCronograma.deDatos(d.id, d.data())]);
  }

  /// Los valores de las columnas "solo líder" de una reunión (solo los puede
  /// leer quien edita): {idFila: {idColumna: valor}}.
  static Future<Map<String, Map<String, dynamic>>> cargarPrivados(
      String grupoId, String reunionId) async {
    try {
      final d = await _grupos
          .doc(grupoId)
          .collection('reuniones')
          .doc(reunionId)
          .collection('privado')
          .doc('datos')
          .get();
      final v = _mapaDe(d.data()?['valores']);
      return {for (final e in v.entries) e.key: _mapaDe(e.value)};
    } catch (_) {
      return {};
    }
  }

  /// Guarda una reunión. Los valores de las columnas que no ve todo el mundo
  /// van a un documento aparte que solo leen los editores.
  static Future<String> guardarReunion(
    String grupoId, {
    String? id,
    required String fecha,
    required String tipoId,
    required String nota,
    required List<FilaCronograma> filas,
    required List<ColumnaCronograma> columnas,
    bool soloParticipantes = false,
    bool soloDelMes = false,
  }) async {
    final base = _grupos.doc(grupoId).collection('reuniones');
    final rid = id ?? base.doc().id;
    final privadas = {
      for (final c in columnas)
        if (!c.visible) c.id
    };
    final publicas = <Map<String, dynamic>>[];
    final privados = <String, Map<String, dynamic>>{};
    for (final f in filas) {
      final v = <String, dynamic>{};
      for (final e in f.valores.entries) {
        if (privadas.contains(e.key)) {
          final x = e.value;
          if (x != null && x != '' && x != false) {
            privados.putIfAbsent(f.id, () => <String, dynamic>{})[e.key] = x;
          }
        } else {
          v[e.key] = e.value;
        }
      }
      publicas.add({'id': f.id, 'v': v});
    }
    // Las fechas se borran solas pasados kMesesDeVidaDeUnaFecha meses (política
    // de vencimiento de Firestore sobre el campo "expira"). El documento de las
    // columnas privadas lleva el mismo campo: la política no borra subcolecciones.
    final venc = vencimientoDeFecha(fecha);
    final expira = venc == null ? null : Timestamp.fromDate(venc);
    final lote = _fs.batch();
    lote.set(base.doc(rid), {
      'fecha': fecha,
      'tipoId': tipoId,
      'nota': nota.trim(),
      'filas': publicas,
      'soloParticipantes': soloParticipantes,
      'soloDelMes': soloDelMes,
      if (expira != null) 'expira': expira,
    });
    final ref = base.doc(rid).collection('privado').doc('datos');
    if (privados.isEmpty) {
      lote.delete(ref);
    } else {
      lote.set(ref, {
        'valores': privados,
        if (expira != null) 'expira': expira,
      });
    }
    await lote.commit();
    return rid;
  }

  static Future<void> eliminarReunion(String grupoId, String reunionId) async {
    final ref = _grupos.doc(grupoId).collection('reuniones').doc(reunionId);
    final lote = _fs.batch();
    lote.delete(ref.collection('privado').doc('datos'));
    lote.delete(ref);
    await lote.commit();
  }

  // Salir y eliminar

  /// Quita a la persona de la lista de acceso de un grupo ("salir del grupo").
  static Future<void> salirDelGrupo(String grupoId) async {
    final correo = correoActual;
    if (correo == null) return;
    await _acceso(correo, grupoId).delete();
  }

  /// Elimina el grupo con todo lo que tiene: primero los accesos de cada
  /// correo (mientras el grupo todavía existe), después los datos y al final
  /// el propio grupo.
  // Invitación por enlace

  static DocumentReference<Map<String, dynamic>> _invitacion(String codigo) =>
      _fs.collection('invitaciones').doc(codigo);
  static CollectionReference<Map<String, dynamic>> get _solicitudes =>
      _fs.collection('solicitudes');
  static DocumentReference<Map<String, dynamic>> _invitacionActual(
          String grupoId) =>
      _grupos.doc(grupoId).collection('invitacion').doc('actual');

  /// El código de invitación vigente del grupo, o null si no hay.
  static Future<String?> codigoDeInvitacion(String grupoId) async {
    final d = await _invitacionActual(grupoId).get();
    return d.data()?['codigo'] as String?;
  }

  /// Crea un código nuevo y deja sin efecto el anterior.
  static Future<String> crearInvitacion(GrupoCronograma g) async {
    final anterior = await codigoDeInvitacion(g.id);
    final nuevo = generarCodigoInvitacion();
    final lote = _fs.batch();
    if (anterior != null) lote.delete(_invitacion(anterior));
    lote.set(_invitacion(nuevo), {'grupoId': g.id, 'nombreGrupo': g.nombre});
    lote.set(_invitacionActual(g.id), {'codigo': nuevo});
    await lote.commit();
    return nuevo;
  }

  static Future<void> desactivarInvitacion(String grupoId) async {
    final anterior = await codigoDeInvitacion(grupoId);
    if (anterior == null) return;
    final lote = _fs.batch();
    lote.delete(_invitacion(anterior));
    lote.delete(_invitacionActual(grupoId));
    await lote.commit();
  }

  /// En qué situación está la cuenta frente a una invitación.
  static Future<DatosDeInvitacion> consultarInvitacion(String codigo) async {
    final u = _usuario;
    if (u == null || u.isAnonymous) {
      return const DatosDeInvitacion(EstadoInvitacion.sinCuenta);
    }
    if (AuthService.correoSinVerificar &&
        !await AuthService.refrescarVerificacion()) {
      return const DatosDeInvitacion(EstadoInvitacion.sinVerificar);
    }
    final inv = (await _invitacion(codigo).get()).data();
    if (inv == null) {
      return const DatosDeInvitacion(EstadoInvitacion.inactiva);
    }
    final grupoId = inv['grupoId'] as String;
    final nombreGrupo = inv['nombreGrupo'] as String? ?? '';
    final correo = correoActual!;
    if ((await _acceso(correo, grupoId).get()).exists) {
      return DatosDeInvitacion(EstadoInvitacion.yaEsParte,
          nombreGrupo: nombreGrupo);
    }
    if ((await _solicitudes.doc('${grupoId}_${u.uid}').get()).exists) {
      return DatosDeInvitacion(EstadoInvitacion.enviada,
          nombreGrupo: nombreGrupo);
    }
    var nombre = u.displayName ?? '';
    try {
      final perfil = await UsuarioService.obtenerPerfil(u.uid);
      final p = (perfil?['nombre'] as String? ?? '').trim();
      if (p.isNotEmpty) nombre = p;
    } catch (_) {}
    return DatosDeInvitacion(EstadoInvitacion.puedePedir,
        grupoId: grupoId,
        nombreGrupo: nombreGrupo,
        correo: correo,
        nombre: nombre);
  }

  static Future<void> pedirUnirme(
      String grupoId, String codigo, String nombre) async {
    final u = _usuario!;
    final n = nombre.trim();
    await _solicitudes.doc('${grupoId}_${u.uid}').set({
      'grupoId': grupoId,
      'uid': u.uid,
      'email': correoActual,
      'nombre': n.length > 80 ? n.substring(0, 80) : n,
      'codigo': codigo,
      'creada': FieldValue.serverTimestamp(),
    });
  }

  static Stream<List<SolicitudDeIngreso>> streamSolicitudes(String grupoId) =>
      _solicitudes.where('grupoId', isEqualTo: grupoId).snapshots().map((s) => [
            for (final d in s.docs)
              SolicitudDeIngreso(
                  id: d.id,
                  nombre: d.data()['nombre'] as String? ?? '',
                  correo: d.data()['email'] as String? ?? '')
          ]);

  /// Aprueba un pedido: le da acceso con el correo de su cuenta, como
  /// [elegido] (un integrante ya anotado) o como integrante nuevo.
  static Future<void> aprobarSolicitud(
      GrupoCronograma g, SolicitudDeIngreso s, IntegranteGrupo? elegido) async {
    final base = _grupos.doc(g.id);
    final iid = elegido?.id ?? base.collection('integrantes').doc().id;
    final lote = _fs.batch();
    if (elegido == null) {
      lote.set(base.collection('integrantes').doc(iid), {
        'nombre': s.nombre,
        'orden': DateTime.now().millisecondsSinceEpoch ~/ 1000,
      });
    }
    lote.set(base.collection('correos').doc(iid), {'email': s.correo});
    lote.set(_acceso(s.correo, g.id),
        {'integranteId': iid, 'nombreGrupo': g.nombre});
    lote.delete(_solicitudes.doc(s.id));
    await lote.commit();
  }

  static Future<void> rechazarSolicitud(String id) =>
      _solicitudes.doc(id).delete();

  static Future<void> eliminarGrupo(String grupoId) async {
    final base = _grupos.doc(grupoId);
    try {
      await desactivarInvitacion(grupoId);
      final pedidos =
          await _solicitudes.where('grupoId', isEqualTo: grupoId).get();
      for (final d in pedidos.docs) {
        await d.reference.delete();
      }
    } catch (e) {
      debugPrint('No se pudo borrar la invitación del grupo: $e');
    }
    final correos = await base.collection('correos').get();
    for (final d in correos.docs) {
      final email = d.data()['email'] as String? ?? '';
      if (email.isEmpty) continue;
      try {
        await _acceso(email, grupoId).delete();
      } catch (e) {
        debugPrint('No se pudo quitar el acceso de $email: $e');
      }
    }
    Future<void> vaciar(CollectionReference<Map<String, dynamic>> c) async {
      final s = await c.get();
      for (var i = 0; i < s.docs.length; i += 400) {
        final lote = _fs.batch();
        for (final d in s.docs.skip(i).take(400)) {
          lote.delete(d.reference);
        }
        await lote.commit();
      }
    }

    final reuniones = await base.collection('reuniones').get();
    for (final r in reuniones.docs) {
      await vaciar(r.reference.collection('privado'));
    }
    await vaciar(base.collection('reuniones'));
    await vaciar(base.collection('integrantes'));
    await vaciar(base.collection('correos'));
    await base.delete();
  }

  /// Al eliminar la cuenta: borra los grupos de los que la persona es dueña y
  /// la saca de los demás.
  static Future<void> eliminarDatosDeCuenta(String uid, String? correo) async {
    try {
      final propios = await _grupos.where('duenoUid', isEqualTo: uid).get();
      for (final g in propios.docs) {
        await eliminarGrupo(g.id);
      }
    } catch (e) {
      debugPrint('No se pudieron borrar los grupos de la cuenta: $e');
    }
    try {
      final pedidos = await _solicitudes.where('uid', isEqualTo: uid).get();
      for (final d in pedidos.docs) {
        await d.reference.delete();
      }
    } catch (e) {
      debugPrint('No se pudieron borrar los pedidos de ingreso: $e');
    }
    if (correo == null) return;
    try {
      final c = correo.trim().toLowerCase();
      final accesos = await _fs
          .collection('acceso_grupos')
          .doc(c)
          .collection('grupos')
          .get();
      for (final a in accesos.docs) {
        await a.reference.delete();
      }
    } catch (e) {
      debugPrint('No se pudo quitar a la cuenta de los grupos: $e');
    }
  }
}

// --- Pantallas del cronograma ---

Future<bool> _confirmarCrono(BuildContext context, String texto,
    {String? boton}) async {
  final l = context.l10n;
  final r = await showDialog<bool>(
    context: context,
    builder: (c) => AlertDialog(
      scrollable: true,
      content: Text(texto),
      actions: [
        TextButton(
            onPressed: () => Navigator.pop(c, false), child: Text(l.cancelar)),
        FilledButton(
            onPressed: () => Navigator.pop(c, true),
            child: Text(boton ?? l.eliminar)),
      ],
    ),
  );
  return r == true;
}

Future<String?> _pedirTextoCrono(BuildContext context, String titulo,
    {String inicial = '', bool varias = false, String? ayuda}) async {
  final l = context.l10n;
  final ctrl = TextEditingController(text: inicial);
  final r = await showDialog<String>(
    context: context,
    builder: (c) => AlertDialog(
      scrollable: true,
      title: Text(titulo),
      content: TextField(
        controller: ctrl,
        autofocus: true,
        minLines: varias ? 3 : 1,
        maxLines: varias ? 6 : 1,
        decoration: InputDecoration(helperText: ayuda),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(c), child: Text(l.cancelar)),
        FilledButton(
            onPressed: () => Navigator.pop(c, ctrl.text),
            child: Text(l.guardar)),
      ],
    ),
  );
  _soltarDespues([ctrl]);
  return r;
}

/// Suelta los controladores de un diálogo cuando ya terminó de cerrarse. Si se
/// sueltan apenas vuelve el `await showDialog`, el diálogo todavía está
/// animando su salida y sus campos de texto los siguen usando (error "used
/// after being disposed").
void _soltarDespues(List<TextEditingController> controladores) {
  Future.delayed(const Duration(milliseconds: 700), () {
    for (final c in controladores) {
      c.dispose();
    }
  });
}

void _falloCrono(BuildContext context, Object e) {
  debugPrint('Cronograma: $e');
  if (!context.mounted) return;
  ScaffoldMessenger.of(context)
      .showSnackBar(SnackBar(content: Text(context.l10n.errorGenerico)));
}

String _nombreTipoColumna(AppLocalizations l, TipoColumna t) {
  switch (t) {
    case TipoColumna.persona:
      return l.cronoTipoPersona;
    case TipoColumna.canal:
      return l.cronoTipoCanal;
    case TipoColumna.siNo:
      return l.cronoTipoSiNo;
    case TipoColumna.texto:
      return l.cronoTipoTexto;
    case TipoColumna.numero:
      return l.cronoTipoNumero;
    case TipoColumna.hora:
      return l.cronoTipoHora;
    case TipoColumna.lista:
      return l.cronoTipoLista;
  }
}

String _textoAviso(AppLocalizations l, AvisoCronograma a) {
  switch (a.tipo) {
    case TipoAviso.personaRepetida:
      return l.cronoAvisoPersonaRepetida(a.detalle);
    case TipoAviso.canalRepetido:
      return l.cronoAvisoCanalRepetido(a.detalle);
    case TipoAviso.filaSinPersona:
      return l.cronoAvisoFilaSinPersona;
  }
}

/// Lista de los grupos de la persona (menú de inicio, con cuenta).
class GruposScreen extends StatefulWidget {
  const GruposScreen({super.key});

  @override
  State<GruposScreen> createState() => _GruposScreenState();
}

class _GruposScreenState extends State<GruposScreen> {
  late Future<List<GrupoCronograma>> _futuro = GruposService.cargarMisGrupos();

  @override
  void initState() {
    super.initState();
    EstadisticasService.evento('cronograma_abierto');
  }

  void _recargar() {
    setState(() {
      _futuro = GruposService.cargarMisGrupos();
    });
  }

  Future<void> _crear() async {
    final creado = await Navigator.push<bool>(
        context, MaterialPageRoute(builder: (_) => const CrearGrupoScreen()));
    if (creado == true) _recargar();
  }

  Future<void> _abrir(GrupoCronograma g) async {
    await Navigator.push(context,
        MaterialPageRoute(builder: (_) => GrupoScreen(grupoInicial: g)));
    if (mounted) _recargar();
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final uid = AuthService.currentUser?.uid ?? '';
    final correo = GruposService.correoActual;
    return Scaffold(
      appBar: AppBarAtras(
          title: Text(l.cronograma),
          actions: const [BotonAyuda(ayudaCronogramaLista)]),
      floatingActionButton: GruposService.hayCuentaReal
          ? FloatingActionButton.extended(
              onPressed: _crear,
              icon: const Icon(Icons.add),
              label: Text(l.cronoCrearGrupo))
          : null,
      body: SafeArea(
        child: !GruposService.hayCuentaReal
            ? Center(
                child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Text(l.cronoSoloCuentaReal,
                        textAlign: TextAlign.center)))
            : FutureBuilder<List<GrupoCronograma>>(
                future: _futuro,
                builder: (context, snap) {
                  if (snap.connectionState != ConnectionState.done) {
                    return const Center(child: CircularProgressIndicator());
                  }
                  // Cuenta con correo y contraseña sin verificar: no puede ver
                  // los cronogramas donde la agregaron hasta verificarlo.
                  if (AuthService.correoSinVerificar) {
                    final propios = snap.data ?? const <GrupoCronograma>[];
                    if (propios.isEmpty) {
                      return _AvisoCorreoSinVerificar(alVerificar: _recargar);
                    }
                  }
                  if (snap.hasError) {
                    return Center(
                        child:
                            Column(mainAxisSize: MainAxisSize.min, children: [
                      Text(l.errorGenerico),
                      const SizedBox(height: 8),
                      OutlinedButton(
                          onPressed: _recargar, child: Text(l.reintentar)),
                    ]));
                  }
                  final grupos = snap.data ?? const [];
                  if (grupos.isEmpty) {
                    return Center(
                        child: Padding(
                            padding: const EdgeInsets.all(24),
                            child: Text(
                                correo == null
                                    ? l.cronoVacio
                                    : l.cronoVacioConCuenta(correo),
                                textAlign: TextAlign.center)));
                  }
                  final lista = RefreshIndicator(
                    onRefresh: () async => _recargar(),
                    child: ListView.separated(
                      padding: rellenoFormulario(context).copyWith(bottom: 96),
                      itemCount: grupos.length,
                      separatorBuilder: (_, __) => const SizedBox(height: 8),
                      itemBuilder: (context, i) {
                        final g = grupos[i];
                        return Card(
                          child: ListTile(
                            leading: const Icon(Icons.groups),
                            title: Text(g.nombre),
                            subtitle: Text(rolEnGrupo(g, l, uid, correo)),
                            trailing: const Icon(Icons.chevron_right),
                            onTap: () => _abrir(g),
                          ),
                        );
                      },
                    ),
                  );
                  if (!AuthService.correoSinVerificar) return lista;
                  return Column(children: [
                    _AvisoCorreoSinVerificar(
                        alVerificar: _recargar, compacto: true),
                    Expanded(child: lista),
                  ]);
                },
              ),
      ),
    );
  }
}

/// Aviso de que falta verificar el correo para ver los cronogramas donde la
/// agregaron (las reglas del servidor lo exigen: así nadie ve los grupos de
/// otra persona registrándose con su correo). Permite reenviar el correo y
/// volver a comprobar.
class _AvisoCorreoSinVerificar extends StatefulWidget {
  final VoidCallback alVerificar;
  final bool compacto;
  const _AvisoCorreoSinVerificar(
      {required this.alVerificar, this.compacto = false});

  @override
  State<_AvisoCorreoSinVerificar> createState() =>
      _AvisoCorreoSinVerificarState();
}

class _AvisoCorreoSinVerificarState extends State<_AvisoCorreoSinVerificar> {
  bool _trabajando = false;

  Future<void> _reenviar() async {
    setState(() => _trabajando = true);
    final ok = await AuthService.enviarVerificacionDeCorreo();
    if (!mounted) return;
    setState(() => _trabajando = false);
    final correo = AuthService.currentUser?.email ?? '';
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text(ok
            ? context.l10n.correoDeVerificacionEnviado(correo)
            : context.l10n.errorGenerico)));
  }

  Future<void> _yaVerifique() async {
    setState(() => _trabajando = true);
    final verificado = await AuthService.refrescarVerificacion();
    if (!mounted) return;
    setState(() => _trabajando = false);
    if (verificado) {
      widget.alVerificar();
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(context.l10n.correoTodaviaSinVerificar)));
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final correo = AuthService.currentUser?.email ?? '';
    final tarjeta = Card(
      margin: widget.compacto
          ? const EdgeInsets.fromLTRB(12, 8, 12, 0)
          : EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(children: [
              Icon(Icons.mark_email_unread_outlined, color: context.acento),
              const SizedBox(width: 8),
              Expanded(
                child: Text(l.verificaTuCorreo,
                    style: const TextStyle(
                        fontWeight: FontWeight.bold, fontSize: 16)),
              ),
            ]),
            const SizedBox(height: 8),
            Text(l.verificaTuCorreoDetalle(correo)),
            const SizedBox(height: 12),
            Wrap(spacing: 8, runSpacing: 8, children: [
              FilledButton(
                  onPressed: _trabajando ? null : _yaVerifique,
                  child: Text(l.yaLoVerifique)),
              OutlinedButton(
                  onPressed: _trabajando ? null : _reenviar,
                  child: Text(l.reenviarCorreo)),
            ]),
          ],
        ),
      ),
    );
    if (widget.compacto) return tarjeta;
    return Center(
        child: SingleChildScrollView(
            padding: const EdgeInsets.all(24), child: tarjeta));
  }
}

/// Entra con Google y, si es una cuenta nueva, pide completar el perfil.
Future<void> entrarConGoogle(BuildContext context) async {
  final credential = await AuthService.signInWithGoogle();
  final user = credential.user;
  if (user == null) return;
  final perfil = await UsuarioService.obtenerPerfil(user.uid);
  if (perfil == null && context.mounted) {
    await _completarPerfilGoogle(context, user);
  }
}

Future<void> _completarPerfilGoogle(BuildContext context, User user) async {
  final nombreController = TextEditingController(text: user.displayName ?? '');

  final rolController = TextEditingController();

  final formKey = GlobalKey<FormState>();

  await showDialog<void>(
    context: context,
    barrierDismissible: false,
    builder: (context) => AlertDialog(
      scrollable: true,
      title: Text(context.l10n.completaTuPerfil),
      content: Form(
        key: formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextFormField(
              controller: nombreController,
              decoration: InputDecoration(labelText: context.l10n.tuNombre),
              validator: (v) => (v == null || v.trim().isEmpty)
                  ? context.l10n.requerido
                  : null,
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: rolController,
              decoration: InputDecoration(
                  labelText: context.l10n.tuRolEjSonidistaGuitarrista),
              validator: (v) => (v == null || v.trim().isEmpty)
                  ? context.l10n.requerido
                  : null,
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () async {
            if (!(formKey.currentState?.validate() ?? false)) return;

            await UsuarioService.guardarPerfil(
              uid: user.uid,
              nombre: nombreController.text.trim(),
              rol: rolController.text.trim(),
              email: user.email,
            );

            await FrasesService.copiarFrasesBaseParaUsuario(user.uid);

            if (context.mounted) Navigator.pop(context);
          },
          child: Text(context.l10n.guardar),
        ),
      ],
    ),
  );
}

/// Primera pantalla con la cuenta ya lista; si la persona venía de un enlace o
/// un QR de sala, se sigue hacia esa sala.
void irAlInicioConCuenta(NavigatorState nav) {
  nav.pushAndRemoveUntil(
    MaterialPageRoute(builder: (_) => const IngressMenuScreen()),
    (route) => false,
  );
  final sala = AuthService.salaPendiente;
  if (sala != null) {
    AuthService.salaPendiente = null;
    nav.push(MaterialPageRoute(
        builder: (_) => UnirmeSalaScreen(codigoInicial: sala)));
  }
  InvitacionPendiente.abrirSiHay(pantallaNueva: true);
}

/// Quien se registró con correo y contraseña no entra a la app hasta verificar
/// el correo. Desde acá puede comprobarlo, pedir otro envío, entrar con Google
/// (si es un Gmail) o salir para usar otro correo. Al volver a la app desde el
/// mail se comprueba sola.
///
/// Los parámetros son para las pruebas; sin ellos usa la cuenta real.
class VerificarCorreoScreen extends StatefulWidget {
  final String? correo;
  final Future<bool> Function()? comprobar;
  final Future<bool> Function()? reenviar;
  final Future<bool> Function()? enviarSiHaceFalta;
  final Future<void> Function(BuildContext)? conGoogle;
  final Future<void> Function()? salir;
  final void Function(BuildContext)? alEntrar;

  const VerificarCorreoScreen({
    super.key,
    this.correo,
    this.comprobar,
    this.reenviar,
    this.enviarSiHaceFalta,
    this.conGoogle,
    this.salir,
    this.alEntrar,
  });

  @override
  State<VerificarCorreoScreen> createState() => _VerificarCorreoScreenState();
}

class _VerificarCorreoScreenState extends State<VerificarCorreoScreen>
    with WidgetsBindingObserver {
  bool _trabajando = false;
  bool _entro = false;

  String get _correo => widget.correo ?? AuthService.currentUser?.email ?? '';

  bool get _esGmail {
    final c = _correo.toLowerCase();
    return c.endsWith('@gmail.com') || c.endsWith('@googlemail.com');
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      final enviar =
          widget.enviarSiHaceFalta ?? AuthService.enviarVerificacionSiHaceFalta;
      if (!await enviar() && mounted) _avisar(context.l10n.errorGenerico);
    });
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed && !_trabajando) {
      _comprobar(avisarSiFalta: false);
    }
  }

  void _avisar(String texto) => ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(texto)));

  void _entrar() {
    if (_entro) return;
    _entro = true;
    final alEntrar = widget.alEntrar;
    if (alEntrar != null) return alEntrar(context);
    final nav = Navigator.of(context);
    if (AuthService.salaPendiente != null) {
      irAlInicioConCuenta(nav);
    } else {
      // El arranque retoma una sala guardada, si la había.
      nav.pushAndRemoveUntil(
          MaterialPageRoute(builder: (_) => const SplashScreen()),
          (route) => false);
    }
  }

  Future<void> _ocupado(Future<void> Function() tarea) async {
    if (_trabajando) return;
    setState(() => _trabajando = true);
    try {
      await tarea();
    } catch (e) {
      if (mounted) _avisar(AuthService.mensajeError(e));
    } finally {
      if (mounted) setState(() => _trabajando = false);
    }
  }

  Future<void> _comprobar({bool avisarSiFalta = true}) => _ocupado(() async {
        final verificado =
            await (widget.comprobar ?? AuthService.refrescarVerificacion)();
        if (!mounted) return;
        if (verificado) {
          _entrar();
        } else if (avisarSiFalta) {
          _avisar(context.l10n.correoTodaviaSinVerificar);
        }
      });

  Future<void> _reenviar() => _ocupado(() async {
        final ok =
            await (widget.reenviar ?? AuthService.enviarVerificacionDeCorreo)();
        if (!mounted) return;
        _avisar(ok
            ? context.l10n.correoDeVerificacionEnviado(_correo)
            : context.l10n.errorGenerico);
      });

  Future<void> _google() => _ocupado(() async {
        await (widget.conGoogle ?? entrarConGoogle)(context);
        if (!mounted) return;
        final verificado =
            await (widget.comprobar ?? AuthService.refrescarVerificacion)();
        if (verificado && mounted) _entrar();
      });

  Future<void> _otroCorreo() => _ocupado(() async {
        final salir = widget.salir;
        if (salir != null) return salir();
        final nav = Navigator.of(context);
        await AuthService.signOut();
        await borrarSesionDeSala();
        nav.pushAndRemoveUntil(
            MaterialPageRoute(builder: (_) => const BienvenidaScreen()),
            (route) => false);
      });

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Icon(Icons.mark_email_unread_outlined,
                      size: 48, color: context.acento),
                  const SizedBox(height: 12),
                  Text(l.verificaTuCorreo,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                          fontWeight: FontWeight.bold, fontSize: 20)),
                  const SizedBox(height: 12),
                  Text(l.verificarParaEntrar(_correo),
                      textAlign: TextAlign.center),
                  const SizedBox(height: 8),
                  Text(l.siNoLoVesSpam, textAlign: TextAlign.center),
                  const SizedBox(height: 20),
                  // Con borde y no relleno: en la paleta "escenario" el texto
                  // blanco sobre celeste no alcanza el contraste.
                  OutlinedButton(
                      onPressed: _trabajando ? null : _comprobar,
                      child: Text(l.yaLoVerifique,
                          style: const TextStyle(fontWeight: FontWeight.bold))),
                  const SizedBox(height: 8),
                  OutlinedButton(
                      onPressed: _trabajando ? null : _reenviar,
                      child: Text(l.reenviarCorreo)),
                  if (_esGmail) ...[
                    const SizedBox(height: 8),
                    OutlinedButton(
                        onPressed: _trabajando ? null : _google,
                        child: Text(l.continuarConGoogle)),
                  ],
                  const SizedBox(height: 16),
                  TextButton(
                      onPressed: _trabajando ? null : _otroCorreo,
                      style: TextButton.styleFrom(
                          foregroundColor:
                              Theme.of(context).colorScheme.onSurface),
                      child: Text(l.usarOtroCorreo,
                          style: const TextStyle(
                              decoration: TextDecoration.underline))),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class CrearGrupoScreen extends StatefulWidget {
  const CrearGrupoScreen({super.key});

  @override
  State<CrearGrupoScreen> createState() => _CrearGrupoScreenState();
}

class _CrearGrupoScreenState extends State<CrearGrupoScreen> {
  final _nombre = TextEditingController();
  String _plantilla = 'banda';
  bool _creando = false;

  @override
  void dispose() {
    _nombre.dispose();
    super.dispose();
  }

  Future<void> _crear() async {
    final l = context.l10n;
    if (_nombre.text.trim().isEmpty) return;
    setState(() => _creando = true);
    try {
      await GruposService.crearGrupo(
          nombre: _nombre.text, columnas: plantillaColumnas(_plantilla, l));
      if (mounted) Navigator.pop(context, true);
    } catch (e) {
      if (mounted) _falloCrono(context, e);
      if (mounted) setState(() => _creando = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final plantillas = {
      'banda': l.cronoPlantillaBanda,
      'iglesia': l.cronoPlantillaIglesia,
      'equipo': l.cronoPlantillaEquipo,
      'blanco': l.cronoPlantillaBlanco,
    };
    return Scaffold(
      appBar: AppBarAtras(title: Text(l.cronoCrearGrupo)),
      body: SafeArea(
        child: ListView(
          padding: rellenoFormulario(context),
          children: [
            TextField(
              controller: _nombre,
              maxLength: 80,
              textCapitalization: TextCapitalization.sentences,
              decoration: InputDecoration(labelText: l.cronoNombreGrupo),
            ),
            const SizedBox(height: 16),
            Text(l.cronoPlantilla),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final e in plantillas.entries)
                  ChoiceChip(
                    label: Text(e.value),
                    selected: _plantilla == e.key,
                    onSelected: (_) => setState(() => _plantilla = e.key),
                  ),
              ],
            ),
            const SizedBox(height: 8),
            Text(l.cronoPlantillaAyuda,
                style: Theme.of(context).textTheme.bodySmall),
            const SizedBox(height: 24),
            FilledButton(
              onPressed: _creando ? null : _crear,
              child: Text(l.cronoCrearGrupo),
            ),
          ],
        ),
      ),
    );
  }
}

/// Un grupo: el mes (todos), los integrantes y los ajustes (solo quien edita).
class GrupoScreen extends StatefulWidget {
  final GrupoCronograma grupoInicial;
  const GrupoScreen({super.key, required this.grupoInicial});

  @override
  State<GrupoScreen> createState() => _GrupoScreenState();
}

class _GrupoScreenState extends State<GrupoScreen> {
  late GrupoCronograma _grupo = widget.grupoInicial;
  List<IntegranteGrupo> _integrantes = const [];
  String? _miIntegrante;
  bool _cargando = true;
  Object? _error;

  String get _uid => AuthService.currentUser?.uid ?? '';
  bool get _puedeEditar => _grupo.puedeEditar(_uid, GruposService.correoActual);

  @override
  void initState() {
    super.initState();
    _cargar();
  }

  Future<void> _cargar() async {
    try {
      final g = await GruposService.cargarGrupo(widget.grupoInicial.id);
      if (g != null) _grupo = g;
      final ints = await GruposService.cargarIntegrantes(_grupo.id,
          conCorreos: _puedeEditar);
      final yo = await GruposService.miIntegrante(_grupo.id);
      if (!mounted) return;
      setState(() {
        _integrantes = ints;
        _miIntegrante = yo;
        _cargando = false;
        _error = null;
      });
    } catch (e) {
      debugPrint('Cronograma: $e');
      if (mounted) {
        setState(() {
          _cargando = false;
          _error = e;
        });
      }
    }
  }

  Future<void> _salir() async {
    final l = context.l10n;
    if (!await _confirmarCrono(context, l.cronoConfirmarSalir,
        boton: l.cronoSalirGrupo)) {
      return;
    }
    try {
      await GruposService.salirDelGrupo(_grupo.id);
      if (mounted) Navigator.pop(context);
    } catch (e) {
      if (mounted) _falloCrono(context, e);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    if (_cargando) {
      return Scaffold(
          appBar: AppBarAtras(title: Text(_grupo.nombre)),
          body: const Center(child: CircularProgressIndicator()));
    }
    if (_error != null) {
      return Scaffold(
        appBar: AppBarAtras(title: Text(_grupo.nombre)),
        body: Center(
            child: Column(mainAxisSize: MainAxisSize.min, children: [
          Text(l.errorGenerico),
          const SizedBox(height: 8),
          OutlinedButton(
              onPressed: () {
                setState(() {
                  _cargando = true;
                  _error = null;
                });
                _cargar();
              },
              child: Text(l.reintentar)),
        ])),
      );
    }
    final editor = _puedeEditar;
    final pestanas = <Tab>[
      Tab(text: l.cronoTabMes),
      if (editor) Tab(text: l.cronoTabIntegrantes),
      if (editor) Tab(text: l.cronoTabAjustes),
    ];
    return DefaultTabController(
      length: pestanas.length,
      child: Scaffold(
        appBar: AppBarAtras(
          title: Text(_grupo.nombre),
          actions: [
            const BotonAyuda(ayudaGrupo),
            if (!editor)
              IconButton(
                  tooltip: l.cronoSalirGrupo,
                  icon: const Icon(Icons.logout),
                  onPressed: _salir),
          ],
          bottom: pestanas.length > 1 ? TabBar(tabs: pestanas) : null,
        ),
        body: TabBarView(
          children: [
            _MesCronograma(
              grupo: _grupo,
              integrantes: _integrantes,
              miIntegrante: _miIntegrante,
              puedeEditar: editor,
            ),
            if (editor)
              _IntegrantesTab(
                grupo: _grupo,
                integrantes: _integrantes,
                alCambiar: _cargar,
              ),
            if (editor)
              _AjustesTab(
                grupo: _grupo,
                integrantes: _integrantes,
                esDueno: _grupo.esDueno(_uid),
                alCambiar: _cargar,
                alEliminar: () {
                  if (mounted) Navigator.pop(context);
                },
              ),
          ],
        ),
      ),
    );
  }
}

/// Dónde se recuerda si el mes se ve compacto o con detalle.
const String kClaveCronoCompacto = 'crono_vista_compacta';

/// Si el visor de cifrado muestra los colores invertidos (fondo negro y letras
/// blancas). Por defecto: fondo blanco y letras negras.
const String kClaveCifradoInvertido = 'cifrado_colores_invertidos';

class _MesCronograma extends StatefulWidget {
  final GrupoCronograma grupo;
  final List<IntegranteGrupo> integrantes;
  final String? miIntegrante;
  final bool puedeEditar;
  const _MesCronograma({
    required this.grupo,
    required this.integrantes,
    required this.miIntegrante,
    required this.puedeEditar,
  });

  @override
  State<_MesCronograma> createState() => _MesCronogramaState();
}

class _MesCronogramaState extends State<_MesCronograma> {
  late DateTime _mes = DateTime(DateTime.now().year, DateTime.now().month, 1);
  late Stream<List<ReunionCronograma>> _stream = _abrirStream();
  bool _soloMio = false;
  bool _compacto = true;
  bool _fabExtendido = true;

  /// Si todas las fechas del mes que se ve son "solo participantes" (para que
  /// una fecha nueva arranque igual).
  bool _mesRestringido = false;
  bool _mesConFechas = false;

  Future<void> _restringirMes(bool valor) async {
    try {
      await GruposService.guardarSoloDelMes(
          widget.grupo.id, _mes.year, _mes.month, valor);
    } catch (e) {
      if (mounted) _falloCrono(context, e);
    }
  }

  @override
  void initState() {
    super.initState();
    _cargarVista();
  }

  Future<void> _cargarVista() async {
    try {
      final p = await SharedPreferences.getInstance();
      final v = p.getBool(kClaveCronoCompacto);
      if (v != null && mounted) setState(() => _compacto = v);
    } catch (_) {}
  }

  Future<void> _alternarVista() async {
    setState(() => _compacto = !_compacto);
    try {
      final p = await SharedPreferences.getInstance();
      await p.setBool(kClaveCronoCompacto, _compacto);
    } catch (_) {}
  }

  Stream<List<ReunionCronograma>> _abrirStream() =>
      GruposService.streamReunionesDelMes(
          widget.grupo.id, _mes.year, _mes.month);

  void _cambiarMes(int delta) {
    setState(() {
      _mes = DateTime(_mes.year, _mes.month + delta, 1);
      _stream = _abrirStream();
    });
  }

  Future<void> _editar(ReunionCronograma? r) async {
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => ReunionEditorScreen(
          grupo: widget.grupo,
          integrantes: widget.integrantes,
          reunion: r,
          fechaInicial: r != null
              ? (fechaDesdeIso(r.fecha) ?? _mes)
              : DateTime(
                  _mes.year, _mes.month, DateTime.now().day.clamp(1, 28)),
          soloDelMesInicial: _mesRestringido,
        ),
      ),
    );
  }

  /// Una fecha "solo participantes" vista por quien no figura en ella: se ve
  /// que hay reunión (día y tipo), pero no se puede abrir ni ver quién va.
  Widget _tarjetaBloqueada(BuildContext context, ReunionCronograma r,
      DateTime? f, String nombreTipo, Color colorTipo) {
    final l = context.l10n;
    final ml = MaterialLocalizations.of(context);
    return Card(
      color: Theme.of(context)
          .colorScheme
          .surfaceContainerHighest
          .withValues(alpha: 0.4),
      child: InkWell(
        onTap: () => ScaffoldMessenger.of(context)
          ..clearSnackBars()
          ..showSnackBar(
              SnackBar(content: Text(l.cronoFechaSoloParticipantes))),
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Row(children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Wrap(
                    crossAxisAlignment: WrapCrossAlignment.center,
                    spacing: 8,
                    runSpacing: 4,
                    children: [
                      Text(f != null ? ml.formatMediumDate(f) : r.fecha,
                          style: Theme.of(context).textTheme.titleSmall),
                      if (nombreTipo.isNotEmpty)
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 8, vertical: 2),
                          decoration: BoxDecoration(
                            color: colorTipo.withValues(alpha: 0.2),
                            border: Border.all(color: colorTipo),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Text(nombreTipo,
                              style: Theme.of(context).textTheme.labelSmall),
                        ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(l.cronoFechaSoloParticipantes,
                      style: TextStyle(
                          fontSize: 12,
                          color:
                              Theme.of(context).colorScheme.onSurfaceVariant)),
                ],
              ),
            ),
            Icon(Icons.lock_outline,
                color: Theme.of(context).colorScheme.onSurfaceVariant),
          ]),
        ),
      ),
    );
  }

  Widget _pastillaPersona(BuildContext context, String texto, bool esMia) {
    final color =
        esMia ? context.acento : Theme.of(context).colorScheme.onSurface;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.10),
        border: Border.all(color: color.withValues(alpha: esMia ? 0.9 : 0.25)),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Text(texto,
          style: TextStyle(
              fontWeight: esMia ? FontWeight.w700 : FontWeight.w500,
              color: esMia ? color : null)),
    );
  }

  List<Widget> _filas(BuildContext context, ReunionCronograma r) {
    final g = widget.grupo;
    final colPersona = columnaDePersona(g.columnas);
    final nombres = {for (final i in widget.integrantes) i.id: i.nombre};
    final ver = [
      for (final c in g.columnas)
        if (c.visible || widget.puedeEditar) c
    ];
    return [
      for (final f in r.filas)
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 3),
          child: Wrap(
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 6,
            runSpacing: 4,
            children: [
              if (colPersona != null)
                Text(
                  nombres[f.valores[colPersona]] ?? '—',
                  style: TextStyle(
                    fontWeight: f.valores[colPersona] == widget.miIntegrante &&
                            widget.miIntegrante != null
                        ? FontWeight.w700
                        : FontWeight.w500,
                    color: f.valores[colPersona] == widget.miIntegrante &&
                            widget.miIntegrante != null
                        ? context.acento
                        : null,
                  ),
                ),
              for (final c in ver)
                if (c.tipo != TipoColumna.persona &&
                    valorComoTexto(c, f.valores[c.id]).isNotEmpty)
                  Chip(
                    visualDensity: VisualDensity.compact,
                    avatar: c.tipo == TipoColumna.siNo
                        ? const Icon(Icons.star, size: 16)
                        : null,
                    label: Text(c.tipo == TipoColumna.canal
                        ? '${c.nombre} ${valorComoTexto(c, f.valores[c.id])}'
                        : c.tipo == TipoColumna.siNo ||
                                c.tipo == TipoColumna.lista
                            ? valorComoTexto(c, f.valores[c.id])
                            : '${c.nombre}: ${valorComoTexto(c, f.valores[c.id])}'),
                  ),
            ],
          ),
        ),
    ];
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final ml = MaterialLocalizations.of(context);
    final g = widget.grupo;
    return Scaffold(
      floatingActionButton: !widget.puedeEditar
          ? null
          : _fabExtendido
              ? FloatingActionButton.extended(
                  onPressed: () => _editar(null),
                  icon: const Icon(Icons.add),
                  label: Text(l.cronoAgregarFecha))
              : FloatingActionButton(
                  tooltip: l.cronoAgregarFecha,
                  onPressed: () => _editar(null),
                  child: const Icon(Icons.add)),
      body: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              IconButton(
                  tooltip: ml.previousMonthTooltip,
                  icon: const Icon(Icons.chevron_left),
                  onPressed: () => _cambiarMes(-1)),
              // El mes y el año bien grandes; si en una pantalla muy angosta no
              // entran, se achican en vez de desbordar.
              Flexible(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(ml.formatMonthYear(_mes),
                      style: Theme.of(context)
                          .textTheme
                          .headlineSmall
                          ?.copyWith(fontWeight: FontWeight.bold)),
                ),
              ),
              IconButton(
                  tooltip: ml.nextMonthTooltip,
                  icon: const Icon(Icons.chevron_right),
                  onPressed: () => _cambiarMes(1)),
            ],
          ),
          if (g.aviso.trim().isNotEmpty)
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 0, 12, 8),
              child: Container(
                width: double.infinity,
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: context.acento.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(g.aviso.trim()),
              ),
            ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: Row(children: [
              ChoiceChip(
                  label: Text(l.cronoTodoElMes),
                  selected: !_soloMio,
                  onSelected: (_) => setState(() => _soloMio = false)),
              const SizedBox(width: 8),
              ChoiceChip(
                  label: Text(l.cronoSoloLoMio),
                  selected: _soloMio,
                  onSelected: (_) => setState(() => _soloMio = true)),
              const Spacer(),
              IconButton(
                  tooltip: _compacto ? l.cronoVerDetalle : l.cronoVerCompacto,
                  icon: Icon(_compacto
                      ? Icons.view_agenda_outlined
                      : Icons.view_headline),
                  onPressed: _alternarVista),
            ]),
          ),
          if (widget.puedeEditar)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12),
              child: SwitchListTile(
                dense: true,
                contentPadding: EdgeInsets.zero,
                secondary: const Icon(Icons.lock_outline),
                title: Text(l.cronoMesSoloParticipantes),
                subtitle: Text(l.cronoMesSoloParticipantesAyuda),
                value: _mesRestringido,
                onChanged: _mesConFechas ? _restringirMes : null,
              ),
            ),
          Expanded(
            child: StreamBuilder<List<ReunionCronograma>>(
              stream: _stream,
              builder: (context, snap) {
                if (snap.hasError) {
                  return Center(child: Text(l.errorGenerico));
                }
                if (!snap.hasData) {
                  return const Center(child: CircularProgressIndicator());
                }
                var lista = snap.data!;
                final delMes = lista;
                if (mesBloqueadoPara(delMes,
                    puedeEditar: widget.puedeEditar,
                    colPersona: columnaDePersona(g.columnas),
                    miIntegrante: widget.miIntegrante)) {
                  return Center(
                    child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.lock_outline,
                              size: 40,
                              color: Theme.of(context)
                                  .colorScheme
                                  .onSurfaceVariant),
                          const SizedBox(height: 12),
                          Text(l.cronoMesBloqueado,
                              textAlign: TextAlign.center),
                        ],
                      ),
                    ),
                  );
                }
                final restringido = mesSoloDelMes(delMes);
                final conFechas = delMes.isNotEmpty;
                if (restringido != _mesRestringido ||
                    conFechas != _mesConFechas) {
                  WidgetsBinding.instance.addPostFrameCallback((_) {
                    if (mounted) {
                      setState(() {
                        _mesRestringido = restringido;
                        _mesConFechas = conFechas;
                      });
                    }
                  });
                }
                if (_soloMio) {
                  if (widget.miIntegrante == null) {
                    return Center(
                        child: Padding(
                            padding: const EdgeInsets.all(24),
                            child: Text(l.cronoNoSosIntegrante,
                                textAlign: TextAlign.center)));
                  }
                  lista = soloLasDe(lista, g.columnas, widget.miIntegrante!);
                }
                if (lista.isEmpty) {
                  return Center(
                      child: Text(_soloMio
                          ? l.cronoSinFechasTuyas
                          : l.cronoSinReuniones));
                }
                final indiceTipo = {
                  for (var k = 0; k < g.tipos.length; k++) g.tipos[k].id: k
                };
                final nombresTipo = {for (final t in g.tipos) t.id: t.nombre};
                final nombresPersona = {
                  for (final p in widget.integrantes) p.id: p.nombre
                };
                final verCols = [
                  for (final c in g.columnas)
                    if (c.visible || widget.puedeEditar) c
                ];
                final colPersona = columnaDePersona(g.columnas);
                return NotificationListener<UserScrollNotification>(
                  onNotification: (n) {
                    // Al terminar el gesto llega "idle": no cambia el botón.
                    if (n.direction == ScrollDirection.idle) return false;
                    final ext = n.direction != ScrollDirection.reverse;
                    if (ext != _fabExtendido) {
                      setState(() => _fabExtendido = ext);
                    }
                    return false;
                  },
                  child: ListView.builder(
                    padding: const EdgeInsets.fromLTRB(12, 8, 12, 96),
                    itemCount: lista.length,
                    itemBuilder: (context, i) {
                      final r = lista[i];
                      final f = fechaDesdeIso(r.fecha);
                      final nombreTipo = nombresTipo[r.tipoId] ?? '';
                      final colorTipo = colorDeTipo(indiceTipo[r.tipoId] ?? 0);
                      if (!puedeAbrirReunion(r,
                          puedeEditar: widget.puedeEditar,
                          colPersona: colPersona,
                          miIntegrante: widget.miIntegrante)) {
                        return _tarjetaBloqueada(
                            context, r, f, nombreTipo, colorTipo);
                      }
                      return Card(
                        child: InkWell(
                          onTap: widget.puedeEditar ? () => _editar(r) : null,
                          child: Padding(
                            padding: const EdgeInsets.all(12),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(children: [
                                  Expanded(
                                      child: Wrap(
                                    crossAxisAlignment:
                                        WrapCrossAlignment.center,
                                    spacing: 8,
                                    runSpacing: 4,
                                    children: [
                                      Text(
                                          f != null
                                              ? ml.formatMediumDate(f)
                                              : r.fecha,
                                          style: Theme.of(context)
                                              .textTheme
                                              .titleSmall),
                                      if (r.soloParticipantes)
                                        Tooltip(
                                          message: l.cronoSoloParticipantes,
                                          child: const Icon(Icons.lock_outline,
                                              size: 16),
                                        ),
                                      if (nombreTipo.isNotEmpty)
                                        Container(
                                          padding: const EdgeInsets.symmetric(
                                              horizontal: 8, vertical: 2),
                                          decoration: BoxDecoration(
                                            color: colorTipo.withValues(
                                                alpha: 0.2),
                                            border:
                                                Border.all(color: colorTipo),
                                            borderRadius:
                                                BorderRadius.circular(10),
                                          ),
                                          child: Text(nombreTipo,
                                              style: Theme.of(context)
                                                  .textTheme
                                                  .labelSmall),
                                        ),
                                    ],
                                  )),
                                  if (widget.puedeEditar)
                                    const Icon(Icons.edit, size: 18),
                                ]),
                                if (r.nota.isNotEmpty)
                                  Padding(
                                    padding: const EdgeInsets.only(top: 2),
                                    child: Text(r.nota,
                                        style: Theme.of(context)
                                            .textTheme
                                            .bodySmall),
                                  ),
                                const SizedBox(height: 6),
                                if (_compacto)
                                  Wrap(spacing: 6, runSpacing: 6, children: [
                                    for (final fila in r.filas)
                                      _pastillaPersona(
                                        context,
                                        resumenFila(
                                            verCols, nombresPersona, fila),
                                        widget.miIntegrante != null &&
                                            colPersona != null &&
                                            fila.valores[colPersona] ==
                                                widget.miIntegrante,
                                      ),
                                  ])
                                else
                                  ..._filas(context, r),
                                if (ofreceSalaDeFecha(g, r,
                                    puedeEditar: widget.puedeEditar,
                                    miIntegrante: widget.miIntegrante))
                                  Padding(
                                    padding: const EdgeInsets.only(top: 10),
                                    child: SizedBox(
                                      width: double.infinity,
                                      child: OutlinedButton.icon(
                                        icon: const Icon(Icons.login),
                                        label: Text(l.cronoEntrarSala),
                                        onPressed: () => abrirSalaDeFecha(
                                            context,
                                            SalaDeFecha.de(
                                                context,
                                                g,
                                                r,
                                                nombresPersona,
                                                widget.miIntegrante)),
                                      ),
                                    ),
                                  ),
                              ],
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

enum EstadoInvitacion {
  sinCuenta,
  sinVerificar,
  inactiva,
  yaEsParte,
  enviada,
  puedePedir
}

class DatosDeInvitacion {
  final EstadoInvitacion estado;
  final String grupoId;
  final String nombreGrupo;
  final String correo;
  final String nombre;
  const DatosDeInvitacion(this.estado,
      {this.grupoId = '',
      this.nombreGrupo = '',
      this.correo = '',
      this.nombre = ''});
}

class SolicitudDeIngreso {
  final String id;
  final String nombre;
  final String correo;
  const SolicitudDeIngreso(
      {required this.id, required this.nombre, required this.correo});
}

/// A quién de la lista corresponde probablemente un pedido: quien ya tiene ese
/// correo; si no, alguien sin correo con el mismo nombre (o el mismo primer
/// nombre, si es la única persona así). Null: integrante nuevo.
IntegranteGrupo? integranteSugerido(
    SolicitudDeIngreso s, List<IntegranteGrupo> integrantes) {
  for (final i in integrantes) {
    if (i.correo == s.correo) return i;
  }
  final libres = [
    for (final i in integrantes)
      if (i.correo.isEmpty) i
  ];
  final nombre = _simplificar(s.nombre);
  for (final i in libres) {
    if (_simplificar(i.nombre) == nombre) return i;
  }
  final primero = nombre.split(' ').first;
  final parecidos = [
    for (final i in libres)
      if (_simplificar(i.nombre).split(' ').first == primero) i
  ];
  return parecidos.length == 1 ? parecidos.first : null;
}

/// Lo que ve quien abre un enlace de invitación. Los parámetros opcionales son
/// para las pruebas; sin ellos usa la cuenta real.
class InvitacionScreen extends StatefulWidget {
  final String codigo;
  final Future<DatosDeInvitacion> Function()? consultar;
  final Future<void> Function(String grupoId, String nombre)? pedir;
  const InvitacionScreen(
      {super.key, required this.codigo, this.consultar, this.pedir});

  @override
  State<InvitacionScreen> createState() => _InvitacionScreenState();
}

class _InvitacionScreenState extends State<InvitacionScreen> {
  final _nombre = TextEditingController();
  DatosDeInvitacion? _datos;
  bool _fallo = false;
  bool _enviando = false;

  /// Mientras la invitación no se haya podido resolver (cargando, sin red, sin
  /// cuenta o sin verificar) sigue pendiente.
  bool _conservar = true;

  @override
  void initState() {
    super.initState();
    _cargar();
  }

  @override
  void dispose() {
    if (!_conservar) InvitacionPendiente.olvidar();
    _nombre.dispose();
    super.dispose();
  }

  Future<void> _cargar() async {
    setState(() {
      _datos = null;
      _fallo = false;
    });
    try {
      final consultar = widget.consultar ??
          () => GruposService.consultarInvitacion(widget.codigo);
      final d = await consultar();
      if (!mounted) return;
      _nombre.text = d.nombre;
      // Mientras falte la cuenta o la verificación, queda pendiente.
      _conservar = d.estado == EstadoInvitacion.sinCuenta ||
          d.estado == EstadoInvitacion.sinVerificar;
      setState(() => _datos = d);
    } catch (e) {
      debugPrint('Invitación: $e');
      _conservar = true;
      if (mounted) setState(() => _fallo = true);
    }
  }

  Future<void> _pedir() async {
    final d = _datos!;
    if (_nombre.text.trim().isEmpty || _enviando) return;
    setState(() => _enviando = true);
    try {
      final pedir = widget.pedir ??
          (String g, String n) =>
              GruposService.pedirUnirme(g, widget.codigo, n);
      await pedir(d.grupoId, _nombre.text.trim());
      if (!mounted) return;
      setState(() => _datos = DatosDeInvitacion(EstadoInvitacion.enviada,
          nombreGrupo: d.nombreGrupo));
    } catch (e) {
      if (mounted) _falloCrono(context, e);
    } finally {
      if (mounted) setState(() => _enviando = false);
    }
  }

  /// En el navegador de un Android: pasa la invitación a la app instalada.
  Future<void> _abrirEnLaApp() async {
    final web = Uri.parse(enlaceDeInvitacion(widget.codigo));
    await launchUrl(Uri.parse(
        'intent://${web.host}${web.path}?${web.query}#Intent;scheme=https;'
        'package=com.soundcheckpro.app;'
        'S.browser_fallback_url=${Uri.encodeComponent(web.toString())};end'));
  }

  Widget _aviso(IconData icono, String texto,
          [List<Widget> acciones = const []]) =>
      Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Icon(icono, size: 48, color: context.acento),
        const SizedBox(height: 16),
        Text(texto, textAlign: TextAlign.center),
        const SizedBox(height: 24),
        ...acciones,
      ]);

  Widget _contenido(AppLocalizations l) {
    if (_fallo) {
      return _aviso(Icons.cloud_off, l.errorGenerico,
          [OutlinedButton(onPressed: _cargar, child: Text(l.reintentar))]);
    }
    final d = _datos;
    if (d == null) return const Center(child: CircularProgressIndicator());
    switch (d.estado) {
      case EstadoInvitacion.sinCuenta:
        return _aviso(Icons.person_add, l.invNecesitaCuenta, [
          FilledButton(
              onPressed: () => Navigator.push(context,
                  MaterialPageRoute(builder: (_) => const AuthScreen())),
              child: Text(l.invIniciarSesion)),
        ]);
      case EstadoInvitacion.sinVerificar:
        return _aviso(Icons.mark_email_unread, l.invVerificaCorreo,
            [OutlinedButton(onPressed: _cargar, child: Text(l.reintentar))]);
      case EstadoInvitacion.inactiva:
        return _aviso(Icons.link_off, l.invInactiva);
      case EstadoInvitacion.yaEsParte:
        return _aviso(Icons.check_circle_outline, l.invYaSosParte, [
          FilledButton(
              onPressed: () => Navigator.pushReplacement(context,
                  MaterialPageRoute(builder: (_) => const GruposScreen())),
              child: Text(l.invAbrirCronograma)),
        ]);
      case EstadoInvitacion.enviada:
        return _aviso(Icons.hourglass_top, l.invEnviada);
      case EstadoInvitacion.puedePedir:
        return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(l.invTeInvitaron(d.nombreGrupo),
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.titleMedium),
              const SizedBox(height: 20),
              TextFormField(
                initialValue: d.correo,
                readOnly: true,
                enableInteractiveSelection: false,
                decoration: InputDecoration(
                    labelText: l.invTuCorreo,
                    suffixIcon: const Icon(Icons.lock_outline),
                    border: const OutlineInputBorder()),
              ),
              const SizedBox(height: 16),
              TextField(
                controller: _nombre,
                maxLength: 80,
                textCapitalization: TextCapitalization.words,
                decoration: InputDecoration(
                    labelText: l.cronoNombre,
                    border: const OutlineInputBorder()),
              ),
              const SizedBox(height: 8),
              FilledButton(
                  onPressed: _enviando ? null : _pedir,
                  child: Text(l.invPedir)),
              TextButton(
                  onPressed: () => Navigator.maybePop(context),
                  child: Text(l.invAhoraNo)),
            ]);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    return Scaffold(
      appBar: AppBarAtras(title: Text(l.invTitulo)),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: rellenoFormulario(context),
          child: Column(children: [
            _contenido(l),
            if (kIsWeb && defaultTargetPlatform == TargetPlatform.android) ...[
              const SizedBox(height: 24),
              OutlinedButton.icon(
                  icon: const Icon(Icons.open_in_new),
                  label: Text(l.invAbrirEnApp),
                  onPressed: _abrirEnLaApp),
            ],
          ]),
        ),
      ),
    );
  }
}

/// Quien arma el cronograma comparte desde acá el enlace (o el QR) para que
/// cada integrante pida unirse con su propia cuenta.
class InvitarScreen extends StatefulWidget {
  final GrupoCronograma grupo;
  const InvitarScreen({super.key, required this.grupo});

  @override
  State<InvitarScreen> createState() => _InvitarScreenState();
}

class _InvitarScreenState extends State<InvitarScreen> {
  String? _codigo;
  bool _cargando = true;

  @override
  void initState() {
    super.initState();
    _hacer(() => GruposService.codigoDeInvitacion(widget.grupo.id));
  }

  Future<void> _hacer(Future<String?> Function() tarea) async {
    setState(() => _cargando = true);
    try {
      final c = await tarea();
      if (mounted) setState(() => _codigo = c);
    } catch (e) {
      if (mounted) _falloCrono(context, e);
    } finally {
      if (mounted) setState(() => _cargando = false);
    }
  }

  Future<void> _renovar() async {
    final l = context.l10n;
    if (!await _confirmarCrono(context, l.invNuevaAviso, boton: l.invNueva)) {
      return;
    }
    await _hacer(() => GruposService.crearInvitacion(widget.grupo));
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final codigo = _codigo;
    return Scaffold(
      appBar: AppBarAtras(title: Text(l.invInvitar)),
      body: SafeArea(
        child: _cargando
            ? const Center(child: CircularProgressIndicator())
            : SingleChildScrollView(
                padding: rellenoFormulario(context),
                child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(l.invAyuda, textAlign: TextAlign.center),
                      const SizedBox(height: 20),
                      if (codigo == null)
                        FilledButton.icon(
                            icon: const Icon(Icons.add_link),
                            label: Text(l.invCrear),
                            onPressed: () => _hacer(() =>
                                GruposService.crearInvitacion(widget.grupo)))
                      else ...[
                        Center(
                          child: Container(
                            color: Colors.white,
                            padding: const EdgeInsets.all(8),
                            child: SizedBox(
                              width: 200,
                              height: 200,
                              child:
                                  QrImageView(data: enlaceDeInvitacion(codigo)),
                            ),
                          ),
                        ),
                        const SizedBox(height: 20),
                        FilledButton.icon(
                            icon: const Icon(Icons.share),
                            label: Text(l.invCompartir),
                            onPressed: () => Share.share(l.invMensaje(
                                widget.grupo.nombre,
                                enlaceDeInvitacion(codigo)))),
                        const SizedBox(height: 8),
                        OutlinedButton.icon(
                            icon: const Icon(Icons.copy),
                            label: Text(l.copiar),
                            onPressed: () => Clipboard.setData(ClipboardData(
                                text: enlaceDeInvitacion(codigo)))),
                        const SizedBox(height: 8),
                        OutlinedButton(
                            onPressed: _renovar, child: Text(l.invNueva)),
                        const SizedBox(height: 8),
                        OutlinedButton(
                            onPressed: () => _hacer(() async {
                                  await GruposService.desactivarInvitacion(
                                      widget.grupo.id);
                                  return null;
                                }),
                            child: Text(l.invDesactivar)),
                      ],
                    ]),
              ),
      ),
    );
  }
}

/// Los pedidos de ingreso de un cronograma, para aprobarlos o rechazarlos.
class SolicitudesDeIngresoLista extends StatefulWidget {
  final List<SolicitudDeIngreso> solicitudes;
  final List<IntegranteGrupo> integrantes;
  final Future<void> Function(SolicitudDeIngreso, IntegranteGrupo?) aprobar;
  final Future<void> Function(SolicitudDeIngreso) rechazar;
  const SolicitudesDeIngresoLista(
      {super.key,
      required this.solicitudes,
      required this.integrantes,
      required this.aprobar,
      required this.rechazar});

  @override
  State<SolicitudesDeIngresoLista> createState() =>
      _SolicitudesDeIngresoListaState();
}

class _SolicitudesDeIngresoListaState extends State<SolicitudesDeIngresoLista> {
  /// Lo elegido a mano en cada pedido ('' = integrante nuevo).
  final _elegidos = <String, String>{};
  final _ocupados = <String>{};

  Future<void> _hacer(
      SolicitudDeIngreso s, Future<void> Function() tarea) async {
    if (!_ocupados.add(s.id)) return;
    setState(() {});
    try {
      await tarea();
    } catch (e) {
      if (mounted) _falloCrono(context, e);
    } finally {
      _ocupados.remove(s.id);
      if (mounted) setState(() {});
    }
  }

  Widget _tarjeta(SolicitudDeIngreso s) {
    final l = context.l10n;
    // Solo se puede asignar a quien no tiene correo, o a quien ya tiene este.
    final posibles = [
      for (final i in widget.integrantes)
        if (i.correo.isEmpty || i.correo == s.correo) i
    ];
    var elegido =
        _elegidos[s.id] ?? integranteSugerido(s, widget.integrantes)?.id ?? '';
    if (elegido.isNotEmpty && !posibles.any((i) => i.id == elegido)) {
      elegido = '';
    }
    final ocupado = _ocupados.contains(s.id);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child:
            Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Text(s.nombre, style: Theme.of(context).textTheme.titleSmall),
          Text(s.correo, style: Theme.of(context).textTheme.bodySmall),
          const SizedBox(height: 8),
          InputDecorator(
            decoration: InputDecoration(
                labelText: l.invEnTuLista, border: const OutlineInputBorder()),
            child: DropdownButtonHideUnderline(
              child: DropdownButton<String>(
                value: elegido,
                isExpanded: true,
                itemHeight: null,
                items: [
                  DropdownMenuItem(
                      value: '', child: Text(l.invNuevoIntegrante)),
                  for (final i in posibles)
                    DropdownMenuItem(value: i.id, child: Text(i.nombre)),
                ],
                onChanged: (v) => setState(() => _elegidos[s.id] = v ?? ''),
              ),
            ),
          ),
          const SizedBox(height: 8),
          Wrap(spacing: 8, runSpacing: 8, children: [
            FilledButton(
                onPressed: ocupado
                    ? null
                    : () => _hacer(
                        s,
                        () => widget.aprobar(
                            s,
                            posibles
                                .where((i) => i.id == elegido)
                                .firstOrNull)),
                child: Text(l.invAprobar)),
            OutlinedButton(
                onPressed:
                    ocupado ? null : () => _hacer(s, () => widget.rechazar(s)),
                child: Text(l.invRechazar)),
          ]),
        ]),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (widget.solicitudes.isEmpty) return const SizedBox.shrink();
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Text(context.l10n.invSolicitudes(widget.solicitudes.length),
          style: Theme.of(context).textTheme.titleMedium),
      const SizedBox(height: 8),
      for (final s in widget.solicitudes) _tarjeta(s),
      const SizedBox(height: 16),
    ]);
  }
}

/// Escucha los pedidos de ingreso mientras se mira la pestaña de integrantes.
class _SolicitudesDelGrupo extends StatefulWidget {
  final GrupoCronograma grupo;
  final List<IntegranteGrupo> integrantes;
  final Future<void> Function() alCambiar;
  const _SolicitudesDelGrupo(
      {required this.grupo,
      required this.integrantes,
      required this.alCambiar});

  @override
  State<_SolicitudesDelGrupo> createState() => _SolicitudesDelGrupoState();
}

class _SolicitudesDelGrupoState extends State<_SolicitudesDelGrupo> {
  late final _stream = GruposService.streamSolicitudes(widget.grupo.id);

  @override
  Widget build(BuildContext context) => StreamBuilder<List<SolicitudDeIngreso>>(
        stream: _stream,
        builder: (context, snap) {
          if (snap.hasError) debugPrint('Solicitudes: ${snap.error}');
          return SolicitudesDeIngresoLista(
            solicitudes: snap.data ?? const [],
            integrantes: widget.integrantes,
            aprobar: (s, i) async {
              await GruposService.aprobarSolicitud(widget.grupo, s, i);
              await widget.alCambiar();
            },
            rechazar: (s) => GruposService.rechazarSolicitud(s.id),
          );
        },
      );
}

class _IntegrantesTab extends StatelessWidget {
  final GrupoCronograma grupo;
  final List<IntegranteGrupo> integrantes;
  final Future<void> Function() alCambiar;
  const _IntegrantesTab(
      {required this.grupo,
      required this.integrantes,
      required this.alCambiar});

  Future<void> _editar(BuildContext context, IntegranteGrupo? i) async {
    final l = context.l10n;
    final nombre = TextEditingController(text: i?.nombre ?? '');
    final correo = TextEditingController(text: i?.correo ?? '');
    String? error;
    // Corrección propuesta para un correo con el dominio mal escrito. La
    // primera vez se avisa; si la persona vuelve a tocar Guardar, se respeta.
    String? sugerencia;
    var avisado = false;
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => StatefulBuilder(
        builder: (c, setD) => AlertDialog(
          scrollable: true,
          title: Text(
              i == null ? l.cronoAgregarIntegrante : l.cronoEditarIntegrante),
          content: Column(mainAxisSize: MainAxisSize.min, children: [
            TextField(
              controller: nombre,
              autofocus: true,
              maxLength: 80,
              textCapitalization: TextCapitalization.words,
              decoration: InputDecoration(labelText: l.cronoNombre),
            ),
            TextField(
              controller: correo,
              keyboardType: TextInputType.emailAddress,
              onChanged: (_) => setD(() {
                error = null;
                sugerencia = null;
                avisado = false;
              }),
              decoration:
                  InputDecoration(labelText: l.cronoCorreo, errorText: error),
            ),
            if (sugerencia != null)
              Align(
                alignment: Alignment.centerLeft,
                child: TextButton.icon(
                  icon: const Icon(Icons.auto_fix_high, size: 18),
                  label: Text(l.cronoCorregir),
                  onPressed: () => setD(() {
                    correo.text = sugerencia!;
                    sugerencia = null;
                    error = null;
                    avisado = false;
                  }),
                ),
              ),
          ]),
          actions: [
            TextButton(
                onPressed: () => Navigator.pop(c, false),
                child: Text(l.cancelar)),
            FilledButton(
              onPressed: () {
                final texto = correo.text.trim();
                final norm = texto.isEmpty ? null : normalizarCorreo(texto);
                if (nombre.text.trim().isEmpty) return;
                if (texto.isNotEmpty && norm == null) {
                  setD(() => error = l.cronoCorreoInvalido);
                  return;
                }
                if (norm != null &&
                    integrantes.any((x) => x.id != i?.id && x.correo == norm)) {
                  setD(() => error = l.cronoCorreoRepetido);
                  return;
                }
                final propuesta = texto.isEmpty ? null : sugerirCorreo(texto);
                if (propuesta != null && !avisado) {
                  setD(() {
                    avisado = true;
                    sugerencia = propuesta;
                    error = l.cronoCorreoSugerencia(propuesta);
                  });
                  return;
                }
                Navigator.pop(c, true);
              },
              child: Text(l.guardar),
            ),
          ],
        ),
      ),
    );
    final n = nombre.text;
    final co = correo.text;
    _soltarDespues([nombre, correo]);
    if (ok != true) return;
    try {
      await GruposService.guardarIntegrante(grupo.id,
          id: i?.id,
          nombre: n,
          correo: co,
          correoAnterior: i?.correo,
          nombreGrupo: grupo.nombre,
          orden: i?.orden);
      await alCambiar();
    } catch (e) {
      if (context.mounted) _falloCrono(context, e);
    }
  }

  Future<void> _quitar(BuildContext context, IntegranteGrupo i) async {
    final l = context.l10n;
    if (!await _confirmarCrono(context, l.cronoConfirmarQuitar(i.nombre),
        boton: l.quitar)) {
      return;
    }
    try {
      await GruposService.eliminarIntegrante(grupo.id, i);
      await alCambiar();
    } catch (e) {
      if (context.mounted) _falloCrono(context, e);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    return Scaffold(
      floatingActionButton: FloatingActionButton.extended(
          onPressed: () => _editar(context, null),
          icon: const Icon(Icons.person_add),
          label: Text(l.cronoAgregarIntegrante)),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(12, 12, 12, 96),
        children: [
          OutlinedButton.icon(
              icon: const Icon(Icons.link),
              label: Text(l.invInvitar),
              onPressed: () => Navigator.push(
                  context,
                  MaterialPageRoute(
                      builder: (_) => InvitarScreen(grupo: grupo)))),
          const SizedBox(height: 12),
          _SolicitudesDelGrupo(
              grupo: grupo, integrantes: integrantes, alCambiar: alCambiar),
          Text(l.cronoIntegrantesAyuda,
              style: Theme.of(context).textTheme.bodySmall),
          const SizedBox(height: 8),
          for (final i in integrantes)
            Card(
              child: ListTile(
                leading: const Icon(Icons.person),
                title: Text(i.nombre),
                subtitle: Text(i.correo.isEmpty ? l.cronoSinCorreo : i.correo),
                onTap: () => _editar(context, i),
                trailing: IconButton(
                    tooltip: l.quitar,
                    icon: const Icon(Icons.delete_outline),
                    onPressed: () => _quitar(context, i)),
              ),
            ),
        ],
      ),
    );
  }
}

class _AjustesTab extends StatelessWidget {
  final GrupoCronograma grupo;
  final List<IntegranteGrupo> integrantes;
  final bool esDueno;
  final Future<void> Function() alCambiar;
  final VoidCallback alEliminar;
  const _AjustesTab({
    required this.grupo,
    required this.integrantes,
    required this.esDueno,
    required this.alCambiar,
    required this.alEliminar,
  });

  Future<void> _guardar(BuildContext context, Map<String, dynamic> c) async {
    try {
      await GruposService.actualizar(grupo.id, c);
      await alCambiar();
    } catch (e) {
      if (context.mounted) _falloCrono(context, e);
    }
  }

  Future<void> _nombre(BuildContext context) async {
    final t = await _pedirTextoCrono(context, context.l10n.cronoNombreGrupo,
        inicial: grupo.nombre);
    if (t == null || t.trim().isEmpty || !context.mounted) return;
    await _guardar(context, {'nombre': t.trim()});
  }

  Future<void> _aviso(BuildContext context) async {
    final t = await _pedirTextoCrono(context, context.l10n.cronoAviso,
        inicial: grupo.aviso,
        varias: true,
        ayuda: context.l10n.cronoAvisoAyuda);
    if (t == null || !context.mounted) return;
    await _guardar(context, {'aviso': t.trim()});
  }

  Future<void> _tipos(BuildContext context) async {
    final l = context.l10n;
    final tipos = [...grupo.tipos];
    final nuevo = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => StatefulBuilder(
        builder: (c, setD) => AlertDialog(
          title: Text(l.cronoTiposReunion),
          content: SizedBox(
            width: 360,
            child: SingleChildScrollView(
                child: Column(mainAxisSize: MainAxisSize.min, children: [
              Text(l.cronoTiposAyuda, style: Theme.of(c).textTheme.bodySmall),
              const SizedBox(height: 8),
              for (final t in tipos)
                ListTile(
                  dense: true,
                  title: Text(t.nombre),
                  trailing: IconButton(
                      icon: const Icon(Icons.close),
                      onPressed: () => setD(() => tipos.remove(t))),
                ),
              Row(children: [
                Expanded(
                    child: TextField(
                        controller: nuevo,
                        decoration: InputDecoration(labelText: l.cronoNombre))),
                IconButton(
                    icon: const Icon(Icons.add),
                    onPressed: () {
                      final n = nuevo.text.trim();
                      if (n.isEmpty || tipos.length >= 20) return;
                      setD(() {
                        tipos.add(TipoReunionGrupo(id: _idCorto(), nombre: n));
                        nuevo.clear();
                      });
                    }),
              ]),
            ])),
          ),
          actions: [
            TextButton(
                onPressed: () => Navigator.pop(c, false),
                child: Text(l.cancelar)),
            FilledButton(
                onPressed: () => Navigator.pop(c, true),
                child: Text(l.guardar)),
          ],
        ),
      ),
    );
    _soltarDespues([nuevo]);
    if (ok != true || !context.mounted) return;
    await _guardar(context, {
      'tiposReunion': [for (final t in tipos) t.aMapa()]
    });
  }

  Future<void> _editores(BuildContext context) async {
    final l = context.l10n;
    final elegidos = {...grupo.editores};
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => StatefulBuilder(
        builder: (c, setD) => AlertDialog(
          title: Text(l.cronoEditores),
          content: SizedBox(
            width: 360,
            child: ListView(shrinkWrap: true, children: [
              Text(l.cronoEditoresAyuda,
                  style: Theme.of(c).textTheme.bodySmall),
              for (final i in integrantes.where((x) => x.correo.isNotEmpty))
                CheckboxListTile(
                  dense: true,
                  title: Text(i.nombre),
                  subtitle: Text(i.correo),
                  value: elegidos.contains(i.correo),
                  onChanged: (v) => setD(() {
                    if (v == true) {
                      elegidos.add(i.correo);
                    } else {
                      elegidos.remove(i.correo);
                    }
                  }),
                ),
            ]),
          ),
          actions: [
            TextButton(
                onPressed: () => Navigator.pop(c, false),
                child: Text(l.cancelar)),
            FilledButton(
                onPressed: () => Navigator.pop(c, true),
                child: Text(l.guardar)),
          ],
        ),
      ),
    );
    if (ok != true || !context.mounted) return;
    await _guardar(context, {'editores': elegidos.toList()});
  }

  Future<void> _eliminar(BuildContext context) async {
    final l = context.l10n;
    if (!await _confirmarCrono(context, l.cronoConfirmarEliminarGrupo)) return;
    try {
      await GruposService.eliminarGrupo(grupo.id);
      alEliminar();
    } catch (e) {
      if (context.mounted) _falloCrono(context, e);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    return ListView(
      padding: rellenoFormulario(context),
      children: [
        ListTile(
          leading: const Icon(Icons.edit),
          title: Text(l.cronoNombreGrupo),
          subtitle: Text(grupo.nombre),
          onTap: () => _nombre(context),
        ),
        ListTile(
          leading: const Icon(Icons.view_column),
          title: Text(l.cronoColumnas),
          subtitle: Text(grupo.columnas.map((c) => c.nombre).join(', ')),
          onTap: () async {
            final cambio = await Navigator.push<bool>(
                context,
                MaterialPageRoute(
                    builder: (_) => ColumnasEditorScreen(grupo: grupo)));
            if (cambio == true) await alCambiar();
          },
        ),
        ListTile(
          leading: const Icon(Icons.event),
          title: Text(l.cronoTiposReunion),
          subtitle: Text(grupo.tipos.isEmpty
              ? l.cronoSinTipos
              : grupo.tipos.map((t) => t.nombre).join(', ')),
          onTap: () => _tipos(context),
        ),
        ListTile(
          leading: const Icon(Icons.campaign),
          title: Text(l.cronoAviso),
          subtitle: Text(grupo.aviso.trim().isEmpty ? '—' : grupo.aviso.trim(),
              maxLines: 2, overflow: TextOverflow.ellipsis),
          onTap: () => _aviso(context),
        ),
        if (esDueno)
          SwitchListTile(
            secondary: const Icon(Icons.meeting_room),
            title: Text(l.cronoSalasAutomaticas),
            subtitle: Text(l.cronoSalasAutomaticasAyuda),
            value: grupo.salasAutomaticas,
            onChanged: (v) => _guardar(context, {'salasAutomaticas': v}),
          ),
        if (esDueno)
          ListTile(
            leading: const Icon(Icons.admin_panel_settings),
            title: Text(l.cronoEditores),
            subtitle: Text(grupo.editores.isEmpty
                ? l.cronoSoloLider
                : '${grupo.editores.length}'),
            onTap: () => _editores(context),
          ),
        ListTile(
          leading: const Icon(Icons.auto_delete_outlined),
          title: Text(l.cronoVencimientoNota(kMesesDeVidaDeUnaFecha)),
        ),
        if (esDueno) ...[
          const Divider(),
          ListTile(
            leading: Icon(Icons.delete_forever,
                color: Theme.of(context).colorScheme.error),
            title: Text(l.cronoEliminarGrupo,
                style: TextStyle(color: Theme.of(context).colorScheme.error)),
            onTap: () => _eliminar(context),
          ),
        ],
      ],
    );
  }
}

/// El editor de las columnas de un grupo: agregar, renombrar, cambiar el tipo,
/// elegir quién las ve, ordenar y borrar.
class ColumnasEditorScreen extends StatefulWidget {
  final GrupoCronograma grupo;
  const ColumnasEditorScreen({super.key, required this.grupo});

  @override
  State<ColumnasEditorScreen> createState() => _ColumnasEditorScreenState();
}

class _ColumnasEditorScreenState extends State<ColumnasEditorScreen> {
  late final List<ColumnaCronograma> _cols = [...widget.grupo.columnas];
  bool _guardando = false;

  Future<void> _editar(int? indice) async {
    final l = context.l10n;
    final existente = indice == null ? null : _cols[indice];
    final nombre = TextEditingController(text: existente?.nombre ?? '');
    final opciones =
        TextEditingController(text: existente?.opciones.join(', ') ?? '');
    var tipo = existente?.tipo ?? TipoColumna.texto;
    var visible = existente?.visible ?? true;
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => StatefulBuilder(
        builder: (c, setD) => AlertDialog(
          title: Text(
              existente == null ? l.cronoAgregarColumna : l.cronoEditarColumna),
          content: SingleChildScrollView(
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              TextField(
                controller: nombre,
                autofocus: true,
                maxLength: 40,
                decoration: InputDecoration(labelText: l.cronoNombre),
              ),
              DropdownButtonFormField<TipoColumna>(
                initialValue: tipo,
                decoration: InputDecoration(labelText: l.cronoTipoColumna),
                items: [
                  for (final t in TipoColumna.values)
                    DropdownMenuItem(
                        value: t, child: Text(_nombreTipoColumna(l, t))),
                ],
                onChanged: (v) => setD(() => tipo = v ?? tipo),
              ),
              if (tipo == TipoColumna.lista)
                TextField(
                  controller: opciones,
                  decoration: InputDecoration(labelText: l.cronoOpciones),
                ),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(l.cronoVisibleTodos),
                value: visible,
                onChanged: (v) => setD(() => visible = v),
              ),
            ]),
          ),
          actions: [
            TextButton(
                onPressed: () => Navigator.pop(c, false),
                child: Text(l.cancelar)),
            FilledButton(
                onPressed: () {
                  if (nombre.text.trim().isEmpty) return;
                  Navigator.pop(c, true);
                },
                child: Text(l.guardar)),
          ],
        ),
      ),
    );
    final n = nombre.text.trim();
    final ops = [
      for (final o in opciones.text.split(','))
        if (o.trim().isNotEmpty) o.trim()
    ];
    _soltarDespues([nombre, opciones]);
    if (ok != true) return;
    setState(() {
      final nueva = existente == null
          ? ColumnaCronograma.nueva(n, tipo, visible: visible, opciones: ops)
          : existente.copiar(
              nombre: n, tipo: tipo, visible: visible, opciones: ops);
      if (indice == null) {
        _cols.add(nueva);
      } else {
        _cols[indice] = nueva;
      }
    });
  }

  Future<void> _guardar() async {
    final l = context.l10n;
    if (columnaDePersona(_cols) == null) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(l.cronoColumnaPersonaFalta)));
      return;
    }
    setState(() => _guardando = true);
    try {
      await GruposService.actualizar(widget.grupo.id, {
        'columnas': [for (final c in _cols) c.aMapa()]
      });
      if (mounted) Navigator.pop(context, true);
    } catch (e) {
      if (mounted) _falloCrono(context, e);
      if (mounted) setState(() => _guardando = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    return Scaffold(
      appBar: AppBarAtras(
        title: Text(l.cronoColumnas),
        actions: [
          TextButton(
              onPressed: _guardando ? null : _guardar, child: Text(l.guardar)),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
          onPressed: _cols.length >= 30 ? null : () => _editar(null),
          icon: const Icon(Icons.add),
          label: Text(l.cronoAgregarColumna)),
      body: ReorderableListView.builder(
        padding: const EdgeInsets.fromLTRB(8, 8, 8, 96),
        itemCount: _cols.length,
        onReorder: (a, b) => setState(() {
          if (b > a) b -= 1;
          _cols.insert(b, _cols.removeAt(a));
        }),
        itemBuilder: (context, i) {
          final c = _cols[i];
          return Card(
            key: ValueKey(c.id),
            child: ListTile(
              title: Text(c.nombre),
              subtitle: Text(
                  '${_nombreTipoColumna(l, c.tipo)}${c.visible ? '' : ' · ${l.cronoSoloLider}'}'),
              onTap: () => _editar(i),
              trailing: Row(mainAxisSize: MainAxisSize.min, children: [
                IconButton(
                    tooltip: l.eliminar,
                    icon: const Icon(Icons.delete_outline),
                    onPressed: () => setState(() => _cols.removeAt(i))),
                ReorderableDragStartListener(
                    index: i, child: const Icon(Icons.drag_handle)),
              ]),
            ),
          );
        },
      ),
    );
  }
}

/// Armar o editar una fecha: día, tipo, nota y una fila por persona, con los
/// campos que pidan las columnas del grupo.
class ReunionEditorScreen extends StatefulWidget {
  final GrupoCronograma grupo;
  final List<IntegranteGrupo> integrantes;
  final ReunionCronograma? reunion;
  final DateTime fechaInicial;

  /// Si el mes ya es "solo para quienes figuran", una fecha nueva también.
  final bool soloDelMesInicial;
  const ReunionEditorScreen({
    super.key,
    required this.grupo,
    required this.integrantes,
    required this.reunion,
    required this.fechaInicial,
    this.soloDelMesInicial = false,
  });

  @override
  State<ReunionEditorScreen> createState() => _ReunionEditorScreenState();
}

class _ReunionEditorScreenState extends State<ReunionEditorScreen> {
  late DateTime _fecha = widget.fechaInicial;
  late String _tipoId = widget.reunion?.tipoId ?? '';
  late bool _soloParticipantes = widget.reunion?.soloParticipantes ?? false;
  late final bool _soloDelMes =
      widget.reunion?.soloDelMes ?? widget.soloDelMesInicial;
  late final TextEditingController _nota =
      TextEditingController(text: widget.reunion?.nota ?? '');
  final List<FilaCronograma> _filas = [];
  final Map<String, TextEditingController> _ctrl = {};
  bool _guardando = false;
  bool _repetir = false;
  int _semanasMas = 3;
  bool _tipoManual = false;
  bool _tipoInicializado = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_tipoInicializado) return;
    _tipoInicializado = true;
    if (widget.reunion == null && _tipoId.isEmpty) {
      _tipoId = _tipoDelDia(_fecha);
    }
  }

  /// El tipo de reunión que lleva el nombre del día de la semana de [d] ('' si
  /// el grupo no tiene uno).
  String _tipoDelDia(DateTime d) {
    final dia = MaterialLocalizations.of(context)
        .formatFullDate(d)
        .split(RegExp(r'[ ,]'))
        .first;
    return tipoParaDia(dia, widget.grupo.tipos);
  }

  @override
  void initState() {
    super.initState();
    final r = widget.reunion;
    if (r != null) {
      for (final f in r.filas) {
        _filas.add(FilaCronograma(id: f.id, valores: {...f.valores}));
      }
      _cargarPrivados(r);
    }
  }

  Future<void> _cargarPrivados(ReunionCronograma r) async {
    final privados = await GruposService.cargarPrivados(widget.grupo.id, r.id);
    if (!mounted || privados.isEmpty) return;
    setState(() {
      for (final f in _filas) {
        final p = privados[f.id];
        if (p == null) continue;
        f.valores.addAll(p);
        // Los campos de texto ya pueden estar creados (vacíos) antes de que
        // lleguen los datos privados: se les pone el valor para que se vea y
        // para que guardar no lo borre.
        for (final e in p.entries) {
          final c = _ctrl['${f.id}|${e.key}'];
          if (c != null && (e.value is String || e.value is num)) {
            c.text = '${e.value}';
          }
        }
      }
    });
  }

  @override
  void dispose() {
    _nota.dispose();
    for (final c in _ctrl.values) {
      c.dispose();
    }
    super.dispose();
  }

  TextEditingController _controlador(String filaId, String colId, String ini) =>
      _ctrl.putIfAbsent(
          '$filaId|$colId', () => TextEditingController(text: ini));

  Future<void> _copiarDeOtra() async {
    final origen = await showDialog<ReunionCronograma>(
      context: context,
      builder: (_) => _ElegirReunionDialog(
          grupoId: widget.grupo.id,
          mesInicial: DateTime(_fecha.year, _fecha.month - 1, 1)),
    );
    if (origen == null || !mounted) return;
    final privados =
        await GruposService.cargarPrivados(widget.grupo.id, origen.id);
    if (!mounted) return;
    setState(() {
      // Los campos de texto se vuelven a crear con los valores copiados.
      final viejos = _ctrl.values.toList();
      _ctrl.clear();
      _soltarDespues(viejos);
      _filas
        ..clear()
        ..addAll(copiarFilas([
          for (final f in origen.filas)
            FilaCronograma(
                id: f.id, valores: {...f.valores, ...?privados[f.id]})
        ]));
      _tipoId = origen.tipoId;
      _tipoManual = true;
      _nota.text = origen.nota;
    });
  }

  Future<void> _elegirFecha() async {
    final f = await showDatePicker(
      context: context,
      initialDate: _fecha,
      firstDate: DateTime(2020),
      lastDate: DateTime(2100),
    );
    if (f == null) return;
    setState(() {
      _fecha = f;
      if (widget.reunion == null && !_tipoManual) _tipoId = _tipoDelDia(f);
    });
  }

  Future<void> _guardar() async {
    setState(() => _guardando = true);
    try {
      final fechas = widget.reunion == null && _repetir
          ? fechasSemanales(_fecha, _semanasMas)
          : [_fecha];
      for (var i = 0; i < fechas.length; i++) {
        await GruposService.guardarReunion(
          widget.grupo.id,
          id: i == 0 ? widget.reunion?.id : null,
          fecha: fechaIso(fechas[i]),
          tipoId: _tipoId,
          nota: _nota.text,
          filas: i == 0 ? _filas : copiarFilas(_filas),
          columnas: widget.grupo.columnas,
          soloParticipantes: _soloParticipantes,
          soloDelMes: _soloDelMes,
        );
      }
      if (mounted) Navigator.pop(context, true);
    } catch (e) {
      if (mounted) _falloCrono(context, e);
      if (mounted) setState(() => _guardando = false);
    }
  }

  Future<void> _eliminar() async {
    final l = context.l10n;
    if (!await _confirmarCrono(context, l.cronoConfirmarEliminarFecha)) return;
    try {
      await GruposService.eliminarReunion(widget.grupo.id, widget.reunion!.id);
      if (mounted) Navigator.pop(context, true);
    } catch (e) {
      if (mounted) _falloCrono(context, e);
    }
  }

  /// Instrumentos agregados en esta pantalla (todavía pueden no estar en el
  /// grupo si falló el guardado).
  final List<String> _instrumentosNuevos = [];

  List<String> _instrumentosDe(ColumnaCronograma c) {
    final base = instrumentosParaCanal(c, widget.grupo.columnas);
    return [
      ...base,
      for (final n in _instrumentosNuevos)
        if (!base.any((o) => o.toLowerCase() == n.toLowerCase())) n
    ];
  }

  /// Suma un instrumento escrito por la persona a la lista del grupo, para que
  /// quede disponible la próxima vez y para los demás editores.
  Future<void> _agregarInstrumento(
      ColumnaCronograma canal, String nombre) async {
    final actuales = _instrumentosDe(canal);
    if (actuales.any((o) => o.toLowerCase() == nombre.toLowerCase())) return;
    setState(() => _instrumentosNuevos.add(nombre));
    try {
      final nuevas = [
        for (final c in widget.grupo.columnas)
          (c.id == canal.id ? c.copiar(opciones: _instrumentosDe(canal)) : c)
              .aMapa()
      ];
      await GruposService.actualizar(widget.grupo.id, {'columnas': nuevas});
    } catch (e) {
      if (mounted) _falloCrono(context, e);
    }
  }

  Widget _campo(FilaCronograma f, ColumnaCronograma c) {
    final v = f.valores[c.id];
    switch (c.tipo) {
      case TipoColumna.persona:
        final ids = widget.integrantes.map((i) => i.id).toSet();
        return DropdownButtonFormField<String>(
          initialValue: ids.contains(v) ? v as String : null,
          isExpanded: true,
          decoration: InputDecoration(labelText: c.nombre),
          items: [
            for (final i in widget.integrantes)
              DropdownMenuItem(value: i.id, child: Text(i.nombre)),
          ],
          onChanged: (x) => setState(() => f.valores[c.id] = x ?? ''),
        );
      case TipoColumna.canal:
        return _CanalesEditor(
          key: ValueKey('canales${f.id}${c.id}'),
          titulo: c.nombre,
          inicial: v is List
              ? [for (final x in v) _mapaDe(x)]
              : const <Map<String, dynamic>>[],
          instrumentos: _instrumentosDe(c),
          onChanged: (lista) => setState(() => f.valores[c.id] = lista),
          onInstrumentoNuevo: (nombre) => _agregarInstrumento(c, nombre),
        );
      case TipoColumna.siNo:
        return SwitchListTile(
          dense: true,
          contentPadding: EdgeInsets.zero,
          title: Text(c.nombre),
          value: v == true,
          onChanged: (x) => setState(() => f.valores[c.id] = x),
        );
      case TipoColumna.numero:
        return TextField(
          controller: _controlador(f.id, c.id, v == null ? '' : '$v'),
          keyboardType: TextInputType.number,
          decoration: InputDecoration(labelText: c.nombre),
          onChanged: (t) => f.valores[c.id] = num.tryParse(t.trim()),
        );
      case TipoColumna.hora:
        return ListTile(
          dense: true,
          contentPadding: EdgeInsets.zero,
          title: Text(c.nombre),
          subtitle:
              Text((v as String?)?.isNotEmpty == true ? v as String : '—'),
          trailing: const Icon(Icons.schedule),
          onTap: () async {
            final h = await showTimePicker(
                context: context, initialTime: TimeOfDay.now());
            if (h == null) return;
            setState(() => f.valores[c.id] =
                '${h.hour.toString().padLeft(2, '0')}:${h.minute.toString().padLeft(2, '0')}');
          },
        );
      case TipoColumna.lista:
        final opciones = c.opciones;
        return DropdownButtonFormField<String>(
          initialValue: opciones.contains(v) ? v as String : null,
          isExpanded: true,
          decoration: InputDecoration(labelText: c.nombre),
          items: [
            for (final o in opciones)
              DropdownMenuItem(value: o, child: Text(o)),
          ],
          onChanged: (x) => setState(() => f.valores[c.id] = x ?? ''),
        );
      case TipoColumna.texto:
        return TextField(
          controller: _controlador(f.id, c.id, (v as String?) ?? ''),
          maxLength: 200,
          decoration: InputDecoration(labelText: c.nombre),
          onChanged: (t) => f.valores[c.id] = t,
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final ml = MaterialLocalizations.of(context);
    final g = widget.grupo;
    final nombres = {for (final i in widget.integrantes) i.id: i.nombre};
    final avisos = avisosDeFilas(g.columnas, _filas, nombres);
    return Scaffold(
      appBar: AppBarAtras(
        title: Text(
            widget.reunion == null ? l.cronoAgregarFecha : l.cronoEditarFecha),
        actions: [
          if (widget.reunion != null)
            IconButton(
                tooltip: l.eliminar,
                icon: const Icon(Icons.delete_outline),
                onPressed: _eliminar),
          TextButton(
              onPressed: _guardando ? null : _guardar, child: Text(l.guardar)),
        ],
      ),
      body: SafeArea(
        child: ListView(
          padding: rellenoFormulario(context),
          children: [
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const Icon(Icons.calendar_today),
              title: Text(l.cronoFecha),
              subtitle: Text(ml.formatFullDate(_fecha)),
              onTap: _elegirFecha,
            ),
            if (g.tipos.isNotEmpty)
              DropdownButtonFormField<String>(
                key: ValueKey('tipo$_tipoId'),
                initialValue:
                    g.tipos.any((t) => t.id == _tipoId) ? _tipoId : null,
                decoration: InputDecoration(labelText: l.cronoTipoReunion),
                items: [
                  for (final t in g.tipos)
                    DropdownMenuItem(value: t.id, child: Text(t.nombre)),
                ],
                onChanged: (x) => setState(() {
                  _tipoId = x ?? '';
                  _tipoManual = true;
                }),
              ),
            TextField(
              controller: _nota,
              maxLength: 300,
              decoration: InputDecoration(labelText: l.cronoNota),
            ),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              secondary: const Icon(Icons.lock_outline),
              title: Text(l.cronoSoloParticipantes),
              subtitle: Text(l.cronoSoloParticipantesAyuda),
              value: _soloParticipantes,
              onChanged: (x) => setState(() => _soloParticipantes = x),
            ),
            if (avisos.isNotEmpty)
              Card(
                color: Theme.of(context).colorScheme.errorContainer,
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      for (final a in avisos)
                        Row(children: [
                          const Icon(Icons.warning_amber, size: 18),
                          const SizedBox(width: 6),
                          Expanded(child: Text(_textoAviso(l, a))),
                        ]),
                    ],
                  ),
                ),
              ),
            if (widget.reunion == null) ...[
              OutlinedButton.icon(
                icon: const Icon(Icons.copy_all),
                label: Text(l.cronoCopiarDeOtra),
                onPressed: _copiarDeOtra,
              ),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(l.cronoRepetirSemanal),
                value: _repetir,
                onChanged: (x) => setState(() => _repetir = x),
              ),
              if (_repetir)
                Row(children: [
                  Expanded(child: Text(l.cronoRepetirSemanasMas)),
                  DropdownButton<int>(
                    value: _semanasMas,
                    items: [
                      for (var n = 1; n <= 12; n++)
                        DropdownMenuItem(value: n, child: Text('$n')),
                    ],
                    onChanged: (x) => setState(() => _semanasMas = x ?? 3),
                  ),
                ]),
              if (_repetir)
                Text(l.cronoRepetirResumen(_semanasMas + 1),
                    style: Theme.of(context).textTheme.bodySmall),
            ],
            const SizedBox(height: 8),
            for (final f in _filas)
              Card(
                key: ValueKey(f.id),
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(12, 4, 4, 12),
                  child: Column(children: [
                    Align(
                      alignment: Alignment.centerRight,
                      child: IconButton(
                          tooltip: l.quitar,
                          icon: const Icon(Icons.close),
                          onPressed: () => setState(() => _filas.remove(f))),
                    ),
                    for (final c in g.columnas)
                      Padding(
                        padding: const EdgeInsets.only(right: 8, bottom: 4),
                        child: _campo(f, c),
                      ),
                  ]),
                ),
              ),
            OutlinedButton.icon(
              icon: const Icon(Icons.person_add_alt),
              label: Text(l.cronoAgregarFila),
              onPressed: _filas.length >= 80
                  ? null
                  : () => setState(() => _filas.add(FilaCronograma())),
            ),
          ],
        ),
      ),
    );
  }
}

/// Lista las fechas de un mes (con flechas para cambiar de mes) y devuelve la
/// elegida, para copiar sus filas a una fecha nueva.
class _ElegirReunionDialog extends StatefulWidget {
  final String grupoId;
  final DateTime mesInicial;
  const _ElegirReunionDialog({required this.grupoId, required this.mesInicial});

  @override
  State<_ElegirReunionDialog> createState() => _ElegirReunionDialogState();
}

class _ElegirReunionDialogState extends State<_ElegirReunionDialog> {
  late DateTime _mes =
      DateTime(widget.mesInicial.year, widget.mesInicial.month, 1);
  late Future<List<ReunionCronograma>> _futuro = _cargar();

  Future<List<ReunionCronograma>> _cargar() =>
      GruposService.cargarReunionesDelMes(
          widget.grupoId, _mes.year, _mes.month);

  void _cambiar(int delta) {
    setState(() {
      _mes = DateTime(_mes.year, _mes.month + delta, 1);
      _futuro = _cargar();
    });
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final ml = MaterialLocalizations.of(context);
    return AlertDialog(
      title: Text(l.cronoCopiarTitulo),
      content: SizedBox(
        width: double.maxFinite,
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Row(children: [
            IconButton(
                icon: const Icon(Icons.chevron_left),
                onPressed: () => _cambiar(-1)),
            Expanded(
                child: Text(ml.formatMonthYear(_mes),
                    textAlign: TextAlign.center)),
            IconButton(
                icon: const Icon(Icons.chevron_right),
                onPressed: () => _cambiar(1)),
          ]),
          Flexible(
            child: FutureBuilder<List<ReunionCronograma>>(
              future: _futuro,
              builder: (context, snap) {
                if (snap.connectionState != ConnectionState.done) {
                  return const Padding(
                      padding: EdgeInsets.all(24),
                      child: Center(child: CircularProgressIndicator()));
                }
                final rs = snap.data ?? const <ReunionCronograma>[];
                if (rs.isEmpty) {
                  return Padding(
                      padding: const EdgeInsets.all(24),
                      child: Text(l.cronoCopiarVacio,
                          textAlign: TextAlign.center));
                }
                return ListView(shrinkWrap: true, children: [
                  for (final r in rs)
                    ListTile(
                      title: Text(fechaDesdeIso(r.fecha) == null
                          ? r.fecha
                          : ml.formatMediumDate(fechaDesdeIso(r.fecha)!)),
                      subtitle: Text(l.cronoCopiarPersonas(r.filas.length)),
                      onTap: () => Navigator.pop(context, r),
                    ),
                ]);
              },
            ),
          ),
        ]),
      ),
      actions: [
        TextButton(
            onPressed: () => Navigator.pop(context), child: Text(l.cancelar)),
      ],
    );
  }
}

// --- Editor de canales: una fila por canal (número + instrumento) ---

/// Valor interno de la opción "Agregar instrumento" de la lista.
const String _kAgregarInstrumento = '\u0000agregar';

class _FilaCanalEdit {
  static int _contador = 0;
  final int id = _contador++;
  final TextEditingController numero;
  String instrumento;
  _FilaCanalEdit(int? n, this.instrumento)
      : numero = TextEditingController(text: n == null ? '' : '$n');
}

/// Los canales de una persona en una fecha: cada uno es un número y un
/// instrumento, y "+ Canal" suma otra fila.
class _CanalesEditor extends StatefulWidget {
  final String titulo;
  final List<Map<String, dynamic>> inicial;
  final List<String> instrumentos;
  final ValueChanged<List<Map<String, dynamic>>> onChanged;

  /// Se llama cuando la persona escribe un instrumento que no estaba en la
  /// lista, para que se guarde en el grupo y quede disponible para todos.
  final Future<void> Function(String) onInstrumentoNuevo;
  const _CanalesEditor({
    super.key,
    required this.titulo,
    required this.inicial,
    required this.instrumentos,
    required this.onChanged,
    required this.onInstrumentoNuevo,
  });

  @override
  State<_CanalesEditor> createState() => _CanalesEditorState();
}

class _CanalesEditorState extends State<_CanalesEditor> {
  late final List<_FilaCanalEdit> _filas = [
    for (final m in widget.inicial)
      _FilaCanalEdit(m['n'] is int ? m['n'] as int : null,
          (m['e'] as String? ?? '').trim()),
  ];

  @override
  void dispose() {
    for (final f in _filas) {
      f.numero.dispose();
    }
    super.dispose();
  }

  /// Pide el nombre de un instrumento nuevo; null si se cancela o queda vacío.
  Future<String?> _pedirInstrumento() async {
    final l = context.l10n;
    final ctrl = TextEditingController();
    final r = await showDialog<String>(
      context: context,
      builder: (c) => AlertDialog(
        scrollable: true,
        title: Text(l.cronoAgregarInstrumento),
        content: TextField(
          controller: ctrl,
          autofocus: true,
          maxLength: 40,
          textCapitalization: TextCapitalization.sentences,
          decoration: InputDecoration(labelText: l.cronoColInstrumento),
          onSubmitted: (t) => Navigator.pop(c, t),
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(c), child: Text(l.cancelar)),
          FilledButton(
              onPressed: () => Navigator.pop(c, ctrl.text),
              child: Text(l.guardar)),
        ],
      ),
    );
    _soltarDespues([ctrl]);
    final t = r?.trim() ?? '';
    return t.isEmpty ? null : t;
  }

  void _avisar() => widget.onChanged(normalizarCanales([
        for (final f in _filas)
          {'n': int.tryParse(f.numero.text.trim()), 'e': f.instrumento}
      ]));

  /// Las opciones del instrumento, más el valor que ya tenía la fila si no
  /// está en la lista (para no perderlo).
  List<String> _opcionesDe(_FilaCanalEdit f) {
    final base = widget.instrumentos;
    if (f.instrumento.isEmpty) return base;
    for (final o in base) {
      if (o.toLowerCase() == f.instrumento.toLowerCase()) {
        f.instrumento = o;
        return base;
      }
    }
    return [...base, f.instrumento];
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(top: 4, bottom: 6),
          child:
              Text(widget.titulo, style: Theme.of(context).textTheme.bodySmall),
        ),
        for (final f in _filas)
          Padding(
            key: ValueKey('canal${f.id}'),
            padding: const EdgeInsets.only(bottom: 8),
            child: Row(
              children: [
                SizedBox(
                  width: 76,
                  child: TextField(
                    controller: f.numero,
                    keyboardType: TextInputType.number,
                    inputFormatters: [
                      FilteringTextInputFormatter.digitsOnly,
                      LengthLimitingTextInputFormatter(3),
                    ],
                    decoration: InputDecoration(labelText: l.cronoCanalNumero),
                    onChanged: (_) => _avisar(),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: DropdownButtonFormField<String>(
                    key: ValueKey('inst${f.id}-${f.instrumento}'),
                    initialValue: f.instrumento.isEmpty ? null : f.instrumento,
                    isExpanded: true,
                    decoration:
                        InputDecoration(labelText: l.cronoColInstrumento),
                    items: [
                      for (final o in _opcionesDe(f))
                        DropdownMenuItem(value: o, child: Text(o)),
                      DropdownMenuItem(
                        value: _kAgregarInstrumento,
                        child: Row(children: [
                          Icon(Icons.add, size: 18, color: context.acento),
                          const SizedBox(width: 6),
                          Flexible(
                              child: Text(l.cronoAgregarInstrumento,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(color: context.acento))),
                        ]),
                      ),
                    ],
                    onChanged: (x) async {
                      if (x == _kAgregarInstrumento) {
                        final nuevo = await _pedirInstrumento();
                        if (nuevo == null || !mounted) {
                          // Vuelve a mostrar lo que tenía la fila.
                          setState(() {});
                          return;
                        }
                        await widget.onInstrumentoNuevo(nuevo);
                        if (!mounted) return;
                        setState(() => f.instrumento = nuevo);
                      } else {
                        setState(() => f.instrumento = x ?? '');
                      }
                      _avisar();
                    },
                  ),
                ),
                IconButton(
                  tooltip: l.cronoQuitarCanal,
                  icon: const Icon(Icons.close),
                  onPressed: () {
                    setState(() => _filas.remove(f));
                    f.numero.dispose();
                    _avisar();
                  },
                ),
              ],
            ),
          ),
        Align(
          alignment: Alignment.centerLeft,
          child: OutlinedButton.icon(
            onPressed: () =>
                setState(() => _filas.add(_FilaCanalEdit(null, ''))),
            icon: const Icon(Icons.add, size: 18),
            label: Text(l.cronoAgregarCanal),
          ),
        ),
      ],
    );
  }
}
