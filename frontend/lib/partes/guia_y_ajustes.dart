// Guía de la primera vez y selectores de color e idioma. Parte de main.dart (ver su lista de `part`).
part of '../main.dart';

// --- PRIMERA VEZ GUIADA Y ESTADOS VACÍOS ---

/// Clave donde se recuerda que la persona ya vio la guía de bienvenida.
const String kClaveGuiaVista = 'guia_primera_vez_vista';

/// Guía de bienvenida: cuatro tarjetas que se deslizan (qué es la app, cómo la
/// usa un músico, cómo la usa el sonidista y qué se guarda con una cuenta). Se
/// muestra sola la primera vez que se llega al menú principal y se puede volver
/// a abrir desde el menú ("Cómo funciona").
Future<void> mostrarGuiaDeBienvenida(BuildContext context) => showDialog<void>(
      context: context,
      builder: (_) => const _GuiaTarjetasDialog(),
    );

class _GuiaTarjetasDialog extends StatefulWidget {
  const _GuiaTarjetasDialog();

  @override
  State<_GuiaTarjetasDialog> createState() => _GuiaTarjetasDialogState();
}

class _GuiaTarjetasDialogState extends State<_GuiaTarjetasDialog> {
  final PageController _pagina = PageController();
  int _actual = 0;

  @override
  void dispose() {
    _pagina.dispose();
    super.dispose();
  }

  void _siguiente() => _pagina.nextPage(
      duration: const Duration(milliseconds: 250), curve: Curves.easeOut);

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final tarjetas = <({IconData icono, String titulo, String texto})>[
      (icono: Icons.graphic_eq, titulo: l.guiaT1Titulo, texto: l.guiaT1Texto),
      (icono: Icons.music_note, titulo: l.guiaT2Titulo, texto: l.guiaT2Texto),
      (icono: Icons.tune, titulo: l.guiaT3Titulo, texto: l.guiaT3Texto),
      (
        icono: Icons.library_music,
        titulo: l.guiaT4Titulo,
        texto: l.guiaT4Texto
      ),
    ];
    final ultima = _actual == tarjetas.length - 1;
    return Dialog(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 420),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 24, 20, 12),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              SizedBox(
                height: 250,
                child: PageView(
                  controller: _pagina,
                  onPageChanged: (i) => setState(() => _actual = i),
                  children: [
                    for (final t in tarjetas)
                      SingleChildScrollView(
                        child: Column(
                          children: [
                            Icon(t.icono, size: 56, color: context.acento),
                            const SizedBox(height: 16),
                            Text(t.titulo,
                                textAlign: TextAlign.center,
                                style: Theme.of(context).textTheme.titleLarge),
                            const SizedBox(height: 12),
                            Text(t.texto, textAlign: TextAlign.center),
                          ],
                        ),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: 8),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  for (var i = 0; i < tarjetas.length; i++)
                    AnimatedContainer(
                      duration: const Duration(milliseconds: 200),
                      margin: const EdgeInsets.symmetric(horizontal: 4),
                      width: i == _actual ? 20 : 8,
                      height: 8,
                      decoration: BoxDecoration(
                        color: i == _actual
                            ? context.acento
                            : Theme.of(context)
                                .colorScheme
                                .onSurface
                                .withValues(alpha: 0.25),
                        borderRadius: BorderRadius.circular(4),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 8),
              Wrap(
                alignment: WrapAlignment.spaceBetween,
                crossAxisAlignment: WrapCrossAlignment.center,
                runSpacing: 4,
                children: [
                  Opacity(
                    opacity: ultima ? 0 : 1,
                    child: TextButton(
                        onPressed: ultima ? null : () => Navigator.pop(context),
                        child: Text(l.guiaSaltar)),
                  ),
                  FilledButton(
                      onPressed:
                          ultima ? () => Navigator.pop(context) : _siguiente,
                      child: Text(ultima ? l.entendido : l.guiaSiguiente)),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Cómo instalar la web como app en el celular (en iPhone no hay un botón
/// automático: hay que usar "Agregar a pantalla de inicio" de Safari).
Future<void> mostrarComoInstalar(BuildContext context) => showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        scrollable: true,
        title: Text(context.l10n.instalarAppTitulo),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(context.l10n.instalarIphone),
            const SizedBox(height: 12),
            Text(context.l10n.instalarAndroid),
          ],
        ),
        actions: [
          FilledButton(
              onPressed: () => Navigator.pop(context),
              child: Text(context.l10n.entendido)),
        ],
      ),
    );

/// Muestra la guía de bienvenida una sola vez, la primera vez que se abre el
/// menú principal con sesión (o como invitado).
class GuiaPrimeraVez extends StatefulWidget {
  final Widget child;
  const GuiaPrimeraVez({super.key, required this.child});

  @override
  State<GuiaPrimeraVez> createState() => _GuiaPrimeraVezState();
}

class _GuiaPrimeraVezState extends State<GuiaPrimeraVez> {
  @override
  void initState() {
    super.initState();
    () async {
      // Con una invitación abierta no se le encima nada: queda para después.
      if (await InvitacionPendiente.leer() != null) return;
      await _mostrarSiHaceFalta();
      if (!mounted) return;
      await preguntarEstadisticasSiHaceFalta(context);
    }();
  }

  Future<void> _mostrarSiHaceFalta() async {
    try {
      // En el arranque en frío currentUser todavía es null: Firebase restaura
      // la sesión un instante después y el StreamBuilder vuelve a construir,
      // pero initState no se ejecuta otra vez. Sin esperar, la guía se marcaba
      // solo en el dispositivo y reaparecía al reiniciar aunque la cuenta ya
      // la hubiera visto en otro celular.
      if (AuthService.currentUser == null) {
        try {
          await AuthService.authStateChanges().first.timeout(
                const Duration(seconds: 5),
                onTimeout: () => null,
              );
        } catch (_) {}
      }
      final prefs = await SharedPreferences.getInstance();
      if (prefs.getBool(kClaveGuiaVista) ?? false) return;
      // Con cuenta, la guía vista queda guardada en la cuenta: si ya la vio en
      // otro momento o en otro celular, no se vuelve a mostrar.
      final uid =
          AuthService.esUsuarioRegistrado ? AuthService.currentUser?.uid : null;
      if (uid != null && await UsuarioService.guiaVistaEnCuenta(uid)) {
        await prefs.setBool(kClaveGuiaVista, true);
        return;
      }
      await prefs.setBool(kClaveGuiaVista, true);
      if (uid != null) await UsuarioService.marcarGuiaVistaEnCuenta(uid);
    } catch (_) {
      return; // sin almacenamiento no se insiste
    }
    if (!mounted) return;
    await mostrarGuiaDeBienvenida(context);
    // Después de la guía, y solo esta vez: ¿qué quiere hacer hoy?
    if (!mounted) return;
    await mostrarTarjetasDeInicio(context);
  }

  @override
  Widget build(BuildContext context) => widget.child;
}

/// Las tres tarjetas "¿Qué querés hacer hoy?": se muestran una sola vez, justo
/// después de la guía de bienvenida de la primera vez, y llevan directo a lo
/// que la persona quiere hacer. Quien cierra sin elegir ve el inicio de siempre.
Future<void> mostrarTarjetasDeInicio(BuildContext context) async {
  final eleccion = await showModalBottomSheet<String>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (c) {
      final l = c.l10n;
      Widget tarjeta(String id, IconData icono, String titulo, String sub) =>
          Card(
            margin: const EdgeInsets.only(bottom: 10),
            child: ListTile(
              contentPadding:
                  const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
              leading: Icon(icono, size: 30, color: c.acento),
              title: Text(titulo,
                  style: const TextStyle(fontWeight: FontWeight.w600)),
              subtitle: Text(sub),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => Navigator.pop(c, id),
            ),
          );
      return SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(l.inicioTarjetasTitulo,
                  textAlign: TextAlign.center,
                  style: Theme.of(c).textTheme.titleLarge),
              const SizedBox(height: 14),
              tarjeta('musico', Icons.mic_external_on, l.tarjetaMusicoTitulo,
                  l.tarjetaMusicoSub),
              tarjeta('sonidista', Icons.tune, l.tarjetaSonidistaTitulo,
                  l.tarjetaSonidistaSub),
              tarjeta('grupo', Icons.calendar_month, l.tarjetaGrupoTitulo,
                  l.tarjetaGrupoSub),
              tarjeta('ejemplo', Icons.school_outlined, l.ejemploTitulo,
                  l.ejemploTarjetaSub),
              TextButton(
                  onPressed: () => Navigator.pop(c),
                  child: Text(l.tarjetasAhoraNo)),
            ],
          ),
        ),
      );
    },
  );
  if (eleccion == null || !context.mounted) return;
  final Widget destino = switch (eleccion) {
    'musico' => const UnirmeSalaScreen(),
    'sonidista' => const CrearSalaScreen(),
    'ejemplo' => const SalaEjemploScreen(),
    _ => const GruposScreen(),
  };
  await Navigator.push(context, MaterialPageRoute(builder: (_) => destino));
}

/// Sala de ejemplo: una práctica guiada para quien recién llega. Funciona toda
/// en el celular (no usa el servidor): se elige Más o Menos, qué cambiar, y se
/// ve cómo respondería el sonidista. Nada se envía a nadie.
class SalaEjemploScreen extends StatefulWidget {
  const SalaEjemploScreen({super.key});

  @override
  State<SalaEjemploScreen> createState() => _SalaEjemploScreenState();
}

class _SalaEjemploScreenState extends State<SalaEjemploScreen> {
  bool? _mas; // true = Más, false = Menos, null = todavía no eligió
  String? _pedido; // el pedido ya enviado (simulado)
  bool _respondido = false;
  int _tanda = 0; // invalida respuestas pendientes al reiniciar

  void _elegirCosa(String cosa) {
    final l = context.l10n;
    final modo = (_mas ?? true) ? l.modoMas : l.modoMenos;
    final tanda = _tanda;
    setState(() {
      _pedido = '$modo ${cosa.toLowerCase()}';
      _respondido = false;
    });
    Future.delayed(const Duration(milliseconds: 1200), () {
      if (mounted && tanda == _tanda) {
        setState(() => _respondido = true);
        EstadisticasService.evento('ejemplo_completado');
      }
    });
  }

  void _reiniciar() => setState(() {
        _tanda++;
        _mas = null;
        _pedido = null;
        _respondido = false;
      });

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final paso = _pedido != null
        ? (_respondido ? l.ejemploFin : l.ejemploPaso3)
        : (_mas == null ? l.ejemploPaso1 : l.ejemploPaso2);
    final cosas = [l.cronoInstVoz, l.cronoInstGuitarra, l.cronoInstTeclado];
    return Scaffold(
      appBar: AppBarAtras(title: Text(l.ejemploTitulo)),
      body: SafeArea(
        child: ListView(
          padding: rellenoFormulario(context),
          children: [
            Card(
              color: context.acento.withValues(alpha: 0.15),
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Row(children: [
                  Icon(Icons.info_outline, color: context.acento),
                  const SizedBox(width: 10),
                  Expanded(child: Text(l.ejemploAviso)),
                ]),
              ),
            ),
            const SizedBox(height: 16),
            Row(children: [
              Expanded(
                child: (_mas == true)
                    ? FilledButton.icon(
                        onPressed: () => setState(() => _mas = true),
                        icon: const Icon(Icons.arrow_upward),
                        label: Text(l.modoMas))
                    : OutlinedButton.icon(
                        onPressed: () => setState(() => _mas = true),
                        icon: const Icon(Icons.arrow_upward),
                        label: Text(l.modoMas)),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: (_mas == false)
                    ? FilledButton.icon(
                        onPressed: () => setState(() => _mas = false),
                        icon: const Icon(Icons.arrow_downward),
                        label: Text(l.modoMenos))
                    : OutlinedButton.icon(
                        onPressed: () => setState(() => _mas = false),
                        icon: const Icon(Icons.arrow_downward),
                        label: Text(l.modoMenos)),
              ),
            ]),
            const SizedBox(height: 12),
            Wrap(spacing: 8, runSpacing: 8, children: [
              for (final c in cosas)
                OutlinedButton(
                    onPressed: _mas == null ? null : () => _elegirCosa(c),
                    child: Text(c)),
            ]),
            const SizedBox(height: 24),
            Center(
                child: Text(l.misUltimosPedidos,
                    style: Theme.of(context).textTheme.labelMedium)),
            const SizedBox(height: 8),
            if (_pedido != null) ...[
              Text(_pedido!),
              if (_respondido)
                Text(l.ejemploRespuesta,
                    style: TextStyle(
                        color: context.acento, fontWeight: FontWeight.bold)),
            ],
            const SizedBox(height: 24),
            Center(child: Text(paso, textAlign: TextAlign.center)),
            if (_respondido) ...[
              const SizedBox(height: 16),
              FilledButton(
                  onPressed: () => Navigator.pushReplacement(
                      context,
                      MaterialPageRoute(
                          builder: (_) => const UnirmeSalaScreen())),
                  child: Text(l.ejemploBotonReal)),
              TextButton(onPressed: _reiniciar, child: Text(l.ejemploRepetir)),
            ],
          ],
        ),
      ),
    );
  }
}

/// Ayuda de una pantalla: para qué sirve y hasta tres pasos. No se abre sola:
/// la abre quien toca el "?" de la barra.
class AyudaPantalla {
  final String titulo;
  final String intro;
  final List<String> pasos;
  const AyudaPantalla(this.titulo, this.intro, this.pasos);
}

Future<void> mostrarAyuda(BuildContext context, AyudaPantalla a) =>
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (c) => SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(a.titulo, style: Theme.of(c).textTheme.titleLarge),
              const SizedBox(height: 4),
              Text(a.intro, style: Theme.of(c).textTheme.bodyMedium),
              const SizedBox(height: 14),
              for (var i = 0; i < a.pasos.length; i++)
                Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      CircleAvatar(
                        radius: 12,
                        backgroundColor: c.acento,
                        child: Text('${i + 1}',
                            style: const TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
                                color: Colors.black)),
                      ),
                      const SizedBox(width: 12),
                      Expanded(child: Text(a.pasos[i])),
                    ],
                  ),
                ),
              const SizedBox(height: 6),
              Align(
                alignment: Alignment.centerRight,
                child: FilledButton(
                    onPressed: () => Navigator.pop(c),
                    child: Text(c.l10n.entendido)),
              ),
            ],
          ),
        ),
      ),
    );

/// Una tarjeta que aparece arriba de la pantalla unos segundos, encima de
/// cualquier pantalla (también de un cifrado o un PDF abiertos). Va pegada al
/// borde de arriba, sobre la barra, para no tapar la letra ni los acordes; se
/// va sola o al tocarla.
class AvisoSuperior {
  static OverlayEntry? _entrada;
  static Timer? _reloj;

  static void mostrar(String etiqueta, String texto,
      {Duration duracion = const Duration(seconds: 5)}) {
    final overlay = navegadorGlobal.currentState?.overlay;
    if (overlay == null) return;
    quitar();
    _entrada = OverlayEntry(
        builder: (context) => _TarjetaAvisoSuperior(
            etiqueta: etiqueta, texto: texto, alTocar: quitar));
    overlay.insert(_entrada!);
    _reloj = Timer(duracion, quitar);
  }

  static void quitar() {
    _reloj?.cancel();
    _reloj = null;
    _entrada?.remove();
    _entrada = null;
  }
}

class _TarjetaAvisoSuperior extends StatelessWidget {
  final String etiqueta;
  final String texto;
  final VoidCallback alTocar;
  const _TarjetaAvisoSuperior(
      {required this.etiqueta, required this.texto, required this.alTocar});

  @override
  Widget build(BuildContext context) {
    final arriba = MediaQuery.paddingOf(context).top;
    return Positioned(
      top: arriba + 4,
      left: 8,
      right: 8,
      child: TweenAnimationBuilder<double>(
        tween: Tween(begin: 0, end: 1),
        duration: const Duration(milliseconds: 220),
        curve: Curves.easeOut,
        builder: (context, t, hijo) => Opacity(
          opacity: t,
          child: Transform.translate(
              offset: Offset(0, -16 * (1 - t)), child: hijo),
        ),
        child: Material(
          color: const Color(0xFF1B3A44),
          elevation: 6,
          borderRadius: BorderRadius.circular(12),
          child: InkWell(
            borderRadius: BorderRadius.circular(12),
            onTap: alTocar,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: const Color(0xFF22D3EE), width: 0.8),
              ),
              child: Row(children: [
                const Icon(Icons.headset_mic,
                    color: Color(0xFF22D3EE), size: 22),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(etiqueta,
                          style: const TextStyle(
                              color: Color(0xFF22D3EE), fontSize: 11)),
                      Text(texto,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                              color: Colors.white,
                              fontSize: 14,
                              fontWeight: FontWeight.w600)),
                    ],
                  ),
                ),
              ]),
            ),
          ),
        ),
      ),
    );
  }
}

/// La barra de arriba de las pantallas: igual que [AppBar], pero el botón para
/// volver dice "Atrás" en vez de ser solo una flecha. Si la pantalla trae su
/// propio botón a la izquierda ([leading]), se respeta.
class AppBarAtras extends StatelessWidget implements PreferredSizeWidget {
  final Widget? title;
  final List<Widget>? actions;
  final PreferredSizeWidget? bottom;
  final Widget? leading;
  final bool? centerTitle;
  final Color? backgroundColor;
  final Color? foregroundColor;
  final double? elevation;
  final double? toolbarHeight;

  const AppBarAtras({
    super.key,
    this.title,
    this.actions,
    this.bottom,
    this.leading,
    this.centerTitle,
    this.backgroundColor,
    this.foregroundColor,
    this.elevation,
    this.toolbarHeight,
  });

  @override
  Size get preferredSize => Size.fromHeight(
      (toolbarHeight ?? kToolbarHeight) + (bottom?.preferredSize.height ?? 0));

  @override
  Widget build(BuildContext context) {
    final puedeVolver =
        leading == null && (ModalRoute.of(context)?.canPop ?? false);
    return AppBar(
      title: title,
      actions: actions,
      bottom: bottom,
      centerTitle: centerTitle,
      backgroundColor: backgroundColor,
      foregroundColor: foregroundColor,
      elevation: elevation,
      toolbarHeight: toolbarHeight,
      automaticallyImplyLeading: false,
      leadingWidth: puedeVolver ? 104 : null,
      leading: leading ??
          (puedeVolver
              ? Align(
                  alignment: AlignmentDirectional.centerStart,
                  child: TextButton.icon(
                    onPressed: () => Navigator.maybePop(context),
                    icon: const Icon(Icons.arrow_back, size: 22),
                    label: Text(context.l10n.atras),
                    style: TextButton.styleFrom(
                      foregroundColor: foregroundColor ??
                          Theme.of(context).appBarTheme.foregroundColor ??
                          Theme.of(context).colorScheme.onSurface,
                      padding: const EdgeInsets.symmetric(horizontal: 8),
                      textStyle: const TextStyle(fontSize: 15),
                    ),
                  ),
                )
              : null),
    );
  }
}

/// El "?" de la barra de una pantalla: abre su ayuda.
class BotonAyuda extends StatelessWidget {
  final AyudaPantalla Function(AppLocalizations l) ayuda;
  const BotonAyuda(this.ayuda, {super.key});

  @override
  Widget build(BuildContext context) => IconButton(
        icon: const Icon(Icons.help_outline),
        tooltip: context.l10n.ayudaDeEstaPantalla,
        onPressed: () => mostrarAyuda(context, ayuda(context.l10n)),
      );
}

AyudaPantalla ayudaSala(AppLocalizations l) => AyudaPantalla(l.ayudaSalaTitulo,
    l.ayudaSalaIntro, [l.ayudaSalaPaso1, l.ayudaSalaPaso2, l.ayudaSalaPaso3]);
AyudaPantalla ayudaConsola(AppLocalizations l) => AyudaPantalla(
    l.ayudaConsolaTitulo,
    l.ayudaConsolaIntro,
    [l.ayudaConsolaPaso1, l.ayudaConsolaPaso2, l.ayudaConsolaPaso3]);
AyudaPantalla ayudaRepertorio(AppLocalizations l) => AyudaPantalla(
    l.ayudaRepertorioTitulo,
    l.ayudaRepertorioIntro,
    [l.ayudaRepertorioPaso1, l.ayudaRepertorioPaso2, l.ayudaRepertorioPaso3]);
AyudaPantalla ayudaSecuencias(AppLocalizations l) => AyudaPantalla(
    l.ayudaSecuenciasTitulo,
    l.ayudaSecuenciasIntro,
    [l.ayudaSecuenciasPaso1, l.ayudaSecuenciasPaso2, l.ayudaSecuenciasPaso3]);
AyudaPantalla ayudaCronogramaLista(AppLocalizations l) =>
    AyudaPantalla(l.ayudaCronogramaListaTitulo, l.ayudaCronogramaListaIntro, [
      l.ayudaCronogramaListaPaso1,
      l.ayudaCronogramaListaPaso2,
      l.ayudaCronogramaListaPaso3
    ]);
AyudaPantalla ayudaGrupo(AppLocalizations l) => AyudaPantalla(
    l.ayudaGrupoTitulo,
    l.ayudaGrupoIntro,
    [l.ayudaGrupoPaso1, l.ayudaGrupoPaso2, l.ayudaGrupoPaso3]);

/// La primera vez que alguien entra a una sala: dos pasos para mandar su
/// primer pedido. Una sola vez (recordado en el celular y en la cuenta).
Future<void> mostrarPistaDeLaSala(BuildContext context) async {
  if (!await UsuarioService.esPrimeraVez('pista_sala_vista')) return;
  if (!context.mounted) return;
  final l = context.l10n;
  await showDialog<void>(
    context: context,
    builder: (c) => AlertDialog(
      scrollable: true,
      icon: Icon(Icons.touch_app, color: c.acento),
      title: Text(l.pistaSalaTitulo),
      content: Text(l.pistaSalaTexto),
      actions: [
        FilledButton(
            onPressed: () => Navigator.pop(c), child: Text(l.entendido)),
      ],
    ),
  );
}

/// Pantalla vacía con un ícono, un título, una ayuda corta y, si corresponde,
/// el botón que lleva a hacer lo que falta.
class EstadoVacio extends StatelessWidget {
  final IconData icono;
  final String titulo;
  final String? ayuda;
  final String? textoBoton;
  final VoidCallback? alTocarBoton;
  const EstadoVacio({
    super.key,
    required this.icono,
    required this.titulo,
    this.ayuda,
    this.textoBoton,
    this.alTocarBoton,
  });

  @override
  Widget build(BuildContext context) => Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icono,
                  size: 56, color: context.acento.withValues(alpha: 0.7)),
              const SizedBox(height: 16),
              Text(titulo,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                      fontSize: 18, fontWeight: FontWeight.w600)),
              if (ayuda != null) ...[
                const SizedBox(height: 8),
                Text(ayuda!,
                    textAlign: TextAlign.center,
                    style: const TextStyle(fontSize: 14, color: Colors.grey)),
              ],
              if (textoBoton != null && alTocarBoton != null) ...[
                const SizedBox(height: 20),
                FilledButton.icon(
                  icon: const Icon(Icons.upload_file),
                  label: Text(textoBoton!),
                  onPressed: alTocarBoton,
                ),
              ],
            ],
          ),
        ),
      );
}

// --- SELECTOR DE IDENTIDAD DE COLOR ---

/// Menú hamburguesa de la barra superior. Con cuenta registrada: los accesos
/// que la persona mandó al menú desde el inicio (con Pro, en el orden que
/// eligió y reordenables arrastrando), Plan Pro, Configuración, Cómo funciona,
/// Política de privacidad y Cerrar sesión. Sin cuenta: solo Configuración. Con
/// Pro también es el destino al que se arrastran los botones del inicio.
class MenuHamburguesa extends StatefulWidget {
  final Color? colorIcono;
  final bool conCuenta;
  final VoidCallback? alSalir;

  const MenuHamburguesa(
      {super.key, this.colorIcono, this.conCuenta = false, this.alSalir});

  @override
  State<MenuHamburguesa> createState() => _MenuHamburguesaState();
}

class _MenuHamburguesaState extends State<MenuHamburguesa> {
  late final Stream<bool>? _pro =
      widget.conCuenta && AuthService.currentUser?.uid != null
          ? UsuarioService.streamEsPro(AuthService.currentUser!.uid)
          : null;

  // El menú es un MenuAnchor (y no un PopupMenuButton) porque no es una ruta
  // de navegación: mientras está abierto la pantalla de atrás sigue viva, y así
  // un botón del menú se puede arrastrar hacia afuera, al inicio.
  final MenuController _controlador = MenuController();

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<bool>(
      future:
          widget.conCuenta ? ProGratisService.soyAdmin() : Future.value(false),
      builder: (context, admin) => StreamBuilder<bool>(
        stream: _pro,
        builder: (context, pro) => ValueListenableBuilder<List<String>>(
          valueListenable: AccesosPersonales.menu,
          builder: (context, menu, _) => _menu(context, admin.data == true,
              kFuncionesProGratisPorAhora || pro.data == true, menu),
        ),
      ),
    );
  }

  /// Lo que pasa al elegir algo del menú (el menú se cierra antes).
  void _elegir(String valor) {
    _controlador.close();
    if (!mounted) return;
    Widget? pantalla = valor.startsWith('acc:')
        ? pantallaDeAcceso(valor.substring(4))
        : switch (valor) {
            'progratis' => const ProGratisScreen(),
            'plan' => const PlanProScreen(),
            'inicio' => const AccesosInicioScreen(),
            'colores' => const PaletaPickerScreen(),
            'idioma' => const IdiomaPickerScreen(),
            'alertas' => const AlertasScreen(),
            'estadisticas' => const EstadisticasScreen(),
            'eliminar' => const EliminarCuentaScreen(),
            'acerca' => const AcercaDeScreen(),
            'ejemplo' => const SalaEjemploScreen(),
            _ => null,
          };
    if (pantalla != null) {
      Navigator.push(context, MaterialPageRoute(builder: (_) => pantalla));
    } else if (valor == 'salir') {
      widget.alSalir?.call();
    } else if (valor == 'privacidad') {
      abrirPoliticaPrivacidad(context);
    } else if (valor == 'guia') {
      mostrarGuiaDeBienvenida(context);
    } else if (valor == 'instalar') {
      mostrarComoInstalar(context);
    }
  }

  Widget _item(String valor, String texto) => MenuItemButton(
        onPressed: () => _elegir(valor),
        child: Text(texto),
      );

  Widget _menu(
      BuildContext context, bool esAdmin, bool esPro, List<String> menu) {
    final conCuenta = widget.conCuenta;
    final enMenu = conCuenta && esPro ? menu : const <String>[];
    final boton = MenuAnchor(
      controller: _controlador,
      alignmentOffset: const Offset(0, 4),
      builder: (context, controlador, _) => IconButton(
        icon: Icon(Icons.menu, color: widget.colorIcono),
        tooltip: MaterialLocalizations.of(context).showMenuTooltip,
        onPressed: () =>
            controlador.isOpen ? controlador.close() : controlador.open(),
      ),
      menuChildren: [
        if (conCuenta) ...[
          if (enMenu.isNotEmpty)
            _EntradaAccesosMenu(
                ids: enMenu, alElegir: _elegir, alCerrar: _controlador.close),
          _item('plan', context.l10n.planPro),
          if (esAdmin) _item('progratis', context.l10n.proGratisTitulo),
        ],
        _ItemConfiguracion(conCuenta: conCuenta, alElegir: _elegir),
        _item('guia', context.l10n.comoFunciona),
        _item('ejemplo', context.l10n.ejemploTitulo),
        _item('privacidad', context.l10n.politicaDePrivacidad),
        _item('acerca', context.l10n.acercaDe),
        if (kIsWeb) _item('instalar', context.l10n.instalarApp),
        if (conCuenta) _item('salir', context.l10n.cerrarSesion),
      ],
    );
    if (!conCuenta) return boton;
    // Con Pro, el ícono es el destino de los botones que se arrastran del inicio.
    return DragTarget<String>(
      onWillAcceptWithDetails: (d) =>
          esPro && kAccesosDelInicio.contains(d.data),
      onAcceptWithDetails: (d) => AccesosPersonales.alMenu(d.data),
      builder: (context, candidatos, _) => AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          border: Border.all(
              color:
                  candidatos.isNotEmpty ? context.acento : Colors.transparent,
              width: 2),
        ),
        child: boton,
      ),
    );
  }
}

/// Los accesos que la persona mandó al menú ☰, uno debajo del otro. Se tocan
/// para abrirlos y, manteniéndolos apretados, se arrastran para ordenarlos.
class _EntradaAccesosMenu extends StatefulWidget {
  final List<String> ids;

  /// Elegir algo del menú (abrir una pantalla): recibe "acc:" + el acceso.
  final void Function(String valor) alElegir;

  /// Cierra el menú.
  final VoidCallback alCerrar;
  const _EntradaAccesosMenu(
      {required this.ids, required this.alElegir, required this.alCerrar});

  @override
  State<_EntradaAccesosMenu> createState() => _EntradaAccesosMenuState();
}

class _EntradaAccesosMenuState extends State<_EntradaAccesosMenu> {
  late List<String> _ids = [...widget.ids];

  void _soltar(String arrastrado, int destino) {
    final nuevo = moverAcceso(_ids, arrastrado, destino);
    if (mounted) setState(() => _ids = nuevo);
    AccesosPersonales.guardar(nuevo);
  }

  bool _menuCerrado = false;

  /// Mientras se arrastra un botón dentro del menú se puede ordenar ahí mismo;
  /// en cuanto el dedo sale del menú, este se cierra y el arrastre sigue por el
  /// inicio, donde se puede soltar entre los botones para sacarlo del menú.
  void _alMoverArrastre(DragUpdateDetails d) {
    if (_menuCerrado || !mounted) return;
    // El rectángulo del menú entero (el panel de Material que lo contiene); si
    // no se encuentra, el de esta lista con un margen.
    final panel = context.findAncestorRenderObjectOfType<RenderPhysicalShape>();
    final propia = context.findRenderObject();
    Rect? menu;
    if (panel != null && panel.attached && panel.hasSize) {
      menu = panel.localToGlobal(Offset.zero) & panel.size;
    } else if (propia is RenderBox && propia.attached && propia.hasSize) {
      menu = (propia.localToGlobal(Offset.zero) & propia.size).inflate(24);
    }
    if (menu == null || menu.inflate(8).contains(d.globalPosition)) return;
    _menuCerrado = true;
    widget.alCerrar();
  }

  Widget _fila(BuildContext context, String id, {required bool asa}) {
    final l = context.l10n;
    return ConstrainedBox(
      constraints: const BoxConstraints(minWidth: 220),
      child: InkWell(
        onTap: () => widget.alElegir('acc:$id'),
        child: Container(
          height: kMinInteractiveDimension,
          padding: const EdgeInsetsDirectional.only(start: 12, end: 8),
          child: Row(
            children: [
              Icon(iconoDeAcceso(id), size: 20),
              const SizedBox(width: 12),
              Expanded(child: Text(etiquetaDeAcceso(l, id))),
              if (asa) ...[
                // Sacarlo del menú y devolverlo al inicio (al final de sus botones).
                InkResponse(
                  radius: 18,
                  onTap: () {
                    AccesosPersonales.alInicio(id);
                    widget.alCerrar();
                  },
                  child: Tooltip(
                    message: l.accesosVolverAlInicio,
                    child: Icon(Icons.arrow_back,
                        size: 20,
                        color: Theme.of(context).colorScheme.onSurfaceVariant),
                  ),
                ),
                const SizedBox(width: 10),
                Icon(Icons.drag_handle,
                    size: 20,
                    color: Theme.of(context).colorScheme.onSurfaceVariant),
              ],
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding:
              const EdgeInsetsDirectional.only(start: 12, top: 6, bottom: 4),
          child: Text(l.accesosTusAccesos,
              style: TextStyle(
                  fontSize: 12,
                  color: Theme.of(context).colorScheme.onSurfaceVariant)),
        ),
        for (var i = 0; i < _ids.length; i++)
          DragTarget<String>(
            onWillAcceptWithDetails: (d) =>
                d.data != _ids[i] && _ids.contains(d.data),
            onAcceptWithDetails: (d) => _soltar(d.data, i),
            builder: (context, candidatos, _) => Container(
              decoration: BoxDecoration(
                border: Border(
                    top: BorderSide(
                        color: candidatos.isNotEmpty
                            ? context.acento
                            : Colors.transparent,
                        width: 2)),
              ),
              child: LongPressDraggable<String>(
                data: _ids[i],
                onDragUpdate: _alMoverArrastre,
                feedback: Material(
                  elevation: 6,
                  borderRadius: BorderRadius.circular(8),
                  child: SizedBox(
                      width: 240, child: _fila(context, _ids[i], asa: true)),
                ),
                childWhenDragging: Opacity(
                    opacity: 0.3, child: _fila(context, _ids[i], asa: true)),
                child: _fila(context, _ids[i], asa: true),
              ),
            ),
          ),
      ],
    );
  }
}

/// "Configuración" dentro del menú hamburguesa: al tocarla se despliegan
/// debajo "Colores" e "Idioma" (con animación y una flecha que indica si
/// está abierta). Al elegir una, el menú se cierra devolviendo 'colores' o
/// 'idioma' (lo resuelve MenuHamburguesa.onSelected).
class _ItemConfiguracion extends StatefulWidget {
  /// Con cuenta real se agrega "Eliminar mi cuenta" dentro del desplegable.
  final bool conCuenta;

  /// Lo que pasa al elegir una opción (cierra el menú y abre esa pantalla).
  final void Function(String valor) alElegir;

  const _ItemConfiguracion({this.conCuenta = false, required this.alElegir});

  @override
  State<_ItemConfiguracion> createState() => _ItemConfiguracionState();
}

class _ItemConfiguracionState extends State<_ItemConfiguracion> {
  bool _abierto = false;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final color = Theme.of(context).colorScheme.primary;
    Widget opcion(String valor, String texto, {Color? colorTexto}) => InkWell(
          onTap: () => widget.alElegir(valor),
          child: Container(
            height: kMinInteractiveDimension,
            alignment: AlignmentDirectional.centerStart,
            padding: const EdgeInsetsDirectional.only(start: 28, end: 12),
            decoration: BoxDecoration(
              border: BorderDirectional(
                  start: BorderSide(
                      color: color.withValues(alpha: 0.5), width: 2)),
            ),
            child: Text(texto, style: TextStyle(color: colorTexto)),
          ),
        );
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        InkWell(
          onTap: () => setState(() => _abierto = !_abierto),
          child: Container(
            height: kMinInteractiveDimension,
            padding: const EdgeInsetsDirectional.only(start: 12, end: 8),
            child: Row(
              children: [
                Expanded(child: Text(l.configuracion)),
                AnimatedRotation(
                  turns: _abierto ? 0.5 : 0,
                  duration: const Duration(milliseconds: 200),
                  child: Icon(Icons.keyboard_arrow_down, color: color),
                ),
              ],
            ),
          ),
        ),
        AnimatedSize(
          duration: const Duration(milliseconds: 200),
          curve: Curves.easeInOut,
          alignment: Alignment.topCenter,
          child: _abierto
              ? Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    opcion('colores', l.colores),
                    opcion('idioma', l.idioma),
                    opcion('alertas', l.alertas),
                    if (EstadisticasService.disponible)
                      opcion('estadisticas', l.estadTitulo),
                    if (widget.conCuenta)
                      opcion('inicio', l.accesosInicioTitulo),
                    if (widget.conCuenta)
                      opcion('eliminar', l.eliminarCuenta,
                          colorTexto: Colors.red),
                    Padding(
                      padding: const EdgeInsetsDirectional.only(
                          start: 28, top: 8, bottom: 8, end: 12),
                      child: Text(
                        l.versionApp(kVersionApp),
                        style: TextStyle(
                            fontSize: 12,
                            color:
                                Theme.of(context).colorScheme.onSurfaceVariant),
                      ),
                    ),
                  ],
                )
              : const SizedBox(width: double.infinity),
        ),
      ],
    );
  }
}

class PaletaPickerScreen extends StatelessWidget {
  const PaletaPickerScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final actual = SoundCheckProApp.of(context).paletaActual;

    final esOscuro = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      appBar: AppBarAtras(title: Text(context.l10n.colorDeLaApp)),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            context.l10n.elegiLaIdentidadVisualDe,
            style: TextStyle(
                fontSize: 13,
                color: Theme.of(context).colorScheme.onSurfaceVariant),
          ),
          const SizedBox(height: 20),
          for (final paleta in AppPalette.todas) ...[
            _PaletaCard(
              paleta: paleta,
              seleccionada: paleta.key == actual.key,
              oscuro: esOscuro,
              onTap: () => SoundCheckProApp.of(context).setPaleta(paleta),
            ),
            const SizedBox(height: 12),
          ],
        ],
      ),
    );
  }
}

// --- SELECTOR DE IDIOMA ---

/// Elegir el idioma de la app a mano. Mientras no se elija ninguno se usa el
/// del dispositivo (o español si no es uno de los de la app) y es el que
/// aparece marcado. Cada idioma aparece con su nombre en su propio idioma, así
/// se puede encontrar el propio aunque la app esté en otro. Se guarda en este
/// dispositivo (ver _SoundCheckProAppState.setIdioma).
class IdiomaPickerScreen extends StatelessWidget {
  const IdiomaPickerScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final app = SoundCheckProApp.of(context);
    // El elegido a mano o, si nunca se eligió, el que está en uso.
    final elegido = app.idiomaElegido ?? Localizations.localeOf(context);
    final acento = context.acento;

    Widget opcion(
        {required String titulo,
        String? detalle,
        required bool seleccionada,
        required VoidCallback onTap}) {
      return Padding(
        padding: const EdgeInsets.only(bottom: 10),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(14),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(14),
              border: Border.all(
                color: seleccionada
                    ? acento
                    : Theme.of(context).colorScheme.outlineVariant,
                width: seleccionada ? 2 : 1,
              ),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(titulo,
                          style: const TextStyle(
                              fontWeight: FontWeight.bold, fontSize: 16)),
                      if (detalle != null)
                        Text(
                          detalle,
                          style: TextStyle(
                              fontSize: 12,
                              color: Theme.of(context)
                                  .colorScheme
                                  .onSurfaceVariant),
                        ),
                    ],
                  ),
                ),
                Icon(
                  seleccionada
                      ? Icons.check_circle
                      : Icons.radio_button_unchecked,
                  color: seleccionada
                      ? acento
                      : Theme.of(context).colorScheme.outlineVariant,
                ),
              ],
            ),
          ),
        ),
      );
    }

    return Scaffold(
      appBar: AppBarAtras(title: Text(l.idioma)),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Padding(
            padding: const EdgeInsets.only(bottom: 16),
            child: Text(l.idiomaDescripcion),
          ),
          for (final (locale, nombre) in IdiomasApp.todos)
            opcion(
              titulo: nombre,
              seleccionada: elegido.languageCode == locale.languageCode,
              onTap: () => app.setIdioma(locale),
            ),
        ],
      ),
    );
  }
}

class _PaletaCard extends StatelessWidget {
  final AppPalette paleta;

  final bool seleccionada;

  final bool oscuro;

  final VoidCallback onTap;

  const _PaletaCard({
    required this.paleta,
    required this.seleccionada,
    required this.oscuro,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final acento = oscuro ? paleta.accentDark : paleta.accentLight;

    final fondo = oscuro ? paleta.bgDark : paleta.bgLight;

    final superficie = oscuro ? paleta.surfaceDark : paleta.surfaceLight;

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: seleccionada
                ? acento
                : Theme.of(context).colorScheme.outlineVariant,
            width: seleccionada ? 2 : 1,
          ),
        ),
        child: Row(
          children: [
            Row(
              children: [fondo, superficie, acento].map((c) {
                return Container(
                  width: 20,
                  height: 32,
                  margin: const EdgeInsets.only(right: 3),
                  decoration: BoxDecoration(
                      color: c, borderRadius: BorderRadius.circular(4)),
                );
              }).toList(),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(paleta.nombreMostrar(context.l10n),
                      style: const TextStyle(
                          fontWeight: FontWeight.bold, fontSize: 15)),
                  Text(paleta.tagMostrar(context.l10n),
                      style: TextStyle(
                          fontSize: 12,
                          color:
                              Theme.of(context).colorScheme.onSurfaceVariant)),
                ],
              ),
            ),
            Icon(
              seleccionada ? Icons.check_circle : Icons.radio_button_unchecked,
              color: seleccionada
                  ? acento
                  : Theme.of(context).colorScheme.outlineVariant,
            ),
          ],
        ),
      ),
    );
  }
}
