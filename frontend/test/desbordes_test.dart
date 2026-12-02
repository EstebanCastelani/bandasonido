// Ninguna pantalla debe desbordarse (la franja amarilla y negra de Flutter) en
// un celular chico (320 px de ancho) con la letra al doble, en los 5 idiomas.
import 'package:appsonido_frontend/l10n/app_localizations.dart';
import 'package:appsonido_frontend/main.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

Widget _app(Locale idioma, Widget Function(BuildContext) contenido) =>
    MaterialApp(
      localizationsDelegates: const [
        AppLocalizations.delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      supportedLocales: AppLocalizations.supportedLocales,
      locale: idioma,
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context)
            .copyWith(textScaler: const TextScaler.linear(2)),
        child: child!,
      ),
      home: Builder(builder: (context) {
        L10n.t = AppLocalizations.of(context);
        return contenido(context);
      }),
    );

/// Pantallas que se pueden armar sin servidor.
final Map<String, Widget Function(BuildContext)> _pantallas = {
  'Acerca de': (_) => const AcercaDeScreen(),
  'Sala de ejemplo': (_) => const SalaEjemploScreen(),
  'Estadísticas': (_) => const EstadisticasScreen(),
  'Menú ☰': (_) =>
      const Align(alignment: Alignment.topRight, child: MenuHamburguesa()),
};

/// Diálogos y hojas que se abren con un botón.
final Map<String, Future<void> Function(BuildContext)> _dialogos = {
  'Guía de bienvenida': mostrarGuiaDeBienvenida,
  'Qué querés hacer hoy': mostrarTarjetasDeInicio,
  'Compartir sala': (c) => mostrarCompartirSala(c, 'ABCD2345'),
  'Cómo instalar': mostrarComoInstalar,
  'Ayuda del cronograma': (c) => mostrarAyuda(c, ayudaCronogramaLista(c.l10n)),
};

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  for (final idioma in AppLocalizations.supportedLocales) {
    for (final e in _pantallas.entries) {
      testWidgets('${e.key} no se desborda en ${idioma.languageCode}',
          (tester) async {
        tester.view.devicePixelRatio = 1;
        tester.view.physicalSize = const Size(320, 640);
        addTearDown(tester.view.reset);
        await tester.pumpWidget(_app(idioma, e.value));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
      });
    }

    for (final e in _dialogos.entries) {
      testWidgets('${e.key} no se desborda en ${idioma.languageCode}',
          (tester) async {
        tester.view.devicePixelRatio = 1;
        tester.view.physicalSize = const Size(320, 640);
        addTearDown(tester.view.reset);
        await tester.pumpWidget(_app(
            idioma,
            (context) => Scaffold(
                body: TextButton(
                    onPressed: () => e.value(context),
                    child: const Text('abrir')))));
        await tester.tap(find.text('abrir'));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
      });
    }
  }
}
