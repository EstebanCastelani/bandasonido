// Mis frases, mi repertorio y mis secuencias. Parte de main.dart (ver su lista de `part`).
part of '../main.dart';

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
