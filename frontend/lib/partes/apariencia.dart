// Paletas de color e idiomas. Parte de main.dart (ver su lista de `part`).
part of '../main.dart';

// --- IDENTIDADES DE COLOR (PALETAS) ---

/// Una identidad visual completa de la app: acento y fondos para modo claro
/// y oscuro. Cada una está tomada de algo que existe en un escenario real
/// (la consola, el ámbar del VU, el wash de luces, la luz de trabajo).
class AppPalette {
  final String key;
  final String nombre;
  final String tag;
  final Color accentDark;
  final Color accentLight;
  final Color bgDark;
  final Color bgLight;
  final Color surfaceDark;
  final Color surfaceLight;

  const AppPalette({
    required this.key,
    required this.nombre,
    required this.tag,
    required this.accentDark,
    required this.accentLight,
    required this.bgDark,
    required this.bgLight,
    required this.surfaceDark,
    required this.surfaceLight,
  });

  static const consola = AppPalette(
    key: 'consola',
    nombre: 'Consola',
    tag: 'Violeta, refinado',
    accentDark: Color(0xFF7C5CFA),
    accentLight: Color(0xFF6C4FD4),
    bgDark: Color(0xFF15121C),
    bgLight: Color(0xFFFAF9FD),
    surfaceDark: Color(0xFF1E1A29),
    surfaceLight: Color(0xFFFFFFFF),
  );

  static const placa = AppPalette(
    key: 'placa',
    nombre: 'Placa',
    tag: 'Grafito + ámbar VU',
    accentDark: Color(0xFFE8A33D),
    accentLight: Color(0xFFC8862A),
    bgDark: Color(0xFF17140F),
    bgLight: Color(0xFFFAF7F0),
    surfaceDark: Color(0xFF211D16),
    surfaceLight: Color(0xFFFFFFFF),
  );

  static const wash = AppPalette(
    key: 'wash',
    nombre: 'Wash',
    tag: 'Teal de luz de escenario',
    accentDark: Color(0xFF1FBFB0),
    accentLight: Color(0xFF12928A),
    bgDark: Color(0xFF0C1618),
    bgLight: Color(0xFFF5FBFA),
    surfaceDark: Color(0xFF122326),
    surfaceLight: Color(0xFFFFFFFF),
  );

  static const worklight = AppPalette(
    key: 'worklight',
    nombre: 'Luz de trabajo',
    tag: 'Máximo contraste',
    accentDark: Color(0xFFFF4B6E),
    accentLight: Color(0xFFE22D53),
    bgDark: Color(0xFF0A0A0B),
    bgLight: Color(0xFFFFFFFF),
    surfaceDark: Color(0xFF141416),
    surfaceLight: Color(0xFFF7F7F8),
  );

  static const camarin = AppPalette(
    key: 'camarin',
    nombre: 'Camarín',
    tag: 'Rosa pastel, suave',
    accentDark: Color(0xFFFF9FC1),
    accentLight: Color(0xFFD9668F),
    bgDark: Color(0xFF1C1216),
    bgLight: Color(0xFFFDF6F8),
    surfaceDark: Color(0xFF261A1F),
    surfaceLight: Color(0xFFFFFFFF),
  );

  static const manzana = AppPalette(
    key: 'manzana',
    nombre: 'Manzana',
    tag: 'Verde manzana, fresco',
    accentDark: Color(0xFF7FDB5B),
    accentLight: Color(0xFF2F8F3A),
    bgDark: Color(0xFF0C1710),
    bgLight: Color(0xFFF2FAEC),
    surfaceDark: Color(0xFF152A1B),
    surfaceLight: Color(0xFFFFFFFF),
  );

  /// Estilo de la pantalla de presentación llevado a toda la app: fondo casi
  /// negro, celeste y violeta neón. Es siempre oscuro (ver
  /// _temaEscenario): el modo claro usa los mismos colores.
  static const escenario = AppPalette(
    key: 'escenario',
    nombre: 'Escenario',
    tag: 'Neón celeste y violeta',
    accentDark: Color(0xFF22D3EE),
    accentLight: Color(0xFF0891B2),
    bgDark: Color(0xFF07060F),
    bgLight: Color(0xFFF3F6FC),
    surfaceDark: Color(0xFF0F0D1F),
    surfaceLight: Color(0xFFFFFFFF),
  );

  /// Nombre y descripción para MOSTRAR, en el idioma de la app (los campos
  /// [nombre] y [tag] son la referencia en español).
  String nombreMostrar(AppLocalizations l) => switch (key) {
        'escenario' => l.paletaEscenarioNombre,
        'consola' => l.paletaConsolaNombre,
        'placa' => l.paletaPlacaNombre,
        'wash' => l.paletaWashNombre,
        'worklight' => l.paletaLuzDeTrabajoNombre,
        'camarin' => l.paletaCamarinNombre,
        'manzana' => l.paletaManzanaNombre,
        _ => nombre,
      };

  String tagMostrar(AppLocalizations l) => switch (key) {
        'escenario' => l.paletaEscenarioTag,
        'consola' => l.paletaConsolaTag,
        'placa' => l.paletaPlacaTag,
        'wash' => l.paletaWashTag,
        'worklight' => l.paletaLuzDeTrabajoTag,
        'camarin' => l.paletaCamarinTag,
        'manzana' => l.paletaManzanaTag,
        _ => tag,
      };

  static const List<AppPalette> todas = [
    escenario,
    consola,
    placa,
    wash,
    worklight,
    camarin,
    manzana
  ];

  /// La que se usa si el usuario nunca eligió una.
  static const porDefecto = escenario;

  static AppPalette porClave(String? clave) {
    return todas.firstWhere((p) => p.key == clave, orElse: () => porDefecto);
  }
}

/// Tema neón de "Escenario": mismo lenguaje visual que BienvenidaScreen
/// (bordes celestes finos, esquinas redondeadas, fondo muy oscuro).
ThemeData _temaEscenario() {
  const celeste = BienvenidaScreen._celeste;
  const violeta = BienvenidaScreen._violeta;
  const fondo = BienvenidaScreen._fondo;
  const superficie = Color(0xFF0F0D1F);
  const bordeSutil = Color(0x3322D3EE);
  final esquinas =
      RoundedRectangleBorder(borderRadius: BorderRadius.circular(14));

  final esquema = ColorScheme.fromSeed(
    seedColor: celeste,
    brightness: Brightness.dark,
  ).copyWith(
    primary: const Color(0xFF14C8DC),
    onPrimary: Colors.white,
    secondary: violeta,
    onSecondary: Colors.white,
    tertiary: violeta,
    surface: superficie,
    onSurface: Colors.white,
    surfaceContainerLowest: fondo,
    surfaceContainerLow: const Color(0xFF0C0A18),
    surfaceContainer: superficie,
    surfaceContainerHigh: const Color(0xFF15132A),
    surfaceContainerHighest: const Color(0xFF1B1933),
    outline: const Color(0x8022D3EE),
    outlineVariant: const Color(0x3322D3EE),
  );

  return ThemeData(
    useMaterial3: true,
    brightness: Brightness.dark,
    colorScheme: esquema,
    scaffoldBackgroundColor: fondo,
    canvasColor: fondo,
    dividerColor: Colors.white12,
    appBarTheme: const AppBarTheme(
      backgroundColor: Color(0xFF0B0A18),
      foregroundColor: Colors.white,
      elevation: 0,
      scrolledUnderElevation: 0,
      surfaceTintColor: Colors.transparent,
      shape: Border(bottom: BorderSide(color: bordeSutil)),
    ),
    cardTheme: CardThemeData(
      color: superficie,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: const BorderSide(color: bordeSutil),
      ),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: const Color(0xFF14C8DC),
        foregroundColor: Colors.white,
        shape: esquinas,
        textStyle: const TextStyle(fontWeight: FontWeight.w700),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: Colors.white,
        backgroundColor: const Color(0xCC07060F),
        side: const BorderSide(color: Color(0xB322D3EE), width: 1.3),
        shape: esquinas,
        textStyle: const TextStyle(fontWeight: FontWeight.w600),
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(foregroundColor: celeste),
    ),
    iconButtonTheme: IconButtonThemeData(
      style: IconButton.styleFrom(foregroundColor: Colors.white),
    ),
    floatingActionButtonTheme: FloatingActionButtonThemeData(
      backgroundColor: const Color(0xFF14C8DC),
      foregroundColor: Colors.white,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: const Color(0xFF0C0A18),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: Color(0x6622D3EE)),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: Color(0x6622D3EE)),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: celeste, width: 1.6),
      ),
      labelStyle: const TextStyle(color: Color(0xCCFFFFFF)),
    ),
    tabBarTheme: const TabBarThemeData(
      labelColor: celeste,
      unselectedLabelColor: Color(0xB3FFFFFF),
      indicatorColor: celeste,
      dividerColor: bordeSutil,
    ),
    dialogTheme: DialogThemeData(
      backgroundColor: superficie,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: const BorderSide(color: bordeSutil),
      ),
    ),
    bottomSheetTheme: const BottomSheetThemeData(
      backgroundColor: superficie,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
        side: BorderSide(color: bordeSutil),
      ),
    ),
    snackBarTheme: SnackBarThemeData(
      backgroundColor: const Color(0xFF1B1933),
      contentTextStyle: const TextStyle(color: Colors.white),
      behavior: SnackBarBehavior.floating,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
    ),
    sliderTheme: const SliderThemeData(
      activeTrackColor: celeste,
      thumbColor: celeste,
      inactiveTrackColor: Color(0x3322D3EE),
    ),
    chipTheme: ChipThemeData(
      backgroundColor: const Color(0xFF15132A),
      selectedColor: const Color(0x3322D3EE),
      side: const BorderSide(color: bordeSutil),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
    ),
    listTileTheme: const ListTileThemeData(iconColor: celeste),
    checkboxTheme: CheckboxThemeData(
      fillColor: WidgetStateProperty.resolveWith(
        (estados) => estados.contains(WidgetState.selected)
            ? const Color(0xFF14C8DC)
            : null,
      ),
    ),
    switchTheme: SwitchThemeData(
      thumbColor: WidgetStateProperty.resolveWith(
        (estados) =>
            estados.contains(WidgetState.selected) ? Colors.white : null,
      ),
      trackColor: WidgetStateProperty.resolveWith(
        (estados) => estados.contains(WidgetState.selected)
            ? const Color(0xFF14C8DC)
            : null,
      ),
    ),
    progressIndicatorTheme: const ProgressIndicatorThemeData(color: celeste),
  );
}

/// Versión clara de "Escenario": mismas formas (bordes celestes finos,
/// esquinas redondeadas) sobre fondo claro, con el celeste oscurecido para
/// que tenga contraste y el violeta como secundario.
ThemeData _temaEscenarioClaro() {
  const celeste = Color(0xFF0891B2);
  const violeta = Color(0xFF7C3AED);
  const fondo = Color(0xFFF3F6FC);
  const superficie = Colors.white;
  const texto = Color(0xFF0B1220);
  const bordeSutil = Color(0x4D0891B2);
  final esquinas =
      RoundedRectangleBorder(borderRadius: BorderRadius.circular(14));

  final esquema = ColorScheme.fromSeed(
    seedColor: celeste,
    brightness: Brightness.light,
  ).copyWith(
    primary: celeste,
    onPrimary: Colors.white,
    secondary: violeta,
    onSecondary: Colors.white,
    tertiary: violeta,
    surface: superficie,
    onSurface: texto,
    surfaceContainerLowest: Colors.white,
    surfaceContainerLow: const Color(0xFFF8FAFE),
    surfaceContainer: const Color(0xFFEEF2FA),
    surfaceContainerHigh: const Color(0xFFE6ECF7),
    surfaceContainerHighest: const Color(0xFFDDE5F3),
    outline: const Color(0x990891B2),
    outlineVariant: bordeSutil,
  );

  return ThemeData(
    useMaterial3: true,
    brightness: Brightness.light,
    colorScheme: esquema,
    scaffoldBackgroundColor: fondo,
    canvasColor: fondo,
    dividerColor: Colors.black12,
    appBarTheme: const AppBarTheme(
      backgroundColor: Colors.white,
      foregroundColor: texto,
      elevation: 0,
      scrolledUnderElevation: 0,
      surfaceTintColor: Colors.transparent,
      shape: Border(bottom: BorderSide(color: bordeSutil)),
    ),
    cardTheme: CardThemeData(
      color: superficie,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: const BorderSide(color: bordeSutil),
      ),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: celeste,
        foregroundColor: Colors.white,
        shape: esquinas,
        textStyle: const TextStyle(fontWeight: FontWeight.w700),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: texto,
        backgroundColor: Colors.white,
        side: const BorderSide(color: Color(0xB30891B2), width: 1.3),
        shape: esquinas,
        textStyle: const TextStyle(fontWeight: FontWeight.w600),
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(foregroundColor: celeste),
    ),
    iconButtonTheme: IconButtonThemeData(
      style: IconButton.styleFrom(foregroundColor: texto),
    ),
    floatingActionButtonTheme: FloatingActionButtonThemeData(
      backgroundColor: celeste,
      foregroundColor: Colors.white,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: Colors.white,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: Color(0x800891B2)),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: Color(0x800891B2)),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: celeste, width: 1.6),
      ),
      labelStyle: const TextStyle(color: Color(0xCC0B1220)),
    ),
    tabBarTheme: const TabBarThemeData(
      labelColor: celeste,
      unselectedLabelColor: Color(0x990B1220),
      indicatorColor: celeste,
      dividerColor: bordeSutil,
    ),
    dialogTheme: DialogThemeData(
      backgroundColor: superficie,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: const BorderSide(color: bordeSutil),
      ),
    ),
    bottomSheetTheme: const BottomSheetThemeData(
      backgroundColor: superficie,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
        side: BorderSide(color: bordeSutil),
      ),
    ),
    snackBarTheme: SnackBarThemeData(
      backgroundColor: const Color(0xFF1B2540),
      contentTextStyle: const TextStyle(color: Colors.white),
      behavior: SnackBarBehavior.floating,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
    ),
    sliderTheme: const SliderThemeData(
      activeTrackColor: celeste,
      thumbColor: celeste,
      inactiveTrackColor: Color(0x330891B2),
    ),
    chipTheme: ChipThemeData(
      backgroundColor: const Color(0xFFEEF2FA),
      selectedColor: const Color(0x330891B2),
      side: const BorderSide(color: bordeSutil),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
    ),
    listTileTheme: const ListTileThemeData(iconColor: celeste),
    checkboxTheme: CheckboxThemeData(
      fillColor: WidgetStateProperty.resolveWith(
        (estados) => estados.contains(WidgetState.selected) ? celeste : null,
      ),
    ),
    switchTheme: SwitchThemeData(
      thumbColor: WidgetStateProperty.resolveWith(
        (estados) =>
            estados.contains(WidgetState.selected) ? Colors.white : null,
      ),
      trackColor: WidgetStateProperty.resolveWith(
        (estados) => estados.contains(WidgetState.selected) ? celeste : null,
      ),
    ),
    progressIndicatorTheme: const ProgressIndicatorThemeData(color: celeste),
  );
}

/// Construye el ThemeData de Material 3 para una paleta y un brillo dados.
ThemeData construirTema(AppPalette paleta, Brightness brightness) {
  if (paleta.key == AppPalette.escenario.key) {
    return brightness == Brightness.dark
        ? _temaEscenario()
        : _temaEscenarioClaro();
  }
  final esOscuro = brightness == Brightness.dark;
  return ThemeData(
    useMaterial3: true,
    brightness: brightness,
    colorSchemeSeed: esOscuro ? paleta.accentDark : paleta.accentLight,
    scaffoldBackgroundColor: esOscuro ? paleta.bgDark : paleta.bgLight,
    appBarTheme: AppBarTheme(
      backgroundColor: esOscuro ? paleta.surfaceDark : paleta.surfaceLight,
      foregroundColor: esOscuro ? Colors.white : Colors.black87,
      elevation: 0,
    ),
  );
}

/// Acceso rápido al color de acento actual desde cualquier widget.
extension AppColorX on BuildContext {
  Color get acento => Theme.of(this).colorScheme.primary;
}

// --- IDIOMAS ---

/// Idiomas de la app, cada uno con su nombre en su propio idioma (para
/// elegirlo aunque no se entienda el idioma actual). El primero es la
/// plantilla (lib/l10n/app_es.arb); el orden es el de la lista de elegir.
class IdiomasApp {
  static const List<(Locale, String)> todos = [
    (Locale('es'), 'Español'),
    (Locale('en'), 'English'),
    (Locale('pt'), 'Português'),
    (Locale('fr'), 'Français'),
    (Locale('it'), 'Italiano'),
  ];

  /// Si el idioma del dispositivo no está entre los de la app, se usa español.
  static const Locale respaldo = Locale('es');

  /// Elige el idioma de la app para el idioma del dispositivo (o el que haya
  /// pedido el sistema): el mismo idioma si existe, si no el español.
  static Locale resolver(List<Locale>? pedidos, Iterable<Locale> soportados) {
    for (final pedido in pedidos ?? const <Locale>[]) {
      for (final s in soportados) {
        if (s.languageCode == pedido.languageCode) return s;
      }
    }
    return respaldo;
  }
}

/// Las traducciones del idioma actual, para el código que no tiene un
/// BuildContext a mano (por ejemplo los mensajes de error de AuthService).
/// MaterialApp.builder la actualiza en cada cambio de idioma. En widgets
/// usar siempre `context.l10n`: así se redibujan solos al cambiar el idioma.
class L10n {
  static late AppLocalizations t;
}

extension L10nContexto on BuildContext {
  AppLocalizations get l10n => AppLocalizations.of(this);
}

/// Detecta swipes de UN solo dedo a partir de eventos crudos de puntero (se
/// usa con Listener, no GestureDetector — ver notas de diseño en
/// CONTEXTO_PARA_IA.md). Si en algún momento del gesto hubo más de un dedo
/// apoyado (ej. un pellizco para hacer zoom) el gesto entero se descarta:
/// sin esto, al levantar un dedo el movimiento se medía contra el punto donde
/// había apoyado el otro y se interpretaba como un swipe, cambiando de tema.
class DetectorSwipe {
  final Set<int> _punteros = {};
  Offset? _inicio;
  bool _variosDedos = false;

  void alBajar(PointerDownEvent evento) {
    _punteros.add(evento.pointer);
    if (_punteros.length > 1) {
      _variosDedos = true;
      _inicio = null;
    } else {
      _variosDedos = false;
      _inicio = evento.position;
    }
  }

  /// Devuelve cuánto se movió el dedo si fue un swipe de un solo dedo, o
  /// null si el gesto no vale (varios dedos, o no hubo un inicio).
  Offset? alSubir(PointerUpEvent evento) {
    _punteros.remove(evento.pointer);
    final inicio = _inicio;
    if (_variosDedos) {
      if (_punteros.isEmpty) _variosDedos = false;
      return null;
    }
    _inicio = null;
    if (inicio == null) return null;
    return evento.position - inicio;
  }

  void alCancelar(PointerCancelEvent evento) {
    _punteros.remove(evento.pointer);
    _inicio = null;
    if (_punteros.isEmpty) _variosDedos = false;
  }
}

/// **Modo lanzamiento (15-nov-2026): `true`.** Todas las funciones Pro (Mi
/// repertorio y Mis secuencias sin cupo, tono, historial de salas) quedan abiertas
/// para cualquier cuenta mientras no haya cobro. Para volver a que solo las tenga
/// quien es Pro de verdad (`esPro` en su perfil o su mail en la lista Pro gratis,
/// menú ⋮ → Pro gratis), ponerlo en `false` **y** revertir los otros dos lados:
/// `tonoAbierto()` en `firestore.rules` (hay que publicarlas) y
/// `LIMITE_PDFS_GRATIS` / `LIMITE_SECUENCIAS_GRATIS` en `worker/wrangler.toml`.
const bool kFuncionesProGratisPorAhora = true;
