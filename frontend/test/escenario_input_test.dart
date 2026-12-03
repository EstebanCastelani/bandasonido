// Etapa 5 del módulo Escenario: la Input List (lógica pura).
import 'dart:math';

import 'package:appsonido_frontend/escenario.dart';
import 'package:appsonido_frontend/l10n/app_localizations_es.dart';
import 'package:flutter_test/flutter_test.dart';

final l = AppLocalizationsEs();

ElementoEscenario _el(String id, TipoElemento tipo,
        {int x = 500,
        int y = 500,
        String integrante = '',
        String nombre = ''}) =>
    ElementoEscenario(
        id: id, tipo: tipo, x: x, y: y, integrante: integrante, nombre: nombre);

EntradaEscenario _en(String id,
        {int? canal,
        String fuente = 'Fuente',
        String elementoId = '',
        String microfono = 'SM58',
        bool di = false}) =>
    EntradaEscenario(
        id: id,
        canal: canal,
        fuente: fuente,
        elementoId: elementoId,
        microfono: microfono,
        di: di);

List<int?> _canales(List<EntradaEscenario> es) => [for (final e in es) e.canal];
List<String> _ids(List<EntradaEscenario> es) => [for (final e in es) e.id];

void main() {
  group('entrada: lectura defensiva', () {
    test('una entrada válida se lee y se vuelve a escribir igual', () {
      final e = EntradaEscenario.deMapa({
        'id': 'abc12345',
        'canal': 4,
        'fuente': 'Bombo',
        'elementoId': 'bat00001',
        'integrante': 'Beto',
        'microfono': 'Beta 52',
        'di': false,
        'soporte': 'pieBajo',
        'notas': 'con cinta',
      })!;
      expect(e.soporte, SoporteMicro.pieBajo);
      expect(e.canal, 4);
      expect(EntradaEscenario.deMapa(e.aMapa())!.aMapa(), e.aMapa());
    });

    test('se descarta lo que no tiene id y se limpia lo raro', () {
      expect(EntradaEscenario.deMapa({'canal': 1}), isNull);
      expect(EntradaEscenario.deMapa({'id': ''}), isNull);
      expect(EntradaEscenario.deMapa('texto'), isNull);
      final e = EntradaEscenario.deMapa({
        'id': 'a',
        'canal': 500,
        'fuente': 'f' * 100,
        'microfono': 'm' * 100,
        'integrante': 'i' * 100,
        'notas': 'n' * 500,
        'soporte': 'inventado',
        'elementoId': 'x' * 50,
        'di': 'si',
      })!;
      expect(e.canal, isNull);
      expect(e.fuente.length, kMaxFuente);
      expect(e.microfono.length, kMaxMicrofono);
      expect(e.notas.length, kMaxNotasEntrada);
      expect(e.soporte, SoporteMicro.ninguno);
      expect(e.elementoId, '');
      expect(e.di, isFalse);
    });

    test(
        'el documento sin entradas da una lista vacía; con entradas respeta el tope y los repetidos',
        () {
      expect(Escenario.deDatos({'duenoUid': 'u', 'version': 1})!.entradas,
          isEmpty);
      final e = Escenario.deDatos({
        'duenoUid': 'u',
        'version': 1,
        'entradas': [
          for (var i = 0; i < 100; i++) {'id': 'e$i', 'canal': 1},
          {'id': 'e0'},
          'basura',
        ],
      })!;
      expect(e.entradas.length, kMaxEntradas);
      expect(e.entradas.map((x) => x.id).toSet().length, kMaxEntradas);
    });

    test('las entradas viajan en conCambios', () {
      const base = Escenario(nombre: 'E', duenoUid: 'u', version: 1);
      final nuevo = base.conCambios(entradas: [_en('a')]);
      expect(nuevo.entradas.length, 1);
      expect(nuevo.conCambios(version: 2).entradas.length, 1);
    });
  });

  group('sugerirEntradas', () {
    final banda = [
      _el('vz', TipoElemento.voz, x: 500, integrante: 'Valeria'),
      _el('gt', TipoElemento.guitarra, x: 200),
      _el('bj', TipoElemento.bajo, x: 800),
      _el('tc', TipoElemento.teclado, x: 300),
      _el('bt', TipoElemento.bateria, x: 500),
      _el('mo', TipoElemento.monitor, x: 100),
    ];

    test(
        'arma la lista en el orden de una consola y vincula cada canal a su elemento',
        () {
      final r = sugerirEntradas(banda, [], l, Random(1));
      expect([
        for (final e in r) e.fuente
      ], [
        'Bombo', 'Caja', 'Tom 1', 'Tom 2', 'Overhead L', 'Overhead R', //
        'Bajo', 'Guitarra', 'Teclado L', 'Teclado R', 'Voz',
      ]);
      expect(_canales(r), [1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11]);
      expect(r.take(6).every((e) => e.elementoId == 'bt'), isTrue);
      expect(r.firstWhere((e) => e.fuente == 'Voz').elementoId, 'vz');
      expect(r.firstWhere((e) => e.fuente == 'Voz').integrante, 'Valeria');
    });

    test('los monitores no suman canales de entrada', () {
      final r = sugerirEntradas([_el('mo', TipoElemento.monitor)], [], l);
      expect(r, isEmpty);
    });

    test('sugiere caja directa y soporte según el instrumento', () {
      final r = sugerirEntradas(banda, [], l, Random(2));
      EntradaEscenario por(String f) => r.firstWhere((e) => e.fuente == f);
      expect(por('Bajo').di, isTrue);
      expect(por('Teclado L').di, isTrue);
      expect(por('Voz').di, isFalse);
      expect(por('Voz').soporte, SoporteMicro.pieAlto);
      expect(por('Overhead L').soporte, SoporteMicro.boom);
      expect(por('Bombo').soporte, SoporteMicro.pieBajo);
    });

    test('el nombre que le puso la banda al elemento pasa a la fuente', () {
      final r = sugerirEntradas(
          [_el('v', TipoElemento.voz, nombre: 'Voz de Ana')], [], l);
      expect(r.single.fuente, 'Voz de Ana');
    });

    test('es idempotente: volver a generar no repite nada', () {
      final una = sugerirEntradas(banda, [], l, Random(3));
      final dos = sugerirEntradas(banda, una, l, Random(4));
      expect(_ids(dos), _ids(una));
    });

    test('nunca toca lo que ya existe, editado a mano o sin elemento', () {
      final existentes = [
        _en('mio', canal: 5, fuente: 'Mi bombo', elementoId: 'bt'),
        _en('huerfano',
            canal: 9, fuente: 'Vieja flauta', elementoId: 'borrado'),
        _en('suelto', canal: 3, fuente: 'Extra'),
      ];
      final r = sugerirEntradas(banda, existentes, l, Random(5));
      // La batería ya tiene un canal: no se le agregan los de la plantilla.
      expect(r.where((e) => e.elementoId == 'bt').length, 1);
      expect(r.firstWhere((e) => e.id == 'mio').fuente, 'Mi bombo');
      expect(r.any((e) => e.id == 'huerfano'), isTrue);
      expect(r.any((e) => e.id == 'suelto'), isTrue);
      // Los nuevos siguen después del último número usado.
      final nuevos = r.skip(existentes.length).toList();
      expect(nuevos.first.canal, 10);
      expect(_canales(nuevos), [10, 11, 12, 13, 14]);
    });

    test('un elemento nuevo en el plano suma solo sus canales', () {
      final una = sugerirEntradas(banda, [], l, Random(6));
      final conOtraGuitarra = [
        ...banda,
        _el('gt2', TipoElemento.guitarra, x: 900)
      ];
      final dos = sugerirEntradas(conOtraGuitarra, una, l, Random(7));
      expect(dos.length, una.length + 1);
      expect(dos.last.elementoId, 'gt2');
      expect(dos.last.canal, 12);
    });

    test('varios del mismo tipo salen de izquierda a derecha', () {
      final r = sugerirEntradas([
        _el('d', TipoElemento.guitarra, x: 800, nombre: 'Derecha'),
        _el('i', TipoElemento.guitarra, x: 100, nombre: 'Izquierda'),
      ], [], l, Random(8));
      expect([for (final e in r) e.fuente], ['Izquierda', 'Derecha']);
    });

    test('se detiene en el tope de canales', () {
      final muchas = [
        for (var i = 0; i < 12; i++) _el('b$i', TipoElemento.bateria, x: i * 50)
      ];
      final r = sugerirEntradas(muchas, [], l, Random(9));
      expect(r.length, kMaxEntradas);
      expect(r.map((e) => e.id).toSet().length, kMaxEntradas);
      expect(r.map((e) => e.canal!).reduce(max), lessThanOrEqualTo(kMaxCanal));
    });
  });

  group('orden y movimiento', () {
    test('se ordena por canal y los que no tienen van al final, estable', () {
      final o = entradasOrdenadas([
        _en('sin1'),
        _en('c5', canal: 5),
        _en('sin2'),
        _en('c2', canal: 2),
        _en('c5b', canal: 5),
      ]);
      expect(_ids(o), ['c2', 'c5', 'c5b', 'sin1', 'sin2']);
    });

    test('subir y bajar intercambian el número con el vecino', () {
      final lista = [
        _en('a', canal: 1),
        _en('b', canal: 2),
        _en('c', canal: 3)
      ];
      final baja = moverEntrada(lista, 'a', 1);
      expect(_canales(baja), [2, 1, 3]);
      final sube = moverEntrada(lista, 'c', -1);
      expect(_canales(sube), [1, 3, 2]);
    });

    test('conserva los huecos que dejó el sonidista', () {
      final lista = [_en('a', canal: 3), _en('b', canal: 7)];
      expect(_canales(moverEntrada(lista, 'a', 1)), [7, 3]);
    });

    test('en el borde, o con un canal que no existe, no cambia nada', () {
      final lista = [_en('a', canal: 1), _en('b', canal: 2)];
      expect(identical(moverEntrada(lista, 'a', -1), lista), isTrue);
      expect(identical(moverEntrada(lista, 'b', 1), lista), isTrue);
      expect(identical(moverEntrada(lista, 'zzz', 1), lista), isTrue);
    });

    test('con el mismo número no hay nada que intercambiar', () {
      final lista = [_en('a', canal: 2), _en('b', canal: 2)];
      expect(identical(moverEntrada(lista, 'a', 1), lista), isTrue);
    });

    test('mover no modifica la lista original', () {
      final lista = [_en('a', canal: 1), _en('b', canal: 2)];
      moverEntrada(lista, 'a', 1);
      expect(_canales(lista), [1, 2]);
    });
  });

  group('canales nuevos', () {
    test('el primer número libre', () {
      expect(canalLibre([]), 1);
      expect(canalLibre([_en('a', canal: 1), _en('b', canal: 3)]), 2);
      expect(canalLibre([_en('a'), _en('b', canal: 2)]), 1);
    });

    test('si están los 99 usados no queda ninguno', () {
      final todos = [for (var i = 1; i <= kMaxCanal; i++) _en('e$i', canal: i)];
      expect(canalLibre(todos), isNull);
    });

    test('un canal a mano lleva el número libre, un id único y sin elemento',
        () {
      final lista = [_en('a', canal: 1), _en('b', canal: 2)];
      final n = entradaNueva(lista, l, Random(1));
      expect(n.canal, 3);
      expect(n.elementoId, '');
      expect(n.fuente, 'Canal nuevo');
      expect(lista.any((e) => e.id == n.id), isFalse);
    });
  });

  group('controles', () {
    test('detecta los números repetidos', () {
      final lista = [
        _en('a', canal: 1),
        _en('b', canal: 2),
        _en('c', canal: 2),
        _en('d'),
        _en('e'),
      ];
      expect(idsConCanalRepetido(lista), {'b', 'c'});
      expect(idsConCanalRepetido([_en('a', canal: 1)]), isEmpty);
    });

    test('un canal está incompleto si falta la fuente, o el micrófono y la DI',
        () {
      expect(entradaIncompleta(_en('a', canal: 1)), isFalse);
      expect(entradaIncompleta(_en('a', fuente: '')), isTrue);
      expect(entradaIncompleta(_en('a', microfono: '')), isTrue);
      expect(entradaIncompleta(_en('a', microfono: '', di: true)), isFalse);
    });

    test('un canal sin elemento: vinculado a uno que ya no está', () {
      final ids = {'x', 'y'};
      expect(entradaSinElemento(_en('a', elementoId: 'z'), ids), isTrue);
      expect(entradaSinElemento(_en('a', elementoId: 'x'), ids), isFalse);
      expect(entradaSinElemento(_en('a'), ids), isFalse);
    });

    test('el resumen cuenta cada problema', () {
      final r = resumenDeInput([
        _en('a', canal: 1, elementoId: 'x'),
        _en('b', canal: 1, microfono: ''),
        _en('c', canal: 2, elementoId: 'viejo'),
      ], [
        _el('x', TipoElemento.voz)
      ]);
      expect(r.total, 3);
      expect(r.repetidos, 2);
      expect(r.incompletos, 1);
      expect(r.sinElemento, 1);
      expect(r.todoBien, isFalse);
      expect(
          resumenDeInput([_en('a', canal: 1, elementoId: 'x')],
              [_el('x', TipoElemento.voz)]).todoBien,
          isTrue);
    });
  });

  group('elementos sin canal con Input List', () {
    test('un canal de la lista le da canal a su elemento', () {
      final elementos = [
        _el('a', TipoElemento.voz),
        _el('b', TipoElemento.bajo),
        _el('m', TipoElemento.monitor),
      ];
      expect(idsSinCanal(elementos, []), {'a', 'b'});
      expect(
          idsSinCanal(elementos, [_en('e', canal: 4, elementoId: 'a')]), {'b'});
      // Un canal sin número no cuenta.
      expect(idsSinCanal(elementos, [_en('e', elementoId: 'a')]), {'a', 'b'});
    });

    test('el canal anotado en la ficha del elemento también cuenta', () {
      final elementos = [
        const ElementoEscenario(
            id: 'a', tipo: TipoElemento.voz, x: 1, y: 1, canal: 3),
        _el('b', TipoElemento.bajo),
      ];
      expect(idsSinCanal(elementos, []), {'b'});
      expect(resumenDe(elementos, []).sinCanal, 1);
      expect(
          resumenDe(elementos, [_en('e', canal: 1, elementoId: 'b')]).sinCanal,
          0);
    });
  });
}
