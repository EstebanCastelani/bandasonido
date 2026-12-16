// Aplicación, pantalla de carga y bienvenida. Parte de main.dart (ver su lista de `part`).
part of '../main.dart';

// --- APLICACIÓN PRINCIPAL ---

class SoundCheckProApp extends StatefulWidget {
  const SoundCheckProApp({super.key});

  @override
  State<SoundCheckProApp> createState() => _SoundCheckProAppState();

  // ignore: library_private_types_in_public_api
  static _SoundCheckProAppState of(BuildContext context) =>
      context.findAncestorStateOfType<_SoundCheckProAppState>()!;
}

class _SoundCheckProAppState extends State<SoundCheckProApp> {
  /// Oscuro por defecto (la paleta por defecto, Escenario, es oscura). El
  /// modo elegido se guarda en 'modo_oscuro' y NO cambia al cambiar de
  /// paleta: solo cambia si el usuario toca el botón claro/oscuro.
  ThemeMode _themeMode = ThemeMode.dark;

  AppPalette _paleta = AppPalette.porDefecto;

  /// Idioma elegido a mano. null = automático: el del dispositivo (ver
  /// IdiomasApp.resolver). Se guarda en 'idioma_app'.
  Locale? _idioma;

  @override
  void initState() {
    super.initState();

    _cargarPaletaGuardada();

    _cargarIdiomaGuardado();
  }

  Future<void> _cargarIdiomaGuardado() async {
    final prefs = await SharedPreferences.getInstance();
    final codigo = prefs.getString('idioma_app');
    final elegido = IdiomasApp.todos
        .where((i) => i.$1.languageCode == codigo)
        .map((i) => i.$1)
        .firstOrNull;
    if (elegido != null && mounted) setState(() => _idioma = elegido);
  }

  /// Cambia el idioma de toda la app al instante. null = automático.
  Future<void> setIdioma(Locale? idioma) async {
    setState(() => _idioma = idioma);
    final prefs = await SharedPreferences.getInstance();
    if (idioma == null) {
      await prefs.remove('idioma_app');
    } else {
      await prefs.setString('idioma_app', idioma.languageCode);
    }
  }

  /// null si el idioma es automático.
  Locale? get idiomaElegido => _idioma;

  Future<void> _cargarPaletaGuardada() async {
    final prefs = await SharedPreferences.getInstance();

    final clave = prefs.getString('paleta_app');

    final oscuro = prefs.getBool('modo_oscuro');

    if (mounted) {
      setState(() {
        if (clave != null) _paleta = AppPalette.porClave(clave);

        if (oscuro != null) {
          _themeMode = oscuro ? ThemeMode.dark : ThemeMode.light;
        }
      });
    }
  }

  Future<void> toggleTheme() async {
    final nuevo =
        _themeMode == ThemeMode.light ? ThemeMode.dark : ThemeMode.light;

    setState(() => _themeMode = nuevo);

    final prefs = await SharedPreferences.getInstance();

    await prefs.setBool('modo_oscuro', nuevo == ThemeMode.dark);
  }

  Future<void> setPaleta(AppPalette paleta) async {
    setState(() => _paleta = paleta);

    final prefs = await SharedPreferences.getInstance();

    await prefs.setString('paleta_app', paleta.key);
  }

  AppPalette get paletaActual => _paleta;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      navigatorKey: navegadorGlobal,
      debugShowCheckedModeBanner: false,

      title: 'Sound Check Pro',

      theme: construirTema(_paleta, Brightness.light),

      darkTheme: construirTema(_paleta, Brightness.dark),

      themeMode: _themeMode,

      // Idiomas: los textos salen de lib/l10n/*.arb. Con _idioma == null se
      // sigue el del dispositivo y, si no es uno de los de la app, inglés.
      localizationsDelegates: const [
        AppLocalizations.delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      supportedLocales: AppLocalizations.supportedLocales,
      locale: _idioma,
      localeListResolutionCallback: IdiomasApp.resolver,
      onGenerateTitle: (context) => context.l10n.nombreApp,
      builder: (context, child) {
        L10n.t = AppLocalizations.of(context);
        return EscuchaCompartidos(
            child: CapasGlobales(
                child: ColoredBox(
                    color: Theme.of(context).scaffoldBackgroundColor,
                    child: Align(
                      alignment: Alignment.topCenter,
                      child: ValueListenableBuilder<double>(
                        valueListenable: AnchoContenido.maximo,
                        child: child ?? const SizedBox.shrink(),
                        builder: (context, maximo, hijo) => ConstrainedBox(
                          constraints: BoxConstraints(maxWidth: maximo),
                          child: hijo,
                        ),
                      ),
                    ))));
      },

      home: const SplashScreen(),
    );
  }
}

// --- PANTALLA DE CARGA Y REDIRECCIÓN INICIAL ---

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {
  @override
  void initState() {
    super.initState();

    _evaluarRutaInicial();
  }

  Future<void> _evaluarRutaInicial() async {
    final invitacion = codigoDeInvitacionDesdeUri(Uri.base);
    if (invitacion != null) await InvitacionPendiente.guardar(invitacion);
    // Quien estaba como invitado (versiones anteriores) tiene que registrarse.
    await AuthService.descartarInvitado();
    if (!mounted) return;
    // Sin el correo verificado no se entra a la app (ni a una sala guardada).
    if (await AuthService.faltaVerificarCorreo()) {
      if (!mounted) return;
      AuthService.salaPendiente ??= codigoDeSalaDesdeUri(Uri.base);
      Navigator.pushReplacement(context,
          MaterialPageRoute(builder: (_) => const VerificarCorreoScreen()));
      return;
    }
    if (!mounted) return;
    try {
      final prefs = await SharedPreferences.getInstance();

      final tipoLogin = prefs.getString('tipo_login');

      final salaId = prefs.getString('sala_id');

      if (!mounted) return;

      if (salaId != null && tipoLogin != null && salaId.isNotEmpty) {
        if (!AuthService.esUsuarioRegistrado) {
          // Sala guardada de cuando era invitado: ya no se puede retomar.
          await borrarSesionDeSala();
          throw StateError('sin cuenta');
        }

        if (!mounted) return;

        // La invitación pendiente se abre encima de la sala que se retoma.
        WidgetsBinding.instance.addPostFrameCallback((_) {
          InvitacionPendiente.abrirSiHay();
          AvisosService.alTerminarElInicio();
        });

        if (tipoLogin == 'sonidista') {
          Navigator.pushReplacement(
            context,
            MaterialPageRoute(
                builder: (_) => SonidistaPage(codigoSala: salaId)),
          );

          return;
        } else {
          final nombre = prefs.getString('nombre') ?? 'Músico';

          final rolStr = prefs.getString('rol') ?? 'Músico';

          Navigator.pushReplacement(
            context,
            MaterialPageRoute(
              builder: (_) => RequestScreen(
                userName: nombre,
                rol: rolStr,
                codigoSala: salaId,
              ),
            ),
          );

          return;
        }
      }
    } catch (e) {
      debugPrint("Error leyendo sesión guardada: $e");
    }

    // Firebase restaura la sesión guardada con un retraso (más largo en
    // celulares lentos): sin esperar, una cuenta ya iniciada caía en la
    // pantalla de bienvenida y parecía que la app había cerrado la sesión.
    await AuthService.esperarSesionRestaurada();
    if (!mounted) return;

    final destino = AuthService.esUsuarioRegistrado
        ? const IngressMenuScreen()
        : const BienvenidaScreen();

    Navigator.pushReplacement(
      context,
      MaterialPageRoute(builder: (_) => destino),
    );
    // Enlace del tipo .../?sala=ABCD2345: lleva directo a "Unirme a sala" con el
    // código cargado. Sin cuenta, se anota la sala y se la pide en la bienvenida:
    // al iniciar sesión o registrarse se sigue hacia esa sala.
    final codigoEnlace = codigoDeSalaDesdeUri(Uri.base);
    if (codigoEnlace != null && mounted) {
      if (AuthService.esUsuarioRegistrado) {
        Navigator.push(
            context,
            MaterialPageRoute(
                builder: (_) => UnirmeSalaScreen(codigoInicial: codigoEnlace)));
      } else {
        AuthService.salaPendiente = codigoEnlace;
      }
    }
    InvitacionPendiente.abrirSiHay(pantallaNueva: true);
    AvisosService.alTerminarElInicio();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(
        child: CircularProgressIndicator(color: context.acento),
      ),
    );
  }
}

// --- PANTALLA DE PRESENTACIÓN (BIENVENIDA) ---

/// Primera pantalla para quien no tiene sesión: logo, tres accesos y las
/// funciones principales. Siempre oscura, con colores propios (no sigue la
/// paleta elegida ni el modo claro/oscuro: es la identidad de la marca).
///
/// El fondo es la foto assets/images/fondo_bienvenida.jpg (micrófono,
/// consola, guitarra; sin textos ni botones). Si el archivo no está, se
/// dibuja un fondo oscuro con luces de escenario.
class BienvenidaScreen extends StatelessWidget {
  const BienvenidaScreen({super.key});

  static const _celeste = Color(0xFF22D3EE);
  static const _violeta = Color(0xFFA855F7);
  static const _fondo = Color(0xFF07060F);

  @override
  Widget build(BuildContext context) {
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Scaffold(
        backgroundColor: _fondo,
        body: Stack(
          fit: StackFit.expand,
          children: [
            Image.asset(
              'assets/images/fondo_bienvenida.jpg',
              fit: BoxFit.cover,
              alignment: Alignment.center,
              errorBuilder: (_, __, ___) => const _FondoEscenario(),
            ),
            // Oscurece apenas arriba y abajo (el centro de la foto ya es
            // oscuro y liso) para que se lean los textos y la tarjeta.
            const DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    Color(0x33000000),
                    Color(0x00000000),
                    Color(0x00000000),
                    Color(0x99000000)
                  ],
                  stops: [0, 0.25, 0.7, 1],
                ),
              ),
            ),
            SafeArea(
              child: LayoutBuilder(
                builder: (context, constraints) => SingleChildScrollView(
                  child: ConstrainedBox(
                    constraints:
                        BoxConstraints(minHeight: constraints.maxHeight),
                    child: Center(
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 440),
                        child: Padding(
                          padding: const EdgeInsets.fromLTRB(24, 8, 24, 24),
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: [
                                  IconButton(
                                    icon: const Icon(Icons.wb_sunny_outlined,
                                        color: Colors.white),
                                    tooltip: context.l10n.modoClaroOscuroParaEl,
                                    onPressed: () =>
                                        SoundCheckProApp.of(context)
                                            .toggleTheme(),
                                  ),
                                  const MenuHamburguesa(
                                      colorIcono: Colors.white),
                                ],
                              ),
                              const SizedBox(height: 8),
                              const _LogoOnda(),
                              const SizedBox(height: 20),
                              const Text(
                                'SOUND',
                                style: TextStyle(
                                  fontSize: 44,
                                  height: 1.0,
                                  fontWeight: FontWeight.w900,
                                  color: Colors.white,
                                  letterSpacing: 1,
                                  shadows: [
                                    Shadow(
                                        color: Color(0x8022D3EE),
                                        blurRadius: 18)
                                  ],
                                ),
                              ),
                              const Text.rich(
                                TextSpan(
                                  children: [
                                    TextSpan(
                                        text: 'CHECK ',
                                        style: TextStyle(color: Colors.white)),
                                    TextSpan(
                                        text: 'PRO',
                                        style: TextStyle(color: _celeste)),
                                  ],
                                ),
                                style: TextStyle(
                                  fontSize: 44,
                                  height: 1.05,
                                  fontWeight: FontWeight.w900,
                                  letterSpacing: 1,
                                  shadows: [
                                    Shadow(
                                        color: Color(0x8022D3EE),
                                        blurRadius: 18)
                                  ],
                                ),
                              ),
                              const SizedBox(height: 18),
                              Text(
                                context.l10n.comunicacionEnVivoEntreMusicos,
                                textAlign: TextAlign.center,
                                style: const TextStyle(
                                    fontSize: 17,
                                    height: 1.35,
                                    color: Colors.white),
                              ),
                              const SizedBox(height: 32),
                              if (AuthService.salaPendiente != null) ...[
                                Container(
                                  padding: const EdgeInsets.all(12),
                                  decoration: BoxDecoration(
                                    color: const Color(0x3322D3EE),
                                    borderRadius: BorderRadius.circular(12),
                                    border: Border.all(
                                        color: const Color(0xFF22D3EE)),
                                  ),
                                  child: Text(
                                    context.l10n.entrarSalaNecesitaCuenta(
                                        AuthService.salaPendiente!),
                                    textAlign: TextAlign.center,
                                    style: const TextStyle(
                                        fontSize: 15, color: Colors.white),
                                  ),
                                ),
                                const SizedBox(height: 14),
                              ],
                              _BotonBienvenida(
                                texto: context.l10n.iniciarSesion,
                                icono: Icons.monitor_heart_outlined,
                                estilo: _EstiloBoton.principal,
                                onPressed: () => Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                      builder: (_) => const AuthScreen()),
                                ),
                              ),
                              const SizedBox(height: 14),
                              _BotonBienvenida(
                                texto: context.l10n.crearCuenta,
                                icono: Icons.person_outline,
                                estilo: _EstiloBoton.celeste,
                                onPressed: () => Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                      builder: (_) => const AuthScreen(
                                          modoRegistroInicial: true)),
                                ),
                              ),
                              const SizedBox(height: 26),
                              const _FuncionesDestacadas(),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Fondo de respaldo: oscuro con luces de escenario violeta y celeste.
class _FondoEscenario extends StatelessWidget {
  const _FondoEscenario();

  @override
  Widget build(BuildContext context) {
    Widget luz(Alignment alineacion, Color color, double radio) => Align(
          alignment: alineacion,
          child: Container(
            width: radio * 2,
            height: radio * 2,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: RadialGradient(colors: [
                color.withValues(alpha: 0.55),
                color.withValues(alpha: 0)
              ]),
            ),
          ),
        );
    return Stack(
      fit: StackFit.expand,
      children: [
        const DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [Color(0xFF14102B), Color(0xFF0A0818), Color(0xFF05040C)],
            ),
          ),
        ),
        luz(const Alignment(-0.9, -0.95), BienvenidaScreen._violeta, 150),
        luz(const Alignment(-0.45, -0.8), BienvenidaScreen._celeste, 110),
        luz(const Alignment(0.55, -0.9), BienvenidaScreen._celeste, 130),
        luz(const Alignment(1.0, -0.55), BienvenidaScreen._violeta, 120),
        luz(const Alignment(-1.0, 0.25), BienvenidaScreen._celeste, 140),
        luz(const Alignment(1.0, 0.35), BienvenidaScreen._violeta, 150),
      ],
    );
  }
}

/// Logo: barras verticales de onda de sonido con degradé celeste → violeta.
class _LogoOnda extends StatelessWidget {
  const _LogoOnda();

  @override
  Widget build(BuildContext context) {
    return const SizedBox(
      width: 190,
      height: 120,
      child: CustomPaint(painter: _PintorOnda()),
    );
  }
}

class _PintorOnda extends CustomPainter {
  const _PintorOnda();

  // Alto de cada barra (0 a 1), de izquierda a derecha, como en el diseño.
  static const _alturas = [0.28, 0.55, 0.78, 1.0, 0.78, 0.55, 0.28];

  @override
  void paint(Canvas canvas, Size size) {
    final ancho = size.width / (_alturas.length * 2 - 1);
    final degrade = const LinearGradient(
      begin: Alignment.topCenter,
      end: Alignment.bottomCenter,
      colors: [
        BienvenidaScreen._celeste,
        Color(0xFF6366F1),
        BienvenidaScreen._violeta
      ],
    ).createShader(Offset.zero & size);
    final pincel = Paint()..shader = degrade;
    final brillo = Paint()
      ..shader = degrade
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 8);
    for (var i = 0; i < _alturas.length; i++) {
      final alto = size.height * _alturas[i];
      final rect = RRect.fromRectAndRadius(
        Rect.fromLTWH(i * ancho * 2, (size.height - alto) / 2, ancho, alto),
        Radius.circular(ancho / 2),
      );
      canvas.drawRRect(rect, brillo);
      canvas.drawRRect(rect, pincel);
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

enum _EstiloBoton { principal, celeste, violeta }

class _BotonBienvenida extends StatelessWidget {
  final String texto;
  final IconData icono;
  final _EstiloBoton estilo;
  final VoidCallback onPressed;

  const _BotonBienvenida({
    required this.texto,
    required this.icono,
    required this.estilo,
    required this.onPressed,
  });

  @override
  Widget build(BuildContext context) {
    final principal = estilo == _EstiloBoton.principal;
    final color = estilo == _EstiloBoton.violeta
        ? BienvenidaScreen._violeta
        : BienvenidaScreen._celeste;
    return Semantics(
      button: true,
      label: texto,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: onPressed,
          child: Ink(
            height: 62,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(16),
              color: principal ? null : const Color(0xCC07060F),
              gradient: principal
                  ? const LinearGradient(
                      colors: [Color(0xFF22D3EE), Color(0xFF06B6D4)])
                  : null,
              border: Border.all(
                  color: principal
                      ? const Color(0xFFA5F3FC)
                      : color.withValues(alpha: 0.7),
                  width: 1.3),
              boxShadow: [
                BoxShadow(
                    color: color.withValues(alpha: principal ? 0.55 : 0.25),
                    blurRadius: principal ? 22 : 14)
              ],
            ),
            padding: const EdgeInsets.symmetric(horizontal: 14),
            child: Row(
              children: [
                Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: principal ? null : const Color(0x33FFFFFF),
                    border: principal
                        ? Border.all(color: Colors.white, width: 1.5)
                        : null,
                  ),
                  child: Icon(icono,
                      color: principal ? Colors.white : color, size: 24),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Text(
                    texto,
                    style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w600,
                        color: Colors.white),
                  ),
                ),
                const Icon(Icons.chevron_right, color: Colors.white, size: 28),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Tarjeta con las cuatro funciones principales de la app.
class _FuncionesDestacadas extends StatelessWidget {
  const _FuncionesDestacadas();

  @override
  Widget build(BuildContext context) {
    final items = [
      (
        Icons.bolt,
        BienvenidaScreen._celeste,
        context.l10n.tiempoReal,
        context.l10n.sincronizacionInstantanea
      ),
      (
        Icons.notifications_none,
        BienvenidaScreen._violeta,
        context.l10n.urgente,
        context.l10n.alertasVisualesYSonoras
      ),
      (
        Icons.groups_outlined,
        BienvenidaScreen._celeste,
        context.l10n.multiSala,
        context.l10n.manejaVariasBandasYShows
      ),
      (
        Icons.music_note_outlined,
        BienvenidaScreen._violeta,
        context.l10n.setlistEnVivo,
        context.l10n.listaDeTemasCompartida
      ),
    ];
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 6),
      decoration: BoxDecoration(
        color: const Color(0xB307060F),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: const Color(0x3322D3EE)),
      ),
      child: IntrinsicHeight(
        child: Row(
          children: [
            for (var i = 0; i < items.length; i++) ...[
              if (i > 0)
                VerticalDivider(
                    color: Colors.white.withValues(alpha: 0.12),
                    width: 1,
                    thickness: 1),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 3),
                  child: Column(
                    children: [
                      Icon(items[i].$1, color: items[i].$2, size: 34),
                      const SizedBox(height: 8),
                      Text(
                        items[i].$3,
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            color: Colors.white),
                      ),
                      const SizedBox(height: 4),
                      // Se achica si no entra, en vez de partir una palabra
                      // ("Sincronizació/n") en pantallas angostas.
                      FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text(
                          items[i].$4,
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                              fontSize: 12,
                              height: 1.3,
                              color: Color(0xCCFFFFFF)),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
