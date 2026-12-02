// Pruebas de widgets que no necesitan Firebase: el diálogo para compartir una
// sala (con su código QR), la guía de bienvenida, los estados vacíos y el
// botón de desplazamiento automático. Las pantallas completas (que sí hablan
// con Firestore) se prueban en el celular; ver AUDITORIA_TESTING.md (B-09).
import 'package:appsonido_frontend/l10n/app_localizations_es.dart';
import 'package:appsonido_frontend/l10n/app_localizations.dart';
import 'package:appsonido_frontend/main.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Una app mínima con los textos en español, para probar un widget suelto.
Widget conApp(Widget Function(BuildContext) contenido) => MaterialApp(
      localizationsDelegates: const [
        AppLocalizations.delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      supportedLocales: AppLocalizations.supportedLocales,
      locale: const Locale('es'),
      home: Builder(builder: (context) {
        L10n.t = AppLocalizations.of(context);
        return Scaffold(body: contenido(context));
      }),
    );

void main() {
  testWidgets('compartir sala muestra el código, el QR y los botones',
      (tester) async {
    await tester.pumpWidget(conApp((context) => TextButton(
        onPressed: () => mostrarCompartirSala(context, 'ABCD2345'),
        child: const Text('abrir'))));
    await tester.tap(find.text('abrir'));
    await tester.pumpAndSettle();

    expect(find.text('Compartir sala'), findsOneWidget);
    expect(find.text('ABCD2345'), findsOneWidget);
    expect(find.byType(QrImageView), findsOneWidget);
    expect(find.text('Copiar'), findsOneWidget);
    expect(find.text('Compartir'), findsOneWidget);

    await tester.tap(find.text('Cerrar'));
    await tester.pumpAndSettle();
    expect(find.text('Compartir sala'), findsNothing);
  });

  testWidgets('el editor de cifrado mueve un acorde y devuelve el texto',
      (tester) async {
    String? resultado;
    await tester.pumpWidget(conApp((context) => TextButton(
        onPressed: () async {
          resultado = await Navigator.push<String>(
              context,
              MaterialPageRoute(
                  builder: (_) => const EditorCifradoScreen(
                      titulo: 'Prueba',
                      texto: '   C        D\n//Yahweh, Rafa')));
        },
        child: const Text('abrir'))));
    await tester.tap(find.text('abrir'));
    await tester.pumpAndSettle();

    expect(find.text('Editar cifrado'), findsOneWidget);
    expect(find.text('C'), findsOneWidget);
    expect(find.text('D'), findsOneWidget);

    await tester.drag(find.text('C'), const Offset(60, 0));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Guardar'));
    await tester.pumpAndSettle();

    expect(resultado, isNotNull);
    final acordes = resultado!.split('\n')[0];
    expect(acordes.indexOf('C'), greaterThan(3));
    expect(acordes.contains('D'), isTrue);
    expect(resultado!.split('\n')[1], '//Yahweh, Rafa');
  });

  testWidgets('en una sala, guardar pide confirmar que lo ven todos',
      (tester) async {
    String? resultado;
    await tester.pumpWidget(conApp((context) => TextButton(
        onPressed: () async {
          resultado = await Navigator.push<String>(
              context,
              MaterialPageRoute(
                  builder: (_) => const EditorCifradoScreen(
                      titulo: 'Prueba',
                      texto: '  C\nHola',
                      pdfUrl: 'https://ejemplo.test/a.pdf',
                      paraTodos: true)));
        },
        child: const Text('abrir'))));
    await tester.tap(find.text('abrir'));
    await tester.pumpAndSettle();

    // Con PDF hay botón para volver al original.
    expect(find.byTooltip('Volver al original'), findsOneWidget);

    await tester.tap(find.text('Guardar'));
    await tester.pumpAndSettle();
    expect(find.text('Este cambio lo van a ver todos en la sala.'),
        findsOneWidget);

    // Cancelar no guarda ni cierra el editor.
    await tester.tap(find.text('Cancelar'));
    await tester.pumpAndSettle();
    expect(resultado, isNull);
    expect(find.text('Editar cifrado'), findsOneWidget);

    await tester.tap(find.text('Guardar'));
    await tester.pumpAndSettle();
    await tester.tap(find.descendant(
        of: find.byType(AlertDialog), matching: find.text('Guardar')));
    await tester.pumpAndSettle();
    expect(resultado, '  C\nHola');
  });

  testWidgets('el editor pregunta antes de descartar cambios', (tester) async {
    await tester.pumpWidget(conApp((context) => TextButton(
        onPressed: () => Navigator.push<String>(
            context,
            MaterialPageRoute(
                builder: (_) => const EditorCifradoScreen(
                    titulo: 'Prueba', texto: '  C\nHola'))),
        child: const Text('abrir'))));
    await tester.tap(find.text('abrir'));
    await tester.pumpAndSettle();

    await tester.drag(find.text('C'), const Offset(60, 0));
    await tester.pumpAndSettle();
    final dynamic ruta = tester.state(find.byType(Navigator));
    await (ruta as NavigatorState).maybePop();
    await tester.pumpAndSettle();
    expect(find.text('¿Descartar los cambios?'), findsOneWidget);
    await tester.tap(find.text('Seguir editando'));
    await tester.pumpAndSettle();
    expect(find.text('Editar cifrado'), findsOneWidget);
  });

  testWidgets('la guía de bienvenida recorre las cuatro tarjetas y se cierra',
      (tester) async {
    await tester.pumpWidget(conApp((context) => TextButton(
        onPressed: () => mostrarGuiaDeBienvenida(context),
        child: const Text('abrir'))));
    await tester.tap(find.text('abrir'));
    await tester.pumpAndSettle();

    expect(find.text('Para bandas en vivo'), findsOneWidget);
    expect(find.text('Saltar'), findsOneWidget);
    for (final titulo in [
      'Si sos músico',
      'Si sos sonidista',
      'Tu repertorio y tu grupo'
    ]) {
      await tester.tap(find.text('Siguiente'));
      await tester.pumpAndSettle();
      expect(find.text(titulo), findsOneWidget);
    }
    // En la última tarjeta ya no hay "Saltar" visible y el botón cierra.
    expect(find.text('Siguiente'), findsNothing);
    await tester.tap(find.text('Entendido'));
    await tester.pumpAndSettle();
    expect(find.text('Tu repertorio y tu grupo'), findsNothing);
  });

  testWidgets('la guía de bienvenida se puede saltar desde la primera tarjeta',
      (tester) async {
    await tester.pumpWidget(conApp((context) => TextButton(
        onPressed: () => mostrarGuiaDeBienvenida(context),
        child: const Text('abrir'))));
    await tester.tap(find.text('abrir'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Saltar'));
    await tester.pumpAndSettle();
    expect(find.text('Para bandas en vivo'), findsNothing);
  });

  testWidgets('un estado vacío con botón avisa al tocarlo', (tester) async {
    var toques = 0;
    await tester.pumpWidget(conApp((context) => EstadoVacio(
          icono: Icons.library_music,
          titulo: context.l10n.vacioRepertorioTitulo,
          ayuda: context.l10n.vacioRepertorioAyuda,
          textoBoton: context.l10n.subirUnPdf,
          alTocarBoton: () => toques++,
        )));
    expect(find.text('Tu repertorio está vacío'), findsOneWidget);
    expect(find.textContaining('importá canciones'), findsOneWidget);
    await tester.tap(find.text('Subir un PDF'));
    expect(toques, 1);
  });

  testWidgets('un estado vacío sin botón no lo muestra', (tester) async {
    await tester.pumpWidget(conApp((context) =>
        const EstadoVacio(icono: Icons.history, titulo: 'Nada todavía')));
    expect(find.text('Nada todavía'), findsOneWidget);
    expect(find.byType(FilledButton), findsNothing);
  });

  testWidgets('el botón de desplazamiento automático alterna y elige velocidad',
      (tester) async {
    var activo = false;
    double velocidad = BotonAutoDesplazar.normal;
    await tester.pumpWidget(conApp((context) => StatefulBuilder(
          builder: (context, setState) => BotonAutoDesplazar(
            activo: activo,
            velocidad: velocidad,
            alAlternar: () => setState(() => activo = !activo),
            alElegirVelocidad: (v) => setState(() => velocidad = v),
          ),
        )));
    expect(find.byIcon(Icons.play_circle), findsOneWidget);
    await tester.tap(find.byIcon(Icons.play_circle));
    await tester.pump();
    expect(activo, isTrue);
    expect(find.byIcon(Icons.pause_circle), findsOneWidget);

    await tester.tap(find.byIcon(Icons.speed));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Rápido'));
    await tester.pumpAndSettle();
    expect(velocidad, BotonAutoDesplazar.rapida);
  });

  testWidgets(
      'un menú que no es una ruta: arrastrar un botón afuera lo cierra, el '
      'arrastre sigue y se puede soltar en la pantalla de atrás',
      (tester) async {
    final soltados = <String>[];
    final controlador = MenuController();
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: Column(children: [
          Align(
            alignment: Alignment.topRight,
            child: MenuAnchor(
              controller: controlador,
              builder: (c, ctrl, _) => IconButton(
                  icon: const Icon(Icons.menu),
                  onPressed: () => ctrl.isOpen ? ctrl.close() : ctrl.open()),
              menuChildren: [
                Builder(builder: (ctx) {
                  var cerrado = false;
                  return LongPressDraggable<String>(
                    data: 'repertorio',
                    onDragUpdate: (d) {
                      if (cerrado) return;
                      final caja = ctx.findRenderObject() as RenderBox;
                      final rect = caja.localToGlobal(Offset.zero) & caja.size;
                      if (!rect.inflate(30).contains(d.globalPosition)) {
                        cerrado = true;
                        controlador.close();
                      }
                    },
                    feedback: const Material(child: Text('arrastrando')),
                    child: const SizedBox(
                        width: 120, height: 48, child: Text('Mi repertorio')),
                  );
                }),
              ],
            ),
          ),
          const Spacer(),
          DragTarget<String>(
            onWillAcceptWithDetails: (_) => true,
            onAcceptWithDetails: (d) => soltados.add(d.data),
            builder: (context, _, __) => const SizedBox(
                height: 120, width: double.infinity, child: Text('INICIO')),
          ),
        ]),
      ),
    ));
    await tester.tap(find.byIcon(Icons.menu));
    await tester.pumpAndSettle();
    expect(find.text('Mi repertorio'), findsOneWidget);

    final gesto =
        await tester.startGesture(tester.getCenter(find.text('Mi repertorio')));
    await tester.pump(const Duration(milliseconds: 600)); // el apretado largo
    await gesto.moveBy(const Offset(0, 30));
    await tester.pump();
    await gesto.moveTo(tester.getCenter(find.text('INICIO')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    await gesto.moveBy(const Offset(0, 2));
    await tester.pump();
    expect(find.text('Mi repertorio'), findsNothing); // el menú se cerró
    await gesto.up();
    await tester.pumpAndSettle();

    expect(soltados, ['repertorio']);
  });

  testWidgets(
      'el botón de volver dice "Atrás", vuelve, y no aparece en la primera pantalla',
      (tester) async {
    await tester.pumpWidget(MaterialApp(
      localizationsDelegates: const [
        AppLocalizations.delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      supportedLocales: AppLocalizations.supportedLocales,
      locale: const Locale('es'),
      home: Builder(builder: (context) {
        L10n.t = AppLocalizations.of(context);
        return Scaffold(
          appBar: const AppBarAtras(title: Text('Inicio')),
          body: TextButton(
            onPressed: () => Navigator.push(
                context,
                MaterialPageRoute(
                    builder: (_) => const Scaffold(
                        appBar: AppBarAtras(title: Text('Segunda')),
                        body: SizedBox()))),
            child: const Text('abrir'),
          ),
        );
      }),
    ));
    // En la primera pantalla no hay a dónde volver.
    expect(find.text('Atrás'), findsNothing);

    await tester.tap(find.text('abrir'));
    await tester.pumpAndSettle();
    expect(find.text('Segunda'), findsOneWidget);
    expect(find.text('Atrás'), findsOneWidget);

    await tester.tap(find.text('Atrás'));
    await tester.pumpAndSettle();
    expect(find.text('Segunda'), findsNothing);
    expect(find.text('Inicio'), findsOneWidget);
  });

  testWidgets(
      'el visor de cifrado arranca con fondo blanco y letras negras, y un botón '
      'invierte los colores (y lo recuerda)', (tester) async {
    SharedPreferences.setMockInitialValues({});
    Widget visor() => MaterialApp(
          localizationsDelegates: const [
            AppLocalizations.delegate,
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          supportedLocales: AppLocalizations.supportedLocales,
          locale: const Locale('es'),
          theme: ThemeData.dark(useMaterial3: true),
          home: Builder(builder: (context) {
            L10n.t = AppLocalizations.of(context);
            return CifradoViewerScreen(
                titulo: 'Prueba', cifradoOriginal: 'C   G\nHola mundo');
          }),
        );

    Color fondo() =>
        tester.widget<Scaffold>(find.byType(Scaffold)).backgroundColor!;
    Color? tinta() =>
        tester.widget<SelectableText>(find.byType(SelectableText)).style?.color;

    await tester.pumpWidget(visor());
    await tester.pumpAndSettle();
    expect(fondo(), Colors.white);
    expect(tinta(), Colors.black);

    await tester.tap(find.byTooltip('Invertir colores'));
    await tester.pumpAndSettle();
    expect(fondo(), Colors.black);
    expect(tinta(), Colors.white);

    // Se recuerda: al abrir de nuevo sigue invertido.
    await tester.pumpWidget(const SizedBox());
    await tester.pumpWidget(visor());
    await tester.pumpAndSettle();
    expect(fondo(), Colors.black);

    await tester.tap(find.byTooltip('Invertir colores'));
    await tester.pumpAndSettle();
    expect(fondo(), Colors.white);
  });

  testWidgets(
      'la barra del visor de cifrado entra en un celular angosto (360 dp)',
      (tester) async {
    SharedPreferences.setMockInitialValues({});
    tester.view.physicalSize = const Size(720, 1600);
    tester.view.devicePixelRatio = 2;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(MaterialApp(
      localizationsDelegates: const [
        AppLocalizations.delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      supportedLocales: AppLocalizations.supportedLocales,
      locale: const Locale('es'),
      home: Builder(builder: (context) {
        L10n.t = AppLocalizations.of(context);
        return Navigator(
          onGenerateRoute: (_) => MaterialPageRoute(
              builder: (_) => Scaffold(
                  body: Builder(
                      builder: (c) => TextButton(
                          onPressed: () => Navigator.push(
                              c,
                              MaterialPageRoute(
                                  builder: (_) => CifradoViewerScreen(
                                        titulo:
                                            'Yahweh se manifestará con un título muy largo',
                                        cifradoOriginal: 'C   G\nHola mundo',
                                        alGuardarEdicion: (_) async {},
                                      ))),
                          child: const Text('abrir'))))),
        );
      }),
    ));
    await tester.tap(find.text('abrir'));
    await tester.pumpAndSettle();
    // Si algo desbordara, Flutter lo avisa como excepción y el test falla.
    expect(tester.takeException(), isNull);
    expect(find.text('Atrás'), findsOneWidget);
    expect(find.byTooltip('Editar cifrado'), findsOneWidget);
    expect(find.byTooltip('Invertir colores'), findsOneWidget);
    expect(find.byTooltip('Subir un semitono'), findsOneWidget);
    expect(find.byTooltip('Bajar un semitono'), findsOneWidget);
  });

  testWidgets(
      'la tarjeta de aviso aparece arriba, sin tapar el contenido, dura 5 '
      'segundos y se cierra al tocarla', (tester) async {
    await tester.pumpWidget(MaterialApp(
      navigatorKey: navegadorGlobal,
      home: const Scaffold(
        appBar: AppBarAtras(
          title: Text('Cifrado'),
          bottom: PreferredSize(
              preferredSize: Size.fromHeight(48), child: SizedBox(height: 48)),
        ),
        body: Padding(
            padding: EdgeInsets.all(16), child: Text('Intro con coro\nC   G')),
      ),
    ));

    AvisoSuperior.mostrar('Consola · te respondió', 'Volumen al 2');
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('Volumen al 2'), findsOneWidget);
    expect(find.text('Consola · te respondió'), findsOneWidget);

    // Está pegada arriba y su borde de abajo queda por encima de la letra.
    final tarjeta = tester.getRect(find
        .ancestor(
            of: find.text('Volumen al 2'), matching: find.byType(Material))
        .first);
    final letra = tester.getTopLeft(find.textContaining('Intro con coro'));
    expect(tarjeta.top, lessThan(10));
    expect(tarjeta.bottom, lessThanOrEqualTo(letra.dy));

    // A los 4 segundos sigue; a los 5 se va.
    await tester.pump(const Duration(seconds: 4));
    expect(find.text('Volumen al 2'), findsOneWidget);
    await tester.pump(const Duration(milliseconds: 1100));
    expect(find.text('Volumen al 2'), findsNothing);

    // Otra vez, y se cierra al tocarla.
    AvisoSuperior.mostrar('Pedido atendido', 'Más voz');
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('Más voz'), findsOneWidget);
    await tester.tap(find.text('Más voz'));
    await tester.pump();
    expect(find.text('Más voz'), findsNothing);
    AvisoSuperior.quitar();
  });

  testWidgets('"Acerca de" muestra versión, soporte y novedades',
      (tester) async {
    await tester.pumpWidget(conApp((context) => const AcercaDeScreen()));
    await tester.pumpAndSettle();
    final l = AppLocalizationsEs();

    expect(find.text(l.versionApp(kVersionApp)), findsOneWidget);
    expect(find.text(l.acercaReportar), findsOneWidget);
    expect(find.text(l.acercaSoporte), findsOneWidget);
    expect(find.text(l.politicaDePrivacidad), findsOneWidget);

    await tester.tap(find.text(l.acercaNovedades));
    await tester.pumpAndSettle();
    expect(find.text(l.acercaNovedadesTexto), findsOneWidget);
  });

  testWidgets('la sala de ejemplo guía en 3 pasos y no usa el servidor',
      (tester) async {
    await tester.pumpWidget(conApp((context) => const SalaEjemploScreen()));
    await tester.pumpAndSettle();
    final l = AppLocalizationsEs();

    expect(find.text(l.ejemploPaso1), findsOneWidget);
    await tester.tap(find.text(l.modoMas));
    await tester.pumpAndSettle();
    expect(find.text(l.ejemploPaso2), findsOneWidget);

    await tester.tap(find.text(l.cronoInstVoz));
    await tester.pump();
    expect(find.text(l.ejemploPaso3), findsOneWidget);
    expect(find.text('Más voz'), findsOneWidget);

    await tester.pump(const Duration(milliseconds: 1300));
    expect(find.text(l.ejemploRespuesta), findsOneWidget);
    expect(find.text(l.ejemploFin), findsOneWidget);

    await tester.tap(find.text(l.ejemploRepetir));
    await tester.pumpAndSettle();
    expect(find.text(l.ejemploPaso1), findsOneWidget);
    expect(find.text('Más voz'), findsNothing);
  });

  testWidgets('estadísticas: apagadas por defecto, se activan y se recuerdan',
      (tester) async {
    SharedPreferences.setMockInitialValues({});
    await tester.pumpWidget(conApp((context) => const EstadisticasScreen()));
    await tester.pumpAndSettle();
    final l = AppLocalizationsEs();

    expect(await EstadisticasService.elegido(), isNull);
    expect(tester.widget<Switch>(find.byType(Switch)).value, isFalse);
    expect(find.text(l.estadDetalle), findsOneWidget);

    await tester.tap(find.byType(Switch));
    await tester.pumpAndSettle();
    expect(tester.widget<Switch>(find.byType(Switch)).value, isTrue);
    expect(await EstadisticasService.elegido(), isTrue);

    await tester.tap(find.byType(Switch));
    await tester.pumpAndSettle();
    expect(await EstadisticasService.elegido(), isFalse);
  });

  test('sin Firebase las estadísticas no están disponibles ni fallan', () {
    expect(EstadisticasService.disponible, isFalse);
    EstadisticasService.evento('prueba'); // no hace nada y no lanza
  });

  test('el correo de soporte es una dirección válida', () {
    expect(normalizarCorreo(kCorreoSoporte), kCorreoSoporte);
  });

  testWidgets('el menú ☰ de la app abre, muestra sus opciones y se cierra',
      (tester) async {
    await tester.pumpWidget(conApp((context) =>
        const Align(alignment: Alignment.topRight, child: MenuHamburguesa())));
    await tester.pumpAndSettle();
    final l = AppLocalizationsEs();

    expect(find.text(l.comoFunciona), findsNothing);
    await tester.tap(find.byIcon(Icons.menu));
    await tester.pumpAndSettle();
    expect(find.text(l.comoFunciona), findsOneWidget);
    expect(find.text(l.politicaDePrivacidad), findsOneWidget);
    expect(find.text(l.acercaDe), findsOneWidget);
    expect(find.text(l.configuracion), findsOneWidget);

    // Configuración se despliega con sus opciones.
    await tester.tap(find.text(l.configuracion));
    await tester.pumpAndSettle();
    expect(find.text(l.colores), findsOneWidget);
    expect(find.text(l.idioma), findsOneWidget);

    // Tocar de nuevo el ícono lo cierra.
    await tester.tap(find.byIcon(Icons.menu));
    await tester.pumpAndSettle();
    expect(find.text(l.comoFunciona), findsNothing);
  });

  testWidgets('el candado de "Solo app paga" avisa en el idioma elegido',
      (tester) async {
    await tester.pumpWidget(conApp((context) => const IconoSoloPago()));
    expect(find.byIcon(Icons.lock_outline), findsOneWidget);
    expect(find.byTooltip('Solo app paga'), findsOneWidget);
  });

  group('accesos del inicio personalizables (Pro)', () {
    test('por defecto todo está en el inicio y el menú está vacío', () async {
      TestWidgetsFlutterBinding.ensureInitialized();
      SharedPreferences.setMockInitialValues({});
      AccesosPersonales.menu.value = const [];
      await AccesosPersonales.cargar();
      expect(AccesosPersonales.menu.value, isEmpty);
      expect(accesosEnInicio(AccesosPersonales.menu.value), kAccesosDelInicio);
    });

    test('lo que se manda al menú se recuerda y deja de estar en el inicio',
        () async {
      SharedPreferences.setMockInitialValues({});
      AccesosPersonales.menu.value = const [];
      await AccesosPersonales.alMenu('frases');
      await AccesosPersonales.alMenu('salas');
      expect(AccesosPersonales.menu.value, ['frases', 'salas']);
      expect(accesosEnInicio(AccesosPersonales.menu.value),
          ['cronograma', 'repertorio', 'secuencias']);

      // Otra "sesión": se vuelve a leer lo guardado en el dispositivo.
      AccesosPersonales.menu.value = const [];
      await AccesosPersonales.cargar();
      expect(AccesosPersonales.menu.value, ['frases', 'salas']);

      await AccesosPersonales.alInicio('frases');
      expect(AccesosPersonales.menu.value, ['salas']);
      await AccesosPersonales.reiniciar();
      expect(AccesosPersonales.menu.value, isEmpty);
    });

    test(
        'quien sacó los tres accesos con el interruptor anterior los conserva en el menú',
        () async {
      SharedPreferences.setMockInitialValues({'accesos_en_inicio': false});
      AccesosPersonales.menu.value = const [];
      await AccesosPersonales.cargar();
      expect(
          AccesosPersonales.menu.value, ['frases', 'repertorio', 'secuencias']);
    });

    test(
        'lo de la cuenta manda sobre el dispositivo; sin dato en la cuenta no se toca',
        () async {
      SharedPreferences.setMockInitialValues({});
      AccesosPersonales.menu.value = const ['salas'];
      AccesosPersonales.aplicarDeLaCuenta(null);
      expect(AccesosPersonales.menu.value, ['salas']);
      AccesosPersonales.aplicarDeLaCuenta(['secuencias', 'frases']);
      expect(AccesosPersonales.menu.value, ['secuencias', 'frases']);
      AccesosPersonales.aplicarDeLaCuenta(const []);
      expect(AccesosPersonales.menu.value, isEmpty);
    });

    test('al cerrar sesión no queda el orden de la cuenta anterior', () async {
      SharedPreferences.setMockInitialValues({});
      AccesosPersonales.menu.value = const [];
      await AccesosPersonales.alMenu('cronograma');
      await AccesosPersonales.limpiarLocal();
      expect(AccesosPersonales.menu.value, isEmpty);
      await AccesosPersonales.cargar();
      expect(AccesosPersonales.menu.value, isEmpty);
    });

    test('el orden del inicio se respeta y lo que falta va al final', () {
      expect(accesosEnInicio(const [], ['secuencias', 'salas']),
          ['secuencias', 'salas', 'cronograma', 'frases', 'repertorio']);
      expect(accesosEnInicio(const ['salas'], ['secuencias', 'salas']),
          ['secuencias', 'cronograma', 'frases', 'repertorio']);
      expect(accesosEnInicio(const [], ['xx', 'frases', 'frases']),
          ['frases', 'salas', 'cronograma', 'repertorio', 'secuencias']);
    });

    group('colocarAcceso (arrastrar entre inicio y menú)', () {
      const inicio = ['salas', 'cronograma', 'frases'];
      const menu = ['repertorio', 'secuencias'];

      test('ordenar dentro del inicio: de arriba hacia abajo', () {
        final r = colocarAcceso(
            inicio: inicio,
            menu: menu,
            id: 'salas',
            enMenu: false,
            posicion: 3);
        expect(r.inicio, ['cronograma', 'frases', 'salas']);
        expect(r.menu, menu);
      });

      test('ordenar dentro del inicio: de abajo hacia arriba', () {
        final r = colocarAcceso(
            inicio: inicio,
            menu: menu,
            id: 'frases',
            enMenu: false,
            posicion: 0);
        expect(r.inicio, ['frases', 'salas', 'cronograma']);
      });

      test('soltar justo antes de sí mismo no cambia nada', () {
        final r = colocarAcceso(
            inicio: inicio,
            menu: menu,
            id: 'cronograma',
            enMenu: false,
            posicion: 1);
        expect(r.inicio, inicio);
        final r2 = colocarAcceso(
            inicio: inicio,
            menu: menu,
            id: 'cronograma',
            enMenu: false,
            posicion: 2);
        expect(r2.inicio, inicio);
      });

      test('del inicio al menú, en el medio', () {
        final r = colocarAcceso(
            inicio: inicio,
            menu: menu,
            id: 'cronograma',
            enMenu: true,
            posicion: 1);
        expect(r.inicio, ['salas', 'frases']);
        expect(r.menu, ['repertorio', 'cronograma', 'secuencias']);
      });

      test('del inicio al final del menú', () {
        final r = colocarAcceso(
            inicio: inicio, menu: menu, id: 'salas', enMenu: true, posicion: 2);
        expect(r.menu, ['repertorio', 'secuencias', 'salas']);
        expect(r.inicio, ['cronograma', 'frases']);
      });

      test('del menú al inicio, arriba de todo', () {
        final r = colocarAcceso(
            inicio: inicio,
            menu: menu,
            id: 'secuencias',
            enMenu: false,
            posicion: 0);
        expect(r.inicio, ['secuencias', 'salas', 'cronograma', 'frases']);
        expect(r.menu, ['repertorio']);
      });

      test('del menú al inicio, entre medio de dos botones', () {
        final r = colocarAcceso(
            inicio: inicio,
            menu: menu,
            id: 'repertorio',
            enMenu: false,
            posicion: 2);
        expect(r.inicio, ['salas', 'cronograma', 'repertorio', 'frases']);
        expect(r.menu, ['secuencias']);
      });

      test('ordenar dentro del menú', () {
        final r = colocarAcceso(
            inicio: inicio,
            menu: menu,
            id: 'repertorio',
            enMenu: true,
            posicion: 2);
        expect(r.menu, ['secuencias', 'repertorio']);
      });

      test('vaciar el inicio y volver a llenarlo', () {
        var inicioA = [...inicio];
        var menuA = [...menu];
        for (final id in ['salas', 'cronograma', 'frases']) {
          final r = colocarAcceso(
              inicio: inicioA, menu: menuA, id: id, enMenu: true, posicion: 99);
          inicioA = r.inicio;
          menuA = r.menu;
        }
        expect(inicioA, isEmpty);
        expect(menuA.length, 5);
        final r = colocarAcceso(
            inicio: inicioA,
            menu: menuA,
            id: 'frases',
            enMenu: false,
            posicion: 0);
        expect(r.inicio, ['frases']);
        expect(r.menu.contains('frases'), isFalse);
      });

      test('un acceso nunca queda en las dos listas ni se pierde', () {
        const todos = kAccesosDelInicio;
        for (final id in todos) {
          for (final enMenu in [false, true]) {
            for (var p = 0; p <= 6; p++) {
              final r = colocarAcceso(
                  inicio: inicio,
                  menu: menu,
                  id: id,
                  enMenu: enMenu,
                  posicion: p);
              final juntos = [...r.inicio, ...r.menu];
              expect(juntos.toSet().length, juntos.length,
                  reason: '$id $enMenu $p');
              expect(juntos.toSet(), todos.toSet(), reason: '$id $enMenu $p');
              expect((enMenu ? r.menu : r.inicio).contains(id), isTrue);
            }
          }
        }
      });
    });

    test('colocar guarda el orden del inicio y se recuerda en el dispositivo',
        () async {
      SharedPreferences.setMockInitialValues({});
      AccesosPersonales.menu.value = const [];
      AccesosPersonales.inicioOrden.value = const [];
      await AccesosPersonales.colocar('secuencias', enMenu: false, posicion: 0);
      expect(
          accesosEnInicio(AccesosPersonales.menu.value,
                  AccesosPersonales.inicioOrden.value)
              .first,
          'secuencias');
      await AccesosPersonales.colocar('frases', enMenu: true, posicion: 0);
      expect(AccesosPersonales.menu.value, ['frases']);

      // Otra "sesión": se vuelve a leer lo guardado.
      AccesosPersonales.menu.value = const [];
      AccesosPersonales.inicioOrden.value = const [];
      await AccesosPersonales.cargar();
      expect(AccesosPersonales.menu.value, ['frases']);
      expect(
          accesosEnInicio(AccesosPersonales.menu.value,
              AccesosPersonales.inicioOrden.value),
          ['secuencias', 'salas', 'cronograma', 'repertorio']);

      await AccesosPersonales.reiniciar();
      expect(AccesosPersonales.menu.value, isEmpty);
      expect(AccesosPersonales.inicioOrden.value, isEmpty);
    });

    test('el orden de la cuenta manda; sin dato no se toca', () async {
      SharedPreferences.setMockInitialValues({});
      AccesosPersonales.inicioOrden.value = const ['salas'];
      AccesosPersonales.aplicarInicioDeLaCuenta(null);
      expect(AccesosPersonales.inicioOrden.value, ['salas']);
      AccesosPersonales.aplicarInicioDeLaCuenta(['frases', 'salas']);
      expect(AccesosPersonales.inicioOrden.value, ['frases', 'salas']);
    });

    test('al cerrar sesión se borra también el orden del inicio', () async {
      SharedPreferences.setMockInitialValues({});
      await AccesosPersonales.colocar('repertorio', enMenu: false, posicion: 0);
      await AccesosPersonales.limpiarLocal();
      expect(AccesosPersonales.inicioOrden.value, isEmpty);
      await AccesosPersonales.cargar();
      expect(AccesosPersonales.inicioOrden.value, isEmpty);
    });

    test('accesosMenuValidos descarta lo desconocido y los repetidos', () {
      expect(accesosMenuValidos(['frases', 'xx', 'frases', 3, 'salas']),
          ['frases', 'salas']);
      expect(accesosMenuValidos(null), isEmpty);
      expect(accesosMenuValidos('frases'), isEmpty);
    });

    test('moverAcceso pone un acceso en otra posición', () {
      const base = ['a', 'b', 'c'];
      expect(moverAcceso(base, 'a', 2), ['b', 'c', 'a']);
      expect(moverAcceso(base, 'c', 0), ['c', 'a', 'b']);
      expect(moverAcceso(base, 'b', 1), base);
      expect(moverAcceso(base, 'x', 0), base);
      expect(moverAcceso(base, 'a', 9), base);
    });

    test('capitalizarTexto y las etiquetas del inicio y del menú', () {
      expect(capitalizarTexto('MIS SALAS'), 'Mis salas');
      expect(capitalizarTexto(''), '');
      final l = AppLocalizationsEs();
      expect(etiquetaDeAcceso(l, 'salas', boton: true), 'MIS SALAS');
      expect(etiquetaDeAcceso(l, 'salas'), 'Mis salas');
      expect(etiquetaDeAcceso(l, 'cronograma', boton: true), 'CRONOGRAMA');
      expect(etiquetaDeAcceso(l, 'secuencias'), 'Mis secuencias');
      expect(kAccesosDelInicio.contains('sonidista'), isFalse);
      // Un "sonidista" guardado de antes se descarta solo.
      expect(accesosMenuValidos(['sonidista', 'frases']), ['frases']);
    });
  });

  testWidgets('cómo instalar la app explica iPhone y Android', (tester) async {
    await tester.pumpWidget(conApp((context) => TextButton(
        onPressed: () => mostrarComoInstalar(context),
        child: const Text('abrir'))));
    await tester.tap(find.text('abrir'));
    await tester.pumpAndSettle();

    expect(find.text('Instalar la app'), findsOneWidget);
    expect(find.textContaining('iPhone: abrí esta página en Safari'),
        findsOneWidget);
    expect(find.textContaining('Android: en Chrome'), findsOneWidget);
    await tester.tap(find.text('Entendido'));
    await tester.pumpAndSettle();
    expect(find.text('Instalar la app'), findsNothing);
  });

  group('archivos compartidos desde otras apps', () {
    const canal = MethodChannel('soundcheckpro/compartir');

    void respondiendo(Future<Object?> Function(MethodCall) respuesta) {
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(canal, respuesta);
      addTearDown(() => TestDefaultBinaryMessengerBinding
          .instance.defaultBinaryMessenger
          .setMockMethodCallHandler(canal, null));
    }

    test('entrega el nombre y los bytes de cada archivo', () async {
      TestWidgetsFlutterBinding.ensureInitialized();
      respondiendo((llamada) async {
        expect(llamada.method, 'tomarArchivos');
        return [
          {
            'nombre': 'Tema.pdf',
            'bytes': Uint8List.fromList([37, 80, 68, 70])
          },
          {
            'nombre': 'texto compartido.txt',
            'bytes': Uint8List.fromList([65, 109])
          },
        ];
      });
      final archivos = await ArchivosCompartidos.tomar();
      expect(
          archivos.map((a) => a.nombre), ['Tema.pdf', 'texto compartido.txt']);
      expect(archivos.first.bytes, [37, 80, 68, 70]);
      expect(archivos.last.bytes, [65, 109]);
    });

    test('un archivo ilegible llega marcado para avisarlo', () async {
      TestWidgetsFlutterBinding.ensureInitialized();
      respondiendo((_) async => [
            {'nombre': 'Grande.pdf', 'bytes': Uint8List(0), 'ilegible': true},
            {
              'nombre': 'Bien.pdf',
              'bytes': Uint8List.fromList([1])
            },
          ]);
      final r = await ArchivosCompartidos.tomar();
      expect(r.map((a) => a.ilegible), [true, false]);
      expect(r.first.nombre, 'Grande.pdf');
    });

    test('sin nada pendiente devuelve una lista vacía', () async {
      TestWidgetsFlutterBinding.ensureInitialized();
      respondiendo((_) async => null);
      expect(await ArchivosCompartidos.tomar(), isEmpty);
      respondiendo((_) async => []);
      expect(await ArchivosCompartidos.tomar(), isEmpty);
    });

    test('si el canal falla no rompe la app', () async {
      TestWidgetsFlutterBinding.ensureInitialized();
      respondiendo((_) async => throw PlatformException(code: 'falla'));
      expect(await ArchivosCompartidos.tomar(), isEmpty);
    });
  });

  group('visor de cifrados: pedal, teclado y desplazamiento automático', () {
    final letra = List.generate(300, (i) => 'Línea $i de la letra').join('\n');

    /// El desplazamiento vertical del visor (hay también uno horizontal).
    ScrollPosition vertical(WidgetTester tester) => tester
        .stateList<ScrollableState>(find.byType(Scrollable))
        .map((s) => s.position)
        .firstWhere((p) => p.axis == Axis.vertical && p.maxScrollExtent > 0);

    Future<void> abrir(WidgetTester tester) async {
      tester.view.physicalSize = const Size(800, 1000);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(conApp((context) =>
          CifradoViewerScreen(titulo: 'Tema', cifradoOriginal: letra)));
      await tester.pumpAndSettle();
    }

    testWidgets('Av Pág y espacio bajan; Re Pág sube', (tester) async {
      await abrir(tester);
      expect(vertical(tester).pixels, 0);

      await tester.sendKeyEvent(LogicalKeyboardKey.pageDown);
      await tester.pumpAndSettle();
      final primera = vertical(tester).pixels;
      expect(primera, greaterThan(300));

      await tester.sendKeyEvent(LogicalKeyboardKey.space);
      await tester.pumpAndSettle();
      final segunda = vertical(tester).pixels;
      expect(segunda, greaterThan(primera));

      await tester.sendKeyEvent(LogicalKeyboardKey.pageUp);
      await tester.pumpAndSettle();
      expect(vertical(tester).pixels, lessThan(segunda));
    });

    testWidgets('las flechas arriba y abajo también desplazan', (tester) async {
      await abrir(tester);
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
      await tester.pumpAndSettle();
      final abajo = vertical(tester).pixels;
      expect(abajo, greaterThan(0));
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowUp);
      await tester.pumpAndSettle();
      expect(vertical(tester).pixels, lessThan(abajo));
    });

    testWidgets('no pasa de los extremos', (tester) async {
      await abrir(tester);
      await tester.sendKeyEvent(LogicalKeyboardKey.pageUp);
      await tester.pumpAndSettle();
      expect(vertical(tester).pixels, 0);
      for (var i = 0; i < 60; i++) {
        await tester.sendKeyEvent(LogicalKeyboardKey.pageDown);
        await tester.pumpAndSettle();
      }
      final p = vertical(tester);
      expect(p.pixels, p.maxScrollExtent);
    });

    testWidgets('con las flechas laterales y sin setlist no pasa nada',
        (tester) async {
      await abrir(tester);
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowLeft);
      await tester.pumpAndSettle();
      expect(find.text('Tema'), findsWidgets);
      expect(vertical(tester).pixels, 0);
    });

    testWidgets('el desplazamiento automático avanza solo y se pausa',
        (tester) async {
      await abrir(tester);
      await tester.tap(find.byIcon(Icons.play_circle));
      await tester.pump();
      await tester.pump(const Duration(seconds: 3));
      final avanzo = vertical(tester).pixels;
      expect(avanzo, greaterThan(20));

      await tester.tap(find.byIcon(Icons.pause_circle));
      await tester.pump();
      final alPausar = vertical(tester).pixels;
      await tester.pump(const Duration(seconds: 3));
      expect(vertical(tester).pixels, alPausar);
    });
  });

  group('tarjetas de inicio (primera vez)', () {
    testWidgets('muestran las tres opciones y se cierran con "Ahora no"',
        (tester) async {
      await tester.pumpWidget(conApp((context) => Center(
          child: ElevatedButton(
              onPressed: () => mostrarTarjetasDeInicio(context),
              child: const Text('abrir')))));
      await tester.tap(find.text('abrir'));
      await tester.pumpAndSettle();
      expect(find.text('¿Qué querés hacer hoy?'), findsOneWidget);
      expect(find.text('Toco o canto en una sala'), findsOneWidget);
      expect(find.text('Soy sonidista'), findsOneWidget);
      expect(find.text('Organizo mi grupo'), findsOneWidget);
      await tester.tap(find.text('Ahora no'));
      await tester.pumpAndSettle();
      expect(find.text('¿Qué querés hacer hoy?'), findsNothing);
    });

    testWidgets('con letra muy grande se pueden desplazar y no se desbordan',
        (tester) async {
      tester.view.physicalSize = const Size(540, 900);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(MediaQuery(
          data: const MediaQueryData(textScaler: TextScaler.linear(2.0)),
          child: conApp((context) => Center(
              child: ElevatedButton(
                  onPressed: () => mostrarTarjetasDeInicio(context),
                  child: const Text('abrir'))))));
      await tester.tap(find.text('abrir'));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    });
  });

  group('ayuda de cada pantalla (el "?")', () {
    testWidgets('el botón abre la ayuda con sus tres pasos y se cierra',
        (tester) async {
      await tester.pumpWidget(conApp(
          (context) => const Center(child: BotonAyuda(ayudaRepertorio))));
      expect(find.byIcon(Icons.help_outline), findsOneWidget);
      // no se abre sola
      expect(find.text('Mi repertorio'), findsNothing);
      await tester.tap(find.byIcon(Icons.help_outline));
      await tester.pumpAndSettle();
      expect(find.text('Mi repertorio'), findsOneWidget);
      expect(find.text('Subí un PDF con el botón de abajo a la derecha.'),
          findsOneWidget);
      expect(find.text('1'), findsOneWidget);
      expect(find.text('3'), findsOneWidget);
      await tester.tap(find.text('Entendido'));
      await tester.pumpAndSettle();
      expect(find.text('Subí un PDF con el botón de abajo a la derecha.'),
          findsNothing);
    });

    testWidgets('todas las ayudas tienen título, introducción y tres pasos',
        (tester) async {
      await tester.pumpWidget(conApp((context) => const SizedBox()));
      final l = AppLocalizationsEs();
      for (final f in [
        ayudaSala,
        ayudaConsola,
        ayudaRepertorio,
        ayudaSecuencias,
        ayudaCronogramaLista,
        ayudaGrupo
      ]) {
        final a = f(l);
        expect(a.titulo, isNotEmpty);
        expect(a.intro, isNotEmpty);
        expect(a.pasos.length, 3);
        expect(a.pasos.every((p) => p.isNotEmpty), isTrue);
      }
    });
  });

  group('mensajes de la consola a la sala', () {
    test('claveDeNombre: sin mayúsculas ni espacios de los lados, y sin barras',
        () {
      expect(MensajesSalaService.claveDeNombre('  Lu '), 'lu');
      expect(MensajesSalaService.claveDeNombre('LU'),
          MensajesSalaService.claveDeNombre('lu'));
      expect(MensajesSalaService.claveDeNombre('a/b'), 'a-b');
      expect(MensajesSalaService.claveDeNombre('José'), 'josé');
    });

    test('esParaMi: a todos, o a mi nombre sin importar mayúsculas ni espacios',
        () {
      expect(MensajesSalaService.esParaMi('todos', 'Lu'), isTrue);
      expect(MensajesSalaService.esParaMi('Lu', 'Lu'), isTrue);
      expect(MensajesSalaService.esParaMi(' lu ', 'LU'), isTrue);
      expect(MensajesSalaService.esParaMi('Beto', 'Lu'), isFalse);
      expect(MensajesSalaService.esParaMi('', 'Lu'), isFalse);
    });
  });

  group('rol por fichas y código propio', () {
    test(
        'fichaDeRol reconoce sonidista, músico, cantante y deja el resto como instrumento',
        () {
      expect(fichaDeRol('').tipo, isNull);
      expect(fichaDeRol('Sonidista').tipo, TipoRolSala.sonidista);
      expect(fichaDeRol('técnico de sonido').tipo, TipoRolSala.sonidista);
      expect(fichaDeRol('Músico').tipo, TipoRolSala.musico);
      expect(fichaDeRol('musico').extra, '');
      expect(fichaDeRol('Cantante').tipo, TipoRolSala.cantante);
      final g = fichaDeRol('Guitarra');
      expect(g.tipo, TipoRolSala.musico);
      expect(g.extra, 'Guitarra');
    });

    test('rolSegunFicha arma el rol que se guarda', () {
      expect(rolSegunFicha(TipoRolSala.sonidista, 'x'), 'Sonidista');
      expect(rolSegunFicha(TipoRolSala.musico, ''), 'Músico');
      expect(rolSegunFicha(TipoRolSala.musico, ' Guitarra '), 'Guitarra');
      expect(rolSegunFicha(TipoRolSala.cantante, ''), 'Cantante');
      expect(rolSegunFicha(TipoRolSala.otro, 'Corista'), 'Corista');
      expect(rolSegunFicha(null, 'x'), '');
    });

    test('codigoDeSalaPropioValido: 8 del alfabeto sin 0, 1, I, L ni O', () {
      expect(codigoDeSalaPropioValido('IGLESIA1'), isFalse); // I, L y 1
      expect(codigoDeSalaPropioValido('TEMPS234'), isTrue);
      expect(codigoDeSalaPropioValido('ABCD2345'), isTrue);
      expect(codigoDeSalaPropioValido('ABCD234'), isFalse);
      expect(codigoDeSalaPropioValido('ABCD23456'), isFalse);
      expect(codigoDeSalaPropioValido('abcd2345'), isFalse); // ya en mayúsculas
      for (var k = 0; k < 20; k++) {
        expect(codigoDeSalaPropioValido(generarCodigoSala()), isTrue);
      }
    });

    testWidgets('las fichas escriben el rol y se reflejan al cargar uno',
        (tester) async {
      final c = TextEditingController(text: 'Guitarra');
      await tester.pumpWidget(conApp((context) =>
          SingleChildScrollView(child: SelectorDeRol(controller: c))));
      expect(find.text('Sonidista'), findsOneWidget);
      expect(find.text('Entrás a la pantalla de pedidos.'), findsOneWidget);
      await tester.tap(find.text('Sonidista'));
      await tester.pump();
      expect(c.text, 'Sonidista');
      expect(
          find.text('Entrás a la consola y recibís los pedidos de la banda.'),
          findsOneWidget);
      await tester.tap(find.text('Cantante'));
      await tester.pump();
      expect(c.text, 'Cantante');
      await tester.enterText(find.byType(TextField), 'Voz');
      await tester.pump();
      expect(c.text, 'Voz');
    });
  });
}
