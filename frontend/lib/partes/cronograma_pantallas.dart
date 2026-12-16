// Cronograma: grupos, mes e integrantes. Parte de main.dart (ver su lista de `part`).
part of '../main.dart';

// --- Pantallas del cronograma ---

Future<bool> _confirmarCrono(BuildContext context, String texto,
    {String? boton}) async {
  final l = context.l10n;
  final r = await showDialog<bool>(
    context: context,
    builder: (c) => AlertDialog(
      scrollable: true,
      content: Text(texto),
      actions: [
        TextButton(
            onPressed: () => Navigator.pop(c, false), child: Text(l.cancelar)),
        FilledButton(
            onPressed: () => Navigator.pop(c, true),
            child: Text(boton ?? l.eliminar)),
      ],
    ),
  );
  return r == true;
}

Future<String?> _pedirTextoCrono(BuildContext context, String titulo,
    {String inicial = '', bool varias = false, String? ayuda}) async {
  final l = context.l10n;
  final ctrl = TextEditingController(text: inicial);
  final r = await showDialog<String>(
    context: context,
    builder: (c) => AlertDialog(
      scrollable: true,
      title: Text(titulo),
      content: TextField(
        controller: ctrl,
        autofocus: true,
        minLines: varias ? 3 : 1,
        maxLines: varias ? 6 : 1,
        decoration: InputDecoration(helperText: ayuda),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(c), child: Text(l.cancelar)),
        FilledButton(
            onPressed: () => Navigator.pop(c, ctrl.text),
            child: Text(l.guardar)),
      ],
    ),
  );
  _soltarDespues([ctrl]);
  return r;
}

/// Suelta los controladores de un diálogo cuando ya terminó de cerrarse. Si se
/// sueltan apenas vuelve el `await showDialog`, el diálogo todavía está
/// animando su salida y sus campos de texto los siguen usando (error "used
/// after being disposed").
void _soltarDespues(List<TextEditingController> controladores) {
  Future.delayed(const Duration(milliseconds: 700), () {
    for (final c in controladores) {
      c.dispose();
    }
  });
}

void _falloCrono(BuildContext context, Object e) {
  debugPrint('Cronograma: $e');
  if (!context.mounted) return;
  ScaffoldMessenger.of(context)
      .showSnackBar(SnackBar(content: Text(context.l10n.errorGenerico)));
}

String _nombreTipoColumna(AppLocalizations l, TipoColumna t) {
  switch (t) {
    case TipoColumna.persona:
      return l.cronoTipoPersona;
    case TipoColumna.canal:
      return l.cronoTipoCanal;
    case TipoColumna.siNo:
      return l.cronoTipoSiNo;
    case TipoColumna.texto:
      return l.cronoTipoTexto;
    case TipoColumna.numero:
      return l.cronoTipoNumero;
    case TipoColumna.hora:
      return l.cronoTipoHora;
    case TipoColumna.lista:
      return l.cronoTipoLista;
  }
}

String _textoAviso(AppLocalizations l, AvisoCronograma a) {
  switch (a.tipo) {
    case TipoAviso.personaRepetida:
      return l.cronoAvisoPersonaRepetida(a.detalle);
    case TipoAviso.canalRepetido:
      return l.cronoAvisoCanalRepetido(a.detalle);
    case TipoAviso.filaSinPersona:
      return l.cronoAvisoFilaSinPersona;
  }
}

/// Lista de los grupos de la persona (menú de inicio, con cuenta).
class GruposScreen extends StatefulWidget {
  const GruposScreen({super.key});

  @override
  State<GruposScreen> createState() => _GruposScreenState();
}

class _GruposScreenState extends State<GruposScreen> {
  late Future<List<GrupoCronograma>> _futuro = GruposService.cargarMisGrupos();

  @override
  void initState() {
    super.initState();
    EstadisticasService.evento('cronograma_abierto');
  }

  void _recargar() {
    setState(() {
      _futuro = GruposService.cargarMisGrupos();
    });
  }

  Future<void> _crear() async {
    final creado = await Navigator.push<bool>(
        context, MaterialPageRoute(builder: (_) => const CrearGrupoScreen()));
    if (creado == true) _recargar();
  }

  Future<void> _abrir(GrupoCronograma g) async {
    await Navigator.push(context,
        MaterialPageRoute(builder: (_) => GrupoScreen(grupoInicial: g)));
    if (mounted) _recargar();
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final uid = AuthService.currentUser?.uid ?? '';
    final correo = GruposService.correoActual;
    return Scaffold(
      appBar: AppBarAtras(
          title: Text(l.cronograma),
          actions: const [BotonAyuda(ayudaCronogramaLista)]),
      floatingActionButton: GruposService.hayCuentaReal
          ? FloatingActionButton.extended(
              onPressed: _crear,
              icon: const Icon(Icons.add),
              label: Text(l.cronoCrearGrupo))
          : null,
      body: SafeArea(
        child: !GruposService.hayCuentaReal
            ? Center(
                child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Text(l.cronoSoloCuentaReal,
                        textAlign: TextAlign.center)))
            : FutureBuilder<List<GrupoCronograma>>(
                future: _futuro,
                builder: (context, snap) {
                  if (snap.connectionState != ConnectionState.done) {
                    return const Center(child: CircularProgressIndicator());
                  }
                  // Cuenta con correo y contraseña sin verificar: no puede ver
                  // los cronogramas donde la agregaron hasta verificarlo.
                  if (AuthService.correoSinVerificar) {
                    final propios = snap.data ?? const <GrupoCronograma>[];
                    if (propios.isEmpty) {
                      return _AvisoCorreoSinVerificar(alVerificar: _recargar);
                    }
                  }
                  if (snap.hasError) {
                    return Center(
                        child:
                            Column(mainAxisSize: MainAxisSize.min, children: [
                      Text(l.errorGenerico),
                      const SizedBox(height: 8),
                      OutlinedButton(
                          onPressed: _recargar, child: Text(l.reintentar)),
                    ]));
                  }
                  final grupos = snap.data ?? const [];
                  if (grupos.isEmpty) {
                    return Center(
                        child: Padding(
                            padding: const EdgeInsets.all(24),
                            child: Text(
                                correo == null
                                    ? l.cronoVacio
                                    : l.cronoVacioConCuenta(correo),
                                textAlign: TextAlign.center)));
                  }
                  final lista = RefreshIndicator(
                    onRefresh: () async => _recargar(),
                    child: ListView.separated(
                      padding: rellenoFormulario(context).copyWith(bottom: 96),
                      itemCount: grupos.length,
                      separatorBuilder: (_, __) => const SizedBox(height: 8),
                      itemBuilder: (context, i) {
                        final g = grupos[i];
                        return Card(
                          child: ListTile(
                            leading: const Icon(Icons.groups),
                            title: Text(g.nombre),
                            subtitle: Text(rolEnGrupo(g, l, uid, correo)),
                            trailing: const Icon(Icons.chevron_right),
                            onTap: () => _abrir(g),
                          ),
                        );
                      },
                    ),
                  );
                  if (!AuthService.correoSinVerificar) return lista;
                  return Column(children: [
                    _AvisoCorreoSinVerificar(
                        alVerificar: _recargar, compacto: true),
                    Expanded(child: lista),
                  ]);
                },
              ),
      ),
    );
  }
}

/// Aviso de que falta verificar el correo para ver los cronogramas donde la
/// agregaron (las reglas del servidor lo exigen: así nadie ve los grupos de
/// otra persona registrándose con su correo). Permite reenviar el correo y
/// volver a comprobar.
class _AvisoCorreoSinVerificar extends StatefulWidget {
  final VoidCallback alVerificar;
  final bool compacto;
  const _AvisoCorreoSinVerificar(
      {required this.alVerificar, this.compacto = false});

  @override
  State<_AvisoCorreoSinVerificar> createState() =>
      _AvisoCorreoSinVerificarState();
}

class _AvisoCorreoSinVerificarState extends State<_AvisoCorreoSinVerificar> {
  bool _trabajando = false;

  Future<void> _reenviar() async {
    setState(() => _trabajando = true);
    final ok = await AuthService.enviarVerificacionDeCorreo();
    if (!mounted) return;
    setState(() => _trabajando = false);
    final correo = AuthService.currentUser?.email ?? '';
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text(ok
            ? context.l10n.correoDeVerificacionEnviado(correo)
            : context.l10n.errorGenerico)));
  }

  Future<void> _yaVerifique() async {
    setState(() => _trabajando = true);
    final verificado = await AuthService.refrescarVerificacion();
    if (!mounted) return;
    setState(() => _trabajando = false);
    if (verificado) {
      widget.alVerificar();
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(context.l10n.correoTodaviaSinVerificar)));
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final correo = AuthService.currentUser?.email ?? '';
    final tarjeta = Card(
      margin: widget.compacto
          ? const EdgeInsets.fromLTRB(12, 8, 12, 0)
          : EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(children: [
              Icon(Icons.mark_email_unread_outlined, color: context.acento),
              const SizedBox(width: 8),
              Expanded(
                child: Text(l.verificaTuCorreo,
                    style: const TextStyle(
                        fontWeight: FontWeight.bold, fontSize: 16)),
              ),
            ]),
            const SizedBox(height: 8),
            Text(l.verificaTuCorreoDetalle(correo)),
            const SizedBox(height: 12),
            Wrap(spacing: 8, runSpacing: 8, children: [
              FilledButton(
                  onPressed: _trabajando ? null : _yaVerifique,
                  child: Text(l.yaLoVerifique)),
              OutlinedButton(
                  onPressed: _trabajando ? null : _reenviar,
                  child: Text(l.reenviarCorreo)),
            ]),
          ],
        ),
      ),
    );
    if (widget.compacto) return tarjeta;
    return Center(
        child: SingleChildScrollView(
            padding: const EdgeInsets.all(24), child: tarjeta));
  }
}

/// Entra con Google y, si es una cuenta nueva, pide completar el perfil.
Future<void> entrarConGoogle(BuildContext context) async {
  final credential = await AuthService.signInWithGoogle();
  final user = credential.user;
  if (user == null) return;
  final perfil = await UsuarioService.obtenerPerfil(user.uid);
  if (perfil == null && context.mounted) {
    await _completarPerfilGoogle(context, user);
  }
}

Future<void> _completarPerfilGoogle(BuildContext context, User user) async {
  final nombreController = TextEditingController(text: user.displayName ?? '');

  final rolController = TextEditingController();

  final formKey = GlobalKey<FormState>();

  await showDialog<void>(
    context: context,
    barrierDismissible: false,
    builder: (context) => AlertDialog(
      scrollable: true,
      title: Text(context.l10n.completaTuPerfil),
      content: Form(
        key: formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextFormField(
              controller: nombreController,
              decoration: InputDecoration(labelText: context.l10n.tuNombre),
              validator: (v) => (v == null || v.trim().isEmpty)
                  ? context.l10n.requerido
                  : null,
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: rolController,
              decoration: InputDecoration(
                  labelText: context.l10n.tuRolEjSonidistaGuitarrista),
              validator: (v) => (v == null || v.trim().isEmpty)
                  ? context.l10n.requerido
                  : null,
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () async {
            if (!(formKey.currentState?.validate() ?? false)) return;

            await UsuarioService.guardarPerfil(
              uid: user.uid,
              nombre: nombreController.text.trim(),
              rol: rolController.text.trim(),
              email: user.email,
            );

            await FrasesService.copiarFrasesBaseParaUsuario(user.uid);

            if (context.mounted) Navigator.pop(context);
          },
          child: Text(context.l10n.guardar),
        ),
      ],
    ),
  );
}

/// Primera pantalla con la cuenta ya lista; si la persona venía de un enlace o
/// un QR de sala, se sigue hacia esa sala.
void irAlInicioConCuenta(NavigatorState nav) {
  nav.pushAndRemoveUntil(
    MaterialPageRoute(builder: (_) => const IngressMenuScreen()),
    (route) => false,
  );
  final sala = AuthService.salaPendiente;
  if (sala != null) {
    AuthService.salaPendiente = null;
    nav.push(MaterialPageRoute(
        builder: (_) => UnirmeSalaScreen(codigoInicial: sala)));
  }
  InvitacionPendiente.abrirSiHay(pantallaNueva: true);
}

/// Quien se registró con correo y contraseña no entra a la app hasta verificar
/// el correo. Desde acá puede comprobarlo, pedir otro envío, entrar con Google
/// (si es un Gmail) o salir para usar otro correo. Al volver a la app desde el
/// mail se comprueba sola.
///
/// Los parámetros son para las pruebas; sin ellos usa la cuenta real.
class VerificarCorreoScreen extends StatefulWidget {
  final String? correo;
  final Future<bool> Function()? comprobar;
  final Future<bool> Function()? reenviar;
  final Future<bool> Function()? enviarSiHaceFalta;
  final Future<void> Function(BuildContext)? conGoogle;
  final Future<void> Function()? salir;
  final void Function(BuildContext)? alEntrar;

  const VerificarCorreoScreen({
    super.key,
    this.correo,
    this.comprobar,
    this.reenviar,
    this.enviarSiHaceFalta,
    this.conGoogle,
    this.salir,
    this.alEntrar,
  });

  @override
  State<VerificarCorreoScreen> createState() => _VerificarCorreoScreenState();
}

class _VerificarCorreoScreenState extends State<VerificarCorreoScreen>
    with WidgetsBindingObserver {
  bool _trabajando = false;
  bool _entro = false;

  String get _correo => widget.correo ?? AuthService.currentUser?.email ?? '';

  bool get _esGmail {
    final c = _correo.toLowerCase();
    return c.endsWith('@gmail.com') || c.endsWith('@googlemail.com');
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      final enviar =
          widget.enviarSiHaceFalta ?? AuthService.enviarVerificacionSiHaceFalta;
      if (!await enviar() && mounted) _avisar(context.l10n.errorGenerico);
    });
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed && !_trabajando) {
      _comprobar(avisarSiFalta: false);
    }
  }

  void _avisar(String texto) => ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(texto)));

  void _entrar() {
    if (_entro) return;
    _entro = true;
    final alEntrar = widget.alEntrar;
    if (alEntrar != null) return alEntrar(context);
    final nav = Navigator.of(context);
    if (AuthService.salaPendiente != null) {
      irAlInicioConCuenta(nav);
    } else {
      // El arranque retoma una sala guardada, si la había.
      nav.pushAndRemoveUntil(
          MaterialPageRoute(builder: (_) => const SplashScreen()),
          (route) => false);
    }
  }

  Future<void> _ocupado(Future<void> Function() tarea) async {
    if (_trabajando) return;
    setState(() => _trabajando = true);
    try {
      await tarea();
    } catch (e) {
      if (mounted) _avisar(AuthService.mensajeError(e));
    } finally {
      if (mounted) setState(() => _trabajando = false);
    }
  }

  Future<void> _comprobar({bool avisarSiFalta = true}) => _ocupado(() async {
        final verificado =
            await (widget.comprobar ?? AuthService.refrescarVerificacion)();
        if (!mounted) return;
        if (verificado) {
          _entrar();
        } else if (avisarSiFalta) {
          _avisar(context.l10n.correoTodaviaSinVerificar);
        }
      });

  Future<void> _reenviar() => _ocupado(() async {
        final ok =
            await (widget.reenviar ?? AuthService.enviarVerificacionDeCorreo)();
        if (!mounted) return;
        _avisar(ok
            ? context.l10n.correoDeVerificacionEnviado(_correo)
            : context.l10n.errorGenerico);
      });

  Future<void> _google() => _ocupado(() async {
        await (widget.conGoogle ?? entrarConGoogle)(context);
        if (!mounted) return;
        final verificado =
            await (widget.comprobar ?? AuthService.refrescarVerificacion)();
        if (verificado && mounted) _entrar();
      });

  Future<void> _otroCorreo() => _ocupado(() async {
        final salir = widget.salir;
        if (salir != null) return salir();
        final nav = Navigator.of(context);
        await AuthService.signOut();
        await borrarSesionDeSala();
        nav.pushAndRemoveUntil(
            MaterialPageRoute(builder: (_) => const BienvenidaScreen()),
            (route) => false);
      });

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Icon(Icons.mark_email_unread_outlined,
                      size: 48, color: context.acento),
                  const SizedBox(height: 12),
                  Text(l.verificaTuCorreo,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                          fontWeight: FontWeight.bold, fontSize: 20)),
                  const SizedBox(height: 12),
                  Text(l.verificarParaEntrar(_correo),
                      textAlign: TextAlign.center),
                  const SizedBox(height: 8),
                  Text(l.siNoLoVesSpam, textAlign: TextAlign.center),
                  const SizedBox(height: 20),
                  // Con borde y no relleno: en la paleta "escenario" el texto
                  // blanco sobre celeste no alcanza el contraste.
                  OutlinedButton(
                      onPressed: _trabajando ? null : _comprobar,
                      child: Text(l.yaLoVerifique,
                          style: const TextStyle(fontWeight: FontWeight.bold))),
                  const SizedBox(height: 8),
                  OutlinedButton(
                      onPressed: _trabajando ? null : _reenviar,
                      child: Text(l.reenviarCorreo)),
                  if (_esGmail) ...[
                    const SizedBox(height: 8),
                    OutlinedButton(
                        onPressed: _trabajando ? null : _google,
                        child: Text(l.continuarConGoogle)),
                  ],
                  const SizedBox(height: 16),
                  TextButton(
                      onPressed: _trabajando ? null : _otroCorreo,
                      style: TextButton.styleFrom(
                          foregroundColor:
                              Theme.of(context).colorScheme.onSurface),
                      child: Text(l.usarOtroCorreo,
                          style: const TextStyle(
                              decoration: TextDecoration.underline))),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class CrearGrupoScreen extends StatefulWidget {
  const CrearGrupoScreen({super.key});

  @override
  State<CrearGrupoScreen> createState() => _CrearGrupoScreenState();
}

class _CrearGrupoScreenState extends State<CrearGrupoScreen> {
  final _nombre = TextEditingController();
  String _plantilla = 'banda';
  bool _creando = false;

  @override
  void dispose() {
    _nombre.dispose();
    super.dispose();
  }

  Future<void> _crear() async {
    final l = context.l10n;
    if (_nombre.text.trim().isEmpty) return;
    setState(() => _creando = true);
    try {
      await GruposService.crearGrupo(
          nombre: _nombre.text, columnas: plantillaColumnas(_plantilla, l));
      if (mounted) Navigator.pop(context, true);
    } catch (e) {
      if (mounted) _falloCrono(context, e);
      if (mounted) setState(() => _creando = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final plantillas = {
      'banda': l.cronoPlantillaBanda,
      'iglesia': l.cronoPlantillaIglesia,
      'equipo': l.cronoPlantillaEquipo,
      'blanco': l.cronoPlantillaBlanco,
    };
    return Scaffold(
      appBar: AppBarAtras(title: Text(l.cronoCrearGrupo)),
      body: SafeArea(
        child: ListView(
          padding: rellenoFormulario(context),
          children: [
            TextField(
              controller: _nombre,
              maxLength: 80,
              textCapitalization: TextCapitalization.sentences,
              decoration: InputDecoration(labelText: l.cronoNombreGrupo),
            ),
            const SizedBox(height: 16),
            Text(l.cronoPlantilla),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final e in plantillas.entries)
                  ChoiceChip(
                    label: Text(e.value),
                    selected: _plantilla == e.key,
                    onSelected: (_) => setState(() => _plantilla = e.key),
                  ),
              ],
            ),
            const SizedBox(height: 8),
            Text(l.cronoPlantillaAyuda,
                style: Theme.of(context).textTheme.bodySmall),
            const SizedBox(height: 24),
            FilledButton(
              onPressed: _creando ? null : _crear,
              child: Text(l.cronoCrearGrupo),
            ),
          ],
        ),
      ),
    );
  }
}

/// Un grupo: el mes (todos), los integrantes y los ajustes (solo quien edita).
class GrupoScreen extends StatefulWidget {
  final GrupoCronograma grupoInicial;

  /// El mes con el que abre (al entrar desde un aviso).
  final DateTime? mesInicial;

  /// La fecha cuyo cambio se quiere ver (al tocar el aviso).
  final String? fechaResaltada;
  const GrupoScreen(
      {super.key,
      required this.grupoInicial,
      this.mesInicial,
      this.fechaResaltada});

  @override
  State<GrupoScreen> createState() => _GrupoScreenState();
}

class _GrupoScreenState extends State<GrupoScreen> {
  late GrupoCronograma _grupo = widget.grupoInicial;
  List<IntegranteGrupo> _integrantes = const [];
  String? _miIntegrante;
  bool _cargando = true;
  Object? _error;

  String get _uid => AuthService.currentUser?.uid ?? '';
  bool get _puedeEditar => _grupo.puedeEditar(_uid, GruposService.correoActual);

  @override
  void initState() {
    super.initState();
    AvisosService.activar();
    _cargar();
  }

  Future<void> _cargar() async {
    try {
      final g = await GruposService.cargarGrupo(widget.grupoInicial.id);
      if (g != null) _grupo = g;
      final ints = await GruposService.cargarIntegrantes(_grupo.id,
          conCorreos: _puedeEditar);
      final yo = await GruposService.miIntegrante(_grupo.id);
      if (!mounted) return;
      setState(() {
        _integrantes = ints;
        _miIntegrante = yo;
        _cargando = false;
        _error = null;
      });
    } catch (e) {
      debugPrint('Cronograma: $e');
      if (mounted) {
        setState(() {
          _cargando = false;
          _error = e;
        });
      }
    }
  }

  Future<void> _salir() async {
    final l = context.l10n;
    if (!await _confirmarCrono(context, l.cronoConfirmarSalir,
        boton: l.cronoSalirGrupo)) {
      return;
    }
    try {
      await GruposService.salirDelGrupo(_grupo.id);
      if (mounted) Navigator.pop(context);
    } catch (e) {
      if (mounted) _falloCrono(context, e);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    if (_cargando) {
      return Scaffold(
          appBar: AppBarAtras(title: Text(_grupo.nombre)),
          body: const Center(child: CircularProgressIndicator()));
    }
    if (_error != null) {
      return Scaffold(
        appBar: AppBarAtras(title: Text(_grupo.nombre)),
        body: Center(
            child: Column(mainAxisSize: MainAxisSize.min, children: [
          Text(l.errorGenerico),
          const SizedBox(height: 8),
          OutlinedButton(
              onPressed: () {
                setState(() {
                  _cargando = true;
                  _error = null;
                });
                _cargar();
              },
              child: Text(l.reintentar)),
        ])),
      );
    }
    final editor = _puedeEditar;
    final pestanas = <Tab>[
      Tab(text: l.cronoTabMes),
      if (editor) Tab(text: l.cronoTabIntegrantes),
      if (editor) Tab(text: l.cronoTabAjustes),
    ];
    return DefaultTabController(
      length: pestanas.length,
      child: Scaffold(
        appBar: AppBarAtras(
          title: Text(_grupo.nombre),
          actions: [
            const BotonAyuda(ayudaGrupo),
            if (!editor)
              IconButton(
                  tooltip: l.cronoSalirGrupo,
                  icon: const Icon(Icons.logout),
                  onPressed: _salir),
          ],
          bottom: pestanas.length > 1 ? TabBar(tabs: pestanas) : null,
        ),
        body: TabBarView(
          children: [
            _MesCronograma(
              grupo: _grupo,
              integrantes: _integrantes,
              miIntegrante: _miIntegrante,
              puedeEditar: editor,
              mesInicial: widget.mesInicial,
              fechaResaltada: widget.fechaResaltada,
            ),
            if (editor)
              _IntegrantesTab(
                grupo: _grupo,
                integrantes: _integrantes,
                alCambiar: _cargar,
              ),
            if (editor)
              _AjustesTab(
                grupo: _grupo,
                integrantes: _integrantes,
                esDueno: _grupo.esDueno(_uid),
                alCambiar: _cargar,
                alEliminar: () {
                  if (mounted) Navigator.pop(context);
                },
              ),
          ],
        ),
      ),
    );
  }
}

/// Dónde se recuerda si el mes se ve compacto o con detalle.
const String kClaveCronoCompacto = 'crono_vista_compacta';

/// Si el visor de cifrado muestra los colores invertidos (fondo negro y letras
/// blancas). Por defecto: fondo blanco y letras negras.
const String kClaveCifradoInvertido = 'cifrado_colores_invertidos';

class _MesCronograma extends StatefulWidget {
  final GrupoCronograma grupo;
  final List<IntegranteGrupo> integrantes;
  final String? miIntegrante;
  final bool puedeEditar;
  final DateTime? mesInicial;
  final String? fechaResaltada;
  const _MesCronograma({
    this.mesInicial,
    this.fechaResaltada,
    required this.grupo,
    required this.integrantes,
    required this.miIntegrante,
    required this.puedeEditar,
  });

  @override
  State<_MesCronograma> createState() => _MesCronogramaState();
}

class _MesCronogramaState extends State<_MesCronograma> {
  late DateTime _mes = widget.mesInicial ??
      DateTime(DateTime.now().year, DateTime.now().month, 1);
  late Stream<List<ReunionCronograma>> _stream = _abrirStream();

  /// Cambios ya vistos al entrar (null mientras se leen): los que se muestran
  /// ahora se guardan como vistos, pero quedan a la vista hasta salir.
  Set<String>? _vistosAlEntrar;
  final Set<String> _anotados = {};
  bool _avisando = false;

  Future<void> _avisarListo() async {
    final l = context.l10n;
    final mes = MaterialLocalizations.of(context).formatMonthYear(_mes);
    if (!await _confirmarCrono(context, l.cronoAvisarListoConfirmar(mes),
        boton: l.cronoAvisar)) {
      return;
    }
    if (!mounted) return;
    final mensajero = ScaffoldMessenger.of(context);
    setState(() => _avisando = true);
    final texto = await avisarDesdeLaApp(
        l: l,
        grupoId: widget.grupo.id,
        tipo: 'listo',
        mes: fechaIso(_mes).substring(0, 7),
        integrantes: widget.integrantes);
    mensajero.showSnackBar(SnackBar(content: Text(texto)));
    if (mounted) setState(() => _avisando = false);
  }

  /// La tarjeta de "cambió tal fecha", para quien figura en ella.
  Widget _tarjetaCambio(BuildContext context, ReunionCronograma r,
      Map<String, String> nombres, String? colPersona) {
    final l = context.l10n;
    final f = fechaDesdeIso(r.fecha);
    final dia = f == null
        ? r.fecha
        : MaterialLocalizations.of(context).formatMediumDate(f);
    final color = Theme.of(context).colorScheme.tertiary;
    return Card(
      color: color.withValues(alpha: 0.14),
      shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
          side: BorderSide(color: color)),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(children: [
              Icon(Icons.update, size: 18, color: color),
              const SizedBox(width: 6),
              Expanded(
                  child: Text(l.cronoCambio(dia),
                      style: Theme.of(context).textTheme.titleSmall)),
            ]),
            const SizedBox(height: 4),
            for (final fila in r.filas)
              if (colPersona != null &&
                  nombres[fila.valores[colPersona]] != null)
                Text(r.cambio!.sumados.contains(fila.valores[colPersona])
                    ? '${nombres[fila.valores[colPersona]]} · ${l.cronoSeSumo}'
                    : nombres[fila.valores[colPersona]]!),
          ],
        ),
      ),
    );
  }

  bool _soloMio = false;
  bool _compacto = true;
  bool _fabExtendido = true;

  /// Si todas las fechas del mes que se ve son "solo participantes" (para que
  /// una fecha nueva arranque igual).
  bool _mesRestringido = false;
  bool _mesConFechas = false;

  Future<void> _restringirMes(bool valor) async {
    try {
      await GruposService.guardarSoloDelMes(
          widget.grupo.id, _mes.year, _mes.month, valor);
    } catch (e) {
      if (mounted) _falloCrono(context, e);
    }
  }

  @override
  void initState() {
    super.initState();
    _cargarVista();
    leerCambiosVistos().then((v) {
      if (mounted) setState(() => _vistosAlEntrar = v);
    });
  }

  Future<void> _cargarVista() async {
    try {
      final p = await SharedPreferences.getInstance();
      final v = p.getBool(kClaveCronoCompacto);
      if (v != null && mounted) setState(() => _compacto = v);
    } catch (_) {}
  }

  Future<void> _alternarVista() async {
    setState(() => _compacto = !_compacto);
    try {
      final p = await SharedPreferences.getInstance();
      await p.setBool(kClaveCronoCompacto, _compacto);
    } catch (_) {}
  }

  Stream<List<ReunionCronograma>> _abrirStream() =>
      GruposService.streamReunionesDelMes(
          widget.grupo.id, _mes.year, _mes.month);

  void _cambiarMes(int delta) {
    setState(() {
      _mes = DateTime(_mes.year, _mes.month + delta, 1);
      _stream = _abrirStream();
    });
  }

  Future<void> _editar(ReunionCronograma? r) async {
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => ReunionEditorScreen(
          grupo: widget.grupo,
          integrantes: widget.integrantes,
          reunion: r,
          fechaInicial: r != null
              ? (fechaDesdeIso(r.fecha) ?? _mes)
              : DateTime(
                  _mes.year, _mes.month, DateTime.now().day.clamp(1, 28)),
          soloDelMesInicial: _mesRestringido,
        ),
      ),
    );
  }

  /// Una fecha "solo participantes" vista por quien no figura en ella: se ve
  /// que hay reunión (día y tipo), pero no se puede abrir ni ver quién va.
  Widget _tarjetaBloqueada(BuildContext context, ReunionCronograma r,
      DateTime? f, String nombreTipo, Color colorTipo) {
    final l = context.l10n;
    final ml = MaterialLocalizations.of(context);
    return Card(
      color: Theme.of(context)
          .colorScheme
          .surfaceContainerHighest
          .withValues(alpha: 0.4),
      child: InkWell(
        onTap: () => ScaffoldMessenger.of(context)
          ..clearSnackBars()
          ..showSnackBar(
              SnackBar(content: Text(l.cronoFechaSoloParticipantes))),
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Row(children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Wrap(
                    crossAxisAlignment: WrapCrossAlignment.center,
                    spacing: 8,
                    runSpacing: 4,
                    children: [
                      Text(f != null ? ml.formatMediumDate(f) : r.fecha,
                          style: Theme.of(context).textTheme.titleSmall),
                      if (nombreTipo.isNotEmpty)
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 8, vertical: 2),
                          decoration: BoxDecoration(
                            color: colorTipo.withValues(alpha: 0.2),
                            border: Border.all(color: colorTipo),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Text(nombreTipo,
                              style: Theme.of(context).textTheme.labelSmall),
                        ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(l.cronoFechaSoloParticipantes,
                      style: TextStyle(
                          fontSize: 12,
                          color:
                              Theme.of(context).colorScheme.onSurfaceVariant)),
                ],
              ),
            ),
            Icon(Icons.lock_outline,
                color: Theme.of(context).colorScheme.onSurfaceVariant),
          ]),
        ),
      ),
    );
  }

  Widget _pastillaPersona(BuildContext context, String texto, bool esMia) {
    final color =
        esMia ? context.acento : Theme.of(context).colorScheme.onSurface;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.10),
        border: Border.all(color: color.withValues(alpha: esMia ? 0.9 : 0.25)),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Text(texto,
          style: TextStyle(
              fontWeight: esMia ? FontWeight.w700 : FontWeight.w500,
              color: esMia ? color : null)),
    );
  }

  List<Widget> _filas(BuildContext context, ReunionCronograma r) {
    final g = widget.grupo;
    final colPersona = columnaDePersona(g.columnas);
    final nombres = {for (final i in widget.integrantes) i.id: i.nombre};
    final ver = [
      for (final c in g.columnas)
        if (c.visible || widget.puedeEditar) c
    ];
    return [
      for (final f in r.filas)
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 3),
          child: Wrap(
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 6,
            runSpacing: 4,
            children: [
              if (colPersona != null)
                Text(
                  nombres[f.valores[colPersona]] ?? '—',
                  style: TextStyle(
                    fontWeight: f.valores[colPersona] == widget.miIntegrante &&
                            widget.miIntegrante != null
                        ? FontWeight.w700
                        : FontWeight.w500,
                    color: f.valores[colPersona] == widget.miIntegrante &&
                            widget.miIntegrante != null
                        ? context.acento
                        : null,
                  ),
                ),
              for (final c in ver)
                if (c.tipo != TipoColumna.persona &&
                    valorComoTexto(c, f.valores[c.id]).isNotEmpty)
                  Chip(
                    visualDensity: VisualDensity.compact,
                    avatar: c.tipo == TipoColumna.siNo
                        ? const Icon(Icons.star, size: 16)
                        : null,
                    label: Text(c.tipo == TipoColumna.canal
                        ? '${c.nombre} ${valorComoTexto(c, f.valores[c.id])}'
                        : c.tipo == TipoColumna.siNo ||
                                c.tipo == TipoColumna.lista
                            ? valorComoTexto(c, f.valores[c.id])
                            : '${c.nombre}: ${valorComoTexto(c, f.valores[c.id])}'),
                  ),
            ],
          ),
        ),
    ];
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final ml = MaterialLocalizations.of(context);
    final g = widget.grupo;
    return Scaffold(
      floatingActionButton: !widget.puedeEditar
          ? null
          : _fabExtendido
              ? FloatingActionButton.extended(
                  onPressed: () => _editar(null),
                  icon: const Icon(Icons.add),
                  label: Text(l.cronoAgregarFecha))
              : FloatingActionButton(
                  tooltip: l.cronoAgregarFecha,
                  onPressed: () => _editar(null),
                  child: const Icon(Icons.add)),
      body: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              IconButton(
                  tooltip: ml.previousMonthTooltip,
                  icon: const Icon(Icons.chevron_left),
                  onPressed: () => _cambiarMes(-1)),
              // El mes y el año bien grandes; si en una pantalla muy angosta no
              // entran, se achican en vez de desbordar.
              Flexible(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(ml.formatMonthYear(_mes),
                      style: Theme.of(context)
                          .textTheme
                          .headlineSmall
                          ?.copyWith(fontWeight: FontWeight.bold)),
                ),
              ),
              IconButton(
                  tooltip: ml.nextMonthTooltip,
                  icon: const Icon(Icons.chevron_right),
                  onPressed: () => _cambiarMes(1)),
            ],
          ),
          if (g.aviso.trim().isNotEmpty)
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 0, 12, 8),
              child: Container(
                width: double.infinity,
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: context.acento.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(g.aviso.trim()),
              ),
            ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: Row(children: [
              ChoiceChip(
                  label: Text(l.cronoTodoElMes),
                  selected: !_soloMio,
                  onSelected: (_) => setState(() => _soloMio = false)),
              const SizedBox(width: 8),
              ChoiceChip(
                  label: Text(l.cronoSoloLoMio),
                  selected: _soloMio,
                  onSelected: (_) => setState(() => _soloMio = true)),
              const Spacer(),
              IconButton(
                  tooltip: _compacto ? l.cronoVerDetalle : l.cronoVerCompacto,
                  icon: Icon(_compacto
                      ? Icons.view_agenda_outlined
                      : Icons.view_headline),
                  onPressed: _alternarVista),
            ]),
          ),
          if (widget.puedeEditar)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12),
              child: SwitchListTile(
                dense: true,
                contentPadding: EdgeInsets.zero,
                secondary: const Icon(Icons.lock_outline),
                title: Text(l.cronoMesSoloParticipantes),
                subtitle: Text(l.cronoMesSoloParticipantesAyuda),
                value: _mesRestringido,
                onChanged: _mesConFechas ? _restringirMes : null,
              ),
            ),
          if (widget.puedeEditar &&
              _mesConFechas &&
              !_mes.isBefore(
                  DateTime(DateTime.now().year, DateTime.now().month, 1)))
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 0, 12, 4),
              child: SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  icon: const Icon(Icons.notifications_active_outlined),
                  label: Text(l.cronoAvisarListo),
                  onPressed: _avisando ? null : _avisarListo,
                ),
              ),
            ),
          Expanded(
            child: StreamBuilder<List<ReunionCronograma>>(
              stream: _stream,
              builder: (context, snap) {
                if (snap.hasError) {
                  return Center(child: Text(l.errorGenerico));
                }
                if (!snap.hasData) {
                  return const Center(child: CircularProgressIndicator());
                }
                var lista = snap.data!;
                final delMes = lista;
                if (mesBloqueadoPara(delMes,
                    puedeEditar: widget.puedeEditar,
                    colPersona: columnaDePersona(g.columnas),
                    miIntegrante: widget.miIntegrante)) {
                  return Center(
                    child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.lock_outline,
                              size: 40,
                              color: Theme.of(context)
                                  .colorScheme
                                  .onSurfaceVariant),
                          const SizedBox(height: 12),
                          Text(l.cronoMesBloqueado,
                              textAlign: TextAlign.center),
                        ],
                      ),
                    ),
                  );
                }
                final restringido = mesSoloDelMes(delMes);
                final conFechas = delMes.isNotEmpty;
                if (restringido != _mesRestringido ||
                    conFechas != _mesConFechas) {
                  WidgetsBinding.instance.addPostFrameCallback((_) {
                    if (mounted) {
                      setState(() {
                        _mesRestringido = restringido;
                        _mesConFechas = conFechas;
                      });
                    }
                  });
                }
                if (_soloMio) {
                  if (widget.miIntegrante == null) {
                    return Center(
                        child: Padding(
                            padding: const EdgeInsets.all(24),
                            child: Text(l.cronoNoSosIntegrante,
                                textAlign: TextAlign.center)));
                  }
                  lista = soloLasDe(lista, g.columnas, widget.miIntegrante!);
                }
                if (lista.isEmpty) {
                  return Center(
                      child: Text(_soloMio
                          ? l.cronoSinFechasTuyas
                          : l.cronoSinReuniones));
                }
                final indiceTipo = {
                  for (var k = 0; k < g.tipos.length; k++) g.tipos[k].id: k
                };
                final nombresTipo = {for (final t in g.tipos) t.id: t.nombre};
                final nombresPersona = {
                  for (final p in widget.integrantes) p.id: p.nombre
                };
                final verCols = [
                  for (final c in g.columnas)
                    if (c.visible || widget.puedeEditar) c
                ];
                final colPersona = columnaDePersona(g.columnas);
                final vistos = _vistosAlEntrar;
                final cambios = vistos == null
                    ? const <ReunionCronograma>[]
                    : cambiosSinVer(delMes,
                        colPersona: colPersona,
                        miIntegrante: widget.miIntegrante,
                        miUid: AuthService.currentUser?.uid ?? '',
                        vistos: vistos,
                        hoy: DateTime.now(),
                        pedida: widget.fechaResaltada);
                final nuevos = [
                  for (final r in cambios)
                    if (_anotados.add(claveDeCambio(r))) claveDeCambio(r)
                ];
                if (nuevos.isNotEmpty) marcarCambiosVistos(nuevos);
                return NotificationListener<UserScrollNotification>(
                  onNotification: (n) {
                    // Al terminar el gesto llega "idle": no cambia el botón.
                    if (n.direction == ScrollDirection.idle) return false;
                    final ext = n.direction != ScrollDirection.reverse;
                    if (ext != _fabExtendido) {
                      setState(() => _fabExtendido = ext);
                    }
                    return false;
                  },
                  child: ListView.builder(
                    padding: const EdgeInsets.fromLTRB(12, 8, 12, 96),
                    itemCount: cambios.length + lista.length,
                    itemBuilder: (context, i) {
                      if (i < cambios.length) {
                        return _tarjetaCambio(
                            context, cambios[i], nombresPersona, colPersona);
                      }
                      final r = lista[i - cambios.length];
                      final f = fechaDesdeIso(r.fecha);
                      final nombreTipo = nombresTipo[r.tipoId] ?? '';
                      final colorTipo = colorDeTipo(indiceTipo[r.tipoId] ?? 0);
                      if (!puedeAbrirReunion(r,
                          puedeEditar: widget.puedeEditar,
                          colPersona: colPersona,
                          miIntegrante: widget.miIntegrante)) {
                        return _tarjetaBloqueada(
                            context, r, f, nombreTipo, colorTipo);
                      }
                      return Card(
                        child: InkWell(
                          onTap: widget.puedeEditar ? () => _editar(r) : null,
                          child: Padding(
                            padding: const EdgeInsets.all(12),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(children: [
                                  Expanded(
                                      child: Wrap(
                                    crossAxisAlignment:
                                        WrapCrossAlignment.center,
                                    spacing: 8,
                                    runSpacing: 4,
                                    children: [
                                      Text(
                                          f != null
                                              ? ml.formatMediumDate(f)
                                              : r.fecha,
                                          style: Theme.of(context)
                                              .textTheme
                                              .titleSmall),
                                      if (r.soloParticipantes)
                                        Tooltip(
                                          message: l.cronoSoloParticipantes,
                                          child: const Icon(Icons.lock_outline,
                                              size: 16),
                                        ),
                                      if (nombreTipo.isNotEmpty)
                                        Container(
                                          padding: const EdgeInsets.symmetric(
                                              horizontal: 8, vertical: 2),
                                          decoration: BoxDecoration(
                                            color: colorTipo.withValues(
                                                alpha: 0.2),
                                            border:
                                                Border.all(color: colorTipo),
                                            borderRadius:
                                                BorderRadius.circular(10),
                                          ),
                                          child: Text(nombreTipo,
                                              style: Theme.of(context)
                                                  .textTheme
                                                  .labelSmall),
                                        ),
                                    ],
                                  )),
                                  if (widget.puedeEditar)
                                    const Icon(Icons.edit, size: 18),
                                ]),
                                if (r.nota.isNotEmpty)
                                  Padding(
                                    padding: const EdgeInsets.only(top: 2),
                                    child: Text(r.nota,
                                        style: Theme.of(context)
                                            .textTheme
                                            .bodySmall),
                                  ),
                                const SizedBox(height: 6),
                                if (_compacto)
                                  Wrap(spacing: 6, runSpacing: 6, children: [
                                    for (final fila in r.filas)
                                      _pastillaPersona(
                                        context,
                                        resumenFila(
                                            verCols, nombresPersona, fila),
                                        widget.miIntegrante != null &&
                                            colPersona != null &&
                                            fila.valores[colPersona] ==
                                                widget.miIntegrante,
                                      ),
                                  ])
                                else
                                  ..._filas(context, r),
                                if (ofreceSalaDeFecha(g, r,
                                    puedeEditar: widget.puedeEditar,
                                    miIntegrante: widget.miIntegrante))
                                  Padding(
                                    padding: const EdgeInsets.only(top: 10),
                                    child: SizedBox(
                                      width: double.infinity,
                                      child: OutlinedButton.icon(
                                        icon: const Icon(Icons.login),
                                        label: Text(l.cronoEntrarSala),
                                        onPressed: () => abrirSalaDeFecha(
                                            context,
                                            SalaDeFecha.de(
                                                context,
                                                g,
                                                r,
                                                nombresPersona,
                                                widget.miIntegrante)),
                                      ),
                                    ),
                                  ),
                              ],
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
