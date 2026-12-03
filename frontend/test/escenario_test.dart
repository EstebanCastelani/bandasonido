import 'dart:async';
import 'dart:math';

import 'package:appsonido_frontend/escenario.dart';
import 'package:appsonido_frontend/l10n/app_localizations.dart';
import 'package:appsonido_frontend/l10n/app_localizations_es.dart';
import 'package:appsonido_frontend/main.dart' show L10n;
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';

ElementoEscenario _el(String id,
        {TipoElemento tipo = TipoElemento.voz,
        int x = 500,
        int y = 500,
        int? canal}) =>
    ElementoEscenario(id: id, tipo: tipo, x: x, y: y, canal: canal);

Escenario _esc({int version = 1, List<ElementoEscenario>? elementos}) =>
    Escenario(
      nombre: 'Escenario',
      duenoUid: 'u1',
      version: version,
      elementos: elementos ?? const [],
    );

void main() {
  group('modelo: lectura defensiva', () {
    test('el tipo que no se reconoce es "otro"', () {
      expect(TipoElemento.deClave('guitarra'), TipoElemento.guitarra);
      expect(TipoElemento.deClave('arpa'), TipoElemento.otro);
      expect(TipoElemento.deClave(null), TipoElemento.otro);
    });

    test('limitarPos deja las posiciones entre 0 y 1000', () {
      expect(limitarPos(-50), 0);
      expect(limitarPos(1500), 1000);
      expect(limitarPos(499.6), 500);
      expect(limitarPos(double.nan), 500);
    });

    test('un elemento válido se lee y se vuelve a escribir igual', () {
      final e = ElementoEscenario.deMapa({
        'id': 'abc123de',
        'tipo': 'bajo',
        'x': 200,
        'y': 800,
        'nombre': 'Bajo de Ana',
        'integrante': 'Ana',
        'canal': 3,
        'conexion': 'DI',
        'notas': 'cuerda floja',
      })!;
      expect(e.tipo, TipoElemento.bajo);
      expect(e.canal, 3);
      final otra = ElementoEscenario.deMapa(e.aMapa())!;
      expect(otra.aMapa(), e.aMapa());
    });

    test('se descartan los elementos sin id o sin posición', () {
      expect(ElementoEscenario.deMapa({'x': 1, 'y': 1}), isNull);
      expect(ElementoEscenario.deMapa({'id': '', 'x': 1, 'y': 1}), isNull);
      expect(ElementoEscenario.deMapa({'id': 'a', 'x': 'uno', 'y': 1}), isNull);
      expect(ElementoEscenario.deMapa({'id': 'a', 'x': 1}), isNull);
      expect(ElementoEscenario.deMapa('no es un mapa'), isNull);
      expect(
          ElementoEscenario.deMapa({'id': 'a' * 30, 'x': 1, 'y': 1}), isNull);
    });

    test(
        'se recortan los textos, el canal inválido queda vacío y la posición se limita',
        () {
      final e = ElementoEscenario.deMapa({
        'id': 'a',
        'x': 5000,
        'y': -3,
        'nombre': 'n' * 100,
        'integrante': 'i' * 100,
        'conexion': 'c' * 100,
        'notas': 'z' * 500,
        'canal': 150,
      })!;
      expect(e.x, 1000);
      expect(e.y, 0);
      expect(e.nombre.length, kMaxNombreElemento);
      expect(e.integrante.length, kMaxIntegrante);
      expect(e.conexion.length, kMaxConexion);
      expect(e.notas.length, kMaxNotasElemento);
      expect(e.canal, isNull);
      expect(
          ElementoEscenario.deMapa({'id': 'a', 'x': 1, 'y': 1, 'canal': 0})!
              .canal,
          isNull);
    });

    test('un documento que no es un escenario da null', () {
      expect(Escenario.deDatos(null), isNull);
      expect(Escenario.deDatos({'version': 1}), isNull);
      expect(Escenario.deDatos({'duenoUid': 'u1'}), isNull);
      expect(Escenario.deDatos({'duenoUid': 'u1', 'version': 'uno'}), isNull);
    });

    test('se descartan los elementos inválidos y los repetidos', () {
      final e = Escenario.deDatos({
        'duenoUid': 'u1',
        'version': 2,
        'nombre': 'Sala',
        'elementos': [
          {'id': 'a', 'x': 1, 'y': 1},
          {'id': 'a', 'x': 9, 'y': 9},
          {'x': 1, 'y': 1},
          {'id': 'b', 'x': 2, 'y': 2},
          7,
        ],
      })!;
      expect([for (final x in e.elementos) x.id], ['a', 'b']);
      expect(e.elementos.first.x, 1);
    });

    test('respeta el tope de 40 elementos y recorta el nombre', () {
      final e = Escenario.deDatos({
        'duenoUid': 'u1',
        'version': 1,
        'nombre': 'n' * 200,
        'elementos': [
          for (var i = 0; i < 60; i++) {'id': 'e$i', 'x': i, 'y': i},
        ],
      })!;
      expect(e.elementos.length, kMaxElementosEscenario);
      expect(e.nombre.length, kMaxNombreEscenario);
    });

    test('una lista que falta o no es lista da cero elementos', () {
      expect(Escenario.deDatos({'duenoUid': 'u', 'version': 1})!.elementos,
          isEmpty);
      expect(
          Escenario.deDatos({'duenoUid': 'u', 'version': 1, 'elementos': 'x'})!
              .elementos,
          isEmpty);
    });
  });

  group('modelo: operaciones', () {
    test('solo es dueña una cuenta registrada con el mismo uid', () {
      final e = _esc();
      expect(esDuenoDelEscenario(e, 'u1', registrada: true), isTrue);
      expect(esDuenoDelEscenario(e, 'u1', registrada: false), isFalse);
      expect(esDuenoDelEscenario(e, 'otro', registrada: true), isFalse);
      expect(esDuenoDelEscenario(e, null, registrada: true), isFalse);
    });

    test('el resumen cuenta los que no tienen canal, sin contar monitores', () {
      final r = resumenDe([
        _el('a', canal: 1),
        _el('b'),
        _el('c', tipo: TipoElemento.monitor),
        _el('d', tipo: TipoElemento.guitarra),
      ]);
      expect(r.total, 4);
      expect(r.sinCanal, 2);
    });

    test('los identificadores nuevos tienen 8 caracteres y no se repiten', () {
      final azar = Random(7);
      final usados = <String>{};
      for (var i = 0; i < 200; i++) {
        final id = idNuevoDeElemento(usados, azar);
        expect(id.length, 8);
        expect(usados.add(id), isTrue);
      }
    });

    test('un identificador ya usado se evita', () {
      final primero = idNuevoDeElemento({}, Random(1));
      final segundo = idNuevoDeElemento({primero}, Random(1));
      expect(segundo, isNot(primero));
    });

    test('los elementos nuevos quedan dentro del plano y no apilados', () {
      final lista = <ElementoEscenario>[];
      final posiciones = <String>{};
      for (var i = 0; i < kMaxElementosEscenario; i++) {
        final e = elementoNuevo(TipoElemento.voz, lista, Random(i));
        expect(e.x, inInclusiveRange(0, kPosMax));
        expect(e.y, inInclusiveRange(0, kPosMax));
        lista.add(e);
        posiciones.add('${e.x},${e.y}');
      }
      expect(posiciones.length, greaterThanOrEqualTo(15));
    });

    test('los primeros doce no se pisan y los monitores van adelante', () {
      final lista = <ElementoEscenario>[];
      for (var i = 0; i < 12; i++) {
        final e = elementoNuevo(TipoElemento.voz, lista, Random(i));
        for (final o in lista) {
          expect((e.x - o.x).abs() >= 270 || (e.y - o.y).abs() >= 390, isTrue,
              reason: 'el ${i + 1}º pisa a otro');
        }
        lista.add(e);
      }
      expect(elementoNuevo(TipoElemento.monitor, const [], Random(1)).y, 920);
      // Con uno movido a mano, el siguiente no cae encima.
      final movido = [_el('a', x: 333, y: 500)];
      expect(elementoNuevo(TipoElemento.voz, movido, Random(1)).x, 667);
    });

    test(
        'mover cambia la posición según el tamaño del plano y no sale del plano',
        () {
      final e = _el('a', x: 500, y: 500);
      final movido = movidoEnPlano(e, 100, 50, 1000, 500);
      expect(movido.x, 600);
      expect(movido.y, 600);
      final afuera = movidoEnPlano(e, 99999, -99999, 1000, 500);
      expect(afuera.x, 1000);
      expect(afuera.y, 0);
      expect(identical(movidoEnPlano(e, 5, 5, 0, 0), e), isTrue);
    });

    test('copiar recorta textos, limita posiciones y puede vaciar el canal',
        () {
      final e =
          _el('a', canal: 4).copiar(nombre: 'n' * 90, x: 2000, canal: null);
      expect(e.nombre.length, kMaxNombreElemento);
      expect(e.x, 1000);
      expect(e.canal, isNull);
      expect(_el('a', canal: 4).copiar(nombre: 'x').canal, 4);
      expect(_el('a', canal: 4).copiar(canal: 120).canal, isNull);
    });
  });

  group('editor', () {
    Widget app(Widget hijo) => MaterialApp(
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
            return Scaffold(body: hijo);
          }),
        );

    final l = AppLocalizationsEs();

    void celular(WidgetTester tester) {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(420, 1300);
      addTearDown(tester.view.reset);
    }

    testWidgets(
        'el dueño agrega un elemento y se autoguarda con la versión siguiente',
        (tester) async {
      celular(tester);
      final guardados = <Escenario>[];
      await tester.pumpWidget(app(EscenarioEditor(
        escenario: _esc(version: 4),
        soloLectura: false,
        alGuardar: (n) async => guardados.add(n),
      )));
      expect(find.text(l.escenarioPlanoVacio), findsOneWidget);

      await tester.tap(find.text('+ ${l.escenarioTipoVoz}'));
      await tester.pump();
      expect(guardados, isEmpty, reason: 'espera antes de guardar');
      await tester.pump(const Duration(milliseconds: 1600));
      await tester.pump();

      expect(guardados.length, 1);
      expect(guardados.single.version, 5);
      expect(guardados.single.elementos.length, 1);
      expect(guardados.single.elementos.single.tipo, TipoElemento.voz);
      expect(find.text(l.escenarioGuardado), findsOneWidget);
    });

    testWidgets('varios cambios seguidos se guardan juntos una sola vez',
        (tester) async {
      celular(tester);
      final guardados = <Escenario>[];
      await tester.pumpWidget(app(EscenarioEditor(
        escenario: _esc(),
        soloLectura: false,
        alGuardar: (n) async => guardados.add(n),
      )));
      for (final t in [
        TipoElemento.voz,
        TipoElemento.bajo,
        TipoElemento.bateria
      ]) {
        await tester.tap(find.text('+ ${t.nombre(l)}'));
        await tester.pump(const Duration(milliseconds: 300));
      }
      await tester.pump(const Duration(milliseconds: 1600));
      await tester.pump();
      expect(guardados.length, 1);
      expect(guardados.single.elementos.length, 3);
    });

    testWidgets('arrastrar un elemento cambia su posición', (tester) async {
      celular(tester);
      final guardados = <Escenario>[];
      await tester.pumpWidget(app(EscenarioEditor(
        escenario: _esc(
            elementos: [_el('a', tipo: TipoElemento.bajo, x: 500, y: 500)]),
        soloLectura: false,
        alGuardar: (n) async => guardados.add(n),
      )));
      final dedo = await tester
          .startGesture(tester.getCenter(find.text(l.escenarioTipoBajo).first));
      for (var i = 0; i < 6; i++) {
        await dedo.moveBy(const Offset(15, 0));
        await tester.pump(const Duration(milliseconds: 16));
      }
      await dedo.up();
      await tester.pump(const Duration(milliseconds: 1600));
      await tester.pump();
      expect(guardados.length, 1);
      expect(guardados.single.elementos.single.x, greaterThan(500));
      expect(guardados.single.elementos.single.y, closeTo(500, 1));
    });

    testWidgets('editar la ficha de un elemento lo guarda', (tester) async {
      celular(tester);
      final guardados = <Escenario>[];
      await tester.pumpWidget(app(EscenarioEditor(
        escenario: _esc(elementos: [_el('a', tipo: TipoElemento.guitarra)]),
        soloLectura: false,
        alGuardar: (n) async => guardados.add(n),
      )));
      await tester.tap(find.text(l.escenarioTipoGuitarra).first);
      await tester.pump();
      await tester.enterText(
          find.widgetWithText(TextFormField, l.escenarioElementoIntegrante),
          'Beto');
      await tester.enterText(
          find.widgetWithText(TextFormField, l.escenarioElementoCanal), '7');
      await tester.pump(const Duration(milliseconds: 1600));
      await tester.pump();
      final e = guardados.single.elementos.single;
      expect(e.integrante, 'Beto');
      expect(e.canal, 7);
    });

    testWidgets('eliminar un elemento lo saca del plano y se guarda',
        (tester) async {
      celular(tester);
      final guardados = <Escenario>[];
      await tester.pumpWidget(app(EscenarioEditor(
        escenario:
            _esc(elementos: [_el('a'), _el('b', tipo: TipoElemento.bajo)]),
        soloLectura: false,
        alGuardar: (n) async => guardados.add(n),
      )));
      await tester.tap(find.text(l.escenarioTipoBajo).first);
      await tester.pump();
      await tester.ensureVisible(find.text(l.escenarioElementoEliminar));
      await tester.pumpAndSettle();
      await tester.tap(find.text(l.escenarioElementoEliminar));
      await tester.pump(const Duration(milliseconds: 1600));
      await tester.pump();
      expect([for (final e in guardados.single.elementos) e.id], ['a']);
    });

    testWidgets('con 40 elementos no deja agregar más y avisa', (tester) async {
      celular(tester);
      var llamadas = 0;
      await tester.pumpWidget(app(EscenarioEditor(
        escenario: _esc(
            elementos: [for (var i = 0; i < 40; i++) _el('e$i', x: i * 20)]),
        soloLectura: false,
        alGuardar: (n) async => llamadas++,
      )));
      await tester.tap(find.text('+ ${l.escenarioTipoVoz}'));
      await tester.pump();
      expect(
          find.text(l.escenarioMaximo(kMaxElementosEscenario)), findsOneWidget);
      await tester.pump(const Duration(milliseconds: 1600));
      expect(llamadas, 0);
    });

    testWidgets('en consulta no hay barra de elementos ni ficha editable',
        (tester) async {
      celular(tester);
      await tester.pumpWidget(app(EscenarioEditor(
        escenario: _esc(elementos: [
          const ElementoEscenario(
              id: 'a',
              tipo: TipoElemento.voz,
              x: 500,
              y: 500,
              integrante: 'Valeria',
              canal: 1)
        ]),
        soloLectura: true,
        alGuardar: (n) async => fail('no debe guardar'),
      )));
      expect(find.text(l.escenarioSoloDueno), findsOneWidget);
      expect(find.text('+ ${l.escenarioTipoVoz}'), findsNothing);
      await tester.tap(
          find.text('${l.escenarioTipoVoz} · ${l.escenarioCanalCorto(1)}'));
      await tester.pump();
      expect(find.text('Valeria'), findsOneWidget);
      expect(find.byType(TextFormField), findsNothing);
      await tester.pump(const Duration(seconds: 3));
    });

    testWidgets('si otro dispositivo guardó antes se avisa y se puede recargar',
        (tester) async {
      celular(tester);
      Widget editor(Escenario e) => app(EscenarioEditor(
            escenario: e,
            soloLectura: false,
            alGuardar: (n) async {},
          ));
      await tester.pumpWidget(editor(_esc(version: 1)));
      await tester.tap(find.text('+ ${l.escenarioTipoVoz}'));
      await tester.pump();
      // Llega una versión más nueva mientras hay cambios sin guardar.
      await tester.pumpWidget(editor(
          _esc(version: 2, elementos: [_el('z', tipo: TipoElemento.bateria)])));
      expect(find.text(l.escenarioConflicto), findsOneWidget);
      await tester.tap(find.text(l.escenarioRecargar));
      await tester.pump();
      expect(find.text(l.escenarioConflicto), findsNothing);
      expect(find.text(l.escenarioTipoBateria), findsWidgets);
      await tester.pump(const Duration(seconds: 3));
    });

    testWidgets('sin cambios propios, una versión nueva se adopta sola',
        (tester) async {
      celular(tester);
      Widget editor(Escenario e) => app(EscenarioEditor(
            escenario: e,
            soloLectura: false,
            alGuardar: (n) async {},
          ));
      await tester.pumpWidget(editor(_esc(version: 1)));
      await tester.pumpWidget(editor(
          _esc(version: 2, elementos: [_el('z', tipo: TipoElemento.bateria)])));
      expect(find.text(l.escenarioConflicto), findsNothing);
      expect(find.text(l.escenarioTipoBateria), findsWidgets);
    });

    testWidgets('si no se puede guardar se avisa y se puede reintentar',
        (tester) async {
      celular(tester);
      var intentos = 0;
      await tester.pumpWidget(app(EscenarioEditor(
        escenario: _esc(),
        soloLectura: false,
        alGuardar: (n) async {
          intentos++;
          if (intentos == 1) throw StateError('falla');
        },
      )));
      await tester.tap(find.text('+ ${l.escenarioTipoVoz}'));
      await tester.pump(const Duration(milliseconds: 1600));
      await tester.pump();
      expect(find.text(l.escenarioErrorGuardar), findsWidgets);
      await tester.tap(find.text(l.reintentar));
      await tester.pump(const Duration(milliseconds: 1600));
      await tester.pump();
      expect(intentos, 2);
      expect(find.text(l.escenarioGuardado), findsOneWidget);
    });

    testWidgets('sin conexión se muestra que se guarda al volver',
        (tester) async {
      celular(tester);
      final pendiente = Completer<void>();
      await tester.pumpWidget(app(EscenarioEditor(
        escenario: _esc(),
        soloLectura: false,
        alGuardar: (n) => pendiente.future,
      )));
      await tester.tap(find.text('+ ${l.escenarioTipoVoz}'));
      await tester.pump(const Duration(milliseconds: 1600));
      expect(find.text(l.escenarioGuardando), findsWidgets);
      await tester.pump(const Duration(seconds: 3));
      expect(find.text(l.escenarioSinConexion), findsWidgets);
      pendiente.complete();
      await tester.pump();
      await tester.pump();
      expect(find.text(l.escenarioGuardado), findsOneWidget);
    });

    testWidgets('al salir de la pantalla se guarda lo pendiente',
        (tester) async {
      celular(tester);
      final guardados = <Escenario>[];
      await tester.pumpWidget(app(EscenarioEditor(
        escenario: _esc(version: 2),
        soloLectura: false,
        alGuardar: (n) async => guardados.add(n),
      )));
      await tester.tap(find.text('+ ${l.escenarioTipoBajo}'));
      await tester.pump(const Duration(milliseconds: 300));
      expect(guardados, isEmpty);
      await tester.pumpWidget(app(const SizedBox()));
      expect(guardados.length, 1);
      expect(guardados.single.version, 3);
    });

    testWidgets('en pantalla ancha la ficha queda al costado', (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(1200, 800);
      addTearDown(tester.view.reset);
      await tester.pumpWidget(app(EscenarioEditor(
        escenario: _esc(elementos: [_el('a', tipo: TipoElemento.teclado)]),
        soloLectura: false,
        alGuardar: (n) async {},
      )));
      expect(find.text(l.escenarioTocaUnElemento), findsOneWidget);
      await tester.tap(find.text(l.escenarioTipoTeclado).first);
      await tester.pump();
      expect(find.text(l.escenarioTocaUnElemento), findsNothing);
      expect(find.text(l.escenarioElementoNotas), findsOneWidget);
    });
  });
}
