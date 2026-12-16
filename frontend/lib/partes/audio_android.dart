// Motores de audio en Android. Parte de main.dart (ver su lista de `part`).
part of '../main.dart';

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
