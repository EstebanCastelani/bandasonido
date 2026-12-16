// Cronograma: invitación por enlace. Parte de main.dart (ver su lista de `part`).
part of '../main.dart';

enum EstadoInvitacion {
  sinCuenta,
  sinVerificar,
  inactiva,
  yaEsParte,
  enviada,
  puedePedir
}

class DatosDeInvitacion {
  final EstadoInvitacion estado;
  final String grupoId;
  final String nombreGrupo;
  final String correo;
  final String nombre;
  const DatosDeInvitacion(this.estado,
      {this.grupoId = '',
      this.nombreGrupo = '',
      this.correo = '',
      this.nombre = ''});
}

class SolicitudDeIngreso {
  final String id;
  final String nombre;
  final String correo;
  const SolicitudDeIngreso(
      {required this.id, required this.nombre, required this.correo});
}

/// A quién de la lista corresponde probablemente un pedido: quien ya tiene ese
/// correo; si no, alguien sin correo con el mismo nombre (o el mismo primer
/// nombre, si es la única persona así). Null: integrante nuevo.
IntegranteGrupo? integranteSugerido(
    SolicitudDeIngreso s, List<IntegranteGrupo> integrantes) {
  for (final i in integrantes) {
    if (i.correo == s.correo) return i;
  }
  final libres = [
    for (final i in integrantes)
      if (i.correo.isEmpty) i
  ];
  final nombre = _simplificar(s.nombre);
  for (final i in libres) {
    if (_simplificar(i.nombre) == nombre) return i;
  }
  final primero = nombre.split(' ').first;
  final parecidos = [
    for (final i in libres)
      if (_simplificar(i.nombre).split(' ').first == primero) i
  ];
  return parecidos.length == 1 ? parecidos.first : null;
}

/// Lo que ve quien abre un enlace de invitación. Los parámetros opcionales son
/// para las pruebas; sin ellos usa la cuenta real.
class InvitacionScreen extends StatefulWidget {
  final String codigo;
  final Future<DatosDeInvitacion> Function()? consultar;
  final Future<void> Function(String grupoId, String nombre)? pedir;
  const InvitacionScreen(
      {super.key, required this.codigo, this.consultar, this.pedir});

  @override
  State<InvitacionScreen> createState() => _InvitacionScreenState();
}

class _InvitacionScreenState extends State<InvitacionScreen> {
  final _nombre = TextEditingController();
  DatosDeInvitacion? _datos;
  bool _fallo = false;
  bool _enviando = false;

  /// Mientras la invitación no se haya podido resolver (cargando, sin red, sin
  /// cuenta o sin verificar) sigue pendiente.
  bool _conservar = true;

  @override
  void initState() {
    super.initState();
    _cargar();
  }

  @override
  void dispose() {
    if (!_conservar) InvitacionPendiente.olvidar();
    _nombre.dispose();
    super.dispose();
  }

  Future<void> _cargar() async {
    setState(() {
      _datos = null;
      _fallo = false;
    });
    try {
      final consultar = widget.consultar ??
          () => GruposService.consultarInvitacion(widget.codigo);
      final d = await consultar();
      if (!mounted) return;
      _nombre.text = d.nombre;
      // Mientras falte la cuenta o la verificación, queda pendiente.
      _conservar = d.estado == EstadoInvitacion.sinCuenta ||
          d.estado == EstadoInvitacion.sinVerificar;
      setState(() => _datos = d);
    } catch (e) {
      debugPrint('Invitación: $e');
      _conservar = true;
      if (mounted) setState(() => _fallo = true);
    }
  }

  Future<void> _pedir() async {
    final d = _datos!;
    if (_nombre.text.trim().isEmpty || _enviando) return;
    setState(() => _enviando = true);
    try {
      final pedir = widget.pedir ??
          (String g, String n) =>
              GruposService.pedirUnirme(g, widget.codigo, n);
      await pedir(d.grupoId, _nombre.text.trim());
      if (!mounted) return;
      setState(() => _datos = DatosDeInvitacion(EstadoInvitacion.enviada,
          nombreGrupo: d.nombreGrupo));
    } catch (e) {
      if (mounted) _falloCrono(context, e);
    } finally {
      if (mounted) setState(() => _enviando = false);
    }
  }

  /// En el navegador de un Android: pasa la invitación a la app instalada.
  Future<void> _abrirEnLaApp() async {
    final web = Uri.parse(enlaceDeInvitacion(widget.codigo));
    await launchUrl(Uri.parse(
        'intent://${web.host}${web.path}?${web.query}#Intent;scheme=https;'
        'package=com.soundcheckpro.app;'
        'S.browser_fallback_url=${Uri.encodeComponent(web.toString())};end'));
  }

  Widget _aviso(IconData icono, String texto,
          [List<Widget> acciones = const []]) =>
      Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Icon(icono, size: 48, color: context.acento),
        const SizedBox(height: 16),
        Text(texto, textAlign: TextAlign.center),
        const SizedBox(height: 24),
        ...acciones,
      ]);

  Widget _contenido(AppLocalizations l) {
    if (_fallo) {
      return _aviso(Icons.cloud_off, l.errorGenerico,
          [OutlinedButton(onPressed: _cargar, child: Text(l.reintentar))]);
    }
    final d = _datos;
    if (d == null) return const Center(child: CircularProgressIndicator());
    switch (d.estado) {
      case EstadoInvitacion.sinCuenta:
        return _aviso(Icons.person_add, l.invNecesitaCuenta, [
          FilledButton(
              onPressed: () => Navigator.push(context,
                  MaterialPageRoute(builder: (_) => const AuthScreen())),
              child: Text(l.invIniciarSesion)),
        ]);
      case EstadoInvitacion.sinVerificar:
        return _aviso(Icons.mark_email_unread, l.invVerificaCorreo,
            [OutlinedButton(onPressed: _cargar, child: Text(l.reintentar))]);
      case EstadoInvitacion.inactiva:
        return _aviso(Icons.link_off, l.invInactiva);
      case EstadoInvitacion.yaEsParte:
        return _aviso(Icons.check_circle_outline, l.invYaSosParte, [
          FilledButton(
              onPressed: () => Navigator.pushReplacement(context,
                  MaterialPageRoute(builder: (_) => const GruposScreen())),
              child: Text(l.invAbrirCronograma)),
        ]);
      case EstadoInvitacion.enviada:
        return _aviso(Icons.hourglass_top, l.invEnviada);
      case EstadoInvitacion.puedePedir:
        return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(l.invTeInvitaron(d.nombreGrupo),
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.titleMedium),
              const SizedBox(height: 20),
              TextFormField(
                initialValue: d.correo,
                readOnly: true,
                enableInteractiveSelection: false,
                decoration: InputDecoration(
                    labelText: l.invTuCorreo,
                    suffixIcon: const Icon(Icons.lock_outline),
                    border: const OutlineInputBorder()),
              ),
              const SizedBox(height: 16),
              TextField(
                controller: _nombre,
                maxLength: 80,
                textCapitalization: TextCapitalization.words,
                decoration: InputDecoration(
                    labelText: l.cronoNombre,
                    border: const OutlineInputBorder()),
              ),
              const SizedBox(height: 8),
              FilledButton(
                  onPressed: _enviando ? null : _pedir,
                  child: Text(l.invPedir)),
              TextButton(
                  onPressed: () => Navigator.maybePop(context),
                  child: Text(l.invAhoraNo)),
            ]);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    return Scaffold(
      appBar: AppBarAtras(title: Text(l.invTitulo)),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: rellenoFormulario(context),
          child: Column(children: [
            _contenido(l),
            if (kIsWeb && defaultTargetPlatform == TargetPlatform.android) ...[
              const SizedBox(height: 24),
              OutlinedButton.icon(
                  icon: const Icon(Icons.open_in_new),
                  label: Text(l.invAbrirEnApp),
                  onPressed: _abrirEnLaApp),
            ],
          ]),
        ),
      ),
    );
  }
}

/// Quien arma el cronograma comparte desde acá el enlace (o el QR) para que
/// cada integrante pida unirse con su propia cuenta.
class InvitarScreen extends StatefulWidget {
  final GrupoCronograma grupo;
  const InvitarScreen({super.key, required this.grupo});

  @override
  State<InvitarScreen> createState() => _InvitarScreenState();
}

class _InvitarScreenState extends State<InvitarScreen> {
  String? _codigo;
  bool _cargando = true;

  @override
  void initState() {
    super.initState();
    _hacer(() => GruposService.codigoDeInvitacion(widget.grupo.id));
  }

  Future<void> _hacer(Future<String?> Function() tarea) async {
    setState(() => _cargando = true);
    try {
      final c = await tarea();
      if (mounted) setState(() => _codigo = c);
    } catch (e) {
      if (mounted) _falloCrono(context, e);
    } finally {
      if (mounted) setState(() => _cargando = false);
    }
  }

  Future<void> _renovar() async {
    final l = context.l10n;
    if (!await _confirmarCrono(context, l.invNuevaAviso, boton: l.invNueva)) {
      return;
    }
    await _hacer(() => GruposService.crearInvitacion(widget.grupo));
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final codigo = _codigo;
    return Scaffold(
      appBar: AppBarAtras(title: Text(l.invInvitar)),
      body: SafeArea(
        child: _cargando
            ? const Center(child: CircularProgressIndicator())
            : SingleChildScrollView(
                padding: rellenoFormulario(context),
                child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(l.invAyuda, textAlign: TextAlign.center),
                      const SizedBox(height: 20),
                      if (codigo == null)
                        FilledButton.icon(
                            icon: const Icon(Icons.add_link),
                            label: Text(l.invCrear),
                            onPressed: () => _hacer(() =>
                                GruposService.crearInvitacion(widget.grupo)))
                      else ...[
                        Center(
                          child: Container(
                            color: Colors.white,
                            padding: const EdgeInsets.all(8),
                            child: SizedBox(
                              width: 200,
                              height: 200,
                              child:
                                  QrImageView(data: enlaceDeInvitacion(codigo)),
                            ),
                          ),
                        ),
                        const SizedBox(height: 20),
                        FilledButton.icon(
                            icon: const Icon(Icons.share),
                            label: Text(l.invCompartir),
                            onPressed: () => Share.share(l.invMensaje(
                                widget.grupo.nombre,
                                enlaceDeInvitacion(codigo)))),
                        const SizedBox(height: 8),
                        OutlinedButton.icon(
                            icon: const Icon(Icons.copy),
                            label: Text(l.copiar),
                            onPressed: () => Clipboard.setData(ClipboardData(
                                text: enlaceDeInvitacion(codigo)))),
                        const SizedBox(height: 8),
                        OutlinedButton(
                            onPressed: _renovar, child: Text(l.invNueva)),
                        const SizedBox(height: 8),
                        OutlinedButton(
                            onPressed: () => _hacer(() async {
                                  await GruposService.desactivarInvitacion(
                                      widget.grupo.id);
                                  return null;
                                }),
                            child: Text(l.invDesactivar)),
                      ],
                    ]),
              ),
      ),
    );
  }
}

/// Los pedidos de ingreso de un cronograma, para aprobarlos o rechazarlos.
class SolicitudesDeIngresoLista extends StatefulWidget {
  final List<SolicitudDeIngreso> solicitudes;
  final List<IntegranteGrupo> integrantes;
  final Future<void> Function(SolicitudDeIngreso, IntegranteGrupo?) aprobar;
  final Future<void> Function(SolicitudDeIngreso) rechazar;
  const SolicitudesDeIngresoLista(
      {super.key,
      required this.solicitudes,
      required this.integrantes,
      required this.aprobar,
      required this.rechazar});

  @override
  State<SolicitudesDeIngresoLista> createState() =>
      _SolicitudesDeIngresoListaState();
}

class _SolicitudesDeIngresoListaState extends State<SolicitudesDeIngresoLista> {
  /// Lo elegido a mano en cada pedido ('' = integrante nuevo).
  final _elegidos = <String, String>{};
  final _ocupados = <String>{};

  Future<void> _hacer(
      SolicitudDeIngreso s, Future<void> Function() tarea) async {
    if (!_ocupados.add(s.id)) return;
    setState(() {});
    try {
      await tarea();
    } catch (e) {
      if (mounted) _falloCrono(context, e);
    } finally {
      _ocupados.remove(s.id);
      if (mounted) setState(() {});
    }
  }

  Widget _tarjeta(SolicitudDeIngreso s) {
    final l = context.l10n;
    // Solo se puede asignar a quien no tiene correo, o a quien ya tiene este.
    final posibles = [
      for (final i in widget.integrantes)
        if (i.correo.isEmpty || i.correo == s.correo) i
    ];
    var elegido =
        _elegidos[s.id] ?? integranteSugerido(s, widget.integrantes)?.id ?? '';
    if (elegido.isNotEmpty && !posibles.any((i) => i.id == elegido)) {
      elegido = '';
    }
    final ocupado = _ocupados.contains(s.id);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child:
            Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Text(s.nombre, style: Theme.of(context).textTheme.titleSmall),
          Text(s.correo, style: Theme.of(context).textTheme.bodySmall),
          const SizedBox(height: 8),
          InputDecorator(
            decoration: InputDecoration(
                labelText: l.invEnTuLista, border: const OutlineInputBorder()),
            child: DropdownButtonHideUnderline(
              child: DropdownButton<String>(
                value: elegido,
                isExpanded: true,
                itemHeight: null,
                items: [
                  DropdownMenuItem(
                      value: '', child: Text(l.invNuevoIntegrante)),
                  for (final i in posibles)
                    DropdownMenuItem(value: i.id, child: Text(i.nombre)),
                ],
                onChanged: (v) => setState(() => _elegidos[s.id] = v ?? ''),
              ),
            ),
          ),
          const SizedBox(height: 8),
          Wrap(spacing: 8, runSpacing: 8, children: [
            FilledButton(
                onPressed: ocupado
                    ? null
                    : () => _hacer(
                        s,
                        () => widget.aprobar(
                            s,
                            posibles
                                .where((i) => i.id == elegido)
                                .firstOrNull)),
                child: Text(l.invAprobar)),
            OutlinedButton(
                onPressed:
                    ocupado ? null : () => _hacer(s, () => widget.rechazar(s)),
                child: Text(l.invRechazar)),
          ]),
        ]),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (widget.solicitudes.isEmpty) return const SizedBox.shrink();
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Text(context.l10n.invSolicitudes(widget.solicitudes.length),
          style: Theme.of(context).textTheme.titleMedium),
      const SizedBox(height: 8),
      for (final s in widget.solicitudes) _tarjeta(s),
      const SizedBox(height: 16),
    ]);
  }
}

/// Escucha los pedidos de ingreso mientras se mira la pestaña de integrantes.
class _SolicitudesDelGrupo extends StatefulWidget {
  final GrupoCronograma grupo;
  final List<IntegranteGrupo> integrantes;
  final Future<void> Function() alCambiar;
  const _SolicitudesDelGrupo(
      {required this.grupo,
      required this.integrantes,
      required this.alCambiar});

  @override
  State<_SolicitudesDelGrupo> createState() => _SolicitudesDelGrupoState();
}

class _SolicitudesDelGrupoState extends State<_SolicitudesDelGrupo> {
  late final _stream = GruposService.streamSolicitudes(widget.grupo.id);

  @override
  Widget build(BuildContext context) => StreamBuilder<List<SolicitudDeIngreso>>(
        stream: _stream,
        builder: (context, snap) {
          if (snap.hasError) debugPrint('Solicitudes: ${snap.error}');
          return SolicitudesDeIngresoLista(
            solicitudes: snap.data ?? const [],
            integrantes: widget.integrantes,
            aprobar: (s, i) async {
              await GruposService.aprobarSolicitud(widget.grupo, s, i);
              await widget.alCambiar();
            },
            rechazar: (s) => GruposService.rechazarSolicitud(s.id),
          );
        },
      );
}
