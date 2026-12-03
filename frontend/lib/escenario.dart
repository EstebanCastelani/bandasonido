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
    show
        AppColorX,
        AuthService,
        GruposService,
        L10nContexto,
        SetlistService,
        fechaIso;
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart' show ValueListenable;
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:share_plus/share_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:syncfusion_flutter_pdf/pdf.dart' as sf_pdf;
import 'package:syncfusion_flutter_pdfviewer/pdfviewer.dart' show SfPdfViewer;

// --- LÍMITES (los mismos que firestore.rules y docs/escenario-etapa-2.md) ---

const int kMaxElementosEscenario = 40;
const int kMaxNombreEscenario = 80;
const int kMaxNombreElemento = 40;
const int kMaxIntegrante = 40;
const int kMaxConexion = 40;
const int kMaxNotasElemento = 200;
const int kMaxCanal = 99;

/// Largo máximo de las observaciones del Rider (igual que firestore.rules).
const int kMaxObservaciones = 500;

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

  /// La Input List: una fila por canal de la consola, vinculada (o no) a un
  /// elemento del plano. Se guarda en el mismo documento que el plano.
  final List<EntradaEscenario> entradas;

  /// Observaciones libres para el Rider técnico (sin datos de contacto).
  final String observaciones;

  /// Cuándo se guardó por última vez (la fecha la pone el servidor); null si
  /// todavía no la tiene.
  final DateTime? actualizadoEn;

  const Escenario({
    required this.nombre,
    required this.duenoUid,
    required this.version,
    this.elementos = const [],
    this.entradas = const [],
    this.observaciones = '',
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
    final idsEntradas = <String>{};
    final entradas = <EntradaEscenario>[];
    final crudas = d['entradas'];
    if (crudas is List) {
      for (final c in crudas) {
        final e = EntradaEscenario.deMapa(c);
        if (e == null || !idsEntradas.add(e.id)) continue;
        entradas.add(e);
        if (entradas.length >= kMaxEntradas) break;
      }
    }
    final fecha = d['actualizadoEn'];
    return Escenario(
      nombre: _recortar(d['nombre'], kMaxNombreEscenario),
      duenoUid: dueno,
      version: version,
      elementos: elementos,
      entradas: entradas,
      observaciones: _recortar(d['observaciones'], kMaxObservaciones),
      actualizadoEn: fecha is Timestamp ? fecha.toDate() : null,
    );
  }

  Escenario conCambios({
    String? nombre,
    List<ElementoEscenario>? elementos,
    List<EntradaEscenario>? entradas,
    String? observaciones,
    int? version,
  }) =>
      Escenario(
        nombre: nombre == null
            ? this.nombre
            : _recortar(nombre, kMaxNombreEscenario),
        duenoUid: duenoUid,
        version: version ?? this.version,
        elementos: elementos ?? this.elementos,
        entradas: entradas ?? this.entradas,
        observaciones: observaciones == null
            ? this.observaciones
            : _recortar(observaciones, kMaxObservaciones),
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

// --- INPUT LIST (Etapa 5) ---

/// Tope de canales de la Input List (el mismo que firestore.rules).
const int kMaxEntradas = 64;
const int kMaxFuente = 40;
const int kMaxMicrofono = 40;
const int kMaxNotasEntrada = 200;
const int kMaxNotaDeCanal = 200;

enum SoporteMicro {
  ninguno,
  pieAlto,
  pieBajo,
  boom,
  clip;

  static SoporteMicro deClave(Object? c) {
    for (final s in values) {
      if (s.name == c) return s;
    }
    return ninguno;
  }

  String nombre(AppLocalizations l) => switch (this) {
        ninguno => l.inputSoporteNinguno,
        pieAlto => l.inputSoportePieAlto,
        pieBajo => l.inputSoportePieBajo,
        boom => l.inputSoporteBoom,
        clip => l.inputSoporteClip,
      };
}

/// Un canal de la consola. Vinculado a un elemento del plano por
/// [elementoId] (un elemento puede tener varios canales: una batería, un
/// teclado en estéreo); vacío si se agregó a mano.
class EntradaEscenario {
  final String id;
  final int? canal;
  final String fuente;
  final String elementoId;
  final String integrante;
  final String microfono;
  final bool di;
  final SoporteMicro soporte;
  final String notas;

  const EntradaEscenario({
    required this.id,
    this.canal,
    this.fuente = '',
    this.elementoId = '',
    this.integrante = '',
    this.microfono = '',
    this.di = false,
    this.soporte = SoporteMicro.ninguno,
    this.notas = '',
  });

  EntradaEscenario copiar({
    Object? canal = _sinCambioEntrada,
    String? fuente,
    String? integrante,
    String? microfono,
    bool? di,
    SoporteMicro? soporte,
    String? notas,
  }) =>
      EntradaEscenario(
        id: id,
        canal: identical(canal, _sinCambioEntrada)
            ? this.canal
            : ElementoEscenario._canalValido(canal),
        fuente: fuente == null ? this.fuente : _recortar(fuente, kMaxFuente),
        elementoId: elementoId,
        integrante: integrante == null
            ? this.integrante
            : _recortar(integrante, kMaxIntegrante),
        microfono: microfono == null
            ? this.microfono
            : _recortar(microfono, kMaxMicrofono),
        di: di ?? this.di,
        soporte: soporte ?? this.soporte,
        notas: notas == null ? this.notas : _recortar(notas, kMaxNotasEntrada),
      );

  static const Object _sinCambioEntrada = Object();

  Map<String, dynamic> aMapa() => {
        'id': id,
        if (canal != null) 'canal': canal,
        'fuente': fuente,
        'elementoId': elementoId,
        'integrante': integrante,
        'microfono': microfono,
        'di': di,
        'soporte': soporte.name,
        'notas': notas,
      };

  /// Lee una entrada guardada; null si no sirve (sin id). Los textos se
  /// recortan y lo desconocido se ignora.
  static EntradaEscenario? deMapa(Object? m) {
    if (m is! Map) return null;
    final id = m['id'];
    if (id is! String || id.isEmpty || id.length > 20) return null;
    final elemento = m['elementoId'];
    return EntradaEscenario(
      id: id,
      canal: ElementoEscenario._canalValido(m['canal']),
      fuente: _recortar(m['fuente'], kMaxFuente),
      elementoId: elemento is String && elemento.length <= 20 ? elemento : '',
      integrante: _recortar(m['integrante'], kMaxIntegrante),
      microfono: _recortar(m['microfono'], kMaxMicrofono),
      di: m['di'] == true,
      soporte: SoporteMicro.deClave(m['soporte']),
      notas: _recortar(m['notas'], kMaxNotasEntrada),
    );
  }
}

/// El orden típico de una consola: batería, bajo, guitarras, teclados,
/// percusión, otros, voces y coros.
const List<TipoElemento> _ordenDeConsola = [
  TipoElemento.bateria,
  TipoElemento.bajo,
  TipoElemento.guitarra,
  TipoElemento.teclado,
  TipoElemento.percusion,
  TipoElemento.otro,
  TipoElemento.voz,
  TipoElemento.coro,
];

typedef _Plantilla = ({String fuente, bool di, SoporteMicro soporte});

/// Los canales que se sugieren para un elemento (estándar de banda): una
/// batería son 6, un teclado en estéreo 2, los monitores ninguno.
List<_Plantilla> _plantillasDe(ElementoEscenario e, AppLocalizations l) {
  final base = e.nombreVisible(l);
  return switch (e.tipo) {
    TipoElemento.voz || TipoElemento.coro => [
        (fuente: base, di: false, soporte: SoporteMicro.pieAlto)
      ],
    TipoElemento.guitarra => [
        (fuente: base, di: false, soporte: SoporteMicro.pieBajo)
      ],
    TipoElemento.bajo => [
        (fuente: base, di: true, soporte: SoporteMicro.ninguno)
      ],
    TipoElemento.teclado => [
        (
          fuente: l.inputFuenteIzq(base),
          di: true,
          soporte: SoporteMicro.ninguno
        ),
        (
          fuente: l.inputFuenteDer(base),
          di: true,
          soporte: SoporteMicro.ninguno
        ),
      ],
    TipoElemento.bateria => [
        (fuente: l.inputFuenteBombo, di: false, soporte: SoporteMicro.pieBajo),
        (fuente: l.inputFuenteCaja, di: false, soporte: SoporteMicro.pieBajo),
        (fuente: l.inputFuenteTom(1), di: false, soporte: SoporteMicro.clip),
        (fuente: l.inputFuenteTom(2), di: false, soporte: SoporteMicro.clip),
        (fuente: l.inputFuenteOverheadL, di: false, soporte: SoporteMicro.boom),
        (fuente: l.inputFuenteOverheadR, di: false, soporte: SoporteMicro.boom),
      ],
    TipoElemento.percusion => [
        (fuente: base, di: false, soporte: SoporteMicro.pieBajo)
      ],
    TipoElemento.monitor => const [],
    TipoElemento.otro => [
        (fuente: base, di: false, soporte: SoporteMicro.ninguno)
      ],
  };
}

/// La lista con los canales sugeridos para los elementos que todavía no
/// tienen ninguno. **Nunca toca lo que ya existe** (ni lo editado a mano ni lo
/// que quedó sin elemento): solo agrega. Los nuevos se numeran a continuación
/// del último canal usado y, si la lista estaba vacía, en el orden de una
/// consola. Se detiene en [kMaxEntradas].
List<EntradaEscenario> sugerirEntradas(
  List<ElementoEscenario> elementos,
  List<EntradaEscenario> existentes,
  AppLocalizations l, [
  Random? azar,
]) {
  final vinculados = {
    for (final e in existentes)
      if (e.elementoId.isNotEmpty) e.elementoId
  };
  final nuevos = elementos
      .where(
          (e) => e.tipo != TipoElemento.monitor && !vinculados.contains(e.id))
      .toList()
    ..sort((a, b) {
      final g = _ordenDeConsola
          .indexOf(a.tipo)
          .compareTo(_ordenDeConsola.indexOf(b.tipo));
      return g != 0 ? g : a.x.compareTo(b.x);
    });
  final resultado = List.of(existentes);
  final usados = {for (final e in existentes) e.id};
  var siguiente = 1 + existentes.fold<int>(0, (m, e) => max(m, e.canal ?? 0));
  for (final el in nuevos) {
    for (final p in _plantillasDe(el, l)) {
      if (resultado.length >= kMaxEntradas || siguiente > kMaxCanal) {
        return resultado;
      }
      final id = idNuevoDeElemento(usados, azar);
      usados.add(id);
      resultado.add(EntradaEscenario(
        id: id,
        canal: siguiente++,
        fuente: _recortar(p.fuente, kMaxFuente),
        elementoId: el.id,
        integrante: el.integrante,
        di: p.di,
        soporte: p.soporte,
      ));
    }
  }
  return resultado;
}

/// Los canales por número (los que no tienen, al final), manteniendo el orden
/// en que están guardados cuando el número es igual.
List<EntradaEscenario> entradasOrdenadas(List<EntradaEscenario> entradas) {
  final indexadas = [
    for (var i = 0; i < entradas.length; i++) (i, entradas[i])
  ];
  indexadas.sort((a, b) {
    final ca = a.$2.canal;
    final cb = b.$2.canal;
    if (ca == null && cb != null) return 1;
    if (ca != null && cb == null) return -1;
    if (ca != null && cb != null && ca != cb) return ca.compareTo(cb);
    return a.$1.compareTo(b.$1);
  });
  return [for (final x in indexadas) x.$2];
}

/// Sube o baja un canal ([delta] -1 o +1) intercambiando su número con el del
/// vecino en el orden de la lista: los huecos que dejó el sonidista se
/// conservan. Si ya está en el borde, devuelve la lista igual.
List<EntradaEscenario> moverEntrada(
    List<EntradaEscenario> entradas, String id, int delta) {
  final orden = entradasOrdenadas(entradas);
  final i = orden.indexWhere((e) => e.id == id);
  final j = i + delta;
  if (i < 0 || j < 0 || j >= orden.length) return entradas;
  final a = orden[i];
  final b = orden[j];
  if (a.canal == b.canal) return entradas;
  return [
    for (final e in entradas)
      if (e.id == a.id)
        e.copiar(canal: b.canal)
      else if (e.id == b.id)
        e.copiar(canal: a.canal)
      else
        e
  ];
}

/// El número libre más bajo (de 1 a [kMaxCanal]); null si no queda ninguno.
int? canalLibre(List<EntradaEscenario> entradas) {
  final usados = {
    for (final e in entradas)
      if (e.canal != null) e.canal!
  };
  for (var n = 1; n <= kMaxCanal; n++) {
    if (!usados.contains(n)) return n;
  }
  return null;
}

/// Un canal agregado a mano, con el primer número libre.
EntradaEscenario entradaNueva(
  List<EntradaEscenario> entradas,
  AppLocalizations l, [
  Random? azar,
]) =>
    EntradaEscenario(
      id: idNuevoDeElemento({for (final e in entradas) e.id}, azar),
      canal: canalLibre(entradas),
      fuente: l.inputNuevoCanal,
    );

/// Los canales cuyo número aparece más de una vez.
Set<String> idsConCanalRepetido(List<EntradaEscenario> entradas) {
  final cuenta = <int, int>{};
  for (final e in entradas) {
    if (e.canal != null) cuenta[e.canal!] = (cuenta[e.canal!] ?? 0) + 1;
  }
  return {
    for (final e in entradas)
      if (e.canal != null && cuenta[e.canal!]! > 1) e.id
  };
}

/// Falta la fuente, o no hay micrófono ni caja directa.
bool entradaIncompleta(EntradaEscenario e) =>
    e.fuente.isEmpty || (e.microfono.isEmpty && !e.di);

/// Estaba vinculado a un elemento que ya no está en el plano.
bool entradaSinElemento(EntradaEscenario e, Set<String> idsElementos) =>
    e.elementoId.isNotEmpty && !idsElementos.contains(e.elementoId);

class ResumenInput {
  final int total;
  final int repetidos;
  final int incompletos;
  final int sinElemento;
  const ResumenInput(
      this.total, this.repetidos, this.incompletos, this.sinElemento);
  bool get todoBien => repetidos == 0 && incompletos == 0 && sinElemento == 0;
}

ResumenInput resumenDeInput(
    List<EntradaEscenario> entradas, List<ElementoEscenario> elementos) {
  final ids = {for (final e in elementos) e.id};
  return ResumenInput(
    entradas.length,
    idsConCanalRepetido(entradas).length,
    entradas.where(entradaIncompleta).length,
    entradas.where((e) => entradaSinElemento(e, ids)).length,
  );
}

/// Los elementos que todavía no tienen canal: ni el que se les anotó en la
/// ficha ni uno de la Input List vinculado a ellos. (Los monitores nunca.)
Set<String> idsSinCanal(
    List<ElementoEscenario> elementos, List<EntradaEscenario> entradas) {
  final conCanal = {
    for (final e in entradas)
      if (e.canal != null && e.elementoId.isNotEmpty) e.elementoId
  };
  return {
    for (final e in elementos)
      if (faltaCanal(e) && !conCanal.contains(e.id)) e.id
  };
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
ResumenEscenario resumenDe(List<ElementoEscenario> elementos,
        [List<EntradaEscenario> entradas = const []]) =>
    ResumenEscenario(elementos.length, idsSinCanal(elementos, entradas).length);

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

/// Cuánto ocupa un elemento (con su nombre) en un celular angosto, en las
/// unidades del plano: dos más cerca que esto en ambos sentidos se pisan.
const int _anchoLibre = 270, _altoLibre = 390;

/// El primer lugar del plano donde un elemento nuevo no pisa a otro: primero al
/// medio (los monitores, adelante) y después las demás filas. null si no queda.
({int x, int y})? _lugarLibre(
    TipoElemento tipo, List<ElementoEscenario> existentes) {
  final filas = tipo == TipoElemento.monitor
      ? const [920, 500, 110]
      : const [500, 110, 920];
  for (final y in filas) {
    for (final x in const [333, 667, 0, 1000]) {
      if (existentes.every((e) =>
          (e.x - x).abs() >= _anchoLibre || (e.y - y).abs() >= _altoLibre)) {
        return (x: x, y: y);
      }
    }
  }
  return null;
}

/// Un elemento nuevo en un lugar libre; con el plano lleno, cerca del centro y
/// corrido respecto del anterior para que no queden todos apilados.
ElementoEscenario elementoNuevo(
  TipoElemento tipo,
  List<ElementoEscenario> existentes, [
  Random? azar,
]) {
  final n = existentes.length;
  final libre = _lugarLibre(tipo, existentes);
  return ElementoEscenario(
    id: idNuevoDeElemento({for (final e in existentes) e.id}, azar),
    tipo: tipo,
    x: libre?.x ?? limitarPos(500 + ((n % 5) - 2) * 90),
    y: libre?.y ?? limitarPos(500 + (((n ~/ 5) % 3) - 1) * 130),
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
        'entradas': [for (final x in e.entradas) x.aMapa()],
        if (e.observaciones.isNotEmpty) 'observaciones': e.observaciones,
        'actualizadoEn': FieldValue.serverTimestamp(),
      };

  /// Lo que se escribe en Firestore (visible para probar que no se pierde
  /// ningún campo al guardar).
  @visibleForTesting
  static Map<String, dynamic> datosParaGuardar(Escenario e) => _datos(e);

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

  /// Al eliminar la cuenta: si el escenario de esa sala es suyo, borra sus
  /// eventos, las notas del sonido y el escenario. El orden importa: las reglas
  /// solo dejan borrar eventos mientras el escenario existe.
  static Future<void> eliminarSiEsDueno(String codigo, String uid) async {
    try {
      final s = await _ref(codigo).get();
      if (s.exists && s.data()?['duenoUid'] == uid) {
        for (final c in [_eventos(codigo), _notas(codigo)]) {
          for (final d in (await c.get()).docs) {
            await d.reference.delete();
          }
        }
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

  static CollectionReference<Map<String, dynamic>> _monitoreo(String codigo) =>
      FirebaseFirestore.instance
          .collection('salas')
          .doc(codigo)
          .collection('monitoreo');

  /// Las preferencias de monitoreo de la sala: uid -> preferencia.
  static Stream<Map<String, PrefMonitoreo>> streamMonitoreo(String codigo) =>
      _monitoreo(codigo).snapshots().map((s) => {
            for (final d in s.docs)
              if (PrefMonitoreo.deDatos(d.id, d.data()) != null)
                d.id: PrefMonitoreo.deDatos(d.id, d.data())!,
          });

  /// Lo que se escribe en Firestore para una preferencia.
  @visibleForTesting
  static Map<String, dynamic> datosMonitoreo(PrefMonitoreo p) =>
      {...p.aMapa(), 'actualizadoEn': FieldValue.serverTimestamp()};

  /// Guarda la preferencia de esta sesión (el documento se llama como su uid).
  static Future<void> guardarMonitoreo(String codigo, PrefMonitoreo p) =>
      _monitoreo(codigo).doc(p.id).set(datosMonitoreo(p));

  static CollectionReference<Map<String, dynamic>> _eventos(String codigo) =>
      FirebaseFirestore.instance
          .collection('salas')
          .doc(codigo)
          .collection('eventos');

  /// Los eventos de la sala, ya ordenados.
  static Stream<List<EventoShow>> streamEventos(String codigo) =>
      _eventos(codigo).snapshots().map((s) => ordenarEventos([
            for (final d in s.docs)
              if (EventoShow.deDatos(d.id, d.data()) != null)
                EventoShow.deDatos(d.id, d.data())!,
          ]));

  /// Lo que se escribe en Firestore para un evento.
  @visibleForTesting
  static Map<String, dynamic> datosEvento(EventoShow e, String duenoUid) =>
      {...e.aMapa(duenoUid), 'actualizadoEn': FieldValue.serverTimestamp()};

  static Future<void> guardarEvento(String codigo, EventoShow e) {
    final uid = AuthService.currentUser?.uid;
    if (uid == null) {
      throw StateError('Hace falta una cuenta para guardar el evento');
    }
    return _eventos(codigo).doc(e.id).set(datosEvento(e, uid));
  }

  static Future<void> eliminarEvento(String codigo, String id) =>
      _eventos(codigo).doc(id).delete();

  static CollectionReference<Map<String, dynamic>> _notas(String codigo) =>
      _ref(codigo).collection('notas');

  /// Las notas del sonido por canal: id del canal -> texto.
  static Stream<Map<String, String>> streamNotas(String codigo) =>
      _notas(codigo).snapshots().map((s) => {
            for (final d in s.docs)
              if (d.data()['texto'] is String &&
                  (d.data()['texto'] as String).trim().isNotEmpty)
                d.id: _recortar(d.data()['texto'], kMaxNotaDeCanal),
          });

  /// Borra las preferencias de monitoreo de una cuenta en una sala.
  static Future<void> eliminarMonitoreo(String codigo, String uid) =>
      _monitoreo(codigo).doc(uid).delete();

  /// Lo que se escribe en Firestore para una nota de canal.
  @visibleForTesting
  static Map<String, dynamic> datosNota(String texto) => {
        'texto': _recortar(texto, kMaxNotaDeCanal),
        'actualizadoEn': FieldValue.serverTimestamp()
      };

  /// Deja (o cambia) la nota de un canal; un texto vacío la borra. Puede
  /// hacerlo cualquier persona de la sala.
  static Future<void> guardarNota(
      String codigo, String entradaId, String texto) {
    final t = _recortar(texto, kMaxNotaDeCanal);
    final doc = _notas(codigo).doc(entradaId);
    if (t.isEmpty) return doc.delete();
    return doc.set(datosNota(t));
  }

  static Future<void> eliminar(String codigo) async {
    await _ref(codigo).delete();
    final uid = AuthService.currentUser?.uid;
    if (uid != null) await _marcarDueno(uid, codigo, false);
  }

  /// La versión que hay hoy en el servidor (null si no hay escenario o no se
  /// pudo leer): sirve para distinguir un conflicto de un error de permisos.
  /// El escenario de la sala leído una sola vez, o null si no hay.
  static Future<Escenario?> unaVez(String codigo) async {
    final s = await _ref(codigo).get();
    return s.exists ? Escenario.deDatos(s.data()) : null;
  }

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

// --- MONITOREO (Etapa 7) ---
//
// Cada músico indica qué quiere escuchar en su monitor (un nivel orientativo
// por fuente) y el sonidista ve el resumen. Son preferencias y pedidos: la app
// NO controla el volumen de ninguna consola. Se guarda un documento por
// sesión: salas/{codigo}/monitoreo/{uid}. Es por sala (no por evento): lo de
// "por evento sin tocar la plantilla" llega con la gestión de eventos.

const int kMaxNombreMonitoreo = 40;
const int kMaxNotaMonitoreo = 200;
const int kMaxFuentesMonitoreo = 48;
const String kFuenteClick = 'click';
const String kFuentePistas = 'pistas';

enum NivelMonitor {
  nada,
  poco,
  normal,
  mas;

  static NivelMonitor? deValor(Object? v) {
    if (v is! num) return null;
    final i = v.toInt();
    return (i < 0 || i >= values.length) ? null : values[i];
  }

  String nombre(AppLocalizations l) => switch (this) {
        nada => l.monitoreoNivelNada,
        poco => l.monitoreoNivelPoco,
        normal => l.monitoreoNivelNormal,
        mas => l.monitoreoNivelMas,
      };
}

/// Lo que una sesión pidió para su monitor.
class PrefMonitoreo {
  final String id;
  final String nombre;
  final String monitorId;

  /// Fuente (clave) -> nivel; lo que no está no se indicó.
  final Map<String, NivelMonitor> niveles;
  final String nota;

  const PrefMonitoreo({
    required this.id,
    this.nombre = '',
    this.monitorId = '',
    this.niveles = const {},
    this.nota = '',
  });

  bool get vacia => niveles.isEmpty && nota.isEmpty;

  Map<String, dynamic> aMapa() => {
        if (nombre.isNotEmpty) 'nombre': nombre,
        if (monitorId.isNotEmpty) 'monitorId': monitorId,
        'niveles': {for (final e in niveles.entries) e.key: e.value.index},
        if (nota.isNotEmpty) 'nota': nota,
      };

  /// Lee un documento guardado de forma defensiva (null si no sirve).
  static PrefMonitoreo? deDatos(String id, Map<String, dynamic>? d) {
    if (d == null || id.isEmpty) return null;
    final niveles = <String, NivelMonitor>{};
    final crudos = d['niveles'];
    if (crudos is Map) {
      for (final e in crudos.entries) {
        final k = e.key;
        final n = NivelMonitor.deValor(e.value);
        if (k is! String || k.isEmpty || k.length > 20 || n == null) continue;
        niveles[k] = n;
        if (niveles.length >= kMaxFuentesMonitoreo) break;
      }
    }
    return PrefMonitoreo(
      id: id,
      nombre: _recortar(d['nombre'], kMaxNombreMonitoreo),
      monitorId: _recortar(d['monitorId'], 20),
      niveles: niveles,
      nota: _recortar(d['nota'], kMaxNotaMonitoreo),
    );
  }
}

/// Una fuente que se puede pedir en el monitor.
class FuenteMonitoreo {
  final String clave;
  final String nombre;
  const FuenteMonitoreo(this.clave, this.nombre);
}

/// Las fuentes del escenario (menos los monitores) más click y pistas. Si el
/// escenario no tiene fuentes se ofrece una lista fija por tipo.
List<FuenteMonitoreo> fuentesDeMonitoreo(
    List<ElementoEscenario> elementos, AppLocalizations l) {
  final fuentes = <FuenteMonitoreo>[];
  for (final e in elementos) {
    if (e.tipo == TipoElemento.monitor) continue;
    final base = e.nombreVisible(l);
    fuentes.add(FuenteMonitoreo(
        e.id, e.integrante.isEmpty ? base : '$base (${e.integrante})'));
  }
  if (fuentes.isEmpty) {
    for (final t in TipoElemento.values) {
      if (t == TipoElemento.monitor || t == TipoElemento.otro) continue;
      fuentes.add(FuenteMonitoreo('tipo_${t.name}', t.nombre(l)));
    }
  }
  fuentes.add(FuenteMonitoreo(kFuenteClick, l.monitoreoClick));
  fuentes.add(FuenteMonitoreo(kFuentePistas, l.monitoreoPistas));
  return fuentes;
}

/// Los monitores del plano, en el orden en que están.
List<ElementoEscenario> monitoresDe(List<ElementoEscenario> elementos) => [
      for (final e in elementos)
        if (e.tipo == TipoElemento.monitor) e
    ];

/// El nombre de un monitor: el escrito o "Monitor n".
String nombreDeMonitor(ElementoEscenario m, List<ElementoEscenario> elementos,
    AppLocalizations l) {
  if (m.nombre.isNotEmpty) return m.nombre;
  final n = monitoresDe(elementos).indexWhere((x) => x.id == m.id) + 1;
  return l.monitoreoMonitorN(n < 1 ? 1 : n);
}

/// Las preferencias de los músicos que usan el mismo monitor.
class GrupoMonitor {
  final String titulo;
  final List<PrefMonitoreo> prefs;
  const GrupoMonitor(this.titulo, this.prefs);
}

/// El resumen para el sonidista: un grupo por monitor (en el orden del plano)
/// y al final los que no eligieron monitor (o eligieron uno que ya no existe).
/// Se omiten las preferencias sin nada indicado.
List<GrupoMonitor> resumenMonitoreo(Iterable<PrefMonitoreo> prefs,
    List<ElementoEscenario> elementos, AppLocalizations l) {
  final conDatos = [
    for (final p in prefs)
      if (!p.vacia) p
  ]..sort((a, b) => a.nombre.toLowerCase().compareTo(b.nombre.toLowerCase()));
  final monitores = monitoresDe(elementos);
  final grupos = <GrupoMonitor>[];
  final usados = <String>{};
  for (final m in monitores) {
    final suyos = [
      for (final p in conDatos)
        if (p.monitorId == m.id) p
    ];
    if (suyos.isEmpty) continue;
    usados.addAll(suyos.map((p) => p.id));
    grupos.add(GrupoMonitor(nombreDeMonitor(m, elementos, l), suyos));
  }
  final sueltos = [
    for (final p in conDatos)
      if (!usados.contains(p.id)) p
  ];
  if (sueltos.isNotEmpty) {
    grupos.add(GrupoMonitor(l.monitoreoSinMonitor, sueltos));
  }
  return grupos;
}

/// "Voz Ana: Más · Bajo: Normal", en el orden de las fuentes; ignora las
/// fuentes que ya no existen en el escenario.
String lineaDePreferencia(
    PrefMonitoreo p, List<FuenteMonitoreo> fuentes, AppLocalizations l) {
  return [
    for (final f in fuentes)
      if (p.niveles[f.clave] != null)
        '${f.nombre}: ${p.niveles[f.clave]!.nombre(l)}'
  ].join(' · ');
}

// --- EVENTOS / SHOWS (Etapa 8) ---
//
// Un evento es una ficha dentro de la sala (salas/{codigo}/eventos/{id}) que
// reúne lo que ya existe sin duplicarlo: el escenario con su Input List y el
// Rider, los integrantes (salen del escenario), el setlist de la sala (en
// vivo), las preferencias de monitoreo y, si se quiere, un vínculo a un grupo
// del Cronograma (solo el id y el nombre; sus datos no se copian). Los crea y
// edita quien es dueño del escenario; el resto consulta.
//
// El escenario del evento sigue al vivo hasta que se "fija la versión": ahí se
// guarda una copia congelada y el evento muestra esa copia, así los cambios
// posteriores del escenario no alteran un show ya armado ni uno pasado.

const int kMaxEventos = 20;
const int kMaxNombreEvento = 80;
const int kMaxLugarEvento = 80;
const int kMaxNotasEvento = 300;

enum EstadoEvento {
  preparacion,
  confirmado,
  realizado,
  cancelado;

  static EstadoEvento deClave(Object? c) {
    for (final e in values) {
      if (e.name == c) return e;
    }
    return preparacion;
  }

  /// Los que todavía están por hacerse.
  bool get activo => this == preparacion || this == confirmado;

  String nombre(AppLocalizations l) => switch (this) {
        preparacion => l.eventoEstadoPreparacion,
        confirmado => l.eventoEstadoConfirmado,
        realizado => l.eventoEstadoRealizado,
        cancelado => l.eventoEstadoCancelado,
      };
}

/// 'AAAA-MM-DD' si es una fecha real; si no, ''.
String fechaEventoValida(Object? v) {
  if (v is! String || !RegExp(r'^\d{4}-\d{2}-\d{2}$').hasMatch(v)) return '';
  final d = DateTime.tryParse(v);
  return (d == null || d.toIso8601String().substring(0, 10) != v) ? '' : v;
}

/// 'HH:MM' si es una hora real; si no, ''.
String horaEventoValida(Object? v) {
  if (v is! String || !RegExp(r'^\d{2}:\d{2}$').hasMatch(v)) return '';
  final h = int.parse(v.substring(0, 2));
  final m = int.parse(v.substring(3));
  return (h > 23 || m > 59) ? '' : v;
}

/// La copia congelada del escenario que lleva un evento.
class FijadoEvento {
  final String nombre;
  final List<ElementoEscenario> elementos;
  final List<EntradaEscenario> entradas;
  final String observaciones;

  /// La versión del escenario de la que salió la copia.
  final int versionOrigen;

  /// Cuándo se fijó; null mientras no se guardó (el servidor pone la fecha).
  final DateTime? fijadoEn;

  const FijadoEvento({
    required this.nombre,
    required this.elementos,
    required this.entradas,
    required this.observaciones,
    required this.versionOrigen,
    this.fijadoEn,
  });

  static FijadoEvento desdeEscenario(Escenario e) => FijadoEvento(
        nombre: e.nombre,
        elementos: List.of(e.elementos),
        entradas: List.of(e.entradas),
        observaciones: e.observaciones,
        versionOrigen: e.version,
      );

  /// El escenario que se muestra cuando el evento tiene versión fijada.
  Escenario comoEscenario(String duenoUid) => Escenario(
        nombre: nombre,
        duenoUid: duenoUid,
        version: versionOrigen,
        elementos: elementos,
        entradas: entradas,
        observaciones: observaciones,
        actualizadoEn: fijadoEn,
      );

  Map<String, dynamic> aMapa() => {
        'nombre': nombre,
        'elementos': [for (final x in elementos) x.aMapa()],
        'entradas': [for (final x in entradas) x.aMapa()],
        'observaciones': observaciones,
        'versionOrigen': versionOrigen,
        'fijadoEn': fijadoEn == null
            ? FieldValue.serverTimestamp()
            : Timestamp.fromDate(fijadoEn!),
      };

  /// Lee la copia guardada de forma defensiva (null si no sirve).
  static FijadoEvento? deMapa(Object? m) {
    if (m is! Map) return null;
    final version = m['versionOrigen'];
    final e = Escenario.deDatos({
      'duenoUid': '-',
      'version': version is int ? version : 0,
      'nombre': m['nombre'],
      'elementos': m['elementos'],
      'entradas': m['entradas'],
      'observaciones': m['observaciones'],
    });
    if (e == null) return null;
    final fecha = m['fijadoEn'];
    return FijadoEvento(
      nombre: e.nombre,
      elementos: e.elementos,
      entradas: e.entradas,
      observaciones: e.observaciones,
      versionOrigen: e.version,
      fijadoEn: fecha is Timestamp ? fecha.toDate() : null,
    );
  }
}

class EventoShow {
  final String id;
  final String nombre;

  /// 'AAAA-MM-DD' o '' si todavía no tiene fecha.
  final String fecha;

  /// 'HH:MM' o ''.
  final String hora;
  final String lugar;
  final String notas;
  final EstadoEvento estado;

  /// Vínculo opcional a un grupo del Cronograma (solo id y nombre).
  final String grupoId;
  final String grupoNombre;
  final FijadoEvento? fijado;

  /// Plan de tiempos del show (sets, descansos y cambios de escenario).
  final List<BloqueShow> bloques;

  /// Lo que se anota después del show.
  final String observacionesPost;

  /// El cronómetro compartido; null si nunca se usó.
  final RelojShow? reloj;

  const EventoShow({
    required this.id,
    required this.nombre,
    this.fecha = '',
    this.hora = '',
    this.lugar = '',
    this.notas = '',
    this.estado = EstadoEvento.preparacion,
    this.grupoId = '',
    this.grupoNombre = '',
    this.fijado,
    this.bloques = const [],
    this.observacionesPost = '',
    this.reloj,
  });

  static const Object _igual = Object();

  EventoShow copiar({
    String? nombre,
    String? fecha,
    String? hora,
    String? lugar,
    String? notas,
    EstadoEvento? estado,
    String? grupoId,
    String? grupoNombre,
    Object? fijado = _igual,
    List<BloqueShow>? bloques,
    String? observacionesPost,
    Object? reloj = _igual,
  }) =>
      EventoShow(
        id: id,
        nombre:
            nombre == null ? this.nombre : _recortar(nombre, kMaxNombreEvento),
        fecha: fecha == null ? this.fecha : fechaEventoValida(fecha),
        hora: hora == null ? this.hora : horaEventoValida(hora),
        lugar: lugar == null ? this.lugar : _recortar(lugar, kMaxLugarEvento),
        notas: notas == null ? this.notas : _recortar(notas, kMaxNotasEvento),
        estado: estado ?? this.estado,
        grupoId: grupoId == null ? this.grupoId : _recortar(grupoId, 40),
        grupoNombre:
            grupoNombre == null ? this.grupoNombre : _recortar(grupoNombre, 80),
        fijado:
            identical(fijado, _igual) ? this.fijado : fijado as FijadoEvento?,
        bloques:
            bloques == null ? this.bloques : List.of(bloques.take(kMaxBloques)),
        observacionesPost: observacionesPost == null
            ? this.observacionesPost
            : _recortar(observacionesPost, kMaxObsPosteriores),
        reloj: identical(reloj, _igual) ? this.reloj : reloj as RelojShow?,
      );

  Map<String, dynamic> aMapa(String duenoUid) => {
        'nombre': nombre,
        'fecha': fecha,
        'hora': hora,
        'lugar': lugar,
        'notas': notas,
        'estado': estado.name,
        if (grupoId.isNotEmpty) 'grupoId': grupoId,
        if (grupoId.isNotEmpty) 'grupoNombre': grupoNombre,
        if (fijado != null) 'fijado': fijado!.aMapa(),
        if (bloques.isNotEmpty) 'bloques': [for (final b in bloques) b.aMapa()],
        if (observacionesPost.isNotEmpty)
          'observacionesPost': observacionesPost,
        if (reloj != null) 'reloj': reloj!.aMapa(),
        'duenoUid': duenoUid,
      };

  /// Lee un evento guardado de forma defensiva (null si no sirve).
  static EventoShow? deDatos(String id, Map<String, dynamic>? d) {
    if (d == null || id.isEmpty) return null;
    final nombre = _recortar(d['nombre'], kMaxNombreEvento);
    if (nombre.isEmpty) return null;
    return EventoShow(
      id: id,
      nombre: nombre,
      fecha: fechaEventoValida(d['fecha']),
      hora: horaEventoValida(d['hora']),
      lugar: _recortar(d['lugar'], kMaxLugarEvento),
      notas: _recortar(d['notas'], kMaxNotasEvento),
      estado: EstadoEvento.deClave(d['estado']),
      grupoId: _recortar(d['grupoId'], 40),
      grupoNombre: _recortar(d['grupoNombre'], 80),
      fijado: FijadoEvento.deMapa(d['fijado']),
      bloques: BloqueShow.lista(d['bloques']),
      observacionesPost: _recortar(d['observacionesPost'], kMaxObsPosteriores),
      reloj: RelojShow.deMapa(d['reloj']),
    );
  }
}

// --- Tiempos y cronómetro del show (Etapa 9) ---

const int kMaxBloques = 20;
const int kMaxNombreBloque = 40;
const int kMaxMinutosBloque = 240;
const int kMaxObsPosteriores = 500;

/// Tope del cronómetro (24 h) para que un dato roto no desborde nada.
const int kMaxRelojMs = 86400000;

enum TipoBloque {
  set,
  descanso,
  cambio;

  static TipoBloque deClave(Object? c) {
    for (final t in values) {
      if (t.name == c) return t;
    }
    return set;
  }

  IconData get icono => switch (this) {
        set => Icons.queue_music,
        descanso => Icons.free_breakfast_outlined,
        cambio => Icons.swap_horiz,
      };

  String nombre(AppLocalizations l) => switch (this) {
        set => l.bloqueSet,
        descanso => l.bloqueDescanso,
        cambio => l.bloqueCambio,
      };
}

/// Un tramo del show con su duración estimada.
class BloqueShow {
  final String id;
  final TipoBloque tipo;
  final String nombre;
  final int minutos;
  const BloqueShow({
    required this.id,
    required this.tipo,
    this.nombre = '',
    this.minutos = 30,
  });

  BloqueShow copiar({String? nombre, int? minutos}) => BloqueShow(
        id: id,
        tipo: tipo,
        nombre:
            nombre == null ? this.nombre : _recortar(nombre, kMaxNombreBloque),
        minutos: minutos == null ? this.minutos : _minutosValidos(minutos),
      );

  static int _minutosValidos(Object? v) =>
      v is num ? v.toInt().clamp(1, kMaxMinutosBloque) : 1;

  /// El nombre para mostrar: el escrito o el del tipo.
  String nombreVisible(AppLocalizations l) =>
      nombre.isEmpty ? tipo.nombre(l) : nombre;

  Map<String, dynamic> aMapa() =>
      {'id': id, 'tipo': tipo.name, 'nombre': nombre, 'minutos': minutos};

  static BloqueShow? deMapa(Object? m) {
    if (m is! Map) return null;
    final id = m['id'];
    if (id is! String || id.isEmpty || id.length > 20) return null;
    return BloqueShow(
      id: id,
      tipo: TipoBloque.deClave(m['tipo']),
      nombre: _recortar(m['nombre'], kMaxNombreBloque),
      minutos: _minutosValidos(m['minutos']),
    );
  }

  /// Lee la lista guardada: descarta lo inválido y lo repetido, y respeta el
  /// máximo.
  static List<BloqueShow> lista(Object? crudos) {
    if (crudos is! List) return const [];
    final vistos = <String>{};
    final r = <BloqueShow>[];
    for (final c in crudos) {
      final b = deMapa(c);
      if (b == null || !vistos.add(b.id)) continue;
      r.add(b);
      if (r.length >= kMaxBloques) break;
    }
    return r;
  }
}

BloqueShow bloqueNuevo(TipoBloque tipo, List<BloqueShow> actuales) {
  final usados = {for (final b in actuales) b.id};
  var n = actuales.length + 1;
  while (usados.contains('b$n')) {
    n++;
  }
  return BloqueShow(
      id: 'b$n',
      tipo: tipo,
      minutos: switch (tipo) {
        TipoBloque.set => 45,
        TipoBloque.descanso => 15,
        TipoBloque.cambio => 10,
      });
}

/// Mueve un bloque [delta] lugares (-1 sube, 1 baja); devuelve la misma lista
/// si no se puede.
List<BloqueShow> moverBloque(List<BloqueShow> bloques, String id, int delta) {
  final i = bloques.indexWhere((b) => b.id == id);
  final j = i + delta;
  if (i < 0 || j < 0 || j >= bloques.length) return bloques;
  final copia = List.of(bloques);
  final b = copia.removeAt(i);
  copia.insert(j, b);
  return copia;
}

Duration duracionEstimada(List<BloqueShow> bloques) =>
    Duration(minutes: bloques.fold(0, (s, b) => s + b.minutos));

/// 'm:ss' o 'h:mm:ss'.
String formatoDuracion(Duration d) {
  final s = d.inSeconds < 0 ? 0 : d.inSeconds;
  final h = s ~/ 3600;
  final m = (s % 3600) ~/ 60;
  final seg = s % 60;
  final ss = seg.toString().padLeft(2, '0');
  return h > 0 ? '$h:${m.toString().padLeft(2, '0')}:$ss' : '$m:$ss';
}

/// La hora (HH:MM) que resulta de sumar [despues] a [hora]; '' si no hay hora.
String horaMasDuracion(String hora, Duration despues) {
  final h = horaEventoValida(hora);
  if (h.isEmpty) return '';
  final base = int.parse(h.substring(0, 2)) * 60 + int.parse(h.substring(3));
  final total = (base + despues.inMinutes) % 1440;
  return '${(total ~/ 60).toString().padLeft(2, '0')}:${(total % 60).toString().padLeft(2, '0')}';
}

enum EstadoReloj { detenido, corriendo, pausado }

/// El cronómetro compartido del show. No se escribe cada segundo: se guarda el
/// momento en que arrancó (según el reloj del dispositivo del dueño) y lo ya
/// acumulado; cada pantalla calcula el tiempo con su propia hora, así que dos
/// dispositivos con la hora desfasada verán una diferencia pequeña.
class RelojShow {
  final EstadoReloj estado;
  final DateTime? base;
  final int acumuladoMs;
  const RelojShow({
    this.estado = EstadoReloj.detenido,
    this.base,
    this.acumuladoMs = 0,
  });

  Duration transcurrido(DateTime ahora) {
    var ms = acumuladoMs;
    if (estado == EstadoReloj.corriendo && base != null) {
      final extra = ahora.difference(base!).inMilliseconds;
      ms += extra < 0 ? 0 : extra;
    }
    return Duration(milliseconds: ms.clamp(0, kMaxRelojMs));
  }

  /// Terminó: se detuvo con algo de tiempo contado.
  bool get terminado => estado == EstadoReloj.detenido && acumuladoMs > 0;

  RelojShow iniciar(DateTime ahora) => RelojShow(
      estado: EstadoReloj.corriendo, base: ahora, acumuladoMs: acumuladoMs);

  RelojShow pausar(DateTime ahora) => RelojShow(
      estado: EstadoReloj.pausado,
      acumuladoMs: transcurrido(ahora).inMilliseconds);

  RelojShow finalizar(DateTime ahora) => RelojShow(
      estado: EstadoReloj.detenido,
      acumuladoMs: transcurrido(ahora).inMilliseconds);

  RelojShow reiniciar() => const RelojShow();

  Map<String, dynamic> aMapa() => {
        'estado': estado.name,
        'acumuladoMs': acumuladoMs,
        if (base != null) 'base': Timestamp.fromDate(base!),
      };

  static RelojShow? deMapa(Object? m) {
    if (m is! Map) return null;
    final ac = m['acumuladoMs'];
    final base = m['base'];
    var estado = EstadoReloj.values.firstWhere((e) => e.name == m['estado'],
        orElse: () => EstadoReloj.detenido);
    final fecha = base is Timestamp ? base.toDate() : null;
    // Corriendo sin hora de inicio no se puede seguir: queda en pausa.
    if (estado == EstadoReloj.corriendo && fecha == null) {
      estado = EstadoReloj.pausado;
    }
    return RelojShow(
      estado: estado,
      base: estado == EstadoReloj.corriendo ? fecha : null,
      acumuladoMs: ac is num ? ac.toInt().clamp(0, kMaxRelojMs) : 0,
    );
  }
}

/// Dónde está el show dentro del plan de bloques.
class PosicionPlan {
  /// El bloque en curso y el que sigue (null si no hay).
  final BloqueShow? actual;
  final BloqueShow? siguiente;
  final int? indice;

  /// Lo que falta para terminar el bloque en curso.
  final Duration restante;

  /// Cuánto se pasó del tiempo estimado total (cero mientras no se pasó).
  final Duration excedido;
  const PosicionPlan({
    this.actual,
    this.siguiente,
    this.indice,
    this.restante = Duration.zero,
    this.excedido = Duration.zero,
  });
}

PosicionPlan posicionEnPlan(List<BloqueShow> bloques, Duration transcurrido) {
  var inicio = Duration.zero;
  for (var i = 0; i < bloques.length; i++) {
    final fin = inicio + Duration(minutes: bloques[i].minutos);
    if (transcurrido < fin) {
      return PosicionPlan(
        actual: bloques[i],
        siguiente: i + 1 < bloques.length ? bloques[i + 1] : null,
        indice: i,
        restante: fin - transcurrido,
      );
    }
    inicio = fin;
  }
  return PosicionPlan(
      excedido: bloques.isEmpty ? Duration.zero : transcurrido - inicio);
}

/// Un id corto para un evento nuevo.
String idEvento([Random? azar]) {
  final r = azar ?? Random();
  const letras = 'abcdefghijklmnopqrstuvwxyz0123456789';
  return List.generate(8, (_) => letras[r.nextInt(letras.length)]).join();
}

/// Primero los que están por hacerse (la fecha más próxima arriba, los que
/// todavía no tienen fecha al final de ese grupo) y después los realizados o
/// cancelados (el más reciente primero).
List<EventoShow> ordenarEventos(Iterable<EventoShow> eventos) {
  int clave(EventoShow e) => e.estado.activo ? 0 : 1;
  final lista = List.of(eventos);
  lista.sort((a, b) {
    final g = clave(a).compareTo(clave(b));
    if (g != 0) return g;
    if (a.fecha.isEmpty != b.fecha.isEmpty) return a.fecha.isEmpty ? 1 : -1;
    final c = a.estado.activo
        ? a.fecha.compareTo(b.fecha)
        : b.fecha.compareTo(a.fecha);
    return c != 0
        ? c
        : a.nombre.toLowerCase().compareTo(b.nombre.toLowerCase());
  });
  return lista;
}

/// El escenario que muestra un evento: la copia fijada o, si no hay, el vivo.
Escenario escenarioDelEvento(Escenario vivo, EventoShow e) =>
    e.fijado?.comoEscenario(vivo.duenoUid) ?? vivo;

/// Fija la versión: copia el escenario actual dentro del evento.
EventoShow fijarVersion(EventoShow e, Escenario vivo) =>
    e.copiar(fijado: FijadoEvento.desdeEscenario(vivo));

/// Un evento nuevo a partir de otro (configuración habitual): mismo lugar,
/// hora, vínculo y versión fijada; sin fecha y en preparación.
EventoShow duplicarEvento(EventoShow e, String id, String nombre) => EventoShow(
      id: id,
      nombre: _recortar(nombre, kMaxNombreEvento),
      hora: e.hora,
      lugar: e.lugar,
      notas: e.notas,
      grupoId: e.grupoId,
      grupoNombre: e.grupoNombre,
      bloques: e.bloques,
      fijado: e.fijado == null
          ? null
          : FijadoEvento(
              nombre: e.fijado!.nombre,
              elementos: e.fijado!.elementos,
              entradas: e.fijado!.entradas,
              observaciones: e.fijado!.observaciones,
              versionOrigen: e.fijado!.versionOrigen,
              fijadoEn: e.fijado!.fijadoEn),
    );

/// Los integrantes que figuran en el escenario (plano e Input List), sin
/// repetir y por orden alfabético.
List<String> integrantesDe(Escenario e) {
  final vistos = <String, String>{};
  void sumar(String nombre) {
    final n = nombre.trim();
    if (n.isNotEmpty) vistos.putIfAbsent(n.toLowerCase(), () => n);
  }

  for (final x in e.elementos) {
    sumar(x.integrante);
  }
  for (final x in e.entradas) {
    sumar(x.integrante);
  }
  final lista = vistos.values.toList()
    ..sort((a, b) => a.toLowerCase().compareTo(b.toLowerCase()));
  return lista;
}

// --- RIDER TÉCNICO (Etapa 6) ---

/// Deja solo lo que las fuentes estándar del PDF (Helvetica) saben dibujar:
/// Latin-1. Lo demás (símbolos musicales, otros alfabetos, emojis) se cambia
/// por algo parecido o por "?", para que el PDF nunca salga con cuadros ni
/// falle al generarse.
String textoParaPdf(String s) {
  final b = StringBuffer();
  for (final r in s.replaceAll('\r\n', '\n').runes) {
    if (r == 0x0A) {
      b.write('\n');
    } else if (r == 0x09) {
      b.write(' ');
    } else if (r == 0x2013 || r == 0x2014 || r == 0x2022) {
      b.write('-');
    } else if (r == 0x2018 || r == 0x2019) {
      b.write("'");
    } else if (r == 0x201C || r == 0x201D) {
      b.write('"');
    } else if (r == 0x2026) {
      b.write('...');
    } else if (r == 0x266F) {
      b.write('#');
    } else if (r == 0x266D) {
      b.write('b');
    } else if (r < 0x20 || (r >= 0x7F && r <= 0x9F)) {
      // caracteres de control: se omiten
    } else if (r <= 0xFF) {
      b.writeCharCode(r);
    } else {
      b.write('?');
    }
  }
  return b.toString();
}

/// El nombre del archivo del Rider a partir del nombre del escenario.
String nombreArchivoRider(String nombre) {
  const de = 'áàäâéèëêíìïîóòöôúùüûñç';
  const a = 'aaaaeeeeiiiioooouuuunc';
  var s = nombre.toLowerCase();
  for (var i = 0; i < de.length; i++) {
    s = s.replaceAll(de[i], a[i]);
  }
  s = s
      .replaceAll(RegExp(r'[^a-z0-9]+'), '-')
      .replaceAll(RegExp(r'^-+|-+$'), '');
  if (s.length > 40) s = s.substring(0, 40);
  return 'rider-${s.isEmpty ? 'escenario' : s}.pdf';
}

/// Recorta [texto] para que entre en [ancho] puntos con [fuente].
String _ajustarAlAncho(sf_pdf.PdfFont fuente, String texto, double ancho) {
  if (fuente.measureString(texto).width <= ancho) return texto;
  var t = texto;
  while (t.length > 1 && fuente.measureString('$t...').width > ancho) {
    t = t.substring(0, t.length - 1);
  }
  return '$t...';
}

/// Arma el Rider técnico en PDF (A4) a partir del escenario actual: plano,
/// integrantes e instrumentos, Input List y observaciones. Se genera en el
/// dispositivo; no se sube a ningún lado. No incluye el código de la sala ni
/// datos de contacto. [fecha] ya viene escrita en el idioma de la persona.
Future<Uint8List> generarRider(Escenario e, AppLocalizations l,
    {required String fecha}) async {
  final documento = sf_pdf.PdfDocument();
  try {
    documento.pageSettings.size = sf_pdf.PdfPageSize.a4;
    documento.pageSettings.margins.all = 36;
    documento.pageSettings.margins.bottom = 52;

    final fTitulo = sf_pdf.PdfStandardFont(sf_pdf.PdfFontFamily.helvetica, 18,
        style: sf_pdf.PdfFontStyle.bold);
    final fSeccion = sf_pdf.PdfStandardFont(sf_pdf.PdfFontFamily.helvetica, 12,
        style: sf_pdf.PdfFontStyle.bold);
    final fNegrita = sf_pdf.PdfStandardFont(sf_pdf.PdfFontFamily.helvetica, 9,
        style: sf_pdf.PdfFontStyle.bold);
    final fTexto = sf_pdf.PdfStandardFont(sf_pdf.PdfFontFamily.helvetica, 9);
    final fChica = sf_pdf.PdfStandardFont(sf_pdf.PdfFontFamily.helvetica, 8);
    final negro = sf_pdf.PdfBrushes.black;
    final gris = sf_pdf.PdfSolidBrush(sf_pdf.PdfColor(90, 90, 90));
    final centrado = sf_pdf.PdfStringFormat(
        alignment: sf_pdf.PdfTextAlignment.center,
        lineAlignment: sf_pdf.PdfVerticalAlignment.middle);

    var pagina = documento.pages.add();
    final ancho = pagina.getClientSize().width;
    final alto = pagina.getClientSize().height;
    var y = 0.0;

    void haceFalta(double espacio) {
      if (y + espacio > alto) {
        pagina = documento.pages.add();
        y = 0;
      }
    }

    void seccion(String texto) {
      haceFalta(60);
      pagina.graphics.drawString(textoParaPdf(texto), fSeccion,
          brush: negro, bounds: Rect.fromLTWH(0, y, ancho, 16));
      y += 20;
    }

    // Encabezado
    final nombre =
        e.nombre.trim().isEmpty ? l.escenarioNombreDefecto : e.nombre;
    pagina.graphics.drawString(textoParaPdf(nombre), fTitulo,
        brush: negro,
        bounds: Rect.fromLTWH(0, y, ancho, 24),
        format: sf_pdf.PdfStringFormat(
            lineAlignment: sf_pdf.PdfVerticalAlignment.middle));
    y += 24;
    pagina.graphics.drawString(textoParaPdf(l.riderTitulo), fTexto,
        brush: gris, bounds: Rect.fromLTWH(0, y, ancho, 12));
    y += 16;
    pagina.graphics.drawLine(sf_pdf.PdfPen(sf_pdf.PdfColor(0, 0, 0), width: 1),
        Offset(0, y), Offset(ancho, y));
    y += 12;

    // 1. Plano
    seccion(l.riderPlano);
    final altoPlano = ancho * 0.56;
    haceFalta(altoPlano + 10);
    final g = pagina.graphics;
    g.drawRectangle(
        pen: sf_pdf.PdfPen(sf_pdf.PdfColor(60, 60, 60), width: 1),
        bounds: Rect.fromLTWH(0, y, ancho, altoPlano));
    g.drawString(textoParaPdf(l.riderPublico), fChica,
        brush: gris,
        bounds: Rect.fromLTWH(0, y + altoPlano - 14, ancho, 12),
        format: centrado);
    const cajaAncho = 88.0;
    const cajaAlto = 24.0;
    final libreX = ancho - cajaAncho;
    final libreY = altoPlano - cajaAlto - 16;
    for (final el in e.elementos) {
      final x0 = el.x / kPosMax * libreX;
      final y0 = y + 2 + el.y / kPosMax * libreY;
      final caja = Rect.fromLTWH(x0, y0, cajaAncho, cajaAlto);
      final redondo = switch (el.tipo) {
        TipoElemento.voz ||
        TipoElemento.coro ||
        TipoElemento.bateria ||
        TipoElemento.percusion =>
          true,
        _ => false,
      };
      final relleno = sf_pdf.PdfSolidBrush(el.tipo == TipoElemento.monitor
          ? sf_pdf.PdfColor(215, 215, 215)
          : sf_pdf.PdfColor(238, 238, 238));
      final lapiz = sf_pdf.PdfPen(sf_pdf.PdfColor(30, 30, 30), width: 0.8);
      if (redondo) {
        g.drawEllipse(caja, pen: lapiz, brush: relleno);
      } else {
        g.drawRectangle(pen: lapiz, brush: relleno, bounds: caja);
      }
      g.drawString(
          _ajustarAlAncho(
              fChica, textoParaPdf(el.nombreVisible(l)), cajaAncho - 14),
          fChica,
          brush: negro,
          bounds: caja,
          format: centrado);
    }
    y += altoPlano + 14;

    void tabla(List<String> cabecera, List<List<String>> filas,
        List<double> proporciones) {
      final grilla = sf_pdf.PdfGrid();
      grilla.columns.add(count: cabecera.length);
      for (var i = 0; i < cabecera.length; i++) {
        grilla.columns[i].width = ancho * proporciones[i];
      }
      grilla.style.font = fTexto;
      grilla.style.cellPadding =
          sf_pdf.PdfPaddings(left: 3, right: 3, top: 2, bottom: 2);
      grilla.repeatHeader = true;
      grilla.headers.add(1);
      final h = grilla.headers[0];
      h.style.font = fNegrita;
      h.style.backgroundBrush =
          sf_pdf.PdfSolidBrush(sf_pdf.PdfColor(225, 225, 225));
      for (var i = 0; i < cabecera.length; i++) {
        h.cells[i].value = textoParaPdf(cabecera[i]);
      }
      for (final fila in filas) {
        final r = grilla.rows.add();
        for (var i = 0; i < fila.length; i++) {
          r.cells[i].value = textoParaPdf(fila[i]);
        }
      }
      haceFalta(60);
      final res = grilla.draw(
          page: pagina,
          bounds: Rect.fromLTWH(0, y, 0, 0),
          format: sf_pdf.PdfLayoutFormat(
              layoutType: sf_pdf.PdfLayoutType.paginate));
      if (res != null) {
        pagina = res.page;
        y = res.bounds.bottom + 16;
      }
    }

    void sinDatos() {
      haceFalta(20);
      pagina.graphics.drawString(textoParaPdf(l.riderSinDatos), fTexto,
          brush: gris, bounds: Rect.fromLTWH(0, y, ancho, 12));
      y += 22;
    }

    // 2. Integrantes e instrumentos
    seccion(l.riderIntegrantes);
    if (e.elementos.isEmpty) {
      sinDatos();
    } else {
      tabla(
        [
          l.riderColElemento,
          l.riderColIntegrante,
          l.riderColConexion,
          l.riderColNotas
        ],
        [
          for (final el in e.elementos)
            [
              el.nombre.isEmpty
                  ? el.tipo.nombre(l)
                  : '${el.nombre} (${el.tipo.nombre(l)})',
              el.integrante,
              el.conexion,
              el.notas,
            ]
        ],
        [0.28, 0.2, 0.2, 0.32],
      );
    }

    // 3. Input List
    seccion(l.escenarioVistaEntradas);
    if (e.entradas.isEmpty) {
      sinDatos();
    } else {
      tabla(
        [
          l.riderColCanal,
          l.riderColFuente,
          l.riderColIntegrante,
          l.riderColMicrofono,
          l.riderColSoporte,
          l.riderColNotas
        ],
        [
          for (final en in entradasOrdenadas(e.entradas))
            [
              en.canal?.toString() ?? '-',
              en.fuente,
              en.integrante,
              [if (en.microfono.isNotEmpty) en.microfono, if (en.di) 'DI']
                  .join(' + '),
              en.soporte == SoporteMicro.ninguno ? '' : en.soporte.nombre(l),
              en.notas,
            ]
        ],
        [0.08, 0.2, 0.16, 0.2, 0.14, 0.22],
      );
    }

    // 4. Observaciones
    if (e.observaciones.trim().isNotEmpty) {
      seccion(l.riderObservaciones);
      final texto = sf_pdf.PdfTextElement(
          text: textoParaPdf(e.observaciones.trim()),
          font: fTexto,
          brush: negro);
      texto.draw(
          page: pagina,
          bounds: Rect.fromLTWH(0, y, ancho, 0),
          format: sf_pdf.PdfLayoutFormat(
              layoutType: sf_pdf.PdfLayoutType.paginate));
    }

    // Pie de cada página: quién lo generó y el número de página.
    final total = documento.pages.count;
    for (var i = 0; i < total; i++) {
      final p = documento.pages[i];
      final pie = alto + 14;
      p.graphics.drawString(textoParaPdf(l.riderGeneradoCon(fecha)), fChica,
          brush: gris, bounds: Rect.fromLTWH(0, pie, ancho * 0.7, 12));
      p.graphics.drawString(textoParaPdf(l.riderPagina(i + 1, total)), fChica,
          brush: gris,
          bounds: Rect.fromLTWH(0, pie, ancho, 12),
          format:
              sf_pdf.PdfStringFormat(alignment: sf_pdf.PdfTextAlignment.right));
    }
    return Uint8List.fromList(await documento.save());
  } finally {
    documento.dispose();
  }
}

// --- PANTALLAS ---

/// La pestaña "Escenario" de la sala: carga el escenario y muestra, según el
/// caso, el estado vacío, el editor (dueño) o la consulta (el resto).
/// Como la pestaña Escenario viene desactivada, quien entra a una sala que ya
/// tiene uno no se enteraría: se le avisa arriba de [child], con "Verlo" (la
/// activa) o "Ahora no". Sale una sola vez por sala en cada dispositivo, no se
/// le muestra a quien lo creó y solo se consulta el servidor si hace falta.
class AvisoEscenarioDeSala extends StatefulWidget {
  final String codigoSala;

  /// La persona no tiene activada la pestaña (y ya se sabe qué eligió).
  final bool pestanaOculta;

  /// Activa la pestaña y la muestra.
  final VoidCallback alVer;
  final Widget child;

  /// Para las pruebas; sin ellos se usa la sala real y la cuenta actual.
  final Future<Escenario?> Function()? consultar;
  final String? miUid;

  const AvisoEscenarioDeSala({
    super.key,
    required this.codigoSala,
    required this.pestanaOculta,
    required this.alVer,
    required this.child,
    this.consultar,
    this.miUid,
  });

  static String claveVisto(String codigo) => 'aviso_escenario_visto_$codigo';

  @override
  State<AvisoEscenarioDeSala> createState() => _AvisoEscenarioDeSalaState();
}

class _AvisoEscenarioDeSalaState extends State<AvisoEscenarioDeSala> {
  bool _consultado = false;
  bool _hay = false;

  @override
  void initState() {
    super.initState();
    _consultarSiHaceFalta();
  }

  @override
  void didUpdateWidget(AvisoEscenarioDeSala viejo) {
    super.didUpdateWidget(viejo);
    _consultarSiHaceFalta();
  }

  Future<void> _consultarSiHaceFalta() async {
    if (_consultado || !widget.pestanaOculta) return;
    _consultado = true;
    try {
      final prefs = await SharedPreferences.getInstance();
      final clave = AvisoEscenarioDeSala.claveVisto(widget.codigoSala);
      if (prefs.getBool(clave) ?? false) return;
      final e = await (widget.consultar ??
          () => EscenarioService.unaVez(widget.codigoSala))();
      if (e == null || !mounted) return;
      if (e.duenoUid == (widget.miUid ?? AuthService.currentUser?.uid)) return;
      setState(() => _hay = true);
    } catch (err) {
      // Es solo un aviso: sin red o ante cualquier error, no se muestra.
      debugPrint('No se pudo mirar si la sala tiene escenario: $err');
    }
  }

  Future<void> _cerrar({required bool ver}) async {
    setState(() => _hay = false);
    if (ver) widget.alVer();
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool(
          AvisoEscenarioDeSala.claveVisto(widget.codigoSala), true);
    } catch (_) {}
  }

  Widget _aviso(BuildContext context) {
    final l = context.l10n;
    final tema = Theme.of(context);
    final boton =
        OutlinedButton.styleFrom(foregroundColor: tema.colorScheme.onSurface);
    return Material(
      color: tema.colorScheme.surface,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Icon(Icons.map_outlined, color: context.acento),
              const SizedBox(width: 10),
              Expanded(child: Text(l.avisoEscenario)),
            ]),
            const SizedBox(height: 8),
            Wrap(
              alignment: WrapAlignment.end,
              spacing: 8,
              runSpacing: 4,
              children: [
                TextButton(
                    onPressed: () => _cerrar(ver: false),
                    style: TextButton.styleFrom(
                        foregroundColor: tema.colorScheme.onSurface),
                    child: Text(l.tarjetasAhoraNo)),
                OutlinedButton(
                    onPressed: () => _cerrar(ver: true),
                    style: boton,
                    child: Text(l.avisoEscenarioVer,
                        style: const TextStyle(fontWeight: FontWeight.bold))),
              ],
            ),
            const Divider(height: 12),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) => Column(children: [
        // Siempre en el mismo lugar: así, al cerrarse el aviso, las pestañas de
        // abajo no se vuelven a armar.
        if (_hay && widget.pestanaOculta)
          _aviso(context)
        else
          const SizedBox.shrink(),
        Expanded(child: widget.child),
      ]);
}

class EscenarioTab extends StatefulWidget {
  final String codigoSala;
  const EscenarioTab({super.key, required this.codigoSala});

  @override
  State<EscenarioTab> createState() => _EscenarioTabState();
}

class _EscenarioTabState extends State<EscenarioTab> {
  late Stream<Escenario?> _stream = EscenarioService.stream(widget.codigoSala);
  late Stream<Map<String, String>> _notas =
      EscenarioService.streamNotas(widget.codigoSala);
  late Stream<Map<String, PrefMonitoreo>> _monitoreo =
      EscenarioService.streamMonitoreo(widget.codigoSala);
  late Stream<List<EventoShow>> _eventos =
      EscenarioService.streamEventos(widget.codigoSala);
  late Stream<List<String>> _setlist = _titulosDelSetlist(widget.codigoSala);

  static Stream<List<String>> _titulosDelSetlist(String codigo) =>
      SetlistService.streamSetlist(codigo).map((s) => [
            for (final d in s.docs)
              if ((d.data()['titulo'] as String? ?? '').trim().isNotEmpty)
                (d.data()['titulo'] as String).trim()
          ]);
  bool _creando = false;

  /// Un flujo que falla no puede quedar callado: se anota (y se ve en la
  /// consola o en los informes) en vez de mostrar una lista vacía sin más.
  static T? _datos<T>(String que, AsyncSnapshot<T> s) {
    if (s.hasError) debugPrint('Escenario: falló $que: ${s.error}');
    return s.data;
  }

  void _reintentar() => setState(() {
        _stream = EscenarioService.stream(widget.codigoSala);
        _notas = EscenarioService.streamNotas(widget.codigoSala);
        _monitoreo = EscenarioService.streamMonitoreo(widget.codigoSala);
        _eventos = EscenarioService.streamEventos(widget.codigoSala);
        _setlist = _titulosDelSetlist(widget.codigoSala);
      });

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

  /// Los grupos del Cronograma a los que esta cuenta puede acceder.
  static Future<List<({String id, String nombre})>>
      _gruposDelCronograma() async {
    try {
      final grupos = await GruposService.cargarMisGrupos();
      return [for (final g in grupos) (id: g.id, nombre: g.nombre)];
    } catch (_) {
      return const [];
    }
  }

  /// ¿Hay una reunión de ese grupo en esa fecha? null si no se puede saber
  /// (sin acceso o sin conexión).
  static Future<bool?> _hayReunion(String grupoId, String fecha) async {
    try {
      final f = DateTime.parse(fecha);
      final reuniones =
          await GruposService.cargarReunionesDelMes(grupoId, f.year, f.month);
      return reuniones.any((r) => r.fecha == fecha);
    } catch (_) {
      return null;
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
        return StreamBuilder<Map<String, String>>(
          stream: _notas,
          builder: (context, notas) =>
              StreamBuilder<Map<String, PrefMonitoreo>>(
            stream: _monitoreo,
            builder: (context, monitoreo) => StreamBuilder<List<EventoShow>>(
              stream: _eventos,
              builder: (context, eventos) => StreamBuilder<List<String>>(
                stream: _setlist,
                builder: (context, setlist) => EscenarioEditor(
                  key: ValueKey('escenario_${widget.codigoSala}'),
                  escenario: e,
                  soloLectura: !dueno,
                  alGuardar: (n) =>
                      EscenarioService.guardar(widget.codigoSala, n),
                  versionRemota: () =>
                      EscenarioService.versionRemota(widget.codigoSala),
                  alEliminar: () =>
                      EscenarioService.eliminar(widget.codigoSala),
                  notas: _datos('las notas', notas) ?? const {},
                  alGuardarNota: (id, t) =>
                      EscenarioService.guardarNota(widget.codigoSala, id, t),
                  monitoreo: _datos('el monitoreo', monitoreo) ?? const {},
                  miUid: AuthService.currentUser?.uid,
                  alGuardarMonitoreo: (p) =>
                      EscenarioService.guardarMonitoreo(widget.codigoSala, p),
                  eventos: _datos('los eventos', eventos) ?? const [],
                  alGuardarEvento: (e) =>
                      EscenarioService.guardarEvento(widget.codigoSala, e),
                  alEliminarEvento: (id) =>
                      EscenarioService.eliminarEvento(widget.codigoSala, id),
                  titulosSetlist: _datos('el setlist', setlist) ?? const [],
                  gruposCronograma: _gruposDelCronograma,
                  hayReunionCronograma: _hayReunion,
                ),
              ),
            ),
          ),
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

  /// Las notas del sonido por canal (id del canal -> texto) y cómo guardar
  /// una. Cualquier persona de la sala puede dejar una; si [alGuardarNota] es
  /// null no se muestra el campo.
  final Map<String, String> notas;
  final Future<void> Function(String entradaId, String texto)? alGuardarNota;

  /// Cómo mostrar el PDF del Rider y cómo compartirlo (nombre del archivo
  /// incluido). Por defecto: el visor de PDF y el menú de compartir del
  /// sistema; se cambian para probar sin plataforma.
  final Widget Function(Uint8List pdf)? vistaPreviaPdf;
  final Future<void> Function(Uint8List pdf, String nombre)? compartirPdf;

  /// Preferencias de monitoreo de la sala (uid -> preferencia), el uid de esta
  /// sesión y cómo guardar la suya. Sin [alGuardarMonitoreo] o [miUid] solo se
  /// ve el resumen.
  final Map<String, PrefMonitoreo> monitoreo;
  final String? miUid;
  final Future<void> Function(PrefMonitoreo pref)? alGuardarMonitoreo;

  /// Eventos / shows de la sala y cómo guardarlos o borrarlos (solo el dueño
  /// del escenario). [titulosSetlist] es el setlist de la sala en vivo;
  /// [gruposCronograma] y [hayReunionCronograma] enlazan con el Cronograma de
  /// grupos (opcional).
  final List<EventoShow> eventos;
  final Future<void> Function(EventoShow evento)? alGuardarEvento;
  final Future<void> Function(String id)? alEliminarEvento;
  final List<String> titulosSetlist;
  final Future<List<({String id, String nombre})>> Function()? gruposCronograma;
  final Future<bool?> Function(String grupoId, String fecha)?
      hayReunionCronograma;

  /// La hora actual para el cronómetro (se cambia para probar).
  final DateTime Function()? horaActual;

  const EscenarioEditor({
    super.key,
    required this.escenario,
    required this.soloLectura,
    required this.alGuardar,
    this.versionRemota,
    this.alEliminar,
    this.notas = const {},
    this.alGuardarNota,
    this.vistaPreviaPdf,
    this.compartirPdf,
    this.monitoreo = const {},
    this.miUid,
    this.alGuardarMonitoreo,
    this.eventos = const [],
    this.alGuardarEvento,
    this.alEliminarEvento,
    this.titulosSetlist = const [],
    this.gruposCronograma,
    this.hayReunionCronograma,
    this.horaActual,
  });

  @override
  State<EscenarioEditor> createState() => _EscenarioEditorState();
}

class _EscenarioEditorState extends State<EscenarioEditor>
    with WidgetsBindingObserver {
  late List<ElementoEscenario> _elementos;
  late List<EntradaEscenario> _entradas;
  late String _nombre;
  late String _observaciones;
  late final ValueNotifier<Map<String, PrefMonitoreo>> _monitoreo =
      ValueNotifier(widget.monitoreo);
  late final ValueNotifier<_DatosShow> _show = ValueNotifier(_datosShow());

  _DatosShow _datosShow() => _DatosShow(widget.eventos, widget.titulosSetlist,
      widget.monitoreo.values.where((p) => !p.vacia).length);

  /// La versión sobre la que se basa el próximo guardado.
  late int _version;
  String? _sel;
  String? _selEntrada;
  _Vista _vista = _Vista.plano;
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

  /// Cuántas veces se reemplazó lo del editor por lo del servidor. Va en la
  /// clave de los campos de texto: sin eso conservan lo que mostraban.
  int _recargas = 0;

  void _adoptar(Escenario e) {
    _recargas++;
    _elementos = List.of(e.elementos);
    _entradas = List.of(e.entradas);
    _nombre = e.nombre;
    _observaciones = e.observaciones;
    _version = e.version;
    _sucio = false;
    _conflicto = false;
    _estado = _Estado.guardado;
    if (_sel != null && !_elementos.any((x) => x.id == _sel)) _sel = null;
    if (_selEntrada != null && !_entradas.any((x) => x.id == _selEntrada)) {
      _selEntrada = null;
    }
  }

  @override
  void didUpdateWidget(EscenarioEditor viejo) {
    super.didUpdateWidget(viejo);
    if (!identical(viejo.monitoreo, widget.monitoreo) ||
        !identical(viejo.eventos, widget.eventos) ||
        !identical(viejo.titulosSetlist, widget.titulosSetlist)) {
      // Se avisa después de construir: las pantallas de monitoreo y de
      // eventos escuchan.
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        _monitoreo.value = widget.monitoreo;
        _show.value = _datosShow();
      });
    }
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
    _monitoreo.dispose();
    _show.dispose();
    _reloj?.cancel();
    _relojSinRed?.cancel();
    // Al salir de la pantalla no se pierde lo pendiente.
    if (_sucio && !_conflicto && !widget.soloLectura) {
      unawaited(widget.alGuardar(_actual(_version + 1)).catchError((_) {}));
    }
    super.dispose();
  }

  Escenario _actual(int version) => widget.escenario.conCambios(
      nombre: _nombre,
      elementos: List.of(_elementos),
      entradas: List.of(_entradas),
      observaciones: _observaciones,
      version: version);

  /// Abre la lista de eventos con el escenario actual del editor.
  void _abrirEventos() {
    final vivo = _actual(_version);
    Navigator.of(context).push(MaterialPageRoute<void>(
      builder: (_) => _EventosPantalla(
        datos: _show,
        vivo: vivo,
        soloLectura: widget.soloLectura,
        acciones: _AccionesEventos(
          alGuardar: widget.alGuardarEvento,
          alEliminar: widget.alEliminarEvento,
          grupos: widget.gruposCronograma,
          hayReunion: widget.hayReunionCronograma,
          vistaPrevia: widget.vistaPreviaPdf,
          compartir: widget.compartirPdf,
          ahora: widget.horaActual,
        ),
      ),
    ));
  }

  /// Abre las preferencias de monitoreo con el plano actual del editor.
  void _abrirMonitoreo() {
    final elementos = List.of(_elementos);
    Navigator.of(context).push(MaterialPageRoute<void>(
      fullscreenDialog: true,
      builder: (_) => _MonitoreoPantalla(
        elementos: elementos,
        prefs: _monitoreo,
        miUid: widget.miUid,
        alGuardar: widget.alGuardarMonitoreo,
      ),
    ));
  }

  /// Abre la pantalla del Rider con lo que hay ahora en el editor (aunque
  /// todavía no se haya guardado).
  void _abrirRider() {
    final base = _actual(_version);
    Navigator.of(context).push(MaterialPageRoute<void>(
      fullscreenDialog: true,
      builder: (_) => _RiderPantalla(
        base: base,
        soloLectura: widget.soloLectura,
        vistaPrevia: widget.vistaPreviaPdf,
        compartir: widget.compartirPdf,
        alCambiarObservaciones: (t) => setState(() {
          _observaciones = t;
          _cambio();
        }),
      ),
    ));
  }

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

  // --- Input List ---

  /// Agrega los canales sugeridos para los elementos que todavía no tienen.
  void _generarEntradas() {
    final l = context.l10n;
    final nuevas = sugerirEntradas(_elementos, _entradas, l);
    final agregadas = nuevas.length - _entradas.length;
    setState(() {
      if (agregadas > 0) {
        _entradas = nuevas;
        _cambio();
      }
    });
    final mensaje = (agregadas == 0 && _entradas.length >= kMaxEntradas)
        ? l.inputMaximo(kMaxEntradas)
        : l.inputGeneradas(agregadas);
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(mensaje)));
  }

  void _agregarEntrada() {
    final l = context.l10n;
    if (_entradas.length >= kMaxEntradas) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(l.inputMaximo(kMaxEntradas))));
      return;
    }
    final e = entradaNueva(_entradas, l);
    setState(() {
      _entradas = [..._entradas, e];
      _selEntrada = e.id;
      _cambio();
    });
  }

  void _actualizarEntrada(EntradaEscenario nueva) {
    final i = _entradas.indexWhere((x) => x.id == nueva.id);
    if (i < 0) return;
    setState(() {
      _entradas = List.of(_entradas)..[i] = nueva;
      _cambio();
    });
  }

  void _moverEntrada(String id, int delta) {
    final movidas = moverEntrada(_entradas, id, delta);
    if (identical(movidas, _entradas)) return;
    setState(() {
      _entradas = movidas;
      _cambio();
    });
  }

  void _eliminarEntrada(String id) => setState(() {
        _entradas = _entradas.where((x) => x.id != id).toList();
        _selEntrada = null;
        _cambio();
      });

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

  EntradaEscenario? get _entradaSel {
    for (final e in _entradas) {
      if (e.id == _selEntrada) return e;
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    // La pestaña llega hasta el borde de la pantalla: sin el SafeArea el final
    // queda tapado por la barra de navegación de Android.
    return SafeArea(
        top: false,
        child: LayoutBuilder(builder: (context, caja) {
          final ancho = caja.maxWidth >= 760;
          final sinCanal = idsSinCanal(_elementos, _entradas);
          final plano = _verLista
              ? _ListaElementos(
                  elementos: ordenadosParaLista(_elementos, l),
                  sinCanal: sinCanal,
                  seleccionado: _sel,
                  alSeleccionar: (id) =>
                      setState(() => _sel = id == _sel ? null : id),
                )
              : _Plano(
                  elementos: _elementos,
                  seleccionado: _sel,
                  soloLectura: widget.soloLectura,
                  marcarIncompletos: widget.soloLectura,
                  sinCanal: sinCanal,
                  alSeleccionar: (id) =>
                      setState(() => _sel = id == _sel ? null : id),
                  alMover: (e, dx, dy, w, h) =>
                      _actualizar(movidoEnPlano(e, dx, dy, w, h)),
                );
          final resumen = _Resumen(
            resumen: resumenDe(_elementos, _entradas),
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
                  key: ValueKey('ficha_${sel.id}_$_recargas'),
                  elemento: sel,
                  soloLectura: widget.soloLectura,
                  alCambiar: _actualizar,
                  alEliminar: () => _eliminarElemento(sel.id),
                  alCerrar: () => setState(() => _sel = null),
                );
          // Input List
          final entradaSel = _entradaSel;
          final fichaEntrada = entradaSel == null
              ? null
              : _FichaEntrada(
                  key: ValueKey('fila_${entradaSel.id}_$_recargas'),
                  entrada: entradaSel,
                  soloLectura: widget.soloLectura,
                  nota: widget.notas[entradaSel.id] ?? '',
                  alGuardarNota: widget.alGuardarNota == null
                      ? null
                      : (t) => widget.alGuardarNota!(entradaSel.id, t),
                  alCambiar: _actualizarEntrada,
                  alSubir: () => _moverEntrada(entradaSel.id, -1),
                  alBajar: () => _moverEntrada(entradaSel.id, 1),
                  alEliminar: () => _eliminarEntrada(entradaSel.id),
                  alCerrar: () => setState(() => _selEntrada = null),
                );
          final listaEntradas = _ListaEntradas(
            entradas: entradasOrdenadas(_entradas),
            elementos: _elementos,
            notas: widget.notas,
            seleccionada: _selEntrada,
            soloLectura: widget.soloLectura,
            alSeleccionar: (id) =>
                setState(() => _selEntrada = id == _selEntrada ? null : id),
            alGenerar: _generarEntradas,
            alAgregar: _agregarEntrada,
          );
          final selector = Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _SelectorVista(
                vista: _vista,
                alCambiar: (v) => setState(() => _vista = v),
              ),
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Wrap(spacing: 8, runSpacing: 4, children: [
                  OutlinedButton.icon(
                    onPressed: _abrirRider,
                    icon: const Icon(Icons.picture_as_pdf_outlined),
                    label: Text(l.riderBoton),
                  ),
                  OutlinedButton.icon(
                    onPressed: _abrirMonitoreo,
                    icon: const Icon(Icons.headphones_outlined),
                    label: Text(l.monitoreoBoton),
                  ),
                  OutlinedButton.icon(
                    onPressed: _abrirEventos,
                    icon: const Icon(Icons.event_note_outlined),
                    label: Text(l.eventoBoton),
                  ),
                ]),
              ),
            ],
          );
          final enEntradas = _vista == _Vista.entradas;
          final cabecera = _Cabecera(
            key: ValueKey('cabecera_$_recargas'),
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
              _Aviso(
                  icono: Icons.visibility_outlined,
                  texto: l.escenarioSoloDueno),
            // Con un conflicto reintentar no serviría: solo queda recargar.
            if (_estado == _Estado.error && !_conflicto)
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
              child:
                  Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Expanded(
                  child: ListView(children: [
                    cabecera,
                    ...avisos,
                    selector,
                    if (enEntradas)
                      listaEntradas
                    else ...[
                      resumen,
                      plano,
                      if (consultaVacia != null) consultaVacia,
                      if (paleta != null) paleta,
                    ],
                  ]),
                ),
                const SizedBox(width: 12),
                SizedBox(
                  width: 320,
                  child: (enEntradas ? fichaEntrada : ficha) ??
                      Padding(
                        padding: const EdgeInsets.all(8),
                        child: Text(
                            enEntradas
                                ? l.inputTocaUnCanal
                                : (_elementos.isEmpty && !widget.soloLectura
                                    ? l.escenarioPlanoVacio
                                    : l.escenarioTocaUnElemento),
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
              selector,
              if (enEntradas) ...[
                listaEntradas,
                if (fichaEntrada != null) fichaEntrada,
              ] else ...[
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
            ],
          );
        }));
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
    super.key,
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

  /// Los elementos sin canal (ni anotado en la ficha ni en la Input List).
  final Set<String> sinCanal;

  const _Plano({
    required this.elementos,
    required this.seleccionado,
    required this.soloLectura,
    required this.alSeleccionar,
    required this.alMover,
    required this.sinCanal,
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
                    incompleto: marcarIncompletos && sinCanal.contains(e.id),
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

/// Arrastre de un elemento del plano. El plano está dentro de una lista y de
/// las pestañas de la sala, que reclaman el dedo antes que un arrastre libre
/// (este espera el doble de recorrido): en el celular, mover un elemento
/// desplazaba la pantalla o cambiaba de pestaña. Este reclama un poco antes que
/// ellas, con el umbral táctil que informa cada equipo.
class _ArrastreDeElemento extends PanGestureRecognizer {
  @override
  bool hasSufficientGlobalDistanceToAccept(
          PointerDeviceKind pointerDeviceKind, double? deviceTouchSlop) =>
      globalDistanceMoved.abs() >
      computeHitSlop(pointerDeviceKind, gestureSettings) * 0.7;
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
        child: RawGestureDetector(
          behavior: HitTestBehavior.opaque,
          gestures: {
            TapGestureRecognizer:
                GestureRecognizerFactoryWithHandlers<TapGestureRecognizer>(
                    TapGestureRecognizer.new, (r) => r.onTap = alTocar),
            if (alMover != null)
              _ArrastreDeElemento:
                  GestureRecognizerFactoryWithHandlers<_ArrastreDeElemento>(
                      _ArrastreDeElemento.new,
                      (r) => r
                        ..gestureSettings =
                            MediaQuery.maybeGestureSettingsOf(context)
                        ..onUpdate = (d) => alMover!(d.delta)),
          },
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
  final Set<String> sinCanal;
  final String? seleccionado;
  final ValueChanged<String> alSeleccionar;
  const _ListaElementos({
    required this.elementos,
    required this.sinCanal,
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
                  : (sinCanal.contains(e.id)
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

enum _Vista { plano, entradas }

/// Alterna entre el plano y la Input List.
class _SelectorVista extends StatelessWidget {
  final _Vista vista;
  final ValueChanged<_Vista> alCambiar;
  const _SelectorVista({required this.vista, required this.alCambiar});

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: SizedBox(
        width: double.infinity,
        child: SegmentedButton<_Vista>(
          showSelectedIcon: false,
          segments: [
            ButtonSegment(
                value: _Vista.plano, label: Text(l.escenarioVistaPlano)),
            ButtonSegment(
                value: _Vista.entradas, label: Text(l.escenarioVistaEntradas)),
          ],
          selected: {vista},
          onSelectionChanged: (s) => alCambiar(s.first),
        ),
      ),
    );
  }
}

/// Lo que se ve de la sala en el resumen de un show (todo en vivo).
class _DatosShow {
  final List<EventoShow> eventos;
  final List<String> setlist;
  final int musicosConPreferencias;
  const _DatosShow(this.eventos, this.setlist, this.musicosConPreferencias);
}

/// Lo que las pantallas de eventos necesitan del exterior (se puede cambiar
/// para probar sin Firebase).
class _AccionesEventos {
  final Future<void> Function(EventoShow)? alGuardar;
  final Future<void> Function(String id)? alEliminar;
  final Future<List<({String id, String nombre})>> Function()? grupos;
  final Future<bool?> Function(String grupoId, String fecha)? hayReunion;
  final Widget Function(Uint8List pdf)? vistaPrevia;
  final Future<void> Function(Uint8List pdf, String nombre)? compartir;

  /// La hora actual (se cambia para probar el cronómetro).
  final DateTime Function()? ahora;
  const _AccionesEventos({
    this.alGuardar,
    this.alEliminar,
    this.grupos,
    this.hayReunion,
    this.vistaPrevia,
    this.compartir,
    this.ahora,
  });

  DateTime hora() => ahora?.call() ?? DateTime.now();
}

String _fechaLegible(BuildContext context, String iso) {
  final l = context.l10n;
  final f = fechaEventoValida(iso);
  if (f.isEmpty) return l.eventoSinFecha;
  return DateFormat.yMMMd(Localizations.localeOf(context).toString())
      .format(DateTime.parse(f));
}

String _cuando(BuildContext context, EventoShow e) => [
      _fechaLegible(context, e.fecha),
      if (e.hora.isNotEmpty) e.hora,
      if (e.lugar.isNotEmpty) e.lugar,
    ].join(' · ');

/// La lista de eventos de la sala.
class _EventosPantalla extends StatefulWidget {
  final ValueListenable<_DatosShow> datos;
  final Escenario vivo;
  final bool soloLectura;
  final _AccionesEventos acciones;
  const _EventosPantalla({
    required this.datos,
    required this.vivo,
    required this.soloLectura,
    required this.acciones,
  });

  @override
  State<_EventosPantalla> createState() => _EventosPantallaState();
}

class _EventosPantallaState extends State<_EventosPantalla> {
  bool _historial = false;

  ValueListenable<_DatosShow> get datos => widget.datos;
  Escenario get vivo => widget.vivo;
  bool get soloLectura => widget.soloLectura;
  _AccionesEventos get acciones => widget.acciones;

  void _abrir(BuildContext context, EventoShow e) {
    Navigator.of(context).push(MaterialPageRoute<void>(
      builder: (_) => _EventoPantalla(
        inicial: e,
        datos: datos,
        vivo: vivo,
        soloLectura: soloLectura,
        acciones: acciones,
      ),
    ));
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final tema = Theme.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(l.eventoBoton)),
      body: SafeArea(
        child: ValueListenableBuilder<_DatosShow>(
          valueListenable: datos,
          builder: (context, d, _) {
            final todos = ordenarEventos(d.eventos);
            final lista = [
              for (final e in todos)
                if (e.estado.activo != _historial) e
            ];
            return ListView(padding: const EdgeInsets.all(12), children: [
              SizedBox(
                width: double.infinity,
                child: SegmentedButton<bool>(
                  showSelectedIcon: false,
                  segments: [
                    ButtonSegment(
                        value: false, label: Text(l.eventoTabProximos)),
                    ButtonSegment(
                        value: true, label: Text(l.eventoTabHistorial)),
                  ],
                  selected: {_historial},
                  onSelectionChanged: (s) =>
                      setState(() => _historial = s.first),
                ),
              ),
              const SizedBox(height: 8),
              if (lista.isEmpty)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  child: Text(
                      _historial
                          ? l.eventoHistorialVacio
                          : (soloLectura
                              ? l.eventoVacioConsulta
                              : l.eventoVacio),
                      textAlign: TextAlign.center,
                      style: tema.textTheme.bodySmall),
                ),
              for (final e in lista)
                Card(
                  margin: const EdgeInsets.only(bottom: 8),
                  child: ListTile(
                    title: Text(e.nombre),
                    subtitle: Text([
                      _cuando(context, e),
                      [
                        e.estado.nombre(l),
                        if (e.reloj?.terminado == true)
                          l.eventoDuro(formatoDuracion(
                              Duration(milliseconds: e.reloj!.acumuladoMs))),
                      ].join(' · '),
                      if (_historial && e.observacionesPost.isNotEmpty)
                        e.observacionesPost,
                    ].join('\n')),
                    isThreeLine: true,
                    onTap: () => _abrir(context, e),
                  ),
                ),
              if (!soloLectura && !_historial && acciones.alGuardar != null)
                OutlinedButton.icon(
                  onPressed: () {
                    if (d.eventos.length >= kMaxEventos) {
                      ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(content: Text(l.eventoMaximo(kMaxEventos))));
                      return;
                    }
                    _abrir(
                        context,
                        EventoShow(
                            id: idEvento(),
                            nombre: vivo.nombre.isEmpty
                                ? l.escenarioNombreDefecto
                                : vivo.nombre));
                  },
                  icon: const Icon(Icons.add),
                  label: Text(l.eventoNuevo),
                ),
            ]);
          },
        ),
      ),
    );
  }
}

/// La ficha de un evento (el dueño la edita) y el resumen del show.
class _EventoPantalla extends StatefulWidget {
  final EventoShow inicial;
  final ValueListenable<_DatosShow> datos;
  final Escenario vivo;
  final bool soloLectura;
  final _AccionesEventos acciones;
  const _EventoPantalla({
    required this.inicial,
    required this.datos,
    required this.vivo,
    required this.soloLectura,
    required this.acciones,
  });

  @override
  State<_EventoPantalla> createState() => _EventoPantallaState();
}

class _EventoPantallaState extends State<_EventoPantalla> {
  late final TextEditingController _nombre =
      TextEditingController(text: widget.inicial.nombre);
  late final TextEditingController _lugar =
      TextEditingController(text: widget.inicial.lugar);
  late final TextEditingController _notas =
      TextEditingController(text: widget.inicial.notas);
  late final TextEditingController _obsPost =
      TextEditingController(text: widget.inicial.observacionesPost);
  late List<BloqueShow> _bloques = List.of(widget.inicial.bloques);
  late String _fecha = widget.inicial.fecha;
  late String _hora = widget.inicial.hora;
  late EstadoEvento _estado = widget.inicial.estado;
  late String _grupoId = widget.inicial.grupoId;
  late String _grupoNombre = widget.inicial.grupoNombre;
  bool _ocupado = false;
  late final Future<List<({String id, String nombre})>>? _grupos =
      widget.acciones.grupos?.call();

  bool get _edita => !widget.soloLectura && widget.acciones.alGuardar != null;

  @override
  void dispose() {
    _nombre.dispose();
    _lugar.dispose();
    _notas.dispose();
    _obsPost.dispose();
    super.dispose();
  }

  void _agregarBloque(TipoBloque tipo) {
    final l = context.l10n;
    if (_bloques.length >= kMaxBloques) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(l.bloqueMaximo(kMaxBloques))));
      return;
    }
    setState(() => _bloques = [..._bloques, bloqueNuevo(tipo, _bloques)]);
  }

  void _cambiarBloque(BloqueShow nuevo) {
    final i = _bloques.indexWhere((b) => b.id == nuevo.id);
    if (i < 0) return;
    setState(() => _bloques = List.of(_bloques)..[i] = nuevo);
  }

  /// Lo último que hay guardado de este evento (o el inicial si es nuevo).
  EventoShow _guardado(_DatosShow d) {
    for (final e in d.eventos) {
      if (e.id == widget.inicial.id) return e;
    }
    return widget.inicial;
  }

  Future<void> _guardar(EventoShow nuevo, {String? mensaje}) async {
    final l = context.l10n;
    final mensajero = ScaffoldMessenger.of(context);
    setState(() => _ocupado = true);
    try {
      await widget.acciones.alGuardar!(nuevo);
      mensajero
          .showSnackBar(SnackBar(content: Text(mensaje ?? l.eventoGuardado)));
    } catch (_) {
      mensajero.showSnackBar(SnackBar(content: Text(l.eventoErrorGuardar)));
    } finally {
      if (mounted) setState(() => _ocupado = false);
    }
  }

  Future<void> _guardarFicha(EventoShow base) {
    final l = context.l10n;
    if (_nombre.text.trim().isEmpty) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(l.eventoNombreVacio)));
      return Future.value();
    }
    return _guardar(base.copiar(
      nombre: _nombre.text.trim(),
      fecha: _fecha,
      hora: _hora,
      lugar: _lugar.text.trim(),
      notas: _notas.text.trim(),
      estado: _estado,
      grupoId: _grupoId,
      grupoNombre: _grupoId.isEmpty ? '' : _grupoNombre,
      bloques: _bloques,
      observacionesPost: _obsPost.text.trim(),
    ));
  }

  Future<void> _elegirFecha() async {
    final hoy = DateTime.now();
    final actual = DateTime.tryParse(_fecha) ?? hoy;
    final r = await showDatePicker(
      context: context,
      initialDate: actual,
      firstDate: DateTime(hoy.year - 5),
      lastDate: DateTime(hoy.year + 10),
    );
    if (r != null) setState(() => _fecha = fechaIso(r));
  }

  Future<void> _elegirHora() async {
    final partes = _hora.split(':');
    final inicial = partes.length == 2
        ? TimeOfDay(
            hour: int.tryParse(partes[0]) ?? 20,
            minute: int.tryParse(partes[1]) ?? 0)
        : const TimeOfDay(hour: 20, minute: 0);
    final r = await showTimePicker(context: context, initialTime: inicial);
    if (r != null) {
      setState(() => _hora =
          '${r.hour.toString().padLeft(2, '0')}:${r.minute.toString().padLeft(2, '0')}');
    }
  }

  Future<void> _duplicar(EventoShow base) async {
    final l = context.l10n;
    if (widget.datos.value.eventos.length >= kMaxEventos) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(l.eventoMaximo(kMaxEventos))));
      return;
    }
    await _guardar(duplicarEvento(base, idEvento(), l.eventoCopia(base.nombre)),
        mensaje: l.eventoDuplicado);
  }

  Future<void> _eliminar() async {
    final l = context.l10n;
    final navegador = Navigator.of(context);
    final si = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: Text(l.eventoEliminar),
        content: Text(l.eventoEliminarConfirma),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(c, false),
              child: Text(l.cancelar)),
          TextButton(
              onPressed: () => Navigator.pop(c, true), child: Text(l.eliminar)),
        ],
      ),
    );
    if (si != true) return;
    try {
      await widget.acciones.alEliminar?.call(widget.inicial.id);
      navegador.pop();
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(l.eventoErrorGuardar)));
      }
    }
  }

  void _verRider(EventoShow e) {
    Navigator.of(context).push(MaterialPageRoute<void>(
      fullscreenDialog: true,
      builder: (_) => _RiderPantalla(
        base: escenarioDelEvento(widget.vivo, e),
        soloLectura: true,
        vistaPrevia: widget.acciones.vistaPrevia,
        compartir: widget.acciones.compartir,
        alCambiarObservaciones: (_) {},
      ),
    ));
  }

  Widget _bloque(String titulo, List<Widget> hijos) => Card(
        margin: const EdgeInsets.only(bottom: 8),
        child: Padding(
          padding: const EdgeInsets.all(10),
          child:
              Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(titulo, style: Theme.of(context).textTheme.titleSmall),
            const SizedBox(height: 4),
            ...hijos,
          ]),
        ),
      );

  Widget _formulario(EventoShow base) {
    final l = context.l10n;
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      TextField(
        controller: _nombre,
        maxLength: kMaxNombreEvento,
        decoration: InputDecoration(
            labelText: l.eventoNombre, counterText: '', isDense: true),
      ),
      const SizedBox(height: 8),
      Wrap(spacing: 8, runSpacing: 4, children: [
        OutlinedButton.icon(
          onPressed: _elegirFecha,
          icon: const Icon(Icons.event),
          label: Text('${l.eventoFecha}: ${_fechaLegible(context, _fecha)}'),
        ),
        OutlinedButton.icon(
          onPressed: _elegirHora,
          icon: const Icon(Icons.schedule),
          label: Text('${l.eventoHora}: ${_hora.isEmpty ? '-' : _hora}'),
        ),
      ]),
      const SizedBox(height: 8),
      TextField(
        controller: _lugar,
        maxLength: kMaxLugarEvento,
        decoration: InputDecoration(
            labelText: l.eventoLugar, counterText: '', isDense: true),
      ),
      const SizedBox(height: 8),
      DropdownButtonFormField<EstadoEvento>(
        isExpanded: true,
        initialValue: _estado,
        decoration: InputDecoration(labelText: l.eventoEstado, isDense: true),
        items: [
          for (final e in EstadoEvento.values)
            DropdownMenuItem(value: e, child: Text(e.nombre(l))),
        ],
        onChanged: (v) => setState(() => _estado = v ?? _estado),
      ),
      if (_grupos != null)
        FutureBuilder<List<({String id, String nombre})>>(
          future: _grupos,
          builder: (context, snap) {
            final grupos = snap.data ?? const [];
            if (grupos.isEmpty && _grupoId.isEmpty) {
              return const SizedBox.shrink();
            }
            final conActual = [
              ...grupos,
              if (_grupoId.isNotEmpty && !grupos.any((g) => g.id == _grupoId))
                (id: _grupoId, nombre: _grupoNombre),
            ];
            return Padding(
              padding: const EdgeInsets.only(top: 8),
              child: DropdownButtonFormField<String>(
                isExpanded: true,
                initialValue: _grupoId,
                decoration: InputDecoration(
                    labelText: l.eventoCronograma, isDense: true),
                items: [
                  DropdownMenuItem(value: '', child: Text(l.eventoSinVincular)),
                  for (final g in conActual)
                    DropdownMenuItem(
                        value: g.id,
                        child: Text(g.nombre, overflow: TextOverflow.ellipsis)),
                ],
                onChanged: (v) => setState(() {
                  _grupoId = v ?? '';
                  _grupoNombre = conActual
                      .firstWhere((g) => g.id == _grupoId,
                          orElse: () => (id: '', nombre: ''))
                      .nombre;
                }),
              ),
            );
          },
        ),
      const SizedBox(height: 8),
      TextField(
        controller: _notas,
        maxLength: kMaxNotasEvento,
        minLines: 1,
        maxLines: 3,
        decoration: InputDecoration(labelText: l.eventoNotas, isDense: true),
      ),
      const SizedBox(height: 12),
      Text(l.tiemposTitulo, style: Theme.of(context).textTheme.titleSmall),
      for (final b in _bloques)
        Card(
          key: ValueKey('bloque_${b.id}'),
          margin: const EdgeInsets.only(top: 6),
          child: Padding(
            padding: const EdgeInsets.all(8),
            child:
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                Icon(b.tipo.icono),
                const SizedBox(width: 8),
                Expanded(
                  child: TextFormField(
                    initialValue: b.nombre,
                    maxLength: kMaxNombreBloque,
                    decoration: InputDecoration(
                        labelText: b.tipo.nombre(l),
                        counterText: '',
                        isDense: true),
                    onChanged: (t) {
                      final i = _bloques.indexWhere((x) => x.id == b.id);
                      if (i >= 0) _bloques[i] = _bloques[i].copiar(nombre: t);
                    },
                  ),
                ),
              ]),
              Wrap(crossAxisAlignment: WrapCrossAlignment.center, children: [
                IconButton(
                  tooltip: l.bloqueMenosMinutos,
                  icon: const Icon(Icons.remove),
                  onPressed: () =>
                      _cambiarBloque(b.copiar(minutos: b.minutos - 5)),
                ),
                Text('${b.minutos} min'),
                IconButton(
                  tooltip: l.bloqueMasMinutos,
                  icon: const Icon(Icons.add),
                  onPressed: () =>
                      _cambiarBloque(b.copiar(minutos: b.minutos + 5)),
                ),
                IconButton(
                  tooltip: l.bloqueSubir,
                  icon: const Icon(Icons.arrow_upward),
                  onPressed: () => setState(
                      () => _bloques = moverBloque(_bloques, b.id, -1)),
                ),
                IconButton(
                  tooltip: l.bloqueBajar,
                  icon: const Icon(Icons.arrow_downward),
                  onPressed: () =>
                      setState(() => _bloques = moverBloque(_bloques, b.id, 1)),
                ),
                IconButton(
                  tooltip: l.bloqueEliminar,
                  icon: const Icon(Icons.delete_outline),
                  onPressed: () => setState(() =>
                      _bloques = _bloques.where((x) => x.id != b.id).toList()),
                ),
              ]),
            ]),
          ),
        ),
      Wrap(spacing: 8, runSpacing: 4, children: [
        OutlinedButton.icon(
          onPressed: () => _agregarBloque(TipoBloque.set),
          icon: const Icon(Icons.add),
          label: Text(l.bloqueAgregarSet),
        ),
        OutlinedButton.icon(
          onPressed: () => _agregarBloque(TipoBloque.descanso),
          icon: const Icon(Icons.add),
          label: Text(l.bloqueAgregarDescanso),
        ),
        OutlinedButton.icon(
          onPressed: () => _agregarBloque(TipoBloque.cambio),
          icon: const Icon(Icons.add),
          label: Text(l.bloqueAgregarCambio),
        ),
      ]),
      const SizedBox(height: 8),
      TextField(
        controller: _obsPost,
        maxLength: kMaxObsPosteriores,
        minLines: 1,
        maxLines: 3,
        decoration: InputDecoration(labelText: l.eventoObsPost, isDense: true),
      ),
      const SizedBox(height: 8),
      Wrap(spacing: 8, runSpacing: 4, children: [
        OutlinedButton.icon(
          onPressed: _ocupado ? null : () => _guardarFicha(base),
          icon: const Icon(Icons.save_outlined),
          label: Text(l.eventoGuardar),
        ),
        OutlinedButton.icon(
          onPressed: _ocupado ? null : () => _duplicar(base),
          icon: const Icon(Icons.copy),
          label: Text(l.eventoDuplicar),
        ),
        OutlinedButton.icon(
          onPressed: _ocupado ? null : _eliminar,
          icon: const Icon(Icons.delete_outline),
          label: Text(l.eventoEliminar),
        ),
      ]),
    ]);
  }

  Widget _datosDeSoloLectura(EventoShow e) {
    final l = context.l10n;
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text(e.nombre, style: Theme.of(context).textTheme.titleLarge),
      const SizedBox(height: 4),
      Text(_cuando(context, e)),
      Text(e.estado.nombre(l)),
      if (e.notas.isNotEmpty) ...[const SizedBox(height: 4), Text(e.notas)],
    ]);
  }

  Widget _resumen(EventoShow e, _DatosShow d) {
    final l = context.l10n;
    final esc = escenarioDelEvento(widget.vivo, e);
    final integrantes = integrantesDe(esc);
    final fijado = e.fijado;
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text(l.eventoResumen, style: Theme.of(context).textTheme.titleMedium),
      const SizedBox(height: 8),
      _bloque(l.eventoEscenarioTitulo, [
        Text(fijado == null
            ? l.eventoVersionVivo
            : l.eventoVersionFijada(_fechaLegible(context,
                fijado.fijadoEn == null ? '' : fechaIso(fijado.fijadoEn!)))),
        Text(l.eventoElementosCanales(
            esc.elementos.length, esc.entradas.length)),
        if (fijado != null)
          Text(l.eventoFijarAviso,
              style: Theme.of(context).textTheme.bodySmall),
        const SizedBox(height: 6),
        Wrap(spacing: 8, runSpacing: 4, children: [
          OutlinedButton.icon(
            onPressed: () => _verRider(e),
            icon: const Icon(Icons.picture_as_pdf_outlined),
            label: Text(l.riderBoton),
          ),
          if (_edita && d.eventos.any((x) => x.id == e.id)) ...[
            OutlinedButton.icon(
              onPressed: _ocupado
                  ? null
                  : () => _guardar(fijarVersion(e, widget.vivo)),
              icon: const Icon(Icons.lock_outline),
              label:
                  Text(fijado == null ? l.eventoFijar : l.eventoFijarDeNuevo),
            ),
            if (fijado != null)
              OutlinedButton.icon(
                onPressed:
                    _ocupado ? null : () => _guardar(e.copiar(fijado: null)),
                icon: const Icon(Icons.sync),
                label: Text(l.eventoVolverVivo),
              ),
          ],
        ]),
      ]),
      _bloque(l.eventoIntegrantes, [
        Text(integrantes.isEmpty
            ? l.eventoSinIntegrantes
            : integrantes.join(', ')),
      ]),
      _bloque(l.eventoSetlist, [
        Text(l.eventoSetlistN(d.setlist.length)),
        if (d.setlist.isNotEmpty)
          Text(
              d.setlist.length > 4
                  ? '${d.setlist.take(4).join(', ')}…'
                  : d.setlist.join(', '),
              style: Theme.of(context).textTheme.bodySmall),
      ]),
      _bloque(l.monitoreoBoton, [
        Text(l.eventoMonitoreoN(d.musicosConPreferencias)),
      ]),
      _bloque(l.tiemposTitulo, [
        if (e.bloques.isEmpty)
          Text(l.tiemposSinPlan)
        else ...[
          Text(l.tiemposTotal(formatoDuracion(duracionEstimada(e.bloques)))),
          const SizedBox(height: 4),
          for (var i = 0; i < e.bloques.length; i++)
            Text(
                '${e.hora.isEmpty ? '' : '${horaMasDuracion(e.hora, duracionEstimada(e.bloques.take(i).toList()))} · '}'
                '${e.bloques[i].nombreVisible(l)} · ${e.bloques[i].minutos} min'),
        ],
        if (e.reloj?.terminado == true) ...[
          const SizedBox(height: 4),
          Text(l.eventoDuro(
              formatoDuracion(Duration(milliseconds: e.reloj!.acumuladoMs)))),
        ],
        if (e.observacionesPost.isNotEmpty) ...[
          const SizedBox(height: 4),
          Text(e.observacionesPost,
              style: Theme.of(context).textTheme.bodySmall),
        ],
        const SizedBox(height: 6),
        OutlinedButton.icon(
          onPressed: d.eventos.any((x) => x.id == e.id)
              ? () => Navigator.of(context).push(MaterialPageRoute<void>(
                    builder: (_) => _RelojPantalla(
                      eventoId: e.id,
                      datos: widget.datos,
                      soloLectura: widget.soloLectura,
                      acciones: widget.acciones,
                    ),
                  ))
              : null,
          icon: const Icon(Icons.timer_outlined),
          label: Text(l.relojBoton),
        ),
      ]),
      if (e.grupoId.isNotEmpty)
        _bloque(l.eventoCronograma, [
          FutureBuilder<bool?>(
            future: e.fecha.isEmpty || widget.acciones.hayReunion == null
                ? Future.value(null)
                : widget.acciones.hayReunion!(e.grupoId, e.fecha),
            builder: (context, snap) {
              final nombre = e.grupoNombre.isEmpty ? e.grupoId : e.grupoNombre;
              if (snap.connectionState != ConnectionState.done) {
                return Text(nombre);
              }
              return Text(switch (snap.data) {
                true => l.eventoHayReunion(nombre),
                false => l.eventoNoHayReunion(nombre),
                null => l.eventoCronogramaSinDato(nombre),
              });
            },
          ),
        ]),
    ]);
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    return Scaffold(
      appBar: AppBar(title: Text(widget.inicial.nombre)),
      body: SafeArea(
        child: ValueListenableBuilder<_DatosShow>(
          valueListenable: widget.datos,
          builder: (context, d, _) {
            final e = _guardado(d);
            return ListView(padding: const EdgeInsets.all(12), children: [
              if (_edita) _formulario(e) else _datosDeSoloLectura(e),
              const SizedBox(height: 16),
              _resumen(e, d),
              Text(l.monitoreoAviso,
                  style: Theme.of(context).textTheme.bodySmall),
            ]);
          },
        ),
      ),
    );
  }
}

/// El cronómetro compartido del show: todos ven el mismo tiempo y el bloque
/// en curso; solo quien es dueño del escenario lo controla.
class _RelojPantalla extends StatefulWidget {
  final String eventoId;
  final ValueListenable<_DatosShow> datos;
  final bool soloLectura;
  final _AccionesEventos acciones;
  const _RelojPantalla({
    required this.eventoId,
    required this.datos,
    required this.soloLectura,
    required this.acciones,
  });

  @override
  State<_RelojPantalla> createState() => _RelojPantallaState();
}

class _RelojPantallaState extends State<_RelojPantalla> {
  Timer? _tic;
  int? _ultimoIndice;
  bool _ocupado = false;

  bool get _controla =>
      !widget.soloLectura && widget.acciones.alGuardar != null;

  EventoShow? _evento() {
    for (final e in widget.datos.value.eventos) {
      if (e.id == widget.eventoId) return e;
    }
    return null;
  }

  @override
  void initState() {
    super.initState();
    _ultimoIndice = _indiceAhora();
    _tic = Timer.periodic(const Duration(milliseconds: 500), (_) => _latido());
  }

  @override
  void dispose() {
    _tic?.cancel();
    super.dispose();
  }

  int? _indiceAhora() {
    final e = _evento();
    if (e == null || e.reloj?.estado != EstadoReloj.corriendo) return null;
    return posicionEnPlan(
            e.bloques, e.reloj!.transcurrido(widget.acciones.hora()))
        .indice;
  }

  /// Cada medio segundo: refresca la pantalla y avisa si se cambió de bloque.
  void _latido() {
    if (!mounted) return;
    final e = _evento();
    final indice = _indiceAhora();
    if (e != null &&
        indice != null &&
        _ultimoIndice != null &&
        indice != _ultimoIndice) {
      final b = e.bloques[indice];
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text(
              context.l10n.relojAvisoCambio(b.nombreVisible(context.l10n)))));
      HapticFeedback.heavyImpact();
    }
    _ultimoIndice = indice;
    setState(() {});
  }

  Future<void> _cambiar(
      EventoShow e, RelojShow Function(RelojShow, DateTime) paso) async {
    final l = context.l10n;
    final mensajero = ScaffoldMessenger.of(context);
    setState(() => _ocupado = true);
    try {
      await widget.acciones.alGuardar!(e.copiar(
          reloj: paso(e.reloj ?? const RelojShow(), widget.acciones.hora())));
    } catch (_) {
      mensajero.showSnackBar(SnackBar(content: Text(l.eventoErrorGuardar)));
    } finally {
      if (mounted) setState(() => _ocupado = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final tema = Theme.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(l.relojBoton)),
      body: SafeArea(
        child: ValueListenableBuilder<_DatosShow>(
          valueListenable: widget.datos,
          builder: (context, _, __) {
            final e = _evento();
            if (e == null) return const SizedBox.shrink();
            final ahora = widget.acciones.hora();
            final reloj = e.reloj ?? const RelojShow();
            final tiempo = reloj.transcurrido(ahora);
            final pos = posicionEnPlan(e.bloques, tiempo);
            final enMarcha =
                reloj.estado != EstadoReloj.detenido || reloj.terminado;
            final estado = switch (reloj.estado) {
              EstadoReloj.corriendo => l.relojEstadoCorriendo,
              EstadoReloj.pausado => l.relojEstadoPausado,
              EstadoReloj.detenido => reloj.terminado
                  ? l.relojTerminado(formatoDuracion(tiempo))
                  : l.relojEstadoDetenido,
            };
            return ListView(padding: const EdgeInsets.all(12), children: [
              Text(e.nombre,
                  textAlign: TextAlign.center,
                  style: tema.textTheme.titleMedium),
              const SizedBox(height: 8),
              Semantics(
                label: formatoDuracion(tiempo),
                child: ExcludeSemantics(
                  child: Text(formatoDuracion(tiempo),
                      textAlign: TextAlign.center,
                      style: tema.textTheme.displayMedium?.copyWith(
                          fontFeatures: const [FontFeature.tabularFigures()])),
                ),
              ),
              Text(estado,
                  textAlign: TextAlign.center,
                  style: tema.textTheme.bodyMedium),
              const SizedBox(height: 12),
              if (e.bloques.isEmpty)
                Text(l.relojSinPlan, style: tema.textTheme.bodySmall)
              else ...[
                Text(
                    l.tiemposTotal(
                        formatoDuracion(duracionEstimada(e.bloques))),
                    textAlign: TextAlign.center,
                    style: tema.textTheme.bodySmall),
                const SizedBox(height: 8),
                if (enMarcha && pos.actual != null)
                  Card(
                    color: tema.colorScheme.primaryContainer,
                    child: Padding(
                      padding: const EdgeInsets.all(10),
                      child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(l.relojAhora(pos.actual!.nombreVisible(l)),
                                style: tema.textTheme.titleMedium?.copyWith(
                                    color:
                                        tema.colorScheme.onPrimaryContainer)),
                            Text(
                                [
                                  l.relojRestan(formatoDuracion(pos.restante)),
                                  if (reloj.estado == EstadoReloj.corriendo)
                                    l.relojTermina(DateFormat.Hm()
                                        .format(ahora.add(pos.restante))),
                                ].join(' · '),
                                style: tema.textTheme.bodyMedium?.copyWith(
                                    color:
                                        tema.colorScheme.onPrimaryContainer)),
                          ]),
                    ),
                  ),
                if (enMarcha &&
                    pos.actual == null &&
                    pos.excedido > Duration.zero)
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(10),
                      child:
                          Text(l.relojExcedido(formatoDuracion(pos.excedido))),
                    ),
                  ),
                if (enMarcha && pos.actual != null)
                  Text(
                      pos.siguiente == null
                          ? l.relojUltimo
                          : l.relojSigue(pos.siguiente!.nombreVisible(l),
                              pos.siguiente!.minutos),
                      style: tema.textTheme.bodyMedium),
              ],
              const SizedBox(height: 12),
              if (_controla)
                Wrap(
                    spacing: 8,
                    runSpacing: 4,
                    alignment: WrapAlignment.center,
                    children: [
                      if (reloj.estado != EstadoReloj.corriendo)
                        OutlinedButton.icon(
                          onPressed: _ocupado
                              ? null
                              : () => _cambiar(e, (r, h) => r.iniciar(h)),
                          icon: const Icon(Icons.play_arrow),
                          label: Text(reloj.estado == EstadoReloj.pausado
                              ? l.relojReanudar
                              : l.relojIniciar),
                        ),
                      if (reloj.estado == EstadoReloj.corriendo)
                        OutlinedButton.icon(
                          onPressed: _ocupado
                              ? null
                              : () => _cambiar(e, (r, h) => r.pausar(h)),
                          icon: const Icon(Icons.pause),
                          label: Text(l.relojPausar),
                        ),
                      if (reloj.estado != EstadoReloj.detenido)
                        OutlinedButton.icon(
                          onPressed: _ocupado
                              ? null
                              : () => _cambiar(e, (r, h) => r.finalizar(h)),
                          icon: const Icon(Icons.stop),
                          label: Text(l.relojFinalizar),
                        ),
                      if (tiempo > Duration.zero)
                        OutlinedButton.icon(
                          onPressed: _ocupado
                              ? null
                              : () => _cambiar(e, (r, h) => r.reiniciar()),
                          icon: const Icon(Icons.restart_alt),
                          label: Text(l.relojReiniciar),
                        ),
                    ])
              else
                Text(l.relojSoloDueno,
                    textAlign: TextAlign.center,
                    style: tema.textTheme.bodySmall),
              const SizedBox(height: 12),
              Text(l.relojAvisoHora, style: tema.textTheme.bodySmall),
            ]);
          },
        ),
      ),
    );
  }
}

/// Preferencias de monitoreo: lo que esta sesión quiere escuchar y el resumen
/// de toda la sala para el sonidista.
class _MonitoreoPantalla extends StatefulWidget {
  final List<ElementoEscenario> elementos;
  final ValueListenable<Map<String, PrefMonitoreo>> prefs;
  final String? miUid;
  final Future<void> Function(PrefMonitoreo pref)? alGuardar;
  const _MonitoreoPantalla({
    required this.elementos,
    required this.prefs,
    required this.miUid,
    required this.alGuardar,
  });

  @override
  State<_MonitoreoPantalla> createState() => _MonitoreoPantallaState();
}

class _MonitoreoPantallaState extends State<_MonitoreoPantalla> {
  final _nombre = TextEditingController();
  final _nota = TextEditingController();
  String _monitorId = '';
  Map<String, NivelMonitor> _niveles = {};
  bool _tocado = false;
  bool _cargado = false;
  bool _guardando = false;

  bool get _puedeEditar => widget.miUid != null && widget.alGuardar != null;

  @override
  void initState() {
    super.initState();
    widget.prefs.addListener(_cuandoCambianPrefs);
    _adoptar();
  }

  // El aviso puede llegar mientras el editor se reconstruye: se adopta después.
  void _cuandoCambianPrefs() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _adoptar();
    });
  }

  /// Toma lo que ya hay guardado de esta sesión (puede llegar tarde), mientras
  /// no haya empezado a cambiar nada.
  void _adoptar() {
    if (_tocado || _cargado) return;
    final mia = widget.prefs.value[widget.miUid];
    if (mia == null) return;
    _cargado = true;
    void poner() {
      _nombre.text = mia.nombre;
      _nota.text = mia.nota;
      _niveles = Map.of(mia.niveles);
      _monitorId = widget.elementos.any(
              (e) => e.id == mia.monitorId && e.tipo == TipoElemento.monitor)
          ? mia.monitorId
          : '';
    }

    if (mounted) {
      setState(poner);
    } else {
      poner();
    }
  }

  @override
  void dispose() {
    widget.prefs.removeListener(_cuandoCambianPrefs);
    _nombre.dispose();
    _nota.dispose();
    super.dispose();
  }

  Future<void> _guardar() async {
    final l = context.l10n;
    final mensajero = ScaffoldMessenger.of(context);
    final uid = widget.miUid;
    if (uid == null || widget.alGuardar == null) return;
    setState(() => _guardando = true);
    try {
      await widget.alGuardar!(PrefMonitoreo(
        id: uid,
        nombre: _recortar(_nombre.text, kMaxNombreMonitoreo),
        monitorId: _monitorId,
        niveles: Map.of(_niveles),
        nota: _recortar(_nota.text, kMaxNotaMonitoreo),
      ));
      _tocado = false;
      mensajero.showSnackBar(SnackBar(content: Text(l.monitoreoGuardado)));
    } catch (_) {
      mensajero.showSnackBar(SnackBar(content: Text(l.monitoreoErrorGuardar)));
    } finally {
      if (mounted) setState(() => _guardando = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final fuentes = fuentesDeMonitoreo(widget.elementos, l);
    final monitores = monitoresDe(widget.elementos);
    final tema = Theme.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(l.monitoreoBoton)),
      body: SafeArea(
        child: ListView(padding: const EdgeInsets.all(12), children: [
          _Aviso(icono: Icons.info_outline, texto: l.monitoreoAviso),
          if (_puedeEditar) ...[
            Text(l.monitoreoMio, style: tema.textTheme.titleMedium),
            const SizedBox(height: 8),
            TextField(
              controller: _nombre,
              maxLength: kMaxNombreMonitoreo,
              decoration: InputDecoration(
                  labelText: l.monitoreoNombre, counterText: '', isDense: true),
              onChanged: (_) => _tocado = true,
            ),
            const SizedBox(height: 8),
            DropdownButtonFormField<String>(
              isExpanded: true,
              initialValue: _monitorId,
              // Sin isDense: con letra grande recortaba la parte baja del texto.
              decoration: InputDecoration(labelText: l.monitoreoCual),
              items: [
                DropdownMenuItem(value: '', child: Text(l.monitoreoSinAsignar)),
                for (final m in monitores)
                  DropdownMenuItem(
                      value: m.id,
                      child: Text(nombreDeMonitor(m, widget.elementos, l),
                          overflow: TextOverflow.ellipsis)),
              ],
              onChanged: (v) => setState(() {
                _tocado = true;
                _monitorId = v ?? '';
              }),
            ),
            const SizedBox(height: 12),
            Text(l.monitoreoQueQuiero, style: tema.textTheme.titleSmall),
            for (final f in fuentes)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 2),
                child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(f.nombre),
                      DropdownButton<int>(
                        isExpanded: true,
                        value: _niveles[f.clave]?.index ?? -1,
                        underline: const SizedBox.shrink(),
                        items: [
                          DropdownMenuItem(
                              value: -1, child: Text(l.monitoreoNivelSin)),
                          for (final n in NivelMonitor.values)
                            DropdownMenuItem(
                                value: n.index, child: Text(n.nombre(l))),
                        ],
                        onChanged: (v) => setState(() {
                          _tocado = true;
                          if (v == null || v < 0) {
                            _niveles.remove(f.clave);
                          } else {
                            _niveles[f.clave] = NivelMonitor.values[v];
                          }
                        }),
                      ),
                    ]),
              ),
            const SizedBox(height: 8),
            TextField(
              controller: _nota,
              maxLength: kMaxNotaMonitoreo,
              minLines: 1,
              maxLines: 3,
              decoration:
                  InputDecoration(labelText: l.monitoreoNota, isDense: true),
              onChanged: (_) => _tocado = true,
            ),
            const SizedBox(height: 8),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                onPressed: _guardando ? null : _guardar,
                icon: const Icon(Icons.save_outlined),
                label: Text(l.monitoreoGuardar),
              ),
            ),
            const SizedBox(height: 16),
          ],
          Text(l.monitoreoResumen, style: tema.textTheme.titleMedium),
          const SizedBox(height: 8),
          ValueListenableBuilder<Map<String, PrefMonitoreo>>(
            valueListenable: widget.prefs,
            builder: (context, prefs, _) {
              final grupos =
                  resumenMonitoreo(prefs.values, widget.elementos, l);
              if (grupos.isEmpty) {
                return Text(l.monitoreoResumenVacio,
                    style: tema.textTheme.bodySmall);
              }
              return Column(children: [
                for (final g in grupos)
                  Card(
                    margin: const EdgeInsets.only(bottom: 8),
                    child: Padding(
                      padding: const EdgeInsets.all(10),
                      child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(g.titulo, style: tema.textTheme.titleSmall),
                            for (final p in g.prefs) ...[
                              const SizedBox(height: 6),
                              Text(
                                  '${p.nombre.isEmpty ? l.monitoreoSinNombre : p.nombre}: '
                                  '${lineaDePreferencia(p, fuentes, l)}'),
                              if (p.nota.isNotEmpty)
                                Text(p.nota, style: tema.textTheme.bodySmall),
                            ],
                          ]),
                    ),
                  ),
              ]);
            },
          ),
          const SizedBox(height: 4),
          Text(l.monitoreoTiempoReal, style: tema.textTheme.bodySmall),
        ]),
      ),
    );
  }
}

/// La pantalla del Rider: vista previa del PDF, las observaciones (solo las
/// edita el dueño) y el botón para compartirlo.
class _RiderPantalla extends StatefulWidget {
  final Escenario base;
  final bool soloLectura;
  final Widget Function(Uint8List pdf)? vistaPrevia;
  final Future<void> Function(Uint8List pdf, String nombre)? compartir;
  final ValueChanged<String> alCambiarObservaciones;
  const _RiderPantalla({
    required this.base,
    required this.soloLectura,
    required this.alCambiarObservaciones,
    this.vistaPrevia,
    this.compartir,
  });

  @override
  State<_RiderPantalla> createState() => _RiderPantallaState();
}

class _RiderPantallaState extends State<_RiderPantalla> {
  late String _observaciones = widget.base.observaciones;
  Uint8List? _pdf;
  bool _error = false;
  int _version = 0;
  Timer? _espera;
  bool _iniciado = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_iniciado) {
      _iniciado = true;
      _armar();
    }
  }

  @override
  void dispose() {
    _espera?.cancel();
    super.dispose();
  }

  Future<void> _armar() async {
    final l = context.l10n;
    final fecha = DateFormat.yMMMd(Localizations.localeOf(context).toString())
        .format(DateTime.now());
    final mia = ++_version;
    setState(() {
      _error = false;
      _pdf = null;
    });
    try {
      final bytes = await generarRider(
          widget.base.conCambios(observaciones: _observaciones), l,
          fecha: fecha);
      if (!mounted || mia != _version) return;
      setState(() => _pdf = bytes);
    } catch (e) {
      debugPrint('No se pudo armar el Rider: $e');
      if (!mounted || mia != _version) return;
      setState(() => _error = true);
    }
  }

  void _cambioObservaciones(String t) {
    _observaciones = t;
    widget.alCambiarObservaciones(t);
    _espera?.cancel();
    _espera = Timer(const Duration(milliseconds: 700), _armar);
  }

  Future<void> _compartir() async {
    final pdf = _pdf;
    if (pdf == null) return;
    final l = context.l10n;
    final mensajero = ScaffoldMessenger.of(context);
    final nombre = nombreArchivoRider(widget.base.nombre);
    try {
      if (widget.compartir != null) {
        await widget.compartir!(pdf, nombre);
      } else {
        // Sin fileNameOverrides, en Android el archivo sale con un nombre al
        // azar: un XFile hecho de bytes no conserva el suyo.
        await Share.shareXFiles(
            [XFile.fromData(pdf, mimeType: 'application/pdf', name: nombre)],
            fileNameOverrides: [nombre]);
      }
    } catch (_) {
      mensajero.showSnackBar(SnackBar(content: Text(l.riderErrorCompartir)));
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final pdf = _pdf;
    return Scaffold(
      appBar: AppBar(title: Text(l.riderBoton)),
      body: SafeArea(
        child: Column(children: [
          if (!widget.soloLectura)
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 12, 12, 0),
              child: TextFormField(
                initialValue: _observaciones,
                maxLength: kMaxObservaciones,
                maxLines: 3,
                minLines: 1,
                decoration: InputDecoration(
                    labelText: l.riderObsCampo,
                    helperText: l.riderObsAyuda,
                    helperMaxLines: 2,
                    isDense: true),
                onChanged: _cambioObservaciones,
              ),
            ),
          Expanded(
            child: _error
                ? _Mensaje(
                    texto: l.riderError, boton: l.reintentar, alBoton: _armar)
                : pdf == null
                    ? Center(
                        child:
                            Column(mainAxisSize: MainAxisSize.min, children: [
                        const CircularProgressIndicator(),
                        const SizedBox(height: 12),
                        Text(l.riderGenerando),
                      ]))
                    : (widget.vistaPrevia?.call(pdf) ??
                        SfPdfViewer.memory(pdf, key: ValueKey(_version))),
          ),
          Padding(
            padding: const EdgeInsets.all(12),
            child: SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                onPressed: pdf == null ? null : _compartir,
                icon: const Icon(Icons.share),
                label: Text(l.riderCompartir),
              ),
            ),
          ),
        ]),
      ),
    );
  }
}

/// Una línea con ícono y texto (avisos y notas de un canal).
class _Etiqueta extends StatelessWidget {
  final IconData icono;
  final String texto;
  final bool aviso;
  const _Etiqueta(
      {required this.icono, required this.texto, this.aviso = false});

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(top: 2),
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Icon(icono, size: 16, color: aviso ? const Color(0xFFFFB300) : null),
          const SizedBox(width: 4),
          Expanded(
              child: Text(texto, style: Theme.of(context).textTheme.bodySmall)),
        ]),
      );
}

/// La Input List: resumen, acciones (solo el dueño) y una fila por canal.
class _ListaEntradas extends StatelessWidget {
  final List<EntradaEscenario> entradas;
  final List<ElementoEscenario> elementos;
  final Map<String, String> notas;
  final String? seleccionada;
  final bool soloLectura;
  final ValueChanged<String> alSeleccionar;
  final VoidCallback alGenerar;
  final VoidCallback alAgregar;

  const _ListaEntradas({
    required this.entradas,
    required this.elementos,
    required this.notas,
    required this.seleccionada,
    required this.soloLectura,
    required this.alSeleccionar,
    required this.alGenerar,
    required this.alAgregar,
  });

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final r = resumenDeInput(entradas, elementos);
    final repetidos = idsConCanalRepetido(entradas);
    final idsElementos = {for (final e in elementos) e.id};
    Chip chip(String texto, {bool aviso = false}) => Chip(
          visualDensity: VisualDensity.compact,
          avatar: aviso
              ? const Icon(Icons.warning_amber_rounded,
                  size: 18, color: Color(0xFFFFB300))
              : null,
          label: Text(texto),
        );
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Wrap(spacing: 8, runSpacing: 4, children: [
        chip(l.inputNCanales(r.total)),
        if (r.total > 0 && r.todoBien)
          Chip(
              visualDensity: VisualDensity.compact,
              avatar: const Icon(Icons.check_circle_outline, size: 18),
              label: Text(l.inputTodoBien)),
        if (r.repetidos > 0) chip(l.inputNRepetidos(r.repetidos), aviso: true),
        if (r.incompletos > 0)
          chip(l.inputNIncompletos(r.incompletos), aviso: true),
        if (r.sinElemento > 0)
          chip(l.inputNSinElemento(r.sinElemento), aviso: true),
      ]),
      if (!soloLectura)
        Padding(
          padding: const EdgeInsets.only(top: 8),
          child: Wrap(spacing: 8, runSpacing: 4, children: [
            OutlinedButton.icon(
              onPressed: alGenerar,
              icon: const Icon(Icons.auto_fix_high),
              label: Text(l.inputGenerar),
            ),
            OutlinedButton.icon(
              onPressed: alAgregar,
              icon: const Icon(Icons.add),
              label: Text(l.inputAgregar),
            ),
          ]),
        ),
      const SizedBox(height: 8),
      if (entradas.isEmpty)
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 16),
          child: Text(soloLectura ? l.inputVaciaConsulta : l.inputVacia,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodySmall),
        )
      else
        Card(
          margin: EdgeInsets.zero,
          child: Column(children: [
            for (final e in entradas)
              ListTile(
                selected: e.id == seleccionada,
                leading: CircleAvatar(
                  radius: 16,
                  child: Text(e.canal == null ? '–' : '${e.canal}'),
                ),
                title: Text(e.fuente.isEmpty ? '—' : e.fuente),
                subtitle: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      () {
                        final detalle = [
                          if (e.integrante.isNotEmpty) e.integrante,
                          if (e.microfono.isNotEmpty) e.microfono,
                          if (e.di) 'DI',
                          if (e.soporte != SoporteMicro.ninguno)
                            e.soporte.nombre(l),
                        ];
                        return detalle.isEmpty
                            ? const SizedBox.shrink()
                            : Text(detalle.join(' · '));
                      }(),
                      if (repetidos.contains(e.id))
                        _Etiqueta(
                            icono: Icons.warning_amber_rounded,
                            texto: l.inputRepetido,
                            aviso: true),
                      if (entradaIncompleta(e))
                        _Etiqueta(
                            icono: Icons.warning_amber_rounded,
                            texto: l.inputIncompleto,
                            aviso: true),
                      if (entradaSinElemento(e, idsElementos))
                        _Etiqueta(
                            icono: Icons.link_off,
                            texto: l.inputSinElemento,
                            aviso: true),
                      if ((notas[e.id] ?? '').isNotEmpty)
                        _Etiqueta(
                            icono: Icons.sticky_note_2_outlined,
                            texto: notas[e.id]!),
                    ]),
                onTap: () => alSeleccionar(e.id),
              ),
          ]),
        ),
    ]);
  }
}

Widget _campoDeTexto(
    String etiqueta, String valor, int max, ValueChanged<String> alCambiarTexto,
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

/// Los datos de un canal. El dueño los edita; el resto los consulta. La nota
/// del sonido la puede dejar cualquier persona de la sala.
class _FichaEntrada extends StatelessWidget {
  final EntradaEscenario entrada;
  final bool soloLectura;
  final String nota;
  final Future<void> Function(String texto)? alGuardarNota;
  final ValueChanged<EntradaEscenario> alCambiar;
  final VoidCallback alSubir;
  final VoidCallback alBajar;
  final VoidCallback alEliminar;
  final VoidCallback alCerrar;

  const _FichaEntrada({
    super.key,
    required this.entrada,
    required this.soloLectura,
    required this.nota,
    required this.alGuardarNota,
    required this.alCambiar,
    required this.alSubir,
    required this.alBajar,
    required this.alEliminar,
    required this.alCerrar,
  });

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final tema = Theme.of(context);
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
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            Expanded(
                child: Text(
                    entrada.fuente.isEmpty ? l.inputNuevoCanal : entrada.fuente,
                    style: tema.textTheme.titleMedium)),
            IconButton(
                tooltip: l.cerrar,
                onPressed: alCerrar,
                icon: const Icon(Icons.close)),
          ]),
          const SizedBox(height: 8),
          if (!soloLectura) ...[
            _campoDeTexto(l.inputCampoFuente, entrada.fuente, kMaxFuente,
                (t) => alCambiar(entrada.copiar(fuente: t))),
            _campoDeTexto(
              l.escenarioElementoCanal,
              entrada.canal == null ? '' : '${entrada.canal}',
              2,
              (t) => alCambiar(entrada.copiar(canal: int.tryParse(t))),
              teclado: TextInputType.number,
              formato: [FilteringTextInputFormatter.digitsOnly],
            ),
            _campoDeTexto(
                l.escenarioElementoIntegrante,
                entrada.integrante,
                kMaxIntegrante,
                (t) => alCambiar(entrada.copiar(integrante: t))),
            _campoDeTexto(l.inputCampoMicrofono, entrada.microfono,
                kMaxMicrofono, (t) => alCambiar(entrada.copiar(microfono: t))),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: Text(l.inputCampoDI),
              value: entrada.di,
              onChanged: (v) => alCambiar(entrada.copiar(di: v)),
            ),
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: DropdownButtonFormField<SoporteMicro>(
                initialValue: entrada.soporte,
                isExpanded: true,
                decoration: InputDecoration(
                    labelText: l.inputCampoSoporte,
                    isDense: true,
                    border: const OutlineInputBorder()),
                items: [
                  for (final s in SoporteMicro.values)
                    DropdownMenuItem(value: s, child: Text(s.nombre(l))),
                ],
                onChanged: (s) {
                  if (s != null) alCambiar(entrada.copiar(soporte: s));
                },
              ),
            ),
            _campoDeTexto(l.escenarioElementoNotas, entrada.notas,
                kMaxNotasEntrada, (t) => alCambiar(entrada.copiar(notas: t)),
                lineas: 2),
            Wrap(spacing: 4, runSpacing: 4, children: [
              TextButton.icon(
                  onPressed: alSubir,
                  icon: const Icon(Icons.arrow_upward),
                  label: Text(l.inputSubir)),
              TextButton.icon(
                  onPressed: alBajar,
                  icon: const Icon(Icons.arrow_downward),
                  label: Text(l.inputBajar)),
              TextButton.icon(
                  onPressed: alEliminar,
                  icon: const Icon(Icons.delete_outline),
                  label: Text(l.inputEliminar)),
            ]),
          ] else ...[
            fila(l.escenarioElementoCanal,
                entrada.canal == null ? null : '${entrada.canal}'),
            fila(l.escenarioElementoIntegrante, entrada.integrante),
            fila(l.inputCampoMicrofono, entrada.microfono),
            fila(l.inputCampoDI, entrada.di ? 'DI' : null),
            fila(
                l.inputCampoSoporte,
                entrada.soporte == SoporteMicro.ninguno
                    ? null
                    : entrada.soporte.nombre(l)),
            fila(l.escenarioElementoNotas, entrada.notas),
          ],
          if (alGuardarNota != null) ...[
            const Divider(),
            _NotaDelSonido(texto: nota, alGuardar: alGuardarNota!),
          ],
        ]),
      ),
    );
  }
}

/// La nota que cualquier persona de la sala deja para el dueño sobre un canal.
class _NotaDelSonido extends StatefulWidget {
  final String texto;
  final Future<void> Function(String texto) alGuardar;
  const _NotaDelSonido({required this.texto, required this.alGuardar});

  @override
  State<_NotaDelSonido> createState() => _NotaDelSonidoState();
}

class _NotaDelSonidoState extends State<_NotaDelSonido> {
  late final TextEditingController _ctl =
      TextEditingController(text: widget.texto);
  bool _guardando = false;

  @override
  void didUpdateWidget(_NotaDelSonido viejo) {
    super.didUpdateWidget(viejo);
    // Una nota que llega de otra persona se ve, salvo que se esté escribiendo.
    if (widget.texto != viejo.texto && _ctl.text == viejo.texto) {
      _ctl.text = widget.texto;
    }
  }

  @override
  void dispose() {
    _ctl.dispose();
    super.dispose();
  }

  Future<void> _guardar() async {
    final l = context.l10n;
    final mensajero = ScaffoldMessenger.of(context);
    setState(() => _guardando = true);
    try {
      await widget.alGuardar(_ctl.text.trim());
    } catch (_) {
      mensajero.showSnackBar(SnackBar(content: Text(l.errorGenerico)));
    } finally {
      if (mounted) setState(() => _guardando = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      TextField(
        controller: _ctl,
        maxLength: kMaxNotaDeCanal,
        maxLines: 2,
        decoration: InputDecoration(
          labelText: l.inputNotaSonido,
          helperText: l.inputNotaSonidoAyuda,
          helperMaxLines: 3,
          counterText: '',
          isDense: true,
          border: const OutlineInputBorder(),
        ),
      ),
      Align(
        alignment: Alignment.centerRight,
        child: TextButton(
          onPressed: _guardando ? null : _guardar,
          child: Text(l.guardar),
        ),
      ),
    ]);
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
