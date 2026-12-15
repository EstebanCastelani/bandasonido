// Límites, almacenamiento y repertorio personal. Parte de main.dart (ver su lista de `part`).
part of '../main.dart';

// --- ARCHIVOS: LÍMITES, CUOTAS, COMPRESIÓN Y ALMACENAMIENTO ---

/// Los archivos pesados (PDF y audios) se pagan por lo que se guarda y por lo
/// que se descarga, así que se achican y se limitan ANTES de subirlos. Estos
/// topes son una propuesta (ver PLAN_COSTOS.md): el servidor de archivos
/// (worker/) aplica los mismos, porque los de la app se pueden saltear.
const int kMaxBytesPdf = 5 * 1024 * 1024;
const int kMaxBytesAudio = 30 * 1024 * 1024;

/// Bitrate máximo de las secuencias: por encima de esto el MP3 pesa mucho y no
/// se nota la diferencia en un parlante de escenario.
const int kKbpsMaximoAudio = 192;

/// Espacio total por cuenta (PDF + audios).
const int kCuotaBytesPorUsuario = 500 * 1024 * 1024;

/// Espacio total por cuenta con la versión Pro (mismo valor que CUOTA_PRO_MB en
/// worker/wrangler.toml; el que manda es el servidor).
const int kCuotaProBytes = 2048 * 1024 * 1024;

/// Dirección del servidor de archivos de Cloudflare R2 (carpeta worker/). Se
/// puede cambiar al compilar: --dart-define=R2_WORKER_URL=https://...
const String kR2WorkerUrl = String.fromEnvironment('R2_WORKER_URL',
    defaultValue:
        'https://sound-check-pro-archivos.sound-check-pro-archivos.workers.dev');

/// El archivo pesa más de lo permitido.
class ArchivoDemasiadoGrande implements Exception {
  final int bytes;
  final int maximo;
  const ArchivoDemasiadoGrande(this.bytes, this.maximo);

  @override
  String toString() => L10n.t.archivoPesaMasDelMaximo(
      SecuenciasService.formatearMb(bytes),
      SecuenciasService.formatearMb(maximo));
}

/// Subir este archivo pasaría el espacio de la cuenta.
class EspacioInsuficiente implements Exception {
  final int usado;
  final int cuota;
  const EspacioInsuficiente(this.usado, this.cuota);

  @override
  String toString() => L10n.t.espacioInsuficiente(
      SecuenciasService.formatearMb(usado),
      SecuenciasService.formatearMb(cuota));
}

/// Bitrate en kbps del primer cuadro de un MP3, o null si no parece un MP3
/// (salta la etiqueta ID3 del principio). En MP3 de bitrate variable es solo
/// una referencia, que alcanza para saber si hace falta achicarlo.
int? kbpsDeMp3(Uint8List b) {
  var inicio = 0;
  if (b.length > 10 && b[0] == 0x49 && b[1] == 0x44 && b[2] == 0x33) {
    inicio = 10 +
        (((b[6] & 0x7f) << 21) |
            ((b[7] & 0x7f) << 14) |
            ((b[8] & 0x7f) << 7) |
            (b[9] & 0x7f));
  }
  const mpeg1 = [32, 40, 48, 56, 64, 80, 96, 112, 128, 160, 192, 224, 256, 320];
  const mpeg2 = [8, 16, 24, 32, 40, 48, 56, 64, 80, 96, 112, 128, 144, 160];
  final fin = min(b.length - 4, inicio + 65536);
  for (var j = inicio; j <= fin; j++) {
    if (b[j] != 0xFF || (b[j + 1] & 0xE0) != 0xE0) continue;
    final version = (b[j + 1] >> 3) & 3; // 3 = MPEG1, 2 = MPEG2, 0 = MPEG2.5
    final capa = (b[j + 1] >> 1) & 3; // 1 = capa III (la del MP3)
    final indice = (b[j + 2] >> 4) & 15;
    if (version == 1 || capa != 1 || indice == 0 || indice == 15) continue;
    return version == 3 ? mpeg1[indice - 1] : mpeg2[indice - 1];
  }
  return null;
}

/// ¿Este audio ya es un MP3 de hasta [kKbpsMaximoAudio] y de tamaño permitido?
/// Si es así se sube tal cual, sin recodificarlo.
bool audioYaEsEstandar(String nombre, Uint8List bytes) {
  if (!nombre.toLowerCase().endsWith('.mp3')) return false;
  final kbps = kbpsDeMp3(bytes);
  return kbps != null &&
      kbps <= kKbpsMaximoAudio &&
      bytes.length <= kMaxBytesAudio;
}

/// Lo más grande que se deja ELEGIR en Android antes de comprimir: un WAV de 10
/// minutos pesa unos 100 MB. Lo que finalmente se sube nunca pasa de
/// [kMaxBytesAudio].
const int kMaxBytesAudioOriginal = 200 * 1024 * 1024;

/// Bitrate al que Android comprime las secuencias (AAC de 128 kbps: suena como
/// un MP3 de 192 y pesa ~1 MB por minuto).
const int kKbpsAudioAndroid = 128;

/// El texto para quien eligió un audio que el compresor no pudo procesar.
/// [codigo] viene de CompresorAudio.kt: `muy_largo` (no entra en el tamaño
/// permitido ni con el bitrate más bajo) o cualquier otro (formato o frecuencia
/// que Android no sabe codificar).
String mensajeErrorAudio(AppLocalizations l, String codigo) =>
    codigo == 'muy_largo'
        ? l.audioMuyLargo(SecuenciasService.formatearMb(kMaxBytesAudio))
        : l.audioNoSoportado;

/// El compresor no pudo con este audio.
class ErrorCompresionAudio implements Exception {
  final String codigo;
  const ErrorCompresionAudio(this.codigo);

  @override
  String toString() => mensajeErrorAudio(L10n.t, codigo);
}

/// Qué hizo el compresor con un audio.
class AudioComprimido {
  /// Ya era liviano (con pérdidas y de bitrate bajo): no se tocó y se sube el original.
  final bool omitido;
  final int kbps;
  const AudioComprimido({required this.omitido, required this.kbps});
}

/// Compresor de audio de Android (CompresorAudio.kt): pasa WAV, MP3, M4A, OGG o
/// FLAC a AAC dentro de un .m4a con los codificadores del sistema. En la web lo
/// hace conversor_mp3.js; en otras plataformas no hay compresor.
class CompresorAudio {
  static const _canal = MethodChannel('soundcheckpro/audio');
  static void Function(double)? _alAvanzar;
  static bool _escuchando = false;

  static bool get disponible =>
      !kIsWeb && defaultTargetPlatform == TargetPlatform.android;

  /// Comprime [entrada] en [salida] (si no la omite). [maxBytes] es el tamaño
  /// al que apunta: baja el bitrate si hace falta para que entre.
  static Future<AudioComprimido> comprimir(
    String entrada,
    String salida, {
    required int maxBytes,
    int kbps = kKbpsAudioAndroid,
    void Function(double progreso)? alAvanzar,
  }) async {
    _alAvanzar = alAvanzar;
    if (!_escuchando) {
      _escuchando = true;
      _canal.setMethodCallHandler((llamada) async {
        if (llamada.method == 'progreso') {
          _alAvanzar?.call((llamada.arguments as num).toDouble());
        }
      });
    }
    try {
      final r = await _canal.invokeMapMethod<String, dynamic>('comprimir', {
        'entrada': entrada,
        'salida': salida,
        'kbps': kbps,
        'maxBytes': maxBytes,
      });
      return AudioComprimido(
          omitido: r?['omitido'] == true,
          kbps: (r?['kbps'] as num?)?.toInt() ?? kbps);
    } on PlatformException catch (e) {
      throw ErrorCompresionAudio(e.code);
    } finally {
      _alAvanzar = null;
    }
  }
}

/// Huella digital (SHA-256, en hexadecimal) del contenido de un archivo: dos
/// archivos idénticos byte a byte tienen la misma. Se guarda en los datos de
/// cada PDF y secuencia para poder medir cuántos se repiten y, más adelante,
/// guardar una sola copia (ver PLAN_COSTOS.md, sección 10). Por ahora no se
/// usa para nada más.
String huellaDeArchivo(Uint8List bytes) => sha256.convert(bytes).toString();

/// Respuesta al desafío del servidor para enlazar una copia ya existente: la
/// huella de cada trozo [desde, largo] pedido. Solo quien tiene el archivo
/// completo puede calcularlas.
List<String> respuestasAlDesafio(Uint8List bytes, List<List<int>> trozos) => [
      for (final t in trozos)
        huellaDeArchivo(Uint8List.sublistView(bytes, t[0], t[0] + t[1]))
    ];

/// Rechaza un PDF de más de [kMaxBytesPdf] con [ArchivoDemasiadoGrande].
/// No se intenta recomprimirlo: probado con Syncfusion, al volver a guardar un
/// PDF existente conserva sus flujos tal cual y el tamaño no baja. Los PDF que
/// pesan de más suelen ser escaneos o fotos; la forma de achicarlos es
/// exportarlos de nuevo con menos resolución.
void validarPesoPdf(Uint8List bytes) {
  if (bytes.length > kMaxBytesPdf) {
    throw ArchivoDemasiadoGrande(bytes.length, kMaxBytesPdf);
  }
}

/// Espacio que usa cada cuenta (suma del campo 'bytes' de sus canciones y
/// secuencias). Se lee una sola vez por sesión y después se va ajustando con
/// cada subida y cada borrado, para no leer toda la biblioteca en cada archivo.
/// Los documentos viejos sin 'bytes' cuentan 0. Esto avisa a quien usa la app;
/// el tope que no se puede saltear lo aplica el servidor de archivos (worker/).
class CuotaArchivos {
  static final Map<String, int> _uso = {};

  static bool excede(int usado, int nuevos,
          {int cuota = kCuotaBytesPorUsuario}) =>
      usado + nuevos > cuota;

  static int usoDe(Iterable<Map<String, dynamic>> documentos) {
    var total = 0;
    for (final d in documentos) {
      total += (d['bytes'] as num?)?.toInt() ?? 0;
    }
    return total;
  }

  static Future<int> uso(String uid) async {
    final memo = _uso[uid];
    if (memo != null) return memo;
    final perfil = FirebaseFirestore.instance.collection('usuarios').doc(uid);
    var total = 0;
    for (final c in ['mi_repertorio', 'mis_secuencias']) {
      final snap = await perfil.collection(c).get();
      total += usoDe(snap.docs.map((d) => d.data()));
    }
    return _uso[uid] = total;
  }

  /// Lanza [EspacioInsuficiente] si [nuevos] bytes no entran en la cuenta.
  static Future<void> verificar(String uid, int nuevos) async {
    final usado = await uso(uid);
    if (!excede(usado, nuevos)) return;
    // No entra en el espacio normal: con Pro vale el mayor. Si no se puede
    // saber, se deja que decida el servidor (que verifica lo mismo).
    var cuota = kCuotaBytesPorUsuario;
    try {
      if (await UsuarioService.streamEsPro(uid).first) cuota = kCuotaProBytes;
    } catch (_) {}
    if (excede(usado, nuevos, cuota: cuota)) {
      throw EspacioInsuficiente(usado, cuota);
    }
  }

  static void sumar(String uid, int bytes) {
    final actual = _uso[uid];
    if (actual != null) _uso[uid] = max(0, actual + bytes);
  }
}

/// Cuántos PDFs y secuencias puede tener en su biblioteca una cuenta sin Pro
/// (mismos valores que LIMITE_PDFS_GRATIS y LIMITE_SECUENCIAS_GRATIS en
/// worker/wrangler.toml; el que manda es el servidor).
const int kMaxPdfsGratis = 4;
const int kMaxSecuenciasGratis = 3;

/// Con la versión gratis solo se usan los primeros [limite] elementos (los más
/// viejos). Los demás NO se borran: quedan guardados y vuelven a usarse si la
/// cuenta recupera Pro. [items] son mapas con 'id' y 'createdAt'; los que
/// todavía no tienen fecha (recién creados) van al final.
Set<String> idsUsablesGratis(List<Map<String, dynamic>> items, int limite) {
  DateTime? fechaDe(Map<String, dynamic> m) {
    final c = m['createdAt'];
    if (c is Timestamp) return c.toDate();
    if (c is DateTime) return c;
    return null;
  }

  final orden = [...items]..sort((a, b) {
      final fa = fechaDe(a);
      final fb = fechaDe(b);
      if (fa == null && fb == null) return 0;
      if (fa == null) return 1;
      if (fb == null) return -1;
      return fa.compareTo(fb);
    });
  return {for (final m in orden.take(max(0, limite))) m['id'] as String};
}

/// Cuántos más puede subir una cuenta gratis que ya tiene [usados].
int lugaresLibresGratis(int usados, int limite) => max(0, limite - usados);

/// Entrega [esPro] (sí/no) a [builder]. Mientras todavía no se sabe cuenta
/// como Pro, para no bloquear nada por un instante.
class EsProBuilder extends StatelessWidget {
  final String uid;
  final Widget Function(BuildContext context, bool esPro) builder;
  const EsProBuilder({super.key, required this.uid, required this.builder});

  @override
  Widget build(BuildContext context) => StreamBuilder<bool>(
        stream: UsuarioService.streamEsPro(uid),
        builder: (context, snapshot) => builder(
            context,
            kFuncionesProGratisPorAhora ||
                !snapshot.hasData ||
                snapshot.data == true),
      );
}

/// Dónde está cada archivo: 'cloudflare_r2' (el único actual). Los documentos
/// más viejos dicen 'supabase' o 'firebase': esos archivos ya no existen (se
/// borraron al dejar esos servicios), así que solo se conserva su fila.
const String kProveedorR2 = 'cloudflare_r2';

/// Cliente del servidor de archivos (carpeta worker/): subir, borrar y bajar
/// en R2 con el token de Firebase de la persona. Ninguna clave de Cloudflare
/// vive en la app: las tiene el servidor. Descargar no cuesta ancho de banda.
class ArchivosR2 {
  static bool get disponible => kR2WorkerUrl.isNotEmpty;

  static Uri uri(String ruta) => Uri.parse(
      '$kR2WorkerUrl/o/${ruta.split('/').map(Uri.encodeComponent).join('/')}');

  static Future<Map<String, String>> _cabeceras([String? tipo]) async {
    final token = await AuthService.currentUser?.getIdToken();
    return {
      if (token != null) 'Authorization': 'Bearer $token',
      if (tipo != null) 'Content-Type': tipo,
    };
  }

  /// Convierte la respuesta de error del servidor en la excepción que
  /// corresponde (el servidor manda 413 si el archivo es grande y 507 si no
  /// queda espacio en la cuenta).
  static Exception errorDe(http.Response r) {
    if (r.statusCode == 413) {
      return ArchivoDemasiadoGrande(
          int.tryParse(r.headers['x-bytes'] ?? '') ?? 0,
          int.tryParse(r.headers['x-maximo'] ?? '') ?? 0);
    }
    if (r.statusCode == 507) {
      return EspacioInsuficiente(int.tryParse(r.headers['x-usado'] ?? '') ?? 0,
          int.tryParse(r.headers['x-cuota'] ?? '') ?? kCuotaBytesPorUsuario);
    }
    return Exception('R2 ${r.statusCode}: ${r.body}');
  }

  static Future<String> subir(String ruta, Uint8List bytes, String tipo) async {
    final r =
        await http.put(uri(ruta), headers: await _cabeceras(tipo), body: bytes);
    if (r.statusCode != 200 && r.statusCode != 201) throw errorDe(r);
    return (jsonDecode(r.body) as Map<String, dynamic>)['url'] as String;
  }

  /// Enlaza [ruta] a una copia que el servidor ya tiene del mismo archivo, sin
  /// volver a subirlo. El servidor pide la huella de unos trozos al azar del
  /// archivo: solo quien lo tiene puede responder. Devuelve la dirección de la
  /// copia, o null si no existe o algo falló (entonces se sube normalmente).
  /// Si la cuenta no tiene espacio lanza [EspacioInsuficiente].
  static Future<String?> vincular(
      String ruta, Uint8List bytes, String huella) async {
    try {
      final cabeceras = {
        ...await _cabeceras('application/json'),
      };
      final ini = await http.post(Uri.parse('$kR2WorkerUrl/vincular/iniciar'),
          headers: cabeceras,
          body: jsonEncode({'sha256': huella, 'ruta': ruta}));
      if (ini.statusCode != 200) return null; // 404: no existe, hay que subirlo
      final d = jsonDecode(ini.body) as Map<String, dynamic>;
      final trozos = [
        for (final t in d['rangos'] as List)
          [for (final n in t as List) (n as num).toInt()]
      ];
      final fin = await http.post(Uri.parse('$kR2WorkerUrl/vincular/confirmar'),
          headers: cabeceras,
          body: jsonEncode({
            'id': d['id'],
            'respuestas': respuestasAlDesafio(bytes, trozos)
          }));
      if (fin.statusCode == 507) throw errorDe(fin);
      if (fin.statusCode != 201) return null;
      return (jsonDecode(fin.body) as Map<String, dynamic>)['url'] as String;
    } on EspacioInsuficiente {
      rethrow;
    } catch (e) {
      debugPrint('No se pudo enlazar a una copia existente: $e');
      return null;
    }
  }

  static Future<void> borrar(String ruta) async {
    final r = await http.delete(uri(ruta), headers: await _cabeceras());
    if (r.statusCode != 200 && r.statusCode != 204 && r.statusCode != 404) {
      throw errorDe(r);
    }
  }

  static Future<Uint8List> bajar(String ruta) async {
    final r = await http.get(uri(ruta));
    if (r.statusCode != 200) throw errorDe(r);
    return r.bodyBytes;
  }
}

/// Sube un archivo a Cloudflare R2 y devuelve con qué proveedor quedó y su
/// dirección pública.
Future<({String proveedor, String url})> subirArchivo(
    String ruta, Uint8List bytes, String tipo) async {
  // Si el servidor ya tiene una copia idéntica no se sube nada: se enlaza.
  final copia = await ArchivosR2.vincular(ruta, bytes, huellaDeArchivo(bytes));
  return (
    proveedor: kProveedorR2,
    url: copia ?? await ArchivosR2.subir(ruta, bytes, tipo)
  );
}

/// Borra un archivo del proveedor con el que se subió (lanza si falla: cada
/// llamador decide si sigue igual).
Future<void> borrarArchivoDe(String proveedor, String ruta) async {
  // Los archivos de Supabase y Firebase ya no existen: no hay nada que borrar.
  if (proveedor == kProveedorR2) await ArchivosR2.borrar(ruta);
}

/// Baja los bytes de un archivo del proveedor con el que se subió.
Future<Uint8List?> bajarArchivoDe(String proveedor, String ruta) async {
  // Null si el archivo era de Supabase o Firebase (ya no existe).
  return proveedor == kProveedorR2 ? ArchivosR2.bajar(ruta) : null;
}

// --- SERVICIO DE REPERTORIO PERSONAL (BIBLIOTECA DE PARTITURAS) ---

/// Biblioteca de canciones/partituras propia de cada usuario.
/// PDFs en Cloudflare R2: usuarios/{uid}/canciones/{archivo}.pdf (ver
/// ArchivosR2). El documento de metadatos guarda 'storageProvider'.
/// Metadatos en Firestore: usuarios/{uid}/mi_repertorio/{cancionId}
class RepertorioService {
  static CollectionReference<Map<String, dynamic>> _ref(String uid) =>
      FirebaseFirestore.instance
          .collection('usuarios')
          .doc(uid)
          .collection('mi_repertorio');

  /// Cuántos PDFs hay en la biblioteca (una sola lectura de conteo).
  static Future<int> contar(String uid) async =>
      (await _ref(uid).count().get()).count ?? 0;

  static Stream<QuerySnapshot<Map<String, dynamic>>> streamRepertorio(
      String uid) {
    return _ref(uid)
        .orderBy('createdAt', descending: true)
        .limit(kMaximoBiblioteca)
        .snapshots();
  }

  /// Ordena alfabéticamente por título, ignorando mayúsculas/minúsculas.
  /// Firestore no puede hacer esto solo (ordena por código de carácter, así
  /// que un título en minúscula quedaría después de todos los que empiezan
  /// con mayúscula) — se ordena acá, del lado del cliente.
  static List<QueryDocumentSnapshot<Map<String, dynamic>>> ordenarPorTitulo(
    List<QueryDocumentSnapshot<Map<String, dynamic>>> docs,
  ) {
    final ordenados = [...docs];
    ordenados.sort((a, b) => (a.data()['titulo'] as String? ?? '')
        .toLowerCase()
        .compareTo((b.data()['titulo'] as String? ?? '').toLowerCase()));
    return ordenados;
  }

  /// Los nombres de archivo no deben llevar espacios, tildes, paréntesis, etc.
  /// (statusCode 400, error InvalidKey). Se sanitiza el nombre de archivo
  /// original antes de armar el storagePath — no afecta el 'titulo' que
  /// se muestra en la UI, solo el nombre interno del objeto en el bucket.
  static String _sanitizarNombreArchivo(String nombre) {
    return nombre.replaceAll(RegExp(r'[^A-Za-z0-9._-]'), '_');
  }

  /// Intenta extraer el texto embebido del PDF (best-effort). Si el PDF es
  /// un escaneo/foto no va a tener texto seleccionable y devuelve ''.
  static String extraerTextoPdf(Uint8List bytes) {
    sf_pdf.PdfDocument? documento;
    try {
      documento = sf_pdf.PdfDocument(inputBytes: bytes);
      try {
        // Reconstruye el layout con la posición real de cada acorde.
        final conPosiciones = CifradoPdfExtractor.extraer(documento);
        final plano = sf_pdf.PdfTextExtractor(documento).extractText();
        if (conPosiciones.isNotEmpty &&
            CifradoPdfExtractor.mismosCaracteres(conPosiciones, plano)) {
          return conPosiciones;
        }
        // La extracción con posiciones perdió o mezcló caracteres (pasa con
        // algunos PDF exportados de editores en línea): se arma por corridas.
        final porCorridas = CifradoPdfExtractor.extraerPorCorridas(documento);
        if (porCorridas.isNotEmpty) return porCorridas;
      } catch (e) {
        debugPrint(
            'No se pudo reconstruir el layout del PDF, uso extracción simple: $e');
      }
      // Respaldo: extracción simple (los acordes pueden quedar desalineados).
      return sf_pdf.PdfTextExtractor(documento)
          .extractText(layoutText: true)
          .trim();
    } catch (e) {
      debugPrint('No se pudo extraer texto del PDF: $e');
      return '';
    } finally {
      documento?.dispose();
    }
  }

  /// Vuelve a extraer el cifrado de cada PDF de la biblioteca con la posición
  /// real de los acordes (ver CifradoPdfExtractor) y reemplaza el texto
  /// guardado. Sirve para las canciones subidas antes de que existiera ese
  /// extractor, que quedaron con los acordes pegados a la izquierda. Las
  /// canciones cuyo PDF no tiene texto seleccionable conservan el cifrado que
  /// ya tenían. [alAvanzar] recibe (hechas, total).
  static Future<({int actualizadas, int sinTexto, int fallidas})>
      regenerarCifrados(
    String uid, {
    void Function(int hechas, int total)? alAvanzar,
  }) async {
    final snap = await _ref(uid).get();
    var actualizadas = 0;
    var sinTexto = 0;
    var fallidas = 0;
    var hechas = 0;

    for (final doc in snap.docs) {
      try {
        final data = doc.data();
        final storagePath = data['storagePath'] as String? ?? '';
        final proveedor = data['storageProvider'] as String? ?? 'firebase';
        if (storagePath.isEmpty) {
          fallidas++;
        } else {
          final Uint8List? bytes = await bajarArchivoDe(proveedor, storagePath);
          if (bytes == null) {
            fallidas++;
          } else {
            final texto = extraerTextoPdf(bytes);
            if (texto.isEmpty) {
              sinTexto++;
            } else {
              await _ref(uid).doc(doc.id).update(
                  {'cifradoTexto': texto, 'cifradoVersion': kVersionCifrado});
              actualizadas++;
            }
          }
        }
      } catch (e) {
        debugPrint('No se pudo regenerar el cifrado de ${doc.id}: $e');
        fallidas++;
      }
      hechas++;
      alAvanzar?.call(hechas, snap.docs.length);
    }

    return (actualizadas: actualizadas, sinTexto: sinTexto, fallidas: fallidas);
  }

  /// Sube el PDF a Cloudflare R2 y crea el documento de metadatos
  /// en Firestore. Devuelve el mapa con los datos guardados (incluye pdfUrl).
  static Future<Map<String, dynamic>> subirCancion({
    required String uid,
    required String titulo,
    required String tonalidad,
    required String nombreArchivo,
    required Uint8List bytes,
    String cifradoTexto = '',
  }) async {
    final nombreUnico =
        '${DateTime.now().millisecondsSinceEpoch}_${_sanitizarNombreArchivo(nombreArchivo)}';
    final storagePath = 'usuarios/$uid/canciones/$nombreUnico';

    validarPesoPdf(bytes);
    await CuotaArchivos.verificar(uid, bytes.length);
    final subido = await subirArchivo(storagePath, bytes, 'application/pdf');

    final data = {
      'titulo': titulo,
      'tonalidad': tonalidad,
      'pdfUrl': subido.url,
      'storagePath': storagePath,
      'storageProvider': subido.proveedor,
      'bytes': bytes.length,
      'sha256': huellaDeArchivo(bytes),
      'cifradoTexto': cifradoTexto,
      'cifradoVersion': kVersionCifrado,
      'createdAt': FieldValue.serverTimestamp(),
    };
    final doc = await _ref(uid).add(data);
    CuotaArchivos.sumar(uid, bytes.length);
    return {...data, 'id': doc.id};
  }

  static Future<void> editarCancion({
    required String uid,
    required String cancionId,
    required String titulo,
    required String tonalidad,
    String cifradoTexto = '',
  }) async {
    // Al guardar a mano se marca como versión actual: el texto es el que el
    // usuario quiere y no se debe pisar re-extrayendo del PDF.
    await _ref(uid).doc(cancionId).update({
      'titulo': titulo,
      'tonalidad': tonalidad,
      'cifradoTexto': cifradoTexto,
      'cifradoVersion': kVersionCifrado,
    });
  }

  /// Guarda el cifrado re-extraído del PDF (lo llama CifradoViewerScreen).
  static Future<void> guardarCifradoRegenerado(
      String uid, String cancionId, String texto) async {
    await _ref(uid)
        .doc(cancionId)
        .update({'cifradoTexto': texto, 'cifradoVersion': kVersionCifrado});
  }

  /// Borra el archivo del backend de Storage que corresponda (lee
  /// 'storageProvider' del propio documento, ya que la firma del método no
  /// cambió para no tocar el call site en MiRepertorioScreen) y el
  /// documento de metadatos.
  static Future<void> eliminarCancion({
    required String uid,
    required String cancionId,
    String? storagePath,
  }) async {
    if (storagePath != null && storagePath.isNotEmpty) {
      try {
        final doc = await _ref(uid).doc(cancionId).get();
        final storageProvider =
            doc.data()?['storageProvider'] as String? ?? 'firebase';
        await borrarArchivoDe(storageProvider, storagePath);
        CuotaArchivos.sumar(
            uid, -((doc.data()?['bytes'] as num?)?.toInt() ?? 0));
      } catch (e) {
        debugPrint('No se pudo borrar el archivo de Storage: $e');
      }
    }
    await _ref(uid).doc(cancionId).delete();
  }

  /// Cuántas canciones se borran por vuelta en [eliminarTodas].
  static const int loteDeBorrado = 100;

  /// Elimina TODAS las canciones de la biblioteca: primero sus archivos (los
  /// que fallen quedan sin borrar, igual que al eliminar de a una) y después
  /// los documentos, de a [loteDeBorrado]. Devuelve cuántas eliminó.
  static Future<int> eliminarTodas(String uid) async {
    var total = 0;
    for (;;) {
      final snap = await _ref(uid).limit(loteDeBorrado).get();
      if (snap.docs.isEmpty) break;
      var bytes = 0;
      for (final d in snap.docs) {
        final m = d.data();
        final ruta = m['storagePath'] as String? ?? '';
        if (ruta.isEmpty) continue;
        try {
          await borrarArchivoDe(
              m['storageProvider'] as String? ?? 'firebase', ruta);
          bytes += (m['bytes'] as num?)?.toInt() ?? 0;
        } catch (e) {
          debugPrint('No se pudo borrar el archivo de Storage: $e');
        }
      }
      final lote = FirebaseFirestore.instance.batch();
      for (final d in snap.docs) {
        lote.delete(d.reference);
      }
      await lote.commit();
      if (bytes > 0) CuotaArchivos.sumar(uid, -bytes);
      total += snap.docs.length;
      if (snap.docs.length < loteDeBorrado) break;
    }
    return total;
  }

  /// Trae TODAS las canciones de las bibliotecas de los compañeros de sala
  /// (ver MiembrosSalaService) de una sola vez — no en toda la app.
  /// Firestore no soporta "uid in [...]" combinado con full-text search, así
  /// que se hace una consulta por compañero (colección normal, sin falta de
  /// índice de collection group) y se combina del lado del cliente. El
  /// filtro por texto se hace aparte, en memoria, para poder sugerir en vivo
  /// mientras el usuario escribe sin volver a golpear Firestore por letra.
  static Future<List<Map<String, dynamic>>> cancionesDeCompaneros(
    List<Map<String, dynamic>> companeros,
  ) async {
    final resultados = <Map<String, dynamic>>[];
    for (final companero in companeros) {
      final uid = companero['uid'] as String;
      final nombreCompanero = companero['nombre'] as String? ?? '';
      final snap = await _ref(uid)
          .orderBy('createdAt', descending: true)
          .limit(50)
          .get();
      resultados.addAll(snap.docs.map((d) =>
          {...d.data(), 'id': d.id, 'propietarioNombre': nombreCompanero}));
    }
    return resultados;
  }

  /// Quita tildes/diéresis y pasa a minúsculas, para que buscar "glorioso
  /// dia" encuentre "Glorioso día" sin que el usuario tenga que tipear la
  /// tilde. Alcanza con los caracteres acentuados del español.
  static String _normalizar(String texto) => normalizarBusqueda(texto);

  /// Filtro en memoria por título Y tonalidad (campos independientes, ambos
  /// deben coincidir), usado para sugerencias en vivo. Ignora mayúsculas/
  /// minúsculas y tildes (ver _normalizar).
  static List<Map<String, dynamic>> filtrarPorTituloYTonalidad(
    List<Map<String, dynamic>> canciones, {
    required String titulo,
    required String tonalidad,
  }) {
    final tonalidadQuery = _normalizar(tonalidad.trim());
    if (palabrasDeBusqueda(titulo).isEmpty && tonalidadQuery.isEmpty) {
      return canciones;
    }
    return canciones.where((c) {
      // Todas las palabras del título, en cualquier orden y en cualquier
      // parte; una palabra que sea justo la tonalidad también vale.
      final coincideTitulo = coincideBusqueda(
        titulo: c['titulo'] as String? ?? '',
        tonalidad: c['tonalidad'] as String? ?? '',
        busqueda: titulo,
      );
      final coincideTonalidad = tonalidadQuery.isEmpty ||
          _normalizar(c['tonalidad'] as String? ?? '').contains(tonalidadQuery);
      return coincideTitulo && coincideTonalidad;
    }).toList();
  }
}
