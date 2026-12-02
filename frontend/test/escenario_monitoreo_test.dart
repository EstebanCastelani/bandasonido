// Monitoreo (Etapa 7): preferencias por fuente, resumen para el sonidista y
// pantalla. Son pedidos de escucha: nada controla una consola.
import 'package:appsonido_frontend/escenario.dart';
import 'package:appsonido_frontend/l10n/app_localizations.dart';
import 'package:appsonido_frontend/main.dart'
    show L10n, construirTema, AppPalette;
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';

AppLocalizations _l([String idioma = 'es']) =>
    lookupAppLocalizations(Locale(idioma));

const _elementos = [
  ElementoEscenario(
      id: 'vz', tipo: TipoElemento.voz, x: 100, y: 100, integrante: 'Ana'),
  ElementoEscenario(id: 'bj', tipo: TipoElemento.bajo, x: 300, y: 100),
  ElementoEscenario(id: 'm1', tipo: TipoElemento.monitor, x: 100, y: 900),
  ElementoEscenario(
      id: 'm2',
      tipo: TipoElemento.monitor,
      x: 800,
      y: 900,
      nombre: 'Side batería'),
];

const _escenario = Escenario(
    nombre: 'Banda', duenoUid: 'u1', version: 1, elementos: _elementos);

void main() {
  group('fuentes y nombres', () {
    test('las fuentes son los elementos (sin monitores) más click y pistas',
        () {
      final f = fuentesDeMonitoreo(_elementos, _l());
      expect(f.map((x) => x.clave), ['vz', 'bj', kFuenteClick, kFuentePistas]);
      expect(f.first.nombre, 'Voz (Ana)');
    });

    test('sin fuentes en el escenario se ofrece una lista fija por tipo', () {
      final f = fuentesDeMonitoreo(const [], _l());
      expect(f.map((x) => x.clave), contains('tipo_bateria'));
      expect(f.last.clave, kFuentePistas);
      expect(f.where((x) => x.clave == 'tipo_monitor'), isEmpty);
    });

    test('los monitores sin nombre se numeran en el orden del plano', () {
      expect(nombreDeMonitor(_elementos[2], _elementos, _l()), 'Monitor 1');
      expect(nombreDeMonitor(_elementos[3], _elementos, _l()), 'Side batería');
    });
  });

  group('lectura defensiva', () {
    test('descarta niveles inválidos y recorta textos', () {
      final p = PrefMonitoreo.deDatos('u1', {
        'nombre': 'a' * 100,
        'monitorId': 'm1',
        'nota': 'b' * 300,
        'niveles': {'vz': 3, 'bj': 9, 'click': 'x', '': 1, 'k' * 21: 1, 5: 1},
      })!;
      expect(p.nombre.length, kMaxNombreMonitoreo);
      expect(p.nota.length, kMaxNotaMonitoreo);
      expect(p.niveles, {'vz': NivelMonitor.mas});
    });

    test('sin datos o sin id no es una preferencia', () {
      expect(PrefMonitoreo.deDatos('u1', null), isNull);
      expect(PrefMonitoreo.deDatos('', {'niveles': {}}), isNull);
      expect(PrefMonitoreo.deDatos('u1', {'niveles': 'x'})!.niveles, isEmpty);
    });

    test('ida y vuelta por el documento guardado', () {
      const p = PrefMonitoreo(
          id: 'u1',
          nombre: 'Ana',
          monitorId: 'm1',
          niveles: {'vz': NivelMonitor.mas, 'click': NivelMonitor.nada},
          nota: 'Más grave');
      final d = EscenarioService.datosMonitoreo(p);
      expect(d.containsKey('actualizadoEn'), isTrue);
      final vuelta = PrefMonitoreo.deDatos('u1', d)!;
      expect(vuelta.niveles, p.niveles);
      expect(vuelta.monitorId, 'm1');
      expect(vuelta.nota, 'Más grave');
    });

    test('lo vacío no escribe campos de más', () {
      final d = EscenarioService.datosMonitoreo(const PrefMonitoreo(id: 'u1'));
      expect(d.keys.toSet(), {'niveles', 'actualizadoEn'});
    });
  });

  group('resumen para el sonidista', () {
    const ana = PrefMonitoreo(
        id: 'a',
        nombre: 'Ana',
        monitorId: 'm1',
        niveles: {'vz': NivelMonitor.mas, 'bj': NivelMonitor.normal},
        nota: 'Más grave');
    const beto = PrefMonitoreo(
        id: 'b', nombre: 'Beto', niveles: {kFuenteClick: NivelMonitor.mas});
    const carla = PrefMonitoreo(
        id: 'c',
        nombre: 'Carla',
        monitorId: 'm2',
        niveles: {'vz': NivelMonitor.poco});
    const fantasma = PrefMonitoreo(
        id: 'd',
        nombre: 'Dani',
        monitorId: 'borrado',
        niveles: {'vz': NivelMonitor.nada});

    test('agrupa por monitor en el orden del plano y deja al final los sueltos',
        () {
      final g =
          resumenMonitoreo([beto, carla, ana, fantasma], _elementos, _l());
      expect(g.map((x) => x.titulo),
          ['Monitor 1', 'Side batería', 'Sin monitor asignado']);
      expect(g[2].prefs.map((p) => p.nombre), ['Beto', 'Dani']);
    });

    test('omite a quien no indicó nada', () {
      final g = resumenMonitoreo(
          [const PrefMonitoreo(id: 'x', nombre: 'Vacío')], _elementos, _l());
      expect(g, isEmpty);
    });

    test('la línea sigue el orden de las fuentes e ignora las que ya no están',
        () {
      final f = fuentesDeMonitoreo(_elementos, _l());
      final p = ana.copiaCon({'viejo': NivelMonitor.mas});
      expect(lineaDePreferencia(p, f, _l()), 'Voz (Ana): Más · Bajo: Normal');
    });
  });

  group('la pantalla', () {
    Widget app(Widget hijo,
            {double escala = 1, String idioma = 'es', ThemeData? tema}) =>
        MaterialApp(
          theme: tema,
          localizationsDelegates: const [
            AppLocalizations.delegate,
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          supportedLocales: AppLocalizations.supportedLocales,
          locale: Locale(idioma),
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context)
                .copyWith(textScaler: TextScaler.linear(escala)),
            child: child!,
          ),
          home: Builder(builder: (context) {
            L10n.t = AppLocalizations.of(context);
            return Scaffold(body: hijo);
          }),
        );

    void pantalla(WidgetTester t, {double ancho = 420, double alto = 2000}) {
      t.view.devicePixelRatio = 1;
      t.view.physicalSize = Size(ancho, alto);
      addTearDown(t.view.reset);
    }

    Widget editor({
      Map<String, PrefMonitoreo> monitoreo = const {},
      String? miUid = 'u2',
      Future<void> Function(PrefMonitoreo)? guardar,
    }) =>
        EscenarioEditor(
          escenario: _escenario,
          soloLectura: true,
          alGuardar: (_) async {},
          monitoreo: monitoreo,
          miUid: miUid,
          alGuardarMonitoreo: guardar,
        );

    Future<void> abrir(WidgetTester t, [String texto = 'Monitoreo']) async {
      await t.tap(find.text(texto));
      await t.pumpAndSettle();
    }

    testWidgets('cada músico guarda su preferencia', (tester) async {
      pantalla(tester);
      final guardadas = <PrefMonitoreo>[];
      await tester
          .pumpWidget(app(editor(guardar: (p) async => guardadas.add(p))));
      await tester.pumpAndSettle();
      await abrir(tester);
      expect(
          find.text(
              'Son preferencias y pedidos para el sonidista: la app no controla el volumen real de ninguna consola.'),
          findsOneWidget);
      await tester.enterText(
          find.widgetWithText(TextField, 'Mi nombre'), 'Beto');
      // Voz (Ana) -> Más
      await tester.tap(find.byType(DropdownButton<int>).first);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Más').last);
      await tester.pumpAndSettle();
      await tester.enterText(
          find.widgetWithText(TextField, 'Nota para el sonidista'), 'Fuerte');
      await tester.tap(find.text('Guardar'));
      await tester.pumpAndSettle();
      expect(guardadas, hasLength(1));
      final p = guardadas.single;
      expect(p.id, 'u2');
      expect(p.nombre, 'Beto');
      expect(p.niveles, {'vz': NivelMonitor.mas});
      expect(p.nota, 'Fuerte');
      expect(find.text('Preferencias guardadas'), findsOneWidget);
    });

    testWidgets('elige uno de los monitores del plano', (tester) async {
      pantalla(tester);
      final guardadas = <PrefMonitoreo>[];
      await tester
          .pumpWidget(app(editor(guardar: (p) async => guardadas.add(p))));
      await tester.pumpAndSettle();
      await abrir(tester);
      await tester.tap(find.byType(DropdownButtonFormField<String>));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Side batería').last);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Guardar'));
      await tester.pumpAndSettle();
      expect(guardadas.single.monitorId, 'm2');
    });

    testWidgets('si falla el guardado avisa', (tester) async {
      pantalla(tester);
      await tester.pumpWidget(
          app(editor(guardar: (_) async => throw Exception('sin red'))));
      await tester.pumpAndSettle();
      await abrir(tester);
      await tester.tap(find.text('Guardar'));
      await tester.pumpAndSettle();
      expect(find.text('No se pudieron guardar las preferencias.'),
          findsOneWidget);
    });

    testWidgets('lo ya guardado aparece aunque llegue tarde', (tester) async {
      pantalla(tester);
      await tester.pumpWidget(app(editor(guardar: (_) async {})));
      await tester.pumpAndSettle();
      await abrir(tester);
      await tester.pumpWidget(app(editor(guardar: (_) async {}, monitoreo: {
        'u2': const PrefMonitoreo(
            id: 'u2',
            nombre: 'Beto',
            niveles: {kFuenteClick: NivelMonitor.mas},
            nota: 'Click fuerte'),
      })));
      await tester.pumpAndSettle();
      expect(find.widgetWithText(TextField, 'Beto'), findsOneWidget);
      expect(find.widgetWithText(TextField, 'Click fuerte'), findsOneWidget);
    });

    testWidgets('el resumen se actualiza con lo de todos', (tester) async {
      pantalla(tester);
      await tester.pumpWidget(app(editor(guardar: (_) async {})));
      await tester.pumpAndSettle();
      await abrir(tester);
      expect(find.text('Todavía nadie indicó preferencias.'), findsOneWidget);
      await tester.pumpWidget(app(editor(guardar: (_) async {}, monitoreo: {
        'u1': const PrefMonitoreo(
            id: 'u1',
            nombre: 'Ana',
            monitorId: 'm1',
            niveles: {'vz': NivelMonitor.mas},
            nota: 'Más grave'),
      })));
      await tester.pumpAndSettle();
      expect(find.text('Monitor 1'), findsWidgets);
      expect(find.text('Ana: Voz (Ana): Más'), findsOneWidget);
      expect(find.text('Más grave'), findsOneWidget);
      expect(find.text('Todavía nadie indicó preferencias.'), findsNothing);
    });

    testWidgets('sin poder guardar solo se ve el resumen', (tester) async {
      pantalla(tester);
      await tester.pumpWidget(app(editor(miUid: null)));
      await tester.pumpAndSettle();
      await abrir(tester);
      expect(find.text('Guardar'), findsNothing);
      expect(find.text('Resumen para el sonidista'), findsOneWidget);
    });

    for (final idioma in ['es', 'en', 'pt', 'fr', 'it']) {
      testWidgets('entra en 320 px con la letra al doble ($idioma)',
          (tester) async {
        pantalla(tester, ancho: 320, alto: 2600);
        final l = _l(idioma);
        await tester.pumpWidget(app(
            editor(guardar: (_) async {}, monitoreo: {
              'u1': const PrefMonitoreo(
                  id: 'u1',
                  nombre: 'Ana con un nombre bastante largo',
                  monitorId: 'm2',
                  niveles: {
                    'vz': NivelMonitor.mas,
                    'bj': NivelMonitor.poco,
                    kFuenteClick: NivelMonitor.normal,
                    kFuentePistas: NivelMonitor.nada
                  },
                  nota: 'Una nota larga para probar que el texto se acomoda'),
            }),
            escala: 2,
            idioma: idioma));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        await tester.tap(find.text(l.monitoreoBoton));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
      });
    }

    for (final paleta in AppPalette.todas) {
      for (final brillo in Brightness.values) {
        testWidgets('contraste de Monitoreo: ${paleta.key} (${brillo.name})',
            (tester) async {
          final semantica = tester.ensureSemantics();
          pantalla(tester);
          await tester.pumpWidget(app(
              editor(guardar: (_) async {}, monitoreo: {
                'u1': const PrefMonitoreo(
                    id: 'u1',
                    nombre: 'Ana',
                    monitorId: 'm1',
                    niveles: {'vz': NivelMonitor.mas},
                    nota: 'Nota'),
              }),
              tema: construirTema(paleta, brillo)));
          await tester.pumpAndSettle();
          await abrir(tester);
          await expectLater(tester, meetsGuideline(textContrastGuideline));
          await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
          await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
          semantica.dispose();
        });
      }
    }
  });
}

extension on PrefMonitoreo {
  PrefMonitoreo copiaCon(Map<String, NivelMonitor> extra) => PrefMonitoreo(
      id: id,
      nombre: nombre,
      monitorId: monitorId,
      niveles: {...niveles, ...extra},
      nota: nota);
}
