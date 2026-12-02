// Accesibilidad: cada botón tiene una etiqueta que un lector de pantalla puede
// leer y un área táctil de al menos 48 px (guías de Android).
import 'package:appsonido_frontend/l10n/app_localizations.dart';
import 'package:appsonido_frontend/main.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

Widget _app(Widget Function(BuildContext) contenido) => MaterialApp(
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
        return contenido(context);
      }),
    );

final Map<String, Widget Function(BuildContext)> _pantallas = {
  'Acerca de': (_) => const AcercaDeScreen(),
  'Sala de ejemplo': (_) => const SalaEjemploScreen(),
  'Estadísticas': (_) => const EstadisticasScreen(),
  'Menú ☰': (_) =>
      const Align(alignment: Alignment.topRight, child: MenuHamburguesa()),
};

final Map<String, Future<void> Function(BuildContext)> _dialogos = {
  'Guía de bienvenida': mostrarGuiaDeBienvenida,
  'Qué querés hacer hoy': mostrarTarjetasDeInicio,
  'Compartir sala': (c) => mostrarCompartirSala(c, 'ABCD2345'),
};

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  // Contraste con cada paleta real de la app, en modo claro y oscuro.
  for (final paleta in AppPalette.todas) {
    for (final brillo in Brightness.values) {
      testWidgets('contraste: ${paleta.key} (${brillo.name})', (tester) async {
        final semantica = tester.ensureSemantics();
        await tester.pumpWidget(MaterialApp(
          theme: construirTema(paleta, brillo),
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
            return const AcercaDeScreen();
          }),
        ));
        await tester.pumpAndSettle();
        await expectLater(tester, meetsGuideline(textContrastGuideline));
        semantica.dispose();
      });
    }
  }

  for (final e in _dialogos.entries) {
    testWidgets('${e.key}: etiquetas, 48 px y contraste', (tester) async {
      final semantica = tester.ensureSemantics();
      await tester.pumpWidget(_app((context) => Scaffold(
          body: TextButton(
              onPressed: () => e.value(context), child: const Text('abrir')))));
      await tester.tap(find.text('abrir'));
      await tester.pumpAndSettle();
      await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
      await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
      await expectLater(tester, meetsGuideline(textContrastGuideline));
      semantica.dispose();
    });
  }

  for (final e in _pantallas.entries) {
    testWidgets('${e.key}: botones con etiqueta', (tester) async {
      final semantica = tester.ensureSemantics();
      await tester.pumpWidget(_app(e.value));
      await tester.pumpAndSettle();
      await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
      semantica.dispose();
    });

    testWidgets('${e.key}: áreas táctiles de 48 px', (tester) async {
      final semantica = tester.ensureSemantics();
      await tester.pumpWidget(_app(e.value));
      await tester.pumpAndSettle();
      await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
      semantica.dispose();
    });

    testWidgets('${e.key}: contraste de texto', (tester) async {
      final semantica = tester.ensureSemantics();
      await tester.pumpWidget(_app(e.value));
      await tester.pumpAndSettle();
      await expectLater(tester, meetsGuideline(textContrastGuideline));
      semantica.dispose();
    });
  }
}
