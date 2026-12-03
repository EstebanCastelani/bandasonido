// Salas de las fechas del cronograma: el código, quién ve el botón, el rol con
// el que se entra, "Mis próximas fechas" y el ingreso sin escribir el código.
import 'package:appsonido_frontend/l10n/app_localizations.dart';
import 'package:appsonido_frontend/main.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

const persona =
    ColumnaCronograma(id: 'p', nombre: 'Integrante', tipo: TipoColumna.persona);
const canal =
    ColumnaCronograma(id: 'c', nombre: 'Canal', tipo: TipoColumna.canal);
const rol = ColumnaCronograma(id: 'r', nombre: 'Rol', tipo: TipoColumna.texto);
const nota =
    ColumnaCronograma(id: 'n', nombre: 'Nota', tipo: TipoColumna.texto);
const sonido =
    ColumnaCronograma(id: 's', nombre: 'Sonido', tipo: TipoColumna.siNo);
const columnas = [persona, canal, rol, nota, sonido];

ReunionCronograma fecha(List<Map<String, dynamic>> filas,
        {String id = 'r1', String dia = '2026-12-05'}) =>
    ReunionCronograma(
        id: id,
        fecha: dia,
        filas: [for (final v in filas) FilaCronograma(valores: v)]);

GrupoCronograma grupo({bool salas = true}) => GrupoCronograma(
    id: 'g1',
    nombre: 'Alabanza',
    duenoUid: 'd',
    columnas: columnas,
    salasAutomaticas: salas);

Widget conApp(Widget contenido) => MaterialApp(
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
        return contenido;
      }),
    );

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  group('código de la sala', () {
    test('es estable y tiene el formato de los códigos de sala', () {
      final c = codigoDeSalaDeFecha('g1', 'r1');
      expect(c, codigoDeSalaDeFecha('g1', 'r1'));
      expect(c, matches(RegExp(r'^[23456789ABCDEFGHJKMNPQRSTUVWXYZ]{8}$')));
    });

    test('cada fecha y cada grupo tienen el suyo', () {
      final codigos = {
        for (var g = 0; g < 5; g++)
          for (var r = 0; r < 40; r++) codigoDeSalaDeFecha('g$g', 'r$r')
      };
      expect(codigos.length, 200);
    });
  });

  group('quién ve la sala', () {
    final r = fecha([
      {'p': 'ana'}
    ]);

    test('apagado no la ve nadie', () {
      expect(
          ofreceSalaDeFecha(grupo(salas: false), r,
              puedeEditar: true, miIntegrante: 'ana'),
          isFalse);
    });

    test('encendido: quien figura y quien edita', () {
      bool ve({bool edita = false, String? yo}) =>
          ofreceSalaDeFecha(grupo(), r, puedeEditar: edita, miIntegrante: yo);
      expect(ve(yo: 'ana'), isTrue);
      expect(ve(edita: true), isTrue);
      expect(ve(yo: 'beto'), isFalse);
      expect(ve(), isFalse);
    });

    test('el dato se lee del grupo y viene apagado', () {
      expect(GrupoCronograma.deDatos('x', {}).salasAutomaticas, isFalse);
      expect(
          GrupoCronograma.deDatos('x', {'salasAutomaticas': true})
              .salasAutomaticas,
          isTrue);
    });
  });

  group('rol con el que se entra', () {
    String de(Map<String, dynamic> v) =>
        rolEnFecha(fecha([v]), columnas, 'ana');

    test('instrumento del canal, o el texto de la columna Rol', () {
      expect(
          de({
            'p': 'ana',
            'c': [
              {'n': 5, 'e': 'Guitarra'}
            ]
          }),
          'Guitarra');
      expect(de({'p': 'ana', 'r': 'Corista'}), 'Corista');
    });

    test('quien figura en sonido entra como sonidista', () {
      expect(de({'p': 'ana', 'r': 'Sonido'}), 'Sonidista');
      expect(de({'p': 'ana', 's': true}), 'Sonidista');
    });

    test('sin función es músico, y una nota no es un rol', () {
      expect(de({'p': 'ana', 'n': 'Llegar temprano'}), 'Músico');
    });

    test('quien no figura no recibe rol', () {
      expect(de({'p': 'beto', 'r': 'Sonido'}), '');
    });

    test('anotados sin repetir', () {
      final r = fecha([
        {'p': 'ana'},
        {'p': 'beto'},
        {'p': 'ana'},
        {'p': 'borrado'},
      ]);
      expect(anotadosEnFecha(r, columnas, {'ana': 'Ana', 'beto': 'Beto'}),
          ['Ana', 'Beto']);
    });

    test('días hasta la fecha, por calendario', () {
      expect(diasHasta(DateTime(2026, 12, 5), DateTime(2026, 12, 5, 23)), 0);
      expect(diasHasta(DateTime(2026, 12, 6), DateTime(2026, 12, 5, 23)), 1);
    });
  });

  testWidgets('"Mis próximas fechas" muestra cuándo, el rol y el botón',
      (tester) async {
    tester.view.physicalSize = const Size(360, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(conApp(Scaffold(
        body: SingleChildScrollView(
            child: ProximasFechas(hoy: DateTime(2026, 12, 3), fechas: [
      ProximaFecha(
          grupo: grupo(),
          reunion: fecha([
            {'p': 'ana', 'r': 'Corista'}
          ]),
          miIntegrante: 'ana',
          nombres: const {'ana': 'Ana'}),
    ])))));
    await tester.pumpAndSettle();
    expect(find.text('Mis próximas fechas'), findsOneWidget);
    expect(find.text('En 2 días'), findsOneWidget);
    expect(find.textContaining('Alabanza · Corista'), findsOneWidget);
    expect(find.text('Entrar a la sala'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('entrar desde una fecha no pide el código y trae nombre y rol',
      (tester) async {
    await tester.pumpWidget(conApp(const UnirmeSalaScreen(
        codigoInicial: 'ABCD2345',
        fecha: SalaDeFecha(
            codigo: 'ABCD2345',
            titulo: 'sáb, 5 dic',
            subtitulo: 'Alabanza',
            anotados: ['Ana', 'Beto'],
            nombre: 'Ana',
            rol: 'Corista'))));
    await tester.pumpAndSettle();
    expect(find.text('sáb, 5 dic'), findsOneWidget);
    expect(find.text('Anotados para esta fecha'), findsOneWidget);
    expect(find.text('Ana, Beto'), findsOneWidget);
    expect(find.text('Ana'), findsOneWidget);
    expect(find.text('Corista'), findsOneWidget);
    expect(find.text('Entrar a la sala'), findsOneWidget);
    expect(find.textContaining('Código de sala'), findsNothing);
  });
}
