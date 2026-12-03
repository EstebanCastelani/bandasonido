// La Input List no se desborda en un celular chico (320 px) con la letra al
// doble en los 5 idiomas, y cumple las guías de accesibilidad.
import 'package:appsonido_frontend/escenario.dart';
import 'package:appsonido_frontend/l10n/app_localizations.dart';
import 'package:appsonido_frontend/main.dart'
    show L10n, construirTema, AppPalette;
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';

const _escenario = Escenario(
  nombre: 'Escenario de la sala',
  duenoUid: 'u1',
  version: 1,
  elementos: [
    ElementoEscenario(
        id: 'bt',
        tipo: TipoElemento.bateria,
        x: 500,
        y: 300,
        integrante: 'Beto'),
    ElementoEscenario(id: 'vz', tipo: TipoElemento.voz, x: 500, y: 700),
  ],
  entradas: [
    EntradaEscenario(
        id: 'a',
        canal: 1,
        fuente: 'Bombo con un nombre bastante largo para probar',
        elementoId: 'bt',
        integrante: 'Beto con un nombre largo',
        microfono: 'Beta 52 con cable largo',
        soporte: SoporteMicro.pieBajo),
    EntradaEscenario(
        id: 'b', canal: 1, fuente: 'Caja', elementoId: 'bt', microfono: ''),
    EntradaEscenario(
        id: 'c', canal: 3, fuente: 'Vieja', elementoId: 'borrado', di: true),
  ],
);

const _notas = {
  'a': 'Falta una pinza para el micrófono y revisar la fase con la caja'
};

Widget _app(Locale idioma, Widget hijo, {ThemeData? tema, double escala = 2}) =>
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

void _pantalla(WidgetTester tester, {double ancho = 320, double alto = 3000}) {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = Size(ancho, alto);
  addTearDown(tester.view.reset);
}

Widget _editor({required bool soloLectura}) => EscenarioEditor(
      escenario: _escenario,
      soloLectura: soloLectura,
      alGuardar: (_) async {},
      notas: _notas,
      alGuardarNota: (_, __) async {},
    );

void main() {
  for (final idioma in AppLocalizations.supportedLocales) {
    final id = idioma.languageCode;

    for (final soloLectura in [false, true]) {
      testWidgets(
          'Input List ${soloLectura ? "en consulta" : "del dueño"} con la ficha abierta ($id)',
          (tester) async {
        _pantalla(tester);
        await tester
            .pumpWidget(_app(idioma, _editor(soloLectura: soloLectura)));
        await tester.pumpAndSettle();
        await tester.tap(
            find.text(lookupAppLocalizations(idioma).escenarioVistaEntradas));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        await tester.tap(find.byType(ListTile).first);
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        await tester.pump(const Duration(seconds: 6));
      });
    }
  }

  group('accesibilidad de la Input List', () {
    for (final soloLectura in [false, true]) {
      testWidgets(
          'etiquetas, áreas táctiles y contraste ${soloLectura ? "en consulta" : "del dueño"}',
          (tester) async {
        final semantica = tester.ensureSemantics();
        _pantalla(tester, ancho: 420, alto: 2400);
        await tester.pumpWidget(_app(
            const Locale('es'), _editor(soloLectura: soloLectura),
            escala: 1));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Input List'));
        await tester.pumpAndSettle();
        await tester.tap(find.byType(ListTile).first);
        await tester.pumpAndSettle();
        await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
        await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
        await expectLater(tester, meetsGuideline(textContrastGuideline));
        semantica.dispose();
      });
    }

    for (final paleta in AppPalette.todas) {
      for (final brillo in Brightness.values) {
        testWidgets(
            'contraste de la Input List: ${paleta.key} (${brillo.name})',
            (tester) async {
          final semantica = tester.ensureSemantics();
          _pantalla(tester, ancho: 420, alto: 2400);
          await tester.pumpWidget(_app(
              const Locale('es'), _editor(soloLectura: false),
              tema: construirTema(paleta, brillo), escala: 1));
          await tester.pumpAndSettle();
          await tester.tap(find.text('Input List'));
          await tester.pumpAndSettle();
          await expectLater(tester, meetsGuideline(textContrastGuideline));
          semantica.dispose();
        });
      }
    }
  });
}
