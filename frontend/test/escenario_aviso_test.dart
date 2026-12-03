// Aviso de "esta sala tiene un escenario" para quien no activó la pestaña.
import 'package:appsonido_frontend/escenario.dart';
import 'package:appsonido_frontend/l10n/app_localizations.dart';
import 'package:appsonido_frontend/main.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

const _deOtra =
    Escenario(nombre: 'E', duenoUid: 'otra', version: 1, elementos: []);

const _texto = 'Esta sala tiene un escenario con la ubicación de la banda.';

Widget _app(Widget Function() hijo,
        {Locale idioma = const Locale('es'),
        ThemeData? tema,
        double letra = 1}) =>
    MaterialApp(
      theme: tema,
      localizationsDelegates: const [
        AppLocalizations.delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      supportedLocales: AppLocalizations.supportedLocales,
      locale: idioma,
      builder: (context, child) {
        L10n.t = AppLocalizations.of(context);
        return MediaQuery(
            data: MediaQuery.of(context)
                .copyWith(textScaler: TextScaler.linear(letra)),
            child: child!);
      },
      home: Scaffold(body: hijo()),
    );

void main() {
  late int consultas;
  late int vistos;
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    consultas = 0;
    vistos = 0;
  });

  AvisoEscenarioDeSala aviso(
          {bool oculta = true,
          Escenario? hay = _deOtra,
          String uid = 'yo',
          String sala = 'ABCD2345'}) =>
      AvisoEscenarioDeSala(
        codigoSala: sala,
        pestanaOculta: oculta,
        miUid: uid,
        consultar: () async {
          consultas++;
          return hay;
        },
        alVer: () => vistos++,
        child: const Text('contenido'),
      );

  testWidgets('avisa y "Verlo" activa la pestaña', (tester) async {
    await tester.pumpWidget(_app(aviso));
    await tester.pumpAndSettle();
    expect(find.text(_texto), findsOneWidget);
    await tester.tap(find.text('Verlo'));
    await tester.pumpAndSettle();
    expect(vistos, 1);
    expect(find.text(_texto), findsNothing);
    expect(find.text('contenido'), findsOneWidget);
  });

  testWidgets('"Ahora no" no vuelve a salir en esa sala, sí en otra',
      (tester) async {
    await tester.pumpWidget(_app(aviso));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Ahora no'));
    await tester.pumpAndSettle();
    expect(vistos, 0);
    await tester.pumpWidget(const SizedBox());
    await tester.pumpWidget(_app(aviso));
    await tester.pumpAndSettle();
    expect(find.text(_texto), findsNothing);
    expect(consultas, 1, reason: 'ya visto: ni se consulta');
    await tester.pumpWidget(const SizedBox());
    await tester.pumpWidget(_app(() => aviso(sala: 'OTRA2345')));
    await tester.pumpAndSettle();
    expect(find.text(_texto), findsOneWidget);
  });

  testWidgets('con la pestaña activada no consulta; al saberse oculta, sí',
      (tester) async {
    await tester.pumpWidget(_app(() => aviso(oculta: false)));
    await tester.pumpAndSettle();
    expect(consultas, 0);
    await tester.pumpWidget(_app(aviso));
    await tester.pumpAndSettle();
    expect(consultas, 1);
    expect(find.text(_texto), findsOneWidget);
  });

  testWidgets('sin escenario, o siendo quien lo creó, no avisa',
      (tester) async {
    await tester.pumpWidget(_app(() => aviso(hay: null)));
    await tester.pumpAndSettle();
    expect(find.text(_texto), findsNothing);
    await tester.pumpWidget(const SizedBox());
    await tester.pumpWidget(_app(() => aviso(uid: 'otra')));
    await tester.pumpAndSettle();
    expect(find.text(_texto), findsNothing);
  });

  testWidgets('si la consulta falla la sala sigue igual', (tester) async {
    await tester.pumpWidget(_app(() => AvisoEscenarioDeSala(
        codigoSala: 'ABCD2345',
        pestanaOculta: true,
        miUid: 'yo',
        consultar: () async => throw StateError('sin red'),
        alVer: () {},
        child: const Text('contenido'))));
    await tester.pumpAndSettle();
    expect(find.text('contenido'), findsOneWidget);
    expect(find.text(_texto), findsNothing);
  });

  for (final idioma in AppLocalizations.supportedLocales) {
    testWidgets(
        'entra en 320 px con la letra al doble (${idioma.languageCode})',
        (tester) async {
      tester.view.physicalSize = const Size(320, 640);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(_app(aviso, idioma: idioma, letra: 2));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    });
  }

  for (final paleta in AppPalette.todas) {
    for (final brillo in Brightness.values) {
      testWidgets('contraste y botones: ${paleta.key} (${brillo.name})',
          (tester) async {
        final semantica = tester.ensureSemantics();
        await tester
            .pumpWidget(_app(aviso, tema: construirTema(paleta, brillo)));
        await tester.pumpAndSettle();
        await expectLater(tester, meetsGuideline(textContrastGuideline));
        await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
        semantica.dispose();
      });
    }
  }
}
