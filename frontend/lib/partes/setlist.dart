// Setlist y secuencias de la sala (pantallas). Parte de main.dart (ver su lista de `part`).
part of '../main.dart';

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
