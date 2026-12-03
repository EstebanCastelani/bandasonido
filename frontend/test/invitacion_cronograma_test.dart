// Invitación por enlace a un cronograma: el enlace, a quién de la lista
// corresponde un pedido, lo que ve quien abre el enlace y la aprobación.
import 'package:appsonido_frontend/l10n/app_localizations.dart';
import 'package:appsonido_frontend/main.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

Widget conApp(Widget contenido, {String idioma = 'es', double letra = 1}) =>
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
              .copyWith(textScaler: TextScaler.linear(letra)),
          child: child!),
      home: Builder(builder: (context) {
        L10n.t = AppLocalizations.of(context);
        return contenido;
      }),
    );

const puedePedir = DatosDeInvitacion(EstadoInvitacion.puedePedir,
    grupoId: 'g1',
    nombreGrupo: 'Alabanza',
    correo: 'nadia@ejemplo.com',
    nombre: 'Nadia');

const integrantes = [
  IntegranteGrupo(id: 'a', nombre: 'Nadia'),
  IntegranteGrupo(id: 'b', nombre: 'Beto', correo: 'beto@ejemplo.com'),
  IntegranteGrupo(id: 'c', nombre: 'Rocío Paz'),
];

SolicitudDeIngreso pedido(String nombre, [String correo = 'x@ejemplo.com']) =>
    SolicitudDeIngreso(id: 'g1_$nombre', nombre: nombre, correo: correo);

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  group('enlace de invitación', () {
    test('se arma y se vuelve a leer', () {
      final c = generarCodigoInvitacion();
      expect(c, matches(RegExp(r'^[A-Za-z0-9]{20}$')));
      expect(codigoDeInvitacionDesdeUri(Uri.parse(enlaceDeInvitacion(c))), c);
      expect(generarCodigoInvitacion(), isNot(c));
    });

    test('solo se acepta un enlace de /unirse con código entero', () {
      const c = 'abcdefghij0123456789';
      String? de(String u) => codigoDeInvitacionDesdeUri(Uri.parse(u));
      expect(de('https://x.dev/unirse?i=$c'), c);
      expect(de('https://x.dev/?i=$c'), isNull);
      expect(de('https://x.dev/privacidad?i=$c'), isNull);
      expect(de('https://x.dev/unirse?i=corto'), isNull);
      expect(de('https://x.dev/unirse?i=${c.substring(1)}/'), isNull);
      expect(de('https://x.dev/unirse'), isNull);
    });
  });

  group('a quién de la lista corresponde', () {
    String? de(String nombre, [String correo = 'x@ejemplo.com']) =>
        integranteSugerido(pedido(nombre, correo), integrantes)?.id;

    test('por correo antes que por nombre', () {
      expect(de('Nadia', 'beto@ejemplo.com'), 'b');
    });
    test('por nombre sin importar tildes ni mayúsculas', () {
      expect(de('nadia'), 'a');
      expect(de('Rocio Paz'), 'c');
      expect(de('Rocío'), 'c');
    });
    test('no propone a quien ya tiene otro correo', () {
      expect(de('Beto'), isNull);
      expect(de('Zoe'), isNull);
    });
  });

  testWidgets('pedir unirme: correo fijo, nombre cargado y confirmación',
      (tester) async {
    String? enviado;
    await tester.pumpWidget(conApp(InvitacionScreen(
        codigo: 'c',
        consultar: () async => puedePedir,
        pedir: (g, n) async => enviado = '$g $n')));
    await tester.pumpAndSettle();
    expect(find.text('Te invitaron al cronograma «Alabanza».'), findsOneWidget);
    expect(find.text('nadia@ejemplo.com'), findsOneWidget);
    expect(find.text('Nadia'), findsOneWidget);
    await tester.tap(find.text('Pedir unirme'));
    await tester.pumpAndSettle();
    expect(enviado, 'g1 Nadia');
    expect(find.textContaining('Solicitud enviada'), findsOneWidget);
  });

  testWidgets('sin cuenta o con la invitación apagada se explica',
      (tester) async {
    for (final (estado, texto) in [
      (EstadoInvitacion.sinCuenta, 'Iniciar sesión o crear cuenta'),
      (EstadoInvitacion.inactiva, 'Esta invitación ya no está activa'),
      (EstadoInvitacion.yaEsParte, 'Abrir cronograma'),
    ]) {
      await tester.pumpWidget(conApp(InvitacionScreen(
          key: ValueKey(estado),
          codigo: 'c',
          consultar: () async => DatosDeInvitacion(estado))));
      await tester.pumpAndSettle();
      expect(find.textContaining(texto), findsOneWidget);
    }
  });

  testWidgets('la invitación queda pendiente hasta resolverse', (tester) async {
    await InvitacionPendiente.guardar('c');
    await tester.pumpWidget(conApp(InvitacionScreen(
        codigo: 'c',
        consultar: () async =>
            const DatosDeInvitacion(EstadoInvitacion.sinCuenta))));
    await tester.pumpAndSettle();
    await tester.pumpWidget(const SizedBox());
    expect(await InvitacionPendiente.leer(), 'c');
    await tester.pumpWidget(conApp(
        InvitacionScreen(codigo: 'c', consultar: () async => puedePedir)));
    await tester.pumpAndSettle();
    await tester.pumpWidget(const SizedBox());
    await tester.pump();
    expect(await InvitacionPendiente.leer(), isNull);
  });

  testWidgets('aprobar usa el integrante sugerido y se puede cambiar',
      (tester) async {
    final aprobados = <String?>[];
    await tester.pumpWidget(conApp(Scaffold(
        body: SingleChildScrollView(
            child: SolicitudesDeIngresoLista(
                solicitudes: [pedido('Nadia')],
                integrantes: integrantes,
                aprobar: (s, i) async => aprobados.add(i?.id),
                rechazar: (s) async {})))));
    expect(find.text('Solicitudes para unirse (1)'), findsOneWidget);
    await tester.tap(find.text('Aprobar'));
    await tester.pumpAndSettle();
    await tester.tap(find.byType(DropdownButton<String>));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Integrante nuevo').last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Aprobar'));
    await tester.pumpAndSettle();
    expect(aprobados, ['a', null]);
  });

  for (final idioma in ['es', 'en', 'pt', 'it', 'fr']) {
    testWidgets('entran en 320 px con la letra al doble ($idioma)',
        (tester) async {
      tester.view.physicalSize = const Size(320, 700);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(conApp(
          InvitacionScreen(codigo: 'c', consultar: () async => puedePedir),
          idioma: idioma,
          letra: 2));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(conApp(
          Scaffold(
              body: SingleChildScrollView(
                  child: SolicitudesDeIngresoLista(
                      solicitudes: [
                pedido('Nadia Fernández de la Torre',
                    'nadia.fernandez.delatorre@ejemplo.com')
              ],
                      integrantes: integrantes,
                      aprobar: (s, i) async {},
                      rechazar: (s) async {}))),
          idioma: idioma,
          letra: 2));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    });
  }
}
