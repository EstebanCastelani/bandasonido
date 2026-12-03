// Contrato entre la app y firestore.rules: lo que la app escribe (con sus
// propias funciones de guardado) queda en rules-tests/contrato-app.json, y las
// pruebas de reglas comprueban que las reglas lo aceptan. Las pruebas con un
// almacén simulado no detectan un campo que falta o que las reglas rechazan.
//
// Si cambia lo que se guarda, regenerar el archivo:
//   flutter test test/escenario_contrato_test.dart --dart-define=ACTUALIZAR_CONTRATO=true
// y correr `npm test` en rules-tests/.
import 'dart:convert';
import 'dart:io';

import 'package:appsonido_frontend/escenario.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';

const _ruta = '../rules-tests/contrato-app.json';

Object? _plano(Object? v) {
  if (v is FieldValue) return '__ahora__';
  if (v is Timestamp) return '__fecha__';
  if (v is Map) return {for (final e in v.entries) e.key: _plano(e.value)};
  if (v is List) return [for (final x in v) _plano(x)];
  return v;
}

Map<String, Object?> _contrato() {
  const elementos = [
    ElementoEscenario(
        id: 'vz',
        tipo: TipoElemento.voz,
        x: 100,
        y: 200,
        nombre: 'Voz',
        integrante: 'Ana',
        canal: 1,
        conexion: 'XLR',
        notas: 'n'),
    ElementoEscenario(id: 'm1', tipo: TipoElemento.monitor, x: 900, y: 900),
  ];
  const entradas = [
    EntradaEscenario(
        id: 'c1',
        canal: 1,
        fuente: 'Voz',
        elementoId: 'vz',
        microfono: 'SM58',
        di: true,
        soporte: SoporteMicro.boom),
    EntradaEscenario(id: 'c2', fuente: 'Sin canal'),
  ];
  const escenario = Escenario(
      nombre: 'Escenario',
      duenoUid: 'u1',
      version: 2,
      elementos: elementos,
      entradas: entradas,
      observaciones: 'Dos monitores');
  final ahora = DateTime.utc(2026, 12, 2, 20);
  final completo = fijarVersion(
      EventoShow(
        id: 'ev1',
        nombre: 'Fiesta',
        fecha: '2026-12-12',
        hora: '21:00',
        lugar: 'Club',
        notas: 'Notas',
        estado: EstadoEvento.realizado,
        grupoId: 'g1',
        grupoNombre: 'Grupo',
        bloques: const [
          BloqueShow(id: 'b1', tipo: TipoBloque.set, nombre: 'Set 1')
        ],
        observacionesPost: 'Bien',
        reloj: RelojShow(
            estado: EstadoReloj.corriendo, base: ahora, acumuladoMs: 1000),
      ),
      escenario);
  // Como vuelve del servidor: la versión fijada ya tiene fecha.
  final reguardado = completo.copiar(
      fijado: FijadoEvento(
          nombre: 'Escenario',
          elementos: elementos,
          entradas: entradas,
          observaciones: '',
          versionOrigen: 2,
          fijadoEn: ahora),
      reloj: const RelojShow(estado: EstadoReloj.pausado, acumuladoMs: 5000));
  return {
    'escenarioNuevo': _plano(EscenarioService.datosParaGuardar(
        const Escenario(nombre: 'Escenario', duenoUid: 'u1', version: 1))),
    'escenarioCompleto': _plano(EscenarioService.datosParaGuardar(escenario)),
    'nota': _plano(EscenarioService.datosNota('Falta una pinza')),
    'monitoreoCompleto': _plano(EscenarioService.datosMonitoreo(
        const PrefMonitoreo(
            id: 'u1',
            nombre: 'Ana',
            monitorId: 'm1',
            niveles: {'vz': NivelMonitor.mas, kFuenteClick: NivelMonitor.nada},
            nota: 'Más grave'))),
    'monitoreoVacio':
        _plano(EscenarioService.datosMonitoreo(const PrefMonitoreo(id: 'u1'))),
    'eventoNuevo': _plano(EscenarioService.datosEvento(
        const EventoShow(id: 'ev1', nombre: 'Nuevo'), 'u1')),
    'eventoCompleto': _plano(EscenarioService.datosEvento(completo, 'u1')),
    'eventoReguardado': _plano(EscenarioService.datosEvento(reguardado, 'u1')),
    'eventoDuplicado': _plano(EscenarioService.datosEvento(
        duplicarEvento(reguardado, 'ev2', 'Fiesta (copia)'), 'u1')),
  };
}

void main() {
  test('lo que la app guarda coincide con rules-tests/contrato-app.json', () {
    final actual =
        '${const JsonEncoder.withIndent('  ').convert(_contrato())}\n';
    final archivo = File(_ruta);
    if (const bool.fromEnvironment('ACTUALIZAR_CONTRATO')) {
      archivo.writeAsStringSync(actual);
    }
    expect(archivo.existsSync(), isTrue, reason: 'falta $_ruta: regenerarlo');
    expect(archivo.readAsStringSync().replaceAll('\r\n', '\n'), actual,
        reason: 'lo que guarda la app cambió: regenerar el contrato y correr '
            'las pruebas de reglas');
  });
}
