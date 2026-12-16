// Crear, unirse, mis salas y pestañas. Parte de main.dart (ver su lista de `part`).
part of '../main.dart';

// --- PANTALLA DE CREACIÓN DE SALA ---

class CrearSalaScreen extends StatefulWidget {
  const CrearSalaScreen({super.key});

  @override
  State<CrearSalaScreen> createState() => _CrearSalaScreenState();
}

class _CrearSalaScreenState extends State<CrearSalaScreen> {
  final _nameController = TextEditingController();

  String _pin = generarCodigoSala();

  final _rolController = TextEditingController();

  /// En true desde el primer intento de continuar: recién ahí se marcan los campos que faltan.
  bool _intentado = false;

  bool _procesando = false;

  @override
  void initState() {
    super.initState();
    // Nombre y rol ya cargados con lo último que usó la persona (editables).
    DatosDeSalaRecordados.cargar(crear: true).then((d) {
      if (!mounted) return;
      if (_nameController.text.isEmpty) _nameController.text = d.nombre;
      if (_rolController.text.isEmpty) _rolController.text = d.rol;
      setState(() {});
    });
  }

  /// Elegir un código propio (para una sala fija, por ejemplo la de la iglesia).
  Future<void> _elegirCodigoPropio() async {
    final l = context.l10n;
    final ctrl = TextEditingController();
    String? estado; // null = sin comprobar, 'ok', 'uso', 'invalido'
    var comprobando = false;
    final elegido = await showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (c) => StatefulBuilder(
        builder: (c, setS) => Padding(
          padding: EdgeInsets.only(
              bottom: MediaQuery.viewInsetsOf(c).bottom, left: 20, right: 20),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(l.codigoPropioTitulo,
                    style: Theme.of(c).textTheme.titleLarge),
                const SizedBox(height: 4),
                Text(l.codigoPropioAyuda,
                    style: Theme.of(c).textTheme.bodyMedium),
                const SizedBox(height: 12),
                TextField(
                  controller: ctrl,
                  autofocus: true,
                  maxLength: 8,
                  textCapitalization: TextCapitalization.characters,
                  inputFormatters: [
                    FilteringTextInputFormatter.allow(RegExp('[A-Za-z0-9]')),
                  ],
                  onChanged: (_) => setS(() => estado = null),
                  decoration: InputDecoration(
                    border: const OutlineInputBorder(),
                    counterText: '',
                    helperText:
                        estado == 'ok' ? l.codigoPropioDisponible : null,
                    errorText: estado == 'uso'
                        ? l.codigoPropioEnUso
                        : estado == 'invalido'
                            ? l.codigoPropioInvalido
                            : null,
                  ),
                ),
                const SizedBox(height: 12),
                Align(
                  alignment: Alignment.centerRight,
                  child: Wrap(spacing: 8, children: [
                    TextButton(
                        onPressed: () => Navigator.pop(c),
                        child: Text(l.cancelar)),
                    FilledButton(
                      onPressed: comprobando
                          ? null
                          : () async {
                              final codigo = ctrl.text.trim().toUpperCase();
                              if (!codigoDeSalaPropioValido(codigo)) {
                                setS(() => estado = 'invalido');
                                return;
                              }
                              setS(() => comprobando = true);
                              final libre = await salaLibre(codigo);
                              if (!c.mounted) return;
                              if (libre) {
                                Navigator.pop(c, codigo);
                              } else {
                                setS(() {
                                  comprobando = false;
                                  estado = 'uso';
                                });
                              }
                            },
                      child: Text(l.codigoPropioUsar),
                    ),
                  ]),
                ),
                const SizedBox(height: 16),
              ],
            ),
          ),
        ),
      ),
    );
    _soltarDespues([ctrl]);
    if (elegido != null && mounted) setState(() => _pin = elegido);
  }

  Future<void> _crearYEntrar() async {
    final nombre = _nameController.text.trim();

    setState(() => _intentado = true);

    if (nombre.isEmpty || _rolController.text.trim().isEmpty || _procesando) {
      return;
    }

    setState(() => _procesando = true);

    try {
      await AuthService.asegurarSesion();

      if (!mounted) return;
      await DatosDeSalaRecordados.guardar(
          nombre: nombre, rol: _rolController.text, crear: true);
      if (!mounted) return;
      final comoSonidista =
          await decidirEntradaSonidista(context, _rolController.text);

      if (comoSonidista == null) {
        if (mounted) setState(() => _procesando = false);

        return;
      }

      EstadisticasService.evento('sala_creada');
      if (comoSonidista) {
        if (!mounted) return;
        await entrarComoSonidista(context, _pin, nombre: nombre);

        return;
      }

      final prefs = await SharedPreferences.getInstance();

      await prefs.setString('tipo_login', 'usuario');

      await prefs.setString('sala_id', _pin);

      await prefs.setString('nombre', nombre);

      await prefs.setString('rol', _rolController.text.trim());

      await _registrarSalaSiCorresponde(
        codigoSala: _pin,
        rolUsado: _rolController.text.trim(),
        nombre: nombre,
      );

      if (!mounted) return;

      Navigator.pushAndRemoveUntil(
        context,
        MaterialPageRoute(
          builder: (_) => RequestScreen(
            userName: nombre,
            rol: _rolController.text.trim(),
            codigoSala: _pin,
          ),
        ),
        (route) => false,
      );
    } catch (e) {
      setState(() => _procesando = false);

      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content:
            Text(context.l10n.errorAlIngresar(mensajeError(context.l10n, e))),
        action: SnackBarAction(
            label: context.l10n.reintentar, onPressed: _crearYEntrar),
      ));
    }
  }

  @override
  void dispose() {
    _nameController.dispose();

    _rolController.dispose();

    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBarAtras(title: Text(context.l10n.configurarSala)),
      body: SingleChildScrollView(
        padding: rellenoFormulario(context),
        child: Column(
          children: [
            Card(
              child: ListTile(
                title:
                    Text(context.l10n.tuPinDeSala, textAlign: TextAlign.center),
                subtitle: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(_pin,
                      maxLines: 1,
                      textAlign: TextAlign.center,
                      style: TextStyle(
                          fontSize: 32,
                          fontWeight: FontWeight.bold,
                          color: context.acento)),
                ),
                trailing: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    IconButton(
                      icon: const Icon(Icons.qr_code_2),
                      tooltip: context.l10n.compartirSalaTitulo,
                      onPressed: () => mostrarCompartirSala(context, _pin),
                    ),
                    IconButton(
                      icon: const Icon(Icons.share),
                      tooltip: context.l10n.compartirEnlaceSala,
                      onPressed: () => Share.share(
                          context.l10n.enlaceSalaTexto(enlaceDeSala(_pin))),
                    ),
                    IconButton(
                        icon: const Icon(Icons.copy),
                        tooltip: context.l10n.copiar,
                        onPressed: () {
                          Clipboard.setData(ClipboardData(text: _pin));

                          ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(content: Text(context.l10n.pinCopiado)));
                        }),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 24),
            TextField(
              controller: _nameController,
              inputFormatters: [
                LengthLimitingTextInputFormatter(kMaxCaracteresNombre)
              ],
              textInputAction: TextInputAction.next,
              onChanged: (_) {
                if (_intentado) setState(() {});
              },
              decoration: InputDecoration(
                labelText: context.l10n.tuNombre2,
                errorText: _intentado && _nameController.text.trim().isEmpty
                    ? context.l10n.escribiTuNombre
                    : null,
                border: const OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 16),
            SelectorDeRol(
              controller: _rolController,
              intentado: _intentado,
              alCambiar: () => setState(() {}),
            ),
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: TextButton.icon(
                icon: const Icon(Icons.edit_outlined, size: 18),
                label: Text(context.l10n.codigoPropioEnlace),
                onPressed: _elegirCodigoPropio,
              ),
            ),
            const SizedBox(height: 16),
            SizedBox(
              width: double.infinity,
              child: FilledButton(
                onPressed: _procesando ? null : _crearYEntrar,
                child: _procesando
                    ? const SizedBox(
                        height: 20,
                        width: 20,
                        child: CircularProgressIndicator(
                            color: Colors.white, strokeWidth: 2))
                    : Text(context.l10n.empezar),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// --- PANTALLA PARA UNIRSE A SALA ---

/// Abre la cámara, lee el QR de una sala y devuelve su código (con pop). Solo
/// en la app: en el navegador se escanea con la cámara del celular, que abre el
/// enlace.
class EscanearQrScreen extends StatefulWidget {
  const EscanearQrScreen({super.key});

  @override
  State<EscanearQrScreen> createState() => _EscanearQrScreenState();
}

class _EscanearQrScreenState extends State<EscanearQrScreen> {
  final _controlador = MobileScannerController(
    formats: const [BarcodeFormat.qrCode],
    detectionSpeed: DetectionSpeed.noDuplicates,
  );
  bool _listo = false;
  bool _avisado = false;

  @override
  void dispose() {
    _controlador.dispose();
    super.dispose();
  }

  void _alLeer(BarcodeCapture captura) {
    if (_listo) return;
    for (final b in captura.barcodes) {
      final codigo = codigoDeSalaDesdeTexto(b.rawValue);
      if (codigo != null) {
        _listo = true;
        Navigator.pop(context, codigo);
        return;
      }
    }
    // Un QR que no es de una sala: se avisa una vez y se sigue buscando.
    if (!_avisado && captura.barcodes.isNotEmpty) {
      _avisado = true;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(context.l10n.qrNoEsDeSala)));
      Future.delayed(const Duration(seconds: 3), () => _avisado = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBarAtras(title: Text(context.l10n.escanearQr)),
      body: Stack(
        children: [
          MobileScanner(
            controller: _controlador,
            onDetect: _alLeer,
            errorBuilder: (context, error) => Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Text(context.l10n.camaraNoDisponible,
                    textAlign: TextAlign.center),
              ),
            ),
          ),
          Align(
            alignment: Alignment.bottomCenter,
            child: Container(
              width: double.infinity,
              color: Colors.black54,
              padding: const EdgeInsets.all(16),
              child: SafeArea(
                top: false,
                child: Text(context.l10n.escanearQrAyuda,
                    textAlign: TextAlign.center,
                    style: const TextStyle(color: Colors.white)),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class UnirmeSalaScreen extends StatefulWidget {
  final String? codigoInicial;

  /// Si se entra a la sala de una fecha del cronograma: no se pide el código y
  /// el nombre y el rol vienen de la fecha.
  final SalaDeFecha? fecha;

  const UnirmeSalaScreen({super.key, this.codigoInicial, this.fecha});

  @override
  State<UnirmeSalaScreen> createState() => _UnirmeSalaScreenState();
}

class _UnirmeSalaScreenState extends State<UnirmeSalaScreen> {
  final _nameController = TextEditingController();

  late final _pinController =
      TextEditingController(text: widget.codigoInicial ?? '');

  final _rolController = TextEditingController();

  /// En true desde el primer intento de continuar: recién ahí se marcan los campos que faltan.
  bool _intentado = false;

  bool _procesando = false;

  @override
  void initState() {
    super.initState();
    // Nombre y rol ya cargados con lo último que usó la persona (editables).
    _nameController.text = widget.fecha?.nombre ?? '';
    _rolController.text = widget.fecha?.rol ?? '';
    // Si la fecha ya trae las dos cosas no hace falta buscar lo recordado.
    if (_nameController.text.isNotEmpty && _rolController.text.isNotEmpty) {
      return;
    }
    DatosDeSalaRecordados.cargar(crear: false).then((d) {
      if (!mounted) return;
      if (_nameController.text.isEmpty) _nameController.text = d.nombre;
      if (_rolController.text.isEmpty) _rolController.text = d.rol;
      setState(() {});
    });
  }

  Future<void> _unirmeASala() async {
    final pin = _pinController.text.trim().toUpperCase();

    final nombre = _nameController.text.trim();

    setState(() => _intentado = true);

    if (nombre.isEmpty ||
        pin.length != 8 ||
        _rolController.text.trim().isEmpty ||
        _procesando) {
      return;
    }

    setState(() => _procesando = true);

    try {
      await AuthService.asegurarSesion();

      if (!mounted) return;
      final comoSonidista =
          await decidirEntradaSonidista(context, _rolController.text);

      if (comoSonidista == null) {
        if (mounted) setState(() => _procesando = false);

        return;
      }

      final fecha = widget.fecha;
      // El rol de una fecha puntual no reemplaza el que la persona usa siempre.
      if (fecha == null) {
        await DatosDeSalaRecordados.guardar(
            nombre: nombre, rol: _rolController.text, crear: false);
      }

      if (comoSonidista) {
        if (!mounted) return;
        await entrarComoSonidista(context, pin,
            nombre: nombre,
            // Las salas del cronograma tienen su propia lista: no ocupan lugar
            // en el historial.
            registrar: fecha == null,
            volverAMisSalas: fecha?.desdeMisSalas ?? false);

        return;
      }

      // Dos personas no pueden tener el mismo nombre en una sala: los pedidos
      // y los mensajes se identifican por el nombre.
      final nombreLibre = await MensajesSalaService.reservarNombre(
          pin, nombre, _rolController.text.trim());
      if (!nombreLibre) {
        if (!mounted) return;
        setState(() => _procesando = false);
        ScaffoldMessenger.of(context)
          ..clearSnackBars()
          ..showSnackBar(
              SnackBar(content: Text(context.l10n.nombreYaEnLaSala(nombre))));
        return;
      }

      final prefs = await SharedPreferences.getInstance();

      await prefs.setString('tipo_login', 'usuario');

      await prefs.setString('sala_id', pin);

      await prefs.setString('nombre', nombre);

      await prefs.setString('rol', _rolController.text.trim());

      EstadisticasService.evento('sala_unida');
      if (fecha == null) {
        await _registrarSalaSiCorresponde(
          codigoSala: pin,
          rolUsado: _rolController.text.trim(),
          nombre: nombre,
        );
      }

      if (!mounted) return;

      Navigator.pushAndRemoveUntil(
        context,
        MaterialPageRoute(
          builder: (_) => RequestScreen(
            userName: nombre,
            rol: _rolController.text.trim(),
            codigoSala: pin,
            volverAMisSalas: fecha?.desdeMisSalas ?? false,
          ),
        ),
        (route) => false,
      );
    } catch (e) {
      setState(() => _procesando = false);

      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content:
            Text(context.l10n.errorAlIngresar(mensajeError(context.l10n, e))),
        action: SnackBarAction(
            label: context.l10n.reintentar, onPressed: _unirmeASala),
      ));
    }
  }

  @override
  void dispose() {
    _nameController.dispose();

    _rolController.dispose();

    _pinController.dispose();

    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final fecha = widget.fecha;
    return Scaffold(
      appBar:
          AppBarAtras(title: Text(fecha?.titulo ?? context.l10n.unirseASala)),
      body: SingleChildScrollView(
        padding: rellenoFormulario(context),
        child: Column(
          children: [
            if (fecha != null) ...[
              Text(fecha.subtitulo,
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.titleMedium),
              if (fecha.anotados.isNotEmpty)
                Card(
                  child: ListTile(
                    leading: const Icon(Icons.group),
                    title: Text(context.l10n.cronoAnotados),
                    subtitle: Text(fecha.anotados.join(', ')),
                  ),
                ),
              const SizedBox(height: 16),
            ] else ...[
              TextField(
                controller: _pinController,
                textCapitalization: TextCapitalization.characters,
                textInputAction: TextInputAction.next,
                onChanged: (_) {
                  if (_intentado) setState(() {});
                },
                decoration: InputDecoration(
                  labelText: context.l10n.codigoDeSala8Caracteres,
                  errorText:
                      _intentado && _pinController.text.trim().length != 8
                          ? context.l10n.pinDe8Caracteres
                          : null,
                  border: const OutlineInputBorder(),
                ),
              ),
              if (!kIsWeb) ...[
                const SizedBox(height: 8),
                Align(
                  alignment: AlignmentDirectional.centerStart,
                  child: TextButton.icon(
                    icon: const Icon(Icons.qr_code_scanner),
                    label: Text(context.l10n.escanearQr),
                    onPressed: () async {
                      final codigo = await Navigator.push<String>(
                          context,
                          MaterialPageRoute(
                              builder: (_) => const EscanearQrScreen()));
                      if (codigo != null && mounted) {
                        setState(() => _pinController.text = codigo);
                      }
                    },
                  ),
                ),
              ],
              const SizedBox(height: 16),
            ],
            TextField(
              controller: _nameController,
              inputFormatters: [
                LengthLimitingTextInputFormatter(kMaxCaracteresNombre)
              ],
              textInputAction: TextInputAction.next,
              onChanged: (_) {
                if (_intentado) setState(() {});
              },
              decoration: InputDecoration(
                labelText: context.l10n.tuNombre2,
                errorText: _intentado && _nameController.text.trim().isEmpty
                    ? context.l10n.escribiTuNombre
                    : null,
                border: const OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 16),
            SelectorDeRol(
              controller: _rolController,
              intentado: _intentado,
              alCambiar: () => setState(() {}),
            ),
            const SizedBox(height: 24),
            SizedBox(
              width: double.infinity,
              child: FilledButton(
                onPressed: _procesando ? null : _unirmeASala,
                child: _procesando
                    ? const SizedBox(
                        height: 20,
                        width: 20,
                        child: CircularProgressIndicator(
                            color: Colors.white, strokeWidth: 2))
                    : Text(fecha != null
                        ? context.l10n.cronoEntrarSala
                        : context.l10n.unirme),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// --- MIS SALAS (HISTORIAL MULTI-BANDA / MULTI-SALA, CUENTAS PRO) ---

class MisSalasScreen extends StatelessWidget {
  const MisSalasScreen({super.key});

  Future<void> _entrar(BuildContext context, String uid, String codigoSala,
      String rol, String nombre) async {
    await AuthService.asegurarSesion();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('sala_id', codigoSala);
    if (rol == 'Sonidista') {
      await prefs.setString('tipo_login', 'sonidista');
    } else {
      await prefs.setString('tipo_login', 'usuario');
      await prefs.setString('nombre', nombre);
      await prefs.setString('rol', rol);
    }
    await MisSalasService.registrarAcceso(
        uid: uid, codigoSala: codigoSala, rolUsado: rol, nombre: nombre);
    if (!context.mounted) return;
    if (rol == 'Sonidista') {
      Navigator.pushAndRemoveUntil(
        context,
        MaterialPageRoute(
            builder: (_) =>
                SonidistaPage(codigoSala: codigoSala, volverAMisSalas: true)),
        (route) => false,
      );
    } else {
      Navigator.pushAndRemoveUntil(
        context,
        MaterialPageRoute(
          builder: (_) => RequestScreen(
            userName: nombre,
            rol: rol,
            codigoSala: codigoSala,
            volverAMisSalas: true,
          ),
        ),
        (route) => false,
      );
    }
  }

  Future<void> _renombrar(BuildContext context, String uid, String codigoSala,
      String nombreActual) async {
    final controller = TextEditingController(text: nombreActual);
    final nuevo = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        scrollable: true,
        title: Text(context.l10n.nombreParaEstaSala),
        content: TextField(
          controller: controller,
          autofocus: true,
          decoration: InputDecoration(
              hintText: context.l10n.ejBandaXEnsayoJueves,
              border: const OutlineInputBorder()),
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
    if (nuevo == null || nuevo.isEmpty) return;
    await MisSalasService.renombrar(uid, codigoSala, nuevo);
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
      appBar: AppBarAtras(title: Text(context.l10n.misSalas2)),
      body: (user == null || user.isAnonymous)
          ? (cargando
              ? const Center(child: CircularProgressIndicator())
              : mensajeNecesitaCuenta(
                  context.l10n.necesitasIniciarSesionParaTener))
          : _ConProximasFechas(
              constructor: (proximas) => StreamBuilder<bool>(
                    stream: UsuarioService.streamEsPro(user.uid),
                    builder: (context, proSnapshot) {
                      final esPro = kFuncionesProGratisPorAhora ||
                          proSnapshot.data == true;
                      return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
                        stream: MisSalasService.streamMisSalas(user.uid,
                            limite: esPro
                                ? kMaximoSalasHistorial
                                : kMaxSalasGratis),
                        builder: (context, snapshot) {
                          if (!snapshot.hasData) {
                            return const Center(
                                child: CircularProgressIndicator());
                          }
                          final docs = snapshot.data!.docs;
                          if (docs.isEmpty && proximas == null) {
                            return EstadoVacio(
                                icono: Icons.history,
                                titulo: context.l10n.vacioSalasTitulo,
                                ayuda: context.l10n.vacioSalasAyuda);
                          }
                          final historial = ListView.separated(
                            shrinkWrap: proximas != null,
                            physics: proximas != null
                                ? const NeverScrollableScrollPhysics()
                                : null,
                            itemCount:
                                docs.length + (esPro || docs.isEmpty ? 0 : 1),
                            separatorBuilder: (_, __) =>
                                const Divider(height: 1),
                            itemBuilder: (context, i) {
                              if (i == docs.length) {
                                return Padding(
                                  padding: const EdgeInsets.all(16),
                                  child: Text(
                                      context.l10n.misSalasLimiteGratis(
                                          kMaxSalasGratis),
                                      textAlign: TextAlign.center,
                                      style: const TextStyle(
                                          fontSize: 13, color: Colors.grey)),
                                );
                              }
                              final doc = docs[i];
                              final data = doc.data();
                              final codigoSala = doc.id;
                              final rol =
                                  data['rolUsado'] as String? ?? 'Músico';
                              final nombre = data['nombre'] as String? ?? '';
                              final nombreSala = data['nombreSala'] as String?;
                              final tieneNombre =
                                  nombreSala != null && nombreSala.isNotEmpty;
                              return ListTile(
                                leading: Icon(
                                    rol == 'Sonidista'
                                        ? Icons.tune
                                        : Icons.mic_external_on,
                                    color: context.acento),
                                title:
                                    Text(tieneNombre ? nombreSala : codigoSala),
                                subtitle: Text(tieneNombre
                                    ? '$codigoSala · ${rolParaMostrar(context.l10n, rol)}'
                                    : rolParaMostrar(context.l10n, rol)),
                                onTap: () async {
                                  final mensajero =
                                      ScaffoldMessenger.of(context);
                                  final aviso = context.l10n.salaYaNoExiste;
                                  if (await MisSalasService.quitarSiCaduco(
                                      user.uid, codigoSala, data)) {
                                    mensajero.showSnackBar(
                                        SnackBar(content: Text(aviso)));
                                    return;
                                  }
                                  if (!context.mounted) return;
                                  await _entrar(context, user.uid, codigoSala,
                                      rol, nombre);
                                },
                                trailing: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    IconButton(
                                      icon: const Icon(Icons.edit, size: 18),
                                      tooltip: context.l10n.renombrar,
                                      onPressed: () => _renombrar(
                                          context,
                                          user.uid,
                                          codigoSala,
                                          nombreSala ?? ''),
                                    ),
                                    IconButton(
                                      icon: const Icon(Icons.delete_outline,
                                          size: 18, color: Colors.red),
                                      tooltip: context.l10n.quitarDelHistorial,
                                      onPressed: () async {
                                        final mensajero =
                                            ScaffoldMessenger.of(context);
                                        final aviso = context
                                            .l10n.salaQuitadaDelHistorial;
                                        final deshacer = context.l10n.deshacer;
                                        await MisSalasService.quitar(
                                            user.uid, codigoSala);
                                        mensajero.showSnackBar(SnackBar(
                                          content: Text(aviso),
                                          action: SnackBarAction(
                                            label: deshacer,
                                            onPressed: () => FirebaseFirestore
                                                .instance
                                                .collection('usuarios')
                                                .doc(user.uid)
                                                .collection('mis_salas')
                                                .doc(codigoSala)
                                                .set(data),
                                          ),
                                        ));
                                      },
                                    ),
                                  ],
                                ),
                              );
                            },
                          );
                          if (proximas == null) return historial;
                          return ListView(
                            padding: const EdgeInsets.only(bottom: 24),
                            children: [
                              proximas,
                              if (docs.isNotEmpty) ...[
                                _TituloDeLista(context.l10n.salasRecientes),
                                historial,
                              ],
                            ],
                          );
                        },
                      );
                    },
                  )),
    );
  }
}

class _TituloDeLista extends StatelessWidget {
  final String texto;
  const _TituloDeLista(this.texto);

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
        child: Text(texto, style: Theme.of(context).textTheme.titleMedium),
      );
}

/// Carga una vez las próximas fechas propias y le pasa a [constructor] el
/// bloque para mostrarlas, o null si no hay ninguna (o no se pudieron leer).
class _ConProximasFechas extends StatefulWidget {
  final Widget Function(Widget? proximas) constructor;
  const _ConProximasFechas({required this.constructor});

  @override
  State<_ConProximasFechas> createState() => _ConProximasFechasState();
}

class _ConProximasFechasState extends State<_ConProximasFechas> {
  List<ProximaFecha> _fechas = const [];
  bool _cargando = true;

  @override
  void initState() {
    super.initState();
    _cargar();
  }

  Future<void> _cargar() async {
    // Primero lo guardado en el equipo (casi instantáneo), después el servidor.
    try {
      final guardadas = await GruposService.cargarProximasFechas(DateTime.now(),
          delTelefono: true);
      if (mounted && guardadas.isNotEmpty) {
        setState(() => _fechas = guardadas);
      }
    } catch (e) {
      debugPrint('Sin próximas fechas guardadas: $e');
    }
    try {
      final f = await GruposService.cargarProximasFechas(DateTime.now());
      if (mounted) setState(() => _fechas = f);
    } catch (e) {
      debugPrint('No se pudieron leer las próximas fechas: $e');
    }
    if (mounted) setState(() => _cargando = false);
  }

  @override
  Widget build(BuildContext context) => Column(
        children: [
          // Mientras todavía no hay nada que mostrar de las fechas.
          if (_cargando && _fechas.isEmpty)
            const LinearProgressIndicator(minHeight: 2),
          Expanded(
            child: widget.constructor(_fechas.isEmpty
                ? null
                : ProximasFechas(fechas: _fechas, hoy: DateTime.now())),
          ),
        ],
      );
}

/// "Mis próximas fechas": una tarjeta por fecha, con su botón para entrar.
class ProximasFechas extends StatelessWidget {
  final List<ProximaFecha> fechas;
  final DateTime hoy;
  const ProximasFechas({super.key, required this.fechas, required this.hoy});

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _TituloDeLista(l.misProximasFechas),
        for (final p in fechas) _tarjeta(context, p),
      ],
    );
  }

  Widget _tarjeta(BuildContext context, ProximaFecha p) {
    final l = context.l10n;
    final sala = SalaDeFecha.de(
        context, p.grupo, p.reunion, p.nombres, p.miIntegrante,
        desdeMisSalas: true);
    final f = fechaDesdeIso(p.reunion.fecha);
    final dias = f == null ? null : diasHasta(f, hoy);
    final cuando = dias == null
        ? ''
        : dias == 0
            ? l.fechaHoy
            : dias == 1
                ? l.fechaManana
                : l.fechaEnDias(dias);
    final rol = sala.rol.isEmpty ? '' : rolParaMostrar(l, sala.rol);
    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(
              width: double.infinity,
              child: Wrap(
                alignment: WrapAlignment.spaceBetween,
                crossAxisAlignment: WrapCrossAlignment.center,
                spacing: 8,
                children: [
                  Text(sala.titulo,
                      style: Theme.of(context).textTheme.titleSmall),
                  Text(cuando, style: Theme.of(context).textTheme.labelMedium),
                ],
              ),
            ),
            const SizedBox(height: 2),
            Text([sala.subtitulo, if (rol.isNotEmpty) rol].join(' · '),
                style: Theme.of(context).textTheme.bodySmall),
            const SizedBox(height: 8),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                icon: const Icon(Icons.login),
                label: Text(l.cronoEntrarSala),
                onPressed: () => abrirSalaDeFecha(context, sala),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// --- PESTAÑAS VISIBLES DE LA SALA ---

/// Pestañas que puede tener la pantalla de sala. Cada usuario elige cuáles
/// ver (botón de la barra de arriba), por separado para la pantalla de
/// músico/cantante (RequestScreen) y la del sonidista (SonidistaPage).
enum PestanaSala {
  pedidos,
  historial,
  setlist,
  secuencias,
  escenario;

  /// Texto en el selector, en el idioma de la app.
  String nombre(AppLocalizations l) => switch (this) {
        PestanaSala.pedidos => l.pestanaPedidos,
        PestanaSala.historial => l.pestanaHistorial,
        PestanaSala.setlist => l.pestanaSetlist,
        PestanaSala.secuencias => l.pestanaSecuencias,
        PestanaSala.escenario => l.escenarioPestana,
      };

  /// Texto de la pestaña (mayúsculas donde el idioma las tiene).
  String etiqueta(AppLocalizations l) => nombre(l).toUpperCase();
}

/// ¿La pantalla es lo bastante ancha (tablet horizontal, notebook, monitor)
/// para mostrar Pedidos a un lado y el resto de las pestañas al otro?
bool esSalaAncha(BuildContext context, List<PestanaSala> pestanas) =>
    MediaQuery.sizeOf(context).width >= 1000 &&
    pestanas.contains(PestanaSala.pedidos) &&
    pestanas.length >= 2;

/// El cuerpo de las pantallas de sala: pestañas en pantallas normales; en las
/// anchas, Pedidos queda siempre a la izquierda y las demás pestañas (con su
/// propia barra) a la derecha, así se ven pedidos y setlist a la vez.
Widget cuerpoDeSala({
  required BuildContext context,
  required TabController controller,
  required List<PestanaSala> pestanas,
  required List<Widget> contenido,
}) {
  if (!esSalaAncha(context, pestanas)) {
    return TabBarView(controller: controller, children: contenido);
  }
  final iPedidos = pestanas.indexOf(PestanaSala.pedidos);
  final otras = [
    for (var i = 0; i < pestanas.length; i++)
      if (i != iPedidos) i
  ];
  return Row(
    children: [
      Expanded(flex: 5, child: contenido[iPedidos]),
      const VerticalDivider(width: 1),
      Expanded(
        flex: 4,
        child: DefaultTabController(
          length: otras.length,
          child: Column(
            children: [
              TabBar(tabs: [
                for (final i in otras)
                  Tab(text: pestanas[i].etiqueta(context.l10n))
              ]),
              Expanded(
                child:
                    TabBarView(children: [for (final i in otras) contenido[i]]),
              ),
            ],
          ),
        ),
      ),
    ],
  );
}

/// Guarda en el dispositivo qué pestañas quiere ver el usuario (como la
/// paleta de colores: funciona también para invitados sin cuenta). No se
/// borra al salir de la sala (ver borrarSesionDeSala).
class PestanasSalaService {
  static String _clave(String pantalla) => 'pestanas_sala_$pantalla';

  /// Lo que se ve sin haber elegido nada: todo menos el Escenario, que se
  /// activa desde el selector de pestañas cuando se lo quiere usar.
  static List<PestanaSala> porDefecto(List<PestanaSala> todas) => [
        for (final p in todas)
          if (p != PestanaSala.escenario) p
      ];

  /// Las pestañas elegidas, en el orden de [todas]. Si nunca se eligió nada
  /// (o lo guardado ya no sirve), las de [porDefecto].
  static Future<List<PestanaSala>> cargar(
      String pantalla, List<PestanaSala> todas) async {
    final prefs = await SharedPreferences.getInstance();
    final guardadas = prefs.getStringList(_clave(pantalla));
    if (guardadas == null) return porDefecto(todas);
    final elegidas = todas.where((p) => guardadas.contains(p.name)).toList();
    return elegidas.isEmpty ? porDefecto(todas) : elegidas;
  }

  static Future<void> guardar(
      String pantalla, List<PestanaSala> elegidas) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList(
        _clave(pantalla), elegidas.map((p) => p.name).toList());
  }
}

/// Diálogo con casillas para elegir qué pestañas ver (al menos una).
/// Devuelve la elección, o null si se canceló.
Future<List<PestanaSala>?> elegirPestanasSala(
  BuildContext context, {
  required List<PestanaSala> todas,
  required List<PestanaSala> visibles,
}) {
  final elegidas = {...visibles};
  return showDialog<List<PestanaSala>>(
    context: context,
    builder: (context) => StatefulBuilder(
      builder: (context, setDialog) => AlertDialog(
        scrollable: true,
        title: Text(context.l10n.queQueresVerEnLa),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (final p in todas)
              CheckboxListTile(
                value: elegidas.contains(p),
                title: Text(p.nombre(context.l10n)),
                // La última que queda no se puede destildar.
                onChanged: elegidas.length == 1 && elegidas.contains(p)
                    ? null
                    : (v) => setDialog(
                        () => v == true ? elegidas.add(p) : elegidas.remove(p)),
              ),
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Text(
                context.l10n.seGuardaEnEsteDispositivo,
                style: const TextStyle(fontSize: 12, color: Colors.grey),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context),
              child: Text(context.l10n.cancelar)),
          FilledButton(
            onPressed: () =>
                Navigator.pop(context, todas.where(elegidas.contains).toList()),
            child: Text(context.l10n.guardar),
          ),
        ],
      ),
    ),
  );
}

/// Al salir de una sala se borra solo la sesión de la sala, no el resto de
/// lo guardado en el dispositivo (paleta de colores, pestañas elegidas).
/// Antes se hacía prefs.clear(), que también borraba eso.
Future<void> borrarSesionDeSala() async {
  final prefs = await SharedPreferences.getInstance();
  for (final clave in ['tipo_login', 'sala_id', 'nombre', 'rol']) {
    await prefs.remove(clave);
  }
}
