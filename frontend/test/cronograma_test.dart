// Pruebas de la lógica pura del cronograma de grupos (sin Firebase ni pantallas).
// El servicio y las pantallas se prueban a mano en el celular; las reglas de
// seguridad, con el emulador (ver rules-tests/).
import 'package:appsonido_frontend/l10n/app_localizations_es.dart';
import 'package:appsonido_frontend/main.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final l = AppLocalizationsEs();

  group('fechas', () {
    test('fechaIso rellena con ceros', () {
      expect(fechaIso(DateTime(2026, 3, 7)), '2026-03-07');
      expect(fechaIso(DateTime(2026, 11, 21)), '2026-11-21');
    });

    test('fechaDesdeIso lee fechas reales y rechaza las que no existen', () {
      expect(fechaDesdeIso('2026-11-21'), DateTime(2026, 11, 21));
      expect(fechaDesdeIso('2026-02-30'), isNull);
      expect(fechaDesdeIso('2026-13-01'), isNull);
      expect(fechaDesdeIso('21/11/2026'), isNull);
      expect(fechaDesdeIso(''), isNull);
    });

    test('limitesDelMes sirve para consultar por mes, también en diciembre',
        () {
      final nov = limitesDelMes(2026, 11);
      expect(nov.desde, '2026-11-01');
      expect(nov.hasta, '2026-12-01');
      final dic = limitesDelMes(2026, 12);
      expect(dic.desde, '2026-12-01');
      expect(dic.hasta, '2027-01-01');
      // Una fecha cae en el mes si desde <= fecha < hasta (comparando texto).
      expect('2026-11-30'.compareTo(nov.hasta) < 0, isTrue);
      expect('2026-12-01'.compareTo(nov.hasta) < 0, isFalse);
    });
  });

  group('normalizarCorreo', () {
    test('pasa a minúsculas y quita espacios', () {
      expect(normalizarCorreo('  Ana@Gmail.COM '), 'ana@gmail.com');
    });

    test('rechaza lo que no parece un correo', () {
      expect(normalizarCorreo(''), isNull);
      expect(normalizarCorreo('ana'), isNull);
      expect(normalizarCorreo('ana@'), isNull);
      expect(normalizarCorreo('ana@gmail'), isNull);
      expect(normalizarCorreo('a na@gmail.com'), isNull);
      expect(normalizarCorreo('${'a' * 200}@gmail.com'), isNull);
    });
  });

  group('canales', () {
    test('parsearCanales lee números con etiqueta', () {
      expect(parsearCanales('5 guitarra, 6 talkback'), [
        {'n': 5, 'e': 'guitarra'},
        {'n': 6, 'e': 'talkback'},
      ]);
    });

    test('acepta solo el número, separadores varios y espacios de más', () {
      expect(parsearCanales('13'), [
        {'n': 13, 'e': ''}
      ]);
      expect(parsearCanales(' 1 ;  2  voz \n 3'), [
        {'n': 1, 'e': ''},
        {'n': 2, 'e': 'voz'},
        {'n': 3, 'e': ''},
      ]);
    });

    test('ignora lo que no empieza con un número y el canal 0', () {
      expect(parsearCanales('guitarra, 0 nada, x'), isEmpty);
      expect(parsearCanales(''), isEmpty);
    });

    test('formatearCanales es la inversa de parsearCanales', () {
      final v = parsearCanales('5 guitarra, 6 talkback, 16');
      expect(formatearCanales(v), '5 guitarra, 6 talkback, 16');
      expect(formatearCanales(null), '');
      expect(formatearCanales('texto'), '');
    });

    test('numerosDeCanales devuelve solo los números', () {
      expect(numerosDeCanales(parsearCanales('5 a, 6 b')), [5, 6]);
      expect(numerosDeCanales(null), isEmpty);
    });
  });

  group('columnas y plantillas', () {
    test('una columna se guarda y se lee igual', () {
      final c = ColumnaCronograma.nueva('Instrumento', TipoColumna.lista,
          visible: false, opciones: ['Bajo', 'Voz']);
      final otra = ColumnaCronograma.deMapa(c.aMapa());
      expect(otra.id, c.id);
      expect(otra.nombre, 'Instrumento');
      expect(otra.tipo, TipoColumna.lista);
      expect(otra.visible, isFalse);
      expect(otra.opciones, ['Bajo', 'Voz']);
    });

    test('un tipo desconocido se lee como texto y falta "visible" = visible',
        () {
      final c = ColumnaCronograma.deMapa(
          {'id': 'x', 'nombre': 'a', 'tipo': 'inventado'});
      expect(c.tipo, TipoColumna.texto);
      expect(c.visible, isTrue);
    });

    test('todas las plantillas tienen una columna de persona', () {
      for (final clave in ['banda', 'iglesia', 'equipo', 'blanco', 'otra']) {
        final cols = plantillaColumnas(clave, l);
        expect(columnaDePersona(cols), isNotNull, reason: clave);
        expect(cols.map((c) => c.id).toSet().length, cols.length,
            reason: 'ids repetidos en $clave');
      }
    });

    test(
        'la plantilla de banda trae dirige, canal con instrumentos y una nota privada',
        () {
      final cols = plantillaColumnas('banda', l);
      expect(cols.map((c) => c.tipo), [
        TipoColumna.persona,
        TipoColumna.siNo,
        TipoColumna.canal,
        TipoColumna.texto,
      ]);
      expect(cols.last.visible, isFalse);
      expect(cols[2].opciones, isNotEmpty);
    });
  });

  group('sugerirCorreo (dominios mal escritos)', () {
    test('corrige los errores de tipeo más comunes', () {
      expect(sugerirCorreo('ana@gmial.com'), 'ana@gmail.com');
      expect(sugerirCorreo('ana@gmail.con'), 'ana@gmail.com');
      expect(sugerirCorreo('ana@gamil.com'), 'ana@gmail.com');
      expect(sugerirCorreo('Ana.Perez@hotmial.com'), 'ana.perez@hotmail.com');
      expect(sugerirCorreo('ana@gmail.co'), 'ana@gmail.com');
      expect(sugerirCorreo('ana@outlok.com'), 'ana@outlook.com');
    });

    test('no sugiere nada si el dominio ya es correcto o es distinto', () {
      expect(sugerirCorreo('ana@gmail.com'), isNull);
      expect(sugerirCorreo('ana@hotmail.com.ar'), isNull);
      expect(sugerirCorreo('ana@miiglesia.org'), isNull);
      expect(sugerirCorreo('ana@empresa.com.ar'), isNull);
      expect(sugerirCorreo('no es un correo'), isNull);
      expect(sugerirCorreo(''), isNull);
    });
  });

  group('canales con número e instrumento', () {
    test(
        'normalizarCanales descarta filas sin número y ordena, sin perder repetidos',
        () {
      final r = normalizarCanales([
        {'n': 6, 'e': ' Talkback '},
        {'n': null, 'e': 'Voz'},
        {'n': 5, 'e': 'Guitarra'},
        {'n': 6, 'e': 'Otro'},
        {'n': 0, 'e': 'Cero'},
        {'n': 1000, 'e': 'Grande'},
      ]);
      expect(r, [
        {'n': 5, 'e': 'Guitarra'},
        {'n': 6, 'e': 'Talkback'},
        {'n': 6, 'e': 'Otro'},
      ]);
    });

    test('los instrumentos salen del canal o, si no, de la primera lista', () {
      final lista = ColumnaCronograma.nueva('Instrumento', TipoColumna.lista,
          opciones: ['Bajo', 'Voz']);
      final conOpciones = ColumnaCronograma.nueva('Canal', TipoColumna.canal,
          opciones: ['Teclado']);
      final sinOpciones = ColumnaCronograma.nueva('Canal', TipoColumna.canal);
      expect(instrumentosParaCanal(conOpciones, [conOpciones, lista]),
          ['Teclado']);
      expect(instrumentosParaCanal(sinOpciones, [sinOpciones, lista]),
          ['Bajo', 'Voz']);
      expect(instrumentosParaCanal(sinOpciones, [sinOpciones]), isEmpty);
    });

    test('lo que se guarda se muestra como "5 Guitarra, 6 Talkback"', () {
      final r = normalizarCanales([
        {'n': 5, 'e': 'Guitarra'},
        {'n': 6, 'e': 'Talkback'},
      ]);
      expect(formatearCanales(r), '5 Guitarra, 6 Talkback');
      expect(numerosDeCanales(r), [5, 6]);
    });
  });

  group('grupo y permisos', () {
    final g = GrupoCronograma(
        id: 'g',
        nombre: 'Alabanza',
        duenoUid: 'u1',
        editores: ['ed@gmail.com']);

    test('el dueño y los editores (por correo) pueden editar', () {
      expect(g.puedeEditar('u1', null), isTrue);
      expect(g.puedeEditar('u2', 'ED@Gmail.com'), isTrue);
      expect(g.puedeEditar('u2', 'otro@gmail.com'), isFalse);
      expect(g.puedeEditar('u2', null), isFalse);
    });

    test('solo el dueño es el dueño', () {
      expect(g.esDueno('u1'), isTrue);
      expect(g.esDueno('u2'), isFalse);
    });

    test('rolEnGrupo nombra el rol', () {
      expect(rolEnGrupo(g, l, 'u1', null), l.cronoRolDueno);
      expect(rolEnGrupo(g, l, 'u2', 'ed@gmail.com'), l.cronoRolEditor);
      expect(rolEnGrupo(g, l, 'u3', 'x@gmail.com'), l.cronoRolMiembro);
    });

    test('un grupo se lee de los datos de Firestore', () {
      final leido = GrupoCronograma.deDatos('g', {
        'nombre': 'Alabanza',
        'duenoUid': 'u1',
        'editores': ['a@gmail.com'],
        'columnas': [
          {'id': 'c1', 'nombre': 'Integrante', 'tipo': 'persona'},
        ],
        'tiposReunion': [
          {'id': 't1', 'nombre': 'Sábado'},
        ],
        'aviso': 'Llegar temprano',
      });
      expect(leido.columnas.single.tipo, TipoColumna.persona);
      expect(leido.tipos.single.nombre, 'Sábado');
      expect(leido.aviso, 'Llegar temprano');
      expect(leido.editores, ['a@gmail.com']);
    });
  });

  group('avisos al armar una fecha', () {
    final persona = ColumnaCronograma(
        id: 'p', nombre: 'Integrante', tipo: TipoColumna.persona);
    final canal =
        ColumnaCronograma(id: 'c', nombre: 'Canal', tipo: TipoColumna.canal);
    final dirige =
        ColumnaCronograma(id: 'd', nombre: 'Dirige', tipo: TipoColumna.siNo);
    final cols = [persona, dirige, canal];
    final nombres = {'i1': 'Ana', 'i2': 'Beto', 'i3': 'Caro'};

    FilaCronograma fila(Map<String, dynamic> v) => FilaCronograma(valores: v);

    test('sin problemas no hay avisos', () {
      final filas = [
        fila({'p': 'i1', 'c': parsearCanales('1')}),
        fila({'p': 'i2', 'c': parsearCanales('2')}),
      ];
      expect(avisosDeFilas(cols, filas, nombres), isEmpty);
    });

    test('avisa de la misma persona dos veces (una sola vez por persona)', () {
      final filas = [
        fila({'p': 'i1'}),
        fila({'p': 'i1'}),
        fila({'p': 'i1'})
      ];
      final a = avisosDeFilas(cols, filas, nombres);
      expect(a.length, 1);
      expect(a.single.tipo, TipoAviso.personaRepetida);
      expect(a.single.detalle, 'Ana');
    });

    test('avisa de un canal repetido, también entre filas distintas', () {
      final filas = [
        fila({'p': 'i1', 'c': parsearCanales('5 guitarra')}),
        fila({'p': 'i2', 'c': parsearCanales('6, 5')}),
      ];
      final a = avisosDeFilas(cols, filas, nombres);
      expect(a.map((x) => x.tipo), [TipoAviso.canalRepetido]);
      expect(a.single.detalle, '5');
    });

    test('avisa de una fila con datos pero sin persona, y no de una vacía', () {
      final filas = [
        fila({'d': true}),
        fila({}),
        fila({'p': ''}),
      ];
      final a = avisosDeFilas(cols, filas, nombres);
      expect(a.length, 1);
      expect(a.single.tipo, TipoAviso.filaSinPersona);
    });

    test('sin columna de persona no avisa de personas', () {
      final filas = [
        fila({'x': 'a'}),
        fila({'x': 'a'})
      ];
      expect(avisosDeFilas([canal], filas, nombres), isEmpty);
    });
  });

  group('"solo lo mío" y orden', () {
    final persona = ColumnaCronograma(
        id: 'p', nombre: 'Integrante', tipo: TipoColumna.persona);
    ReunionCronograma r(String id, String fecha, List<String> personas) =>
        ReunionCronograma(
          id: id,
          fecha: fecha,
          filas: [
            for (final p in personas) FilaCronograma(valores: {'p': p})
          ],
        );

    test('soloLasDe deja las reuniones donde figura la persona', () {
      final rs = [
        r('a', '2026-11-04', ['i1', 'i2']),
        r('b', '2026-11-06', ['i2']),
        r('c', '2026-11-07', ['i3', 'i1']),
      ];
      expect(soloLasDe(rs, [persona], 'i1').map((x) => x.id), ['a', 'c']);
      expect(soloLasDe(rs, [persona], 'i9'), isEmpty);
    });

    test('sin columna de persona no hay "solo lo mío"', () {
      final rs = [
        r('a', '2026-11-04', ['i1'])
      ];
      expect(soloLasDe(rs, const [], 'i1'), isEmpty);
    });

    test('ordenarReuniones ordena por fecha', () {
      final rs = [
        r('c', '2026-11-21', []),
        r('a', '2026-11-04', []),
        r('b', '2026-11-04', []),
      ];
      expect(ordenarReuniones(rs).map((x) => x.id), ['a', 'b', 'c']);
    });

    test('una reunión se lee de los datos de Firestore', () {
      final reu = ReunionCronograma.deDatos('r1', {
        'fecha': '2026-11-21',
        'tipoId': 't1',
        'nota': 'Ensayo general',
        'filas': [
          {
            'id': 'f1',
            'v': {'p': 'i1', 'd': true}
          },
        ],
      });
      expect(reu.fecha, '2026-11-21');
      expect(reu.filas.single.id, 'f1');
      expect(reu.filas.single.valores['d'], isTrue);
    });
  });

  group('valorComoTexto', () {
    test('cada tipo se muestra como corresponde', () {
      final canal =
          ColumnaCronograma(id: 'c', nombre: 'Canal', tipo: TipoColumna.canal);
      final siNo =
          ColumnaCronograma(id: 's', nombre: 'Dirige', tipo: TipoColumna.siNo);
      final num =
          ColumnaCronograma(id: 'n', nombre: 'Orden', tipo: TipoColumna.numero);
      final txt =
          ColumnaCronograma(id: 't', nombre: 'Rol', tipo: TipoColumna.texto);
      expect(valorComoTexto(canal, parsearCanales('5 guitarra')), '5 guitarra');
      expect(valorComoTexto(siNo, true), 'Dirige');
      expect(valorComoTexto(siNo, false), '');
      expect(valorComoTexto(num, 3), '3');
      expect(valorComoTexto(num, null), '');
      expect(valorComoTexto(txt, '  Bajo '), 'Bajo');
      expect(valorComoTexto(txt, null), '');
    });
  });
  group('vista del mes y tipos de reunión', () {
    final tipos = [
      const TipoReunionGrupo(id: 'a', nombre: 'Miércoles'),
      const TipoReunionGrupo(id: 'b', nombre: 'Sáb'),
      const TipoReunionGrupo(id: 'c', nombre: 'Domingo noche'),
      const TipoReunionGrupo(id: 'd', nombre: 'Ensayo especial'),
    ];

    test('tipoParaDia elige el tipo que lleva el nombre del día', () {
      expect(tipoParaDia('miércoles', tipos), 'a');
      expect(tipoParaDia('Miercoles', tipos), 'a');
      expect(tipoParaDia('sábado', tipos),
          'b'); // "Sáb" es el comienzo de "sábado"
      expect(tipoParaDia('domingo', tipos),
          'c'); // "Domingo noche" contiene "domingo"
    });

    test('tipoParaDia no inventa: sin coincidencia devuelve vacío', () {
      expect(tipoParaDia('jueves', tipos), '');
      expect(tipoParaDia('', tipos), '');
      expect(tipoParaDia('lunes', const []), '');
    });

    test('colorDeTipo da un color por tipo y vuelve a empezar', () {
      expect(colorDeTipo(0), isNot(colorDeTipo(1)));
      expect(colorDeTipo(6), colorDeTipo(0));
    });

    test('resumenFila: persona, estrella de "dirige" y canales en una línea',
        () {
      final persona = ColumnaCronograma(
          id: 'p', nombre: 'Integrante', tipo: TipoColumna.persona);
      final dirige =
          ColumnaCronograma(id: 'd', nombre: 'Dirige', tipo: TipoColumna.siNo);
      final canal =
          ColumnaCronograma(id: 'c', nombre: 'Canal', tipo: TipoColumna.canal);
      final cols = [persona, dirige, canal];
      final nombres = {'r': 'Rocío', 's': 'Saúl', 'm': 'Marce'};
      expect(
          resumenFila(
              cols,
              nombres,
              FilaCronograma(valores: {
                'p': 'r',
                'd': true,
                'c': [
                  {'n': 1, 'e': ''}
                ],
              })),
          'Rocío ★ · 1');
      expect(
          resumenFila(
              cols,
              nombres,
              FilaCronograma(valores: {
                'p': 's',
                'c': [
                  {'n': 5, 'e': ''},
                  {'n': 6, 'e': ''}
                ],
              })),
          'Saúl · 5, 6');
      expect(resumenFila(cols, nombres, FilaCronograma(valores: {'p': 'm'})),
          'Marce');
      expect(
          resumenFila(cols, nombres, FilaCronograma(valores: {'p': 'x'})), '—');
    });
  });

  group('vencimiento de las fechas', () {
    test('fechaMasMeses suma meses y cruza el año', () {
      expect(fechaMasMeses(DateTime(2026, 11, 21), 4), DateTime(2027, 3, 21));
      expect(fechaMasMeses(DateTime(2026, 9, 5), 4), DateTime(2027, 1, 5));
      expect(fechaMasMeses(DateTime(2026, 8, 15), 4), DateTime(2026, 12, 15));
    });

    test('fechaMasMeses no se pasa al mes siguiente cuando el día no existe',
        () {
      expect(fechaMasMeses(DateTime(2026, 10, 31), 4), DateTime(2027, 2, 28));
      expect(fechaMasMeses(DateTime(2027, 10, 31), 4),
          DateTime(2028, 2, 29)); // bisiesto
      expect(fechaMasMeses(DateTime(2026, 1, 31), 1), DateTime(2026, 2, 28));
    });

    test('vencimientoDeFecha usa 4 meses y rechaza fechas inválidas', () {
      expect(kMesesDeVidaDeUnaFecha, 4);
      expect(vencimientoDeFecha('2026-11-21'), DateTime(2027, 3, 21));
      expect(vencimientoDeFecha('2026-02-30'), isNull);
      expect(vencimientoDeFecha(''), isNull);
    });

    test('el aviso de Ajustes menciona los meses', () {
      expect(l.cronoVencimientoNota(4),
          'Las fechas se borran solas 4 meses después del día de la reunión.');
    });
  });

  group('repetir y copiar', () {
    test('fechasSemanales: la inicial y N semanas más, cada 7 días', () {
      final f = fechasSemanales(DateTime(2026, 11, 19), 3);
      expect(f.map(fechaIso).toList(),
          ['2026-11-19', '2026-11-26', '2026-12-03', '2026-12-10']);
    });
    test('fechasSemanales cruza el fin de mes y de año', () {
      final f = fechasSemanales(DateTime(2026, 12, 25), 2);
      expect(
          f.map(fechaIso).toList(), ['2026-12-25', '2027-01-01', '2027-01-08']);
    });
    test('fechasSemanales con 0 semanas más es solo la inicial', () {
      expect(fechasSemanales(DateTime(2026, 11, 19), 0).length, 1);
    });
    test('fechasSemanales limita a 52 semanas y no acepta negativos', () {
      expect(fechasSemanales(DateTime(2026, 1, 1), 500).length, 53);
      expect(fechasSemanales(DateTime(2026, 1, 1), -4).length, 1);
    });
    test('el texto de personas respeta el singular', () {
      expect(l.cronoCopiarPersonas(1), '1 persona');
      expect(l.cronoCopiarPersonas(3), '3 personas');
    });
    test(
        'copiarFilas da identificadores nuevos y valores iguales pero independientes',
        () {
      final a = FilaCronograma(id: 'x1', valores: {'c': 'Ana', 'd': true});
      final copia = copiarFilas([a]);
      expect(copia.single.id, isNot('x1'));
      expect(copia.single.valores, {'c': 'Ana', 'd': true});
      copia.single.valores['c'] = 'Beto';
      expect(a.valores['c'], 'Ana');
    });
  });
}
