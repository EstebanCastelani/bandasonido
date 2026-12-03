// Etapa 5 del módulo Escenario: la pantalla de la Input List.
import 'dart:async';

import 'package:appsonido_frontend/escenario.dart';
import 'package:appsonido_frontend/l10n/app_localizations.dart';
import 'package:appsonido_frontend/l10n/app_localizations_es.dart';
import 'package:appsonido_frontend/main.dart' show L10n;
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';

ElementoEscenario _el(String id, TipoElemento tipo,
        {int x = 500, String integrante = ''}) =>
    ElementoEscenario(id: id, tipo: tipo, x: x, y: 500, integrante: integrante);

EntradaEscenario _en(String id,
        {int? canal,
        String fuente = 'Fuente',
        String elementoId = '',
        String microfono = 'SM58'}) =>
    EntradaEscenario(
        id: id,
        canal: canal,
        fuente: fuente,
        elementoId: elementoId,
        microfono: microfono);

Escenario _esc({
  int version = 1,
  List<ElementoEscenario>? elementos,
  List<EntradaEscenario>? entradas,
}) =>
    Escenario(
      nombre: 'Escenario',
      duenoUid: 'u1',
      version: version,
      elementos: elementos ?? const [],
      entradas: entradas ?? const [],
    );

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

void alto(WidgetTester tester, {double ancho = 420}) {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = Size(ancho, 2400);
  addTearDown(tester.view.reset);
}

Future<void> irALaLista(WidgetTester tester) async {
  await tester.tap(find.text(l.escenarioVistaEntradas));
  await tester.pump();
}

/// Deja que el aviso (SnackBar) termine de mostrarse y se vaya.
Future<void> quitarAvisos(WidgetTester tester) async {
  for (var i = 0; i < 12; i++) {
    await tester.pump(const Duration(milliseconds: 500));
  }
  await tester.pumpAndSettle();
}

Future<void> esperarGuardado(WidgetTester tester) async {
  await tester.pump(const Duration(milliseconds: 1600));
  await tester.pump();
}

final _banda = [
  _el('bt', TipoElemento.bateria, integrante: 'Beto'),
  _el('vz', TipoElemento.voz, x: 300, integrante: 'Valeria'),
  _el('mo', TipoElemento.monitor, x: 100),
];

void main() {
  group('dueño', () {
    testWidgets(
        'sin canales explica y ofrece generar; la lista se arma sola y se guarda',
        (tester) async {
      alto(tester);
      final guardados = <Escenario>[];
      await tester.pumpWidget(app(EscenarioEditor(
        escenario: _esc(version: 3, elementos: _banda),
        soloLectura: false,
        alGuardar: (n) async => guardados.add(n),
      )));
      await irALaLista(tester);
      expect(find.text(l.inputVacia), findsOneWidget);
      expect(find.text(l.inputNCanales(0)), findsOneWidget);

      await tester.tap(find.text(l.inputGenerar));
      await tester.pump();
      // 6 de la batería + 1 de la voz; el monitor no suma.
      expect(find.text(l.inputGeneradas(7)), findsOneWidget);
      expect(find.text(l.inputNCanales(7)), findsOneWidget);
      expect(find.text('Bombo'), findsOneWidget);
      expect(find.text('Overhead R'), findsOneWidget);
      await esperarGuardado(tester);

      expect(guardados.length, 1);
      expect(guardados.single.version, 4);
      expect(guardados.single.entradas.length, 7);
      expect(guardados.single.entradas.first.fuente, 'Bombo');
      expect(guardados.single.entradas.first.canal, 1);
      expect(guardados.single.entradas.last.fuente, 'Voz');
    });

    testWidgets('volver a generar no repite y lo avisa', (tester) async {
      alto(tester);
      await tester.pumpWidget(app(EscenarioEditor(
        escenario: _esc(elementos: [_el('vz', TipoElemento.voz)]),
        soloLectura: false,
        alGuardar: (n) async {},
      )));
      await irALaLista(tester);
      await tester.tap(find.text(l.inputGenerar));
      await tester.pump();
      expect(find.text(l.inputGeneradas(1)), findsOneWidget);
      await quitarAvisos(tester);
      await tester.tap(find.text(l.inputGenerar));
      await tester.pump();
      expect(find.text(l.inputGeneradas(0)), findsOneWidget);
      expect(find.text(l.inputNCanales(1)), findsOneWidget);
      await tester.pump(const Duration(seconds: 5));
    });

    testWidgets('al llegar al tope de canales lo avisa', (tester) async {
      alto(tester);
      await tester.pumpWidget(app(EscenarioEditor(
        escenario: _esc(elementos: [
          for (var i = 0; i < 12; i++)
            _el('b$i', TipoElemento.bateria, x: i * 50)
        ]),
        soloLectura: false,
        alGuardar: (n) async {},
      )));
      await irALaLista(tester);
      await tester.tap(find.text(l.inputGenerar));
      await tester.pump();
      expect(find.text(l.inputNCanales(kMaxEntradas)), findsOneWidget);
      await quitarAvisos(tester);
      await tester.tap(find.text(l.inputGenerar));
      await tester.pump();
      expect(find.text(l.inputMaximo(kMaxEntradas)), findsOneWidget);
      await tester.tap(find.text(l.inputAgregar));
      await tester.pump(const Duration(seconds: 5));
      await tester.pump(const Duration(seconds: 3));
    });

    testWidgets(
        'generar le da canal a los elementos y baja el contador de "sin canal"',
        (tester) async {
      alto(tester);
      await tester.pumpWidget(app(EscenarioEditor(
        escenario: _esc(elementos: _banda),
        soloLectura: false,
        alGuardar: (n) async {},
      )));
      expect(find.text(l.escenarioNSinCanal(2)), findsOneWidget);
      await irALaLista(tester);
      await tester.tap(find.text(l.inputGenerar));
      await tester.pump(const Duration(seconds: 5));
      await tester.tap(find.text(l.escenarioVistaPlano));
      await tester.pump();
      expect(find.text(l.escenarioTodosConCanal), findsOneWidget);
      await tester.pump(const Duration(seconds: 3));
    });

    testWidgets(
        'agregar un canal a mano le pone el primer número libre y lo abre',
        (tester) async {
      alto(tester);
      final guardados = <Escenario>[];
      await tester.pumpWidget(app(EscenarioEditor(
        escenario: _esc(entradas: [_en('a', canal: 1), _en('b', canal: 3)]),
        soloLectura: false,
        alGuardar: (n) async => guardados.add(n),
      )));
      await irALaLista(tester);
      await tester.tap(find.text(l.inputAgregar));
      await tester.pump();
      expect(find.text(l.inputNuevoCanal), findsWidgets);
      await esperarGuardado(tester);
      final nuevo = guardados.single.entradas.last;
      expect(nuevo.canal, 2);
      expect(nuevo.elementoId, '');
    });

    testWidgets('editar un canal lo guarda y un número repetido se marca',
        (tester) async {
      alto(tester);
      final guardados = <Escenario>[];
      await tester.pumpWidget(app(EscenarioEditor(
        escenario: _esc(entradas: [
          _en('a', canal: 1, fuente: 'Bombo'),
          _en('b', canal: 2, fuente: 'Caja'),
        ]),
        soloLectura: false,
        alGuardar: (n) async => guardados.add(n),
      )));
      await irALaLista(tester);
      await tester.tap(find.text('Caja'));
      await tester.pump();
      await tester.enterText(
          find.widgetWithText(TextFormField, l.escenarioElementoCanal), '1');
      await tester.pump();
      expect(find.text(l.inputNRepetidos(2)), findsOneWidget);
      expect(find.text(l.inputRepetido), findsNWidgets(2));
      await tester.enterText(
          find.widgetWithText(TextFormField, l.inputCampoMicrofono), 'Beta 57');
      await esperarGuardado(tester);
      final caja = guardados.single.entradas.firstWhere((e) => e.id == 'b');
      expect(caja.canal, 1);
      expect(caja.microfono, 'Beta 57');
    });

    testWidgets('subir y bajar intercambian el número', (tester) async {
      alto(tester);
      final guardados = <Escenario>[];
      await tester.pumpWidget(app(EscenarioEditor(
        escenario: _esc(entradas: [
          _en('a', canal: 1, fuente: 'Bombo'),
          _en('b', canal: 2, fuente: 'Caja'),
        ]),
        soloLectura: false,
        alGuardar: (n) async => guardados.add(n),
      )));
      await irALaLista(tester);
      await tester.tap(find.text('Caja'));
      await tester.pump();
      await tester.ensureVisible(find.text(l.inputSubir));
      await tester.pumpAndSettle();
      await tester.tap(find.text(l.inputSubir));
      await esperarGuardado(tester);
      final e = guardados.single.entradas;
      expect(e.firstWhere((x) => x.id == 'b').canal, 1);
      expect(e.firstWhere((x) => x.id == 'a').canal, 2);
    });

    testWidgets('eliminar un canal lo saca de la lista', (tester) async {
      alto(tester);
      final guardados = <Escenario>[];
      await tester.pumpWidget(app(EscenarioEditor(
        escenario: _esc(entradas: [
          _en('a', canal: 1, fuente: 'Bombo'),
          _en('b', canal: 2, fuente: 'Caja'),
        ]),
        soloLectura: false,
        alGuardar: (n) async => guardados.add(n),
      )));
      await irALaLista(tester);
      await tester.tap(find.text('Caja'));
      await tester.pump();
      await tester.ensureVisible(find.text(l.inputEliminar));
      await tester.pumpAndSettle();
      await tester.tap(find.text(l.inputEliminar));
      await esperarGuardado(tester);
      expect([for (final e in guardados.single.entradas) e.id], ['a']);
    });

    testWidgets('marca el canal incompleto y el que quedó sin elemento',
        (tester) async {
      alto(tester);
      await tester.pumpWidget(app(EscenarioEditor(
        escenario: _esc(
          elementos: [_el('x', TipoElemento.voz)],
          entradas: [
            _en('a', canal: 1, fuente: 'Voz', elementoId: 'x'),
            _en('b',
                canal: 2,
                fuente: 'Vieja',
                microfono: '',
                elementoId: 'borrado'),
          ],
        ),
        soloLectura: false,
        alGuardar: (n) async {},
      )));
      await irALaLista(tester);
      expect(find.text(l.inputIncompleto), findsOneWidget);
      expect(find.text(l.inputSinElemento), findsOneWidget);
      expect(find.text(l.inputNIncompletos(1)), findsOneWidget);
      expect(find.text(l.inputNSinElemento(1)), findsOneWidget);
      expect(find.text(l.inputTodoBien), findsNothing);
    });

    testWidgets('con todo en orden lo dice', (tester) async {
      alto(tester);
      await tester.pumpWidget(app(EscenarioEditor(
        escenario: _esc(
          elementos: [_el('x', TipoElemento.voz)],
          entradas: [_en('a', canal: 1, fuente: 'Voz', elementoId: 'x')],
        ),
        soloLectura: false,
        alGuardar: (n) async {},
      )));
      await irALaLista(tester);
      expect(find.text(l.inputTodoBien), findsOneWidget);
    });
  });

  group('consulta y notas del sonido', () {
    testWidgets('quien consulta ve la lista sin botones ni campos editables',
        (tester) async {
      alto(tester);
      await tester.pumpWidget(app(EscenarioEditor(
        escenario: _esc(entradas: [
          _en('a', canal: 1, fuente: 'Bombo'),
          _en('b', canal: 2, fuente: 'Caja'),
        ]),
        soloLectura: true,
        alGuardar: (n) async => fail('no escribe'),
      )));
      await irALaLista(tester);
      expect(find.text('Bombo'), findsOneWidget);
      expect(find.text(l.inputGenerar), findsNothing);
      expect(find.text(l.inputAgregar), findsNothing);
      await tester.tap(find.text('Caja'));
      await tester.pump();
      expect(find.byType(SwitchListTile), findsNothing);
      expect(
          find.widgetWithText(TextFormField, l.inputCampoFuente), findsNothing);
    });

    testWidgets('una lista vacía en consulta lo explica', (tester) async {
      alto(tester);
      await tester.pumpWidget(app(EscenarioEditor(
        escenario: _esc(),
        soloLectura: true,
        alGuardar: (n) async {},
      )));
      await irALaLista(tester);
      expect(find.text(l.inputVaciaConsulta), findsOneWidget);
    });

    testWidgets(
        'quien consulta deja una nota por canal y no escribe el escenario',
        (tester) async {
      alto(tester);
      final notas = <String, String>{};
      await tester.pumpWidget(app(EscenarioEditor(
        escenario: _esc(entradas: [_en('a', canal: 1, fuente: 'Bombo')]),
        soloLectura: true,
        alGuardar: (n) async => fail('no escribe el escenario'),
        alGuardarNota: (id, t) async => notas[id] = t,
      )));
      await irALaLista(tester);
      await tester.tap(find.text('Bombo'));
      await tester.pump();
      await tester.enterText(find.widgetWithText(TextField, l.inputNotaSonido),
          'Falta DI, usar línea');
      await tester.ensureVisible(find.text(l.guardar));
      await tester.pumpAndSettle();
      await tester.tap(find.text(l.guardar));
      await tester.pump();
      await tester.pump();
      expect(notas, {'a': 'Falta DI, usar línea'});
      await tester.pump(const Duration(seconds: 3));
    });

    testWidgets('las notas que ya hay se ven en la fila y en la ficha',
        (tester) async {
      alto(tester);
      await tester.pumpWidget(app(EscenarioEditor(
        escenario: _esc(entradas: [_en('a', canal: 1, fuente: 'Bombo')]),
        soloLectura: true,
        alGuardar: (n) async {},
        notas: const {'a': 'Más grave'},
        alGuardarNota: (id, t) async {},
      )));
      await irALaLista(tester);
      expect(find.text('Más grave'), findsOneWidget);
      await tester.tap(find.text('Bombo'));
      await tester.pump();
      expect(find.widgetWithText(TextField, 'Más grave'), findsOneWidget);
    });

    testWidgets('el dueño también puede dejar y vaciar la nota',
        (tester) async {
      alto(tester);
      final notas = <String, String>{};
      await tester.pumpWidget(app(EscenarioEditor(
        escenario: _esc(entradas: [_en('a', canal: 1, fuente: 'Bombo')]),
        soloLectura: false,
        alGuardar: (n) async {},
        notas: const {'a': 'Vieja'},
        alGuardarNota: (id, t) async => notas[id] = t,
      )));
      await irALaLista(tester);
      await tester.tap(find.text('Bombo'));
      await tester.pump();
      await tester.enterText(find.widgetWithText(TextField, 'Vieja'), '');
      await tester.ensureVisible(find.text(l.guardar));
      await tester.pumpAndSettle();
      await tester.tap(find.text(l.guardar));
      await tester.pump();
      await tester.pump();
      expect(notas, {'a': ''});
    });

    testWidgets('sin forma de guardar notas el campo no aparece',
        (tester) async {
      alto(tester);
      await tester.pumpWidget(app(EscenarioEditor(
        escenario: _esc(entradas: [_en('a', canal: 1, fuente: 'Bombo')]),
        soloLectura: true,
        alGuardar: (n) async {},
      )));
      await irALaLista(tester);
      await tester.tap(find.text('Bombo'));
      await tester.pump();
      expect(find.widgetWithText(TextField, l.inputNotaSonido), findsNothing);
    });
  });

  group('en pantalla ancha', () {
    testWidgets('la ficha del canal queda al costado', (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(1200, 900);
      addTearDown(tester.view.reset);
      await tester.pumpWidget(app(EscenarioEditor(
        escenario: _esc(entradas: [_en('a', canal: 1, fuente: 'Bombo')]),
        soloLectura: false,
        alGuardar: (n) async {},
      )));
      await irALaLista(tester);
      expect(find.text(l.inputTocaUnCanal), findsOneWidget);
      await tester.tap(find.text('Bombo'));
      await tester.pump();
      expect(find.text(l.inputTocaUnCanal), findsNothing);
      expect(find.widgetWithText(TextFormField, l.inputCampoFuente),
          findsOneWidget);
    });
  });

  group('dos personas', () {
    testWidgets(
        'el dueño arma la lista y quien consulta la ve y deja una nota que el dueño ve',
        (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(1000, 2400);
      addTearDown(tester.view.reset);

      var actual = _esc(version: 1, elementos: [_el('vz', TipoElemento.voz)]);
      final cambios = StreamController<Escenario>.broadcast();
      final notas = StreamController<Map<String, String>>.broadcast();
      var notasActuales = <String, String>{};
      addTearDown(cambios.close);
      addTearDown(notas.close);

      Future<void> guardar(Escenario n) async {
        actual = n;
        cambios.add(n);
      }

      Widget persona(String clave, bool soloLectura) => Expanded(
            child: KeyedSubtree(
              key: ValueKey(clave),
              child: StreamBuilder<Escenario>(
                stream: cambios.stream,
                initialData: actual,
                builder: (context, snap) => StreamBuilder<Map<String, String>>(
                  stream: notas.stream,
                  initialData: notasActuales,
                  builder: (context, n) => EscenarioEditor(
                    escenario: snap.data!,
                    soloLectura: soloLectura,
                    alGuardar:
                        soloLectura ? (_) async => fail('no escribe') : guardar,
                    notas: n.data ?? const {},
                    alGuardarNota: (id, t) async {
                      notasActuales = {...notasActuales, id: t};
                      notas.add(notasActuales);
                    },
                  ),
                ),
              ),
            ),
          );

      Finder en(String quien, Finder f) =>
          find.descendant(of: find.byKey(ValueKey(quien)), matching: f);

      await tester.pumpWidget(app(Row(children: [
        persona('dueno', false),
        persona('sonido', true),
      ])));
      await tester.tap(en('dueno', find.text(l.escenarioVistaEntradas)));
      await tester.tap(en('sonido', find.text(l.escenarioVistaEntradas)));
      await tester.pump();
      await tester.tap(en('dueno', find.text(l.inputGenerar)));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 1600));
      await tester.pump();
      await tester.pump();

      // Quien consulta ve el canal que armó el dueño.
      expect(en('sonido', find.text('Voz')), findsOneWidget);
      expect(en('sonido', find.text(l.inputNCanales(1))), findsOneWidget);

      // Y deja una nota, que el dueño ve en su lista.
      await tester.tap(en('sonido', find.text('Voz')));
      await tester.pump();
      await tester.enterText(
          en('sonido', find.widgetWithText(TextField, l.inputNotaSonido)),
          'Falta DI');
      await tester.tap(en('sonido', find.text(l.guardar)));
      await tester.pump();
      await tester.pump();
      expect(en('dueno', find.text('Falta DI')), findsOneWidget);
      await tester.pump(const Duration(seconds: 5));
    });
  });
}
