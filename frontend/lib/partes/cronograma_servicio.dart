// Cronograma: lectura y escritura. Parte de main.dart (ver su lista de `part`).
part of '../main.dart';

// --- Servicio ---

class GruposService {
  static FirebaseFirestore get _fs => FirebaseFirestore.instance;
  static CollectionReference<Map<String, dynamic>> get _grupos =>
      _fs.collection('grupos');

  static User? get _usuario => AuthService.currentUser;
  static String? get correoActual => _usuario?.email?.trim().toLowerCase();

  /// True si hay una cuenta real (no anónima): solo esas usan grupos.
  static bool get hayCuentaReal {
    final u = _usuario;
    return u != null && !u.isAnonymous;
  }

  static DocumentReference<Map<String, dynamic>> _acceso(
          String correo, String grupoId) =>
      _fs
          .collection('acceso_grupos')
          .doc(correo)
          .collection('grupos')
          .doc(grupoId);

  /// Los grupos donde la persona es dueña, editora o miembro.
  static Future<List<GrupoCronograma>> cargarMisGrupos() async {
    final u = _usuario;
    if (u == null || u.isAnonymous) return [];
    // Si ya verificó el correo (por ejemplo desde el mail que le llegó) pero
    // esta sesión todavía no lo sabe, se actualiza antes de buscar sus grupos.
    if (AuthService.correoSinVerificar) {
      await AuthService.refrescarVerificacion();
    }
    final porId = <String, GrupoCronograma>{};
    final propios = await _grupos.where('duenoUid', isEqualTo: u.uid).get();
    for (final d in propios.docs) {
      porId[d.id] = GrupoCronograma.deDatos(d.id, d.data());
    }
    final correo = correoActual;
    // Si falla la lectura de editor/miembro y no hay nada que mostrar, se avisa
    // con error y "Reintentar" en vez de dejar una lista vacía engañosa.
    var fallos = 0;
    if (correo != null) {
      try {
        final comoEditor =
            await _grupos.where('editores', arrayContains: correo).get();
        for (final d in comoEditor.docs) {
          porId[d.id] = GrupoCronograma.deDatos(d.id, d.data());
        }
      } catch (e) {
        fallos++;
        debugPrint('No se pudieron leer los grupos como editor: $e');
      }
      try {
        final accesos = await _fs
            .collection('acceso_grupos')
            .doc(correo)
            .collection('grupos')
            .get();
        for (final a in accesos.docs) {
          if (porId.containsKey(a.id)) continue;
          try {
            final g = await _grupos.doc(a.id).get();
            if (g.exists) {
              porId[a.id] = GrupoCronograma.deDatos(g.id, g.data()!);
            }
          } catch (e) {
            fallos++;
            debugPrint('No se pudo leer el grupo ${a.id}: $e');
          }
        }
      } catch (e) {
        fallos++;
        debugPrint('No se pudo leer el acceso a grupos: $e');
      }
    }
    if (fallos > 0 && porId.isEmpty) {
      throw StateError('No se pudieron leer los grupos');
    }
    final lista = porId.values.toList()
      ..sort(
          (a, b) => a.nombre.toLowerCase().compareTo(b.nombre.toLowerCase()));
    return lista;
  }

  static Future<GrupoCronograma?> cargarGrupo(String id) async {
    final d = await _grupos.doc(id).get();
    if (!d.exists) return null;
    return GrupoCronograma.deDatos(d.id, d.data()!);
  }

  /// El id con el que figura la persona en la lista de integrantes (si su
  /// correo está), para "solo lo mío".
  static Future<String?> miIntegrante(String grupoId) async {
    final correo = correoActual;
    if (correo == null) return null;
    try {
      final d = await _acceso(correo, grupoId).get();
      return d.data()?['integranteId'] as String?;
    } catch (_) {
      return null;
    }
  }

  static Future<String> crearGrupo({
    required String nombre,
    required List<ColumnaCronograma> columnas,
  }) async {
    final ref = _grupos.doc();
    await ref.set({
      'nombre': nombre.trim(),
      'duenoUid': _usuario!.uid,
      'editores': <String>[],
      'columnas': [for (final c in columnas) c.aMapa()],
      'tiposReunion': <Map<String, dynamic>>[],
      'aviso': '',
      'creado': FieldValue.serverTimestamp(),
    });
    return ref.id;
  }

  static Future<void> actualizar(String id, Map<String, dynamic> cambios) =>
      _grupos.doc(id).update(cambios);

  // Integrantes

  static Future<List<IntegranteGrupo>> cargarIntegrantes(String grupoId,
      {required bool conCorreos}) async {
    final base = _grupos.doc(grupoId);
    final snap = await base.collection('integrantes').get();
    final correos = <String, String>{};
    if (conCorreos) {
      final c = await base.collection('correos').get();
      for (final d in c.docs) {
        correos[d.id] = d.data()['email'] as String? ?? '';
      }
    }
    final lista = [
      for (final d in snap.docs)
        IntegranteGrupo(
          id: d.id,
          nombre: d.data()['nombre'] as String? ?? '',
          correo: correos[d.id] ?? '',
          orden: (d.data()['orden'] as num?)?.toInt() ?? 0,
        )
    ]..sort((a, b) {
        final c = a.orden.compareTo(b.orden);
        return c != 0
            ? c
            : a.nombre.toLowerCase().compareTo(b.nombre.toLowerCase());
      });
    return lista;
  }

  /// Crea o actualiza a un integrante. Si tiene correo, le da acceso al grupo
  /// (documento en acceso_grupos); si cambia o se borra el correo, le quita el
  /// acceso al correo anterior.
  static Future<String> guardarIntegrante(
    String grupoId, {
    String? id,
    required String nombre,
    String? correo,
    String? correoAnterior,
    required String nombreGrupo,
    int? orden,
  }) async {
    final base = _grupos.doc(grupoId);
    final iid = id ?? base.collection('integrantes').doc().id;
    final nuevo = (correo == null || correo.trim().isEmpty)
        ? null
        : normalizarCorreo(correo);
    final lote = _fs.batch();
    lote.set(base.collection('integrantes').doc(iid), {
      'nombre': nombre.trim(),
      'orden': orden ?? DateTime.now().millisecondsSinceEpoch ~/ 1000,
    });
    if (nuevo != null) {
      lote.set(base.collection('correos').doc(iid), {'email': nuevo});
      lote.set(_acceso(nuevo, grupoId),
          {'integranteId': iid, 'nombreGrupo': nombreGrupo});
    } else {
      lote.delete(base.collection('correos').doc(iid));
    }
    if (correoAnterior != null &&
        correoAnterior.isNotEmpty &&
        correoAnterior != nuevo) {
      lote.delete(_acceso(correoAnterior, grupoId));
    }
    await lote.commit();
    return iid;
  }

  static Future<void> eliminarIntegrante(
      String grupoId, IntegranteGrupo i) async {
    final base = _grupos.doc(grupoId);
    final lote = _fs.batch();
    lote.delete(base.collection('integrantes').doc(i.id));
    lote.delete(base.collection('correos').doc(i.id));
    if (i.correo.isNotEmpty) lote.delete(_acceso(i.correo, grupoId));
    await lote.commit();
  }

  // Reuniones

  static Stream<List<ReunionCronograma>> streamReunionesDelMes(
      String grupoId, int anio, int mes) {
    final l = limitesDelMes(anio, mes);
    return _grupos
        .doc(grupoId)
        .collection('reuniones')
        .where('fecha', isGreaterThanOrEqualTo: l.desde)
        .where('fecha', isLessThan: l.hasta)
        .orderBy('fecha')
        .snapshots()
        .map((s) => ordenarReuniones([
              for (final d in s.docs) ReunionCronograma.deDatos(d.id, d.data())
            ]));
  }

  /// Las próximas fechas (desde hoy) en las que figura la persona, en los
  /// cronogramas que tienen las salas activadas. Un grupo que no se puede leer
  /// se saltea.
  static Future<List<ProximaFecha>> cargarProximasFechas(DateTime hoy) async {
    final salida = <ProximaFecha>[];
    for (final g in await cargarMisGrupos()) {
      if (!g.salasAutomaticas) continue;
      try {
        final yo = await miIntegrante(g.id);
        if (yo == null) continue;
        final s = await _grupos
            .doc(g.id)
            .collection('reuniones')
            .where('fecha', isGreaterThanOrEqualTo: fechaIso(hoy))
            .orderBy('fecha')
            .limit(40)
            .get();
        final mias = soloLasDe([
          for (final d in s.docs) ReunionCronograma.deDatos(d.id, d.data())
        ], g.columnas, yo)
            .take(kMaximoProximasFechas)
            .toList();
        if (mias.isEmpty) continue;
        final nombres = {
          for (final i in await cargarIntegrantes(g.id, conCorreos: false))
            i.id: i.nombre
        };
        for (final r in mias) {
          salida.add(ProximaFecha(
              grupo: g, reunion: r, miIntegrante: yo, nombres: nombres));
        }
      } catch (e) {
        debugPrint('No se pudieron leer las fechas de ${g.id}: $e');
      }
    }
    salida.sort((a, b) => a.reunion.fecha.compareTo(b.reunion.fecha));
    return salida.take(kMaximoProximasFechas).toList();
  }

  /// Pone (o saca) "mes solo para quienes figuran" a todas las fechas de un mes.
  static Future<void> guardarSoloDelMes(
      String grupoId, int anio, int mes, bool valor) async {
    final l = limitesDelMes(anio, mes);
    final base = _grupos.doc(grupoId).collection('reuniones');
    final s = await base
        .where('fecha', isGreaterThanOrEqualTo: l.desde)
        .where('fecha', isLessThan: l.hasta)
        .get();
    final lote = _fs.batch();
    for (final d in s.docs) {
      if ((d.data()['soloDelMes'] == true) != valor) {
        lote.update(d.reference, {'soloDelMes': valor});
      }
    }
    await lote.commit();
  }

  /// Las reuniones de un mes, una sola vez (para copiar de otra fecha).
  static Future<List<ReunionCronograma>> cargarReunionesDelMes(
      String grupoId, int anio, int mes) async {
    final l = limitesDelMes(anio, mes);
    final s = await _grupos
        .doc(grupoId)
        .collection('reuniones')
        .where('fecha', isGreaterThanOrEqualTo: l.desde)
        .where('fecha', isLessThan: l.hasta)
        .orderBy('fecha')
        .get();
    return ordenarReuniones(
        [for (final d in s.docs) ReunionCronograma.deDatos(d.id, d.data())]);
  }

  /// Los valores de las columnas "solo líder" de una reunión (solo los puede
  /// leer quien edita): {idFila: {idColumna: valor}}.
  static Future<Map<String, Map<String, dynamic>>> cargarPrivados(
      String grupoId, String reunionId) async {
    try {
      final d = await _grupos
          .doc(grupoId)
          .collection('reuniones')
          .doc(reunionId)
          .collection('privado')
          .doc('datos')
          .get();
      final v = _mapaDe(d.data()?['valores']);
      return {for (final e in v.entries) e.key: _mapaDe(e.value)};
    } catch (_) {
      return {};
    }
  }

  /// Guarda una reunión. Los valores de las columnas que no ve todo el mundo
  /// van a un documento aparte que solo leen los editores.
  static Future<String> guardarReunion(
    String grupoId, {
    String? id,
    required String fecha,
    required String tipoId,
    required String nota,
    required List<FilaCronograma> filas,
    required List<ColumnaCronograma> columnas,
    bool soloParticipantes = false,
    bool soloDelMes = false,
  }) async {
    final base = _grupos.doc(grupoId).collection('reuniones');
    final rid = id ?? base.doc().id;
    final privadas = {
      for (final c in columnas)
        if (!c.visible) c.id
    };
    final publicas = <Map<String, dynamic>>[];
    final privados = <String, Map<String, dynamic>>{};
    for (final f in filas) {
      final v = <String, dynamic>{};
      for (final e in f.valores.entries) {
        if (privadas.contains(e.key)) {
          final x = e.value;
          if (x != null && x != '' && x != false) {
            privados.putIfAbsent(f.id, () => <String, dynamic>{})[e.key] = x;
          }
        } else {
          v[e.key] = e.value;
        }
      }
      publicas.add({'id': f.id, 'v': v});
    }
    // Las fechas se borran solas pasados kMesesDeVidaDeUnaFecha meses (política
    // de vencimiento de Firestore sobre el campo "expira"). El documento de las
    // columnas privadas lleva el mismo campo: la política no borra subcolecciones.
    final venc = vencimientoDeFecha(fecha);
    final expira = venc == null ? null : Timestamp.fromDate(venc);
    final lote = _fs.batch();
    lote.set(base.doc(rid), {
      'fecha': fecha,
      'tipoId': tipoId,
      'nota': nota.trim(),
      'filas': publicas,
      'soloParticipantes': soloParticipantes,
      'soloDelMes': soloDelMes,
      if (expira != null) 'expira': expira,
    });
    final ref = base.doc(rid).collection('privado').doc('datos');
    if (privados.isEmpty) {
      lote.delete(ref);
    } else {
      lote.set(ref, {
        'valores': privados,
        if (expira != null) 'expira': expira,
      });
    }
    await lote.commit();
    return rid;
  }

  static Future<void> eliminarReunion(String grupoId, String reunionId) async {
    final ref = _grupos.doc(grupoId).collection('reuniones').doc(reunionId);
    final lote = _fs.batch();
    lote.delete(ref.collection('privado').doc('datos'));
    lote.delete(ref);
    await lote.commit();
  }

  // Salir y eliminar

  /// Quita a la persona de la lista de acceso de un grupo ("salir del grupo").
  static Future<void> salirDelGrupo(String grupoId) async {
    final correo = correoActual;
    if (correo == null) return;
    await _acceso(correo, grupoId).delete();
  }

  /// Elimina el grupo con todo lo que tiene: primero los accesos de cada
  /// correo (mientras el grupo todavía existe), después los datos y al final
  /// el propio grupo.
  // Invitación por enlace

  static DocumentReference<Map<String, dynamic>> _invitacion(String codigo) =>
      _fs.collection('invitaciones').doc(codigo);
  static CollectionReference<Map<String, dynamic>> get _solicitudes =>
      _fs.collection('solicitudes');
  static DocumentReference<Map<String, dynamic>> _invitacionActual(
          String grupoId) =>
      _grupos.doc(grupoId).collection('invitacion').doc('actual');

  /// El código de invitación vigente del grupo, o null si no hay.
  static Future<String?> codigoDeInvitacion(String grupoId) async {
    final d = await _invitacionActual(grupoId).get();
    return d.data()?['codigo'] as String?;
  }

  /// Crea un código nuevo y deja sin efecto el anterior.
  static Future<String> crearInvitacion(GrupoCronograma g) async {
    final anterior = await codigoDeInvitacion(g.id);
    final nuevo = generarCodigoInvitacion();
    final lote = _fs.batch();
    if (anterior != null) lote.delete(_invitacion(anterior));
    lote.set(_invitacion(nuevo), {'grupoId': g.id, 'nombreGrupo': g.nombre});
    lote.set(_invitacionActual(g.id), {'codigo': nuevo});
    await lote.commit();
    return nuevo;
  }

  static Future<void> desactivarInvitacion(String grupoId) async {
    final anterior = await codigoDeInvitacion(grupoId);
    if (anterior == null) return;
    final lote = _fs.batch();
    lote.delete(_invitacion(anterior));
    lote.delete(_invitacionActual(grupoId));
    await lote.commit();
  }

  /// En qué situación está la cuenta frente a una invitación.
  static Future<DatosDeInvitacion> consultarInvitacion(String codigo) async {
    final u = _usuario;
    if (u == null || u.isAnonymous) {
      return const DatosDeInvitacion(EstadoInvitacion.sinCuenta);
    }
    if (AuthService.correoSinVerificar &&
        !await AuthService.refrescarVerificacion()) {
      return const DatosDeInvitacion(EstadoInvitacion.sinVerificar);
    }
    final inv = (await _invitacion(codigo).get()).data();
    if (inv == null) {
      return const DatosDeInvitacion(EstadoInvitacion.inactiva);
    }
    final grupoId = inv['grupoId'] as String;
    final nombreGrupo = inv['nombreGrupo'] as String? ?? '';
    final correo = correoActual!;
    if ((await _acceso(correo, grupoId).get()).exists) {
      return DatosDeInvitacion(EstadoInvitacion.yaEsParte,
          nombreGrupo: nombreGrupo);
    }
    if ((await _solicitudes.doc('${grupoId}_${u.uid}').get()).exists) {
      return DatosDeInvitacion(EstadoInvitacion.enviada,
          nombreGrupo: nombreGrupo);
    }
    var nombre = u.displayName ?? '';
    try {
      final perfil = await UsuarioService.obtenerPerfil(u.uid);
      final p = (perfil?['nombre'] as String? ?? '').trim();
      if (p.isNotEmpty) nombre = p;
    } catch (_) {}
    return DatosDeInvitacion(EstadoInvitacion.puedePedir,
        grupoId: grupoId,
        nombreGrupo: nombreGrupo,
        correo: correo,
        nombre: nombre);
  }

  static Future<void> pedirUnirme(
      String grupoId, String codigo, String nombre) async {
    final u = _usuario!;
    final n = nombre.trim();
    await _solicitudes.doc('${grupoId}_${u.uid}').set({
      'grupoId': grupoId,
      'uid': u.uid,
      'email': correoActual,
      'nombre': n.length > 80 ? n.substring(0, 80) : n,
      'codigo': codigo,
      'creada': FieldValue.serverTimestamp(),
    });
  }

  static Stream<List<SolicitudDeIngreso>> streamSolicitudes(String grupoId) =>
      _solicitudes.where('grupoId', isEqualTo: grupoId).snapshots().map((s) => [
            for (final d in s.docs)
              SolicitudDeIngreso(
                  id: d.id,
                  nombre: d.data()['nombre'] as String? ?? '',
                  correo: d.data()['email'] as String? ?? '')
          ]);

  /// Aprueba un pedido: le da acceso con el correo de su cuenta, como
  /// [elegido] (un integrante ya anotado) o como integrante nuevo.
  static Future<void> aprobarSolicitud(
      GrupoCronograma g, SolicitudDeIngreso s, IntegranteGrupo? elegido) async {
    final base = _grupos.doc(g.id);
    final iid = elegido?.id ?? base.collection('integrantes').doc().id;
    final lote = _fs.batch();
    if (elegido == null) {
      lote.set(base.collection('integrantes').doc(iid), {
        'nombre': s.nombre,
        'orden': DateTime.now().millisecondsSinceEpoch ~/ 1000,
      });
    }
    lote.set(base.collection('correos').doc(iid), {'email': s.correo});
    lote.set(_acceso(s.correo, g.id),
        {'integranteId': iid, 'nombreGrupo': g.nombre});
    lote.delete(_solicitudes.doc(s.id));
    await lote.commit();
  }

  static Future<void> rechazarSolicitud(String id) =>
      _solicitudes.doc(id).delete();

  static Future<void> eliminarGrupo(String grupoId) async {
    final base = _grupos.doc(grupoId);
    try {
      await desactivarInvitacion(grupoId);
      final pedidos =
          await _solicitudes.where('grupoId', isEqualTo: grupoId).get();
      for (final d in pedidos.docs) {
        await d.reference.delete();
      }
    } catch (e) {
      debugPrint('No se pudo borrar la invitación del grupo: $e');
    }
    final correos = await base.collection('correos').get();
    for (final d in correos.docs) {
      final email = d.data()['email'] as String? ?? '';
      if (email.isEmpty) continue;
      try {
        await _acceso(email, grupoId).delete();
      } catch (e) {
        debugPrint('No se pudo quitar el acceso de $email: $e');
      }
    }
    Future<void> vaciar(CollectionReference<Map<String, dynamic>> c) async {
      final s = await c.get();
      for (var i = 0; i < s.docs.length; i += 400) {
        final lote = _fs.batch();
        for (final d in s.docs.skip(i).take(400)) {
          lote.delete(d.reference);
        }
        await lote.commit();
      }
    }

    final reuniones = await base.collection('reuniones').get();
    for (final r in reuniones.docs) {
      await vaciar(r.reference.collection('privado'));
    }
    await vaciar(base.collection('reuniones'));
    await vaciar(base.collection('integrantes'));
    await vaciar(base.collection('correos'));
    await base.delete();
  }

  /// Al eliminar la cuenta: borra los grupos de los que la persona es dueña y
  /// la saca de los demás.
  static Future<void> eliminarDatosDeCuenta(String uid, String? correo) async {
    try {
      final propios = await _grupos.where('duenoUid', isEqualTo: uid).get();
      for (final g in propios.docs) {
        await eliminarGrupo(g.id);
      }
    } catch (e) {
      debugPrint('No se pudieron borrar los grupos de la cuenta: $e');
    }
    try {
      final pedidos = await _solicitudes.where('uid', isEqualTo: uid).get();
      for (final d in pedidos.docs) {
        await d.reference.delete();
      }
    } catch (e) {
      debugPrint('No se pudieron borrar los pedidos de ingreso: $e');
    }
    if (correo == null) return;
    try {
      final c = correo.trim().toLowerCase();
      final accesos = await _fs
          .collection('acceso_grupos')
          .doc(c)
          .collection('grupos')
          .get();
      for (final a in accesos.docs) {
        await a.reference.delete();
      }
    } catch (e) {
      debugPrint('No se pudo quitar a la cuenta de los grupos: $e');
    }
  }
}
