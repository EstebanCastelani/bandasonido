// Módulo Escenario: plano 2D de la distribución de la banda en el escenario.
//
// Excepción aprobada por el dueño (2-dic-2026) a la regla "toda la UI vive en
// main.dart": este módulo vive en su propio archivo (ver
// docs/escenario-etapa-1.md y docs/escenario-etapa-2.md). main.dart solo
// importa la pestaña (EscenarioTab).
//
// Datos: un documento por sala, salas/{codigo}/escenario/principal, con el
// dueño (uid de la cuenta registrada que lo creó), una versión que sube de a
// uno en cada guardado y hasta 40 elementos. Las reglas de Firestore hacen
// cumplir quién escribe; el contenido de cada elemento (largos, rangos) lo
// valida esta app al escribir y al leer, porque las reglas no pueden recorrer
// una lista.
import 'dart:async';
import 'dart:math';

import 'package:appsonido_frontend/l10n/app_localizations.dart';
import 'package:appsonido_frontend/main.dart'
    show AppColorX, AuthService, L10nContexto;
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';

// --- LÍMITES (los mismos que firestore.rules y docs/escenario-etapa-2.md) ---

const int kMaxElementosEscenario = 40;
const int kMaxNombreEscenario = 80;
const int kMaxNombreElemento = 40;
const int kMaxIntegrante = 40;
const int kMaxConexion = 40;
const int kMaxNotasElemento = 200;
const int kMaxCanal = 99;

/// El plano se mide de 0 a [kPosMax] en cada eje (proporción del ancho y del
/// alto), así se ve igual en cualquier pantalla.
const int kPosMax = 1000;

/// Segundos sin cambios antes de guardar solos (autoguardado).
const Duration kEsperaAutoguardado = Duration(milliseconds: 1500);

// --- MODELO ---

enum TipoElemento {
  voz,
  coro,
  guitarra,
  bajo,
  teclado,
  bateria,
  percusion,
  monitor,
  otro;

  /// El tipo guardado; lo que no se reconoce (una versión futura) es "otro".
  static TipoElemento deClave(Object? clave) {
    for (final t in values) {
      if (t.name == clave) return t;
    }
    return otro;
  }

  IconData get icono => switch (this) {
        voz => Icons.mic,
        coro => Icons.groups,
        guitarra => Icons.music_note,
        bajo => Icons.multitrack_audio,
        teclado => Icons.piano,
        bateria => Icons.album,
        percusion => Icons.blur_circular,
        monitor => Icons.speaker,
        otro => Icons.category,
      };

  /// Las voces se dibujan redondas, los monitores con base ancha y el resto
  /// como cuadrados redondeados: así se distinguen sin depender del color.
  BorderRadius get forma => switch (this) {
        voz || coro || bateria || percusion => BorderRadius.circular(26),
        monitor => const BorderRadius.only(
            topLeft: Radius.circular(6),
            topRight: Radius.circular(6),
            bottomLeft: Radius.circular(22),
            bottomRight: Radius.circular(22)),
        _ => BorderRadius.circular(8),
      };

  Color color(BuildContext context) => switch (this) {
        voz || coro => const Color(0xFFFFB74D),
        bateria || percusion => const Color(0xFF4DB6AC),
        monitor => const Color(0xFF9E9E9E),
        otro => const Color(0xFFBA68C8),
        _ => context.acento,
      };

  String nombre(AppLocalizations l) => switch (this) {
        voz => l.escenarioTipoVoz,
        coro => l.escenarioTipoCoro,
        guitarra => l.escenarioTipoGuitarra,
        bajo => l.escenarioTipoBajo,
        teclado => l.escenarioTipoTeclado,
        bateria => l.escenarioTipoBateria,
        percusion => l.escenarioTipoPercusion,
        monitor => l.escenarioTipoMonitor,
        otro => l.escenarioTipoOtro,
      };
}

String _recortar(Object? v, int max) {
  final s = v is String ? v.trim() : '';
  return s.length <= max ? s : s.substring(0, max);
}

/// Una posición del plano: entero entre 0 y [kPosMax].
int limitarPos(num v) => v.isNaN ? kPosMax ~/ 2 : v.round().clamp(0, kPosMax);

class ElementoEscenario {
  final String id;
  final TipoElemento tipo;
  final int x;
  final int y;
  final String nombre;
  final String integrante;
  final int? canal;
  final String conexion;
  final String notas;

  const ElementoEscenario({
    required this.id,
    required this.tipo,
    required this.x,
    required this.y,
    this.nombre = '',
    this.integrante = '',
    this.canal,
    this.conexion = '',
    this.notas = '',
  });

  ElementoEscenario copiar({
    int? x,
    int? y,
    String? nombre,
    String? integrante,
    Object? canal = _sinCambio,
    String? conexion,
    String? notas,
  }) =>
      ElementoEscenario(
        id: id,
        tipo: tipo,
        x: x == null ? this.x : limitarPos(x),
        y: y == null ? this.y : limitarPos(y),
        nombre: nombre == null
            ? this.nombre
            : _recortar(nombre, kMaxNombreElemento),
        integrante: integrante == null
            ? this.integrante
            : _recortar(integrante, kMaxIntegrante),
        canal: identical(canal, _sinCambio) ? this.canal : _canalValido(canal),
        conexion: conexion == null
            ? this.conexion
            : _recortar(conexion, kMaxConexion),
        notas: notas == null ? this.notas : _recortar(notas, kMaxNotasElemento),
      );

  static const Object _sinCambio = Object();

  static int? _canalValido(Object? v) {
    final n = v is num ? v.toInt() : null;
    return (n == null || n < 1 || n > kMaxCanal) ? null : n;
  }

  /// El nombre para mostrar: el escrito o, si no hay, el del tipo.
  String nombreVisible(AppLocalizations l) =>
      nombre.isEmpty ? tipo.nombre(l) : nombre;

  Map<String, dynamic> aMapa() => {
        'id': id,
        'tipo': tipo.name,
        'x': x,
        'y': y,
        'nombre': nombre,
        'integrante': integrante,
        if (canal != null) 'canal': canal,
        'conexion': conexion,
        'notas': notas,
      };

  /// Lee un elemento guardado. Lo que no sirve (sin id, sin posición) se
  /// descarta con null; los textos se recortan y los campos desconocidos se
  /// ignoran (versiones futuras).
  static ElementoEscenario? deMapa(Object? m) {
    if (m is! Map) return null;
    final id = m['id'];
    final x = m['x'];
    final y = m['y'];
    if (id is! String || id.isEmpty || id.length > 20) return null;
    if (x is! num || y is! num) return null;
    return ElementoEscenario(
      id: id,
      tipo: TipoElemento.deClave(m['tipo']),
      x: limitarPos(x),
      y: limitarPos(y),
      nombre: _recortar(m['nombre'], kMaxNombreElemento),
      integrante: _recortar(m['integrante'], kMaxIntegrante),
      canal: _canalValido(m['canal']),
      conexion: _recortar(m['conexion'], kMaxConexion),
      notas: _recortar(m['notas'], kMaxNotasElemento),
    );
  }
}

class Escenario {
  final String nombre;
  final String duenoUid;
  final int version;
  final List<ElementoEscenario> elementos;

  /// Cuándo se guardó por última vez (la fecha la pone el servidor); null si
  /// todavía no la tiene.
  final DateTime? actualizadoEn;

  const Escenario({
    required this.nombre,
    required this.duenoUid,
    required this.version,
    this.elementos = const [],
    this.actualizadoEn,
  });

  /// Lee el documento guardado de forma defensiva: null si no es un
  /// escenario; elementos inválidos o repetidos se descartan y se respeta el
  /// tope de [kMaxElementosEscenario].
  static Escenario? deDatos(Map<String, dynamic>? d) {
    if (d == null) return null;
    final dueno = d['duenoUid'];
    final version = d['version'];
    if (dueno is! String || dueno.isEmpty || version is! int) return null;
    final vistos = <String>{};
    final elementos = <ElementoEscenario>[];
    final crudos = d['elementos'];
    if (crudos is List) {
      for (final c in crudos) {
        final e = ElementoEscenario.deMapa(c);
        if (e == null || !vistos.add(e.id)) continue;
        elementos.add(e);
        if (elementos.length >= kMaxElementosEscenario) break;
      }
    }
    final fecha = d['actualizadoEn'];
    return Escenario(
      nombre: _recortar(d['nombre'], kMaxNombreEscenario),
      duenoUid: dueno,
      version: version,
      elementos: elementos,
      actualizadoEn: fecha is Timestamp ? fecha.toDate() : null,
    );
  }

  Escenario conCambios({
    String? nombre,
    List<ElementoEscenario>? elementos,
    int? version,
  }) =>
      Escenario(
        nombre: nombre == null
            ? this.nombre
            : _recortar(nombre, kMaxNombreEscenario),
        duenoUid: duenoUid,
        version: version ?? this.version,
        elementos: elementos ?? this.elementos,
        actualizadoEn: actualizadoEn,
      );
}

/// ¿Al elemento le falta el canal? Los monitores no llevan canal de entrada y
/// nunca cuentan como incompletos.
bool faltaCanal(ElementoEscenario e) =>
    e.tipo != TipoElemento.monitor && e.canal == null;

/// Los elementos ordenados para leerlos como lista: primero los que tienen
/// canal, por número; después los que no, por nombre; los monitores al final.
List<ElementoEscenario> ordenadosParaLista(
    List<ElementoEscenario> elementos, AppLocalizations l) {
  int grupo(ElementoEscenario e) =>
      e.tipo == TipoElemento.monitor ? 2 : (e.canal == null ? 1 : 0);
  final copia = List.of(elementos);
  copia.sort((a, b) {
    final g = grupo(a).compareTo(grupo(b));
    if (g != 0) return g;
    if (a.canal != null && b.canal != null && a.canal != b.canal) {
      return a.canal!.compareTo(b.canal!);
    }
    return a
        .nombreVisible(l)
        .toLowerCase()
        .compareTo(b.nombreVisible(l).toLowerCase());
  });
  return copia;
}

/// ¿Esta persona es la dueña del escenario? Hace falta una cuenta registrada:
/// un uid anónimo se pierde al reinstalar (decisión D-E1).
bool esDuenoDelEscenario(Escenario e, String? uid,
        {required bool registrada}) =>
    registrada && uid != null && uid == e.duenoUid;

class ResumenEscenario {
  final int total;
  final int sinCanal;
  const ResumenEscenario(this.total, this.sinCanal);
}

/// Cuántos elementos hay y cuántos todavía no tienen canal (los monitores no
/// llevan canal de entrada y no cuentan como incompletos).
ResumenEscenario resumenDe(List<ElementoEscenario> elementos) =>
    ResumenEscenario(elementos.length, elementos.where(faltaCanal).length);

const String _alfabetoId = 'abcdefghjkmnpqrstuvwxyz23456789';

/// Un identificador de 8 caracteres, único en el escenario.
String idNuevoDeElemento(Set<String> usados, [Random? azar]) {
  final r = azar ?? Random.secure();
  for (;;) {
    final id = String.fromCharCodes(List.generate(
        8, (_) => _alfabetoId.codeUnitAt(r.nextInt(_alfabetoId.length))));
    if (!usados.contains(id)) return id;
  }
}

/// Un elemento nuevo cerca del centro; cada uno nuevo se corre un poco para
/// que no queden todos apilados.
ElementoEscenario elementoNuevo(
  TipoElemento tipo,
  List<ElementoEscenario> existentes, [
  Random? azar,
]) {
  final n = existentes.length;
  return ElementoEscenario(
    id: idNuevoDeElemento({for (final e in existentes) e.id}, azar),
    tipo: tipo,
    x: limitarPos(500 + ((n % 5) - 2) * 90),
    y: limitarPos(500 + (((n ~/ 5) % 3) - 1) * 130),
  );
}

/// El elemento movido [dx] y [dy] píxeles en un plano de [ancho] por [alto]
/// píxeles útiles; la posición queda siempre dentro del plano.
ElementoEscenario movidoEnPlano(
    ElementoEscenario e, double dx, double dy, double ancho, double alto) {
  if (ancho <= 0 || alto <= 0) return e;
  return e.copiar(
    x: limitarPos(e.x + dx / ancho * kPosMax),
    y: limitarPos(e.y + dy / alto * kPosMax),
  );
}

// --- SERVICIO (Firestore) ---

class EscenarioService {
  static DocumentReference<Map<String, dynamic>> _ref(String codigo) =>
      FirebaseFirestore.instance
          .collection('salas')
          .doc(codigo)
          .collection('escenario')
          .doc('principal');

  /// El escenario de la sala, o null si todavía no hay.
  static Stream<Escenario?> stream(String codigo) => _ref(codigo)
      .snapshots()
      .map((s) => s.exists ? Escenario.deDatos(s.data()) : null);

  static Map<String, dynamic> _datos(Escenario e) => {
        'nombre': e.nombre,
        'duenoUid': e.duenoUid,
        'version': e.version,
        'elementos': [for (final x in e.elementos) x.aMapa()],
        'actualizadoEn': FieldValue.serverTimestamp(),
      };

  /// Crea el escenario de la sala; quien lo crea queda como dueña.
  static Future<void> crear(String codigo, String nombre) async {
    final uid = AuthService.currentUser?.uid;
    if (uid == null) {
      throw StateError('Hace falta una cuenta para crear el escenario');
    }
    await _ref(codigo).set(_datos(Escenario(
        nombre: _recortar(nombre, kMaxNombreEscenario),
        duenoUid: uid,
        version: 1)));
    await _marcarDueno(uid, codigo, true);
  }

  /// Deja anotado en la cuenta (usuarios/{uid}/mis_salas/{codigo}) que es
  /// dueña del escenario de esa sala, para poder borrarlo cuando elimine la
  /// cuenta sin recorrer todas las salas (D-T2). Es una ayuda: si falla, el
  /// escenario igual se creó.
  static Future<void> _marcarDueno(String uid, String codigo, bool si) async {
    try {
      await FirebaseFirestore.instance
          .collection('usuarios')
          .doc(uid)
          .collection('mis_salas')
          .doc(codigo)
          .set({'escenarioDueno': si ? true : FieldValue.delete()},
              SetOptions(merge: true));
    } catch (e) {
      debugPrint('No se pudo anotar el escenario en la cuenta: $e');
    }
  }

  /// Al eliminar la cuenta: borra el escenario de esa sala solo si es suyo.
  static Future<void> eliminarSiEsDueno(String codigo, String uid) async {
    try {
      final s = await _ref(codigo).get();
      if (s.exists && s.data()?['duenoUid'] == uid) {
        await _ref(codigo).delete();
      }
    } catch (e) {
      debugPrint('No se pudo borrar el escenario de $codigo: $e');
    }
  }

  /// Guarda [e], cuya versión ya es la siguiente a la del servidor. Las reglas
  /// rechazan la escritura si otro dispositivo guardó antes.
  static Future<void> guardar(String codigo, Escenario e) =>
      _ref(codigo).set(_datos(e));

  static Future<void> eliminar(String codigo) async {
    await _ref(codigo).delete();
    final uid = AuthService.currentUser?.uid;
    if (uid != null) await _marcarDueno(uid, codigo, false);
  }

  /// La versión que hay hoy en el servidor (null si no hay escenario o no se
  /// pudo leer): sirve para distinguir un conflicto de un error de permisos.
  static Future<int?> versionRemota(String codigo) async {
    try {
      final s = await _ref(codigo).get(const GetOptions(source: Source.server));
      final v = s.data()?['version'];
      return v is int ? v : null;
    } catch (_) {
      return null;
    }
  }
}

// --- PANTALLAS ---

/// La pestaña "Escenario" de la sala: carga el escenario y muestra, según el
/// caso, el estado vacío, el editor (dueño) o la consulta (el resto).
class EscenarioTab extends StatefulWidget {
  final String codigoSala;
  const EscenarioTab({super.key, required this.codigoSala});

  @override
  State<EscenarioTab> createState() => _EscenarioTabState();
}

class _EscenarioTabState extends State<EscenarioTab> {
  late Stream<Escenario?> _stream = EscenarioService.stream(widget.codigoSala);
  bool _creando = false;

  void _reintentar() =>
      setState(() => _stream = EscenarioService.stream(widget.codigoSala));

  Future<void> _crear() async {
    final l = context.l10n;
    final mensajero = ScaffoldMessenger.of(context);
    setState(() => _creando = true);
    try {
      await EscenarioService.crear(widget.codigoSala, l.escenarioNombreDefecto);
    } catch (_) {
      mensajero.showSnackBar(SnackBar(content: Text(l.errorGenerico)));
    } finally {
      if (mounted) setState(() => _creando = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    return StreamBuilder<Escenario?>(
      stream: _stream,
      builder: (context, snap) {
        if (snap.hasError) {
          return _Mensaje(
              texto: l.escenarioErrorCarga,
              boton: l.reintentar,
              alBoton: _reintentar);
        }
        if (snap.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }
        final e = snap.data;
        if (e == null) {
          final puedeCrear = AuthService.esUsuarioRegistrado;
          return _Mensaje(
            texto: puedeCrear ? l.escenarioVacio : l.escenarioNecesitaCuenta,
            boton: puedeCrear ? l.escenarioCrear : null,
            alBoton: _creando ? null : _crear,
          );
        }
        final dueno = esDuenoDelEscenario(e, AuthService.currentUser?.uid,
            registrada: AuthService.esUsuarioRegistrado);
        return EscenarioEditor(
          key: ValueKey('escenario_${widget.codigoSala}'),
          escenario: e,
          soloLectura: !dueno,
          alGuardar: (n) => EscenarioService.guardar(widget.codigoSala, n),
          versionRemota: () =>
              EscenarioService.versionRemota(widget.codigoSala),
          alEliminar: () => EscenarioService.eliminar(widget.codigoSala),
        );
      },
    );
  }
}

class _Mensaje extends StatelessWidget {
  final String texto;
  final String? boton;
  final VoidCallback? alBoton;
  const _Mensaje({required this.texto, this.boton, this.alBoton});

  @override
  Widget build(BuildContext context) => Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.theater_comedy_outlined,
                  size: 48, color: context.acento),
              const SizedBox(height: 12),
              Text(texto, textAlign: TextAlign.center),
              if (boton != null) ...[
                const SizedBox(height: 16),
                FilledButton(onPressed: alBoton, child: Text(boton!)),
              ],
            ],
          ),
        ),
      );
}

enum _Estado { guardado, pendiente, guardando, sinConexion, error }

/// El editor del escenario (o su consulta si [soloLectura]). No depende de
/// Firebase: guarda con [alGuardar] y consulta conflictos con [versionRemota],
/// así se puede probar solo.
class EscenarioEditor extends StatefulWidget {
  /// Lo último que hay en el servidor.
  final Escenario escenario;
  final bool soloLectura;
  final Future<void> Function(Escenario nuevo) alGuardar;
  final Future<int?> Function()? versionRemota;
  final Future<void> Function()? alEliminar;

  const EscenarioEditor({
    super.key,
    required this.escenario,
    required this.soloLectura,
    required this.alGuardar,
    this.versionRemota,
    this.alEliminar,
  });

  @override
  State<EscenarioEditor> createState() => _EscenarioEditorState();
}

class _EscenarioEditorState extends State<EscenarioEditor>
    with WidgetsBindingObserver {
  late List<ElementoEscenario> _elementos;
  late String _nombre;

  /// La versión sobre la que se basa el próximo guardado.
  late int _version;
  String? _sel;
  bool _sucio = false;
  int _cambios = 0;
  bool _conflicto = false;
  _Estado _estado = _Estado.guardado;
  bool _verLista = false;
  Timer? _reloj;
  Timer? _relojSinRed;

  @override
  void initState() {
    super.initState();
    _adoptar(widget.escenario);
    WidgetsBinding.instance.addObserver(this);
  }

  void _adoptar(Escenario e) {
    _elementos = List.of(e.elementos);
    _nombre = e.nombre;
    _version = e.version;
    _sucio = false;
    _conflicto = false;
    _estado = _Estado.guardado;
    if (_sel != null && !_elementos.any((x) => x.id == _sel)) _sel = null;
  }

  @override
  void didUpdateWidget(EscenarioEditor viejo) {
    super.didUpdateWidget(viejo);
    final r = widget.escenario;
    if (r.version > _version) {
      if (_sucio) {
        _conflicto = true;
      } else {
        _adoptar(r);
      }
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState estado) {
    if (estado != AppLifecycleState.resumed) _guardar();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _reloj?.cancel();
    _relojSinRed?.cancel();
    // Al salir de la pantalla no se pierde lo pendiente.
    if (_sucio && !_conflicto && !widget.soloLectura) {
      unawaited(widget.alGuardar(_actual(_version + 1)).catchError((_) {}));
    }
    super.dispose();
  }

  Escenario _actual(int version) => widget.escenario.conCambios(
      nombre: _nombre, elementos: List.of(_elementos), version: version);

  void _cambio() {
    if (widget.soloLectura) return;
    _sucio = true;
    _cambios++;
    _estado = _Estado.pendiente;
    _reloj?.cancel();
    _reloj = Timer(kEsperaAutoguardado, _guardar);
  }

  void _guardar() {
    _reloj?.cancel();
    if (!_sucio || _conflicto || widget.soloLectura) return;
    final cambiosAlGuardar = _cambios;
    _version += 1;
    final nuevo = _actual(_version);
    if (mounted) setState(() => _estado = _Estado.guardando);
    // Sin conexión la escritura queda en cola y la promesa no vuelve: se avisa.
    _relojSinRed?.cancel();
    _relojSinRed = Timer(const Duration(seconds: 3), () {
      if (mounted && _estado == _Estado.guardando) {
        setState(() => _estado = _Estado.sinConexion);
      }
    });
    widget.alGuardar(nuevo).then((_) {
      _relojSinRed?.cancel();
      if (!mounted) return;
      setState(() {
        if (_cambios == cambiosAlGuardar) {
          _sucio = false;
          _estado = _Estado.guardado;
        } else {
          _estado = _Estado.pendiente;
        }
      });
    }).catchError((Object e) async {
      _relojSinRed?.cancel();
      var conflicto = false;
      if (e is FirebaseException && e.code == 'permission-denied') {
        final remota = await widget.versionRemota?.call();
        conflicto = remota != null && remota >= nuevo.version;
      }
      if (!mounted) return;
      setState(() {
        if (conflicto) {
          _conflicto = true;
        } else {
          _version -= 1;
          _estado = _Estado.error;
        }
      });
    });
  }

  void _recargar() => setState(() => _adoptar(widget.escenario));

  void _agregar(TipoElemento tipo) {
    final l = context.l10n;
    if (_elementos.length >= kMaxElementosEscenario) {
      ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(l.escenarioMaximo(kMaxElementosEscenario))));
      return;
    }
    final e = elementoNuevo(tipo, _elementos);
    setState(() {
      _elementos = [..._elementos, e];
      _sel = e.id;
      _cambio();
    });
  }

  void _actualizar(ElementoEscenario nuevo) {
    final i = _elementos.indexWhere((x) => x.id == nuevo.id);
    if (i < 0) return;
    setState(() {
      _elementos = List.of(_elementos)..[i] = nuevo;
      _cambio();
    });
  }

  void _eliminarElemento(String id) => setState(() {
        _elementos = _elementos.where((x) => x.id != id).toList();
        _sel = null;
        _cambio();
      });

  Future<void> _eliminarEscenario() async {
    final l = context.l10n;
    final si = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: Text(l.escenarioEliminar),
        content: Text(l.escenarioEliminarConfirma),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(c, false),
              child: Text(l.cancelar)),
          FilledButton(
              onPressed: () => Navigator.pop(c, true), child: Text(l.eliminar)),
        ],
      ),
    );
    if (si != true) return;
    _sucio = false;
    _reloj?.cancel();
    await widget.alEliminar?.call();
  }

  ElementoEscenario? get _elementoSel {
    for (final e in _elementos) {
      if (e.id == _sel) return e;
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    return LayoutBuilder(builder: (context, caja) {
      final ancho = caja.maxWidth >= 760;
      final plano = _verLista
          ? _ListaElementos(
              elementos: ordenadosParaLista(_elementos, l),
              seleccionado: _sel,
              alSeleccionar: (id) =>
                  setState(() => _sel = id == _sel ? null : id),
            )
          : _Plano(
              elementos: _elementos,
              seleccionado: _sel,
              soloLectura: widget.soloLectura,
              marcarIncompletos: widget.soloLectura,
              alSeleccionar: (id) =>
                  setState(() => _sel = id == _sel ? null : id),
              alMover: (e, dx, dy, w, h) =>
                  _actualizar(movidoEnPlano(e, dx, dy, w, h)),
            );
      final resumen = _Resumen(
        resumen: resumenDe(_elementos),
        verLista: _verLista,
        alAlternar: () => setState(() => _verLista = !_verLista),
        actualizadoEn:
            widget.soloLectura ? widget.escenario.actualizadoEn : null,
      );
      final consultaVacia = widget.soloLectura && _elementos.isEmpty
          ? Padding(
              padding: const EdgeInsets.symmetric(vertical: 6),
              child: Text(l.escenarioSinElementos,
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.bodySmall),
            )
          : null;
      final paleta = widget.soloLectura
          ? null
          : _Paleta(
              alAgregar: _agregar,
              lleno: _elementos.length >= kMaxElementosEscenario);
      final sel = _elementoSel;
      final ficha = sel == null
          ? null
          : _Ficha(
              key: ValueKey('ficha_${sel.id}'),
              elemento: sel,
              soloLectura: widget.soloLectura,
              alCambiar: _actualizar,
              alEliminar: () => _eliminarElemento(sel.id),
              alCerrar: () => setState(() => _sel = null),
            );
      final cabecera = _Cabecera(
        nombre: _nombre,
        soloLectura: widget.soloLectura,
        estado: _estado,
        alCambiarNombre: (t) => setState(() {
          _nombre = t;
          _cambio();
        }),
        alEliminar: widget.soloLectura || widget.alEliminar == null
            ? null
            : _eliminarEscenario,
      );
      final avisos = <Widget>[
        if (_conflicto)
          _Aviso(
              icono: Icons.sync_problem,
              texto: l.escenarioConflicto,
              boton: l.escenarioRecargar,
              alBoton: _recargar),
        if (widget.soloLectura)
          _Aviso(icono: Icons.visibility_outlined, texto: l.escenarioSoloDueno),
        if (_estado == _Estado.error)
          _Aviso(
              icono: Icons.error_outline,
              texto: l.escenarioErrorGuardar,
              boton: l.reintentar,
              alBoton: () {
                setState(() {
                  _cambio();
                });
                _guardar();
              }),
      ];
      if (ancho) {
        return Padding(
          padding: const EdgeInsets.all(12),
          child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Expanded(
              child: ListView(children: [
                cabecera,
                ...avisos,
                resumen,
                plano,
                if (consultaVacia != null) consultaVacia,
                if (paleta != null) paleta,
              ]),
            ),
            const SizedBox(width: 12),
            SizedBox(
              width: 320,
              child: ficha ??
                  Padding(
                    padding: const EdgeInsets.all(8),
                    child: Text(
                        _elementos.isEmpty && !widget.soloLectura
                            ? l.escenarioPlanoVacio
                            : l.escenarioTocaUnElemento,
                        style: Theme.of(context).textTheme.bodySmall),
                  ),
            ),
          ]),
        );
      }
      return ListView(
        padding: const EdgeInsets.all(12),
        children: [
          cabecera,
          ...avisos,
          resumen,
          plano,
          if (consultaVacia != null) consultaVacia,
          if (_elementos.isEmpty && !widget.soloLectura)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 6),
              child: Text(l.escenarioPlanoVacio,
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.bodySmall),
            ),
          if (paleta != null) paleta,
          if (ficha != null) ficha,
        ],
      );
    });
  }
}

class _Aviso extends StatelessWidget {
  final IconData icono;
  final String texto;
  final String? boton;
  final VoidCallback? alBoton;
  const _Aviso(
      {required this.icono, required this.texto, this.boton, this.alBoton});

  @override
  Widget build(BuildContext context) => Card(
        margin: const EdgeInsets.only(bottom: 8),
        child: Padding(
          padding: const EdgeInsets.all(10),
          child: Row(children: [
            Icon(icono, color: context.acento),
            const SizedBox(width: 8),
            Expanded(child: Text(texto)),
            if (boton != null)
              TextButton(onPressed: alBoton, child: Text(boton!)),
          ]),
        ),
      );
}

class _Cabecera extends StatelessWidget {
  final String nombre;
  final bool soloLectura;
  final _Estado estado;
  final ValueChanged<String> alCambiarNombre;
  final VoidCallback? alEliminar;
  const _Cabecera({
    required this.nombre,
    required this.soloLectura,
    required this.estado,
    required this.alCambiarNombre,
    required this.alEliminar,
  });

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final (icono, texto) = switch (estado) {
      _Estado.guardado => (Icons.check_circle_outline, l.escenarioGuardado),
      _Estado.pendiente => (Icons.edit_outlined, l.escenarioPendiente),
      _Estado.guardando => (Icons.sync, l.escenarioGuardando),
      _Estado.sinConexion => (Icons.cloud_off, l.escenarioSinConexion),
      _Estado.error => (Icons.error_outline, l.escenarioErrorGuardar),
    };
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Expanded(
            child: soloLectura
                ? Text(nombre.isEmpty ? l.escenarioNombreDefecto : nombre,
                    style: Theme.of(context).textTheme.titleMedium)
                : TextFormField(
                    initialValue: nombre,
                    maxLength: kMaxNombreEscenario,
                    decoration: InputDecoration(
                        labelText: l.escenarioNombre,
                        counterText: '',
                        isDense: true),
                    onChanged: alCambiarNombre,
                  ),
          ),
          if (alEliminar != null)
            IconButton(
              tooltip: l.escenarioEliminar,
              icon: const Icon(Icons.delete_outline),
              onPressed: alEliminar,
            ),
        ]),
        // El estado va en su propia línea: el texto puede ser largo ("Sin
        // conexión: se guarda al volver") y en un celular angosto no entra al
        // lado del nombre.
        if (!soloLectura)
          Padding(
            padding: const EdgeInsets.only(top: 4),
            child: Row(children: [
              Icon(icono, size: 18),
              const SizedBox(width: 4),
              Expanded(
                child:
                    Text(texto, style: Theme.of(context).textTheme.bodySmall),
              ),
            ]),
          ),
      ]),
    );
  }
}

/// El rectángulo del escenario con sus elementos. Cada elemento mide 72 × 66
/// (área táctil mayor a 48 px) y se arrastra con el dedo.
class _Plano extends StatelessWidget {
  final List<ElementoEscenario> elementos;
  final String? seleccionado;
  final bool soloLectura;
  final ValueChanged<String> alSeleccionar;
  final void Function(
          ElementoEscenario e, double dx, double dy, double ancho, double alto)
      alMover;

  /// En la consulta se marca con un ícono de aviso lo que no tiene canal.
  final bool marcarIncompletos;

  const _Plano({
    required this.elementos,
    required this.seleccionado,
    required this.soloLectura,
    required this.alSeleccionar,
    required this.alMover,
    this.marcarIncompletos = false,
  });

  static const double _mx = 36;
  static const double _my = 33;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final tema = Theme.of(context);
    return AspectRatio(
      aspectRatio: 1.45,
      child: LayoutBuilder(builder: (context, caja) {
        final w = caja.maxWidth;
        final h = caja.maxHeight;
        final util = w - 2 * _mx;
        final utilAlto = h - 2 * _my;
        return Container(
          decoration: BoxDecoration(
            color:
                tema.colorScheme.surfaceContainerHighest.withValues(alpha: 0.5),
            border: Border.all(
                color: tema.colorScheme.outline, style: BorderStyle.solid),
            borderRadius: BorderRadius.circular(10),
          ),
          child: Stack(
            clipBehavior: Clip.hardEdge,
            children: [
              Positioned(
                top: 4,
                left: 0,
                right: 0,
                child: Text(l.escenarioFondo,
                    textAlign: TextAlign.center,
                    style: tema.textTheme.labelSmall),
              ),
              for (final e in elementos)
                Positioned(
                  left: _mx + e.x / kPosMax * util - 36,
                  top: _my + e.y / kPosMax * utilAlto - 33,
                  width: 72,
                  height: 66,
                  child: _ElementoVista(
                    elemento: e,
                    seleccionado: e.id == seleccionado,
                    incompleto: marcarIncompletos && faltaCanal(e),
                    alTocar: () => alSeleccionar(e.id),
                    alMover: soloLectura
                        ? null
                        : (d) => alMover(e, d.dx, d.dy, util, utilAlto),
                  ),
                ),
            ],
          ),
        );
      }),
    );
  }
}

class _ElementoVista extends StatelessWidget {
  final ElementoEscenario elemento;
  final bool seleccionado;
  final bool incompleto;
  final VoidCallback alTocar;
  final ValueChanged<Offset>? alMover;
  const _ElementoVista({
    required this.elemento,
    required this.seleccionado,
    required this.alTocar,
    required this.alMover,
    this.incompleto = false,
  });

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final color = elemento.tipo.color(context);
    final nombre = elemento.nombreVisible(l);
    final canal = elemento.canal;
    final etiqueta = canal != null
        ? '$nombre, ${l.escenarioCanalN(canal)}'
        : (incompleto ? '$nombre, ${l.escenarioSinCanal}' : nombre);
    return Semantics(
      label: etiqueta,
      button: true,
      selected: seleccionado,
      child: ExcludeSemantics(
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: alTocar,
          onPanUpdate: alMover == null ? null : (d) => alMover!(d.delta),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.start,
            children: [
              Stack(clipBehavior: Clip.none, children: [
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: color.withValues(alpha: 0.22),
                    borderRadius: elemento.tipo.forma,
                    border:
                        Border.all(color: color, width: seleccionado ? 3 : 1.5),
                    boxShadow: seleccionado
                        ? [
                            BoxShadow(
                                color: color.withValues(alpha: 0.4),
                                blurRadius: 8)
                          ]
                        : null,
                  ),
                  child: Icon(elemento.tipo.icono,
                      size: 22, color: Theme.of(context).colorScheme.onSurface),
                ),
                if (incompleto)
                  const Positioned(
                    top: -6,
                    right: -6,
                    child: Icon(Icons.warning_amber_rounded,
                        size: 18, color: Color(0xFFFFB300)),
                  ),
              ]),
              // El plano es un dibujo de tamaño fijo: la etiqueta crece con la
              // letra del sistema, pero con tope para no salirse de su lugar.
              MediaQuery(
                data: MediaQuery.of(context).copyWith(
                    textScaler: MediaQuery.textScalerOf(context)
                        .clamp(maxScaleFactor: 1.3)),
                child: Text(
                  canal == null
                      ? nombre
                      : '$nombre · ${l.escenarioCanalCorto(canal)}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.center,
                  style: const TextStyle(fontSize: 11),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

String _fechaCorta(BuildContext context, DateTime f) {
  try {
    return DateFormat.yMMMd(Localizations.localeOf(context).toString())
        .add_Hm()
        .format(f.toLocal());
  } catch (_) {
    return f.toLocal().toString().substring(0, 16);
  }
}

/// Cuántos elementos hay, cuántos no tienen canal, cuándo se actualizó y el
/// botón para alternar entre el plano y la lista.
class _Resumen extends StatelessWidget {
  final ResumenEscenario resumen;
  final bool verLista;
  final VoidCallback alAlternar;
  final DateTime? actualizadoEn;
  const _Resumen({
    required this.resumen,
    required this.verLista,
    required this.alAlternar,
    required this.actualizadoEn,
  });

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final incompletos = resumen.sinCanal > 0;
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Wrap(
          spacing: 8,
          runSpacing: 4,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            Chip(
              visualDensity: VisualDensity.compact,
              label: Text(l.escenarioNElementos(resumen.total)),
            ),
            if (resumen.total > 0)
              Chip(
                visualDensity: VisualDensity.compact,
                avatar: Icon(
                    incompletos
                        ? Icons.warning_amber_rounded
                        : Icons.check_circle_outline,
                    size: 18,
                    color: incompletos ? const Color(0xFFFFB300) : null),
                label: Text(incompletos
                    ? l.escenarioNSinCanal(resumen.sinCanal)
                    : l.escenarioTodosConCanal),
              ),
            TextButton.icon(
              style: TextButton.styleFrom(
                  foregroundColor: Theme.of(context).colorScheme.onSurface),
              onPressed: alAlternar,
              icon: Icon(verLista ? Icons.grid_view : Icons.list),
              label: Text(verLista ? l.escenarioVerPlano : l.escenarioVerLista),
            ),
          ],
        ),
        if (actualizadoEn != null)
          Padding(
            padding: const EdgeInsets.only(top: 2),
            child: Text(
                l.escenarioActualizado(_fechaCorta(context, actualizadoEn!)),
                style: Theme.of(context).textTheme.bodySmall),
          ),
      ]),
    );
  }
}

/// Los mismos elementos como lista, ordenada por canal: se lee fácil en
/// pantallas chicas y con lectores de pantalla.
class _ListaElementos extends StatelessWidget {
  final List<ElementoEscenario> elementos;
  final String? seleccionado;
  final ValueChanged<String> alSeleccionar;
  const _ListaElementos({
    required this.elementos,
    required this.seleccionado,
    required this.alSeleccionar,
  });

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    return Card(
      margin: EdgeInsets.zero,
      child: Column(children: [
        for (final e in elementos)
          ListTile(
            selected: e.id == seleccionado,
            leading: Icon(e.tipo.icono, color: e.tipo.color(context)),
            title: Text(e.nombreVisible(l)),
            // El canal va debajo del nombre y no a la derecha: con la letra
            // grande un texto a la derecha se comía todo el ancho de la fila.
            subtitle: () {
              final partes = [
                if (e.integrante.isNotEmpty) e.integrante,
                if (e.conexion.isNotEmpty) e.conexion,
              ];
              final canal = e.canal != null
                  ? Text(l.escenarioCanalN(e.canal!))
                  : (faltaCanal(e)
                      ? Row(children: [
                          const Icon(Icons.warning_amber_rounded,
                              size: 18, color: Color(0xFFFFB300)),
                          const SizedBox(width: 4),
                          Expanded(child: Text(l.escenarioSinCanal)),
                        ])
                      : null);
              if (partes.isEmpty && canal == null) return null;
              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (partes.isNotEmpty) Text(partes.join(' · ')),
                  if (canal != null) canal,
                ],
              );
            }(),
            onTap: () => alSeleccionar(e.id),
          ),
      ]),
    );
  }
}

class _Paleta extends StatelessWidget {
  final ValueChanged<TipoElemento> alAgregar;
  final bool lleno;
  const _Paleta({required this.alAgregar, required this.lleno});

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    return Padding(
      padding: const EdgeInsets.only(top: 8),
      child: Wrap(
        spacing: 8,
        runSpacing: 8,
        children: [
          for (final t in TipoElemento.values)
            ActionChip(
              avatar: Icon(t.icono, size: 18),
              label: Text('+ ${t.nombre(l)}'),
              onPressed: () => alAgregar(t),
              tooltip: lleno ? l.escenarioMaximo(kMaxElementosEscenario) : null,
            ),
        ],
      ),
    );
  }
}

class _Ficha extends StatelessWidget {
  final ElementoEscenario elemento;
  final bool soloLectura;
  final ValueChanged<ElementoEscenario> alCambiar;
  final VoidCallback alEliminar;
  final VoidCallback alCerrar;
  const _Ficha({
    super.key,
    required this.elemento,
    required this.soloLectura,
    required this.alCambiar,
    required this.alEliminar,
    required this.alCerrar,
  });

  Widget _campo(String etiqueta, String valor, int max,
      ValueChanged<String> alCambiarTexto,
      {int lineas = 1,
      TextInputType? teclado,
      List<TextInputFormatter>? formato}) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: TextFormField(
        initialValue: valor,
        maxLength: max,
        maxLines: lineas,
        keyboardType: teclado,
        inputFormatters: formato,
        decoration: InputDecoration(
            labelText: etiqueta,
            counterText: '',
            isDense: true,
            border: const OutlineInputBorder()),
        onChanged: alCambiarTexto,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final tema = Theme.of(context);
    final titulo = elemento.nombreVisible(l);
    if (soloLectura) {
      Widget fila(String etiqueta, String? valor) =>
          valor == null || valor.isEmpty
              ? const SizedBox.shrink()
              : ListTile(
                  dense: true,
                  contentPadding: EdgeInsets.zero,
                  title: Text(etiqueta, style: tema.textTheme.bodySmall),
                  subtitle: Text(valor));
      return Card(
        margin: const EdgeInsets.only(top: 8),
        child: Padding(
          padding: const EdgeInsets.all(12),
          child:
              Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              Icon(elemento.tipo.icono, color: elemento.tipo.color(context)),
              const SizedBox(width: 8),
              Expanded(child: Text(titulo, style: tema.textTheme.titleMedium)),
              IconButton(
                  tooltip: l.cerrar,
                  onPressed: alCerrar,
                  icon: const Icon(Icons.close)),
            ]),
            fila(l.escenarioElementoIntegrante, elemento.integrante),
            fila(l.escenarioElementoCanal,
                elemento.canal == null ? null : '${elemento.canal}'),
            fila(l.escenarioElementoConexion, elemento.conexion),
            fila(l.escenarioElementoNotas, elemento.notas),
          ]),
        ),
      );
    }
    return Card(
      margin: const EdgeInsets.only(top: 8),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            Icon(elemento.tipo.icono, color: elemento.tipo.color(context)),
            const SizedBox(width: 8),
            Expanded(
                child: Text(elemento.tipo.nombre(l),
                    style: tema.textTheme.titleMedium)),
            IconButton(
                tooltip: l.cerrar,
                onPressed: alCerrar,
                icon: const Icon(Icons.close)),
          ]),
          const SizedBox(height: 8),
          _campo(l.escenarioElementoNombre, elemento.nombre, kMaxNombreElemento,
              (t) => alCambiar(elemento.copiar(nombre: t))),
          _campo(l.escenarioElementoIntegrante, elemento.integrante,
              kMaxIntegrante, (t) => alCambiar(elemento.copiar(integrante: t))),
          _campo(
            l.escenarioElementoCanal,
            elemento.canal == null ? '' : '${elemento.canal}',
            2,
            (t) => alCambiar(elemento.copiar(canal: int.tryParse(t))),
            teclado: TextInputType.number,
            formato: [FilteringTextInputFormatter.digitsOnly],
          ),
          _campo(l.escenarioElementoConexion, elemento.conexion, kMaxConexion,
              (t) => alCambiar(elemento.copiar(conexion: t))),
          _campo(l.escenarioElementoNotas, elemento.notas, kMaxNotasElemento,
              (t) => alCambiar(elemento.copiar(notas: t)),
              lineas: 2),
          Align(
            alignment: Alignment.centerRight,
            child: TextButton.icon(
              onPressed: alEliminar,
              icon: const Icon(Icons.delete_outline),
              label: Text(l.escenarioElementoEliminar),
            ),
          ),
        ]),
      ),
    );
  }
}
