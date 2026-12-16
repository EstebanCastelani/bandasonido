// Mensajes de la consola y base de datos de pedidos. Parte de main.dart (ver su lista de `part`).
part of '../main.dart';

// --- MENSAJES DE LA CONSOLA A LA SALA ---

/// Una persona en la sala (con o sin cuenta), para elegir a quién escribirle.
class PresenteEnSala {
  final String uid;
  final String nombre;
  final String rol;
  const PresenteEnSala(this.uid, this.nombre, this.rol);
}

/// El sonidista puede escribirle a todos los de la sala o a uno. Cada persona
/// anota su presencia al entrar (colección `presentes`, ver firestore.rules) y
/// los mensajes viajan en `mensajes`: "para" es 'todos' o el nombre de la persona.
class MensajesSalaService {
  static const String paraTodos = 'todos';

  static DocumentReference<Map<String, dynamic>> _sala(String codigo) =>
      FirebaseFirestore.instance.collection('salas').doc(codigo);

  /// La llave del nombre en la sala: en minúsculas y sin "/" (no entra en un id).
  static String claveDeNombre(String nombre) =>
      nombre.trim().toLowerCase().replaceAll('/', '-');

  /// Anota (o refresca) que esta persona está en la sala con ese nombre. Como el
  /// documento se llama como el nombre, si otra persona ya lo tiene las reglas lo
  /// rechazan: devuelve false. Sin red u otros fallos devuelve true (no se
  /// bloquea el ingreso por eso).
  static Future<bool> reservarNombre(
      String codigo, String nombre, String rol) async {
    final n = nombre.trim();
    final uid = AuthService.currentUser?.uid;
    if (uid == null || n.isEmpty) return true;
    final clave = claveDeNombre(n);
    if (clave.isEmpty || clave.length > 80) return true;
    try {
      await _sala(codigo).collection('presentes').doc(clave).set({
        'nombre': n,
        'rol': rol,
        'uid': uid,
        'clave': clave,
        'ultimaConexion': FieldValue.serverTimestamp(),
      });
      return true;
    } on FirebaseException catch (e) {
      if (e.code == 'permission-denied') return false;
      debugPrint('No se pudo anotar la presencia en la sala: $e');
      return true;
    } catch (e) {
      debugPrint('No se pudo anotar la presencia en la sala: $e');
      return true;
    }
  }

  /// Al salir de la sala se libera el nombre para que otro lo pueda usar.
  static Future<void> liberarNombre(String codigo, String nombre) async {
    try {
      await _sala(codigo)
          .collection('presentes')
          .doc(claveDeNombre(nombre))
          .delete();
    } catch (_) {}
  }

  /// Quienes pasaron por la sala, sin repetir nombres y ordenados.
  static Stream<List<PresenteEnSala>> presentes(String codigo) =>
      _sala(codigo).collection('presentes').snapshots().map((s) {
        final porNombre = <String, PresenteEnSala>{};
        for (final d in s.docs) {
          final n = (d.data()['nombre'] as String? ?? '').trim();
          if (n.isEmpty) continue;
          porNombre[n.toLowerCase()] =
              PresenteEnSala(d.id, n, d.data()['rol'] as String? ?? '');
        }
        final lista = porNombre.values.toList()
          ..sort((a, b) =>
              a.nombre.toLowerCase().compareTo(b.nombre.toLowerCase()));
        return lista;
      });

  static Future<void> enviar(String codigo, String texto, String para) async {
    final t = texto.trim();
    if (t.isEmpty) return;
    await _sala(codigo).collection('mensajes').add({
      'texto': t.length > 300 ? t.substring(0, 300) : t,
      'para': para,
      'createdAt': FieldValue.serverTimestamp(),
    });
  }

  /// ¿Este mensaje es para la persona de nombre [miNombre]?
  static bool esParaMi(String para, String miNombre) =>
      para == paraTodos ||
      para.trim().toLowerCase() == miNombre.trim().toLowerCase();
}

// --- SERVICIO DE BASE DE DATOS ---

class FirestoreService {
  static CollectionReference<Map<String, dynamic>> _pedidosRef(String codigo) {
    return FirebaseFirestore.instance
        .collection('salas')
        .doc(codigo)
        .collection('pedidos');
  }

  static Future<void> enviarPedido({
    required String codigo,
    required String nombre,
    required String rol,
    required String pedido,
    bool urgente = false,
  }) async {
    await _pedidosRef(codigo).add({
      'sala_id': codigo, // Ajustado para coincidir con tu índice de Firebase

      'nombre': nombre,

      'rol': rol,

      'pedido': pedido,

      'atendido': false,

      'urgente': urgente,

      'respuesta': '', // Campo nuevo inicializado vacío

      'createdAt':
          FieldValue.serverTimestamp(), // Cambiado 'creadoEn' por 'createdAt'
    });
    EstadisticasService.evento('pedido_enviado');
  }

  static Future<void> responderPedido(
      String codigoSala, String pedidoId, String textoRespuesta) async {
    try {
      await _pedidosRef(codigoSala).doc(pedidoId).update({
        'respuesta': textoRespuesta,
      });
    } catch (e) {
      debugPrint("Error al responder pedido: $e");
    }
  }

  static Future<void> eliminarPedidoIndividual(
      String codigoSala, String pedidoId) async {
    try {
      await _pedidosRef(codigoSala).doc(pedidoId).delete();
    } catch (e) {
      debugPrint("Error al eliminar pedido: $e");
    }
  }

  static Future<void> borrarTodo(String codigo) async {
    final snapshots = await _pedidosRef(codigo).get();

    final batch = FirebaseFirestore.instance.batch();

    for (var doc in snapshots.docs) {
      batch.delete(doc.reference);
    }

    await batch.commit();
  }
}
