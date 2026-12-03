// Cuando el escenario cambia desde otro dispositivo de quien es dueño.
import 'dart:async';

import 'package:appsonido_frontend/escenario.dart';
import 'package:appsonido_frontend/l10n/app_localizations.dart';
import 'package:appsonido_frontend/main.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';

Escenario _escenario(String nombre, int version) => Escenario(
      nombre: nombre,
      duenoUid: 'u1',
      version: version,
      elementos: const [],
    );

Widget _app(Escenario e, Future<void> Function(Escenario) alGuardar) =>
    MaterialApp(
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
            body: EscenarioEditor(
                escenario: e, soloLectura: false, alGuardar: alGuardar));
      }),
    );

String _escrito(WidgetTester t) =>
    t.widget<EditableText>(find.byType(EditableText).first).controller.text;

void main() {
  testWidgets('el nombre cambiado en otro dispositivo se ve en el campo',
      (tester) async {
    Future<void> guardar(Escenario e) async {}
    await tester.pumpWidget(_app(_escenario('Uno', 1), guardar));
    await tester.pumpWidget(_app(_escenario('Dos', 2), guardar));
    await tester.pumpAndSettle();
    expect(_escrito(tester), 'Dos');
  });

  testWidgets(
      'ante un conflicto no se ofrece además reintentar; al recargar '
      'se ve lo del otro dispositivo', (tester) async {
    final envio = Completer<void>();
    Future<void> guardar(Escenario e) => envio.future;
    await tester.pumpWidget(_app(_escenario('Uno', 1), guardar));
    await tester.enterText(find.byType(TextFormField).first, 'Mío');
    await tester.pump(const Duration(seconds: 2));
    envio.completeError(StateError('rechazado'));
    await tester.pump();
    await tester.pumpWidget(_app(_escenario('Del otro', 2), guardar));
    await tester.pumpAndSettle();
    expect(find.text('Recargar'), findsOneWidget);
    expect(find.text('Reintentar'), findsNothing);
    await tester.tap(find.text('Recargar'));
    await tester.pumpAndSettle();
    expect(_escrito(tester), 'Del otro');
    await tester.pump(const Duration(seconds: 5));
  });
}
