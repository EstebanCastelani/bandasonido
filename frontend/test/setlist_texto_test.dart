import 'package:appsonido_frontend/main.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('setlistComoTexto', () {
    test('numera los temas y marca el estado', () {
      final t = setlistComoTexto('Setlist\n', [
        {'titulo': 'Uno', 'estado': 'tocado'},
        {'titulo': 'Dos', 'estado': 'pendiente'},
        {'titulo': 'Tres', 'estado': 'pausado'},
      ]);
      expect(t, 'Setlist\n1. [X] Uno\n2. [ ] Dos\n3. [~] Tres\n');
    });

    test('agrega la tonalidad entre paréntesis cuando la hay', () {
      final t = setlistComoTexto('', [
        {'titulo': 'Glorioso día', 'tonalidad': 'G'},
        {'titulo': 'Sin tono', 'tonalidad': '  '},
        {'titulo': 'Menor', 'tonalidad': 'Am'},
      ]);
      expect(
          t, '1. [ ] Glorioso día (G)\n2. [ ] Sin tono\n3. [ ] Menor (Am)\n');
    });

    test('entiende el formato viejo con "completado" y no falla sin título',
        () {
      final t = setlistComoTexto('', [
        {'titulo': 'Viejo', 'completado': true},
        {'completado': false},
      ]);
      expect(t, '1. [X] Viejo\n2. [ ] \n');
    });

    test('una lista vacía deja solo el encabezado', () {
      expect(setlistComoTexto('Setlist\n', []), 'Setlist\n');
    });
  });
}
