// Rol, menú de ingreso, accesos y archivos compartidos. Parte de main.dart (ver su lista de `part`).
part of '../main.dart';

// --- NOMBRE Y ROL RECORDADOS, Y SELECTOR DE ROL ---

/// Lo último que la persona usó al entrar o crear una sala (nombre y rol), para
/// mostrarlo ya cargado la próxima vez (se puede editar). Con cuenta, si nunca
/// entró a una sala, se toma el nombre y el rol de su perfil.
class DatosDeSalaRecordados {
  static const _kNombre = 'ultimo_nombre_sala';
  static String _kRol(bool crear) =>
      crear ? 'ultimo_rol_crear_sala' : 'ultimo_rol_unirse_sala';

  static Future<({String nombre, String rol})> cargar(
      {required bool crear}) async {
    var nombre = '';
    var rol = '';
    try {
      final prefs = await SharedPreferences.getInstance();
      nombre = prefs.getString(_kNombre) ?? '';
      rol = prefs.getString(_kRol(crear)) ?? '';
    } catch (_) {}
    if ((nombre.isEmpty || rol.isEmpty) && AuthService.esUsuarioRegistrado) {
      try {
        final perfil =
            await UsuarioService.obtenerPerfil(AuthService.currentUser!.uid);
        if (nombre.isEmpty) {
          nombre = (perfil?['nombre'] as String? ?? '').trim();
        }
        // El rol del perfil es el de la persona en la banda, no sirve para
        // crear una sala: ahí por defecto se entra como sonidista.
        if (rol.isEmpty && !crear) {
          rol = (perfil?['rol'] as String? ?? '').trim();
        }
      } catch (_) {}
    }
    if (crear && rol.isEmpty) rol = 'Sonidista';
    return (nombre: nombre, rol: rol);
  }

  static Future<void> guardar(
      {required String nombre,
      required String rol,
      required bool crear}) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      if (nombre.trim().isNotEmpty) {
        await prefs.setString(_kNombre, nombre.trim());
      }
      if (rol.trim().isNotEmpty) {
        await prefs.setString(_kRol(crear), rol.trim());
      }
    } catch (_) {}
  }
}

enum TipoRolSala { sonidista, musico, cantante, otro }

/// A qué ficha corresponde un rol ya escrito. Lo que no se reconoce (por ejemplo
/// "guitarra") se muestra como Músico con ese instrumento.
({TipoRolSala? tipo, String extra}) fichaDeRol(String rol) {
  final t = rol.trim();
  if (t.isEmpty) return (tipo: null, extra: '');
  if (esRolSonidista(t)) return (tipo: TipoRolSala.sonidista, extra: '');
  final n = _normalizarRol(t);
  if (n == 'musico') return (tipo: TipoRolSala.musico, extra: '');
  if (n == 'cantante') return (tipo: TipoRolSala.cantante, extra: '');
  return (tipo: TipoRolSala.musico, extra: t);
}

/// El rol que se guarda según la ficha elegida: el instrumento escrito, o el
/// nombre del rol si no escribió ninguno. Siempre en español (es lo que se
/// guarda y lee el resto de la app).
String rolSegunFicha(TipoRolSala? tipo, String extra) {
  final e = extra.trim();
  switch (tipo) {
    case TipoRolSala.sonidista:
      return 'Sonidista';
    case TipoRolSala.musico:
      return e.isEmpty ? 'Músico' : e;
    case TipoRolSala.cantante:
      return e.isEmpty ? 'Cantante' : e;
    case TipoRolSala.otro:
      return e;
    case null:
      return '';
  }
}

/// Fichas para elegir el rol (Sonidista, Músico, Cantante, Otro) y, según la
/// ficha, el instrumento o el rol a mano. Escribe el resultado en [controller].
class SelectorDeRol extends StatefulWidget {
  final TextEditingController controller;
  final bool intentado;
  final VoidCallback? alCambiar;
  const SelectorDeRol(
      {super.key,
      required this.controller,
      this.intentado = false,
      this.alCambiar});

  @override
  State<SelectorDeRol> createState() => _SelectorDeRolState();
}

class _SelectorDeRolState extends State<SelectorDeRol> {
  TipoRolSala? _tipo;
  final _extra = TextEditingController();

  @override
  void initState() {
    super.initState();
    final f = fichaDeRol(widget.controller.text);
    _tipo = f.tipo;
    _extra.text = f.extra;
    widget.controller.addListener(_desdeControlador);
  }

  /// Si desde afuera se cargó el rol (por ejemplo el último usado), se refleja.
  void _desdeControlador() {
    if (widget.controller.text == rolSegunFicha(_tipo, _extra.text)) return;
    final f = fichaDeRol(widget.controller.text);
    setState(() {
      _tipo = f.tipo;
      _extra.text = f.extra;
    });
  }

  @override
  void dispose() {
    widget.controller.removeListener(_desdeControlador);
    _extra.dispose();
    super.dispose();
  }

  void _publicar() {
    widget.controller.removeListener(_desdeControlador);
    widget.controller.text = rolSegunFicha(_tipo, _extra.text);
    widget.controller.addListener(_desdeControlador);
    widget.alCambiar?.call();
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final fichas = <(TipoRolSala, String)>[
      (TipoRolSala.sonidista, l.rolSonidista),
      (TipoRolSala.musico, l.rolMusico),
      (TipoRolSala.cantante, l.rolCantante),
      (TipoRolSala.otro, l.rolOtro),
    ];
    final falta = widget.intentado && widget.controller.text.trim().isEmpty;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(l.tuRolEnEstaSala, style: Theme.of(context).textTheme.bodySmall),
        const SizedBox(height: 6),
        Wrap(
          spacing: 8,
          runSpacing: 4,
          children: [
            for (final (tipo, nombre) in fichas)
              ChoiceChip(
                label: Text(nombre),
                selected: _tipo == tipo,
                onSelected: (_) {
                  // Al cambiar de ficha, el instrumento o rol escrito se limpia.
                  if (_tipo != tipo) _extra.clear();
                  setState(() => _tipo = tipo);
                  _publicar();
                },
              ),
          ],
        ),
        if (_tipo == TipoRolSala.musico ||
            _tipo == TipoRolSala.cantante ||
            _tipo == TipoRolSala.otro) ...[
          const SizedBox(height: 10),
          TextField(
            controller: _extra,
            textCapitalization: TextCapitalization.sentences,
            maxLength: 40,
            onChanged: (_) => _publicar(),
            decoration: InputDecoration(
              labelText: _tipo == TipoRolSala.otro
                  ? l.tuRolEscribilo
                  : l.instrumentoOpcional,
              counterText: '',
              border: const OutlineInputBorder(),
            ),
          ),
        ],
        const SizedBox(height: 6),
        Text(
          falta
              ? l.escribiTuRol
              : _tipo == null
                  ? ''
                  : _tipo == TipoRolSala.sonidista
                      ? l.rolEntraConsola
                      : l.rolEntraPedidos,
          style: Theme.of(context).textTheme.bodySmall?.copyWith(
              color: falta ? Theme.of(context).colorScheme.error : null),
        ),
      ],
    );
  }
}

// --- MENÚ DE INGRESO ---

class IngressMenuScreen extends StatelessWidget {
  const IngressMenuScreen({super.key});

  Future<void> _cerrarSesionCuenta(BuildContext context) async {
    await AuthService.signOut();

    if (!context.mounted) return;

    Navigator.pushAndRemoveUntil(
      context,
      MaterialPageRoute(builder: (_) => const BienvenidaScreen()),
      (route) => false,
    );
  }

  /// Se rehace cuando Firebase termina de restaurar la sesión: al abrir la app
  /// puede tardar un instante y la persona no cerró sesión (en celulares
  /// lentos parecía que la app la había cerrado sola).
  @override
  Widget build(BuildContext context) => StreamBuilder<User?>(
        stream: AuthService.authStateChanges(),
        initialData: AuthService.currentUser,
        builder: (context, _) => _construir(context),
      );

  Widget _construir(BuildContext context) {
    final isLight = Theme.of(context).brightness == Brightness.light;

    final user = AuthService.currentUser;

    final registrado = AuthService.esUsuarioRegistrado;

    return Scaffold(
      appBar: AppBarAtras(
        backgroundColor: Colors.transparent,
        leading: IconButton(
          icon: Icon(isLight ? Icons.wb_sunny : Icons.nightlight_round),
          tooltip: context.l10n.modoClaroOscuroParaEl,
          onPressed: () => SoundCheckProApp.of(context).toggleTheme(),
        ),
        actions: [
          if (!registrado)
            IconButton(
              icon: const Icon(Icons.login),
              tooltip: context.l10n.iniciarSesion,
              onPressed: () => Navigator.push(context,
                  MaterialPageRoute(builder: (_) => const AuthScreen())),
            ),
          MenuHamburguesa(
            conCuenta: registrado,
            alSalir: () => _cerrarSesionCuenta(context),
          ),
        ],
      ),
      body: GuiaPrimeraVez(
        child: SafeArea(
          child: LayoutBuilder(
            builder: (context, constraints) => SingleChildScrollView(
              padding: rellenoFormulario(context),
              child: ConstrainedBox(
                constraints:
                    BoxConstraints(minHeight: constraints.maxHeight - 48),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const LogoApp(tamano: 96),
                    const SizedBox(height: 24),
                    const Text(
                      'SOUND CHECK PRO',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                          fontSize: 28,
                          fontWeight: FontWeight.bold,
                          letterSpacing: 2),
                    ),
                    if (registrado) ...[
                      const SizedBox(height: 8),
                      Text(
                        context.l10n.sesion(
                            user!.email ?? user.displayName ?? user.uid),
                        textAlign: TextAlign.center,
                        style:
                            const TextStyle(fontSize: 12, color: Colors.grey),
                      ),
                    ],
                    const SizedBox(height: 48),
                    FilledButton.icon(
                      icon: const Icon(Icons.add),
                      label: Text(context.l10n.crearNuevaSala),
                      onPressed: () => Navigator.push(
                          context,
                          MaterialPageRoute(
                              builder: (_) => const CrearSalaScreen())),
                      style: FilledButton.styleFrom(
                          padding: const EdgeInsets.all(16)),
                    ),
                    const SizedBox(height: 12),
                    OutlinedButton.icon(
                      icon: const Icon(Icons.login),
                      label: Text(context.l10n.unirmeASala),
                      onPressed: () => Navigator.push(
                          context,
                          MaterialPageRoute(
                              builder: (_) => const UnirmeSalaScreen())),
                      style: OutlinedButton.styleFrom(
                          padding: const EdgeInsets.all(16)),
                    ),
                    const SizedBox(height: 12),
                    if (registrado) _AccesosDeCuenta(uid: user!.uid),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

// --- ACCESOS DEL INICIO PERSONALIZABLES (PRO) ---

/// Los botones de la pantalla de inicio que una cuenta Pro puede mandar al menú
/// ☰ y ordenar ahí. "Crear nueva sala" y "Unirme a sala" siempre están en el
/// inicio. Este es el orden en que se ven en el inicio.
const List<String> kAccesosDelInicio = [
  'salas',
  'cronograma',
  'frases',
  'repertorio',
  'secuencias',
];

/// Lo que viene guardado (de la cuenta o del dispositivo) pasado a una lista
/// limpia: solo accesos que existen, sin repetidos y en el mismo orden.
List<String> accesosMenuValidos(Object? crudo) {
  if (crudo is! List) return const [];
  final salida = <String>[];
  for (final x in crudo) {
    if (x is String && kAccesosDelInicio.contains(x) && !salida.contains(x)) {
      salida.add(x);
    }
  }
  return salida;
}

/// Los que quedan en el inicio, en el orden que eligió la persona ([orden]):
/// todos menos los que están en el menú. Los que no figuran en [orden] van al
/// final, en su orden de siempre.
List<String> accesosEnInicio(List<String> menu,
    [List<String> orden = const []]) {
  final salida = <String>[];
  for (final id in [...orden, ...kAccesosDelInicio]) {
    if (kAccesosDelInicio.contains(id) &&
        !menu.contains(id) &&
        !salida.contains(id)) {
      salida.add(id);
    }
  }
  return salida;
}

/// Pone [id] en la lista [destino] (la del inicio o la del menú) antes de lo
/// que hoy está en la posición [posicion] (o al final si es la última o más),
/// sacándolo de donde estaba. Devuelve las dos listas nuevas: (inicio, menú).
({List<String> inicio, List<String> menu}) colocarAcceso({
  required List<String> inicio,
  required List<String> menu,
  required String id,
  required bool enMenu,
  required int posicion,
}) {
  final destinoActual = enMenu ? menu : inicio;
  var pos = posicion.clamp(0, destinoActual.length);
  // Si ya estaba en esa lista y más arriba que el lugar elegido, al sacarlo
  // todo lo de abajo sube un puesto.
  final antes = destinoActual.indexOf(id);
  if (antes >= 0 && antes < pos) pos--;
  final nuevoInicio = [...inicio]..remove(id);
  final nuevoMenu = [...menu]..remove(id);
  final lista = enMenu ? nuevoMenu : nuevoInicio;
  lista.insert(pos.clamp(0, lista.length), id);
  return (inicio: nuevoInicio, menu: nuevoMenu);
}

/// Pone [id] en la posición [destino] de [lista] (los demás se corren).
List<String> moverAcceso(List<String> lista, String id, int destino) {
  final de = lista.indexOf(id);
  if (de < 0 || destino < 0 || destino >= lista.length) return lista;
  return [...lista]
    ..removeAt(de)
    ..insert(destino, id);
}

/// Texto con la primera letra en mayúscula y el resto en minúscula ("MIS SALAS"
/// -> "Mis salas"), para los accesos dentro del menú.
String capitalizarTexto(String s) =>
    s.isEmpty ? s : s[0].toUpperCase() + s.substring(1).toLowerCase();

IconData iconoDeAcceso(String id) => switch (id) {
      'salas' => Icons.history,
      'cronograma' => Icons.calendar_month,
      'frases' => Icons.chat_bubble_outline,
      'repertorio' => Icons.library_music,
      _ => Icons.graphic_eq,
    };

/// El texto de un acceso: en mayúsculas para el botón del inicio, normal para
/// el menú y los ajustes.
String etiquetaDeAcceso(AppLocalizations l, String id, {bool boton = false}) {
  final t = switch (id) {
    'salas' => l.misSalas,
    'cronograma' => l.cronograma,
    'frases' => l.misFrases,
    'repertorio' => l.miRepertorio,
    _ => l.misSecuencias,
  };
  return boton ? t.toUpperCase() : capitalizarTexto(t);
}

Widget pantallaDeAcceso(String id) => switch (id) {
      'salas' => const MisSalasScreen(),
      'cronograma' => const GruposScreen(),
      'frases' => const FrasesAdminScreen(),
      'repertorio' => const MiRepertorioScreen(),
      _ => const MisSecuenciasScreen(),
    };

/// Qué accesos mandó cada persona al menú ☰, y en qué orden. Se guarda en la
/// cuenta (para que la acompañe en el celular y en la web) y también en este
/// dispositivo (para verse de inmediato y sin conexión). Es una función Pro.
class AccesosPersonales {
  static const _clave = 'accesos_menu';
  static const _claveVieja = 'accesos_en_inicio';
  static const _claveAviso = 'aviso_accesos_visto';

  static final ValueNotifier<List<String>> menu =
      ValueNotifier<List<String>>(const []);

  /// El orden de los botones que están en el inicio (los que se ven ahí son
  /// [accesosEnInicio] de [menu] y de este orden).
  static final ValueNotifier<List<String>> inicioOrden =
      ValueNotifier<List<String>>(const []);

  static const _claveInicio = 'accesos_inicio_orden';

  static bool _iguales(List<String> a, List<String> b) {
    if (a.length != b.length) return false;
    for (var i = 0; i < a.length; i++) {
      if (a[i] != b[i]) return false;
    }
    return true;
  }

  /// Lee lo guardado en este dispositivo. Quien había sacado del inicio los tres
  /// accesos con el interruptor anterior los conserva en el menú.
  static Future<void> cargar() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final guardado = prefs.getStringList(_clave);
      if (guardado != null) {
        menu.value = accesosMenuValidos(guardado);
      } else if (prefs.getBool(_claveVieja) == false) {
        menu.value = const ['frases', 'repertorio', 'secuencias'];
      }
      final orden = prefs.getStringList(_claveInicio);
      if (orden != null) inicioOrden.value = accesosMenuValidos(orden);
    } catch (_) {}
  }

  static Future<void> _guardarLocal(List<String> ids,
      [List<String>? inicio]) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setStringList(_clave, ids);
      if (inicio != null) await prefs.setStringList(_claveInicio, inicio);
    } catch (_) {}
  }

  /// El orden del inicio que dice la cuenta (si no tiene nada guardado, no se
  /// toca lo de este dispositivo).
  static void aplicarInicioDeLaCuenta(Object? crudo) {
    if (crudo is! List) return;
    final nuevo = accesosMenuValidos(crudo);
    if (_iguales(nuevo, inicioOrden.value)) return;
    inicioOrden.value = nuevo;
    _guardarLocal(menu.value, nuevo);
  }

  /// Guarda las dos listas: qué hay en el menú ☰ y el orden del inicio.
  static Future<void> guardarTodo(
      List<String> nuevoMenu, List<String> nuevoInicio) async {
    final m = accesosMenuValidos(nuevoMenu);
    final i = accesosMenuValidos(nuevoInicio);
    menu.value = m;
    inicioOrden.value = i;
    await _guardarLocal(m, i);
    try {
      if (AuthService.esUsuarioRegistrado) {
        final uid = AuthService.currentUser?.uid;
        if (uid != null) await UsuarioService.guardarAccesos(uid, m, i);
      }
    } catch (_) {}
  }

  /// Pone [id] en el inicio o en el menú, en la posición [posicion] de esa lista
  /// (antes de lo que está ahí), desde donde esté. Sirve para ordenar dentro de
  /// una lista y para pasar de una a la otra arrastrando.
  static Future<void> colocar(String id,
      {required bool enMenu, required int posicion}) {
    final r = colocarAcceso(
      inicio: accesosEnInicio(menu.value, inicioOrden.value),
      menu: menu.value,
      id: id,
      enMenu: enMenu,
      posicion: posicion,
    );
    return guardarTodo(r.menu, r.inicio);
  }

  /// Lo que dice la cuenta manda sobre lo de este dispositivo; si la cuenta
  /// todavía no tiene nada guardado, no se toca.
  static void aplicarDeLaCuenta(Object? crudo) {
    if (crudo is! List) return;
    final nuevo = accesosMenuValidos(crudo);
    if (_iguales(nuevo, menu.value)) return;
    menu.value = nuevo;
    _guardarLocal(nuevo);
  }

  /// Guarda qué hay en el menú ☰ (y su orden); el orden del inicio queda como
  /// está.
  static Future<void> guardar(List<String> nuevo) =>
      guardarTodo(nuevo, inicioOrden.value);

  static Future<void> alMenu(String id) =>
      guardar([...menu.value.where((x) => x != id), id]);

  static Future<void> alInicio(String id) =>
      guardar([...menu.value.where((x) => x != id)]);

  /// Todo como al principio: nada en el menú y el inicio en su orden de siempre.
  static Future<void> reiniciar() => guardarTodo(const [], const []);

  /// Al cerrar sesión no se arrastra el orden de la cuenta anterior.
  static Future<void> limpiarLocal() async {
    menu.value = const [];
    inicioOrden.value = const [];
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove(_clave);
      await prefs.remove(_claveVieja);
      await prefs.remove(_claveInicio);
    } catch (_) {}
  }

  static Future<bool> avisoVisto() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      return prefs.getBool(_claveAviso) ?? false;
    } catch (_) {
      return true;
    }
  }

  static Future<void> marcarAvisoVisto() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool(_claveAviso, true);
    } catch (_) {}
  }
}

/// Configuración → Pantalla de inicio: qué botones están en el inicio y cuáles
/// en el menú ☰, para devolverlos al inicio y ordenar los del menú.
class AccesosInicioScreen extends StatelessWidget {
  const AccesosInicioScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final uid = AuthService.currentUser?.uid;
    return Scaffold(
      appBar: AppBarAtras(title: Text(l.accesosInicioTitulo)),
      body: SafeArea(
        child: StreamBuilder<bool>(
          stream: uid == null
              ? const Stream<bool>.empty()
              : UsuarioService.streamEsPro(uid),
          builder: (context, snapshot) {
            final puede = kFuncionesProGratisPorAhora || snapshot.data == true;
            if (!puede) {
              return ListView(
                padding: rellenoFormulario(context),
                children: [
                  Text(l.accesosProAviso),
                  const SizedBox(height: 16),
                  FilledButton(
                      onPressed: () => Navigator.push(
                          context,
                          MaterialPageRoute(
                              builder: (_) => const PlanProScreen())),
                      child: Text(l.planPro)),
                ],
              );
            }
            return ListenableBuilder(
              listenable: Listenable.merge(
                  [AccesosPersonales.menu, AccesosPersonales.inicioOrden]),
              builder: (context, _) {
                final menu = AccesosPersonales.menu.value;
                final enInicio =
                    accesosEnInicio(menu, AccesosPersonales.inicioOrden.value);
                final anchoArrastre =
                    min(MediaQuery.sizeOf(context).width - 32, 380.0);

                Widget borde(bool candidato, Widget hijo,
                        {double alto = 0, Alignment? alinear}) =>
                    Container(
                      constraints: BoxConstraints(minHeight: alto),
                      alignment: alinear,
                      decoration: BoxDecoration(
                        border: Border(
                            top: BorderSide(
                                color: candidato
                                    ? context.acento
                                    : Colors.transparent,
                                width: 3)),
                      ),
                      child: hijo,
                    );

                // Una fila que se mantiene apretada y se arrastra, y a la vez
                // es un lugar donde soltar a otra (queda justo arriba).
                Widget fila(String id, {required bool enMenu, required int i}) {
                  final contenido = ListTile(
                    leading: Icon(iconoDeAcceso(id)),
                    title: Text(etiquetaDeAcceso(l, id)),
                    trailing: Row(mainAxisSize: MainAxisSize.min, children: [
                      IconButton(
                        tooltip: enMenu
                            ? l.accesosVolverAlInicio
                            : l.accesosMandarAlMenu,
                        icon: Icon(
                            enMenu ? Icons.arrow_back : Icons.arrow_forward),
                        onPressed: () => enMenu
                            ? AccesosPersonales.alInicio(id)
                            : AccesosPersonales.alMenu(id),
                      ),
                      Icon(Icons.drag_handle,
                          color:
                              Theme.of(context).colorScheme.onSurfaceVariant),
                    ]),
                  );
                  return DragTarget<String>(
                    onWillAcceptWithDetails: (d) =>
                        d.data != id && kAccesosDelInicio.contains(d.data),
                    onAcceptWithDetails: (d) => AccesosPersonales.colocar(
                        d.data,
                        enMenu: enMenu,
                        posicion: i),
                    builder: (context, candidatos, _) => borde(
                      candidatos.isNotEmpty,
                      LongPressDraggable<String>(
                        data: id,
                        feedback: Material(
                          elevation: 6,
                          borderRadius: BorderRadius.circular(8),
                          child:
                              SizedBox(width: anchoArrastre, child: contenido),
                        ),
                        childWhenDragging:
                            Opacity(opacity: 0.3, child: contenido),
                        child: contenido,
                      ),
                    ),
                  );
                }

                // El espacio de abajo de cada lista, para soltar al final (y,
                // si la lista está vacía, para soltar el primero).
                Widget alFinal(
                        {required bool enMenu,
                        required int n,
                        String? vacio}) =>
                    DragTarget<String>(
                      onWillAcceptWithDetails: (d) =>
                          kAccesosDelInicio.contains(d.data),
                      onAcceptWithDetails: (d) => AccesosPersonales.colocar(
                          d.data,
                          enMenu: enMenu,
                          posicion: n),
                      builder: (context, candidatos, _) => borde(
                        candidatos.isNotEmpty,
                        vacio == null
                            ? const SizedBox.shrink()
                            : Padding(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 16, vertical: 8),
                                child: Text(vacio,
                                    style:
                                        Theme.of(context).textTheme.bodySmall),
                              ),
                        alto: 44,
                        alinear: Alignment.centerLeft,
                      ),
                    );

                return ListView(
                  padding: rellenoFormulario(context),
                  children: [
                    Text(l.accesosArrastrarAyuda,
                        style: Theme.of(context).textTheme.bodySmall),
                    const SizedBox(height: 12),
                    Text(l.accesosEnElInicio,
                        style: Theme.of(context).textTheme.titleSmall),
                    for (var i = 0; i < enInicio.length; i++)
                      fila(enInicio[i], enMenu: false, i: i),
                    alFinal(
                        enMenu: false,
                        n: enInicio.length,
                        vacio: enInicio.isEmpty ? l.accesosInicioVacio : null),
                    const SizedBox(height: 8),
                    Text(l.accesosEnElMenu,
                        style: Theme.of(context).textTheme.titleSmall),
                    for (var i = 0; i < menu.length; i++)
                      fila(menu[i], enMenu: true, i: i),
                    alFinal(
                        enMenu: true,
                        n: menu.length,
                        vacio: menu.isEmpty ? l.accesosMenuVacio : null),
                    const SizedBox(height: 16),
                    Align(
                      alignment: AlignmentDirectional.centerStart,
                      child: TextButton(
                          onPressed: (menu.isEmpty &&
                                  AccesosPersonales.inicioOrden.value.isEmpty)
                              ? null
                              : AccesosPersonales.reiniciar,
                          child: Text(l.accesosVolverATodo)),
                    ),
                  ],
                );
              },
            );
          },
        ),
      ),
    );
  }
}

/// Cuánto de la pantalla de pedidos ocupan las frases; el resto es "Mis
/// últimos pedidos". La persona lo ajusta arrastrando la barrita que las
/// separa y queda guardado en este dispositivo.
class DivisionPedidos {
  static const _clave = 'division_pedidos';
  static const double minimo = 0.2;
  static const double maximo = 0.85;
  static const double inicial = 0.6;
  static final ValueNotifier<double> frases = ValueNotifier<double>(inicial);

  static double limitar(double v) => v.clamp(minimo, maximo).toDouble();

  static Future<void> cargar() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      frases.value = limitar(prefs.getDouble(_clave) ?? inicial);
    } catch (_) {}
  }

  static Future<void> guardar(double valor) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setDouble(_clave, limitar(valor));
    } catch (_) {}
  }
}

/// Un candado para los botones que son de la versión paga. Al mantenerlo
/// apretado dice "Solo app paga".
class IconoSoloPago extends StatelessWidget {
  const IconoSoloPago({super.key});

  @override
  Widget build(BuildContext context) => Tooltip(
        message: context.l10n.soloAppPaga,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: () => Navigator.push(context,
              MaterialPageRoute(builder: (_) => const PlanProScreen())),
          child: const Padding(
            padding: EdgeInsets.all(4),
            child: Icon(Icons.lock_outline, size: 18),
          ),
        ),
      );
}

/// Qué incluye el plan Pro, en qué estado está tu cuenta y, con el cobro
/// encendido (ver cobro.dart), cómo suscribirse. En Android se paga solo por
/// Google Play, sin enlaces a otro medio de pago (política de Google Play).
class PlanProScreen extends StatelessWidget {
  const PlanProScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final uid = AuthService.currentUser?.uid;
    Widget beneficio(IconData icono, String texto) => Padding(
          padding: const EdgeInsets.symmetric(vertical: 8),
          child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Icon(icono, color: context.acento),
            const SizedBox(width: 12),
            Expanded(child: Text(texto, style: const TextStyle(fontSize: 15))),
          ]),
        );
    return Scaffold(
      appBar: AppBarAtras(title: Text(l.planPro)),
      body: SafeArea(
        child: ListView(
          padding: rellenoFormulario(context),
          children: [
            Icon(Icons.workspace_premium, size: 56, color: context.acento),
            const SizedBox(height: 12),
            Text(l.planProSubtitulo,
                textAlign: TextAlign.center,
                style:
                    const TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
            if (kFuncionesProGratisPorAhora) ...[
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: context.acento.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(10),
                  border:
                      Border.all(color: context.acento.withValues(alpha: 0.4)),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(Icons.celebration_outlined, color: context.acento),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(l.planProLanzamiento,
                          style: const TextStyle(fontSize: 14)),
                    ),
                  ],
                ),
              ),
            ],
            const SizedBox(height: 20),
            beneficio(Icons.library_music, l.planProRepertorio),
            beneficio(Icons.graphic_eq, l.planProSecuencias),
            beneficio(Icons.history, l.planProSalas),
            beneficio(Icons.swap_vert, l.planProTono),
            beneficio(Icons.cloud_upload_outlined, l.planProEspacio),
            const SizedBox(height: 16),
            if (CobroService.disponible && uid != null)
              const SeccionCompraPro()
            else
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Text(kCobroActivo ? l.proSoloAndroid : l.planProPrecio,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                          fontSize: 16, fontWeight: FontWeight.bold)),
                ),
              ),
            if (uid != null)
              StreamBuilder<bool>(
                stream: UsuarioService.streamEsPro(uid),
                builder: (context, snapshot) => Padding(
                  padding: const EdgeInsets.only(top: 12),
                  child: Text(
                      snapshot.data == true
                          ? l.planProTuPlanPro
                          : l.planProTuPlanGratis,
                      textAlign: TextAlign.center,
                      style: const TextStyle(color: Colors.grey)),
                ),
              ),
            const SizedBox(height: 24),
            Text(l.planProSiempreGratis,
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 13, color: Colors.grey)),
          ],
        ),
      ),
    );
  }
}

/// Los botones de la cuenta en la pantalla de inicio (Mis salas, Cronograma,
/// Mis frases, Mi repertorio, Mis secuencias y Acceso sonidista). Con la versión
/// Pro se mantienen apretados y se arrastran al ícono ☰ para dejarlos en el
/// menú; quien no la tiene los ve siempre en el inicio, con el candado en los
/// de la app paga (mientras [kFuncionesProGratisPorAhora] sea true se ven
/// normales).
class _AccesosDeCuenta extends StatefulWidget {
  final String uid;
  const _AccesosDeCuenta({required this.uid});

  @override
  State<_AccesosDeCuenta> createState() => _AccesosDeCuentaState();
}

class _AccesosDeCuentaState extends State<_AccesosDeCuenta> {
  late final Stream<bool> _pro = UsuarioService.streamEsPro(widget.uid);
  StreamSubscription<Object?>? _cuenta;
  StreamSubscription<Object?>? _cuentaInicio;
  bool _avisoRevisado = false;

  @override
  void initState() {
    super.initState();
    _cuenta = UsuarioService.streamAccesosMenu(widget.uid)
        .listen(AccesosPersonales.aplicarDeLaCuenta, onError: (_) {});
    _cuentaInicio = UsuarioService.streamAccesosInicio(widget.uid)
        .listen(AccesosPersonales.aplicarInicioDeLaCuenta, onError: (_) {});
  }

  @override
  void dispose() {
    _cuenta?.cancel();
    _cuentaInicio?.cancel();
    super.dispose();
  }

  /// La primera vez que una cuenta Pro puede personalizar el inicio, se le
  /// cuenta cómo (después de la guía de bienvenida, para no encimar los dos).
  Future<void> _avisarSiHaceFalta() async {
    if (_avisoRevisado) return;
    _avisoRevisado = true;
    try {
      final prefs = await SharedPreferences.getInstance();
      if (!(prefs.getBool(kClaveGuiaVista) ?? false)) {
        _avisoRevisado = false;
        return;
      }
    } catch (_) {
      return;
    }
    if (await InvitacionPendiente.leer() != null) {
      _avisoRevisado = false;
      return;
    }
    if (await AccesosPersonales.avisoVisto() || !mounted) return;
    await AccesosPersonales.marcarAvisoVisto();
    if (!mounted) return;
    final l = context.l10n;
    await showDialog<void>(
      context: context,
      builder: (c) => AlertDialog(
        scrollable: true,
        icon: Icon(Icons.open_with, color: c.acento),
        title: Text(l.accesosPersonalizarTitulo),
        content: Text(l.accesosPersonalizarAviso),
        actions: [
          FilledButton(
              onPressed: () => Navigator.pop(c), child: Text(l.entendido)),
        ],
      ),
    );
  }

  void _avisoSoloPro() {
    final l = context.l10n;
    ScaffoldMessenger.of(context)
      ..clearSnackBars()
      ..showSnackBar(SnackBar(
        content: Text(l.accesosProAviso),
        action: SnackBarAction(
          label: l.planPro,
          onPressed: () => Navigator.push(context,
              MaterialPageRoute(builder: (_) => const PlanProScreen())),
        ),
      ));
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    return StreamBuilder<bool>(
      stream: _pro,
      builder: (context, snapshot) {
        final esPro = kFuncionesProGratisPorAhora || snapshot.data == true;
        // Mientras carga no se apaga el botón (evita un parpadeo); en el modo
        // lanzamiento no se apaga nunca.
        final noEsPro = !kFuncionesProGratisPorAhora &&
            snapshot.hasData &&
            snapshot.data != true;
        if (esPro) {
          WidgetsBinding.instance
              .addPostFrameCallback((_) => _avisarSiHaceFalta());
        }
        Widget boton(String id) {
          final soloPago = id == 'repertorio' || id == 'secuencias';
          final visual = Opacity(
            opacity: soloPago && noEsPro ? 0.5 : 1,
            child: OutlinedButton.icon(
              icon: Icon(iconoDeAcceso(id)),
              label: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Flexible(child: Text(etiquetaDeAcceso(l, id, boton: true))),
                  if (soloPago && noEsPro) ...[
                    const SizedBox(width: 8),
                    const IconoSoloPago(),
                  ],
                ],
              ),
              onPressed: () => Navigator.push(context,
                  MaterialPageRoute(builder: (_) => pantallaDeAcceso(id))),
              style:
                  OutlinedButton.styleFrom(padding: const EdgeInsets.all(16)),
            ),
          );
          if (!esPro) {
            return GestureDetector(
                behavior: HitTestBehavior.deferToChild,
                onLongPress: _avisoSoloPro,
                child: visual);
          }
          return LongPressDraggable<String>(
            data: id,
            feedback: Material(
              color: Colors.transparent,
              child: SizedBox(
                  width: min(MediaQuery.sizeOf(context).width - 48, 420.0),
                  child: Opacity(opacity: 0.9, child: visual)),
            ),
            childWhenDragging: Opacity(opacity: 0.3, child: visual),
            child: visual,
          );
        }

        return ListenableBuilder(
          listenable: Listenable.merge(
              [AccesosPersonales.menu, AccesosPersonales.inicioOrden]),
          builder: (context, _) {
            final ids = esPro
                ? accesosEnInicio(AccesosPersonales.menu.value,
                    AccesosPersonales.inicioOrden.value)
                : kAccesosDelInicio;
            // Con Pro cada botón también es un lugar donde soltar a otro: el que
            // se arrastra queda justo arriba. Abajo del último hay otro espacio
            // para dejarlo al final.
            Widget destino(int posicion, Widget hijo, {double alto = 0}) =>
                DragTarget<String>(
                  onWillAcceptWithDetails: (d) =>
                      kAccesosDelInicio.contains(d.data),
                  onAcceptWithDetails: (d) => AccesosPersonales.colocar(d.data,
                      enMenu: false, posicion: posicion),
                  builder: (context, candidatos, _) => Container(
                    constraints: BoxConstraints(minHeight: alto),
                    decoration: BoxDecoration(
                      border: Border(
                          top: BorderSide(
                              color: candidatos.isNotEmpty
                                  ? context.acento
                                  : Colors.transparent,
                              width: 3)),
                    ),
                    child: hijo,
                  ),
                );
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (var i = 0; i < ids.length; i++) ...[
                  if (i > 0) const SizedBox(height: 9),
                  esPro ? destino(i, boton(ids[i])) : boton(ids[i]),
                ],
                if (esPro)
                  destino(ids.length, const SizedBox.shrink(), alto: 24),
              ],
            );
          },
        );
      },
    );
  }
}

// --- ARCHIVOS COMPARTIDOS DESDE OTRAS APPS (ANDROID) ---

/// Navegador de toda la app: sirve para abrir pantallas desde fuera del árbol
/// de widgets (por ejemplo al recibir un archivo compartido).
final GlobalKey<NavigatorState> navegadorGlobal = GlobalKey<NavigatorState>();

/// Un archivo que otra app compartió con Sound Check Pro.
class ArchivoCompartido {
  final String nombre;
  final Uint8List bytes;

  /// Android no pudo leerlo o pesa más de lo permitido: solo se avisa.
  final bool ilegible;
  const ArchivoCompartido(this.nombre, this.bytes, {this.ilegible = false});
}

/// Recibe lo que otra app comparte ("Compartir → Sound Check Pro"): PDF,
/// archivos de texto y texto suelto. El lado Android es MainActivity.kt.
class ArchivosCompartidos {
  static const _canal = MethodChannel('soundcheckpro/compartir');

  /// El enlace con el que Android abrió la app (se entrega una sola vez).
  static Future<String?> tomarEnlace() async {
    if (kIsWeb) return null;
    try {
      return await _canal.invokeMethod<String>('tomarEnlace');
    } catch (_) {
      return null;
    }
  }

  /// Los archivos pendientes, que se entregan una sola vez.
  static Future<List<ArchivoCompartido>> tomar() async {
    if (kIsWeb) return const [];
    try {
      final r = await _canal.invokeMethod<List<dynamic>>('tomarArchivos');
      return [
        for (final e in r ?? const [])
          ArchivoCompartido((e as Map)['nombre'] as String,
              Uint8List.fromList((e['bytes'] as List).cast<int>()),
              ilegible: e['ilegible'] == true)
      ];
    } catch (_) {
      return const [];
    }
  }
}

/// Mientras la app está abierta, atiende lo que le comparten: al arrancar y
/// cada vez que Android avisa que llegó algo nuevo, abre "Mi repertorio" con
/// esos archivos para subirlos.
class EscuchaCompartidos extends StatefulWidget {
  final Widget child;
  const EscuchaCompartidos({super.key, required this.child});

  @override
  State<EscuchaCompartidos> createState() => _EscuchaCompartidosState();
}

class _EscuchaCompartidosState extends State<EscuchaCompartidos> {
  @override
  void initState() {
    super.initState();
    if (kIsWeb) return;
    ArchivosCompartidos._canal.setMethodCallHandler((llamada) async {
      if (llamada.method == 'hayArchivos') await _atender();
      if (llamada.method == 'hayEnlace') await _atenderEnlace();
    });
    // Después del primer cuadro, cuando la app ya eligió su pantalla inicial.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      Future.delayed(const Duration(milliseconds: 1500), () async {
        await _atenderEnlace();
        await _atender();
        await AvisosService.iniciar();
      });
    });
  }

  Future<void> _atenderEnlace() async {
    final enlace = await ArchivosCompartidos.tomarEnlace();
    final uri = enlace == null ? null : Uri.tryParse(enlace);
    final codigo = uri == null ? null : codigoDeInvitacionDesdeUri(uri);
    if (codigo == null) return;
    await InvitacionPendiente.guardar(codigo);
    await InvitacionPendiente.abrirSiHay();
  }

  Future<void> _atender() async {
    // Sin el correo verificado no se abre nada: quedan pendientes.
    if (AuthService.correoSinVerificar) return;
    final todos = await ArchivosCompartidos.tomar();
    if (todos.isEmpty) return;
    final contexto = navegadorGlobal.currentContext;
    for (final a in todos.where((a) => a.ilegible)) {
      if (contexto != null && contexto.mounted) {
        ScaffoldMessenger.maybeOf(contexto)?.showSnackBar(SnackBar(
            content: Text(L10n.t.archivoCompartidoIlegible(a.nombre))));
      }
    }
    final archivos = todos.where((a) => !a.ilegible).toList();
    if (archivos.isEmpty) return;
    navegadorGlobal.currentState?.push(MaterialPageRoute(
        builder: (_) => MiRepertorioScreen(compartidos: archivos)));
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
