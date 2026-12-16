import 'dart:convert';

import 'package:appsonido_frontend/l10n/app_localizations.dart';
import 'package:appsonido_frontend/main.dart';
import 'package:flutter/widgets.dart' show Locale;
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';

ReunionCronograma fecha(String id, String dia,
        {List<String> personas = const [], CambioFecha? cambio}) =>
    ReunionCronograma(
      id: id,
      fecha: dia,
      cambio: cambio,
      filas: [
        for (final p in personas) FilaCronograma(valores: {'col': p})
      ],
    );

void main() {
  const cambio = CambioFecha(id: 7, porUid: 'lider', sumados: ['sofi']);
  final hoy = DateTime(2027, 1, 5);

  List<String> sinVer(List<ReunionCronograma> rs,
          {String? yo = 'ana',
          String uid = 'u-ana',
          Set<String> vistos = const {}}) =>
      [
        for (final r in cambiosSinVer(rs,
            colPersona: 'col',
            miIntegrante: yo,
            miUid: uid,
            vistos: vistos,
            hoy: hoy))
          r.id
      ];

  test('el cambio se resalta solo a quienes están en esa fecha', () {
    final rs = [
      fecha('r1', '2027-01-10', personas: ['ana', 'sofi'], cambio: cambio),
      fecha('r2', '2027-01-17', personas: ['leo'], cambio: cambio),
      fecha('r3', '2027-01-24', personas: ['ana']),
    ];
    expect(sinVer(rs), ['r1']);
    expect(sinVer(rs, yo: null), isEmpty);
  });

  test('una sola vez, no a quien lo hizo ni en fechas pasadas', () {
    final rs = [
      fecha('r1', '2027-01-10', personas: ['ana'], cambio: cambio),
      fecha('viejo', '2027-01-03', personas: ['ana'], cambio: cambio),
    ];
    expect(sinVer(rs, vistos: {'r1:7'}), isEmpty);
    expect(sinVer(rs, uid: 'lider'), isEmpty);
    expect(sinVer(rs, vistos: {'r1:6'}), ['r1']);
  });

  test('la fecha del aviso tocado se muestra aunque ya se haya visto', () {
    final rs = [
      fecha('r1', '2027-01-10', personas: ['ana'], cambio: cambio),
      fecha('r2', '2027-01-17', personas: ['leo'], cambio: cambio),
    ];
    List<String> alTocar(String id) => [
          for (final r in cambiosSinVer(rs,
              colPersona: 'col',
              miIntegrante: 'ana',
              miUid: 'u-ana',
              vistos: {'r1:7'},
              hoy: hoy,
              pedida: id))
            r.id
        ];
    expect(alTocar('r1'), ['r1']);
    // Aunque se pida, no se le muestra a quien no está en esa fecha.
    expect(alTocar('r2'), isEmpty);
  });

  test('el cambio va y vuelve de la base', () {
    final r = ReunionCronograma.deDatos('r', {
      'fecha': '2027-01-10',
      'cambio': cambio.aMapa(),
    });
    expect(r.cambio!.id, 7);
    expect(r.cambio!.porUid, 'lider');
    expect(r.cambio!.sumados, ['sofi']);
    expect(ReunionCronograma.deDatos('r', {}).cambio, isNull);
    expect(mesDesdeTexto('2027-01'), DateTime(2027, 1, 1));
    expect(mesDesdeTexto(''), isNull);
  });

  test('lo visto queda guardado', () async {
    SharedPreferences.setMockInitialValues({});
    await marcarCambiosVistos(['r1:7']);
    await marcarCambiosVistos(['r1:7', 'r2:8']);
    expect(await leerCambiosVistos(), {'r1:7', 'r2:8'});
  });

  test('pide el aviso al servidor y cuenta a quién no le llegó', () async {
    late http.Request pedido;
    final r = await pedirAvisoDeCronograma(
      grupoId: 'g1',
      tipo: 'listo',
      mes: '2027-01',
      tokenSesion: 'sesion',
      cliente: MockClient((p) async {
        pedido = p;
        return http.Response(
            jsonEncode({
              'enviados': 2,
              'sinApp': ['marcos']
            }),
            200);
      }),
    );
    expect(pedido.url.path, '/avisos/cronograma');
    expect(pedido.headers['Authorization'], 'Bearer sesion');
    expect(jsonDecode(pedido.body),
        {'grupoId': 'g1', 'tipo': 'listo', 'mes': '2027-01'});
    final l = lookupAppLocalizations(const Locale('es'));
    expect(textoDeResultadoAviso(l, r, {'marcos': 'Marcos'}),
        'Aviso enviado a 2 teléfonos. No les llegó a: Marcos.');
    await expectLater(
        pedirAvisoDeCronograma(
            grupoId: 'g1',
            tipo: 'listo',
            mes: '2027-01',
            tokenSesion: 's',
            cliente: MockClient((_) async => http.Response('{}', 429))),
        throwsA(isA<AvisoRechazado>()));
  });
}
