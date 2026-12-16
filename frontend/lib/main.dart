import 'dart:async';

import 'dart:convert';

import 'dart:io' show Directory, File;

import 'dart:math';

import 'dart:ui' show PlatformDispatcher;

// `Source` es el de Firestore (de dónde leer).
import 'package:audioplayers/audioplayers.dart' hide Source;

import 'package:just_audio/just_audio.dart' as ja;

import 'package:cloud_firestore/cloud_firestore.dart';

import 'package:file_picker/file_picker.dart';

import 'package:firebase_app_check/firebase_app_check.dart';

import 'package:firebase_auth/firebase_auth.dart';

import 'package:firebase_core/firebase_core.dart';

import 'package:firebase_crashlytics/firebase_crashlytics.dart';

import 'package:firebase_messaging/firebase_messaging.dart';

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
import 'package:in_app_purchase/in_app_purchase.dart';
import 'package:in_app_purchase_android/in_app_purchase_android.dart';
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

// El resto de la app, en archivos `part`: comparten imports y miembros privados
// con este archivo (es una sola biblioteca).
part 'partes/modelos.dart';
part 'partes/apariencia.dart';
part 'partes/cifrados.dart';
part 'partes/cuentas.dart';
part 'partes/archivos.dart';
part 'partes/servicios_sala.dart';
part 'partes/audio_android.dart';
part 'partes/datos_sala.dart';
part 'partes/app.dart';
part 'partes/ingreso.dart';
part 'partes/uso_en_vivo.dart';
part 'partes/inicio.dart';
part 'partes/guia_y_ajustes.dart';
part 'partes/salas.dart';
part 'partes/pedidos.dart';
part 'partes/setlist.dart';
part 'partes/bibliotecas.dart';
part 'partes/visores.dart';
part 'partes/sonidista.dart';
part 'partes/cronograma_logica.dart';
part 'partes/cronograma_servicio.dart';
part 'partes/cronograma_pantallas.dart';
part 'partes/cronograma_invitaciones.dart';
part 'partes/cronograma_edicion.dart';
part 'partes/cobro.dart';
part 'partes/avisos.dart';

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
