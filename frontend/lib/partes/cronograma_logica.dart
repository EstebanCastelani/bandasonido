// Cronograma: modelos, lógica pura y salas de las fechas. Parte de main.dart (ver su lista de `part`).
part of '../main.dart';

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

/// El último cambio avisado de una fecha: para resaltárselo una vez a quienes
/// figuran en ella.
class CambioFecha {
  /// Momento del aviso (milisegundos): identifica el cambio.
  final int id;

  /// Quién lo hizo (no se le resalta).
  final String porUid;

  /// Integrantes que se sumaron a la fecha.
  final List<String> sumados;
  const CambioFecha(
      {required this.id, required this.porUid, this.sumados = const []});

  static CambioFecha? deMapa(Object? o) {
    final m = _mapaDe(o);
    final id = m['id'];
    if (id is! num) return null;
    return CambioFecha(
        id: id.toInt(),
        porUid: m['por'] as String? ?? '',
        sumados: [
          for (final s in (m['sumados'] as List? ?? const [])) s.toString()
        ]);
  }

  Map<String, dynamic> aMapa() => {'id': id, 'por': porUid, 'sumados': sumados};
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

  /// Si hubo un cambio que se avisó.
  final CambioFecha? cambio;
  const ReunionCronograma({
    required this.id,
    required this.fecha,
    this.tipoId = '',
    this.nota = '',
    this.filas = const [],
    this.soloParticipantes = false,
    this.soloDelMes = false,
    this.cambio,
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
        cambio: CambioFecha.deMapa(d['cambio']),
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
