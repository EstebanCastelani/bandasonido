// Setlist y secuencias de la sala. Parte de main.dart (ver su lista de `part`).
part of '../main.dart';

// --- SERVICIO DE SETLIST DE SALA (LISTA DE TEMAS DEL DÍA) ---

/// Largo máximo de la nota de sonido de un tema.
const int kMaxNotaSonido = 300;

/// Deja la nota lista para guardar: sin espacios de más y de hasta
/// [kMaxNotaSonido] caracteres.
String recortarNotaSonido(String texto) {
  final t = texto.trim();
  return t.length > kMaxNotaSonido ? t.substring(0, kMaxNotaSonido).trim() : t;
}

/// Estado de un tema del setlist ('pendiente', 'pausado' o 'tocado'); los
/// documentos viejos solo tienen el campo 'completado'.
String estadoDeTema(Map<String, dynamic> datos) =>
    (datos['estado'] as String?) ??
    ((datos['completado'] as bool? ?? false) ? 'tocado' : 'pendiente');

/// Posición del tema actual (el primero que todavía no se tocó, incluido uno en
/// pausa por un corte técnico) y del siguiente, dados los estados en orden.
({int? actual, int? siguiente}) temaActualYSiguiente(List<String> estados) {
  final actual = estados.indexWhere((e) => e != 'tocado');
  if (actual < 0) return (actual: null, siguiente: null);
  final sig = estados.indexWhere((e) => e != 'tocado', actual + 1);
  return (actual: actual, siguiente: sig < 0 ? null : sig);
}

/// Compara una canción [c] con los temas del setlist:
/// - apagada: es el mismo PDF, o el mismo título en el mismo tono (o sin tono
///   de un lado, que no se puede distinguir), así que no se vuelve a agregar;
/// - otroTono: el mismo título pero en otro tono (el de ese tema); se puede
///   agregar, avisando que ya está en ese tono.
({bool apagada, String? otroTono}) repetidaEnSetlist(
    Map<String, dynamic> c, Iterable<Map<String, dynamic>> setlist) {
  String clave(Object? t) => normalizarBusqueda('$t').replaceAll(' ', '');
  final url = c['pdfUrl'] as String? ?? '';
  final titulo = clave(c['titulo'] ?? '');
  final tono = clave(c['tonalidad'] ?? '');
  String? otro;
  for (final s in setlist) {
    final sUrl = s['pdfUrl'] as String? ?? '';
    if (url.isNotEmpty && sUrl == url) return (apagada: true, otroTono: null);
    if (titulo.isEmpty || clave(s['titulo'] ?? '') != titulo) continue;
    final sTono = clave(s['tonalidad'] ?? '');
    if (sTono.isEmpty || tono.isEmpty || sTono == tono) {
      return (apagada: true, otroTono: null);
    }
    otro ??= (s['tonalidad'] as String).trim();
  }
  return (apagada: false, otroTono: otro);
}

/// Igual que [temaActualYSiguiente], pero el tema actual es el que lleva el
/// cartel "próximo" en la lista (el marcado a mano o, si no hay, el primero sin
/// tocar), así la tarjeta de la consola y la lista siempre coinciden. El
/// siguiente es el primer tema sin tocar que viene después.
({int? actual, int? siguiente}) temaActualSegunProximo(
    List<Map<String, dynamic>> temas) {
  var actual = SetlistService.indiceProximo(temas);
  if (actual < 0) {
    actual = temas.indexWhere((t) => estadoDeTema(t) != 'tocado');
  }
  if (actual < 0) return (actual: null, siguiente: null);
  final sig = temas.indexWhere((t) => estadoDeTema(t) != 'tocado', actual + 1);
  return (actual: actual, siguiente: sig < 0 ? null : sig);
}

/// El setlist como texto para copiar o compartir: una línea por tema, con su
/// estado ([ ] pendiente, [~] en espera, [X] tocado) y, si la tiene, la
/// tonalidad entre paréntesis. [encabezado] va arriba, tal cual.
String setlistComoTexto(String encabezado, List<Map<String, dynamic>> temas) {
  final b = StringBuffer(encabezado);
  for (var i = 0; i < temas.length; i++) {
    final d = temas[i];
    final titulo = (d['titulo'] as String? ?? '').trim();
    final estado = (d['estado'] as String?) ??
        ((d['completado'] as bool? ?? false) ? 'tocado' : 'pendiente');
    final marca =
        estado == 'tocado' ? '[X]' : (estado == 'pausado' ? '[~]' : '[ ]');
    final tono = (d['tonalidad'] as String? ?? '').trim();
    b.writeln('${i + 1}. $marca $titulo${tono.isEmpty ? '' : ' ($tono)'}');
  }
  return b.toString();
}

class SetlistService {
  static CollectionReference<Map<String, dynamic>> _ref(String codigoSala) =>
      FirebaseFirestore.instance
          .collection('salas')
          .doc(codigoSala)
          .collection('setlist');

  static Stream<QuerySnapshot<Map<String, dynamic>>> streamSetlist(
      String codigoSala) {
    return _ref(codigoSala).orderBy('orden').limit(kMaximoSetlist).snapshots();
  }

  static Future<void> agregarAlSetlist({
    required String codigoSala,
    required String titulo,
    required String pdfUrl,
    required String subidoPor,
    required int orden,
    String cifradoTexto = '',
    int? cifradoVersion,
    bool esProximo = false,
    String tonalidad = '',
  }) async {
    await _ref(codigoSala).add({
      // Para poder avisar si la misma canción se vuelve a agregar en otro tono.
      if (tonalidad.trim().isNotEmpty) 'tonalidad': tonalidad.trim(),
      // 'pausado' es el estado que la app muestra como "Pendiente".
      'estado': esProximo ? 'pendiente' : 'pausado',
      if (esProximo) 'proximo': true,
      'titulo': titulo,
      'pdfUrl': pdfUrl,
      'subidoPor': subidoPor,
      'orden': orden,
      'cifradoTexto': cifradoTexto,
      // Se copia la versión de la canción de origen: si es vieja (sin
      // campo), el visor re-extrae del PDF la primera vez que se abre.
      if (cifradoVersion != null) 'cifradoVersion': cifradoVersion,
      'completado': false,
      'createdAt': FieldValue.serverTimestamp(),
    });
  }

  /// Guarda el cifrado re-extraído del PDF (lo llama CifradoViewerScreen).
  static Future<void> actualizarCifrado(
      String codigoSala, String itemId, String texto) async {
    await _ref(codigoSala)
        .doc(itemId)
        .update({'cifradoTexto': texto, 'cifradoVersion': kVersionCifrado});
  }

  static Future<void> eliminarDelSetlist(
      String codigoSala, String itemId) async {
    await _ref(codigoSala).doc(itemId).delete();
  }

  /// Actualiza el estado de un tema: 'pendiente', 'pausado' (corte técnico)
  /// o 'tocado'. Mantiene 'completado' (bool) en sync para no romper
  /// documentos/lecturas viejas que solo conocían ese campo binario.
  static Future<void> actualizarEstado(
      String codigoSala, String itemId, String estado) async {
    await _ref(codigoSala).doc(itemId).update({
      'estado': estado,
      'completado': estado == 'tocado',
      'completadoAt': estado == 'tocado'
          ? FieldValue.serverTimestamp()
          : FieldValue.delete(),
      // Un tema que se toca o se deja pendiente ya no es "el próximo".
      if (estado != 'pendiente') 'proximo': FieldValue.delete(),
    });
  }

  /// Marca [itemId] como el próximo tema (el que sea, aunque no sea el
  /// siguiente en la lista) y se lo saca a quien lo tenía. [idsConMarca] son
  /// los temas que hoy tienen la marca.
  static Future<void> marcarProximo(
      String codigoSala, String itemId, Iterable<String> idsConMarca) async {
    final batch = FirebaseFirestore.instance.batch();
    for (final id in idsConMarca) {
      if (id != itemId) {
        batch
            .update(_ref(codigoSala).doc(id), {'proximo': FieldValue.delete()});
      }
    }
    batch.update(_ref(codigoSala).doc(itemId), {
      'proximo': true,
      'estado': 'pendiente',
      'completado': false,
      'completadoAt': FieldValue.delete(),
    });
    await batch.commit();
  }

  /// Cambia el estado de un tema. Si era el próximo y deja de serlo (se toca o
  /// se pasa a "Pendiente"), el cartel avanza solo al siguiente tema pendiente
  /// de la lista (o al primero, si ya no quedan más abajo).
  static Future<void> cambiarEstadoYAvanzar(
      String codigoSala,
      String itemId,
      String estado,
      List<({String id, Map<String, dynamic> datos})> temas) async {
    final datos = [for (final t in temas) t.datos];
    final eraProximo = indiceProximo(datos);
    final idx = temas.indexWhere((t) => t.id == itemId);
    await actualizarEstado(codigoSala, itemId, estado);
    if (estado == 'pendiente' || idx < 0 || idx != eraProximo) return;
    final candidatos = [
      for (var i = idx + 1; i < temas.length; i++) i,
      for (var i = 0; i < idx; i++) i,
    ];
    for (final i in candidatos) {
      if (estadoDeTema(temas[i].datos) == 'pausado') {
        await marcarProximo(codigoSala, temas[i].id, [
          for (final t in temas)
            if (t.datos['proximo'] == true) t.id
        ]);
        return;
      }
    }
  }

  /// Posición del tema que lleva el cartel "próximo": el que se marcó a mano
  /// (si todavía está sin tocar) o, si no hay, el primero que falta tocar.
  /// Al tocar un tema el cartel baja solo al siguiente.
  static int indiceProximo(List<Map<String, dynamic>> temas) {
    final marcado = temas.indexWhere(
        (d) => d['proximo'] == true && estadoDeTema(d) == 'pendiente');
    if (marcado >= 0) return marcado;
    return temas.indexWhere((d) => estadoDeTema(d) == 'pendiente');
  }

  /// Guarda la nota de sonido de un tema (vacía = la borra). La puede editar
  /// cualquiera de la sala.
  static Future<void> guardarNotaSonido(
      String codigoSala, String itemId, String texto) async {
    final nota = recortarNotaSonido(texto);
    await _ref(codigoSala).doc(itemId).update({
      'notaSonido': nota.isEmpty ? FieldValue.delete() : nota,
    });
  }

  /// Actualiza la transposición (en semitonos) de un tema, para que se
  /// sincronice en vivo a todos los que estén viendo el cifrado de esa
  /// canción en la sala.
  static Future<void> actualizarTransposicion(
      String codigoSala, String itemId, int semitonos) async {
    await _ref(codigoSala).doc(itemId).update({'transposicion': semitonos});
  }

  /// Reescribe el campo 'orden' de todos los temas según su posición en
  /// [idsEnOrden] (ej. después de un drag & drop en vivo).
  static Future<void> reordenarSetlist(
      String codigoSala, List<String> idsEnOrden) async {
    final batch = FirebaseFirestore.instance.batch();
    for (var i = 0; i < idsEnOrden.length; i++) {
      batch.update(_ref(codigoSala).doc(idsEnOrden[i]), {'orden': i});
    }
    await batch.commit();
  }
}

// --- SERVICIO DE SECUENCIAS (PISTAS DE AUDIO: BIBLIOTECA Y SALA) ---

/// Secuencias = pistas de audio (backing tracks, clicks, loops) que cada
/// usuario guarda en su cuenta, sin límite de cantidad, y que después carga
/// en la sala para el show del día. Mismo esquema que el repertorio de PDFs:
/// archivo en Cloudflare R2 (carpeta usuarios/{uid}/secuencias/) y metadatos
/// en Firestore:
///   usuarios/{uid}/mis_secuencias/{id} — biblioteca personal
///   salas/{codigoSala}/secuencias/{id} — las elegidas para el show (copia
///     liviana: título + URL pública, igual que el setlist con los PDFs)
class SecuenciasService {
  static const extensionesPermitidas = ['mp3', 'wav', 'm4a', 'aac', 'ogg'];

  /// Máximo por archivo (ver kMaxBytesAudio). Un WAV de más de ~3 minutos ya
  /// lo supera; en la web se convierte a MP3, en Android hay que subir MP3.
  static const tamanoMaximoBytes = kMaxBytesAudio;

  static String formatearMb(int bytes) =>
      '${(bytes / (1024 * 1024)).toStringAsFixed(1)} MB';

  /// En la web todo audio que no sea ya un MP3 de hasta kKbpsMaximoAudio (o que
  /// pase tamanoMaximoBytes) se convierte a MP3 antes de subirlo
  /// (web/conversor_mp3.js). Se apunta un poco por debajo del límite.
  static const tamanoObjetivoMp3Bytes = 28 * 1024 * 1024;

  static CollectionReference<Map<String, dynamic>> _refUsuario(String uid) =>
      FirebaseFirestore.instance
          .collection('usuarios')
          .doc(uid)
          .collection('mis_secuencias');

  static CollectionReference<Map<String, dynamic>> _refSala(
          String codigoSala) =>
      FirebaseFirestore.instance
          .collection('salas')
          .doc(codigoSala)
          .collection('secuencias');

  /// Cuántas secuencias hay en la biblioteca (una sola lectura de conteo).
  static Future<int> contarMias(String uid) async =>
      (await _refUsuario(uid).count().get()).count ?? 0;

  static Stream<QuerySnapshot<Map<String, dynamic>>> streamMisSecuencias(
      String uid) {
    return _refUsuario(uid)
        .orderBy('createdAt', descending: true)
        .limit(kMaximoBiblioteca)
        .snapshots();
  }

  static Stream<QuerySnapshot<Map<String, dynamic>>> streamSecuenciasSala(
      String codigoSala) {
    return _refSala(codigoSala)
        .orderBy('orden')
        .limit(kMaximoSecuenciasSala)
        .snapshots();
  }

  /// Baja (y deja preparadas) las pistas de la sala apenas se entra a ella,
  /// para que suenen al instante aunque nadie haya abierto la pestaña
  /// Secuencias. Quien la llama cancela la suscripción al salir y llama a
  /// [ReproductorSecuencias.liberarListos].
  static StreamSubscription<QuerySnapshot<Map<String, dynamic>>>
      precargarDeSala(String codigoSala) {
    return streamSecuenciasSala(codigoSala).listen((s) {
      ReproductorSecuencias.precargar([
        for (final d in s.docs)
          if ((d.data()['audioUrl'] as String? ?? '').isNotEmpty)
            d.data()['audioUrl'] as String
      ]);
    }, onError: (_) {});
  }

  static String _contentType(String nombreArchivo) {
    switch (nombreArchivo.split('.').last.toLowerCase()) {
      case 'wav':
        return 'audio/wav';
      case 'm4a':
        return 'audio/mp4';
      case 'aac':
        return 'audio/aac';
      case 'ogg':
        return 'audio/ogg';
      default:
        return 'audio/mpeg';
    }
  }

  static Future<void> subirSecuencia({
    required String uid,
    required String titulo,
    required String nombreArchivo,
    required Uint8List bytes,
  }) async {
    final nombreUnico =
        '${DateTime.now().millisecondsSinceEpoch}_${RepertorioService._sanitizarNombreArchivo(nombreArchivo)}';
    final storagePath = 'usuarios/$uid/secuencias/$nombreUnico';

    if (bytes.length > kMaxBytesAudio) {
      throw ArchivoDemasiadoGrande(bytes.length, kMaxBytesAudio);
    }
    await CuotaArchivos.verificar(uid, bytes.length);
    final subido =
        await subirArchivo(storagePath, bytes, _contentType(nombreArchivo));
    final audioUrl = subido.url;

    // Quien la sube ya tiene el archivo: se guarda en el celular para que
    // suene al instante en la sala, sin bajarlo de nuevo.
    unawaited(ReproductorSecuencias.guardarLocal(audioUrl, bytes));

    await _refUsuario(uid).add({
      'titulo': titulo,
      'audioUrl': audioUrl,
      'storagePath': storagePath,
      'storageProvider': subido.proveedor,
      'bytes': bytes.length,
      'sha256': huellaDeArchivo(bytes),
      'createdAt': FieldValue.serverTimestamp(),
    });
    CuotaArchivos.sumar(uid, bytes.length);
  }

  static Future<void> renombrarSecuencia(
      String uid, String id, String titulo) async {
    await _refUsuario(uid).doc(id).update({'titulo': titulo});
  }

  /// Borra el archivo (best-effort) y el documento. Las copias que ya estén
  /// cargadas en alguna sala quedan apuntando a un audio que ya no existe;
  /// se ven en la lista pero no suenan, igual que un PDF borrado del setlist.
  static Future<void> eliminarSecuencia(
      String uid, String id, String? storagePath) async {
    if (storagePath != null && storagePath.isNotEmpty) {
      try {
        final doc = await _refUsuario(uid).doc(id).get();
        final proveedor =
            doc.data()?['storageProvider'] as String? ?? 'firebase';
        await borrarArchivoDe(proveedor, storagePath);
        CuotaArchivos.sumar(
            uid, -((doc.data()?['bytes'] as num?)?.toInt() ?? 0));
      } catch (e) {
        debugPrint('No se pudo borrar el audio de Storage: $e');
      }
    }
    await _refUsuario(uid).doc(id).delete();
  }

  /// Tono, tempo y volumen de una secuencia de la biblioteca (Mis secuencias):
  /// se guardan en su documento y se usan al reproducirla ahí. No viajan a las
  /// salas.
  static Future<void> actualizarAjustesBiblioteca(
    String uid,
    String id, {
    required int semitonos,
    required int tempoPorcentaje,
    required int volumenPorcentaje,
  }) async {
    await _refUsuario(uid).doc(id).update({
      'semitonos': semitonos,
      'tempoPorcentaje': tempoPorcentaje,
      'volumenPorcentaje': volumenPorcentaje,
    });
  }

  /// Elimina TODAS las secuencias de la biblioteca: sus archivos de audio (los
  /// que fallen quedan sin borrar) y después los documentos, de a
  /// [RepertorioService.loteDeBorrado]. Las ya cargadas en una sala quedan
  /// apuntando a un audio que no existe, igual que al eliminar de a una.
  /// Devuelve cuántas eliminó.
  static Future<int> eliminarTodas(String uid) async {
    const lote = RepertorioService.loteDeBorrado;
    var total = 0;
    for (;;) {
      final snap = await _refUsuario(uid).limit(lote).get();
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
          debugPrint('No se pudo borrar el audio de Storage: $e');
        }
      }
      final batch = FirebaseFirestore.instance.batch();
      for (final d in snap.docs) {
        batch.delete(d.reference);
      }
      await batch.commit();
      if (bytes > 0) CuotaArchivos.sumar(uid, -bytes);
      total += snap.docs.length;
      if (snap.docs.length < lote) break;
    }
    return total;
  }

  /// Carga varias secuencias de la biblioteca a la sala de una sola vez, al
  /// final de la lista (ordenInicial = cantidad que ya había).
  static Future<void> agregarASala({
    required String codigoSala,
    required List<Map<String, dynamic>> secuencias,
    required String subidoPor,
    required int ordenInicial,
  }) async {
    final batch = FirebaseFirestore.instance.batch();
    for (var i = 0; i < secuencias.length; i++) {
      batch.set(_refSala(codigoSala).doc(), {
        'titulo': secuencias[i]['titulo'] as String? ?? '',
        'audioUrl': secuencias[i]['audioUrl'] as String? ?? '',
        'subidoPor': subidoPor,
        'orden': ordenInicial + i,
        'createdAt': FieldValue.serverTimestamp(),
      });
    }
    await batch.commit();
  }

  static Future<void> quitarDeSala(String codigoSala, String id) async {
    await _refSala(codigoSala).doc(id).delete();
  }

  static Future<void> reordenarSala(
      String codigoSala, List<String> idsEnOrden) async {
    final batch = FirebaseFirestore.instance.batch();
    for (var i = 0; i < idsEnOrden.length; i++) {
      batch.update(_refSala(codigoSala).doc(idsEnOrden[i]), {'orden': i});
    }
    await batch.commit();
  }

  /// Tono (semitonos), tempo y volumen (porcentajes, 100 = como se subió) de
  /// una secuencia de la sala. Se guardan en el documento para que a todos
  /// les suene igual.
  static Future<void> actualizarAjustes(
    String codigoSala,
    String id, {
    required int semitonos,
    required int tempoPorcentaje,
    required int volumenPorcentaje,
    String? ajustadoPor,
  }) async {
    await _refSala(codigoSala).doc(id).update({
      'semitonos': semitonos,
      'tempoPorcentaje': tempoPorcentaje,
      'volumenPorcentaje': volumenPorcentaje,
      // Gana el último en escribir (D-06): se muestra quién fue.
      if (ajustadoPor != null && ajustadoPor.isNotEmpty)
        'ajustadoPor': ajustadoPor,
    });
  }
}

/// Versiones "no disponible" de lo que hay en puente_web.dart, para fuera
/// de la web: el import condicional `puente` apunta a este archivo cuando no
/// hay dart:js_interop. Se usan siempre con el prefijo `puente.`, nunca
/// directo.
const bool conversorMp3Disponible = false;

Future<({Uint8List bytes, int kbps})> convertirAMp3(
  Uint8List bytes,
  int limiteBytes,
  void Function(double progreso) alAvanzar, {
  int kbpsMaximo = 320,
}) =>
    throw UnsupportedError(
        'La conversión a MP3 solo está disponible en la versión web.');

const bool reproductorWebDisponible = false;

bool get cacheArchivosDisponible => false;
Future<List<String>> cachePrecargar(String nombre, List<String> urls) =>
    throw UnsupportedError('Solo en la versión web.');
Future<Uint8List?> cacheBytes(String nombre, String url) =>
    throw UnsupportedError('Solo en la versión web.');
Future<void> cacheBorrar(String nombre, String url) =>
    throw UnsupportedError('Solo en la versión web.');

Never _soloWeb() => throw UnsupportedError(
    'El reproductor con tono y tempo solo está disponible en la versión web.');
void rwDesbloquear() => _soloWeb();
Future<double> rwCargar(String url) => _soloWeb();
void rwReproducir() => _soloWeb();
void rwPausar() => _soloWeb();
void rwDetener() => _soloWeb();
void rwIrA(double segundos) => _soloWeb();
void rwTempo(double valor) => _soloWeb();
void rwSemitonos(int valor) => _soloWeb();
void rwRepetir(bool valor) => _soloWeb();
void rwVolumen(double valor) => _soloWeb();
void rwFadeOut(double segundos) => _soloWeb();
({double posicion, double duracion, bool sonando, bool termino}) rwEstado() =>
    _soloWeb();
