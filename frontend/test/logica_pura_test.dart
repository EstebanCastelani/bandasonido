// Pruebas de la lógica pura de la app (sin Firebase ni pantallas).
// Ver AUDITORIA_TESTING.md (casos CP-xx) y REQUISITOS.md (RQ-xx).
//
// Los casos marcados con `skip` son defectos YA CONOCIDOS (ver DEFECTOS.md):
// se dejan escritos con el resultado esperado para activarlos cuando se
// corrijan (Etapa 2 del plan de testing). No se borran ni se "arreglan" el
// test para que pase.
import 'dart:async';
import 'dart:io';
import 'dart:typed_data';
import 'dart:ui';

import 'package:appsonido_frontend/l10n/app_localizations_en.dart';
import 'package:appsonido_frontend/l10n/app_localizations_es.dart';
import 'package:appsonido_frontend/l10n/app_localizations_fr.dart';
import 'package:appsonido_frontend/l10n/app_localizations_it.dart';
import 'package:appsonido_frontend/l10n/app_localizations_pt.dart';
import 'package:audioplayers/audioplayers.dart' show PlayerState;
import 'package:just_audio/just_audio.dart' as ja;
import 'package:appsonido_frontend/main.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:syncfusion_flutter_pdf/pdf.dart' as sf;
import 'package:http/http.dart' as http;

void main() {
  group('generarCodigoSala (RQ-01)', () {
    test('tiene 8 caracteres y no usa caracteres ambiguos (0, 1, O, I, L)', () {
      for (var i = 0; i < 500; i++) {
        final c = generarCodigoSala();
        expect(c, hasLength(8));
        expect(RegExp('[01OIL]').hasMatch(c), isFalse, reason: c);
        expect(RegExp(r'^[A-Z2-9]{8}$').hasMatch(c), isTrue, reason: c);
      }
    });

    test('no repite códigos en una muestra grande', () {
      final codigos = {for (var i = 0; i < 2000; i++) generarCodigoSala()};
      expect(codigos, hasLength(2000));
    });
  });

  group('IdiomasApp.resolver (RQ-11)', () {
    const soportados = [
      Locale('es'),
      Locale('en'),
      Locale('pt'),
      Locale('fr'),
      Locale('it')
    ];
    final casos = <String, (List<Locale>?, String)>{
      'idioma no soportado → español': ([const Locale('ja')], 'es'),
      'pt-BR → portugués': ([const Locale('pt', 'BR')], 'pt'),
      'en-GB → inglés': ([const Locale('en', 'GB')], 'en'),
      'toma el primero soportado de la lista': (
        [const Locale('de'), const Locale('fr')],
        'fr'
      ),
      'lista vacía → español': (<Locale>[], 'es'),
      'sin lista → español': (null, 'es'),
    };
    casos.forEach((nombre, caso) {
      test(nombre, () {
        expect(IdiomasApp.resolver(caso.$1, soportados).languageCode, caso.$2);
      });
    });
  });

  group('mensajeError (RQ-18)', () {
    final l = AppLocalizationsEs();
    final casos = <String, (Object?, String)>{
      'channel-error → sin conexión': (
        '[firebase_auth/channel-error] dev.flutter.pigeon',
        'No hay conexión. Revisá tu internet e intentá de nuevo.'
      ),
      'permission-denied → sin permiso': (
        '[cloud_firestore/permission-denied] Missing or insufficient permissions.',
        'No tenés permiso para hacer esto.'
      ),
      'error de DNS → sin conexión': (
        'SocketException: Failed host lookup',
        'No hay conexión. Revisá tu internet e intentá de nuevo.'
      ),
      'error desconocido → genérico': (
        'FormatException: x',
        'Algo salió mal. Intentá de nuevo.'
      ),
      'null → genérico': (null, 'Algo salió mal. Intentá de nuevo.'),
    };
    casos.forEach((nombre, caso) {
      test(nombre, () => expect(mensajeError(l, caso.$1), caso.$2));
    });

    test('nunca muestra el código técnico al usuario', () {
      final texto =
          mensajeError(l, '[firebase_auth/channel-error] dev.flutter.pigeon');
      expect(texto, isNot(contains('firebase')));
      expect(texto, isNot(contains('pigeon')));
    });
  });

  group('esRolSonidista / esRolSonidoAmbiguo (RQ-04, D-04)', () {
    for (final r in [
      'Sonidista',
      'Sonido',
      'sonido',
      'Técnico de sonido',
      'Sound engineer',
      'Ayudante de sonido',
      'Ingeniero de audio',
      'Operador de audio',
      'FOH',
      'foh',
      'Monitorista',
      'Técnico de som',
      'Ingénieur du son',
      'Tontechniker',
      'Fónico',
      'Tecnico del suono',
    ]) {
      test('"$r" entra al panel', () {
        expect(esRolSonidista(r), isTrue);
        expect(esRolSonidoAmbiguo(r), isFalse);
      });
    }
    for (final r in [
      'Guitarrista',
      'Músico',
      'Baterista',
      'Sonia',
      'Vocalista de Somos Mil',
      'Cantante',
      '',
      '   '
    ]) {
      test('"$r" NO entra al panel ni pregunta', () {
        expect(esRolSonidista(r), isFalse);
        expect(esRolSonidoAmbiguo(r), isFalse);
      });
    }
    for (final r in [
      'Músico y sonidista',
      'Cantante y técnico de sonido',
      'Guitarrista / FOH'
    ]) {
      test('"$r" es ambiguo: se le pregunta', () {
        expect(esRolSonidista(r), isFalse);
        expect(esRolSonidoAmbiguo(r), isTrue);
      });
    }
    test('ignora mayúsculas y tildes', () {
      expect(esRolSonidista('TÉCNICO DE SONIDO'), isTrue);
      expect(esRolSonidista('Ingeniero de Áudio'), isTrue);
    });
  });

  group('ChordTransposer (RQ-14)', () {
    final casos = <String, (String, int, String)>{
      'acordes entre corchetes con bajo': (
        '[C]Hola [G/B]mundo [Am7]hoy',
        2,
        '[D]Hola [A/C#]mundo [Bm7]hoy'
      ),
      'sostenidos pasan de F#m a Gm': ('[Bb]x [F#m]y', 1, '[B]x [Gm]y'),
      'sufijos maj7, sus4, 7, dim': (
        '[Cmaj7]a [Dsus4]b [E7]c [F#dim]d',
        5,
        '[Fmaj7]a [Gsus4]b [A7]c [Bdim]d'
      ),
      'add9, m7b5 y bajo con sostenido': (
        '[Cadd9]a [Gm7b5]b [A7/C#]c',
        2,
        '[Dadd9]a [Am7b5]b [B7/D#]c'
      ),
      'los bemoles se conservan': ('[Db]a [Ebm]b', 3, '[E]a [Gbm]b'),
      'N.C. no es un acorde y no cambia': ('[N.C.]a [C]b', 2, '[N.C.]a [D]b'),
      '+12 semitonos deja el texto igual': (
        'C   G   Am   F',
        12,
        'C   G   Am   F'
      ),
      '-12 semitonos deja el texto igual': (
        'C   G   Am   F',
        -12,
        'C   G   Am   F'
      ),
      '0 semitonos no toca nada': ('[C]Hola [G]mundo', 0, '[C]Hola [G]mundo'),
      // Notación latina (D-05): se conserva la notación del texto.
      'latina: [Do] [Re] [Mi] +2': (
        '[Do]a [Re]b [Mi]c',
        2,
        '[Re]a [Mi]b [Fa#]c'
      ),
      'latina: Sol, La, Si': ('[Sol]a [La]b [Si]c', 2, '[La]a [Si]b [Do#]c'),
      'latina: menores y séptimas': (
        '[Rem]a [Sim7]b [Fa#m]c',
        2,
        '[Mim]a [Do#m7]b [Sol#m]c'
      ),
      'latina: bemoles se conservan': ('[Sib]a [Mib]b', 2, '[Do]a [Fa]b'),
      'latina: bajo': ('[Do/Mi]a [Sol/Si]b', 2, '[Re/Fa#]a [La/Do#]b'),
      'latina: línea de acordes': ('Do Sol Lam Fa', 2, 'Re La  Sim Sol'),
      'latina: una palabra de la letra no se toca': (
        'Si tú me dices',
        2,
        'Si tú me dices'
      ),
      'latina: una sola palabra "Sol" no es un acorde': ('Sol', 2, 'Sol'),
    };
    casos.forEach((nombre, caso) {
      test(
          nombre,
          () => expect(
              ChordTransposer.transponerTexto(caso.$1, caso.$2), caso.$3));
    });

    test('ir y volver (+5 y −5) devuelve el original', () {
      for (final original in [
        '[C]Hola [G/B]mundo [Am7]hoy [F#m]fin',
        '[Do]Hola [Sol/Si]mundo [Lam7]hoy [Fa#m]fin'
      ]) {
        final ida = ChordTransposer.transponerTexto(original, 5);
        expect(ChordTransposer.transponerTexto(ida, -5), original);
      }
    });

    group('hayAcordes (aviso "no se encontraron acordes")', () {
      final hay = {
        '[C]Hola': true,
        '[Do]Hola': true,
        'C   G   Am   F': true,
        'Do Sol Lam Fa': true,
        'Hola mundo': false,
        '[N.C.]a': false,
        '': false,
        'Si tú me dices': false,
      };
      hay.forEach((texto, esperado) {
        test('"$texto" → $esperado',
            () => expect(ChordTransposer.hayAcordes(texto), esperado));
      });
    });
  });

  group('Pedidos rápidos (DF-07, RQ-09)', () {
    final frases = AppConstants.pedidosRapidos(AppLocalizationsEs());
    test('no hay frases repetidas',
        () => expect(frases.toSet(), hasLength(frases.length)));
    test('ya no hay frases de un solo símbolo ("+" o "-")', () {
      expect(frases.where((f) => f.trim().length < 3), isEmpty);
    });
    test('son los avisos simples, con "Listo" al final', () {
      expect(
          frases,
          containsAll(
              ['No me escucho', 'Hay acople', 'Hay un zumbido', 'Listo']));
      expect(frases.last, 'Listo');
    });
    test('todas entran en un botón (hasta 28 letras)', () {
      expect(frases.where((f) => f.length > 28), isEmpty);
    });
    test('en todos los idiomas hay las mismas frases y ninguna repetida', () {
      for (final l in [
        AppLocalizationsEn(),
        AppLocalizationsPt(),
        AppLocalizationsFr(),
        AppLocalizationsIt(),
      ]) {
        final otras = AppConstants.pedidosRapidos(l);
        expect(otras, hasLength(frases.length));
        expect(otras.toSet(), hasLength(otras.length));
      }
    });
  });

  group('selector Más / Menos de Pedidos', () {
    final langs = [
      AppLocalizationsEs(),
      AppLocalizationsEn(),
      AppLocalizationsPt(),
      AppLocalizationsFr(),
      AppLocalizationsIt(),
    ];
    test('hay 10 fuentes, sin repetir, en cada idioma', () {
      for (final l in langs) {
        final f = AppConstants.fuentesPedido(l);
        expect(f, hasLength(10));
        expect(f.toSet(), hasLength(10));
      }
    });
    test('arma las frases en cada idioma', () {
      final es = AppLocalizationsEs();
      expect(es.pedirMas('voz'), 'Más voz');
      expect(es.pedirMenos('retorno'), 'Menos retorno');
      expect(AppLocalizationsEn().pedirMas('vocals'), 'More vocals');
      expect(AppLocalizationsFr().pedirMenos('voix'), 'Moins de voix');
    });
    test('el texto enviado entra en el tope de un pedido', () {
      for (final l in langs) {
        for (final f in AppConstants.fuentesPedido(l)) {
          expect(l.pedirMas(f).length, lessThanOrEqualTo(kMaxCaracteresPedido));
          expect(
              l.pedirMenos(f).length, lessThanOrEqualTo(kMaxCaracteresPedido));
        }
      }
    });
    test('capitalizar', () {
      expect(capitalizar('batería'), 'Batería');
      expect(capitalizar(''), '');
    });
  });

  test('tope de pedidos visibles (D-08)',
      () => expect(kMaximoPedidosVisibles, 200));

  group('rolParaMostrar (RQ-11)', () {
    final l = AppLocalizationsEs();
    for (final r in [
      'Músico',
      'Músico y Cantante',
      'Sonidista',
      'Otro',
      'Guitarrista'
    ]) {
      test('"$r" se muestra tal cual en español',
          () => expect(rolParaMostrar(l, r), r));
    }
    test('ignora mayúsculas de los valores antiguos ("músico")', () {
      expect(rolParaMostrar(l, 'músico'), 'Músico');
    });
  });

  group('AppPalette.porClave (RQ-12)', () {
    test('clave conocida',
        () => expect(AppPalette.porClave('consola').key, 'consola'));
    for (final k in [null, 'xx', '']) {
      test('clave "$k" → paleta por defecto',
          () => expect(AppPalette.porClave(k).key, AppPalette.porDefecto.key));
    }
  });

  group('esperarEnvio (RQ-20, disponibilidad)', () {
    test('envío que termina a tiempo → enviado', () async {
      expect(await esperarEnvio(Future<void>.value()), ResultadoEnvio.enviado);
    });

    test('envío que no termina (sin red, queda en cola) → pendiente', () async {
      final nunca = Completer<void>(); // Firestore sin red: ni éxito ni error
      final r = await esperarEnvio(nunca.future,
          espera: const Duration(milliseconds: 50));
      expect(r, ResultadoEnvio.pendiente);
    });

    test('envío que falla → fallo (nunca se muestra "Enviado")', () async {
      final r = await esperarEnvio(
          Future<void>.error(StateError('permission-denied')));
      expect(r, ResultadoEnvio.fallo);
    });

    test('envío lento pero dentro del plazo → enviado', () async {
      final r = await esperarEnvio(
        Future<void>.delayed(const Duration(milliseconds: 20)),
        espera: const Duration(milliseconds: 500),
      );
      expect(r, ResultadoEnvio.enviado);
    });
  });

  group('mostrarAvisoSinConexion (RQ-20)', () {
    final casos = <String, (bool, bool, bool)>{
      'nunca vio el servidor y viene del caché (primera carga) → no avisa': (
        false,
        true,
        false
      ),
      'vio el servidor y ahora viene del caché (se cayó la red) → avisa': (
        true,
        true,
        true
      ),
      'vio el servidor y sigue en línea → no avisa': (true, false, false),
      'volvió la red → deja de avisar': (true, false, false),
    };
    casos.forEach((nombre, c) {
      test(
          nombre,
          () => expect(
              mostrarAvisoSinConexion(vioServidor: c.$1, desdeCache: c.$2),
              c.$3));
    });
  });

  group('Enlace de sala (RQ-02)', () {
    test('lee el código de ?sala=', () {
      expect(
          codigoDeSalaDesdeUri(
              Uri.parse('https://x.github.io/bandasonido/?sala=abcd2345')),
          'ABCD2345');
    });
    final invalidos = [
      'https://x/?sala=ABC',
      'https://x/?sala=ABCD23456',
      'https://x/?sala=AB-D2345',
      'https://x/',
      'https://x/?otra=ABCD2345'
    ];
    for (final u in invalidos) {
      test('"$u" no es un código válido',
          () => expect(codigoDeSalaDesdeUri(Uri.parse(u)), isNull));
    }
    test('el enlace generado vuelve a leerse igual', () {
      final codigo = generarCodigoSala();
      expect(codigoDeSalaDesdeUri(Uri.parse(enlaceDeSala(codigo))), codigo);
    });
    test('el enlace apunta a la versión web publicada', () {
      expect(enlaceDeSala('ABCD2345'), startsWith('https://'));
      expect(enlaceDeSala('ABCD2345'), endsWith('?sala=ABCD2345'));
    });
  });

  group('Versión (RQ-23, desplegabilidad)', () {
    test('kVersionApp coincide con version: de pubspec.yaml', () {
      final pubspec = File('pubspec.yaml').readAsStringSync();
      final linea = RegExp(r'^version:\s*([0-9]+\.[0-9]+\.[0-9]+)\+[0-9]+',
              multiLine: true)
          .firstMatch(pubspec);
      expect(linea, isNotNull, reason: 'pubspec.yaml sin version: X.Y.Z+N');
      expect(kVersionApp, linea!.group(1));
    });
  });

  test('tope de largo de un pedido escrito a mano (RQ-21)',
      () => expect(kMaxCaracteresPedido, 200));

  group('Caché de pistas en el celular (RQ-27, disponibilidad)', () {
    test('claveCache es estable y de 16 caracteres hexadecimales', () {
      const url =
          'https://x.supabase.co/storage/v1/object/public/audios/u1/pista.mp3';
      expect(claveCache(url), claveCache(url));
      expect(RegExp(r'^[0-9a-f]{16}$').hasMatch(claveCache(url)), isTrue);
    });

    test('URLs distintas dan claves distintas', () {
      final claves = {
        for (var i = 0; i < 2000; i++)
          claveCache('https://x.co/audios/$i/pista $i.mp3'),
      };
      expect(claves, hasLength(2000));
    });

    final ahora = DateTime(2026, 10, 25, 12);
    ({String nombre, DateTime fecha}) a(String n, int horasAtras) =>
        (nombre: n, fecha: ahora.subtract(Duration(hours: horasAtras)));

    test('no borra nada si no se pasa del máximo', () {
      final r = archivosParaBorrar([a('1.audio', 1), a('2.audio', 2)], {},
          maximo: 3, ahora: ahora);
      expect(r, isEmpty);
    });

    test('borra las más viejas cuando se pasa del máximo', () {
      final r = archivosParaBorrar(
        [a('nueva.audio', 1), a('media.audio', 5), a('vieja.audio', 9)],
        {},
        maximo: 2,
        ahora: ahora,
      );
      expect(r, ['vieja.audio']);
    });

    test('nunca borra las pistas de la sala actual, aunque sean viejas', () {
      final r = archivosParaBorrar(
        [a('sala1.audio', 100), a('sala2.audio', 90), a('otra.audio', 1)],
        {'sala1.audio', 'sala2.audio'},
        maximo: 2,
        ahora: ahora,
      );
      expect(r, ['otra.audio']);
    });

    test('descargas a medias (.part) solo se borran si tienen más de un día',
        () {
      final r = archivosParaBorrar(
        [a('reciente.part', 2), a('vieja.part', 30), a('ok.audio', 1)],
        {},
        ahora: ahora,
      );
      expect(r, ['vieja.part']);
    });
  });

  group('Eliminar cuenta (RQ-28)', () {
    test('archivosDeCuenta lista solo los documentos con archivo', () {
      final r = archivosDeCuenta([
        {
          'storagePath': 'usuarios/u1/canciones/a.pdf',
          'storageProvider': 'supabase'
        },
        {
          'storagePath': 'usuarios/u1/secuencias/b.mp3',
          'storageProvider': 'supabase'
        },
        {'titulo': 'sin archivo'},
        {'storagePath': ''},
      ]);
      expect(r.length, 2);
      expect(r.first.ruta, 'usuarios/u1/canciones/a.pdf');
      expect(r.first.proveedor, 'supabase');
    });

    test('un archivo sin proveedor es de Firebase (los más viejos)', () {
      final r = archivosDeCuenta([
        {'storagePath': 'usuarios/u1/canciones/viejo.pdf'},
      ]);
      expect(r.single.proveedor, 'firebase');
    });

    test('sin documentos no hay nada que borrar', () {
      expect(archivosDeCuenta([]), isEmpty);
    });
  });

  group('Uso en vivo (RQ-30)', () {
    test('el volumen de las alertas siempre queda entre 0 y 1', () {
      expect(AlertasConfig.volumenValido(0.5), 0.5);
      expect(AlertasConfig.volumenValido(7), 1.0);
      expect(AlertasConfig.volumenValido(-3), 0.0);
      expect(AlertasConfig.volumenValido(double.nan), 1.0);
      expect(const AlertasConfig().copyWith(volumen: 9).volumen, 1.0);
    });

    test('las alertas arrancan todas activadas', () {
      const c = AlertasConfig();
      expect([c.sonido, c.vibracion, c.destello], everyElement(isTrue));
      expect(c.volumen, 1.0);
    });

    test('un pedido urgente vibra más que uno normal', () {
      int total(List<int> p) => p.fold(0, (a, b) => a + b);
      expect(total(patronVibracion(urgente: true)),
          greaterThan(total(patronVibracion(urgente: false))));
      expect(patronVibracion(urgente: true).first, 0);
    });

    test('estado del pedido: enviado, visto y atendido', () {
      expect(estadoDePedido({}), EstadoPedido.enviado);
      expect(estadoDePedido({'visto': true}), EstadoPedido.visto);
      expect(estadoDePedido({'visto': true, 'atendido': true}),
          EstadoPedido.atendido);
      expect(estadoDePedido({'atendido': true}), EstadoPedido.atendido);
      expect(estadoDePedido({'visto': false, 'atendido': false}),
          EstadoPedido.enviado);
    });

    test('hay 5 respuestas rápidas distintas y con texto', () {
      final r = respuestasRapidas(AppLocalizationsEs());
      expect(r.length, 5);
      expect(r.toSet().length, 5);
      expect(r, everyElement(isNotEmpty));
    });

    test('el modo show se activa y se desactiva', () {
      expect(ModoShow.bloqueado.value, isFalse);
      ModoShow.bloqueado.value = true;
      expect(ModoShow.bloqueado.value, isTrue);
      ModoShow.desactivar();
      expect(ModoShow.bloqueado.value, isFalse);
    });
  });

  group('Título sugerido al subir un archivo', () {
    test('es el nombre del archivo sin la extensión', () {
      expect(
          tituloDesdeArchivo('Jesús es el nombre.pdf'), 'Jesús es el nombre');
      expect(tituloDesdeArchivo('QA_prueba.PDF'), 'QA_prueba');
    });

    test('solo quita la última extensión', () {
      expect(tituloDesdeArchivo('Canción v2.final.pdf'), 'Canción v2.final');
    });

    test('sin extensión o con nombre que empieza con punto no se rompe', () {
      expect(tituloDesdeArchivo('sin_extension'), 'sin_extension');
      expect(tituloDesdeArchivo('.oculto'), '.oculto');
      expect(tituloDesdeArchivo('  espacio .pdf '), 'espacio');
      expect(tituloDesdeArchivo(''), '');
    });
  });

  group('Detección de tonalidad al subir una canción', () {
    String? k(String texto) => DetectorTonalidad.detectar(texto);

    test('respeta la tonalidad que declara el texto', () {
      expect(k('Tono: G\nC G Am F'), 'G');
      expect(k('Key of Am\nletra'), 'Am');
      expect(k('Tonalidad Bb'), 'Bb');
      expect(k('Jesús es el nombre (Dm)\nletra sin acordes'), 'Dm');
      expect(k('QA Prueba (G)\n\nG D\nhola'), 'G');
    });

    test('una palabra suelta después de "tono" no cuenta como tonalidad', () {
      expect(k('Tono bajo y suave\nletra'), isNull);
    });

    test('alístate (acordes reales) es Dm', () {
      const texto = '''
Intro Dm Gm A Dm

Verso1
  Dm
Alístate, que pronto viene el Rey
    Gm
En majestad, ya pronto viene el Rey
      A
Él viene ya, Él viene ya, Él viene ya
    A   G  F  E  Dm  A/C# C G/B
El Rey pronto vendrá

Coro
      Dm  A/C#    C  G/B
//Hay gozo en los cielos
     Dm   A/C#    C  G/B
 Hay fiesta en la tierra
        Gm        A
El Rey pronto vendrá//
''';
      expect(k(texto), 'Dm');
    });

    test('canción clásica en sol mayor', () {
      expect(k('G  G7  C  G\nAmazing\nEm  D  G\ngrace'), 'G');
    });

    test('Am F C G suelto es ambiguo (Do mayor o La menor): no se arriesga',
        () {
      expect(k('Am F C G\nletra\nAm F C G'), isNull);
    });

    test('si termina en el acorde de la tónica, se decide por ella', () {
      expect(k('Am F C G\nletra\nAm F C G Am'), 'Am');
      expect(k('C G Am F\nletra\nC G Am F C'), 'C');
    });

    test('bemoles: Bb F Gm Eb', () {
      expect(k('Bb F Gm Eb\nletra\nBb F Eb Bb'), 'Bb');
    });

    test('acordes entre corchetes', () {
      expect(k('[G]Sobre [D]el [Em]mar [C]va\n[G]la [D]luz [C]y [G]sol'), 'G');
    });

    test('notación latina', () {
      expect(k('Rem Sol La Rem\nletra\nRem Sol La Rem'), 'Dm');
    });

    test('con pocos acordes no se arriesga', () {
      expect(k('C G'), isNull);
      expect(k('letra sin ningún acorde'), isNull);
      expect(k(''), isNull);
    });

    test('si hay dudas entre dos tonalidades devuelve null', () {
      // C y F alternando sin pista de cuál es la tónica
      expect(k('C F\nF C\nC F'), anyOf(isNull, 'C', 'F'));
    });
  });

  group('Cifrados con acordes opcionales entre paréntesis (Enganchado coritos)',
      () {
    const enganchado = '''
Dm
//Hay victoria, hay victoria
                    (Bb)
Hay victoria en el Nombre
      A
De Jesús

  Dm                    D⁷
No podrá, el enemigo dañar
            Gm
A nuestras almas

Porque hay victoria
              Dm
Porque hay victoria
       A
Hay victoria en el Nombre
    Dm
De Jesús

   Dm
//No puede está triste
                 (Bb)       A
Un corazón que alaba a Cristo
 Dm              (Bb)     A
//Ven,ven,ven Espíritu divino
''';

    test('una línea que es solo "(Bb)" no se toma como tonalidad: es Dm', () {
      expect(DetectorTonalidad.detectar(enganchado), 'Dm');
    });

    test('un título con la tonalidad entre paréntesis sigue valiendo', () {
      expect(
          DetectorTonalidad.detectar('Enganchado coritos (Dm)\nletra'), 'Dm');
    });

    test('la tonalidad entre paréntesis solo vale en la primera línea', () {
      expect(DetectorTonalidad.detectar('Dm\nSiento gozo (Bb)\nletra'), isNull);
    });

    test('los acordes con superíndice (D⁷) cuentan como acordes', () {
      expect(
          DetectorTonalidad.detectar('Dm D⁷ Gm Dm\nletra\nDm A Dm D⁷ Gm A Dm'),
          'Dm');
    });

    test('el transpositor también transpone los acordes entre paréntesis', () {
      expect(ChordTransposer.transponerTexto('Dm        (Bb)    A', 2),
          'Em        (C)     B');
      expect(ChordTransposer.hayAcordes('  (Bb)  '), isTrue);
    });

    test('un paréntesis que no es acorde se deja igual', () {
      expect(ChordTransposer.transponerTexto('(coro)', 2), '(coro)');
    });
  });

  group('Enganchado Padre nuestro / Mi mayor necesidad / Yo adoro al Rey', () {
    const padre = '''
Intro E C#m A x2
Verso
        E E F#
Padre Nuestro del cielo
     A            B
Tu Nombre santo es
      E E F#
Que venga tu reino
   A         B
Y has tu voluntad

Coro
 A         F#m     C#m
Aquí como es en el cielo
         B
Que el cielo venga
 A         F#m      C#m
Aquí como es en el cielo
     B           E
El cielo venga aquí
Puente¹
            A
//El Cielo aquí,
        C#m   B
Tu reino aquí//
Instrumental C#m A E B  x4
              C#m
////Espíritu Santo,
        A
Te anhelamos
          E
Te necesitamos
         B
Ven a reinar////

Instrumental C#m  F#m  G#m  C#m  x4
C#m             F#m
////Levanto mis manos
G#m               C#m
Tu rostro quiero ver////
         C#m      F#m
////Oh Señor, oh Señor
     Eb°     G#⁷       C#m
Tu gloria llena la tierra///
''';

    test(
        'Mi mayor y Do# menor usan los mismos acordes: se elige por el primero',
        () {
      expect(DetectorTonalidad.detectar(padre), 'E');
    });

    test('empezando por el Do# menor se elige Do# menor', () {
      final alReves =
          padre.replaceFirst('Intro E C#m A x2', 'Intro C#m A E x2');
      expect(DetectorTonalidad.detectar(alReves), 'C#m');
    });
  });

  group('Cifrado desde PDF: respaldo por corridas (Grande y fuerte)', () {
    // Datos reales de un PDF exportado de un editor en línea: el extractor con
    // posiciones mezclaba las letras de los acordes con las de la letra.
    final layout = [
      'intro Am F E x4',
      '',
      'verso',
      ' Am F E Am F E',
      '////Grande y fuerte es nuestro Dios////',
      '',
      'coro',
      'Dm G',
      'Vestido en Majestad',
    ];
    final corridas = [
      'intro Am F ',
      'E',
      ' ',
      'x4',
      ' ',
      ' ',
      'verso',
      ' ',
      '   ',
      'Am         ',
      'F ',
      '  ',
      'E',
      '       ',
      '  ',
      '  ',
      'Am  F ',
      'E',
      ' ',
      '////Grande y fuerte es nuestro Dios////',
      ' ',
      ' ',
      'coro',
      ' ',
      'Dm',
      '            ',
      'G',
      ' ',
      'Vestido en Majestad',
      ' ',
    ];

    test('conserva los espacios exactos entre acordes y no agrega sangría', () {
      expect(CifradoPdfExtractor.reconstruirFilas(layout, corridas), [
        'intro Am F E x4',
        '',
        'verso',
        '   Am         F   E           Am  F E',
        '////Grande y fuerte es nuestro Dios////',
        '',
        'coro',
        'Dm            G',
        'Vestido en Majestad',
      ]);
    });

    test('si los caracteres no coinciden no inventa nada (null)', () {
      expect(
          CifradoPdfExtractor.reconstruirFilas(
              layout, ['otra cosa', 'distinta']),
          isNull);
    });

    test('mismosCaracteres detecta letras perdidas o mezcladas', () {
      expect(CifradoPdfExtractor.mismosCaracteres('Dm G\nHola', 'Hola  Dm  G'),
          isTrue);
      expect(
          CifradoPdfExtractor.mismosCaracteres(
              'Dm G Hola mundo cruel', 'Dm G Hola'),
          isFalse);
      expect(CifradoPdfExtractor.mismosCaracteres('', ''), isFalse);
    });
  });

  group('Acordes dentro de paréntesis y con "x2"', () {
    test('un grupo que se repite se transpone entero: (Am F E)x2', () {
      expect(ChordTransposer.transponerTexto('F  G  (Am F E)x2', 2),
          'G  A  (Bm G F#)x2');
    });

    test('los acordes opcionales siguen funcionando: (Bb)', () {
      expect(
          ChordTransposer.transponerTexto('Dm   (Bb)   A', 2), 'Em   (C)    B');
    });

    test('"x4" y otras palabras no se tocan', () {
      expect(ChordTransposer.transponerTexto('intro Am F E x4', 2),
          'intro Bm G F# x4');
    });

    test('el detector de tonalidad cuenta los acordes del grupo', () {
      expect(
          DetectorTonalidad.detectar(
              'Am F E Am\nletra\nDm G (Am F E)x2\nAm F E Am'),
          isNotNull);
    });
  });

  group('Cola de subida de varios PDF (primero confirmar todos, después subir)',
      () {
    Future<ResumenCola> correr(
      List<String> archivos, {
      required Map<String, AccionCola> decisiones,
      Set<String> fallan = const {},
      Set<String> reintentos = const {},
      List<String>? subidos,
      List<String>? orden,
    }) {
      final intentos = <String, int>{};
      return procesarColaDeSubida<String>(
        archivos,
        confirmar: (a, i, total) async {
          orden?.add('confirmar $a ${i + 1}/$total');
          return decisiones[a] ?? AccionCola.aceptar;
        },
        subir: (a) async {
          intentos[a] = (intentos[a] ?? 0) + 1;
          // Falla la primera vez si está en "fallan".
          if (fallan.contains(a) && intentos[a] == 1) {
            throw Exception('sin red');
          }
          if (fallan.contains(a) && !reintentos.contains(a)) {
            throw Exception('sin red');
          }
          subidos?.add(a);
        },
        reintentarAlFallar: (a, e) async => reintentos.contains(a),
      );
    }

    test('acepta todos y los sube en orden, uno por vez', () async {
      final orden = <String>[];
      final subidos = <String>[];
      final r = await correr(['a', 'b', 'c'],
          decisiones: {}, subidos: subidos, orden: orden);
      expect(subidos, ['a', 'b', 'c']);
      expect(orden, ['confirmar a 1/3', 'confirmar b 2/3', 'confirmar c 3/3']);
      expect((r.subidos, r.omitidos, r.sinProcesar), (3, 0, 0));
    });

    test(
        'primero se confirman todos y después se sube, sin esperar entre medio',
        () async {
      final eventos = <String>[];
      await procesarColaDeSubida<String>(
        ['a', 'b', 'c'],
        confirmar: (a, i, total) async {
          eventos.add('confirmar $a');
          return AccionCola.aceptar;
        },
        subir: (a) async => eventos.add('subir $a'),
        reintentarAlFallar: (a, e) async => false,
      );
      expect(eventos, [
        'confirmar a',
        'confirmar b',
        'confirmar c',
        'subir a',
        'subir b',
        'subir c',
      ]);
    });

    test('omitir uno sigue con el próximo', () async {
      final subidos = <String>[];
      final r = await correr(['a', 'b', 'c'],
          decisiones: {'b': AccionCola.omitir}, subidos: subidos);
      expect(subidos, ['a', 'c']);
      expect((r.subidos, r.omitidos, r.sinProcesar), (2, 1, 0));
    });

    test('cancelar todos descarta los que quedan y conserva lo ya subido',
        () async {
      final subidos = <String>[];
      final r = await correr(['a', 'b', 'c', 'd'],
          decisiones: {'c': AccionCola.cancelarTodos}, subidos: subidos);
      expect(subidos, ['a', 'b']);
      expect((r.subidos, r.omitidos, r.sinProcesar), (2, 0, 2));
    });

    test('si una subida falla y se reintenta, se sube y la cola sigue',
        () async {
      final subidos = <String>[];
      final r = await correr(['a', 'b', 'c'],
          decisiones: {}, fallan: {'b'}, reintentos: {'b'}, subidos: subidos);
      expect(subidos, ['a', 'b', 'c']);
      expect((r.subidos, r.omitidos, r.sinProcesar), (3, 0, 0));
    });

    test('si una subida falla y se omite, no se pierde el resto', () async {
      final subidos = <String>[];
      final r = await correr(['a', 'b', 'c'],
          decisiones: {}, fallan: {'b'}, subidos: subidos);
      expect(subidos, ['a', 'c']);
      expect((r.subidos, r.omitidos, r.sinProcesar), (2, 1, 0));
    });

    test('una cola vacía no hace nada', () async {
      final r = await correr([], decisiones: {});
      expect((r.subidos, r.omitidos, r.sinProcesar), (0, 0, 0));
    });
  });

  group('Buscador por título (RQ-33)', () {
    final canciones = <Map<String, dynamic>>[
      {'titulo': 'Amor eterno', 'tonalidad': 'G'},
      {'titulo': 'Mi gran amor', 'tonalidad': 'Dm'},
      {'titulo': 'Sin amor', 'tonalidad': 'A'},
      {'titulo': 'Amorcito', 'tonalidad': 'E'},
      {'titulo': 'Corazón de fuego', 'tonalidad': 'Dm'},
      {'titulo': 'Glorioso día', 'tonalidad': 'D'},
    ];
    List<String> buscar(String q, {String tonalidad = ''}) =>
        RepertorioService.filtrarPorTituloYTonalidad(canciones,
                titulo: q, tonalidad: tonalidad)
            .map((c) => c['titulo'] as String)
            .toList();

    test('"amor" encuentra todas las que lo contienen en cualquier parte', () {
      expect(buscar('amor'),
          ['Amor eterno', 'Mi gran amor', 'Sin amor', 'Amorcito']);
    });

    test('no distingue mayúsculas ni tildes', () {
      final base = buscar('amor');
      expect(buscar('AMOR'), base);
      expect(buscar('Ámor'), base);
      expect(buscar('corazon'), ['Corazón de fuego']);
      expect(buscar('GLORIOSO DIA'), ['Glorioso día']);
      expect(buscar('día'), ['Glorioso día']);
    });

    test('varias palabras: todas, en cualquier orden', () {
      expect(buscar('amor eterno'), ['Amor eterno']);
      expect(buscar('eterno amor'), ['Amor eterno']);
      expect(buscar('gran amor'), ['Mi gran amor']);
      expect(buscar('amor fuego'), isEmpty);
    });

    test('el mismo campo también filtra por tonalidad si coincide entera', () {
      expect(buscar('dm'), ['Mi gran amor', 'Corazón de fuego']);
      expect(buscar('amor dm'), ['Mi gran amor']);
      // "a" no trae todas las de tonalidad A: solo es palabra del título o la tonalidad exacta
      expect(buscar('a'), canciones.map((c) => c['titulo']).toList());
    });

    test('el campo de tonalidad sigue funcionando aparte', () {
      expect(buscar('', tonalidad: 'Dm'), ['Mi gran amor', 'Corazón de fuego']);
      expect(buscar('amor', tonalidad: 'e'), ['Amorcito']);
    });

    test('con el campo vacío o solo espacios muestra todo', () {
      expect(buscar('').length, canciones.length);
      expect(buscar('   ').length, canciones.length);
    });

    test('la normalización conserva las posiciones del texto original', () {
      for (final t in ['Corazón de fuego', 'Ñandú Über', 'ÁÉÍÓÚ àèìòù']) {
        expect(normalizarBusqueda(t).length, t.length);
      }
      expect(normalizarBusqueda('Corazón'), 'corazon');
    });

    test('rangos resaltados: posiciones en el título original', () {
      expect(rangosCoincidentes('Amor eterno', 'amor'), [(0, 4)]);
      expect(rangosCoincidentes('Mi gran amor', 'amor'), [(8, 12)]);
      expect(rangosCoincidentes('Corazón de fuego', 'corazon fuego'),
          [(0, 7), (11, 16)]);
      expect(rangosCoincidentes('Amor amor', 'amor'), [(0, 4), (5, 9)]);
    });

    test('rangos que se pisan se unen', () {
      expect(rangosCoincidentes('Gloria', 'glo lor'), [(0, 4)]);
    });

    test('sin coincidencias o sin búsqueda no hay rangos', () {
      expect(rangosCoincidentes('Amor eterno', 'zzz'), isEmpty);
      expect(rangosCoincidentes('Amor eterno', ''), isEmpty);
    });

    test('una lista larga se filtra al instante', () {
      final muchas = [
        for (var i = 0; i < 5000; i++)
          {'titulo': 'Canción número $i del amor', 'tonalidad': 'C'},
      ];
      final reloj = Stopwatch()..start();
      final r = RepertorioService.filtrarPorTituloYTonalidad(muchas,
          titulo: 'numero 4999 amor', tonalidad: '');
      reloj.stop();
      expect(r.length, 1);
      expect(reloj.elapsedMilliseconds, lessThan(500));
    });
  });

  group('Acordes: gramática ampliada y revisión (B-43)', () {
    test('se transponen acordes complejos que antes no se reconocían', () {
      expect(
          ChordTransposer.transponerTexto(
              'C7sus4  G7(b9)  C6/9  Am7(add9)  A7M', 2),
          'D7sus4  A7(b9)  D6/9  Bm7(add9)  B7M');
      expect(ChordTransposer.esLineaDeAcordes('C7sus4  G7(b9)  Dm7b5'), isTrue);
    });
    test('las palabras de la letra no se confunden con acordes', () {
      for (final l in ['Bad Dad Cafe', 'Ella am la', 'Dime que sí']) {
        expect(ChordTransposer.esLineaDeAcordes(l), isFalse, reason: l);
      }
    });
    test('un acorde absurdamente largo no cuelga la búsqueda', () {
      final reloj = Stopwatch()..start();
      final raro = 'C${'9' * 20000}x';
      expect(ChordTransposer.esLineaDeAcordes('$raro  Am'), isFalse);
      expect(reloj.elapsedMilliseconds, lessThan(1000));
    });

    test('corrige raíz en minúscula, H alemán y símbolos ♯ ♭', () {
      expect(RevisorDeAcordes.aplicar('Am  F  c  G'), 'Am  F  C  G');
      expect(RevisorDeAcordes.aplicar('am  F  C  G'), 'Am  F  C  G');
      expect(RevisorDeAcordes.aplicar('Hm  E  F#m'), 'Bm  E  F#m');
      expect(RevisorDeAcordes.aplicar('B♭  F♯m  E'), 'Bb  F#m  E');
      expect(RevisorDeAcordes.aplicar('(am)  F  C'), '(Am)  F  C');
    });
    test('revisar dice qué, dónde y por qué', () {
      final p = RevisorDeAcordes.revisar('Letra de la canción\nAm  F  c  G');
      expect(p, hasLength(1));
      expect(p.single.linea, 1);
      expect(p.single.columna, 7);
      expect(p.single.original, 'c');
      expect(p.single.sugerencia, 'C');
      expect(p.single.motivo, MotivoAcorde.minuscula);
    });
    test(
        'no toca la letra ni las líneas dudosas ni los acordes entre corchetes',
        () {
      const texto =
          'a la mi sol\nEl señor es mi pastor\nAm  la\nAma[c]zing gra[g]ce';
      expect(RevisorDeAcordes.revisar(texto), isEmpty);
      expect(RevisorDeAcordes.aplicar(texto), texto);
    });
    test('un acorde corregido más largo empuja al siguiente sin pisarlo', () {
      expect(RevisorDeAcordes.aplicar('Am F C c♯m'), 'Am F C C#m');
    });
  });

  group('Importar y exportar canciones (B-21)', () {
    test('ChordPro: los acordes de arriba pasan a ir dentro de la letra', () {
      const c =
          CancionTexto('Sublime gracia', 'G', 'G       Em\nSublime gracia');
      expect(ChordPro.exportar(c),
          '{title: Sublime gracia}\n{key: G}\n[G]Sublime [Em]gracia');
    });
    test('ChordPro: ida y vuelta conserva título, tonalidad y cifrado', () {
      const c = CancionTexto('Sublime gracia', 'G',
          'Intro\nC G\n\nG       Em\nSublime gracia\nC   D\nque dulce suena');
      final salida = ChordPro.importar(ChordPro.exportar(c));
      expect(salida, hasLength(1));
      expect(salida.single.titulo, 'Sublime gracia');
      expect(salida.single.tonalidad, 'G');
      expect(salida.single.cifrado, c.cifrado);
    });
    test('importar entiende varias canciones, comentarios y acordes sueltos',
        () {
      const texto =
          '# un comentario\n{title: Uno}\n{key: Dm}\n{comment: Coro}\n[Dm] [Am]\n[Dm]Hola [Am]mundo\n'
          '{new_song}\n{t: Dos}\n[C]Chau\n';
      final r = ChordPro.importar(texto);
      expect(r.map((c) => c.titulo), ['Uno', 'Dos']);
      expect(r[0].tonalidad, 'Dm');
      expect(r[0].cifrado, 'Coro\nDm Am\nDm   Am\nHola mundo');
      expect(r[1].cifrado, 'C\nChau');
    });
    test('importar usa el título de respaldo y detecta la tonalidad', () {
      final r = ChordPro.importar(
          '[Am]Hola [F]mundo [C]hoy [G]bien\n[Am]Otra [F]vez [C]mas [G]fuerte\n'
          '[Am]Y [G]asi [F]va [Am]todo',
          titulo: 'mi archivo');
      expect(r.single.titulo, 'mi archivo');
      expect(r.single.tonalidad, isNotEmpty);
    });
    test('un archivo vacío no da canciones', () {
      expect(ChordPro.importar('  \n\n'), isEmpty);
    });

    test('copia de respaldo: ida y vuelta y rechazo de lo que no es una copia',
        () {
      const canciones = [
        CancionTexto('Uno', 'Dm', 'Dm\nHola'),
        CancionTexto('Dos', '', ''),
      ];
      final json = CopiaRepertorio.exportar(canciones,
          ahora: DateTime.utc(2026, 11, 12));
      expect(json, contains('2026-11-12T00:00:00.000Z'));
      final r = CopiaRepertorio.importar(json)!;
      expect(r.map((c) => c.titulo), ['Uno', 'Dos']);
      expect(r.first.cifrado, 'Dm\nHola');
      expect(CopiaRepertorio.importar('no es json'), isNull);
      expect(CopiaRepertorio.importar('{"app":"otra","canciones":[]}'), isNull);
    });

    test('pdfDesdeCifrado arma un PDF de varias páginas con el texto',
        () async {
      final cifrado =
          [for (var i = 0; i < 150; i++) 'Linea $i de la cancion'].join('\n');
      final bytes = await pdfDesdeCifrado('Mi canción', cifrado);
      expect(String.fromCharCodes(bytes.sublist(0, 5)), '%PDF-');
      final doc = sf.PdfDocument(inputBytes: bytes);
      expect(doc.pages.count, greaterThan(1));
      doc.dispose();
      expect(RepertorioService.extraerTextoPdf(bytes), contains('Linea 0'));
    });
  });

  group('Enlace de sala', () {
    test('enlaceDeSala y codigoDeSalaDesdeUri son inversas', () {
      const codigo = 'ABCD2345';
      expect(codigoDeSalaDesdeUri(Uri.parse(enlaceDeSala(codigo))), codigo);
    });
    test('el código se normaliza y se rechaza lo que no sirve', () {
      expect(codigoDeSalaDesdeUri(Uri.parse('https://x.test/?sala=abcd2345')),
          'ABCD2345');
      expect(codigoDeSalaDesdeUri(Uri.parse('https://x.test/?sala=corto')),
          isNull);
      expect(codigoDeSalaDesdeUri(Uri.parse('https://x.test/?sala=ABCD-345')),
          isNull);
      expect(codigoDeSalaDesdeUri(Uri.parse('https://x.test/')), isNull);
    });
  });

  group('Archivos: límites, cuota y almacenamiento (PLAN_COSTOS.md)', () {
    // Cabecera de un cuadro MP3 (MPEG1, capa III): FF FB, byte de bitrate, 00.
    Uint8List mp3(int byteBitrate, {List<int> antes = const []}) =>
        Uint8List.fromList(
            [...antes, 0xFF, 0xFB, byteBitrate, 0x00, 0, 0, 0, 0]);

    test('kbpsDeMp3 lee el bitrate del primer cuadro', () {
      expect(kbpsDeMp3(mp3(0x90)), 128);
      expect(kbpsDeMp3(mp3(0xB0)), 192);
      expect(kbpsDeMp3(mp3(0xE0)), 320);
    });

    test('kbpsDeMp3 salta la etiqueta ID3 del principio', () {
      // "ID3", versión, banderas y tamaño 5 (syncsafe) + 5 bytes de etiqueta.
      final id3 = [0x49, 0x44, 0x33, 4, 0, 0, 0, 0, 0, 5, 1, 2, 3, 4, 5];
      expect(kbpsDeMp3(mp3(0xB0, antes: id3)), 192);
    });

    test('kbpsDeMp3 devuelve null si no es un MP3', () {
      expect(kbpsDeMp3(Uint8List.fromList(List.filled(100, 0))), isNull);
      expect(kbpsDeMp3(Uint8List.fromList('RIFFxxxxWAVE'.codeUnits)), isNull);
      // Bitrate 0 (libre) y 15 (inválido) no valen.
      expect(kbpsDeMp3(mp3(0x00)), isNull);
      expect(kbpsDeMp3(mp3(0xF0)), isNull);
    });

    test('audioYaEsEstandar: solo MP3 de hasta 192 kbps y tamaño permitido',
        () {
      expect(audioYaEsEstandar('tema.mp3', mp3(0x90)), isTrue);
      expect(audioYaEsEstandar('TEMA.MP3', mp3(0xB0)), isTrue);
      expect(audioYaEsEstandar('tema.mp3', mp3(0xE0)), isFalse); // 320 kbps
      expect(audioYaEsEstandar('tema.wav', mp3(0x90)), isFalse);
      expect(audioYaEsEstandar('tema.m4a', mp3(0x90)), isFalse);
      final grande = Uint8List(kMaxBytesAudio + 1)..setAll(0, mp3(0x90));
      expect(audioYaEsEstandar('tema.mp3', grande), isFalse);
    });

    test('cuota: suma el campo bytes y avisa al pasarse', () {
      expect(CuotaArchivos.usoDe([]), 0);
      expect(
          CuotaArchivos.usoDe([
            {'bytes': 1000},
            {'bytes': 2500.0},
            {'titulo': 'viejo sin bytes'},
          ]),
          3500);
      expect(CuotaArchivos.excede(100, 50, cuota: 150), isFalse);
      expect(CuotaArchivos.excede(100, 51, cuota: 150), isTrue);
      expect(CuotaArchivos.excede(0, kCuotaBytesPorUsuario), isFalse);
      expect(CuotaArchivos.excede(1, kCuotaBytesPorUsuario), isTrue);
    });

    test('ArchivosR2.uri codifica cada tramo de la ruta', () {
      final u = ArchivosR2.uri('usuarios/u1/canciones/mi canción.pdf');
      expect(
          u.path, endsWith('/o/usuarios/u1/canciones/mi%20canci%C3%B3n.pdf'));
    });

    test('ArchivosR2.errorDe distingue archivo grande, sin espacio y otros',
        () {
      expect(
          ArchivosR2.errorDe(http.Response('', 413,
              headers: {'x-bytes': '600', 'x-maximo': '500'})),
          isA<ArchivoDemasiadoGrande>()
              .having((e) => e.bytes, 'bytes', 600)
              .having((e) => e.maximo, 'maximo', 500));
      expect(
          ArchivosR2.errorDe(http.Response('', 507,
              headers: {'x-usado': '90', 'x-cuota': '100'})),
          isA<EspacioInsuficiente>()
              .having((e) => e.usado, 'usado', 90)
              .having((e) => e.cuota, 'cuota', 100));
      final otro = ArchivosR2.errorDe(http.Response('roto', 500));
      expect(otro, isNot(isA<ArchivoDemasiadoGrande>()));
      expect(otro.toString(), contains('500'));
    });

    test('huellaDeArchivo: SHA-256 conocido, estable y sensible a un solo byte',
        () {
      // Vectores de la especificación de SHA-256.
      expect(huellaDeArchivo(Uint8List(0)),
          'e3b0c44298fc1c149afbf4c8996fb92427ae41e4649b934ca495991b7852b855');
      expect(huellaDeArchivo(Uint8List.fromList('abc'.codeUnits)),
          'ba7816bf8f01cfea414140de5dae2223b00361a396177a9cb410ff61f20015ad');
      final a = Uint8List.fromList(List.generate(1000, (i) => i % 256));
      final b = Uint8List.fromList(a)..[500] ^= 1;
      expect(huellaDeArchivo(a), huellaDeArchivo(Uint8List.fromList(a)));
      expect(huellaDeArchivo(a), isNot(huellaDeArchivo(b)));
      expect(huellaDeArchivo(a), hasLength(64));
    });

    test('respuestasAlDesafio: una huella por trozo, dependiente del contenido',
        () {
      final a = Uint8List.fromList(List.generate(500, (i) => i % 251));
      final r = respuestasAlDesafio(a, [
        [0, 64],
        [100, 64],
        [436, 64],
      ]);
      expect(r, hasLength(3));
      expect(r[0], huellaDeArchivo(Uint8List.sublistView(a, 0, 64)));
      expect(r[2], huellaDeArchivo(Uint8List.sublistView(a, 436, 500)));
      expect(r.toSet(), hasLength(3));
      // Un archivo distinto en esos trozos da otras respuestas.
      final b = Uint8List.fromList(a)..[10] ^= 1;
      expect(
          respuestasAlDesafio(b, [
            [0, 64]
          ]),
          isNot([r[0]]));
      expect(
          respuestasAlDesafio(b, [
            [100, 64]
          ]),
          [r[1]]);
    });

    test('huellaDeArchivo de un audio de 30 MB tarda poco', () {
      final reloj = Stopwatch()..start();
      huellaDeArchivo(Uint8List(kMaxBytesAudio));
      expect(reloj.elapsedMilliseconds, lessThan(3000));
    });

    test('validarPesoPdf deja pasar hasta 5 MB y rechaza lo que pase', () {
      validarPesoPdf(Uint8List(1000));
      validarPesoPdf(Uint8List(kMaxBytesPdf));
      expect(() => validarPesoPdf(Uint8List(kMaxBytesPdf + 1)),
          throwsA(isA<ArchivoDemasiadoGrande>()));
    });

    test(
        'la caché guarda más archivos: 30 pistas se conservan, sobran las viejas',
        () {
      final base = DateTime(2026, 11, 1);
      final existentes = [
        for (var i = 0; i < 35; i++)
          (nombre: 'a$i.audio', fecha: base.add(Duration(days: i)))
      ];
      final borrar =
          archivosParaBorrar(existentes, {}, maximo: 30, ahora: base);
      expect(borrar.length, 5);
      expect(borrar, containsAll(['a0.audio', 'a4.audio']));
    });
  });

  group('Compresión de audio en Android', () {
    final l = AppLocalizationsEs();

    test('un audio demasiado largo dice el tamaño máximo', () {
      final m = mensajeErrorAudio(l, 'muy_largo');
      expect(m, contains('dura demasiado'));
      expect(m, contains(SecuenciasService.formatearMb(kMaxBytesAudio)));
    });

    test('cualquier otro fallo recomienda MP3 o WAV de 16 bits', () {
      for (final codigo in ['no_soportado', 'error', 'otro']) {
        expect(mensajeErrorAudio(l, codigo), contains('MP3'));
        expect(mensajeErrorAudio(l, codigo), contains('16 bits'));
      }
    });

    test('lo que se elige puede ser mucho más grande que lo que se sube', () {
      expect(kMaxBytesAudioOriginal, greaterThan(kMaxBytesAudio));
      // Un WAV de 10 minutos (44,1 kHz, 16 bits, estéreo) se puede elegir...
      const wavDeDiezMinutos = 10 * 60 * 44100 * 4;
      expect(wavDeDiezMinutos, lessThan(kMaxBytesAudioOriginal));
      // ...y comprimido a 128 kbps entra en el tope de subida.
      const aacDeDiezMinutos = 10 * 60 * 128 * 1000 ~/ 8;
      expect(
          aacDeDiezMinutos, lessThan(SecuenciasService.tamanoObjetivoMp3Bytes));
    });

    test('con 128 kbps entran unos 30 minutos en el objetivo de 28 MB', () {
      const segundos = SecuenciasService.tamanoObjetivoMp3Bytes *
          8 ~/
          (kKbpsAudioAndroid * 1000);
      expect(segundos ~/ 60, greaterThan(28));
    });
  });

  group('Tono de las secuencias en Android', () {
    test('factorDeTono: una octava es el doble y la mitad', () {
      expect(factorDeTono(0), 1.0);
      expect(factorDeTono(12), closeTo(2.0, 1e-9));
      expect(factorDeTono(-12), closeTo(0.5, 1e-9));
    });

    test('factorDeTono: un semitono es la raíz doceava de 2 y es simétrico',
        () {
      expect(factorDeTono(1), closeTo(1.059463, 1e-6));
      for (var n = 1; n <= 12; n++) {
        expect(factorDeTono(n) * factorDeTono(-n), closeTo(1.0, 1e-9));
      }
    });

    PlayerState traducir(bool sonando, ja.ProcessingState proceso,
            {bool detenido = false}) =>
        estadoDesdeJustAudio(ja.PlayerState(sonando, proceso),
            detenido: detenido);

    test('sonando y en pausa', () {
      expect(traducir(true, ja.ProcessingState.ready), PlayerState.playing);
      expect(traducir(false, ja.ProcessingState.ready), PlayerState.paused);
      // Mientras carga o llena el búfer sigue contando como sonando si se pidió.
      expect(traducir(true, ja.ProcessingState.buffering), PlayerState.playing);
      expect(traducir(true, ja.ProcessingState.loading), PlayerState.playing);
    });

    test('al terminar, aunque just_audio deje "sonando", es completado', () {
      expect(
          traducir(true, ja.ProcessingState.completed), PlayerState.completed);
      expect(
          traducir(false, ja.ProcessingState.completed), PlayerState.completed);
    });

    test('sin pista o detenida a propósito es detenido, no en pausa', () {
      expect(traducir(false, ja.ProcessingState.idle), PlayerState.stopped);
      expect(traducir(false, ja.ProcessingState.ready, detenido: true),
          PlayerState.stopped);
    });

    test('Android admite tono; la web usa su propio reproductor', () {
      // En las pruebas la plataforma es Android por defecto y no es web.
      expect(ReproductorSecuencias.soportaTono, isTrue);
    });
  });

  group('Pro gratis por mail', () {
    test('emailValido acepta mails normales y rechaza los dudosos', () {
      expect(ProGratisService.emailValido('Ana.Perez+x@Gmail.com'), isTrue);
      expect(ProGratisService.emailValido(' ana@mail.com '), isTrue);
      expect(ProGratisService.emailValido('ana@mail'), isFalse);
      expect(ProGratisService.emailValido('a/b@mail.com'), isFalse);
      expect(ProGratisService.emailValido('ana @mail.com'), isFalse);
      expect(ProGratisService.emailValido(''), isFalse);
    });

    test('normalizar pasa a minúsculas y saca espacios', () {
      expect(ProGratisService.normalizar('  Ana@Mail.COM '), 'ana@mail.com');
    });

    test('combinarOr espera a los dos y vale sí si alguno es sí', () async {
      final a = StreamController<bool>();
      final b = StreamController<bool>();
      final salida = <bool>[];
      final sub = combinarOr(a.stream, b.stream).listen(salida.add);
      a.add(false);
      await Future<void>.delayed(Duration.zero);
      expect(salida, isEmpty); // todavía falta la respuesta de b
      b.add(true);
      await Future<void>.delayed(Duration.zero);
      expect(salida, [true]);
      b.add(false);
      await Future<void>.delayed(Duration.zero);
      expect(salida, [true, false]);
      await sub.cancel();
      await a.close();
      await b.close();
    });

    test('combinarOr: si b falla cuenta como no y deja pasar a a', () async {
      final a = StreamController<bool>();
      final b = StreamController<bool>();
      final salida = <bool>[];
      final sub = combinarOr(a.stream, b.stream).listen(salida.add);
      b.addError('permission-denied');
      a.add(true);
      await Future<void>.delayed(Duration.zero);
      expect(salida, [true]);
      await sub.cancel();
      await a.close();
      await b.close();
    });
  });

  group('Cupo de la versión gratis', () {
    Map<String, dynamic> item(String id, DateTime? fecha) =>
        {'id': id, 'createdAt': fecha};

    test('se usan los más viejos y el resto queda guardado', () {
      final items = [
        item('nuevo', DateTime(2026, 5, 1)),
        item('viejo', DateTime(2026, 1, 1)),
        item('medio', DateTime(2026, 3, 1)),
        item('mediano', DateTime(2026, 2, 1)),
      ];
      expect(idsUsablesGratis(items, 2), {'viejo', 'mediano'});
      expect(idsUsablesGratis(items, 4).length, 4);
      expect(idsUsablesGratis(items, 0), isEmpty);
    });

    test('los recién creados (sin fecha) van al final', () {
      final items = [item('sinFecha', null), item('a', DateTime(2026, 1, 1))];
      expect(idsUsablesGratis(items, 1), {'a'});
    });

    test('si recupera Pro no hay límite: la lista completa sigue ahí', () {
      final items = [
        for (var i = 0; i < 30; i++) item('x$i', DateTime(2026, 1, i + 1))
      ];
      expect(idsUsablesGratis(items, kMaxPdfsGratis).length, kMaxPdfsGratis);
      expect(items.length, 30); // nada se borró
    });

    test('lugaresLibresGratis nunca da negativo', () {
      expect(lugaresLibresGratis(1, 4), 3);
      expect(lugaresLibresGratis(4, 4), 0);
      expect(lugaresLibresGratis(30, 4), 0);
    });
  });

  group('División de la pantalla de pedidos', () {
    test('limitar deja siempre lugar para las frases y para los pedidos', () {
      expect(DivisionPedidos.limitar(0.0), DivisionPedidos.minimo);
      expect(DivisionPedidos.limitar(1.0), DivisionPedidos.maximo);
      expect(DivisionPedidos.limitar(0.5), 0.5);
      expect(DivisionPedidos.inicial,
          inInclusiveRange(DivisionPedidos.minimo, DivisionPedidos.maximo));
    });
  });

  group('salaPudoCaducar', () {
    final ahora = DateTime(2026, 11, 13);
    test('sin fecha no se supone caducada', () {
      expect(salaPudoCaducar(null, ahora), isFalse);
    });
    test('reciente no, de 180 días o más sí', () {
      expect(salaPudoCaducar(ahora.subtract(const Duration(days: 179)), ahora),
          isFalse);
      expect(salaPudoCaducar(ahora.subtract(const Duration(days: 180)), ahora),
          isTrue);
      expect(salaPudoCaducar(ahora.subtract(const Duration(days: 400)), ahora),
          isTrue);
    });
  });

  group('codigoDeSalaDesdeTexto (QR)', () {
    test('enlace de sala', () {
      expect(
          codigoDeSalaDesdeTexto(
              'https://sound-check-pro-web.sound-check-pro-archivos.workers.dev/?sala=wca32a8d'),
          'WCA32A8D');
    });
    test('código suelto', () {
      expect(codigoDeSalaDesdeTexto(' wca32a8d '), 'WCA32A8D');
    });
    test('lo que no es de una sala', () {
      expect(codigoDeSalaDesdeTexto(null), isNull);
      expect(codigoDeSalaDesdeTexto(''), isNull);
      expect(codigoDeSalaDesdeTexto('https://ejemplo.com/?sala=corto'), isNull);
      expect(codigoDeSalaDesdeTexto('hola'), isNull);
    });
  });

  group('notas de sonido', () {
    test('recortarNotaSonido limpia y limita el largo', () {
      expect(recortarNotaSonido('  subir la guitarra  '), 'subir la guitarra');
      expect(recortarNotaSonido('   '), '');
      expect(recortarNotaSonido('a' * 500).length, kMaxNotaSonido);
    });
    test('estadoDeTema entiende los documentos viejos', () {
      expect(estadoDeTema({'estado': 'pausado'}), 'pausado');
      expect(estadoDeTema({'completado': true}), 'tocado');
      expect(estadoDeTema({}), 'pendiente');
    });
    test('temaActualYSiguiente', () {
      var r = temaActualYSiguiente(['tocado', 'pendiente', 'pendiente']);
      expect((r.actual, r.siguiente), (1, 2));
      // Un tema en pausa sigue siendo el actual.
      r = temaActualYSiguiente(['tocado', 'pausado', 'pendiente']);
      expect((r.actual, r.siguiente), (1, 2));
      // El siguiente salta los ya tocados.
      r = temaActualYSiguiente(['pendiente', 'tocado', 'pendiente']);
      expect((r.actual, r.siguiente), (0, 2));
      r = temaActualYSiguiente(['tocado', 'pendiente']);
      expect((r.actual, r.siguiente), (1, null));
      r = temaActualYSiguiente(['tocado', 'tocado']);
      expect((r.actual, r.siguiente), (null, null));
      r = temaActualYSiguiente([]);
      expect((r.actual, r.siguiente), (null, null));
    });
  });

  group('tono de las secuencias: por semitonos', () {
    test('cada semitono sube el tono un 12.º de octava', () {
      expect(factorDeTono(0), 1);
      expect(factorDeTono(1), closeTo(1.0595, 0.0001));
      expect(factorDeTono(12), closeTo(2, 1e-9));
      expect(factorDeTono(-12), closeTo(0.5, 1e-9));
    });
    test('el resumen dice semitonos, no tonos', () {
      final l = AppLocalizationsEs();
      expect(resumenAjustesSecuencia(l, 2, 100, 100), '+2 semitonos');
      expect(
          resumenAjustesSecuencia(l, -1, 95, 100), '−1 semitono · Tempo 95%');
      expect(resumenAjustesSecuencia(l, 0, 100, 100), isNull);
    });
  });

  group('Cronograma: fechas solo para participantes', () {
    ReunionCronograma fecha(
            {bool solo = false, List<String> personas = const []}) =>
        ReunionCronograma(
          id: 'r',
          fecha: '2026-12-05',
          soloParticipantes: solo,
          filas: [
            for (final p in personas) FilaCronograma(valores: {'quien': p}),
          ],
        );

    test('una fecha normal la puede abrir cualquiera', () {
      expect(
          puedeAbrirReunion(fecha(personas: ['ana']),
              puedeEditar: false, colPersona: 'quien', miIntegrante: 'beto'),
          isTrue);
    });

    test('"solo participantes": la abre quien figura en una fila', () {
      expect(
          puedeAbrirReunion(fecha(solo: true, personas: ['ana', 'beto']),
              puedeEditar: false, colPersona: 'quien', miIntegrante: 'beto'),
          isTrue);
    });

    test('"solo participantes": no la abre quien no figura', () {
      expect(
          puedeAbrirReunion(fecha(solo: true, personas: ['ana']),
              puedeEditar: false, colPersona: 'quien', miIntegrante: 'carlos'),
          isFalse);
    });

    test('"solo participantes": quien edita la abre siempre', () {
      expect(
          puedeAbrirReunion(fecha(solo: true, personas: ['ana']),
              puedeEditar: true, colPersona: 'quien', miIntegrante: null),
          isTrue);
    });

    test('"solo participantes": sin figurar como integrante no la abre', () {
      expect(
          puedeAbrirReunion(fecha(solo: true, personas: ['ana']),
              puedeEditar: false, colPersona: 'quien', miIntegrante: null),
          isFalse);
    });

    test('un grupo sin columna de persona no da acceso a las restringidas', () {
      expect(
          puedeAbrirReunion(fecha(solo: true, personas: ['ana']),
              puedeEditar: false, colPersona: null, miIntegrante: 'ana'),
          isFalse);
    });

    ReunionCronograma deMes(List<String> personas, {bool mes = true}) =>
        ReunionCronograma(
          id: 'm${personas.join()}',
          fecha: '2026-12-05',
          soloDelMes: mes,
          filas: [
            for (final p in personas) FilaCronograma(valores: {'quien': p}),
          ],
        );

    test('mesSoloDelMes: todas las fechas marcadas, y al menos una', () {
      expect(mesSoloDelMes([]), isFalse);
      expect(
          mesSoloDelMes([
            deMes(['a']),
            deMes(['b'])
          ]),
          isTrue);
      expect(
          mesSoloDelMes([
            deMes(['a']),
            deMes(['b'], mes: false)
          ]),
          isFalse);
    });

    test(
        'el mes se cierra a quien no figura en ninguna fecha (el ejemplo de 30 y 25)',
        () {
      // 25 personas figuran repartidas en las fechas; 5 no figuran en ninguna.
      final figuran = [for (var i = 1; i <= 25; i++) 'p$i'];
      final mes = [
        deMes(figuran.sublist(0, 13)),
        deMes(figuran.sublist(13)),
      ];
      var abiertos = 0, cerrados = 0;
      for (var i = 1; i <= 30; i++) {
        final bloqueado = mesBloqueadoPara(mes,
            puedeEditar: false, colPersona: 'quien', miIntegrante: 'p$i');
        bloqueado ? cerrados++ : abiertos++;
      }
      expect((abiertos, cerrados), (25, 5));
    });

    test('quien figura en una sola fecha ve todo el mes, incluidas las otras',
        () {
      final mes = [
        deMes(['ana']),
        deMes(['beto'])
      ];
      expect(
          mesBloqueadoPara(mes,
              puedeEditar: false, colPersona: 'quien', miIntegrante: 'ana'),
          isFalse);
    });

    test('el mes no se cierra si no está marcado, ni a quien edita', () {
      expect(
          mesBloqueadoPara([
            deMes(['ana'], mes: false)
          ], puedeEditar: false, colPersona: 'quien', miIntegrante: 'carlos'),
          isFalse);
      expect(
          mesBloqueadoPara([
            deMes(['ana'])
          ], puedeEditar: true, colPersona: 'quien', miIntegrante: null),
          isFalse);
    });

    test('sin figurar como integrante, un mes marcado queda cerrado', () {
      expect(
          mesBloqueadoPara([
            deMes(['ana'])
          ], puedeEditar: false, colPersona: 'quien', miIntegrante: null),
          isTrue);
    });

    test('la marca se lee de los datos y por defecto está apagada', () {
      expect(
          ReunionCronograma.deDatos('a', {'fecha': '2026-12-05'})
              .soloParticipantes,
          isFalse);
      expect(
          ReunionCronograma.deDatos(
                  'a', {'fecha': '2026-12-05', 'soloParticipantes': true})
              .soloParticipantes,
          isTrue);
    });
  });

  group('Fuentes de los pedidos', () {
    test('limpiarFuentes saca vacías y repetidas y recorta', () {
      expect(
          FuentesService.limpiarFuentes(
              ['  Voz ', 'voz', '', 'Violín', 'Coro   grande']),
          ['Voz', 'Violín', 'Coro grande']);
    });

    test('respeta el largo máximo de cada nombre y de la lista', () {
      final largo = FuentesService.limpiarFuentes(['a' * 50]).single;
      expect(largo.length, kMaxCaracteresFuente);
      final muchas =
          FuentesService.limpiarFuentes([for (var i = 0; i < 80; i++) 'f$i']);
      expect(muchas.length, kMaximoFuentes);
    });

    test('sin campo usa las de siempre; con lista (aun vacía) usa la propia',
        () {
      expect(FuentesService.fuentesDeDatos({}), isNull);
      expect(FuentesService.fuentesDeDatos(null), isNull);
      expect(
          FuentesService.fuentesDeDatos({
            'fuentesPedido': ['Voz', 'Coro']
          }),
          ['Voz', 'Coro']);
      expect(FuentesService.fuentesDeDatos({'fuentesPedido': []}), isEmpty);
    });
  });

  group('Editor de cifrado', () {
    const cancion = 'Intro con coro\n'
        '   C        D\n'
        '//Yahweh, Rafa\n'
        '  Bm     Em\n'
        'Elohim, Shaddai\n'
        '            Em x2\n'
        'Se manifestará//\n'
        '\n'
        'Instrumental //Em D C Am//';

    test('parsear y armar devuelven el mismo texto', () {
      final lineas = CifradoEditable.parsear(cancion);
      expect(CifradoEditable.armar(lineas), cancion);
    });

    test('separa acordes, letra y texto suelto con sus columnas', () {
      final l = CifradoEditable.parsear(cancion);
      expect(l[0].esTexto, isTrue);
      expect(l[1].acordes.map((a) => (a.texto, a.col)), [('C', 3), ('D', 12)]);
      expect(l[1].letra, '//Yahweh, Rafa');
      expect(l[2].acordes.map((a) => a.texto), ['Bm', 'Em']);
      expect(l[3].acordes.map((a) => a.texto), ['Em', 'x2']);
    });

    test('mover un acorde cambia solo su columna', () {
      final l = CifradoEditable.parsear(cancion);
      l[1].acordes.first.col = 7;
      expect(CifradoEditable.armar(l).split('\n')[1], '       C    D');
    });

    test('dos acordes en la misma columna no se pisan', () {
      final l = CifradoEditable.parsear('C   D\nLa la la');
      l[0].acordes.last.col = 0;
      expect(CifradoEditable.armar(l).split('\n')[0], 'C D');
    });

    test('agregar y borrar acordes; el texto sigue transponiendo', () {
      final l = CifradoEditable.parsear('C\nHola mundo');
      l[0].acordes.add(AcordeEnLinea('G', 5));
      final texto = CifradoEditable.armar(l);
      expect(texto, 'C    G\nHola mundo');
      expect(
          ChordTransposer.transponerTexto(texto, 2).split('\n')[0], 'D    A');
      l[0].acordes.removeAt(0);
      expect(CifradoEditable.armar(l), '     G\nHola mundo');
    });
  });

  group('Setlist: canciones repetidas', () {
    Map<String, dynamic> c(String titulo, String tono, [String url = '']) =>
        {'titulo': titulo, 'tonalidad': tono, 'pdfUrl': url};

    test('mismo PDF: apagada', () {
      final r = repetidaEnSetlist(c('A', 'D', 'u1'), [c('Otro', 'E', 'u1')]);
      expect(r.apagada, isTrue);
    });

    test('mismo título y mismo tono: apagada, sin importar mayúsculas', () {
      final r = repetidaEnSetlist(c('Yahweh se manifestará', 'D', 'u2'),
          [c('yahweh se manifestara', 'd', 'u1')]);
      expect(r.apagada, isTrue);
    });

    test('mismo título en otro tono: se puede agregar y avisa el tono', () {
      final r = repetidaEnSetlist(
          c('Vencedor', 'Em', 'u2'), [c('Vencedor', 'Gm', 'u1')]);
      expect(r.apagada, isFalse);
      expect(r.otroTono, 'Gm');
    });

    test('sin tono de un lado no se puede distinguir: apagada', () {
      expect(
          repetidaEnSetlist(
              c('Vencedor', 'Em', 'u2'), [c('Vencedor', '', 'u1')]).apagada,
          isTrue);
    });

    test('canción distinta: libre', () {
      final r = repetidaEnSetlist(c('A', 'D', 'u2'), [c('B', 'D', 'u1')]);
      expect((r.apagada, r.otroTono), (false, null));
    });
  });

  group('Setlist: cuál es el próximo', () {
    Map<String, dynamic> t(String estado, {bool marca = false}) =>
        {'estado': estado, if (marca) 'proximo': true};

    test('sin marca es el primero sin tocar y baja al tocar', () {
      expect(SetlistService.indiceProximo([t('pendiente'), t('pendiente')]), 0);
      expect(SetlistService.indiceProximo([t('tocado'), t('pendiente')]), 1);
      expect(SetlistService.indiceProximo([t('tocado'), t('tocado')]), -1);
    });

    test('un tema pendiente por corte técnico no es el próximo', () {
      expect(SetlistService.indiceProximo([t('pausado'), t('pendiente')]), 1);
    });

    test('la tarjeta de la consola usa el mismo criterio que la lista', () {
      var r = temaActualSegunProximo(
          [t('pausado'), t('pausado'), t('pendiente', marca: true)]);
      expect((r.actual, r.siguiente), (2, null));
      r = temaActualSegunProximo(
          [t('tocado'), t('pendiente', marca: true), t('pausado')]);
      expect((r.actual, r.siguiente), (1, 2));
      // Sin próximo (todos pendientes): el primero sin tocar.
      r = temaActualSegunProximo([t('tocado'), t('pausado'), t('pausado')]);
      expect((r.actual, r.siguiente), (1, 2));
      r = temaActualSegunProximo([t('tocado')]);
      expect((r.actual, r.siguiente), (null, null));
    });

    test('la marca manual manda sobre el orden', () {
      expect(
          SetlistService.indiceProximo(
              [t('pendiente'), t('pendiente'), t('pendiente', marca: true)]),
          2);
    });

    test('si el marcado ya se tocó, vuelve al primero sin tocar', () {
      expect(
          SetlistService.indiceProximo(
              [t('pendiente'), t('tocado', marca: true), t('pendiente')]),
          0);
    });
  });

  group('ChordTransposer: acordes que no cambiaban', () {
    // Los acordes mantienen su columna, así que el espacio entre ellos puede variar
    // un poco: se compara sin contar la cantidad de espacios.
    String sube(String t, [int n = 2]) =>
        ChordTransposer.transponerTexto(t, n).replaceAll(RegExp(r' +'), ' ');

    test('etiqueta de sección + un solo acorde: "Intro E", "Instrumental D"',
        () {
      expect(sube('Intro E'), 'Intro F#');
      expect(sube('Instrumental D'), 'Instrumental E');
      expect(sube('Intro ////G#m7/////'), 'Intro ////A#m7/////');
      expect(sube('Intro D x4'), 'Intro E x4');
      expect(sube('Intro2 Cm x4'), 'Intro2 Dm x4');
      expect(sube('Pre-Coro Am'), 'Pre-Coro Bm');
      // Una palabra común que no es etiqueta sigue sin tocarse.
      expect(sube('Hola E'), 'Hola E');
    });

    test('esAcorde distingue acordes de etiquetas y aclaraciones', () {
      for (final a in ['Am', 'C#m7', 'F/A', '///Am///', '//Em', 'Sol', 'Do#']) {
        expect(ChordTransposer.esAcorde(a), isTrue, reason: a);
      }
      for (final t in ['Intro', 'violín', 'x2', 'Verso', '//']) {
        expect(ChordTransposer.esAcorde(t), isFalse, reason: t);
      }
    });

    test(
        'etiqueta + aclaración + acordes: "Intro violín ///Am///" (Baruj Hashem)',
        () {
      expect(sube('Intro violín ///Am///', 2), 'Intro violín ///Bm///');
      expect(sube('Intro //Am x2 F E//', 2), 'Intro //Bm x2 G F#//');
      expect(sube('Puente guitarra solo D', 2), 'Puente guitarra solo E');
      // Con más palabras sueltas ya es letra y no se toca.
      expect(
          sube('Intro la casa de mi Dios E', 2), 'Intro la casa de mi Dios E');
    });

    test('Yahweh se manifestará: "Em x2" y "//Em D C Am//" cambian', () {
      expect(sube('            Em x2\nSe manifestará//'),
          ' F#m x2\nSe manifestará//'.replaceFirst(' F#m', ' F#m'));
      expect(sube('Instrumental //Em D C Am//'), 'Instrumental //F#m E D Bm//');
      expect(sube('      D x2'), ' E x2');
    });

    test('líneas con marcas: "Coro:", "Estrofa 1:", barras y x2', () {
      expect(sube('Coro: Am F C G'), 'Coro: Bm G D A');
      expect(sube('Estrofa 1: Am G'), 'Estrofa 1: Bm A');
      expect(sube('| G | D | Em | C |'), '| A | E | F#m | D |');
      expect(sube('G  D  Em  C  (x2)'), 'A E F#m D (x2)');
      expect(sube('Intro: G D/F# Em7'), 'Intro: A E/G# F#m7');
    });

    test('con ♯ y ♭ también se transpone (el resultado queda con # y b)', () {
      expect(sube('C♯m  F♯  B♭'), 'D#m G# C');
      expect(sube('B♭maj7  E♭/G', -1), 'Amaj7 D/F#');
      expect(sube('Dm7♭5  G7'), 'Em7b5 A7');
    });

    test('notas poco usadas: E#, B#, Fb y Cb', () {
      expect(sube('E#  B#', 1), 'F# C#');
      expect(sube('Fb  Cb', 1), 'F C');
    });

    test('una línea de letra no se toca aunque tenga una "A" o una marca', () {
      const letra = 'A la vida le canto: sí';
      expect(sube(letra), letra);
      expect(sube('Hoy canto con alegría'), 'Hoy canto con alegría');
      expect(sube('|  |  |'), '| | |');
    });

    test('lo que ya funcionaba sigue igual', () {
      expect(sube('G  D/F#  Em7  C'), 'A E/G# F#m7 D');
      expect(sube('Ama[C]zing gra[G]ce'), 'Ama[D]zing gra[A]ce');
      expect(sube('Do  Sol  Lam  Fa'), 'Re La Sim Sol');
    });
  });
}
