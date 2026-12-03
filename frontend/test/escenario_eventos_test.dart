// Eventos / shows (Etapa 8): la ficha reúne escenario, integrantes, setlist,
// monitoreo y Cronograma sin duplicar datos, y una versión fijada no cambia
// aunque el escenario siga cambiando.
import 'package:appsonido_frontend/escenario.dart';
import 'package:appsonido_frontend/l10n/app_localizations.dart';
import 'package:appsonido_frontend/main.dart'
    show L10n, construirTema, AppPalette;
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';

AppLocalizations _l([String idioma = 'es']) =>
    lookupAppLocalizations(Locale(idioma));

const _elementos = [
  ElementoEscenario(
      id: 'vz', tipo: TipoElemento.voz, x: 100, y: 100, integrante: 'Ana'),
  ElementoEscenario(
      id: 'bj', tipo: TipoElemento.bajo, x: 300, y: 100, integrante: 'beto'),
  ElementoEscenario(id: 'm1', tipo: TipoElemento.monitor, x: 100, y: 900),
];

const _vivo = Escenario(
  nombre: 'Banda',
  duenoUid: 'u1',
  version: 4,
  elementos: _elementos,
  entradas: [
    EntradaEscenario(
        id: 'a', canal: 1, fuente: 'Voz', elementoId: 'vz', integrante: 'Beto'),
  ],
  observaciones: 'Dos monitores',
);

const _fiesta = EventoShow(
  id: 'f1',
  nombre: 'Fiesta',
  fecha: '2026-12-12',
  hora: '21:00',
  lugar: 'Club Sur',
  estado: EstadoEvento.confirmado,
);

void main() {
  group('fechas y horas', () {
    test('solo se aceptan fechas y horas reales', () {
      expect(fechaEventoValida('2026-12-12'), '2026-12-12');
      expect(fechaEventoValida('2026-02-30'), '');
      expect(fechaEventoValida('12/12/2026'), '');
      expect(fechaEventoValida(null), '');
      expect(horaEventoValida('21:05'), '21:05');
      expect(horaEventoValida('24:00'), '');
      expect(horaEventoValida('9pm'), '');
    });
  });

  group('lectura defensiva', () {
    test('un evento sin nombre no sirve y lo raro se corrige', () {
      expect(EventoShow.deDatos('x', {'nombre': ''}), isNull);
      expect(EventoShow.deDatos('', {'nombre': 'a'}), isNull);
      final e = EventoShow.deDatos('x', {
        'nombre': 'a' * 200,
        'fecha': 'mañana',
        'hora': '99:99',
        'estado': 'inventado',
        'lugar': 'l' * 200,
        'fijado': 'no es mapa',
      })!;
      expect(e.nombre.length, kMaxNombreEvento);
      expect(e.fecha, '');
      expect(e.hora, '');
      expect(e.estado, EstadoEvento.preparacion);
      expect(e.lugar.length, kMaxLugarEvento);
      expect(e.fijado, isNull);
    });

    test('ida y vuelta, con la versión fijada', () {
      final e = fijarVersion(_fiesta, _vivo);
      final d = EscenarioService.datosEvento(e, 'u1');
      expect(d['duenoUid'], 'u1');
      expect(d.containsKey('actualizadoEn'), isTrue);
      expect(d.containsKey('grupoId'), isFalse);
      final vuelta = EventoShow.deDatos('f1', d)!;
      expect(vuelta.estado, EstadoEvento.confirmado);
      expect(vuelta.fijado!.versionOrigen, 4);
      expect(vuelta.fijado!.elementos.length, 3);
      expect(vuelta.fijado!.entradas.single.fuente, 'Voz');
      expect(vuelta.fijado!.observaciones, 'Dos monitores');
    });

    test('el vínculo al Cronograma guarda solo el id y el nombre', () {
      final e = _fiesta.copiar(grupoId: 'g1', grupoNombre: 'Alabanza');
      final d = EscenarioService.datosEvento(e, 'u1');
      expect(d['grupoId'], 'g1');
      expect(d['grupoNombre'], 'Alabanza');
      expect(d.keys, isNot(contains('reunion')));
    });
  });

  group('orden', () {
    test('primero los que vienen (el más próximo arriba) y después los pasados',
        () {
      final lista = ordenarEventos([
        const EventoShow(
            id: '1',
            nombre: 'Pasado viejo',
            fecha: '2026-01-01',
            estado: EstadoEvento.realizado),
        const EventoShow(id: '2', nombre: 'Sin fecha'),
        const EventoShow(id: '3', nombre: 'Lejano', fecha: '2027-01-01'),
        const EventoShow(
            id: '4',
            nombre: 'Pasado nuevo',
            fecha: '2026-06-01',
            estado: EstadoEvento.cancelado),
        const EventoShow(id: '5', nombre: 'Cercano', fecha: '2026-12-01'),
      ]);
      expect(lista.map((e) => e.nombre),
          ['Cercano', 'Lejano', 'Sin fecha', 'Pasado nuevo', 'Pasado viejo']);
    });
  });

  group('versión fijada', () {
    test('sin fijar sigue al escenario vivo', () {
      expect(escenarioDelEvento(_vivo, _fiesta), same(_vivo));
    });

    test('fijada no cambia aunque el escenario siga cambiando', () {
      final fijado = fijarVersion(_fiesta, _vivo);
      final despues = _vivo.conCambios(
          version: 5,
          elementos: [
            ..._elementos,
            const ElementoEscenario(
                id: 'x', tipo: TipoElemento.otro, x: 1, y: 1)
          ],
          observaciones: 'Otra cosa');
      final visto = escenarioDelEvento(despues, fijado);
      expect(visto.version, 4);
      expect(visto.elementos.length, 3);
      expect(visto.observaciones, 'Dos monitores');
    });

    test('volver al vivo quita la copia', () {
      final e = fijarVersion(_fiesta, _vivo).copiar(fijado: null);
      expect(e.fijado, isNull);
      expect(escenarioDelEvento(_vivo, e), same(_vivo));
    });
  });

  group('duplicar', () {
    test('copia lugar, hora, vínculo y versión; sin fecha y en preparación',
        () {
      final base = fijarVersion(
          _fiesta.copiar(
              grupoId: 'g1', grupoNombre: 'Alabanza', notas: 'Ir temprano'),
          _vivo);
      final copia = duplicarEvento(base, 'nuevo', 'Fiesta (copia)');
      expect(copia.id, 'nuevo');
      expect(copia.nombre, 'Fiesta (copia)');
      expect(copia.fecha, '');
      expect(copia.estado, EstadoEvento.preparacion);
      expect(copia.hora, '21:00');
      expect(copia.lugar, 'Club Sur');
      expect(copia.grupoId, 'g1');
      expect(copia.fijado!.versionOrigen, 4);
      // El original no cambió.
      expect(base.fecha, '2026-12-12');
      expect(base.estado, EstadoEvento.confirmado);
    });
  });

  group('integrantes', () {
    test('salen del plano y de la Input List, sin repetir', () {
      expect(integrantesDe(_vivo), ['Ana', 'beto']);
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

    void pantalla(WidgetTester t, {double ancho = 420, double alto = 2400}) {
      t.view.devicePixelRatio = 1;
      t.view.physicalSize = Size(ancho, alto);
      addTearDown(t.view.reset);
    }

    // Un "servidor" mínimo: guarda y borra eventos y vuelve a armar el editor.
    Widget hogar({
      List<EventoShow> iniciales = const [],
      bool soloLectura = false,
      List<String> setlist = const [],
      Map<String, PrefMonitoreo> monitoreo = const {},
      List<EventoShow>? registro,
      List<({String id, String nombre})> grupos = const [],
      Future<bool?> Function(String, String)? hayReunion,
      Escenario vivo = _vivo,
      Future<void> Function(EventoShow)? guardarFalla,
    }) {
      return StatefulBuilder(builder: (context, setState) {
        final eventos =
            List<EventoShow>.of(_estado[iniciales] ??= [...iniciales]);
        return EscenarioEditor(
          escenario: vivo,
          soloLectura: soloLectura,
          alGuardar: (_) async {},
          vistaPreviaPdf: (_) => const SizedBox(),
          eventos: eventos,
          titulosSetlist: setlist,
          monitoreo: monitoreo,
          alGuardarEvento: soloLectura
              ? null
              : (e) async {
                  if (guardarFalla != null) await guardarFalla(e);
                  final lista = _estado[iniciales]!;
                  final i = lista.indexWhere((x) => x.id == e.id);
                  setState(() {
                    if (i < 0) {
                      lista.add(e);
                    } else {
                      lista[i] = e;
                    }
                  });
                  registro?.add(e);
                },
          alEliminarEvento: soloLectura
              ? null
              : (id) async => setState(
                  () => _estado[iniciales]!.removeWhere((x) => x.id == id)),
          gruposCronograma: grupos.isEmpty ? null : () async => grupos,
          hayReunionCronograma: hayReunion,
        );
      });
    }

    setUp(_estado.clear);

    Future<void> abrir(WidgetTester t) async {
      await t.tap(find.text('Eventos'));
      await t.pumpAndSettle();
    }

    testWidgets('el dueño crea un evento y aparece en la lista',
        (tester) async {
      pantalla(tester);
      final registro = <EventoShow>[];
      await tester.pumpWidget(app(hogar(registro: registro)));
      await tester.pumpAndSettle();
      await abrir(tester);
      expect(find.textContaining('Todavía no hay eventos'), findsOneWidget);
      await tester.tap(find.text('Nuevo evento'));
      await tester.pumpAndSettle();
      await tester.enterText(
          find.widgetWithText(TextField, 'Nombre'), 'Show de cierre');
      await tester.enterText(find.widgetWithText(TextField, 'Lugar'), 'Teatro');
      await tester.tap(find.text('Guardar'));
      await tester.pumpAndSettle();
      expect(registro, hasLength(1));
      expect(registro.single.nombre, 'Show de cierre');
      expect(registro.single.lugar, 'Teatro');
      expect(registro.single.estado, EstadoEvento.preparacion);
      expect(find.text('Evento guardado'), findsOneWidget);
      tester.state<NavigatorState>(find.byType(Navigator).first).pop();
      await tester.pumpAndSettle();
      expect(find.text('Show de cierre'), findsOneWidget);
    });

    testWidgets('no guarda un evento sin nombre', (tester) async {
      pantalla(tester);
      final registro = <EventoShow>[];
      await tester.pumpWidget(app(hogar(registro: registro)));
      await tester.pumpAndSettle();
      await abrir(tester);
      await tester.tap(find.text('Nuevo evento'));
      await tester.pumpAndSettle();
      await tester.enterText(find.widgetWithText(TextField, 'Nombre'), '  ');
      await tester.tap(find.text('Guardar'));
      await tester.pumpAndSettle();
      expect(registro, isEmpty);
      expect(find.text('Escribí un nombre para el evento.'), findsOneWidget);
    });

    testWidgets('elige fecha y hora con los selectores', (tester) async {
      pantalla(tester);
      final registro = <EventoShow>[];
      await tester.pumpWidget(app(hogar(registro: registro)));
      await tester.pumpAndSettle();
      await abrir(tester);
      await tester.tap(find.text('Nuevo evento'));
      await tester.pumpAndSettle();
      await tester.tap(find.textContaining('Fecha:'));
      await tester.pumpAndSettle();
      await tester.tap(find
          .descendant(
              of: find.byType(Dialog), matching: find.byType(TextButton))
          .last);
      await tester.pumpAndSettle();
      await tester.tap(find.textContaining('Hora:'));
      await tester.pumpAndSettle();
      await tester.tap(find
          .descendant(
              of: find.byType(Dialog), matching: find.byType(TextButton))
          .last);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Guardar'));
      await tester.pumpAndSettle();
      expect(registro.single.fecha, isNotEmpty);
      expect(registro.single.hora, '20:00');
    });

    testWidgets('quien consulta ve la lista y el resumen pero no edita',
        (tester) async {
      pantalla(tester);
      await tester.pumpWidget(app(hogar(soloLectura: true, iniciales: [
        _fiesta
      ], setlist: [
        'Gloria',
        'Aleluya'
      ], monitoreo: {
        'u2': const PrefMonitoreo(
            id: 'u2', niveles: {kFuenteClick: NivelMonitor.mas})
      })));
      await tester.pumpAndSettle();
      await abrir(tester);
      expect(find.text('Fiesta'), findsOneWidget);
      expect(find.text('Nuevo evento'), findsNothing);
      await tester.tap(find.text('Fiesta'));
      await tester.pumpAndSettle();
      expect(find.byType(TextField), findsNothing);
      expect(find.text('Guardar'), findsNothing);
      expect(find.text('Fijar versión'), findsNothing);
      expect(find.text('Resumen del show'), findsOneWidget);
      expect(find.text('En vivo: sigue los cambios del escenario.'),
          findsOneWidget);
      expect(find.text('3 elementos · 1 canales'), findsOneWidget);
      expect(find.text('Ana, beto'), findsOneWidget);
      expect(find.text('2 temas'), findsOneWidget);
      expect(find.text('Gloria, Aleluya'), findsOneWidget);
      expect(find.text('1 músico indicó preferencias'), findsOneWidget);
    });

    testWidgets(
        'fijar la versión congela el escenario y se puede volver al vivo',
        (tester) async {
      pantalla(tester);
      final registro = <EventoShow>[];
      await tester
          .pumpWidget(app(hogar(iniciales: [_fiesta], registro: registro)));
      await tester.pumpAndSettle();
      await abrir(tester);
      await tester.tap(find.text('Fiesta'));
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(find.text('Fijar versión'), 200,
          scrollable: find.byType(Scrollable).first);
      await tester.tap(find.text('Fijar versión'));
      await tester.pumpAndSettle();
      expect(registro.single.fijado!.versionOrigen, 4);
      expect(registro.single.fijado!.elementos.length, 3);
      expect(find.textContaining('Versión fijada'), findsOneWidget);
      expect(
          find.text('Los cambios nuevos del escenario no afectan este evento.'),
          findsOneWidget);
      await tester.scrollUntilVisible(find.text('Volver al vivo'), 200,
          scrollable: find.byType(Scrollable).first);
      await tester.tap(find.text('Volver al vivo'));
      await tester.pumpAndSettle();
      expect(registro.last.fijado, isNull);
      expect(find.text('En vivo: sigue los cambios del escenario.'),
          findsOneWidget);
    });

    testWidgets('duplicar crea otro evento sin fecha y no toca el original',
        (tester) async {
      pantalla(tester);
      final registro = <EventoShow>[];
      await tester
          .pumpWidget(app(hogar(iniciales: [_fiesta], registro: registro)));
      await tester.pumpAndSettle();
      await abrir(tester);
      await tester.tap(find.text('Fiesta'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Duplicar'));
      await tester.pumpAndSettle();
      expect(registro, hasLength(1));
      expect(registro.single.nombre, 'Fiesta (copia)');
      expect(registro.single.fecha, '');
      expect(registro.single.estado, EstadoEvento.preparacion);
      expect(registro.single.id, isNot('f1'));
      expect(find.text('Evento duplicado'), findsOneWidget);
    });

    testWidgets('no pasa del máximo de eventos por sala', (tester) async {
      pantalla(tester);
      final llenos = [
        for (var i = 0; i < kMaxEventos; i++)
          EventoShow(
              id: 'e$i',
              nombre: 'Evento $i',
              fecha: '2027-01-${(i + 1).toString().padLeft(2, '0')}'),
      ];
      await tester.pumpWidget(app(hogar(iniciales: llenos)));
      await tester.pumpAndSettle();
      await abrir(tester);
      await tester.scrollUntilVisible(find.text('Nuevo evento'), 300,
          scrollable: find.byType(Scrollable).first);
      await tester.tap(find.text('Nuevo evento'));
      await tester.pumpAndSettle();
      expect(find.text('Llegaste al máximo de 20 eventos por sala.'),
          findsOneWidget);
    });

    testWidgets('eliminar pide confirmación', (tester) async {
      pantalla(tester);
      await tester.pumpWidget(app(hogar(iniciales: [_fiesta])));
      await tester.pumpAndSettle();
      await abrir(tester);
      await tester.tap(find.text('Fiesta'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Eliminar evento'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Cancelar'));
      await tester.pumpAndSettle();
      expect(find.text('Fiesta'), findsWidgets);
      await tester.tap(find.text('Eliminar evento'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Eliminar'));
      await tester.pumpAndSettle();
      expect(find.textContaining('Todavía no hay eventos'), findsOneWidget);
    });

    testWidgets('si el guardado falla avisa', (tester) async {
      pantalla(tester);
      await tester.pumpWidget(app(hogar(
          iniciales: [_fiesta],
          guardarFalla: (_) async => throw Exception('sin red'))));
      await tester.pumpAndSettle();
      await abrir(tester);
      await tester.tap(find.text('Fiesta'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Guardar'));
      await tester.pumpAndSettle();
      expect(find.text('No se pudo guardar el evento.'), findsOneWidget);
    });

    testWidgets(
        'vincula un grupo del Cronograma y muestra si hay reunión ese día',
        (tester) async {
      pantalla(tester);
      final registro = <EventoShow>[];
      String? consultado;
      await tester.pumpWidget(app(hogar(
        iniciales: [_fiesta],
        registro: registro,
        grupos: [(id: 'g1', nombre: 'Alabanza')],
        hayReunion: (g, f) async {
          consultado = '$g|$f';
          return true;
        },
      )));
      await tester.pumpAndSettle();
      await abrir(tester);
      await tester.tap(find.text('Fiesta'));
      await tester.pumpAndSettle();
      await tester.tap(find.byType(DropdownButtonFormField<String>));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Alabanza').last);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Guardar'));
      await tester.pumpAndSettle();
      expect(registro.single.grupoId, 'g1');
      expect(registro.single.grupoNombre, 'Alabanza');
      expect(consultado, 'g1|2026-12-12');
      expect(find.text('Alabanza: hay reunión ese día'), findsOneWidget);
    });

    testWidgets('sin acceso al Cronograma lo dice sin romper', (tester) async {
      pantalla(tester);
      await tester.pumpWidget(app(hogar(
        soloLectura: true,
        iniciales: [_fiesta.copiar(grupoId: 'g1', grupoNombre: 'Alabanza')],
        hayReunion: (_, __) async => null,
      )));
      await tester.pumpAndSettle();
      await abrir(tester);
      await tester.tap(find.text('Fiesta'));
      await tester.pumpAndSettle();
      expect(find.text('Alabanza: sin fecha o sin acceso al Cronograma'),
          findsOneWidget);
    });

    testWidgets('el Rider del evento usa la versión fijada', (tester) async {
      pantalla(tester);
      final fijado = fijarVersion(_fiesta, _vivo);
      await tester.pumpWidget(app(hogar(
        soloLectura: true,
        iniciales: [fijado],
        vivo: _vivo.conCambios(observaciones: 'Cambió después'),
      )));
      await tester.pumpAndSettle();
      await abrir(tester);
      await tester.tap(find.text('Fiesta'));
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(find.text('Rider PDF'), 200,
          scrollable: find.byType(Scrollable).first);
      await tester.tap(find.text('Rider PDF'));
      await tester.pump();
      await tester.runAsync(() => Future.delayed(const Duration(seconds: 2)));
      await tester.pump();
      expect(find.text('Compartir'), findsOneWidget);
    });

    for (final idioma in ['es', 'en', 'pt', 'fr', 'it']) {
      testWidgets(
          'lista y ficha entran en 320 px con la letra al doble ($idioma)',
          (tester) async {
        pantalla(tester, ancho: 320, alto: 3200);
        final l = _l(idioma);
        await tester.pumpWidget(app(
            hogar(
              iniciales: [
                fijarVersion(
                    _fiesta.copiar(
                        nombre: 'Fiesta de aniversario con un nombre largo',
                        lugar: 'Club Sur de la ciudad, salón principal',
                        notas: 'Llegar a las 17 h para la prueba de sonido',
                        grupoId: 'g1',
                        grupoNombre: 'Grupo de alabanza del domingo'),
                    _vivo),
              ],
              setlist: [
                'Un tema con un título bastante largo',
                'Otro',
                'Tres',
                'Cuatro',
                'Cinco'
              ],
              grupos: [(id: 'g1', nombre: 'Grupo de alabanza del domingo')],
              hayReunion: (_, __) async => true,
            ),
            escala: 2,
            idioma: idioma));
        await tester.pumpAndSettle();
        await tester.tap(find.text(l.eventoBoton));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        await tester.tap(find.textContaining('Fiesta de aniversario'));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
      });
    }

    for (final paleta in AppPalette.todas) {
      for (final brillo in Brightness.values) {
        testWidgets('contraste de Eventos: ${paleta.key} (${brillo.name})',
            (tester) async {
          final semantica = tester.ensureSemantics();
          pantalla(tester, alto: 3000);
          await tester.pumpWidget(app(
              hogar(
                iniciales: [fijarVersion(_fiesta, _vivo)],
                setlist: ['Gloria'],
                grupos: [(id: 'g1', nombre: 'Alabanza')],
              ),
              tema: construirTema(paleta, brillo)));
          await tester.pumpAndSettle();
          await abrir(tester);
          await expectLater(tester, meetsGuideline(textContrastGuideline));
          await tester.tap(find.text('Fiesta'));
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

/// Los eventos "guardados" de cada prueba (clave: la lista inicial).
final Map<List<EventoShow>, List<EventoShow>> _estado = {};
