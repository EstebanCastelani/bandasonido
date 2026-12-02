// Los 5 idiomas (es, en, pt, fr, it) tienen que tener los mismos textos, con
// los mismos datos variables ({correo}, {n}...), sin vacíos ni llaves sueltas.
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

const _idiomas = ['es', 'en', 'pt', 'fr', 'it'];

Map<String, dynamic> _cargar(String idioma) =>
    jsonDecode(File('lib/l10n/app_$idioma.arb').readAsStringSync())
        as Map<String, dynamic>;

/// Solo los textos (las entradas que empiezan con @ son metadatos).
Map<String, String> _textos(String idioma) => {
      for (final e in _cargar(idioma).entries)
        if (!e.key.startsWith('@') && e.value is String)
          e.key: e.value as String,
    };

Set<String> _variables(String texto) => {
      for (final m in RegExp(r'\{(\w+)\}').allMatches(texto)) m.group(1)!,
    };

void main() {
  final es = _textos('es');

  for (final idioma in _idiomas.where((i) => i != 'es')) {
    group('traducción $idioma', () {
      final t = _textos(idioma);

      test('tiene todos los textos del español y ninguno de más', () {
        expect(es.keys.toSet().difference(t.keys.toSet()), isEmpty,
            reason: 'faltan en $idioma');
        expect(t.keys.toSet().difference(es.keys.toSet()), isEmpty,
            reason: 'sobran en $idioma');
      });

      test('usa las mismas variables que el español', () {
        final distintos = <String>[
          for (final k in es.keys)
            if (t.containsKey(k) &&
                !_variables(es[k]!).containsAll(_variables(t[k]!)) |
                    !_variables(t[k]!).containsAll(_variables(es[k]!)))
              k,
        ];
        expect(distintos, isEmpty);
      });

      test('no tiene textos vacíos', () {
        expect([
          for (final e in t.entries)
            if (e.value.trim().isEmpty) e.key
        ], isEmpty);
      });
    });
  }

  test('el español no tiene textos vacíos ni llaves sin cerrar', () {
    final mal = <String>[
      for (final e in es.entries)
        if (e.value.trim().isEmpty ||
            '{'.allMatches(e.value).length != '}'.allMatches(e.value).length)
          e.key,
    ];
    expect(mal, isEmpty);
  });
}
