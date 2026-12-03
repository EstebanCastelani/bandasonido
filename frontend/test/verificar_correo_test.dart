// Pantalla obligatoria "Verificá tu correo" (cuentas con correo y contraseña).
import 'package:appsonido_frontend/l10n/app_localizations.dart';
import 'package:appsonido_frontend/main.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';

Widget _app(Widget pantalla,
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
          child: child!,
        );
      },
      home: pantalla,
    );

class _Cuenta {
  bool verificado = false;
  int comprobaciones = 0, reenvios = 0, google = 0, salidas = 0, entradas = 0;
  int automaticos = 0;

  VerificarCorreoScreen pantalla([String correo = 'ana@gmail.com']) =>
      VerificarCorreoScreen(
        correo: correo,
        enviarSiHaceFalta: () async {
          automaticos++;
          return true;
        },
        comprobar: () async {
          comprobaciones++;
          return verificado;
        },
        reenviar: () async {
          reenvios++;
          return true;
        },
        conGoogle: (_) async {
          google++;
          verificado = true;
        },
        salir: () async => salidas++,
        alEntrar: (_) => entradas++,
      );
}

void main() {
  testWidgets('sin verificar no entra y lo avisa', (tester) async {
    final c = _Cuenta();
    await tester.pumpWidget(_app(c.pantalla()));
    await tester.pumpAndSettle();
    expect(c.automaticos, 1);
    expect(find.textContaining('ana@gmail.com'), findsOneWidget);

    await tester.tap(find.text('Ya lo verifiqué'));
    await tester.pumpAndSettle();
    expect(c.entradas, 0);
    expect(find.textContaining('Todavía no figura'), findsOneWidget);
  });

  testWidgets('verificado entra una sola vez', (tester) async {
    final c = _Cuenta()..verificado = true;
    await tester.pumpWidget(_app(c.pantalla()));
    await tester.tap(find.text('Ya lo verifiqué'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Ya lo verifiqué'));
    await tester.pumpAndSettle();
    expect(c.entradas, 1);
  });

  testWidgets('al volver del correo se comprueba sola', (tester) async {
    final c = _Cuenta()..verificado = true;
    await tester.pumpWidget(_app(c.pantalla()));
    for (final estado in [
      AppLifecycleState.inactive,
      AppLifecycleState.hidden,
      AppLifecycleState.paused,
      AppLifecycleState.hidden,
      AppLifecycleState.inactive,
      AppLifecycleState.resumed,
    ]) {
      tester.binding.handleAppLifecycleStateChanged(estado);
    }
    await tester.pumpAndSettle();
    expect(c.entradas, 1);
  });

  testWidgets('reenviar, usar otro correo y entrar con Google', (tester) async {
    final c = _Cuenta();
    await tester.pumpWidget(_app(c.pantalla()));
    await tester.tap(find.text('Reenviar correo'));
    await tester.pumpAndSettle();
    expect(c.reenvios, 1);
    await tester.tap(find.text('Usar otro correo'));
    await tester.pumpAndSettle();
    expect(c.salidas, 1);
    expect(c.entradas, 0);
    await tester.tap(find.text('Continuar con Google'));
    await tester.pumpAndSettle();
    expect(c.google, 1);
    expect(c.entradas, 1);
  });

  testWidgets('si el correo no es Gmail no ofrece Google', (tester) async {
    await tester.pumpWidget(_app(_Cuenta().pantalla('ana@hotmail.com')));
    await tester.pumpAndSettle();
    expect(find.text('Continuar con Google'), findsNothing);
  });

  for (final idioma in AppLocalizations.supportedLocales) {
    testWidgets(
        'entra en 320 px con la letra al doble (${idioma.languageCode})',
        (tester) async {
      tester.view.physicalSize = const Size(320, 640);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(_app(
          _Cuenta().pantalla('un.correo.bastante.largo@gmail.com'),
          idioma: idioma,
          letra: 2));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    });
  }

  for (final paleta in AppPalette.todas) {
    for (final brillo in Brightness.values) {
      testWidgets('contraste y botones: ${paleta.key} (${brillo.name})',
          (tester) async {
        final semantica = tester.ensureSemantics();
        await tester.pumpWidget(
            _app(_Cuenta().pantalla(), tema: construirTema(paleta, brillo)));
        await tester.pumpAndSettle();
        await expectLater(tester, meetsGuideline(textContrastGuideline));
        await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
        await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
        semantica.dispose();
      });
    }
  }
}
