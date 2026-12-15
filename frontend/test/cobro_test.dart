// Cobro de la versión Pro: la marca de la cuenta, la verificación contra el
// servidor y los botones de compra.
import 'package:appsonido_frontend/l10n/app_localizations.dart';
import 'package:appsonido_frontend/main.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

Widget conApp(Widget contenido, {String idioma = 'es', double letra = 1}) =>
    MaterialApp(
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
              .copyWith(textScaler: TextScaler.linear(letra)),
          child: child!),
      home: Builder(builder: (context) {
        L10n.t = AppLocalizations.of(context);
        return Scaffold(body: SingleChildScrollView(child: contenido));
      }),
    );

const ofertas = [
  OfertaPro(kPlanMensual, r'US$ 2,00'),
  OfertaPro(kPlanAnual, r'US$ 20,00'),
];

void main() {
  test('el cobro está apagado mientras no se decida encenderlo', () {
    expect(kCobroActivo, isFalse);
    expect(CobroService.disponible, isFalse);
  });

  test('la marca de la cuenta es la huella SHA-256 que calcula el servidor',
      () {
    expect(huellaDeCuenta('u1'),
        'bb82030dbc2bcaba32a90bf2e207a84a856fc5f033b77c480836ab6f77f40f19');
  });

  group('verificación en el servidor', () {
    Future<ResultadoCompra> verificar(http.Response respuesta) =>
        verificarCompraEnServidor('comprobante', tokenSesion: 'sesion',
            cliente: MockClient((r) async {
          expect(r.url.path, '/compras/verificar');
          expect(r.headers['Authorization'], 'Bearer sesion');
          expect(r.body, '{"token":"comprobante"}');
          return respuesta;
        }));

    test('activada, pendiente o fallo', () async {
      expect(await verificar(http.Response('{"pro":true}', 200)),
          ResultadoCompra.activada);
      expect(
          await verificar(http.Response('{"pro":false,"pendiente":true}', 200)),
          ResultadoCompra.pendiente);
      expect(await verificar(http.Response('{"pro":false}', 200)),
          ResultadoCompra.fallo);
      expect(await verificar(http.Response('{}', 503)), ResultadoCompra.fallo);
      expect(await verificar(http.Response('no es json', 200)),
          ResultadoCompra.fallo);
    });
  });

  testWidgets('muestra los dos planes con su precio y avisa cuál se toca',
      (tester) async {
    final compradas = <String>[];
    await tester.pumpWidget(conApp(OpcionesPro(
        ofertas: ofertas,
        ocupado: false,
        alComprar: (o) => compradas.add(o.plan),
        alRestaurar: () {},
        alAdministrar: () {})));
    await tester.tap(find.text(r'Mensual: US$ 2,00'));
    await tester.tap(find.text(r'Anual: US$ 20,00'));
    expect(compradas, [kPlanMensual, kPlanAnual]);
    expect(find.text('Restaurar compra'), findsOneWidget);
    expect(find.textContaining('se renueva sola'), findsOneWidget);
  });

  testWidgets('mientras compra no deja tocar de nuevo', (tester) async {
    var veces = 0;
    await tester.pumpWidget(conApp(OpcionesPro(
        ofertas: ofertas,
        ocupado: true,
        alComprar: (_) => veces++,
        alRestaurar: () => veces++,
        alAdministrar: () {})));
    await tester.tap(find.text(r'Mensual: US$ 2,00'));
    await tester.tap(find.text('Restaurar compra'));
    expect(veces, 0);
  });

  for (final idioma in ['es', 'en', 'pt', 'it', 'fr']) {
    testWidgets('entra en 320 px con la letra al doble ($idioma)',
        (tester) async {
      tester.view.physicalSize = const Size(320, 700);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(conApp(
          OpcionesPro(
              ofertas: ofertas,
              ocupado: false,
              alComprar: (_) {},
              alRestaurar: () {},
              alAdministrar: () {}),
          idioma: idioma,
          letra: 2));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    });
  }
}
