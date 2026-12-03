// Etapa 4 del módulo Escenario: vista de consulta, lista, resumen y uso entre
// varias personas (con un almacén simulado que imita las reglas de Firestore).
import 'dart:async';

import 'package:appsonido_frontend/escenario.dart';
import 'package:appsonido_frontend/l10n/app_localizations.dart';
import 'package:appsonido_frontend/l10n/app_localizations_es.dart';
import 'package:appsonido_frontend/main.dart' show L10n;
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';

ElementoEscenario _el(String id,
        {TipoElemento tipo = TipoElemento.voz,
        int x = 500,
        int y = 500,
        int? canal,
        String integrante = ''}) =>
    ElementoEscenario(
        id: id, tipo: tipo, x: x, y: y, canal: canal, integrante: integrante);

Escenario _esc({
  int version = 1,
  List<ElementoEscenario>? elementos,
  DateTime? fecha,
}) =>
    Escenario(
      nombre: 'Escenario',
      duenoUid: 'u1',
      version: version,
      elementos: elementos ?? const [],
      actualizadoEn: fecha,
    );

/// Imita lo que hacen las reglas: solo acepta la versión siguiente.
class _Almacen {
  Escenario actual;
  final _cambios = StreamController<Escenario>.broadcast();
  int escrituras = 0;
  _Almacen(this.actual);

  Stream<Escenario> get stream => _cambios.stream;

  Future<void> guardar(Escenario nuevo) async {
    if (nuevo.version != actual.version + 1) {
      throw FirebaseException(
          plugin: 'cloud_firestore', code: 'permission-denied');
    }
    escrituras++;
    actual = nuevo;
    _cambios.add(nuevo);
  }

  Future<int?> versionRemota() async => actual.version;
  void cerrar() => _cambios.close();
}

/// Una persona mirando el escenario: se actualiza sola con lo que llega.
class _Persona extends StatelessWidget {
  final _Almacen almacen;
  final bool soloLectura;
  const _Persona({required this.almacen, required this.soloLectura});

  @override
  Widget build(BuildContext context) => StreamBuilder<Escenario>(
        stream: almacen.stream,
        initialData: almacen.actual,
        builder: (context, snap) => EscenarioEditor(
          escenario: snap.data!,
          soloLectura: soloLectura,
          alGuardar: soloLectura
              ? (_) async => fail('quien consulta no escribe')
              : almacen.guardar,
          versionRemota: almacen.versionRemota,
        ),
      );
}

void main() {
  final l = AppLocalizationsEs();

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

  void celular(WidgetTester tester) {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(420, 1000);
    addTearDown(tester.view.reset);
  }

  group('modelo', () {
    test('la fecha de actualización se lee del documento', () {
      final f = DateTime(2026, 12, 2, 14, 30);
      final e = Escenario.deDatos({
        'duenoUid': 'u1',
        'version': 3,
        'actualizadoEn': Timestamp.fromDate(f),
      })!;
      expect(e.actualizadoEn, f);
      expect(Escenario.deDatos({'duenoUid': 'u1', 'version': 3})!.actualizadoEn,
          isNull);
      expect(
          Escenario.deDatos(
                  {'duenoUid': 'u1', 'version': 3, 'actualizadoEn': 'ayer'})!
              .actualizadoEn,
          isNull);
    });

    test('los monitores nunca faltan canal; los demás sí si está vacío', () {
      expect(faltaCanal(_el('a', tipo: TipoElemento.monitor)), isFalse);
      expect(faltaCanal(_el('a')), isTrue);
      expect(faltaCanal(_el('a', canal: 4)), isFalse);
    });

    test(
        'la lista va por canal, luego sin canal por nombre y monitores al final',
        () {
      final orden = ordenadosParaLista([
        _el('m', tipo: TipoElemento.monitor),
        _el('t', tipo: TipoElemento.teclado),
        _el('b', tipo: TipoElemento.bajo, canal: 3),
        _el('g', tipo: TipoElemento.guitarra),
        _el('v', canal: 1),
      ], l);
      expect([for (final e in orden) e.id], ['v', 'b', 'g', 't', 'm']);
    });

    test('con el mismo canal ordena por nombre y no modifica la lista original',
        () {
      final original = [
        _el('bateria', tipo: TipoElemento.bateria, canal: 2),
        _el('bajo', tipo: TipoElemento.bajo, canal: 2),
      ];
      final orden = ordenadosParaLista(original, l);
      // "Bajo" va antes que "Batería" y la lista de entrada queda como estaba.
      expect([for (final e in orden) e.id], ['bajo', 'bateria']);
      expect([for (final e in original) e.id], ['bateria', 'bajo']);
    });
  });

  group('consulta', () {
    testWidgets('muestra el resumen y marca lo que no tiene canal',
        (tester) async {
      celular(tester);
      await tester.pumpWidget(app(EscenarioEditor(
        escenario: _esc(elementos: [
          _el('a', canal: 1),
          _el('b', tipo: TipoElemento.bajo),
          _el('c', tipo: TipoElemento.guitarra),
          _el('d', tipo: TipoElemento.monitor),
        ]),
        soloLectura: true,
        alGuardar: (_) async => fail('no escribe'),
      )));
      expect(find.text(l.escenarioNElementos(4)), findsOneWidget);
      expect(find.text(l.escenarioNSinCanal(2)), findsOneWidget);
      // Una marca por cada elemento incompleto en el plano, más la del resumen.
      expect(find.byIcon(Icons.warning_amber_rounded), findsNWidgets(3));
    });

    testWidgets('con todo completo lo dice, y un solo elemento va en singular',
        (tester) async {
      celular(tester);
      await tester.pumpWidget(app(EscenarioEditor(
        escenario: _esc(elementos: [_el('a', canal: 1)]),
        soloLectura: true,
        alGuardar: (_) async {},
      )));
      expect(find.text(l.escenarioNElementos(1)), findsOneWidget);
      expect(find.text('1 elemento'), findsOneWidget);
      expect(find.text(l.escenarioTodosConCanal), findsOneWidget);
      expect(find.byIcon(Icons.warning_amber_rounded), findsNothing);
    });

    testWidgets('el dueño ve el resumen pero no las marcas sobre el plano',
        (tester) async {
      celular(tester);
      await tester.pumpWidget(app(EscenarioEditor(
        escenario:
            _esc(elementos: [_el('a'), _el('b', tipo: TipoElemento.bajo)]),
        soloLectura: false,
        alGuardar: (_) async {},
      )));
      expect(find.text(l.escenarioNSinCanal(2)), findsOneWidget);
      expect(find.byIcon(Icons.warning_amber_rounded), findsOneWidget);
    });

    testWidgets('sin elementos la consulta lo explica', (tester) async {
      celular(tester);
      await tester.pumpWidget(app(EscenarioEditor(
        escenario: _esc(),
        soloLectura: true,
        alGuardar: (_) async {},
      )));
      expect(find.text(l.escenarioSinElementos), findsOneWidget);
      expect(find.text(l.escenarioPlanoVacio), findsNothing);
    });

    testWidgets(
        'en consulta se ve cuándo se actualizó; el dueño no lo necesita',
        (tester) async {
      celular(tester);
      final fecha = DateTime(2026, 12, 2, 14, 30);
      await tester.pumpWidget(app(EscenarioEditor(
        escenario: _esc(fecha: fecha),
        soloLectura: true,
        alGuardar: (_) async {},
      )));
      expect(find.textContaining('Actualizado:'), findsOneWidget);
      await tester.pumpWidget(app(EscenarioEditor(
        escenario: _esc(fecha: fecha),
        soloLectura: false,
        alGuardar: (_) async {},
      )));
      expect(find.textContaining('Actualizado:'), findsNothing);
    });

    testWidgets(
        '"Ver como lista" muestra los elementos ordenados y se vuelve al plano',
        (tester) async {
      celular(tester);
      await tester.pumpWidget(app(EscenarioEditor(
        escenario: _esc(elementos: [
          _el('a', tipo: TipoElemento.bajo, canal: 3, integrante: 'Ana'),
          _el('b', canal: 1),
          _el('c', tipo: TipoElemento.guitarra),
        ]),
        soloLectura: true,
        alGuardar: (_) async {},
      )));
      expect(find.byType(ListTile), findsNothing);
      await tester.tap(find.text(l.escenarioVerLista));
      await tester.pump();
      final titulos = tester
          .widgetList<ListTile>(find.byType(ListTile))
          .map((t) => (t.title as Text).data)
          .toList();
      expect(titulos, ['Voz', 'Bajo', 'Guitarra']);
      expect(find.text(l.escenarioCanalN(3)), findsOneWidget);
      expect(find.text(l.escenarioSinCanal), findsOneWidget);
      expect(find.text('Ana'), findsOneWidget);
      await tester.tap(find.text(l.escenarioVerPlano));
      await tester.pump();
      expect(find.byType(ListTile), findsNothing);
    });

    testWidgets('tocar un elemento de la lista muestra su ficha',
        (tester) async {
      celular(tester);
      await tester.pumpWidget(app(EscenarioEditor(
        escenario: _esc(elementos: [
          const ElementoEscenario(
              id: 'a',
              tipo: TipoElemento.bajo,
              x: 1,
              y: 1,
              canal: 3,
              conexion: 'DI',
              notas: 'cuerda floja'),
        ]),
        soloLectura: true,
        alGuardar: (_) async {},
      )));
      await tester.tap(find.text(l.escenarioVerLista));
      await tester.pump();
      await tester.tap(find.byType(ListTile));
      await tester.pump();
      expect(find.text('cuerda floja'), findsOneWidget);
    });
  });

  group('dos personas', () {
    Widget dos(_Almacen almacen,
            {bool aSoloLectura = true, bool bSoloLectura = false}) =>
        app(Row(children: [
          Expanded(
              child: KeyedSubtree(
                  key: const ValueKey('A'),
                  child:
                      _Persona(almacen: almacen, soloLectura: aSoloLectura))),
          Expanded(
              child: KeyedSubtree(
                  key: const ValueKey('B'),
                  child:
                      _Persona(almacen: almacen, soloLectura: bSoloLectura))),
        ]));

    Finder en(String quien, Finder f) =>
        find.descendant(of: find.byKey(ValueKey(quien)), matching: f);

    void ancho(WidgetTester tester) {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(1000, 1000);
      addTearDown(tester.view.reset);
    }

    testWidgets('lo que guarda el dueño lo ve en vivo quien consulta',
        (tester) async {
      ancho(tester);
      final almacen = _Almacen(_esc());
      addTearDown(almacen.cerrar);
      await tester.pumpWidget(dos(almacen));
      expect(en('A', find.text(l.escenarioNElementos(0))), findsOneWidget);

      await tester.tap(en('B', find.text('+ ${l.escenarioTipoBajo}')));
      await tester.pump(const Duration(milliseconds: 1600));
      await tester.pump();
      await tester.pump();

      expect(almacen.escrituras, 1);
      expect(almacen.actual.version, 2);
      expect(en('A', find.text(l.escenarioNElementos(1))), findsOneWidget);
      expect(en('A', find.text(l.escenarioTipoBajo)), findsWidgets);
      // Quien consulta no tiene la barra de elementos.
      expect(en('A', find.text('+ ${l.escenarioTipoBajo}')), findsNothing);
    });

    testWidgets(
        'si dos dispositivos del dueño editan a la vez, el segundo recibe el aviso y recarga',
        (tester) async {
      ancho(tester);
      final almacen = _Almacen(_esc(version: 1));
      addTearDown(almacen.cerrar);
      await tester.pumpWidget(dos(almacen, aSoloLectura: false));

      // Los dos agregan algo distinto antes de que pase el autoguardado.
      await tester.tap(en('A', find.text('+ ${l.escenarioTipoVoz}')));
      await tester.pump(const Duration(milliseconds: 100));
      await tester.tap(en('B', find.text('+ ${l.escenarioTipoBajo}')));
      await tester.pump(const Duration(milliseconds: 1600));
      await tester.pump();
      await tester.pump();

      // Uno de los dos guardó primero; el otro se enteró de que cambió.
      expect(almacen.actual.version, 2);
      expect(find.text(l.escenarioConflicto), findsOneWidget);

      await tester.tap(find.text(l.escenarioRecargar));
      await tester.pump();
      expect(find.text(l.escenarioConflicto), findsNothing);
      // Los dos ven ahora lo mismo.
      expect(en('A', find.text(l.escenarioNElementos(1))), findsOneWidget);
      expect(en('B', find.text(l.escenarioNElementos(1))), findsOneWidget);
      await tester.pump(const Duration(seconds: 4));
    });

    testWidgets('quien consulta nunca llega a escribir aunque toque todo',
        (tester) async {
      ancho(tester);
      final almacen = _Almacen(_esc(elementos: [_el('a', canal: 1)]));
      addTearDown(almacen.cerrar);
      await tester
          .pumpWidget(dos(almacen, aSoloLectura: true, bSoloLectura: true));
      await tester.tap(en('A', find.textContaining(l.escenarioTipoVoz)).first);
      await tester.pump();
      await tester.tap(en('B', find.text(l.escenarioVerLista)));
      await tester.pump(const Duration(seconds: 3));
      expect(almacen.escrituras, 0);
    });
  });
}
