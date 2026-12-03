// Qué pestañas de la sala se ven: el Escenario viene desactivado.
import 'package:appsonido_frontend/main.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

const _todas = PestanaSala.values;

void main() {
  test('sin haber elegido nada se ve todo menos el Escenario', () async {
    SharedPreferences.setMockInitialValues({});
    for (final pantalla in ['musico', 'sonidista']) {
      final ve = await PestanasSalaService.cargar(pantalla, _todas);
      expect(ve, isNot(contains(PestanaSala.escenario)));
      expect(ve.length, _todas.length - 1);
    }
  });

  test('quien lo activa lo conserva, y solo en esa pantalla', () async {
    SharedPreferences.setMockInitialValues({});
    await PestanasSalaService.guardar('sonidista', _todas);
    expect(await PestanasSalaService.cargar('sonidista', _todas),
        contains(PestanaSala.escenario));
    expect(await PestanasSalaService.cargar('musico', _todas),
        isNot(contains(PestanaSala.escenario)));
  });

  test('una elección guardada se respeta', () async {
    SharedPreferences.setMockInitialValues({
      'pestanas_sala_musico': ['escenario']
    });
    expect(await PestanasSalaService.cargar('musico', _todas),
        [PestanaSala.escenario]);
  });

  test('si lo guardado ya no sirve, vuelve a lo de siempre', () async {
    SharedPreferences.setMockInitialValues({
      'pestanas_sala_musico': ['pestaña-que-no-existe']
    });
    expect(await PestanasSalaService.cargar('musico', _todas),
        PestanasSalaService.porDefecto(_todas));
  });
}
