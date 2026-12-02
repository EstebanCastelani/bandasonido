// La lista, la ficha y el estado "sin conexión" del escenario no se desbordan en
// un celular chico (320 px) con la letra al doble, en los 5 idiomas.
import 'dart:async';

import 'package:appsonido_frontend/escenario.dart';
import 'package:appsonido_frontend/l10n/app_localizations.dart';
import 'package:appsonido_frontend/main.dart' show L10n;
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';

const _escenario = Escenario(
  nombre: 'Escenario de la sala con un nombre bastante largo para probar',
  duenoUid: 'u1',
  version: 1,
  elementos: [
    ElementoEscenario(
        id: 'a',
        tipo: TipoElemento.voz,
        x: 500,
        y: 700,
        integrante: 'Valeria con un nombre muy largo',
        canal: 1,
        conexion: 'SM58 con cable largo',
        notas: 'Pide mucho retorno y un poco de reverb en la voz principal'),
    ElementoEscenario(id: 'b', tipo: TipoElemento.guitarra, x: 150, y: 450),
    ElementoEscenario(
        id: 'c',
        tipo: TipoElemento.monitor,
        x: 850,
        y: 450,
        nombre: 'Monitor 1'),
  ],
);

Widget _app(Locale idioma, Widget hijo) => MaterialApp(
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
        return Scaffold(body: hijo);
      }),
    );

void main() {
  for (final idioma in AppLocalizations.supportedLocales) {
    final id = idioma.languageCode;

    testWidgets('consulta en lista con ficha abierta ($id)', (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(320, 2400);
      addTearDown(tester.view.reset);
      await tester.pumpWidget(_app(
          idioma,
          EscenarioEditor(
              escenario: _escenario,
              soloLectura: true,
              alGuardar: (_) async {})));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      await tester.tap(find.byIcon(Icons.list));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      await tester.tap(find.byType(ListTile).first);
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    });

    testWidgets('editor con ficha abierta y sin conexión ($id)',
        (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(320, 2400);
      addTearDown(tester.view.reset);
      final pendiente = Completer<void>();
      await tester.pumpWidget(_app(
          idioma,
          EscenarioEditor(
              escenario: _escenario,
              soloLectura: false,
              alGuardar: (_) => pendiente.future)));
      await tester.pumpAndSettle();
      await tester.tap(find.byIcon(Icons.mic).first);
      await tester.pump();
      expect(tester.takeException(), isNull);
      await tester.enterText(find.byType(TextFormField).at(1), 'Valeria');
      await tester.pump(const Duration(milliseconds: 1600));
      await tester.pump(const Duration(seconds: 3));
      expect(tester.takeException(), isNull);
      pendiente.complete();
      await tester.pump();
      await tester.pump();
    });
  }
}
