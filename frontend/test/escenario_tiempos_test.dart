// Tiempos del show (Etapa 9): bloques con duración estimada, cronómetro
// compartido y historial de eventos realizados.
import 'package:appsonido_frontend/escenario.dart';
import 'package:appsonido_frontend/l10n/app_localizations.dart';
import 'package:appsonido_frontend/main.dart'
    show L10n, construirTema, AppPalette;
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';

AppLocalizations _l([String idioma = 'es']) =>
    lookupAppLocalizations(Locale(idioma));

const _plan = [
  BloqueShow(id: 'b1', tipo: TipoBloque.set, nombre: 'Set 1', minutos: 45),
  BloqueShow(id: 'b2', tipo: TipoBloque.descanso, minutos: 15),
  BloqueShow(id: 'b3', tipo: TipoBloque.set, nombre: 'Set 2', minutos: 40),
];

const _vivo = Escenario(nombre: 'Banda', duenoUid: 'u1', version: 1);

const _fiesta = EventoShow(
  id: 'f1',
  nombre: 'Fiesta',
  fecha: '2026-12-12',
  hora: '21:00',
  estado: EstadoEvento.confirmado,
  bloques: _plan,
);

final _t0 = DateTime(2026, 12, 12, 21, 0, 0);

void main() {
  group('formato de tiempos', () {
    test('formatoDuracion', () {
      expect(formatoDuracion(Duration.zero), '0:00');
      expect(formatoDuracion(const Duration(seconds: 65)), '1:05');
      expect(
          formatoDuracion(const Duration(minutes: 52, seconds: 10)), '52:10');
      expect(formatoDuracion(const Duration(hours: 1, minutes: 5, seconds: 3)),
          '1:05:03');
      expect(formatoDuracion(const Duration(seconds: -5)), '0:00');
    });

    test('horaMasDuracion suma y da la vuelta a medianoche', () {
      expect(horaMasDuracion('21:00', const Duration(minutes: 45)), '21:45');
      expect(horaMasDuracion('23:30', const Duration(minutes: 45)), '00:15');
      expect(horaMasDuracion('', const Duration(minutes: 5)), '');
      expect(horaMasDuracion('mal', const Duration(minutes: 5)), '');
    });

    test('duración estimada suma los bloques', () {
      expect(duracionEstimada(_plan), const Duration(minutes: 100));
      expect(duracionEstimada(const []), Duration.zero);
    });
  });

  group('bloques', () {
    test('los minutos se acotan y el nombre se recorta', () {
      const b = BloqueShow(id: 'x', tipo: TipoBloque.set);
      expect(b.copiar(minutos: 0).minutos, 1);
      expect(b.copiar(minutos: 9999).minutos, kMaxMinutosBloque);
      expect(b.copiar(nombre: 'a' * 100).nombre.length, kMaxNombreBloque);
    });

    test('lectura defensiva: descarta lo inválido, lo repetido y el exceso',
        () {
      final l = BloqueShow.lista([
        {'id': 'a', 'tipo': 'set', 'minutos': 30},
        {'id': 'a', 'tipo': 'descanso', 'minutos': 10},
        {'id': '', 'tipo': 'set'},
        'basura',
        {'id': 'b', 'tipo': 'inventado', 'minutos': 'x'},
        for (var i = 0; i < 40; i++) {'id': 'z$i', 'minutos': 5},
      ]);
      expect(l.length, kMaxBloques);
      expect(l.first.minutos, 30);
      expect(l[1].tipo, TipoBloque.set);
      expect(l[1].minutos, 1);
      expect(BloqueShow.lista('no es lista'), isEmpty);
    });

    test('bloqueNuevo trae una duración según el tipo y un id libre', () {
      expect(bloqueNuevo(TipoBloque.descanso, const []).minutos, 15);
      expect(bloqueNuevo(TipoBloque.cambio, const []).minutos, 10);
      final b = bloqueNuevo(TipoBloque.set, [
        const BloqueShow(id: 'b2', tipo: TipoBloque.set),
        const BloqueShow(id: 'b3', tipo: TipoBloque.set),
      ]);
      expect(b.id, isNot(anyOf('b2', 'b3')));
    });

    test('moverBloque sube y baja sin pasarse de los bordes', () {
      expect(moverBloque(_plan, 'b2', -1).map((b) => b.id), ['b2', 'b1', 'b3']);
      expect(moverBloque(_plan, 'b2', 1).map((b) => b.id), ['b1', 'b3', 'b2']);
      expect(moverBloque(_plan, 'b1', -1), same(_plan));
      expect(moverBloque(_plan, 'b3', 1), same(_plan));
      expect(moverBloque(_plan, 'no', 1), same(_plan));
    });

    test('un evento guarda y recupera sus bloques, observaciones y reloj', () {
      final e = _fiesta.copiar(
          observacionesPost: 'Faltó un monitor',
          reloj: RelojShow(
              estado: EstadoReloj.corriendo, base: _t0, acumuladoMs: 1000));
      final d = EscenarioService.datosEvento(e, 'u1');
      expect((d['bloques'] as List).length, 3);
      expect(d['observacionesPost'], 'Faltó un monitor');
      expect(d['reloj']['estado'], 'corriendo');
      final vuelta = EventoShow.deDatos('f1', d)!;
      expect(vuelta.bloques.map((b) => b.minutos), [45, 15, 40]);
      expect(vuelta.observacionesPost, 'Faltó un monitor');
      expect(vuelta.reloj!.estado, EstadoReloj.corriendo);
      expect(vuelta.reloj!.base, _t0);
      expect(vuelta.reloj!.acumuladoMs, 1000);
    });

    test('sin tiempos no se guardan campos de más', () {
      final d = EscenarioService.datosEvento(
          const EventoShow(id: 'x', nombre: 'N'), 'u1');
      expect(d.containsKey('bloques'), isFalse);
      expect(d.containsKey('reloj'), isFalse);
      expect(d.containsKey('observacionesPost'), isFalse);
    });

    test('duplicar copia el plan pero no el reloj ni lo anotado después', () {
      final base = _fiesta.copiar(
          observacionesPost: 'algo',
          reloj:
              const RelojShow(estado: EstadoReloj.detenido, acumuladoMs: 5000));
      final c = duplicarEvento(base, 'n', 'Copia');
      expect(c.bloques.length, 3);
      expect(c.reloj, isNull);
      expect(c.observacionesPost, '');
    });
  });

  group('cronómetro', () {
    test('cuenta desde el inicio y se detiene al pausar', () {
      final r = const RelojShow().iniciar(_t0);
      expect(r.transcurrido(_t0.add(const Duration(seconds: 90))),
          const Duration(seconds: 90));
      final p = r.pausar(_t0.add(const Duration(seconds: 90)));
      expect(p.estado, EstadoReloj.pausado);
      expect(p.transcurrido(_t0.add(const Duration(hours: 5))),
          const Duration(seconds: 90));
    });

    test('reanudar suma lo acumulado', () {
      var r = const RelojShow().iniciar(_t0);
      r = r.pausar(_t0.add(const Duration(minutes: 10)));
      r = r.iniciar(_t0.add(const Duration(minutes: 30)));
      expect(r.transcurrido(_t0.add(const Duration(minutes: 35))),
          const Duration(minutes: 15));
    });

    test('finalizar deja el total y reiniciar lo pone en cero', () {
      var r = const RelojShow().iniciar(_t0);
      r = r.finalizar(_t0.add(const Duration(minutes: 98)));
      expect(r.estado, EstadoReloj.detenido);
      expect(r.terminado, isTrue);
      expect(r.transcurrido(_t0.add(const Duration(hours: 9))),
          const Duration(minutes: 98));
      final cero = r.reiniciar();
      expect(cero.terminado, isFalse);
      expect(cero.transcurrido(_t0), Duration.zero);
    });

    test('una hora de inicio en el futuro no da tiempo negativo', () {
      final r = const RelojShow().iniciar(_t0.add(const Duration(minutes: 5)));
      expect(r.transcurrido(_t0), Duration.zero);
    });

    test('lectura defensiva del reloj', () {
      expect(RelojShow.deMapa('x'), isNull);
      final sinBase =
          RelojShow.deMapa({'estado': 'corriendo', 'acumuladoMs': 5});
      expect(sinBase!.estado, EstadoReloj.pausado);
      final raro = RelojShow.deMapa({'estado': 'volando', 'acumuladoMs': -9});
      expect(raro!.estado, EstadoReloj.detenido);
      expect(raro.acumuladoMs, 0);
      expect(RelojShow.deMapa({'acumuladoMs': 9999999999999})!.acumuladoMs,
          kMaxRelojMs);
    });

    test('el tiempo nunca pasa de 24 horas', () {
      final r = RelojShow(
          estado: EstadoReloj.corriendo, base: _t0, acumuladoMs: kMaxRelojMs);
      expect(r.transcurrido(_t0.add(const Duration(days: 3))),
          const Duration(milliseconds: kMaxRelojMs));
    });
  });

  group('posición en el plan', () {
    test('al principio está en el primer bloque', () {
      final p = posicionEnPlan(_plan, Duration.zero);
      expect(p.actual!.id, 'b1');
      expect(p.siguiente!.id, 'b2');
      expect(p.restante, const Duration(minutes: 45));
    });

    test('en el límite pasa al bloque siguiente', () {
      final p = posicionEnPlan(_plan, const Duration(minutes: 45));
      expect(p.actual!.id, 'b2');
      expect(p.indice, 1);
      final q = posicionEnPlan(_plan, const Duration(minutes: 52, seconds: 10));
      expect(q.restante, const Duration(minutes: 7, seconds: 50));
    });

    test('en el último bloque no hay siguiente', () {
      final p = posicionEnPlan(_plan, const Duration(minutes: 70));
      expect(p.actual!.id, 'b3');
      expect(p.siguiente, isNull);
    });

    test('pasado el total marca cuánto se excedió', () {
      final p = posicionEnPlan(_plan, const Duration(minutes: 106));
      expect(p.actual, isNull);
      expect(p.excedido, const Duration(minutes: 6));
    });

    test('sin bloques no hay plan ni exceso', () {
      final p = posicionEnPlan(const [], const Duration(minutes: 5));
      expect(p.actual, isNull);
      expect(p.excedido, Duration.zero);
    });
  });

  group('las pantallas', () {
    Widget app(Widget hijo,
            {double escala = 1, String idioma = 'es', ThemeData? tema}) =>
        MaterialApp(
          theme: tema,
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

    void pantalla(WidgetTester t, {double ancho = 420, double alto = 2600}) {
      t.view.devicePixelRatio = 1;
      t.view.physicalSize = Size(ancho, alto);
      addTearDown(t.view.reset);
    }

    // Un "servidor" mínimo con una hora que se controla desde la prueba.
    late DateTime ahora;
    late List<EventoShow> guardados;
    late List<EventoShow> almacen;

    Widget hogar({
      List<EventoShow>? iniciales,
      bool soloLectura = false,
      Future<void> Function(EventoShow)? falla,
    }) {
      almacen = [
        ...(iniciales ?? [_fiesta])
      ];
      guardados = [];
      return StatefulBuilder(builder: (context, setState) {
        return EscenarioEditor(
          escenario: _vivo,
          soloLectura: soloLectura,
          alGuardar: (_) async {},
          vistaPreviaPdf: (_) => const SizedBox(),
          eventos: List.of(almacen),
          horaActual: () => ahora,
          alGuardarEvento: soloLectura
              ? null
              : (e) async {
                  if (falla != null) await falla(e);
                  final i = almacen.indexWhere((x) => x.id == e.id);
                  setState(() {
                    if (i < 0) {
                      almacen.add(e);
                    } else {
                      almacen[i] = e;
                    }
                  });
                  guardados.add(e);
                },
          alEliminarEvento: (_) async {},
        );
      });
    }

    setUp(() => ahora = _t0);

    Future<void> abrirEventos(WidgetTester t) async {
      await t.tap(find.text('Eventos'));
      await t.pumpAndSettle();
    }

    Future<void> abrirFicha(WidgetTester t, [String nombre = 'Fiesta']) async {
      await abrirEventos(t);
      await t.tap(find.text(nombre));
      await t.pumpAndSettle();
    }

    Future<void> abrirReloj(WidgetTester t) async {
      await abrirFicha(t);
      await t.scrollUntilVisible(find.text('Cronómetro'), 300,
          scrollable: find.byType(Scrollable).first);
      await t.tap(find.text('Cronómetro'));
      await t.pumpAndSettle();
    }

    testWidgets('el dueño arma el plan de tiempos y se guarda', (tester) async {
      pantalla(tester, alto: 4000);
      await tester.pumpWidget(
          app(hogar(iniciales: [_fiesta.copiar(bloques: const [])])));
      await tester.pumpAndSettle();
      await abrirFicha(tester);
      await tester.tap(find.text('Agregar set'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Agregar descanso'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Agregar cambio de escenario'));
      await tester.pumpAndSettle();
      // El primer bloque: +5 min (45 -> 50) y nombre.
      await tester.tap(find.byTooltip('5 minutos más').first);
      await tester.pumpAndSettle();
      await tester.enterText(
          find.widgetWithText(TextFormField, 'Set'), 'Set 1');
      // Bajar el primero.
      await tester.tap(find.byTooltip('Bajar bloque').first);
      await tester.pumpAndSettle();
      await tester.enterText(
          find.widgetWithText(TextField, 'Observaciones posteriores'),
          'Todo bien');
      await tester.tap(find.text('Guardar'));
      await tester.pumpAndSettle();
      final e = guardados.single;
      expect(e.bloques.length, 3);
      expect(e.bloques.map((b) => b.tipo),
          [TipoBloque.descanso, TipoBloque.set, TipoBloque.cambio]);
      expect(e.bloques[1].minutos, 50);
      expect(e.bloques[1].nombre, 'Set 1');
      expect(e.observacionesPost, 'Todo bien');
    });

    testWidgets('quita un bloque y respeta el máximo', (tester) async {
      pantalla(tester, alto: 6000);
      final lleno = _fiesta.copiar(bloques: [
        for (var i = 0; i < kMaxBloques; i++)
          BloqueShow(id: 'b$i', tipo: TipoBloque.set, minutos: 5),
      ]);
      await tester.pumpWidget(app(hogar(iniciales: [lleno])));
      await tester.pumpAndSettle();
      await abrirFicha(tester);
      await tester.tap(find.text('Agregar set'));
      await tester.pumpAndSettle();
      expect(find.text('Llegaste al máximo de 20 bloques por evento.'),
          findsOneWidget);
      await tester.tap(find.byTooltip('Eliminar bloque').first);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Guardar'));
      await tester.pumpAndSettle();
      expect(guardados.single.bloques.length, kMaxBloques - 1);
    });

    testWidgets('el resumen muestra el plan con las horas y el total',
        (tester) async {
      pantalla(tester);
      await tester.pumpWidget(app(hogar(soloLectura: true)));
      await tester.pumpAndSettle();
      await abrirFicha(tester);
      expect(find.text('Duración estimada: 1:40:00'), findsOneWidget);
      expect(find.text('21:00 · Set 1 · 45 min'), findsOneWidget);
      expect(find.text('21:45 · Descanso · 15 min'), findsOneWidget);
      expect(find.text('22:00 · Set 2 · 40 min'), findsOneWidget);
    });

    testWidgets('el dueño inicia, pausa, reanuda, finaliza y reinicia',
        (tester) async {
      pantalla(tester);
      await tester.pumpWidget(app(hogar()));
      await tester.pumpAndSettle();
      await abrirReloj(tester);
      expect(find.text('0:00'), findsOneWidget);
      expect(find.text('Detenido'), findsOneWidget);
      await tester.tap(find.text('Iniciar'));
      await tester.pumpAndSettle();
      expect(guardados.last.reloj!.estado, EstadoReloj.corriendo);
      expect(guardados.last.reloj!.base, _t0);
      expect(find.text('En marcha'), findsOneWidget);

      ahora = _t0.add(const Duration(minutes: 10));
      await tester.pump(const Duration(milliseconds: 600));
      expect(find.text('10:00'), findsOneWidget);
      expect(find.text('Ahora: Set 1'), findsOneWidget);
      expect(find.text('Restan 35:00 · termina a las 21:45'), findsOneWidget);
      expect(find.text('Sigue: Descanso · 15 min'), findsOneWidget);

      await tester.tap(find.text('Pausar'));
      await tester.pumpAndSettle();
      expect(guardados.last.reloj!.estado, EstadoReloj.pausado);
      expect(guardados.last.reloj!.acumuladoMs, 600000);
      ahora = _t0.add(const Duration(minutes: 30));
      await tester.pump(const Duration(milliseconds: 600));
      expect(find.text('10:00'), findsOneWidget);
      expect(find.text('En pausa'), findsOneWidget);

      await tester.tap(find.text('Reanudar'));
      await tester.pumpAndSettle();
      ahora = _t0.add(const Duration(minutes: 35));
      await tester.pump(const Duration(milliseconds: 600));
      expect(find.text('15:00'), findsOneWidget);

      await tester.tap(find.text('Finalizar'));
      await tester.pumpAndSettle();
      expect(guardados.last.reloj!.estado, EstadoReloj.detenido);
      expect(guardados.last.reloj!.acumuladoMs, 900000);
      expect(find.text('Terminó: duró 15:00'), findsOneWidget);

      await tester.tap(find.text('Reiniciar'));
      await tester.pumpAndSettle();
      expect(guardados.last.reloj!.acumuladoMs, 0);
      expect(find.text('0:00'), findsOneWidget);
    });

    testWidgets('al pasar de bloque avisa en pantalla', (tester) async {
      pantalla(tester);
      await tester.pumpWidget(app(hogar(iniciales: [
        _fiesta.copiar(
            reloj: RelojShow(estado: EstadoReloj.corriendo, base: _t0)),
      ])));
      await tester.pumpAndSettle();
      await abrirReloj(tester);
      expect(find.text('Ahora: Set 1'), findsOneWidget);
      ahora = _t0.add(const Duration(minutes: 46));
      await tester.pump(const Duration(milliseconds: 600));
      await tester.pump();
      expect(find.text('Cambio: ahora Descanso'), findsOneWidget);
      expect(find.text('Ahora: Descanso'), findsOneWidget);
    });

    testWidgets('pasado el total dice cuánto se excedió', (tester) async {
      pantalla(tester);
      await tester.pumpWidget(app(hogar(iniciales: [
        _fiesta.copiar(
            reloj: RelojShow(estado: EstadoReloj.corriendo, base: _t0)),
      ])));
      ahora = _t0.add(const Duration(minutes: 106));
      await tester.pumpAndSettle();
      await abrirReloj(tester);
      expect(find.text('Pasaste el tiempo estimado en 6:00'), findsOneWidget);
    });

    testWidgets('quien consulta ve el mismo tiempo pero no controla',
        (tester) async {
      pantalla(tester);
      await tester.pumpWidget(app(hogar(soloLectura: true, iniciales: [
        _fiesta.copiar(
            reloj: RelojShow(estado: EstadoReloj.corriendo, base: _t0)),
      ])));
      ahora = _t0.add(const Duration(minutes: 5));
      await tester.pumpAndSettle();
      await abrirReloj(tester);
      expect(find.text('5:00'), findsOneWidget);
      expect(find.text('Ahora: Set 1'), findsOneWidget);
      expect(find.text('Iniciar'), findsNothing);
      expect(find.text('Pausar'), findsNothing);
      expect(
          find.text(
              'Solo quien es dueño del escenario controla el cronómetro.'),
          findsOneWidget);
    });

    testWidgets('sin plan solo cuenta el tiempo', (tester) async {
      pantalla(tester);
      await tester.pumpWidget(
          app(hogar(iniciales: [_fiesta.copiar(bloques: const [])])));
      await tester.pumpAndSettle();
      await abrirReloj(tester);
      expect(find.text('No hay bloques cargados: solo se cuenta el tiempo.'),
          findsOneWidget);
      await tester.tap(find.text('Iniciar'));
      await tester.pumpAndSettle();
      expect(find.text('En marcha'), findsOneWidget);
    });

    testWidgets('si falla el guardado del reloj avisa y no cambia',
        (tester) async {
      pantalla(tester);
      await tester.pumpWidget(
          app(hogar(falla: (_) async => throw Exception('sin red'))));
      await tester.pumpAndSettle();
      await abrirReloj(tester);
      await tester.tap(find.text('Iniciar'));
      await tester.pumpAndSettle();
      expect(find.text('No se pudo guardar el evento.'), findsOneWidget);
      expect(find.text('Detenido'), findsOneWidget);
    });

    testWidgets('historial: lista los realizados y cancelados con su duración',
        (tester) async {
      pantalla(tester);
      final hecho = _fiesta.copiar(
          estado: EstadoEvento.realizado,
          observacionesPost: 'Faltó un monitor',
          reloj: const RelojShow(acumuladoMs: 5900000));
      const cancelado = EventoShow(
          id: 'c1',
          nombre: 'Ensayo',
          fecha: '2026-12-05',
          estado: EstadoEvento.cancelado);
      const proximo = EventoShow(id: 'p1', nombre: 'Próximo show');
      await tester.pumpWidget(app(
          hogar(soloLectura: true, iniciales: [hecho, cancelado, proximo])));
      await tester.pumpAndSettle();
      await abrirEventos(tester);
      expect(find.text('Próximo show'), findsOneWidget);
      expect(find.text('Fiesta'), findsNothing);
      await tester.tap(find.text('Historial'));
      await tester.pumpAndSettle();
      expect(find.text('Próximo show'), findsNothing);
      expect(find.text('Fiesta'), findsOneWidget);
      expect(find.textContaining('Realizado · Duró 1:38:20'), findsOneWidget);
      expect(find.textContaining('Faltó un monitor'), findsOneWidget);
      expect(find.text('Ensayo'), findsOneWidget);
      expect(find.text('Nuevo evento'), findsNothing);
    });

    testWidgets('historial vacío lo explica', (tester) async {
      pantalla(tester);
      await tester.pumpWidget(app(hogar(iniciales: [_fiesta])));
      await tester.pumpAndSettle();
      await abrirEventos(tester);
      await tester.tap(find.text('Historial'));
      await tester.pumpAndSettle();
      expect(find.text('Todavía no hay shows realizados o cancelados.'),
          findsOneWidget);
    });

    for (final idioma in ['es', 'en', 'pt', 'fr', 'it']) {
      testWidgets(
          'ficha, plan y cronómetro entran en 320 px con letra al doble ($idioma)',
          (tester) async {
        pantalla(tester, ancho: 320, alto: 5000);
        final l = _l(idioma);
        final e = _fiesta.copiar(
          nombre: 'Fiesta de aniversario con un nombre largo',
          observacionesPost:
              'Una observación posterior bastante larga para probar',
          bloques: const [
            BloqueShow(
                id: 'b1',
                tipo: TipoBloque.set,
                nombre: 'Primer set con nombre largo',
                minutos: 45),
            BloqueShow(id: 'b2', tipo: TipoBloque.descanso, minutos: 15),
            BloqueShow(id: 'b3', tipo: TipoBloque.cambio, minutos: 10),
          ],
          reloj: RelojShow(estado: EstadoReloj.corriendo, base: _t0),
        );
        ahora = _t0.add(const Duration(minutes: 50));
        await tester
            .pumpWidget(app(hogar(iniciales: [e]), escala: 2, idioma: idioma));
        await tester.pumpAndSettle();
        await tester.tap(find.text(l.eventoBoton));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        await tester.tap(find.text(l.eventoTabHistorial));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        await tester.tap(find.text(l.eventoTabProximos));
        await tester.pumpAndSettle();
        await tester.tap(find.textContaining('Fiesta de aniversario'));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        await tester.scrollUntilVisible(find.text(l.relojBoton), 300,
            scrollable: find.byType(Scrollable).first);
        await tester.tap(find.text(l.relojBoton));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
      });
    }

    for (final paleta in AppPalette.todas) {
      for (final brillo in Brightness.values) {
        testWidgets('contraste de tiempos: ${paleta.key} (${brillo.name})',
            (tester) async {
          final semantica = tester.ensureSemantics();
          pantalla(tester, alto: 4000);
          ahora = _t0.add(const Duration(minutes: 50));
          await tester.pumpWidget(app(
              hogar(iniciales: [
                _fiesta.copiar(
                    reloj: RelojShow(estado: EstadoReloj.corriendo, base: _t0))
              ]),
              tema: construirTema(paleta, brillo)));
          await tester.pumpAndSettle();
          await abrirFicha(tester);
          await expectLater(tester, meetsGuideline(textContrastGuideline));
          await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
          await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
          await tester.scrollUntilVisible(find.text('Cronómetro'), 300,
              scrollable: find.byType(Scrollable).first);
          await tester.tap(find.text('Cronómetro'));
          await tester.pumpAndSettle();
          await expectLater(tester, meetsGuideline(textContrastGuideline));
          await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
          await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
          semantica.dispose();
        });
      }
    }
  });
}
