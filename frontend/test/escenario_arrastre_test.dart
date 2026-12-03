// Arrastrar un elemento en el celular: la pestaña Escenario está dentro de las
// pestañas de la sala (que se deslizan de costado) y de una lista (que se
// desliza hacia abajo). El dedo sobre un elemento tiene que moverlo a él.
import 'package:appsonido_frontend/escenario.dart';
import 'package:appsonido_frontend/l10n/app_localizations.dart';
import 'package:appsonido_frontend/main.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';

const _escenario = Escenario(
  nombre: 'Prueba',
  duenoUid: 'u1',
  version: 1,
  elementos: [
    ElementoEscenario(id: 'a', tipo: TipoElemento.voz, x: 500, y: 500),
  ],
);

void main() {
  late List<Escenario> guardados;
  late TabController pestanas;

  Future<void> abrir(WidgetTester t,
      {bool soloLectura = false, double? umbral, double alto = 700}) async {
    guardados = [];
    t.view.physicalSize = Size(360, alto);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    pestanas = TabController(length: 2, initialIndex: 1, vsync: t);
    addTearDown(pestanas.dispose);
    await t.pumpWidget(MaterialApp(
      localizationsDelegates: const [
        AppLocalizations.delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      supportedLocales: AppLocalizations.supportedLocales,
      locale: const Locale('es'),
      // El umbral táctil que informa cada celular (suele ser chico).
      builder: (context, hijo) => MediaQuery(
          data: MediaQuery.of(context).copyWith(
              gestureSettings: DeviceGestureSettings(touchSlop: umbral)),
          child: hijo!),
      home: Builder(builder: (context) {
        L10n.t = AppLocalizations.of(context);
        return Scaffold(
          body: TabBarView(controller: pestanas, children: [
            const SizedBox(),
            EscenarioEditor(
                escenario: _escenario,
                soloLectura: soloLectura,
                alGuardar: (e) async => guardados.add(e)),
          ]),
        );
      }),
    ));
    await t.pumpAndSettle();
  }

  /// Un dedo de verdad avanza de a poquito, no de un salto.
  Future<void> arrastrar(WidgetTester t, Finder sobre, Offset total) async {
    final dedo = await t.startGesture(t.getCenter(sobre));
    for (var i = 0; i < 40; i++) {
      await dedo.moveBy(total / 40);
      await t.pump(const Duration(milliseconds: 10));
    }
    await dedo.up();
    await t.pumpAndSettle();
  }

  final elemento = find.byIcon(TipoElemento.voz.icono).first;

  for (final umbral in [null, 8.0, 4.0]) {
    for (final caso in {
      'de costado': const Offset(80, 0),
      'hacia arriba': const Offset(0, -80),
      'en diagonal': const Offset(60, 60),
    }.entries) {
      testWidgets('arrastrar ${caso.key} mueve el elemento (umbral $umbral)',
          (tester) async {
        await abrir(tester, umbral: umbral);
        final antes = tester.getCenter(elemento);
        await arrastrar(tester, elemento, caso.value);
        expect(pestanas.index, 1, reason: 'cambió de pestaña');
        final corrido = tester.getCenter(elemento) - antes;
        expect(corrido.dx * caso.value.dx.sign,
            greaterThanOrEqualTo(caso.value.dx.abs() / 2));
        expect(corrido.dy * caso.value.dy.sign,
            greaterThanOrEqualTo(caso.value.dy.abs() / 2));
        await tester.pump(const Duration(seconds: 2));
        expect(guardados, isNotEmpty);
      });
    }
  }

  testWidgets('un toque con un temblor del dedo sigue seleccionando',
      (tester) async {
    await abrir(tester, umbral: 8, alto: 1600);
    final dedo = await tester.startGesture(tester.getCenter(elemento));
    await dedo.moveBy(const Offset(2, 2));
    await dedo.up();
    await tester.pumpAndSettle();
    expect(find.byTooltip('Cerrar'), findsOneWidget);
  });

  testWidgets('quien solo consulta sigue deslizando las pestañas',
      (tester) async {
    await abrir(tester, soloLectura: true);
    await arrastrar(tester, elemento, const Offset(300, 0));
    expect(pestanas.index, 0);
  });
}
