// Pantalla de pedidos del músico. Parte de main.dart (ver su lista de `part`).
part of '../main.dart';

// --- PANTALLA DE PEDIDOS INDIVIDUAL (MÚSICO/CANTANTE) ---

class RequestScreen extends StatefulWidget {
  final String userName;

  final String rol;

  final String codigoSala;

  /// true si se entró desde "Mis salas": al salir se vuelve a esa lista.
  final bool volverAMisSalas;

  const RequestScreen(
      {super.key,
      required this.userName,
      required this.rol,
      required this.codigoSala,
      this.volverAMisSalas = false});

  @override
  State<RequestScreen> createState() => _RequestScreenState();
}

class _RequestScreenState extends State<RequestScreen>
    with TickerProviderStateMixin {
  final _customPedidoController = TextEditingController();

  bool _pantallaEncendida = true;

  bool _esUrgente = false;

  /// Selector de Pedidos: false = "Más", true = "Menos". Vuelve solo a "Más"
  /// después de enviar un pedido, para no mandar un "Menos" sin querer.
  bool _modoMenos = false;
  StreamSubscription<DocumentSnapshot<Map<String, dynamic>>>? _conexionSub;
  StreamSubscription<QuerySnapshot<Map<String, dynamic>>>? _respuestasSub;
  StreamSubscription<QuerySnapshot<Map<String, dynamic>>>? _precargaSub;
  final _estadoRespuestas = <String, ({bool atendido, String respuesta})>{};
  bool _respuestasCargadas = false;
  ScaffoldMessengerState? _messenger;
  bool _vioServidor = false;
  bool _avisoSinConexion = false;

  /// Se vuelve a crear cuando el usuario cambia las pestañas visibles (por
  /// eso TickerProviderStateMixin y no SingleTicker...).
  late TabController _tabController;

  static const _todasLasPestanas = [
    PestanaSala.pedidos,
    PestanaSala.setlist,
    PestanaSala.secuencias,
    PestanaSala.escenario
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
    _vigilarConexion();
    _vigilarRespuestas();
    _vigilarMensajes();
    MensajesSalaService.reservarNombre(
        widget.codigoSala, widget.userName, widget.rol);
    _precargaSub = SecuenciasService.precargarDeSala(widget.codigoSala);
    // Primera vez en una sala: dos pasos para mandar el primer pedido.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) mostrarPistaDeLaSala(context);
    });

    MiembrosSalaService.registrarPresencia(widget.codigoSala).catchError(
        (e) => debugPrint('No se pudo registrar presencia en la sala: $e'));

    _tabController = TabController(length: _pestanas.length, vsync: this);

    PestanasSalaService.cargar('musico', _todasLasPestanas).then((elegidas) {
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
    await PestanasSalaService.guardar('musico', nuevas);
    if (!mounted) return;
    _aplicarPestanas(nuevas);
    _tabController.animateTo(nuevas.indexOf(PestanaSala.escenario));
  }

  @override
  void dispose() {
    WakelockPlus.disable();
    AnchoContenido.restaurar();

    _customPedidoController.dispose();
    _conexionSub?.cancel();
    _respuestasSub?.cancel();
    _mensajesSub?.cancel();
    _precargaSub?.cancel();
    ReproductorSecuencias.liberarListos();
    _messenger?.hideCurrentMaterialBanner();

    _tabController.dispose();

    super.dispose();
  }

  /// Avisa (vibración, sonido y cartel) cuando la consola responde o atiende
  /// un pedido mío, aunque esté mirando un PDF o un cifrado.
  StreamSubscription<QuerySnapshot<Map<String, dynamic>>>? _mensajesSub;
  bool _mensajesCargados = false;

  /// Mensajes que el sonidista le escribe a la sala o a esta persona: se avisan
  /// apenas llegan. Lo que ya estaba escrito antes de entrar no se repite.
  void _vigilarMensajes() {
    _mensajesSub = FirebaseFirestore.instance
        .collection('salas')
        .doc(widget.codigoSala)
        .collection('mensajes')
        .orderBy('createdAt', descending: true)
        .limit(10)
        .snapshots()
        .listen((s) {
      final nuevos = <String>[];
      if (_mensajesCargados) {
        for (final c in s.docChanges) {
          if (c.type != DocumentChangeType.added) continue;
          final d = c.doc.data();
          if (d == null) continue;
          final texto = (d['texto'] as String? ?? '').trim();
          if (texto.isEmpty) continue;
          if (MensajesSalaService.esParaMi(
              d['para'] as String? ?? '', widget.userName)) {
            nuevos.add(texto);
          }
        }
      }
      _mensajesCargados = true;
      if (nuevos.isEmpty || !mounted) return;
      AlertasService.cargar()
          .then((c) => AlertasService.avisar(c, urgente: false));
      // Como las respuestas: una tarjeta arriba, que no tapa acordes ni letra.
      AvisoSuperior.mostrar(context.l10n.consolaMensaje, nuevos.join('\n'),
          duracion: const Duration(seconds: 10));
    }, onError: (_) {});
  }

  void _vigilarRespuestas() {
    _respuestasSub = FirebaseFirestore.instance
        .collection('salas')
        .doc(widget.codigoSala)
        .collection('pedidos')
        .where('nombre', isEqualTo: widget.userName)
        .orderBy('createdAt', descending: true)
        .limit(10)
        .snapshots()
        .listen((s) {
      final aviso = _avisoDeRespuesta(s);
      if (aviso == null || !mounted) return;
      // En Pedidos la respuesta ya se ve en la lista: ni tarjeta ni sonido.
      if (_estaEnPedidos()) return;
      AlertasService.cargar().then((c) {
        AlertasService.avisar(c, urgente: false);
      });
      AvisoSuperior.mostrar(aviso.etiqueta, aviso.texto);
    }, onError: (_) {});
  }

  /// ¿La persona está mirando la pantalla de Pedidos? (Con la sala en pantalla
  /// ancha, Pedidos siempre está a la vista.) Si hay un cifrado, un PDF u otra
  /// pantalla encima, no.
  bool _estaEnPedidos() {
    final ruta = ModalRoute.of(context);
    if (ruta != null && !ruta.isCurrent) return false;
    if (esSalaAncha(context, _pestanas)) return true;
    final i = _pestanas.indexOf(PestanaSala.pedidos);
    return i >= 0 && _tabController.index == i;
  }

  /// Texto del aviso si en este cambio la consola respondió o atendió un
  /// pedido; null si no hay nada nuevo (o es la primera carga).
  ({String etiqueta, String texto})? _avisoDeRespuesta(
      QuerySnapshot<Map<String, dynamic>> s) {
    final l = context.l10n;
    ({String etiqueta, String texto})? aviso;
    for (final cambio in s.docChanges) {
      final d = cambio.doc.data();
      if (d == null) continue;
      final nuevo = (
        atendido: d['atendido'] == true,
        respuesta: (d['respuesta'] ?? '') as String,
      );
      final antes = _estadoRespuestas[cambio.doc.id];
      _estadoRespuestas[cambio.doc.id] = nuevo;
      if (!_respuestasCargadas || antes == null) continue;
      if (nuevo.respuesta.isNotEmpty && nuevo.respuesta != antes.respuesta) {
        aviso = (etiqueta: l.consolaTeRespondio, texto: nuevo.respuesta);
      } else if (nuevo.atendido && !antes.atendido) {
        aviso = (etiqueta: l.pedidoAtendido, texto: '${d['pedido']}');
      }
    }
    _respuestasCargadas = true;
    return aviso;
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _messenger = ScaffoldMessenger.of(context);
  }

  /// Escucha si hay conexión con Firestore y muestra un aviso fijo cuando se
  /// pierde: así nadie cree que un pedido llegó cuando no hay red.
  void _vigilarConexion() {
    // Escucha el documento de presencia PROPIO, que casi nunca cambia (antes
    // escuchaba el último pedido de la sala, y cada pedido nuevo o cada cambio
    // en él costaba una lectura a todos los músicos). Si todavía no existe
    // (invitados) alcanza igual: solo importa si la respuesta vino del servidor.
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
      final messenger = ScaffoldMessenger.of(context);
      if (sin) {
        messenger.showMaterialBanner(MaterialBanner(
          content: Text(context.l10n.sinConexionAviso),
          leading: const Icon(Icons.wifi_off),
          actions: [
            TextButton(
                onPressed: messenger.hideCurrentMaterialBanner,
                child: Text(context.l10n.entendido))
          ],
        ));
      } else {
        messenger.hideCurrentMaterialBanner();
      }
    }, onError: (_) {});
  }

  /// Cambia las pestañas visibles quedándose, si sigue visible, en la que
  /// se estaba mirando.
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
          initialIndex: indice < 0 ? 0 : indice);
    });
  }

  Future<void> _elegirPestanas() async {
    final elegidas = await elegirPestanasSala(context,
        todas: _todasLasPestanas, visibles: _pestanas);
    if (elegidas == null || !mounted) return;
    await PestanasSalaService.guardar('musico', elegidas);
    _aplicarPestanas(elegidas);
  }

  /// Swipe hacia arriba en el visor de PDF/cifrado: vuelve a la sala y, si
  /// el usuario tiene la pestaña de Pedidos visible, la muestra.
  void _irAPedidos(Widget visorActual) {
    setState(() => _ultimoVisor = visorActual);

    Navigator.pop(context);

    final pedidos = _pestanas.indexOf(PestanaSala.pedidos);

    if (pedidos >= 0) _tabController.animateTo(pedidos);
  }

  /// Swipe hacia abajo sobre la pestaña de Pedidos vuelve al último

  /// PDF/cifrado que se estaba viendo. Se usa Listener (no GestureDetector)

  /// para no competir por el gesto con el scroll de las listas internas.

  void _manejarSwipeAbajoEnPedidos(PointerUpEvent evento) {
    if (_inicioArrastrePedidos == null || _ultimoVisor == null) return;

    final delta = evento.position - _inicioArrastrePedidos!;

    _inicioArrastrePedidos = null;

    if (delta.dy > 80 && delta.dy.abs() > delta.dx.abs()) {
      Navigator.push(context, MaterialPageRoute(builder: (_) => _ultimoVisor!));
    }
  }

  void _togglePantallaEncendida() {
    setState(() => _pantallaEncendida = !_pantallaEncendida);

    if (_pantallaEncendida) {
      WakelockPlus.enable();
    } else {
      WakelockPlus.disable();
    }
  }

  Future<void> _cerrarSesion(BuildContext context) async {
    // Se libera el nombre para que otra persona pueda usarlo en esta sala.
    await MensajesSalaService.liberarNombre(widget.codigoSala, widget.userName);
    await borrarSesionDeSala();

    if (!context.mounted) return;

    irAlSalirDeSala(context, volverAMisSalas: widget.volverAMisSalas);
  }

  Future<void> _enviarMensaje(String texto, {bool? urgenteForzado}) async {
    final limpio = texto.trim();
    if (limpio.isEmpty) return;
    // El texto ya salió armado con el modo elegido: el selector vuelve a "Más".
    if (_modoMenos) setState(() => _modoMenos = false);
    final urgente = urgenteForzado ?? _esUrgente;
    final l = context.l10n;
    final messenger = ScaffoldMessenger.of(context);
    if (_esUrgente) setState(() => _esUrgente = false);
    // "Enviado" solo cuando de verdad llegó (o se avisa que quedó en cola / falló).
    final resultado = await esperarEnvio(FirestoreService.enviarPedido(
      codigo: widget.codigoSala,
      nombre: widget.userName,
      rol: widget.rol,
      pedido: limpio,
      urgente: urgente,
    ));
    if (!mounted) return;
    messenger.hideCurrentSnackBar();
    switch (resultado) {
      case ResultadoEnvio.enviado:
        messenger.showSnackBar(SnackBar(
          content: Text(urgente ? l.urgenteEnviado(limpio) : l.enviado(limpio)),
          duration: const Duration(milliseconds: 600),
          backgroundColor: urgente ? Colors.redAccent : null,
        ));
      case ResultadoEnvio.pendiente:
        messenger.showSnackBar(SnackBar(
          content: Text(l.pedidoPendienteSinConexion),
          duration: const Duration(seconds: 6),
          backgroundColor: Colors.orange.shade800,
        ));
      case ResultadoEnvio.fallo:
        messenger.showSnackBar(SnackBar(
          content: Text(l.noSePudoEnviarPedido),
          duration: const Duration(seconds: 8),
          backgroundColor: Colors.redAccent,
          action: SnackBarAction(
              label: l.reintentar,
              onPressed: () => _enviarMensaje(limpio, urgenteForzado: urgente)),
        ));
    }
  }

  void _cambiarModoPedido(bool menos) {
    if (menos != _modoMenos) setState(() => _modoMenos = menos);
  }

  /// Un botón de pedido rápido (frase o fuente) con el color indicado.
  Widget _botonPedido(String texto, Color color, VoidCallback alTocar) {
    return ElevatedButton(
      style: ElevatedButton.styleFrom(
        padding: const EdgeInsets.symmetric(horizontal: 2),
        backgroundColor: color.withValues(alpha: 0.05),
        elevation: 0,
        shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(6),
            side: BorderSide(color: color.withValues(alpha: 0.2))),
      ),
      onPressed: alTocar,
      // Con la letra muy grande una palabra larga ("coordinador") no entra
      // en el botón y se cortaba: se limita cuánto crece solo acá.
      child: MediaQuery.withClampedTextScaling(
        maxScaleFactor: 1.15,
        child: Text(texto,
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w500)),
      ),
    );
  }

  /// Los dos botones grandes "Más" / "Menos": el que está elegido va relleno.
  Widget _selectorMasMenos() {
    final l = context.l10n;
    const colorMenos = Colors.deepOrangeAccent;
    Widget opcion(
        {required String texto,
        required IconData icono,
        required bool activo,
        required Color color,
        required VoidCallback alTocar}) {
      final contenido = Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(icono, size: 18),
          const SizedBox(width: 6),
          Flexible(
              child: Text(texto,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                      fontSize: 16, fontWeight: FontWeight.w600))),
        ],
      );
      return SizedBox(
        height: 44,
        child: activo
            ? FilledButton(
                style: FilledButton.styleFrom(
                    backgroundColor: color, foregroundColor: Colors.black),
                onPressed: alTocar,
                child: contenido)
            : OutlinedButton(
                style: OutlinedButton.styleFrom(
                    side: BorderSide(color: color.withValues(alpha: 0.5)),
                    foregroundColor: color),
                onPressed: alTocar,
                child: contenido),
      );
    }

    return Row(
      children: [
        Expanded(
          child: opcion(
              texto: l.modoMas,
              icono: Icons.arrow_upward,
              activo: !_modoMenos,
              color: context.acento,
              alTocar: () => _cambiarModoPedido(false)),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: opcion(
              texto: l.modoMenos,
              icono: Icons.arrow_downward,
              activo: _modoMenos,
              color: colorMenos,
              alTocar: () => _cambiarModoPedido(true)),
        ),
      ],
    );
  }

  /// Selector Más / Menos con una fuente por botón, y debajo las frases
  /// rápidas de la persona.
  Widget _construirGridFrases(List<String> pedidosRapidos,
      [List<String>? fuentesPropias]) {
    final l = context.l10n;
    // Los botones salen en el orden en que cada persona los acomodó.
    final fuentes = fuentesPropias ?? AppConstants.fuentesPedido(l);
    final colorModo = _modoMenos ? Colors.deepOrangeAccent : context.acento;
    const delegado = SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 3,
        childAspectRatio: 1.8,
        crossAxisSpacing: 6,
        mainAxisSpacing: 6);
    return CustomScrollView(
      slivers: [
        SliverToBoxAdapter(
          child: Padding(
              padding: const EdgeInsets.fromLTRB(8, 8, 8, 0),
              child: _selectorMasMenos()),
        ),
        SliverPadding(
          padding: const EdgeInsets.fromLTRB(8, 8, 8, 0),
          sliver: SliverGrid(
            gridDelegate: delegado,
            delegate: SliverChildBuilderDelegate(
              (context, i) => _botonPedido(
                capitalizar(fuentes[i]),
                colorModo,
                () => _enviarMensaje(_modoMenos
                    ? l.pedirMenos(fuentes[i].toLowerCase())
                    : l.pedirMas(fuentes[i].toLowerCase())),
              ),
              childCount: fuentes.length,
            ),
          ),
        ),
        SliverPadding(
          padding: const EdgeInsets.all(8),
          sliver: SliverGrid(
            gridDelegate: delegado,
            delegate: SliverChildBuilderDelegate(
              (context, i) => _botonPedido(pedidosRapidos[i], context.acento,
                  () => _enviarMensaje(pedidosRapidos[i])),
              childCount: pedidosRapidos.length,
            ),
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBarAtras(
        title: InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: () => mostrarCompartirSala(context, widget.codigoSala),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                '${widget.userName} (${rolParaMostrar(context.l10n, widget.rol)})',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontSize: 16),
              ),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  // Con más botones en la barra el título tiene poco lugar: se
                  // muestra solo el código (el ícono de QR ya dice que es la sala)
                  // y, si aun así no entra, se achica en vez de desbordar.
                  Flexible(
                    child: Text(
                      widget.codigoSala,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                          color: context.acento),
                    ),
                  ),
                  const SizedBox(width: 4),
                  Icon(Icons.qr_code_2, size: 16, color: context.acento),
                ],
              ),
            ],
          ),
        ),
        centerTitle: true,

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
          const BotonAyuda(ayudaSala),
          IconButton(
            icon: Icon(
                _pantallaEncendida ? Icons.lightbulb : Icons.lightbulb_outline),
            tooltip: _pantallaEncendida
                ? context.l10n.pantallaSiempreEncendidaActivado
                : context.l10n.pantallaSiempreEncendidaDesactivado,
            onPressed: _togglePantallaEncendida,
          ),
          IconButton(
            icon: const Icon(Icons.view_carousel_outlined),
            tooltip: context.l10n.elegirQueVerEnLa,
            onPressed: _elegirPestanas,
          ),
          IconButton(
            icon: const Icon(Icons.lock_outline),
            tooltip: context.l10n.modoShow,
            onPressed: ModoShow.activar,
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
      floatingActionButton: botonVolverAlVisor(
          visor: _ultimoVisor,
          controlador: _tabController,
          pestanas: _pestanas),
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
              child: Listener(
                onPointerDown: (e) => _inicioArrastrePedidos = e.position,
                onPointerUp: _manejarSwipeAbajoEnPedidos,
                child: LayoutBuilder(builder: (context, caja) {
                  final grilla = Builder(builder: (context) {
                    final user = AuthService.currentUser;

                    if (user == null || user.isAnonymous) {
                      return _construirGridFrases(
                          AppConstants.pedidosRapidos(context.l10n));
                    }

                    return StreamBuilder<List<String>?>(
                      stream: FuentesService.streamFuentes(user.uid),
                      builder: (context, snapFuentes) =>
                          StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
                        stream: FrasesService.streamFrases(user.uid),
                        builder: (context, snapshot) {
                          final docs = snapshot.data?.docs;

                          final pedidosRapidos = (docs == null || docs.isEmpty)
                              ? AppConstants.pedidosRapidos(context.l10n)
                              : docs
                                  .map((d) => d.data()['texto'] as String)
                                  .toList();

                          return _construirGridFrases(
                              pedidosRapidos, snapFuentes.data);
                        },
                      ),
                    );
                  });
                  final entrada = Padding(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                    child: Row(
                      children: [
                        Expanded(
                          child: TextField(
                            controller: _customPedidoController,
                            style: const TextStyle(fontSize: 14),
                            inputFormatters: [
                              LengthLimitingTextInputFormatter(
                                  kMaxCaracteresPedido)
                            ],
                            textInputAction: TextInputAction.send,
                            onSubmitted: (t) {
                              _enviarMensaje(t);

                              _customPedidoController.clear();
                            },
                            decoration: InputDecoration(
                              hintText:
                                  context.l10n.escribirPedidoPersonalizado,
                              isDense: true,
                              contentPadding: const EdgeInsets.symmetric(
                                  horizontal: 12, vertical: 10),
                              border: const OutlineInputBorder(),
                            ),
                          ),
                        ),
                        const SizedBox(width: 4),
                        IconButton(
                          icon: Icon(Icons.priority_high,
                              color:
                                  _esUrgente ? Colors.redAccent : Colors.grey),
                          tooltip: _esUrgente
                              ? context.l10n.pedidoUrgenteActivado
                              : context.l10n.marcarElProximoPedidoComo,
                          onPressed: () =>
                              setState(() => _esUrgente = !_esUrgente),
                        ),
                        const SizedBox(width: 4),
                        IconButton.filled(
                          icon: const Icon(Icons.send, size: 18),
                          style: _esUrgente
                              ? IconButton.styleFrom(
                                  backgroundColor: Colors.redAccent)
                              : null,
                          onPressed: () {
                            _enviarMensaje(_customPedidoController.text);

                            _customPedidoController.clear();
                          },
                        ),
                      ],
                    ),
                  );
                  final etiqueta = Padding(
                      padding: const EdgeInsets.symmetric(vertical: 6),
                      child: Text(context.l10n.misUltimosPedidos,
                          style: const TextStyle(
                              fontSize: 12,
                              color: Colors.grey,
                              letterSpacing: 1.1)));
                  final historial = StreamBuilder<QuerySnapshot>(
                    stream: FirebaseFirestore.instance
                        .collection('salas')
                        .doc(widget.codigoSala)
                        .collection('pedidos')
                        .where('nombre', isEqualTo: widget.userName)
                        .orderBy('createdAt', descending: true)
                        .limit(10)
                        .snapshots(),
                    builder: (context, snapshot) {
                      if (snapshot.hasError) {
                        return Center(
                            child: Text(
                                context.l10n.error(
                                    mensajeError(context.l10n, snapshot.error)),
                                style: const TextStyle(fontSize: 14)));
                      }

                      if (!snapshot.hasData) {
                        return const Center(child: CircularProgressIndicator());
                      }

                      final docs = snapshot.data!.docs;

                      if (docs.isEmpty) {
                        return Center(
                            child: Text(context.l10n.sinPedidosPropios,
                                style: const TextStyle(
                                    color: Colors.grey, fontSize: 14)));
                      }

                      return ListView.builder(
                        itemCount: docs.length,
                        itemBuilder: (context, i) {
                          final doc = docs[i];

                          final data = doc.data() as Map<String, dynamic>;

                          final isAtendido = data['atendido'] ?? false;

                          final esUrgente = data['urgente'] ?? false;

                          final respuestaTecnico = data['respuesta'] ?? '';

                          return GestureDetector(
                            onLongPress: () async {
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text(context.l10n
                                      .eliminandoPedido(data['pedido'])),
                                  duration: const Duration(seconds: 2),
                                  backgroundColor: Colors.redAccent,
                                ),
                              );

                              await FirestoreService.eliminarPedidoIndividual(
                                  widget.codigoSala, doc.id);
                            },
                            child: ListTile(
                              dense: true,
                              visualDensity: VisualDensity.compact,
                              leading: Builder(builder: (context) {
                                final estado = estadoDePedido(data);
                                final l = context.l10n;
                                return Tooltip(
                                  message: switch (estado) {
                                    EstadoPedido.atendido => l.pedidoAtendido,
                                    EstadoPedido.visto => l.pedidoVisto,
                                    EstadoPedido.enviado => l.pedidoEnviado,
                                  },
                                  child: Icon(
                                    switch (estado) {
                                      EstadoPedido.atendido =>
                                        Icons.check_circle,
                                      EstadoPedido.visto => Icons.done_all,
                                      EstadoPedido.enviado => esUrgente
                                          ? Icons.priority_high
                                          : Icons.access_time_filled,
                                    },
                                    color: switch (estado) {
                                      EstadoPedido.atendido => Colors.green,
                                      EstadoPedido.visto => Colors.lightBlue,
                                      EstadoPedido.enviado => esUrgente
                                          ? Colors.redAccent
                                          : Colors.orange,
                                    },
                                    size: 16,
                                  ),
                                );
                              }),
                              title: Text(
                                "${data['pedido']}",
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: esUrgente && !isAtendido
                                      ? FontWeight.bold
                                      : null,
                                  decoration: isAtendido
                                      ? TextDecoration.lineThrough
                                      : null,
                                ),
                              ),
                              subtitle: respuestaTecnico.isNotEmpty
                                  ? Text(
                                      context.l10n.consola(respuestaTecnico),
                                      style: TextStyle(
                                          fontSize: 13,
                                          fontWeight: FontWeight.bold,
                                          color: context.acento),
                                    )
                                  : null,
                            ),
                          );
                        },
                      );
                    },
                  );
                  // En horizontal (poca altura) una sola columna no deja lugar para
                  // las frases: se ponen al costado del texto y del historial.
                  // Se decide con el alto de la pantalla, no con el de esta caja:
                  // al abrirse el teclado la caja se achica, el diseño cambiaría
                  // a mitad del toque, se recrearía el campo y se cerraría el
                  // teclado.
                  if (MediaQuery.sizeOf(context).height < 500 ||
                      caja.maxWidth >= 800) {
                    return Row(
                      children: [
                        Expanded(flex: 3, child: grilla),
                        Expanded(
                          flex: 2,
                          child: Column(
                            children: [
                              entrada,
                              const Divider(thickness: 1, height: 1),
                              etiqueta,
                              Expanded(child: historial),
                            ],
                          ),
                        ),
                      ],
                    );
                  }
                  // La barrita se arrastra hacia abajo o arriba para dar más lugar
                  // a las frases o a "Mis últimos pedidos".
                  return ValueListenableBuilder<double>(
                    valueListenable: DivisionPedidos.frases,
                    builder: (context, fraccion, _) => Column(
                      children: [
                        Expanded(
                            flex: (fraccion * 1000).round(), child: grilla),
                        entrada,
                        GestureDetector(
                          behavior: HitTestBehavior.opaque,
                          onVerticalDragStart: (_) =>
                              _inicioArrastrePedidos = null,
                          onVerticalDragUpdate: (d) {
                            final util = caja.maxHeight - 130;
                            if (util <= 0) return;
                            DivisionPedidos.frases.value =
                                DivisionPedidos.limitar(
                                    DivisionPedidos.frases.value +
                                        d.delta.dy / util);
                          },
                          onVerticalDragEnd: (_) => DivisionPedidos.guardar(
                              DivisionPedidos.frases.value),
                          child: Column(
                            children: [
                              const Divider(thickness: 1, height: 1),
                              Padding(
                                padding: const EdgeInsets.only(top: 6),
                                child: Container(
                                  width: 40,
                                  height: 4,
                                  decoration: BoxDecoration(
                                    color: Colors.grey.withValues(alpha: 0.6),
                                    borderRadius: BorderRadius.circular(2),
                                  ),
                                ),
                              ),
                              etiqueta,
                            ],
                          ),
                        ),
                        Expanded(
                            flex: ((1 - fraccion) * 1000).round(),
                            child: historial),
                      ],
                    ),
                  );
                }),
              ),
            ),
            PestanaSala.setlist: SetlistTab(
              codigoSala: widget.codigoSala,
              nombreUsuario: widget.userName,
              onIrAPedidos: _irAPedidos,
            ),
            PestanaSala.secuencias: SecuenciasTab(
              codigoSala: widget.codigoSala,
              nombreUsuario: widget.userName,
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
