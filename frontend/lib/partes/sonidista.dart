// Panel del sonidista. Parte de main.dart (ver su lista de `part`).
part of '../main.dart';

// --- PANEL DE CONTROL DEL SONIDISTA ---

/// Envuelve un pedido urgente sin atender con un fondo rojo que
/// parpadea, para que se note aunque el sonidista no esté mirando
/// la pantalla en el momento exacto en que llegó.
class _UrgentBlink extends StatefulWidget {
  final Widget child;

  const _UrgentBlink({required this.child});

  @override
  State<_UrgentBlink> createState() => _UrgentBlinkState();
}

class _UrgentBlinkState extends State<_UrgentBlink>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();

    _controller = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 700))
      ..repeat(reverse: true);
  }

  @override
  void dispose() {
    _controller.dispose();

    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      child: widget.child,
      builder: (context, child) => Container(
        color:
            Colors.redAccent.withValues(alpha: 0.08 + _controller.value * 0.22),
        child: child,
      ),
    );
  }
}

class SonidistaPage extends StatefulWidget {
  final String codigoSala;

  /// true si se entró desde "Mis salas": al salir se vuelve a esa lista.
  final bool volverAMisSalas;

  const SonidistaPage(
      {super.key, required this.codigoSala, this.volverAMisSalas = false});

  @override
  State<SonidistaPage> createState() => _SonidistaPageState();
}

class _SonidistaPageState extends State<SonidistaPage>
    with TickerProviderStateMixin, WidgetsBindingObserver {
  bool _pantallaEncendida = true;

  bool _agruparPorRol = false;

  AlertasConfig _alertas = const AlertasConfig();

  /// Últimos pedidos recibidos, para marcarlos como vistos cuando la pestaña
  /// de Pedidos está a la vista.
  List<QueryDocumentSnapshot> _ultimosPedidos = [];

  StreamSubscription<QuerySnapshot>? _pedidosSub;

  StreamSubscription<QuerySnapshot<Map<String, dynamic>>>? _precargaSub;

  // Aviso fijo de "sin conexión" (B-04): igual que en la pantalla de los músicos.
  StreamSubscription<DocumentSnapshot<Map<String, dynamic>>>? _conexionSub;
  ScaffoldMessengerState? _mensajero;
  bool _vioServidor = false;
  bool _avisoSinConexion = false;

  bool _primerSnapshotPedidos = true;

  /// Se vuelve a crear cuando el usuario cambia las pestañas visibles (por
  /// eso TickerProviderStateMixin y no SingleTicker...).
  late TabController _tabController;

  static const _todasLasPestanas = [
    PestanaSala.pedidos,
    PestanaSala.historial,
    PestanaSala.setlist,
    PestanaSala.secuencias,
    PestanaSala.escenario,
  ];

  List<PestanaSala> _pestanas =
      PestanasSalaService.porDefecto(_todasLasPestanas);

  /// Último visor de PDF/cifrado abierto desde el setlist, para poder

  /// volver a él con un swipe hacia abajo desde la pestaña de Pedidos.

  Widget? _ultimoVisor;

  Offset? _inicioArrastrePedidos;

  @override
  void initState() {
    super.initState();

    WakelockPlus.enable();
    AnchoContenido.ampliar();

    WidgetsBinding.instance.addObserver(this);

    AlertasService.cargar().then((c) {
      if (mounted) setState(() => _alertas = c);
    });

    MiembrosSalaService.registrarPresencia(widget.codigoSala).catchError(
        (e) => debugPrint('No se pudo registrar presencia en la sala: $e'));

    _reservarNombreDelSonidista();
    _escucharPedidosNuevos();
    _vigilarConexion();
    _precargaSub = SecuenciasService.precargarDeSala(widget.codigoSala);

    _tabController = TabController(length: _pestanas.length, vsync: this)
      ..addListener(_alCambiarPestana);

    PestanasSalaService.cargar('sonidista', _todasLasPestanas).then((elegidas) {
      if (!mounted) return;
      _aplicarPestanas(elegidas);
      setState(() => _pestanasCargadas = true);
    });
  }

  /// Si ya se leyó qué pestañas eligió la persona.
  bool _pestanasCargadas = false;

  /// Activa la pestaña Escenario (desde el aviso de la sala) y va a ella.
  Future<void> _verEscenario() async {
    final nuevas = [
      for (final p in _todasLasPestanas)
        if (_pestanas.contains(p) || p == PestanaSala.escenario) p
    ];
    await PestanasSalaService.guardar('sonidista', nuevas);
    if (!mounted) return;
    _aplicarPestanas(nuevas);
    _tabController.animateTo(nuevas.indexOf(PestanaSala.escenario));
  }

  @override
  void dispose() {
    WakelockPlus.disable();
    AnchoContenido.restaurar();

    WidgetsBinding.instance.removeObserver(this);

    _pedidosSub?.cancel();
    _precargaSub?.cancel();
    _conexionSub?.cancel();
    _mensajero?.hideCurrentMaterialBanner();
    ReproductorSecuencias.liberarListos();

    _tabController.dispose();

    super.dispose();
  }

  /// Avisa con un cartel fijo cuando se pierde la conexión con Firestore: así
  /// el sonidista no cree que no hay pedidos cuando en realidad no le llegan.
  void _vigilarConexion() {
    _conexionSub = FirebaseFirestore.instance
        .collection('salas')
        .doc(widget.codigoSala)
        .collection('miembros')
        .doc(AuthService.currentUser?.uid ?? 'sin-sesion')
        .snapshots(includeMetadataChanges: true)
        .listen((s) {
      final desdeCache = s.metadata.isFromCache;
      if (!desdeCache) _vioServidor = true;
      final sin = mostrarAvisoSinConexion(
          vioServidor: _vioServidor, desdeCache: desdeCache);
      if (sin == _avisoSinConexion || !mounted) return;
      _avisoSinConexion = sin;
      final mensajero = _mensajero = ScaffoldMessenger.of(context);
      if (sin) {
        mensajero.showMaterialBanner(MaterialBanner(
          content: Text(context.l10n.sinConexionAvisoConsola),
          leading: const Icon(Icons.wifi_off),
          actions: [
            TextButton(
                onPressed: mensajero.hideCurrentMaterialBanner,
                child: Text(context.l10n.entendido))
          ],
        ));
      } else {
        mensajero.hideCurrentMaterialBanner();
      }
    }, onError: (_) {});
  }

  /// Cambia las pestañas visibles quedándose, si sigue visible, en la que
  /// se estaba mirando. El aviso sonoro de pedidos nuevos sigue andando
  /// aunque la pestaña de Pedidos esté oculta.
  void _aplicarPestanas(List<PestanaSala> nuevas) {
    if (listEquals(nuevas, _pestanas)) return;
    final actual = _pestanas[_tabController.index];
    final indice = nuevas.indexOf(actual);
    _tabController.dispose();
    setState(() {
      _pestanas = nuevas;
      _tabController = TabController(
          length: nuevas.length,
          vsync: this,
          initialIndex: indice < 0 ? 0 : indice)
        ..addListener(_alCambiarPestana);
    });
  }

  Future<void> _elegirPestanas() async {
    final elegidas = await elegirPestanasSala(context,
        todas: _todasLasPestanas, visibles: _pestanas);
    if (elegidas == null || !mounted) return;
    await PestanasSalaService.guardar('sonidista', elegidas);
    _aplicarPestanas(elegidas);
  }

  /// Swipe hacia arriba en el visor de PDF/cifrado: vuelve a la sala y, si
  /// la pestaña de Pedidos está visible, la muestra.
  void _irAPedidos(Widget visorActual) {
    setState(() => _ultimoVisor = visorActual);

    Navigator.pop(context);

    final pedidos = _pestanas.indexOf(PestanaSala.pedidos);

    if (pedidos >= 0) _tabController.animateTo(pedidos);
  }

  void _manejarSwipeAbajoEnPedidos(PointerUpEvent evento) {
    if (_inicioArrastrePedidos == null || _ultimoVisor == null) return;

    final delta = evento.position - _inicioArrastrePedidos!;

    _inicioArrastrePedidos = null;

    if (delta.dy > 80 && delta.dy.abs() > delta.dx.abs()) {
      Navigator.push(context, MaterialPageRoute(builder: (_) => _ultimoVisor!));
    }
  }

  /// Escucha la misma colección que el StreamBuilder de abajo, pero solo

  /// para detectar altas (DocumentChangeType.added) y disparar la alerta.

  /// El primer snapshot (carga inicial de la sala) no cuenta como "nuevo".

  void _escucharPedidosNuevos() {
    _pedidosSub = FirebaseFirestore.instance
        .collection('salas')
        .doc(widget.codigoSala)
        .collection('pedidos')
        .orderBy('createdAt', descending: true)
        .limit(kMaximoPedidosVisibles)
        .snapshots()
        .listen((snapshot) {
      _ultimosPedidos = snapshot.docs;

      _marcarVistos();

      if (_primerSnapshotPedidos) {
        _primerSnapshotPedidos = false;

        return;
      }

      final nuevos = snapshot.docChanges
          .where((c) => c.type == DocumentChangeType.added)
          .toList();

      if (nuevos.isNotEmpty) {
        final urgente = nuevos.any((c) => c.doc.data()?['urgente'] == true);

        _notificarPedidoNuevo(urgente: urgente);
      }
    });
  }

  void _notificarPedidoNuevo({required bool urgente}) {
    AlertasService.avisar(_alertas, urgente: urgente);

    if (urgente && _alertas.destello) AlertasService.destellar();
  }

  void _alCambiarPestana() {
    if (!_tabController.indexIsChanging) _marcarVistos();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState estado) {
    if (estado == AppLifecycleState.resumed) _marcarVistos();
  }

  /// Marca como "vistos" los pedidos que la consola ya muestra en pantalla
  /// (pestaña de Pedidos a la vista y app en primer plano), para que el
  /// músico sepa que el sonidista los vio.
  Future<void> _marcarVistos() async {
    if (!mounted) return;

    final ciclo = WidgetsBinding.instance.lifecycleState;

    if (ciclo != null && ciclo != AppLifecycleState.resumed) return;

    final pedidos = _pestanas.indexOf(PestanaSala.pedidos);

    if (pedidos < 0 || _tabController.index != pedidos) return;

    final sinVer = _ultimosPedidos.where((d) {
      final m = d.data() as Map<String, dynamic>;

      return m['visto'] != true && m['atendido'] != true;
    }).toList();

    if (sinVer.isEmpty) return;

    try {
      final lote = FirebaseFirestore.instance.batch();

      for (final d in sinVer.take(400)) {
        lote.update(d.reference, {'visto': true});
      }

      await lote.commit();
    } catch (e) {
      debugPrint('No se pudieron marcar los pedidos como vistos: $e');
    }
  }

  Future<void> _abrirAlertas() async {
    await Navigator.push(
        context, MaterialPageRoute(builder: (_) => const AlertasScreen()));

    final c = await AlertasService.cargar();

    if (mounted) setState(() => _alertas = c);
  }

  void _togglePantallaEncendida() {
    setState(() => _pantallaEncendida = !_pantallaEncendida);

    if (_pantallaEncendida) {
      WakelockPlus.enable();
    } else {
      WakelockPlus.disable();
    }
  }

  /// El nombre del sonidista en esta sala (el de la sesión guardada), para que
  /// nadie más entre con el mismo.
  String? _nombreSonidista;

  Future<void> _reservarNombreDelSonidista() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final nombre = prefs.getString('nombre')?.trim() ?? '';
      if (nombre.isEmpty) return;
      _nombreSonidista = nombre;
      await MensajesSalaService.reservarNombre(
          widget.codigoSala, nombre, 'Sonidista');
    } catch (e) {
      debugPrint('No se pudo reservar el nombre del sonidista: $e');
    }
  }

  Future<void> _cerrarSesion(BuildContext context) async {
    final nombre = _nombreSonidista;
    if (nombre != null) {
      await MensajesSalaService.liberarNombre(widget.codigoSala, nombre);
    }
    await borrarSesionDeSala();

    if (!context.mounted) return;

    irAlSalirDeSala(context, volverAMisSalas: widget.volverAMisSalas);
  }

  static const List<Color> _paletaRemitentes = [
    Colors.blue,
    Colors.teal,
    Colors.deepOrange,
    Colors.purple,
    Colors.brown,
    Colors.indigo,
    Colors.pink,
    Colors.green,
  ];

  /// Color determinístico por remitente (nombre + rol), así cada persona

  /// se ve siempre con el mismo color mientras dura la sala.

  Color _colorPorRemitente(String nombre, String rol) {
    final clave = '$nombre|$rol';

    final hash = clave.codeUnits.fold<int>(0, (acc, c) => acc + c);

    return _paletaRemitentes[hash % _paletaRemitentes.length];
  }

  Widget _buildPedidoTile(QueryDocumentSnapshot d) {
    final data = d.data() as Map<String, dynamic>;

    final isAtendido = data['atendido'] ?? false;

    final pedidoTexto = data['pedido'] ?? '';

    final respuestaActual = data['respuesta'] ?? '';

    final esUrgente = data['urgente'] ?? false;

    final nombre = (data['nombre'] ?? '').toString();

    final rol = (data['rol'] ?? '').toString();

    final tile = ListTile(
      tileColor: isAtendido
          ? Colors.transparent
          : (esUrgente
              ? Colors.redAccent.withValues(alpha: 0.12)
              : context.acento.withValues(alpha: 0.05)),
      leading: esUrgente && !isAtendido
          ? const Icon(Icons.warning_amber_rounded, color: Colors.redAccent)
          : CircleAvatar(
              radius: 15,
              backgroundColor: _colorPorRemitente(nombre, rol),
              child: Text(
                nombre.isNotEmpty ? nombre[0].toUpperCase() : '?',
                style: const TextStyle(
                    color: Colors.white,
                    fontSize: 13,
                    fontWeight: FontWeight.bold),
              ),
            ),
      title: Text(
        pedidoTexto,
        style: TextStyle(
          fontWeight: isAtendido ? FontWeight.normal : FontWeight.bold,
          fontSize: 16,
          color: esUrgente && !isAtendido ? Colors.redAccent.shade700 : null,
        ),
      ),
      subtitle: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('$nombre (${rolParaMostrar(context.l10n, rol)})'),
          if (respuestaActual.isNotEmpty)
            Text(context.l10n.tuRespuesta(respuestaActual),
                style: TextStyle(
                    color: context.acento,
                    fontSize: 12,
                    fontWeight: FontWeight.w500)),
        ],
      ),
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          IconButton(
            icon: Icon(
                respuestaActual.isNotEmpty
                    ? Icons.chat
                    : Icons.chat_bubble_outline,
                color: Colors.blue),
            tooltip: context.l10n.responderPrivado,
            onPressed: () => _mostrarDialogoRespuesta(
                context, d.id, pedidoTexto, nombre.isEmpty ? 'Músico' : nombre),
          ),
          IconButton(
            icon: Icon(
                isAtendido ? Icons.check_circle : Icons.radio_button_unchecked,
                color: isAtendido ? Colors.green : Colors.grey),
            tooltip: context.l10n.marcarAtendido,
            onPressed: () async {
              try {
                await d.reference.update({'atendido': !isAtendido});
              } catch (e) {
                if (!mounted) return;
                final yaNoExiste = '$e'.contains('not-found');
                ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                  content: Text(yaNoExiste
                      ? context.l10n.pedidoYaNoExiste
                      : mensajeError(context.l10n, e)),
                ));
              }
            },
          ),
          const SizedBox(width: 16),
          IconButton(
            icon: const Icon(Icons.delete_outline, color: Colors.red),
            tooltip: context.l10n.eliminar,
            onPressed: () async {
              // Se borra enseguida pero se puede deshacer. El pedido se vuelve a
              // leer ANTES de borrarlo: la copia de la pantalla puede estar vieja
              // si otro sonidista lo cambió (ver D-07 en REQUISITOS.md).
              final ref = d.reference;
              final messenger = ScaffoldMessenger.of(context);
              final l = context.l10n;
              Map<String, dynamic> actual = data;
              try {
                final snap = await ref.get();
                if (!snap.exists) {
                  messenger.showSnackBar(
                      SnackBar(content: Text(l.pedidoYaNoExiste)));
                  return;
                }
                actual = (snap.data() as Map<String, dynamic>?) ?? data;
                await ref.delete();
              } catch (e) {
                messenger
                    .showSnackBar(SnackBar(content: Text(mensajeError(l, e))));
                return;
              }
              messenger.hideCurrentSnackBar();
              messenger.showSnackBar(SnackBar(
                content: Text(l.pedidoEliminado),
                duration: const Duration(seconds: 6),
                action: SnackBarAction(
                  label: l.deshacer,
                  onPressed: () async {
                    // Si otro sonidista ya lo volvió a crear, no se pisa.
                    if (!(await ref.get()).exists) await ref.set(actual);
                  },
                ),
              ));
            },
          ),
        ],
      ),
    );

    return esUrgente && !isAtendido ? _UrgentBlink(child: tile) : tile;
  }

  /// Escribirle a todos los de la sala o a una persona, sin esperar un pedido.
  Future<void> _escribirALaSala() async {
    final l = context.l10n;
    final texto = TextEditingController();
    var para = MensajesSalaService.paraTodos;
    final enviado = await showDialog<bool>(
      context: context,
      builder: (c) => StreamBuilder<List<PresenteEnSala>>(
        stream: MensajesSalaService.presentes(widget.codigoSala),
        builder: (c, snap) {
          final presentes = snap.data ?? const <PresenteEnSala>[];
          // Si quien estaba elegido se fue de la lista, se vuelve a "Todos".
          if (para != MensajesSalaService.paraTodos &&
              !presentes.any((p) => p.nombre == para)) {
            para = MensajesSalaService.paraTodos;
          }
          return StatefulBuilder(
            builder: (c, setD) => AlertDialog(
              scrollable: true,
              title: Text(l.escribirALaSala),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  DropdownButtonFormField<String>(
                    initialValue: para,
                    isExpanded: true,
                    decoration: InputDecoration(labelText: l.mensajePara),
                    items: [
                      DropdownMenuItem(
                          value: MensajesSalaService.paraTodos,
                          child: Text(l.mensajeParaTodos)),
                      for (final p in presentes)
                        DropdownMenuItem(
                            value: p.nombre,
                            child: Text(p.rol.isEmpty
                                ? p.nombre
                                : '${p.nombre} (${rolParaMostrar(l, p.rol)})')),
                    ],
                    onChanged: (v) =>
                        setD(() => para = v ?? MensajesSalaService.paraTodos),
                  ),
                  if (presentes.isEmpty)
                    Padding(
                      padding: const EdgeInsets.only(top: 6),
                      child: Text(l.sinOtrosEnLaSala,
                          style: Theme.of(c).textTheme.bodySmall),
                    ),
                  const SizedBox(height: 12),
                  Wrap(
                    spacing: 8,
                    runSpacing: 4,
                    children: [
                      for (final r in respuestasRapidas(l))
                        ActionChip(
                            label: Text(r), onPressed: () => texto.text = r),
                    ],
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: texto,
                    autofocus: true,
                    maxLength: 300,
                    minLines: 1,
                    maxLines: 4,
                    textCapitalization: TextCapitalization.sentences,
                    decoration: InputDecoration(
                      labelText: l.escribirMensaje,
                      border: const OutlineInputBorder(),
                    ),
                  ),
                ],
              ),
              actions: [
                TextButton(
                    onPressed: () => Navigator.pop(c, false),
                    child: Text(l.cancelar)),
                FilledButton(
                    onPressed: () async {
                      if (texto.text.trim().isEmpty) return;
                      try {
                        await MensajesSalaService.enviar(
                            widget.codigoSala, texto.text, para);
                        if (c.mounted) Navigator.pop(c, true);
                      } catch (e) {
                        if (c.mounted) {
                          ScaffoldMessenger.of(c).showSnackBar(
                              SnackBar(content: Text(l.errorGenerico)));
                        }
                      }
                    },
                    child: Text(l.enviar)),
              ],
            ),
          );
        },
      ),
    );
    _soltarDespues([texto]);
    if (enviado == true && mounted) {
      ScaffoldMessenger.of(context)
        ..clearSnackBars()
        ..showSnackBar(SnackBar(content: Text(l.mensajeEnviado)));
    }
  }

  void _mostrarDialogoRespuesta(BuildContext context, String pedidoId,
      String pedidoTexto, String musico) {
    final controller = TextEditingController();

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(context.l10n.responderA(musico),
            style: const TextStyle(fontSize: 16)),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(context.l10n.pedido(pedidoTexto),
                  style: const TextStyle(
                      fontStyle: FontStyle.italic,
                      color: Colors.grey,
                      fontSize: 13)),
              const SizedBox(height: 12),
              Text(context.l10n.respuestasRapidas,
                  style: const TextStyle(fontSize: 12, color: Colors.grey)),
              const SizedBox(height: 6),
              Wrap(
                spacing: 8,
                runSpacing: 4,
                children: [
                  for (final r in respuestasRapidas(context.l10n))
                    ActionChip(
                      label: Text(r),
                      onPressed: () async {
                        await FirestoreService.responderPedido(
                            widget.codigoSala, pedidoId, r);

                        if (context.mounted) Navigator.pop(context);
                      },
                    ),
                ],
              ),
              const SizedBox(height: 12),
              TextField(
                controller: controller,
                decoration: InputDecoration(
                  labelText: context.l10n.escribirRespuestaPrivada,
                  border: const OutlineInputBorder(),
                ),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context),
              child: Text(context.l10n.cancelar)),
          TextButton(
            onPressed: () async {
              if (controller.text.trim().isNotEmpty) {
                await FirestoreService.responderPedido(
                    widget.codigoSala, pedidoId, controller.text.trim());
              }

              if (context.mounted) Navigator.pop(context);
            },
            child: Text(context.l10n.enviar),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBarAtras(
        // Dos líneas ("Consola" arriba, el PIN abajo): en un celular no entra
        // "Consola: PIN" en una sola línea con los cuatro íconos de la derecha.
        title: InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: () => mostrarCompartirSala(context, widget.codigoSala),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                context.l10n
                    .consola2('')
                    .replaceAll(RegExp(r'\s*[:：]\s*$'), '')
                    .trim(),
                style: TextStyle(
                    fontSize: 12,
                    color: Theme.of(context).colorScheme.onSurfaceVariant),
              ),
              FittedBox(
                fit: BoxFit.scaleDown,
                alignment: AlignmentDirectional.centerStart,
                child: Text(
                  widget.codigoSala,
                  maxLines: 1,
                  style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      letterSpacing: 1),
                ),
              ),
            ],
          ),
        ),

        leading: IconButton(
          icon: const Icon(Icons.exit_to_app),
          tooltip: context.l10n.salirDeLaSala,
          onPressed: () async {
            if (await confirmarSalidaSala(context) && context.mounted) {
              _cerrarSesion(context);
            }
          },
        ),

        actions: [
          IconButton(
              icon: const Icon(Icons.delete_sweep, color: Colors.redAccent),
              tooltip: context.l10n.borrarTodosLosPedidos,
              onPressed: () async {
                final confirm = await showDialog<bool>(
                    context: context,
                    builder: (c) => AlertDialog(
                            scrollable: true,
                            title: Text(context.l10n.borrarTodo),
                            actions: [
                              TextButton(
                                  onPressed: () => Navigator.pop(c, false),
                                  child: Text(context.l10n.no)),
                              TextButton(
                                  onPressed: () => Navigator.pop(c, true),
                                  child: Text(context.l10n.si)),
                            ]));

                if (confirm == true) {
                  await FirestoreService.borrarTodo(widget.codigoSala);
                }
              }),
          IconButton(
            icon: Icon(
                _pantallaEncendida ? Icons.lightbulb : Icons.lightbulb_outline),
            tooltip: _pantallaEncendida
                ? context.l10n.pantallaSiempreEncendidaActivado
                : context.l10n.pantallaSiempreEncendidaDesactivado,
            onPressed: _togglePantallaEncendida,
          ),
          PopupMenuButton<String>(
            tooltip: context.l10n.masOpciones,
            onSelected: (v) {
              switch (v) {
                case 'compartir':
                  mostrarCompartirSala(context, widget.codigoSala);
                case 'alertas':
                  _abrirAlertas();
                case 'show':
                  ModoShow.activar();
                case 'agrupar':
                  setState(() => _agruparPorRol = !_agruparPorRol);
                case 'pestanas':
                  _elegirPestanas();
                case 'escribir':
                  _escribirALaSala();
                case 'ayuda':
                  mostrarAyuda(context, ayudaConsola(context.l10n));
              }
            },
            itemBuilder: (c) => [
              PopupMenuItem(
                  value: 'compartir',
                  child: Row(children: [
                    const Icon(Icons.qr_code_2, size: 20),
                    const SizedBox(width: 12),
                    Text(c.l10n.compartirSalaTitulo),
                  ])),
              PopupMenuItem(value: 'alertas', child: Text(c.l10n.alertas)),
              PopupMenuItem(value: 'show', child: Text(c.l10n.modoShow)),
              PopupMenuItem(
                  value: 'agrupar',
                  child: Text(_agruparPorRol
                      ? c.l10n.agrupadoPorRolActivado
                      : c.l10n.verAgrupadoPorRol)),
              PopupMenuItem(
                  value: 'pestanas', child: Text(c.l10n.elegirQueVerEnLa)),
              PopupMenuItem(
                  value: 'escribir', child: Text(c.l10n.escribirALaSala)),
              PopupMenuItem(
                  value: 'ayuda', child: Text(c.l10n.ayudaDeEstaPantalla)),
            ],
          ),
          const BloqueoSalida(),
        ],

        // Con una sola pestaña elegida no hace falta la barra.
        bottom: (_pestanas.length < 2 || esSalaAncha(context, _pestanas))
            ? null
            : TabBar(
                controller: _tabController,
                isScrollable: pestanasApretadas(context, _pestanas.length),
                tabAlignment: pestanasApretadas(context, _pestanas.length)
                    ? TabAlignment.center
                    : null,
                tabs: [
                  for (final p in _pestanas) Tab(text: p.etiqueta(context.l10n))
                ],
              ),
      ),
      floatingActionButton: ListenableBuilder(
        listenable: _tabController,
        builder: (context, _) {
          final iPedidos = _pestanas.indexOf(PestanaSala.pedidos);
          final enPedidos = iPedidos >= 0 &&
              (esSalaAncha(context, _pestanas) ||
                  _tabController.index == iPedidos);
          final visor = botonVolverAlVisor(
              visor: _ultimoVisor,
              controlador: _tabController,
              pestanas: _pestanas);
          if (!enPedidos) return visor ?? const SizedBox.shrink();
          return Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              if (visor != null) ...[visor, const SizedBox(height: 10)],
              FloatingActionButton(
                heroTag: 'escribir_a_la_sala',
                tooltip: context.l10n.escribirALaSala,
                onPressed: _escribirALaSala,
                child: const Icon(Icons.chat_bubble_outline),
              ),
            ],
          );
        },
      ),
      body: AvisoEscenarioDeSala(
        codigoSala: widget.codigoSala,
        pestanaOculta:
            _pestanasCargadas && !_pestanas.contains(PestanaSala.escenario),
        alVer: _verEscenario,
        child: cuerpoDeSala(
          context: context,
          controller: _tabController,
          pestanas: _pestanas,
          contenido: _contenidoDePestanas({
            PestanaSala.pedidos: ConBotonVolverAlVisor(
              visor: _ultimoVisor,
              arriba: TarjetaTemaActual(codigoSala: widget.codigoSala),
              child: Listener(
                onPointerDown: (e) => _inicioArrastrePedidos = e.position,
                onPointerUp: _manejarSwipeAbajoEnPedidos,
                child: StreamBuilder<QuerySnapshot>(
                  stream: FirebaseFirestore.instance
                      .collection('salas')
                      .doc(widget.codigoSala)
                      .collection('pedidos')
                      .orderBy('createdAt', descending: true)
                      .limit(kMaximoPedidosVisibles)
                      .snapshots(),
                  builder: (context, snapshot) {
                    if (snapshot.hasError) {
                      return Center(
                          child: Text(context.l10n
                              .errorDeConexion('${snapshot.error}')));
                    }

                    if (!snapshot.hasData) {
                      return const Center(child: CircularProgressIndicator());
                    }

                    final docs = snapshot.data!.docs;

                    if (docs.isEmpty) {
                      return Center(child: Text(context.l10n.esperandoPedidos));
                    }

                    if (!_agruparPorRol) {
                      return ListView.separated(
                        itemCount: docs.length,
                        separatorBuilder: (_, __) => const Divider(height: 1),
                        itemBuilder: (context, i) => _buildPedidoTile(docs[i]),
                      );
                    }

                    final grupos = <String, List<QueryDocumentSnapshot>>{};

                    for (final d in docs) {
                      final rol =
                          ((d.data() as Map<String, dynamic>)['rol'] ?? 'Otro')
                              .toString();

                      grupos.putIfAbsent(rol, () => []).add(d);
                    }

                    final rolesOrdenados = grupos.keys.toList()..sort();

                    return ListView(
                      children: [
                        for (final rol in rolesOrdenados) ...[
                          Container(
                            width: double.infinity,
                            color: _colorPorRemitente(rol, rol)
                                .withValues(alpha: 0.15),
                            padding: const EdgeInsets.symmetric(
                                horizontal: 12, vertical: 6),
                            child: Text(
                              '${rolParaMostrar(context.l10n, rol)} (${grupos[rol]!.length})',
                              style: const TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 12,
                                  letterSpacing: 1),
                            ),
                          ),
                          for (final d in grupos[rol]!) _buildPedidoTile(d),
                        ],
                      ],
                    );
                  },
                ),
              ),
            ),
            PestanaSala.historial: StreamBuilder<QuerySnapshot>(
              stream: FirebaseFirestore.instance
                  .collection('salas')
                  .doc(widget.codigoSala)
                  .collection('pedidos')
                  .where('atendido', isEqualTo: true)
                  // Solo los últimos: sin tope, cada pedido atendido nuevo
                  // releía todo el historial. Usa el índice (atendido,
                  // createdAt desc) de firestore.indexes.json.
                  .orderBy('createdAt', descending: true)
                  .limit(kMaximoPedidosVisibles)
                  .snapshots(),
              builder: (context, snapshot) {
                if (snapshot.hasError) {
                  return Center(
                      child: Text(
                          context.l10n.errorDeConexion('${snapshot.error}')));
                }

                if (!snapshot.hasData) {
                  return const Center(child: CircularProgressIndicator());
                }

                final docs = snapshot.data!.docs.toList()
                  ..sort((a, b) {
                    final ta = (a.data() as Map<String, dynamic>)['createdAt']
                        as Timestamp?;

                    final tb = (b.data() as Map<String, dynamic>)['createdAt']
                        as Timestamp?;

                    if (ta == null || tb == null) return 0;

                    return tb.compareTo(ta);
                  });

                if (docs.isEmpty) {
                  return Center(
                      child: Text(context.l10n.todaviaNoAtendisteNingunPedido,
                          style: const TextStyle(color: Colors.grey)));
                }

                return ListView.separated(
                  itemCount: docs.length,
                  separatorBuilder: (_, __) => const Divider(height: 1),
                  itemBuilder: (context, i) {
                    final data = docs[i].data() as Map<String, dynamic>;

                    final respuestaActual = data['respuesta'] ?? '';

                    return ListTile(
                      leading:
                          const Icon(Icons.check_circle, color: Colors.green),
                      title: Text('${data['pedido']}',
                          style: const TextStyle(
                              decoration: TextDecoration.lineThrough)),
                      subtitle: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                              '${data['nombre']} (${rolParaMostrar(context.l10n, '${data['rol']}')})'),
                          if (respuestaActual.isNotEmpty)
                            Text(context.l10n.tuRespuesta(respuestaActual),
                                style: TextStyle(
                                    color: context.acento,
                                    fontSize: 12,
                                    fontWeight: FontWeight.w500)),
                        ],
                      ),
                    );
                  },
                );
              },
            ),
            PestanaSala.setlist: SetlistTab(
              codigoSala: widget.codigoSala,
              nombreUsuario: 'Sonidista',
              onIrAPedidos: _irAPedidos,
              esSonidista: true,
            ),
            PestanaSala.secuencias: SecuenciasTab(
              codigoSala: widget.codigoSala,
              nombreUsuario: 'Sonidista',
              esSonidista: true,
            ),
            PestanaSala.escenario: EscenarioTab(codigoSala: widget.codigoSala),
          }),
        ),
      ),
    );
  }

  /// El contenido de las pestañas elegidas, en orden.
  List<Widget> _contenidoDePestanas(Map<PestanaSala, Widget> contenido) =>
      [for (final p in _pestanas) contenido[p]!];
}
