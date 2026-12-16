// Visor y editor de cifrados y visor de PDF. Parte de main.dart (ver su lista de `part`).
part of '../main.dart';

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
