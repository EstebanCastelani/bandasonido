// Pruebas del cambio de tono (ChordTransposer): que subir o bajar el tono
// siempre deje los acordes bien, la letra intacta y las columnas ordenadas.
// Se agrupan por tipo de situación; las expectativas no usan el transpositor
// para calcularse (salvo las propiedades de ida y vuelta), sino una tabla
// de notas escrita aparte.
import 'package:appsonido_frontend/main.dart';
import 'package:flutter_test/flutter_test.dart';

const _sostenidos = [
  'C',
  'C#',
  'D',
  'D#',
  'E',
  'F',
  'F#',
  'G',
  'G#',
  'A',
  'A#',
  'B'
];
const _bemoles = [
  'C',
  'Db',
  'D',
  'Eb',
  'E',
  'F',
  'Gb',
  'G',
  'Ab',
  'A',
  'Bb',
  'B'
];

/// La nota [raiz] movida [n] semitonos, según la tabla de sostenidos o bemoles.
String _nota(String raiz, int n, {bool bemoles = false}) {
  final origen = bemoles ? _bemoles : _sostenidos;
  final i = origen.indexOf(raiz);
  return origen[((i + n) % 12 + 12) % 12];
}

/// Cómo se escribe una nota `natural` movida [n] semitonos, según el tono de
/// destino (la regla de DF-06): bemoles en F, Bb, Eb, Ab, Db y en Dm, Gm, Cm,
/// Fm, Bbm, Ebm; sostenidos en el resto. Si la raíz ya trae # se mantiene #.
bool _conBemoles(String raiz, int n, String sufijo) {
  if (raiz.contains('#')) return false;
  final destino = ((_sostenidos.indexOf(raiz) + n) % 12 + 12) % 12;
  final menor = (sufijo.startsWith('m') && !sufijo.startsWith('maj')) ||
      sufijo.startsWith('dim');
  return (menor ? const {2, 7, 0, 5, 10, 3} : const {5, 10, 3, 8, 1})
      .contains(destino);
}

String _mover(String nota, int n, bool bemoles) =>
    (bemoles ? _bemoles : _sostenidos)[(_sostenidos.indexOf(nota) + n) % 12];

String _esperada(String raiz, int n, String sufijo) =>
    _nota(raiz, n, bemoles: _conBemoles(raiz, n, sufijo));

String sube(String texto, int n) => ChordTransposer.transponerTexto(texto, n);

/// Igual que [sube] pero sin contar la cantidad de espacios (para casos donde
/// una columna puede correrse).
String _compacto(String s) => s.replaceAll(RegExp(r' +'), ' ');

void main() {
  // Desde C (sin alteraciones) se escribe con bemoles si el tono de destino es
  // de bemoles (Db, Eb, F, Ab, Bb) y con sostenidos en los demás (DF-06).
  const desdeC = [
    'C', 'Db', 'D', 'Eb', 'E', 'F', 'F#', 'G', 'Ab', 'A', 'Bb', 'B' //
  ];
  group('Ortografía según el tono de destino (DF-06)', () {
    test('C G Am F +3 escribe bemoles (tono Eb)', () {
      expect(sube('C G Am F', 3), 'Eb Bb Cm Ab');
    });
    test('C G Am F +2 y +7 quedan sin alteraciones raras', () {
      expect(sube('C G Am F', 2), 'D A Bm G');
      expect(sube('C G Am F', 7), 'G D Em C');
    });
    test('C G Am F +6 escribe sostenidos (tono F#)', () {
      expect(sube('C G Am F', 6), 'F# C# D#m B');
    });
    test('un tono menor: Am F C G +3 va a Cm (bemoles)', () {
      expect(sube('Am F C G', 3), 'Cm Ab Eb Bb');
    });
    test('un tono menor con sostenidos: Am F C G +4 va a C#m', () {
      expect(sube('Am F C G', 4), 'C#m A E B');
    });
    test('Em C G D -2 vuelve a Dm (bemoles)', () {
      expect(sube('Em C G D', -2), 'Dm Bb F C');
    });
    test('con bemoles escritos en un tono de sostenidos: Bb F Gm Eb +6', () {
      expect(_compacto(sube('Bb F Gm Eb', 6)), 'E B C#m A');
    });
    test('si el autor escribió sostenidos se respetan: E B C#m A +1', () {
      expect(_compacto(sube('E B C#m A', 1)), 'F C Dm A#');
    });
    test('también dentro de corchetes (ChordPro): [C]a [G]b +3', () {
      expect(sube('[C]a [G]b', 3), '[Eb]a [Bb]b');
    });
    test('el cifrado con letra mantiene las columnas', () {
      const l = 'C           G\nSublime gracia';
      expect(sube(l, 3), 'Eb          Bb\nSublime gracia');
    });
  });

  group('Notas sueltas: los 12 semitonos hacia arriba desde C', () {
    for (var n = 0; n < 12; n++) {
      test('C +$n = ${desdeC[n]}', () {
        expect(sube('C', n), desdeC[n]);
      });
    }
  });

  group('Hacia abajo y vueltas de octava', () {
    test('C -1 = B', () => expect(sube('C', -1), 'B'));
    test('C -2 = Bb', () => expect(sube('C', -2), 'Bb'));
    test('C -5 = G', () => expect(sube('C', -5), 'G'));
    test('C -12 = C (una octava abajo)', () => expect(sube('C', -12), 'C'));
    test('C +12 = C (una octava arriba)', () => expect(sube('C', 12), 'C'));
    test('C +13 = Db', () => expect(sube('C', 13), 'Db'));
    test('C -13 = B', () => expect(sube('C', -13), 'B'));
    test('C +24 = C (dos octavas)', () => expect(sube('C', 24), 'C'));
    test('A +3 = C (cruza al otro lado del círculo)',
        () => expect(sube('A', 3), 'C'));
    test('B +1 = C (de la última a la primera)',
        () => expect(sube('B', 1), 'C'));
  });

  group('Bemoles: si el acorde viene con b, el resultado también', () {
    test('Bb +2 = C', () => expect(sube('Bb', 2), 'C'));
    test('Eb +1 = E', () => expect(sube('Eb', 1), 'E'));
    test('Db +2 = Eb', () => expect(sube('Db', 2), 'Eb'));
    test('Ab -1 = G', () => expect(sube('Ab', -1), 'G'));
    test('Bb +4 = D', () => expect(sube('Bb', 4), 'D'));
    test('Eb +6 = A', () => expect(sube('Eb', 6), 'A'));
    test('Gb +1 = G', () => expect(sube('Gb', 1), 'G'));
    test('Bbm7 +3 = Dbm7 (sigue en bemoles)',
        () => expect(sube('Bbm7', 3), 'Dbm7'));
    test('Un acorde sin alteración sube en sostenidos: F +1 = F#', () {
      expect(sube('F', 1), 'F#');
    });
  });

  group('Tipos de acorde: el sufijo se conserva', () {
    test('Am7 +2 = Bm7', () => expect(sube('Am7', 2), 'Bm7'));
    test('Cmaj7 +2 = Dmaj7', () => expect(sube('Cmaj7', 2), 'Dmaj7'));
    test('Dsus4 +3 = Fsus4', () => expect(sube('Dsus4', 3), 'Fsus4'));
    test('G7 +5 = C7', () => expect(sube('G7', 5), 'C7'));
    test('Em7b5 +2 = F#m7b5', () => expect(sube('Em7b5', 2), 'F#m7b5'));
    test('Cdim +1 = C#dim', () => expect(sube('Cdim', 1), 'C#dim'));
    test('Caug +2 = Daug', () => expect(sube('Caug', 2), 'Daug'));
    test('Fadd9 +2 = Gadd9', () => expect(sube('Fadd9', 2), 'Gadd9'));
    test('A6 +3 = C6', () => expect(sube('A6', 3), 'C6'));
    test('G7(b9) +1 = Ab7(b9)', () => expect(sube('G7(b9)', 1), 'Ab7(b9)'));
    test('Dm9 -2 = Cm9', () => expect(sube('Dm9', -2), 'Cm9'));
    test('F#m +1 = Gm', () => expect(sube('F#m', 1), 'Gm'));
  });

  group('Acordes con bajo (barra)', () {
    test('C/E +2 = D/F#', () => expect(sube('C/E', 2), 'D/F#'));
    test('D/F# -2 = C/E', () => expect(sube('D/F#', -2), 'C/E'));
    test('Bb/D +2 = C/E', () => expect(sube('Bb/D', 2), 'C/E'));
    test('Am7/G +3 = Cm7/Bb', () => expect(sube('Am7/G', 3), 'Cm7/Bb'));
    test('G/B +12 = G/B', () => expect(sube('G/B', 12), 'G/B'));
  });

  group('Líneas completas: columnas y espacios', () {
    test('con la misma cantidad de letras no se mueve ningún acorde', () {
      expect(sube('C   G   Am  F', 2), 'D   A   Bm  G');
    });
    test('los acordes que crecen no se pegan al siguiente', () {
      final r = sube('C G', 1);
      expect(r.split(RegExp(r' +')), ['Db', 'Ab']);
    });
    test('un acorde que crece mantiene al menos un espacio con el siguiente',
        () {
      final r = sube('C#m D', 1);
      expect(r.contains(' '), isTrue);
      expect(r.startsWith('Dm'), isTrue);
    });
    test('los espacios del comienzo se conservan', () {
      expect(sube('      C       G', 2), '      D       A');
    });
    test('con cero semitonos devuelve el texto idéntico, rarezas incluidas',
        () {
      const raro = '  C    G \n\n   Hola\t mundo  \n';
      expect(sube(raro, 0), raro);
    });
    test('las tabulaciones entre acordes no los pegan', () {
      final r = sube('C\tG\tAm', 2);
      expect(r.split(RegExp(r'\s+')), ['D', 'A', 'Bm']);
    });
    test('terminan de línea de Windows (CRLF) no rompen el cambio', () {
      expect(sube('C G\r\nHola\r\n', 2), 'D A\r\nHola\r\n');
    });
  });

  group('La letra y lo que no es acorde nunca se toca', () {
    test('una línea de letra queda igual', () {
      expect(sube('Abre mis ojos oh Cristo', 3), 'Abre mis ojos oh Cristo');
    });
    test('letra con palabras que empiezan como notas (Dios, Cielo, Gloria)',
        () {
      const l = 'Dios es grande y Gloria al Cielo';
      expect(sube(l, 4), l);
    });
    test('una frase con "Mi" y "La" entre otras palabras no se toca', () {
      const l = 'Mi alma La tierra y el Sol brillan';
      expect(sube(l, 2), l);
    });
    test('"Hola E" no es una línea de acordes', () {
      expect(sube('Hola E', 2), 'Hola E');
    });
    test('un título y una línea vacía no cambian', () {
      expect(sube('Mi canción\n\nOtra', 5), 'Mi canción\n\nOtra');
    });
    test('un texto vacío queda vacío', () => expect(sube('', 3), ''));
    test('solo saltos de línea quedan iguales',
        () => expect(sube('\n\n\n', 3), '\n\n\n'));
    test('N.C. (sin acorde) no se transforma', () {
      expect(sube('N.C. C G', 2), 'N.C. D A');
    });
  });

  group('Notación latina', () {
    test('Do Sol Lam Fa +2 = Re La Sim Sol', () {
      expect(_compacto(sube('Do Sol Lam Fa', 2)), 'Re La Sim Sol');
    });
    test('Do# Fa +1 = Re Fa#',
        () => expect(_compacto(sube('Do# Fa', 1)), 'Re Fa#'));
    test('Mi7 Si +1 = Fa7 Do', () => expect(sube('Mi7 Si', 1), 'Fa7 Do'));
    test('Sol/Si +2 = La/Do#', () => expect(sube('Sol/Si Re', 2), 'La/Do# Mi'));
    test('Reb Mib +2 = Mib Fa', () => expect(sube('Reb Mib', 2), 'Mib Fa'));
    test('Do Re Mi Fa Sol La Si +12 = igual', () {
      expect(sube('Do Re Mi Fa Sol La Si', 12), 'Do Re Mi Fa Sol La Si');
    });
  });

  group('Acordes entre corchetes (ChordPro)', () {
    test('[C]Hola [G]mundo +2 = [D]Hola [A]mundo', () {
      expect(sube('[C]Hola [G]mundo', 2), '[D]Hola [A]mundo');
    });
    test('[Am7/G] y [F#m] se transponen', () {
      expect(sube('[Am7/G]uno [F#m]dos', 2), '[Bm7/A]uno [G#m]dos');
    });
    test('un corchete que no es acorde ([Coro]) no cambia', () {
      expect(sube('[Coro]\n[C]Hola', 2), '[Coro]\n[D]Hola');
    });
  });

  group('Marcas, repeticiones y secciones', () {
    test('| C | G | Am | con barras de compás', () {
      expect(_compacto(sube('| C | G | Am |', 2)), '| D | A | Bm |');
    });
    test('C G (x2) conserva la repetición', () {
      expect(_compacto(sube('C G (x2)', 2)), 'D A (x2)');
    });
    test('Em x2 (la línea de Yahweh) sube', () {
      expect(_compacto(sube('Em x2', 2)), 'F#m x2');
    });
    test('//Em D C Am// con barras pegadas', () {
      expect(sube('//Em D C Am//', 2), '//F#m E D Bm//');
    });
    test('Coro: Am F C G', () {
      expect(_compacto(sube('Coro: Am F C G', 2)), 'Coro: Bm G D A');
    });
    test('Intro E con una etiqueta y un solo acorde', () {
      expect(sube('Intro E', 2), 'Intro F#');
    });
    test('Puente Am', () => expect(sube('Puente Am', 2), 'Puente Bm'));
    test('(Am F)x2 con paréntesis', () {
      expect(_compacto(sube('(Am F)x2', 2)), '(Bm G)x2');
    });
    test('C - G - Am con guiones', () {
      expect(_compacto(sube('C - G - Am', 2)), 'D - A - Bm');
    });
  });

  group('Símbolos ♯ ♭ y equivalencias raras', () {
    test('C♯ +1 = D', () => expect(_compacto(sube('C♯ G', 1)), 'D G#'));
    test('F♯m +2 = G♯m',
        () => expect(sube('F♯m A', 2), 'G♯m B'.replaceAll('♯', '#')));
    test('B♭ +2 = C', () => expect(_compacto(sube('B♭ F', 2)), 'C G'));
    test('E# +1 = F#', () => expect(sube('E# G', 1), 'F# G#'));
    test('Cb +1 = C', () => expect(_compacto(sube('Cb G', 1)), 'C G#'));
    test('Fb +2 = Gb', () => expect(sube('Fb Bb', 2), 'Gb C'));
  });

  group('Una canción completa', () {
    const cancion = 'Intro E\n'
        '\n'
        '   E         B\n'
        'Abre mis ojos oh Cristo\n'
        '         A         E\n'
        'Yo quiero verte\n'
        '\n'
        'Coro\n'
        '    B        C#m\n'
        'Y contemplar Tu Majestad\n';

    test('mantiene la misma cantidad de líneas', () {
      expect(sube(cancion, 2).split('\n').length, cancion.split('\n').length);
    });
    test('las líneas de letra, títulos y vacías quedan idénticas', () {
      final a = cancion.split('\n'), b = sube(cancion, 2).split('\n');
      for (var i = 0; i < a.length; i++) {
        final esAcorde = ChordTransposer.esLineaDeAcordes(a[i]);
        if (!esAcorde) expect(b[i], a[i], reason: 'línea ${i + 1}');
      }
    });
    test('todas las líneas de acordes cambian al subir un tono', () {
      final a = cancion.split('\n'), b = sube(cancion, 2).split('\n');
      for (var i = 0; i < a.length; i++) {
        if (ChordTransposer.esLineaDeAcordes(a[i])) {
          expect(b[i], isNot(a[i]), reason: 'línea ${i + 1}');
        }
      }
    });
    test('+2 da los acordes esperados', () {
      final b = sube(cancion, 2).split('\n');
      expect(b[0], 'Intro F#');
      expect(_compacto(b[2]).trim(), 'F# C#');
      expect(_compacto(b[4]).trim(), 'B F#');
      expect(_compacto(b[8]).trim(), 'C# D#m');
    });
    test('-3 da los acordes esperados', () {
      final b = sube(cancion, -3).split('\n');
      expect(b[0], 'Intro C#');
      expect(_compacto(b[2]).trim(), 'C# G#');
    });
    test('hayAcordes reconoce la canción', () {
      expect(ChordTransposer.hayAcordes(cancion), isTrue);
    });
    test('hayAcordes dice que no a una letra sin acordes', () {
      expect(ChordTransposer.hayAcordes('Solo letra\nOtra línea sin nada'),
          isFalse);
    });
  });

  group('Propiedades: ida y vuelta y suma de cambios', () {
    const base = 'Intro Em\n'
        '  C   G   Am7  F/A\n'
        'Letra de la canción\n'
        '| D | A/C# | Bm |\n'
        '//Em D C Am//\n';

    test('subir n y bajar n devuelve el texto original (n de 1 a 11)', () {
      for (var n = 1; n <= 11; n++) {
        expect(_compacto(sube(sube(base, n), -n)), _compacto(base),
            reason: 'n=$n');
      }
    });
    test('subir 12 devuelve los mismos acordes', () {
      expect(_compacto(sube(base, 12)), _compacto(base));
    });
    test('subir a y luego b es lo mismo que subir a+b', () {
      for (var a = -6; a <= 6; a++) {
        for (var b = -6; b <= 6; b++) {
          expect(
              _compacto(sube(sube(base, a), b)), _compacto(sube(base, a + b)),
              reason: 'a=$a b=$b');
        }
      }
    });
    test('subir 1 doce veces equivale a no cambiar nada', () {
      var t = base;
      for (var i = 0; i < 12; i++) {
        t = sube(t, 1);
      }
      expect(_compacto(t), _compacto(base));
    });
    test('transponer no cambia el largo en líneas de letra', () {
      expect(sube(base, 5).split('\n')[2], 'Letra de la canción');
    });
  });

  group('Todas las raíces por tipo de acorde (contra la tabla aparte)', () {
    const sufijos = [
      '',
      'm',
      '7',
      'maj7',
      'm7',
      'sus4',
      'dim',
      'aug',
      '6',
      'add9'
    ];
    for (final s in sufijos) {
      test(
          'sufijo "${s.isEmpty ? "mayor" : s}": 12 raíces x 23 desplazamientos',
          () {
        for (final raiz in _sostenidos) {
          for (var n = -11; n <= 11; n++) {
            expect(sube('$raiz$s', n), '${_esperada(raiz, n, s)}$s',
                reason: '$raiz$s $n');
          }
        }
      });
    }
    test('con bemoles: 12 raíces x 23 desplazamientos', () {
      for (final raiz in _bemoles.where((r) => r.contains('b'))) {
        for (var n = -11; n <= 11; n++) {
          expect(sube(raiz, n), _nota(raiz, n, bemoles: true),
              reason: '$raiz $n');
        }
      }
    });
    test('acordes con bajo, todas las combinaciones de raíz y bajo', () {
      for (final raiz in _sostenidos) {
        for (final bajo in _sostenidos) {
          for (final n in [-7, -2, 1, 5, 11]) {
            final flats = !bajo.contains('#') && _conBemoles(raiz, n, '');
            expect(sube('$raiz/$bajo', n),
                '${_mover(raiz, n, flats)}/${_mover(bajo, n, flats)}',
                reason: '$raiz/$bajo $n');
          }
        }
      }
    });
  });

  group('Robustez: textos grandes y raros', () {
    test('una línea con 200 acordes se transpone sin problema', () {
      final linea = List.filled(200, 'Am').join(' ');
      final r = sube(linea, 2);
      expect(r.split(' ').length, 200);
      expect(r.split(' ').every((a) => a == 'Bm'), isTrue);
    });
    test('1000 líneas de acordes y letra se transponen rápido', () {
      final texto =
          List.generate(1000, (i) => i.isEven ? 'C   G   Am  F' : 'Letra $i')
              .join('\n');
      final sw = Stopwatch()..start();
      final r = sube(texto, 3);
      sw.stop();
      expect(r.split('\n').length, 1000);
      expect(r.split('\n')[0], 'Eb  Bb  Cm  Ab');
      expect(sw.elapsedMilliseconds, lessThan(2000));
    });
    test('caracteres raros y emojis en la letra no rompen nada', () {
      const l = 'Aleluya 🙌 ¡Gloria! ñandú\nC G';
      expect(sube(l, 2), 'Aleluya 🙌 ¡Gloria! ñandú\nD A');
    });
    test('un número de semitonos enorme se reduce a su resto', () {
      expect(sube('C', 1200 + 2), 'D');
      expect(sube('C', -1200 - 2), 'Bb');
    });
  });
}
