// Alertas, modo show y caché de PDF. Parte de main.dart (ver su lista de `part`).
part of '../main.dart';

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
