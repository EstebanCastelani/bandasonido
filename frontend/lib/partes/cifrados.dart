// Transposición, importación, revisión de acordes y extracción desde PDF. Parte de main.dart (ver su lista de `part`).
part of '../main.dart';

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
