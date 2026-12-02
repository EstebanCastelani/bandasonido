// Rider técnico (Etapa 6): el PDF refleja el escenario, aguanta escenarios
// grandes y caracteres raros, y la pantalla permite verlo y compartirlo.
import 'dart:typed_data';

import 'package:appsonido_frontend/escenario.dart';
import 'package:appsonido_frontend/l10n/app_localizations.dart';
import 'package:appsonido_frontend/main.dart' show L10n;
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:syncfusion_flutter_pdf/pdf.dart' as sf_pdf;

AppLocalizations _l(String idioma) => lookupAppLocalizations(Locale(idioma));

String _texto(Uint8List pdf) {
  final doc = sf_pdf.PdfDocument(inputBytes: pdf);
  try {
    return sf_pdf.PdfTextExtractor(doc).extractText();
  } finally {
    doc.dispose();
  }
}

int _paginas(Uint8List pdf) {
  final doc = sf_pdf.PdfDocument(inputBytes: pdf);
  try {
    return doc.pages.count;
  } finally {
    doc.dispose();
  }
}

const _chico = Escenario(
  nombre: 'Los Ejemplos',
  duenoUid: 'u1',
  version: 3,
  elementos: [
    ElementoEscenario(
        id: 'bt',
        tipo: TipoElemento.bateria,
        x: 500,
        y: 200,
        integrante: 'Beto',
        conexion: 'Multipar 1'),
    ElementoEscenario(
        id: 'vz',
        tipo: TipoElemento.voz,
        x: 100,
        y: 900,
        nombre: 'Voz principal',
        integrante: 'Ana'),
    ElementoEscenario(id: 'mo', tipo: TipoElemento.monitor, x: 950, y: 950),
  ],
  entradas: [
    EntradaEscenario(
        id: 'b',
        canal: 2,
        fuente: 'Caja',
        elementoId: 'bt',
        microfono: 'SM57',
        soporte: SoporteMicro.pieAlto),
    EntradaEscenario(
        id: 'a',
        canal: 1,
        fuente: 'Bombo',
        elementoId: 'bt',
        microfono: 'Beta 52',
        di: true,
        notas: 'Pedir pie bajo'),
  ],
  observaciones: 'Necesitamos 2 monitores',
);

void main() {
  group('texto y nombre de archivo', () {
    test('textoParaPdf deja Latin-1 y cambia lo demás', () {
      expect(textoParaPdf('Batería ñandú'), 'Batería ñandú');
      expect(textoParaPdf('Do♯ y Si♭'), 'Do# y Si b'.replaceAll(' b', 'b'));
      expect(textoParaPdf('a–b “x” …'), 'a-b "x" ...');
      expect(textoParaPdf('guitarra 🎸'), 'guitarra ?');
      expect(textoParaPdf('a\tb\u0001c\r\nd'), 'a bc\nd');
    });

    test('nombreArchivoRider arma un nombre seguro', () {
      expect(nombreArchivoRider('Los Ejemplos'), 'rider-los-ejemplos.pdf');
      expect(nombreArchivoRider('Batería: ¡Hoy!'), 'rider-bateria-hoy.pdf');
      expect(nombreArchivoRider('   '), 'rider-escenario.pdf');
      expect(nombreArchivoRider('日本'), 'rider-escenario.pdf');
      expect(nombreArchivoRider('a' * 100).length, lessThanOrEqualTo(50));
    });
  });

  group('lo que se guarda', () {
    test('el documento lleva elementos, entradas y observaciones', () {
      final d = EscenarioService.datosParaGuardar(_chico);
      expect((d['elementos'] as List).length, 3);
      expect((d['entradas'] as List).length, 2);
      expect(d['observaciones'], 'Necesitamos 2 monitores');
      final vuelta = Escenario.deDatos({...d, 'actualizadoEn': null});
      expect(vuelta!.entradas.map((e) => e.fuente), ['Caja', 'Bombo']);
      expect(vuelta.observaciones, 'Necesitamos 2 monitores');
    });

    test('sin observaciones no se guarda el campo', () {
      final d = EscenarioService.datosParaGuardar(
          _chico.conCambios(observaciones: ''));
      expect(d.containsKey('observaciones'), isFalse);
    });

    test('las observaciones se recortan al máximo', () {
      final e = _chico.conCambios(observaciones: 'a' * 900);
      expect(e.observaciones.length, kMaxObservaciones);
    });
  });

  group('el PDF', () {
    test('refleja el plano, los integrantes, la Input List y las notas',
        () async {
      final pdf = await generarRider(_chico, _l('es'), fecha: '2 dic 2026');
      expect(String.fromCharCodes(pdf.take(4)), '%PDF');
      final t = _texto(pdf);
      for (final s in [
        'Los Ejemplos',
        'Rider técnico',
        'Plano de escenario',
        'Integrantes e instrumentos',
        'Input List',
        'Voz principal',
        'Beto',
        'Multipar 1',
        'Beta 52 + DI',
        'SM57',
        'Pedir pie bajo',
        'Observaciones',
        'Necesitamos 2 monitores',
        'Público',
        'Página 1 de 1',
        '2 dic 2026',
      ]) {
        expect(t, contains(s), reason: 'falta "$s"');
      }
      // Ordenada por canal: el Bombo (1) sale antes que la Caja (2).
      expect(t.indexOf('Bombo'), lessThan(t.indexOf('Caja')));
    });

    test('no incluye el código de la sala ni datos de contacto', () async {
      final pdf = await generarRider(_chico, _l('es'), fecha: 'hoy');
      final t = _texto(pdf).toLowerCase();
      expect(t, isNot(contains('@')));
      expect(t, isNot(contains('sala ')));
    });

    for (final idioma in ['es', 'en', 'pt', 'fr', 'it']) {
      test('se arma en $idioma', () async {
        final pdf = await generarRider(_chico, _l(idioma), fecha: 'x');
        expect(_paginas(pdf), 1);
        expect(_texto(pdf), contains(_l(idioma).riderPlano));
      });
    }

    test('escenario vacío: dice que no hay datos y no falla', () async {
      const vacio = Escenario(nombre: '', duenoUid: 'u1', version: 1);
      final pdf = await generarRider(vacio, _l('es'), fecha: 'x');
      final t = _texto(pdf);
      expect(t, contains('Sin datos todavía.'));
      expect(t, contains('Escenario de la sala'.substring(0, 8)));
      expect(t, isNot(contains('Observaciones')));
    });

    test('caracteres raros no rompen la generación', () async {
      final raro = _chico.conCambios(
          nombre: 'Banda 🎸 日本 ♯', observaciones: 'Línea 1\nLínea 2 — “ok” …');
      final pdf = await generarRider(raro, _l('es'), fecha: 'x');
      final t = _texto(pdf);
      expect(t, contains('Línea 2'));
      expect(t, contains('Banda'));
    });

    test('un escenario grande ocupa varias páginas sin perder filas', () async {
      final elementos = [
        for (var i = 0; i < kMaxElementosEscenario; i++)
          ElementoEscenario(
              id: 'e$i',
              tipo: TipoElemento.values[i % TipoElemento.values.length],
              x: (i * 37) % 1001,
              y: (i * 91) % 1001,
              nombre: 'Elemento número $i con un nombre bastante largo',
              integrante: 'Integrante $i',
              conexion: 'Conexión $i',
              notas: 'Notas de $i ' * 5),
      ];
      final entradas = [
        for (var i = 0; i < kMaxEntradas; i++)
          EntradaEscenario(
              id: 'c$i',
              canal: i + 1,
              fuente: 'Fuente $i',
              elementoId: 'e${i % 40}',
              integrante: 'Integrante $i',
              microfono: 'Micrófono $i',
              notas: 'Nota larga del canal $i ' * 4),
      ];
      final grande = Escenario(
          nombre: 'Festival',
          duenoUid: 'u1',
          version: 1,
          elementos: elementos,
          entradas: entradas,
          observaciones: 'Obs. ' * 90);
      final pdf = await generarRider(grande, _l('es'), fecha: 'x');
      final paginas = _paginas(pdf);
      expect(paginas, greaterThan(2));
      final t = _texto(pdf);
      expect(t, contains('Fuente 63'));
      expect(t, contains('Integrante 39'));
      expect(t, contains('Página $paginas de $paginas'));
    });
  });

  group('la pantalla del Rider', () {
    Widget app(Widget hijo, {double escala = 1, String idioma = 'es'}) =>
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
                .copyWith(textScaler: TextScaler.linear(escala)),
            child: child!,
          ),
          home: Builder(builder: (context) {
            L10n.t = AppLocalizations.of(context);
            return Scaffold(body: hijo);
          }),
        );

    Future<void> abrir(WidgetTester tester) async {
      await tester.tap(find.text('Rider PDF'));
      await tester.pump();
      await tester.runAsync(() => Future.delayed(const Duration(seconds: 2)));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
    }

    testWidgets('el dueño ve el PDF, escribe observaciones y se guardan',
        (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(420, 900);
      addTearDown(tester.view.reset);
      final guardados = <Escenario>[];
      Uint8List? vista;
      await tester.pumpWidget(app(EscenarioEditor(
        escenario: _chico.conCambios(observaciones: ''),
        soloLectura: false,
        alGuardar: (e) async => guardados.add(e),
        vistaPreviaPdf: (pdf) {
          vista = pdf;
          return Center(child: Text('PDF de ${pdf.length} bytes'));
        },
      )));
      await tester.pumpAndSettle();
      await abrir(tester);
      expect(find.textContaining('PDF de '), findsOneWidget);
      expect(String.fromCharCodes(vista!.take(4)), '%PDF');

      await tester.enterText(
          find.widgetWithText(TextFormField, 'Observaciones del Rider'),
          'Llevamos nuestro propio bajo');
      await tester.pump(const Duration(milliseconds: 800));
      await tester.runAsync(() => Future.delayed(const Duration(seconds: 2)));
      await tester.pump();
      expect(_texto(vista!), contains('Llevamos nuestro propio bajo'));

      await tester.pump(kEsperaAutoguardado);
      await tester.pump();
      expect(guardados, isNotEmpty);
      expect(guardados.last.observaciones, 'Llevamos nuestro propio bajo');
      expect(guardados.last.version, _chico.version + 1);
    });

    testWidgets('quien consulta ve el PDF pero no puede cambiar nada',
        (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(420, 900);
      addTearDown(tester.view.reset);
      var guardo = false;
      await tester.pumpWidget(app(EscenarioEditor(
        escenario: _chico,
        soloLectura: true,
        alGuardar: (_) async => guardo = true,
        vistaPreviaPdf: (pdf) => const Center(child: Text('vista')),
      )));
      await tester.pumpAndSettle();
      await abrir(tester);
      expect(find.text('vista'), findsOneWidget);
      expect(find.byType(TextFormField), findsNothing);
      await tester.pump(kEsperaAutoguardado);
      expect(guardo, isFalse);
    });

    testWidgets('compartir entrega el PDF con un nombre de archivo',
        (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(420, 900);
      addTearDown(tester.view.reset);
      Uint8List? enviado;
      String? nombre;
      await tester.pumpWidget(app(EscenarioEditor(
        escenario: _chico,
        soloLectura: true,
        alGuardar: (_) async {},
        vistaPreviaPdf: (_) => const SizedBox(),
        compartirPdf: (pdf, n) async {
          enviado = pdf;
          nombre = n;
        },
      )));
      await tester.pumpAndSettle();
      await abrir(tester);
      await tester.tap(find.text('Compartir'));
      await tester.pump();
      expect(nombre, 'rider-los-ejemplos.pdf');
      expect(String.fromCharCodes(enviado!.take(4)), '%PDF');
    });

    testWidgets('si compartir falla avisa y no se rompe', (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(420, 900);
      addTearDown(tester.view.reset);
      await tester.pumpWidget(app(EscenarioEditor(
        escenario: _chico,
        soloLectura: true,
        alGuardar: (_) async {},
        vistaPreviaPdf: (_) => const SizedBox(),
        compartirPdf: (_, __) async => throw Exception('sin plataforma'),
      )));
      await tester.pumpAndSettle();
      await abrir(tester);
      await tester.tap(find.text('Compartir'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.text('No se pudo compartir el PDF.'), findsOneWidget);
    });

    for (final idioma in ['es', 'en', 'pt', 'fr', 'it']) {
      testWidgets('entra en 320 px con la letra al doble ($idioma)',
          (tester) async {
        tester.view.devicePixelRatio = 1;
        tester.view.physicalSize = const Size(320, 700);
        addTearDown(tester.view.reset);
        final l = _l(idioma);
        await tester.pumpWidget(app(
            EscenarioEditor(
              escenario: _chico,
              soloLectura: false,
              alGuardar: (_) async {},
              vistaPreviaPdf: (_) => const SizedBox(),
            ),
            escala: 2,
            idioma: idioma));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        await tester.tap(find.text(l.riderBoton));
        await tester.pump();
        expect(tester.takeException(), isNull);
        await tester.runAsync(() => Future.delayed(const Duration(seconds: 2)));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 400));
        expect(tester.takeException(), isNull);
      });
    }
  });
}
