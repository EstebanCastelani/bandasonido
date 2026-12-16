// Modelos, constantes y reglas puras generales. Parte de main.dart (ver su lista de `part`).
part of '../main.dart';

// --- MODELOS Y CONSTANTES ---

enum UserRole { musico, cantante }

extension UserRoleTexto on UserRole {
  /// Texto GUARDADO (prefs/Firestore) y que lee rolesDesdeEtiqueta: siempre
  /// en español, sea cual sea el idioma de la app, para que lo que ya está
  /// guardado siga funcionando. Para mostrarlo usar [nombre].
  String get etiqueta => switch (this) {
        UserRole.musico => 'Músico',
        UserRole.cantante => 'Cantante',
      };

  /// Texto para MOSTRAR, en el idioma de la app.
  String nombre(AppLocalizations l) => switch (this) {
        UserRole.musico => l.rolMusico,
        UserRole.cantante => l.rolCantante,
      };
}

/// Un rol guardado ("Músico y Cantante", "Sonidista", o uno escrito a mano
/// como "guitarrista") traducido al idioma de la app para mostrarlo. Lo que
/// no reconoce lo devuelve igual: es un texto que escribió la persona.
String rolParaMostrar(AppLocalizations l, String guardado) {
  final t = guardado.toLowerCase().replaceAll('ú', 'u').trim();
  if (t == 'sonidista') return l.rolSonidista;
  if (t == 'otro') return l.rolOtro;
  final roles = {
    if (t.contains('musico')) UserRole.musico,
    if (t.contains('cantante')) UserRole.cantante,
  };
  // Solo se traduce si el texto es exactamente lo que armaría etiquetaRoles.
  if (roles.isNotEmpty &&
      etiquetaRoles(roles).toLowerCase().replaceAll('ú', 'u') == t) {
    return textoRoles(l, roles);
  }
  return guardado;
}

/// Tope de pedidos que se muestran por sala (D-08 de REQUISITOS.md).
const int kMaximoPedidosVisibles = 200;

/// Topes de las demás escuchas en vivo de Firestore: cada documento que
/// llega cuenta como una lectura, así que ninguna escucha trae sin límite
/// (se cobra por lectura y cada integrante de la sala escucha lo mismo).
/// Son holgados: no se notan en el uso normal.
const int kMaximoSetlist = 200;
const int kMaximoSecuenciasSala = 100;
const int kMaximoBiblioteca = 1000;
const int kMaximoFrases = 100;
const int kMaximoSalasHistorial = 100;

/// Cuántas salas recientes ve en "Mis salas" una cuenta sin Pro. Las demás
/// quedan guardadas y vuelven si la cuenta pasa a Pro.
const int kMaxSalasGratis = 2;

/// Días sin actividad tras los cuales el servidor borra una sala (el mismo valor
/// que DIAS_INACTIVA_SALA en worker/wrangler.toml).
const int kDiasSalaCaducada = 180;

/// ¿Pasó tanto tiempo desde el último acceso que la sala pudo haberse borrado?
/// Sin fecha no se puede saber: se supone que no.
bool salaPudoCaducar(DateTime? ultimoAcceso, DateTime ahora,
    {int dias = kDiasSalaCaducada}) {
  if (ultimoAcceso == null) return false;
  return ahora.difference(ultimoAcceso).inDays >= dias;
}

/// Palabras COMPLETAS que indican un rol de sonido: sonidista, sonido, FOH,
/// monitorista, audio, sound (sound engineer), som (portugués), fónico
/// (italiano), Tontechniker (alemán), "du son" (francés) y "del suono"
/// (italiano). Se busca por palabra entera para que "Somos Mil" no cuente.
final RegExp _palabrasSonido = RegExp(
  r'\b(?:sonidista|sonido|foh|monitorista|sound|audio|som|fonico|tontechniker|du son|del suono)\b',
);

/// Funciones musicales: si el rol nombra alguna junto con una de sonido
/// ("músico y sonidista") es ambiguo y se le pregunta a la persona.
final RegExp _palabrasMusica = RegExp(
  r'\b(?:musico|cantante|vocalista|corista|guitarrista|bajista|baterista|tecladista|pianista|percusionista|violinista|saxofonista|trompetista|director|musician|singer|guitarist|bassist|drummer|keyboardist|pianist|vocalist|musicien|chanteur|musicista)\b',
);

String _normalizarRol(String rol) {
  const de = 'áàäâéèëêíìïîóòöôúùüûñç';
  const a = 'aaaaeeeeiiiioooouuuunc';
  final t = StringBuffer();
  for (final c in rol.toLowerCase().trim().split('')) {
    final i = de.indexOf(c);
    t.write(i >= 0 ? a[i] : c);
  }
  return t.toString();
}

/// true si el rol escrito es SOLO de sonido (sonidista, técnico de sonido,
/// FOH, sound engineer...): esa persona entra directo al panel del sonidista.
bool esRolSonidista(String rol) {
  final t = _normalizarRol(rol);
  return _palabrasSonido.hasMatch(t) && !_palabrasMusica.hasMatch(t);
}

/// true si el rol menciona sonido Y otra función ("Músico y sonidista"):
/// hay que preguntar a dónde quiere entrar.
bool esRolSonidoAmbiguo(String rol) {
  final t = _normalizarRol(rol);
  return _palabrasSonido.hasMatch(t) && _palabrasMusica.hasMatch(t);
}

/// A dónde entra la persona según su rol: true = panel del sonidista, false =
/// pantalla de pedidos, null = canceló el diálogo (se queda donde está).
Future<bool?> decidirEntradaSonidista(BuildContext context, String rol) async {
  if (esRolSonidista(rol)) return true;
  if (!esRolSonidoAmbiguo(rol)) return false;
  final l = context.l10n;
  return showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      scrollable: true,
      title: Text(l.entrarComoSonidistaPregunta),
      content: Text(l.entrarComoSonidistaDetalle),
      actions: [
        TextButton(
            onPressed: () => Navigator.pop(ctx), child: Text(l.cancelar)),
        TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(l.pantallaDePedidos)),
        TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(l.panelDelSonidista)),
      ],
    ),
  );
}

/// Carpeta de las cachés de archivos (PDF y pistas). Es la de datos de la app y
/// NO la temporal: Android vacía la temporal cuando falta espacio, y entonces
/// toda la banda volvería a bajar los mismos archivos en cada ensayo.
Future<Directory> carpetaDeCache(String nombre) async {
  final base = await getApplicationSupportDirectory();
  final d = Directory('${base.path}/$nombre');
  if (!await d.exists()) await d.create(recursive: true);
  return d;
}

/// Nombre estable (16 caracteres hexadecimales) del archivo local de una pista,
/// calculado desde su URL. Dos hashes de 32 bits distintos para que sea casi
/// imposible que dos pistas distintas compartan archivo.
String claveCache(String url) {
  var a = 0x811c9dc5;
  var b = 0x01000193;
  for (final c in url.codeUnits) {
    a ^= c;
    a = (a + (a << 1) + (a << 4) + (a << 7) + (a << 8) + (a << 24)) &
        0xFFFFFFFF;
    b = ((b * 31) + c) & 0xFFFFFFFF;
  }
  return a.toRadixString(16).padLeft(8, '0') +
      b.toRadixString(16).padLeft(8, '0');
}

/// Qué archivos de la caché de pistas conviene borrar: las descargas a medias
/// (.part) con más de [parcialViejo], y las pistas que sobran por encima de
/// [maximo] (se borran primero las más viejas; las de [conservar] nunca).
List<String> archivosParaBorrar(
  List<({String nombre, DateTime fecha})> existentes,
  Set<String> conservar, {
  int maximo = 12,
  Duration parcialViejo = const Duration(days: 1),
  DateTime? ahora,
}) {
  final ahoraReal = ahora ?? DateTime.now();
  final borrar = <String>[];
  final pistas = <({String nombre, DateTime fecha})>[];
  for (final e in existentes) {
    if (e.nombre.endsWith('.part')) {
      if (ahoraReal.difference(e.fecha) > parcialViejo) borrar.add(e.nombre);
    } else {
      pistas.add(e);
    }
  }
  final protegidas = pistas.where((e) => conservar.contains(e.nombre)).length;
  var lugar = maximo - protegidas;
  final otras = pistas.where((e) => !conservar.contains(e.nombre)).toList()
    ..sort((x, y) => y.fecha.compareTo(x.fecha));
  for (final e in otras) {
    if (lugar > 0) {
      lugar--;
    } else {
      borrar.add(e.nombre);
    }
  }
  return borrar;
}

/// Texto entendible para un error técnico (excepción de Firebase, red...):
/// al usuario no se le muestra el código interno, solo qué pasó y qué hacer.
String mensajeError(AppLocalizations l, Object? e) {
  final t = '$e'.toLowerCase();
  if (t.contains('permission-denied') ||
      t.contains('insufficient permissions')) {
    return l.errorSinPermiso;
  }
  if (t.contains('network') ||
      t.contains('channel-error') ||
      t.contains('unavailable') ||
      t.contains('timeout') ||
      t.contains('socketexception') ||
      t.contains('failed host lookup')) {
    return l.errorSinConexion;
  }
  return l.errorGenerico;
}

/// Pregunta si de verdad quiere salir de la sala (un toque suelto en el
/// escenario no debería sacar a nadie). true = salir.
Future<bool> confirmarSalidaSala(BuildContext context) async {
  final l = context.l10n;
  final salir = await showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      scrollable: true,
      title: Text(l.salirDeLaSalaPregunta),
      content: Text(l.salirDeLaSalaDetalle),
      actions: [
        TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(l.cancelar)),
        TextButton(
            onPressed: () => Navigator.pop(ctx, true), child: Text(l.salir)),
      ],
    ),
  );
  return salir ?? false;
}

/// Después de salir de una sala: va al inicio o, si se entró desde "Mis
/// salas", vuelve a esa lista (con el inicio debajo) para elegir otra sala.
void irAlSalirDeSala(BuildContext context, {bool volverAMisSalas = false}) {
  final nav = Navigator.of(context);
  nav.pushAndRemoveUntil(
    MaterialPageRoute(builder: (_) => const IngressMenuScreen()),
    (route) => false,
  );
  if (volverAMisSalas) {
    nav.push(MaterialPageRoute(builder: (_) => const MisSalasScreen()));
  }
}

/// Versión de la app que se muestra en Configuración. Tiene que coincidir
/// con `version:` de pubspec.yaml (lo verifica una prueba).
const String kVersionApp = '1.4.1';

/// Dirección pública de la versión web (para armar el enlace de una sala).
const String kUrlWeb =
    'https://sound-check-pro-web.sound-check-pro-archivos.workers.dev/';

/// Largo máximo de un pedido escrito a mano (también se debería exigir en las reglas).
const int kMaxCaracteresPedido = 200;

/// Largo máximo del nombre con el que se entra a una sala. Las reglas de
/// Firestore aceptan hasta 80 (presencia) y 100 (pedido): este tope va por debajo.
const int kMaxCaracteresNombre = 60;

/// Cómo terminó el intento de enviar un pedido.
enum ResultadoEnvio { enviado, pendiente, fallo }

/// Espera la confirmación de un envío hasta [espera]. Sin red, Firestore deja
/// el envío en cola (no falla ni termina): ahí se devuelve [pendiente] para
/// avisar a la persona en vez de mostrarle un "Enviado" que todavía no es cierto.
Future<ResultadoEnvio> esperarEnvio(Future<void> envio,
    {Duration espera = const Duration(seconds: 4)}) async {
  try {
    await envio.timeout(espera);
    return ResultadoEnvio.enviado;
  } on TimeoutException {
    return ResultadoEnvio.pendiente;
  } catch (_) {
    return ResultadoEnvio.fallo;
  }
}

/// Hay que avisar "sin conexión" solo si alguna vez llegaron datos reales del
/// servidor y ahora lo que se ve viene de la memoria (la primera carga también
/// puede venir del caché y no es una caída).
bool mostrarAvisoSinConexion(
        {required bool vioServidor, required bool desdeCache}) =>
    vioServidor && desdeCache;

/// Código de sala de un enlace del tipo `.../?sala=ABCD2345` (null si no hay o no es válido).
String? codigoDeSalaDesdeUri(Uri uri) {
  final codigo = uri.queryParameters['sala']?.trim().toUpperCase();
  if (codigo == null || !RegExp(r'^[A-Z0-9]{8}$').hasMatch(codigo)) return null;
  return codigo;
}

/// Largo del código de una invitación a un cronograma.
const int kLargoCodigoInvitacion = 20;

/// Código al azar para invitar a un cronograma (no se puede adivinar).
String generarCodigoInvitacion() {
  const alfabeto =
      'ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789';
  final azar = Random.secure();
  return List.generate(kLargoCodigoInvitacion,
      (_) => alfabeto[azar.nextInt(alfabeto.length)]).join();
}

/// El enlace que se comparte para pedir unirse a un cronograma. Android lo abre
/// en la app (ver AndroidManifest.xml); si no, en la web.
String enlaceDeInvitacion(String codigo) => '${kUrlWeb}unirse?i=$codigo';

/// Código de invitación de un enlace `.../unirse?i=...`, o null.
String? codigoDeInvitacionDesdeUri(Uri uri) {
  final partes = uri.pathSegments.where((p) => p.isNotEmpty).toList();
  if (partes.isEmpty || partes.last != 'unirse') return null;
  final c = uri.queryParameters['i'] ?? '';
  return RegExp('^[A-Za-z0-9]{$kLargoCodigoInvitacion}\$').hasMatch(c)
      ? c
      : null;
}

/// La invitación que se abrió y todavía no se resolvió. Se recuerda en el
/// equipo porque antes puede hacer falta iniciar sesión o verificar el correo.
class InvitacionPendiente {
  static const _clave = 'invitacion_pendiente';
  static bool _abierta = false;

  static Future<void> guardar(String codigo) async {
    try {
      final p = await SharedPreferences.getInstance();
      await p.setString(_clave, codigo);
    } catch (_) {}
  }

  static Future<String?> leer() async {
    try {
      final p = await SharedPreferences.getInstance();
      return p.getString(_clave);
    } catch (_) {
      return null;
    }
  }

  static Future<void> olvidar() async {
    try {
      final p = await SharedPreferences.getInstance();
      await p.remove(_clave);
    } catch (_) {}
  }

  /// Abre la pantalla de la invitación si hay una pendiente y no está ya
  /// abierta. [pantallaNueva] indica que se acaba de rehacer la navegación
  /// (la anterior, si la había, ya no está).
  static Future<void> abrirSiHay({bool pantallaNueva = false}) async {
    if (pantallaNueva) _abierta = false;
    final codigo = await leer();
    if (codigo == null || _abierta) return;
    // Sin el correo verificado se espera: quedará pendiente.
    if (AuthService.correoSinVerificar) return;
    final nav = navegadorGlobal.currentState;
    if (nav == null) return;
    _abierta = true;
    await nav.push(
        MaterialPageRoute(builder: (_) => InvitacionScreen(codigo: codigo)));
    _abierta = false;
  }
}

/// Código de sala dentro de lo que leyó el escáner de QR: un enlace de sala
/// (`.../?sala=ABCD2345`) o el código suelto. Null si no es de una sala.
String? codigoDeSalaDesdeTexto(String? texto) {
  final t = texto?.trim() ?? '';
  if (t.isEmpty) return null;
  final suelto = t.toUpperCase();
  if (RegExp(r'^[A-Z0-9]{8}$').hasMatch(suelto)) return suelto;
  final uri = Uri.tryParse(t);
  return uri == null ? null : codigoDeSalaDesdeUri(uri);
}

/// Política de privacidad pública (Google Play exige un enlace dentro de la
/// app). Es una página de la web (frontend/web/privacidad.html).
const String kUrlPoliticaPrivacidad = '${kUrlWeb}privacidad';

/// Abre la política de privacidad en el navegador.
Future<void> abrirPoliticaPrivacidad(BuildContext context) async {
  final mensajero = ScaffoldMessenger.of(context);
  final fallo = context.l10n.noSePudoAbrirElEnlace;
  var abierto = false;
  try {
    abierto = await launchUrl(Uri.parse(kUrlPoliticaPrivacidad),
        mode: LaunchMode.externalApplication);
  } catch (_) {}
  if (!abierto) mensajero.showSnackBar(SnackBar(content: Text(fallo)));
}

/// Correo de soporte y de reportes de problemas.
const String kCorreoSoporte = 'checkprosound@gmail.com';

/// Datos técnicos que acompañan un reporte (versión, sistema, idioma y cuenta).
String datosTecnicosDeReporte(BuildContext context) {
  final sistema = kIsWeb ? 'web' : defaultTargetPlatform.name;
  final cuenta = AuthService.currentUser?.email ?? '-';
  return 'Sound Check Pro $kVersionApp\n'
      'Sistema: $sistema\n'
      'Idioma: ${Localizations.localeOf(context).languageCode}\n'
      'Cuenta: $cuenta';
}

/// Abre el correo del usuario dirigido a soporte. [conReporte] agrega el
/// asunto y los datos técnicos para reportar un problema.
Future<void> escribirASoporte(BuildContext context,
    {required bool conReporte}) async {
  final l = context.l10n;
  final mensajero = ScaffoldMessenger.of(context);
  final fallo = l.noSePudoAbrirElEnlace;
  var uri = 'mailto:$kCorreoSoporte';
  if (conReporte) {
    final cuerpo = '${l.acercaReporteIntro}\n\n\n---\n'
        '${l.acercaReporteTecnico}\n${datosTecnicosDeReporte(context)}';
    uri += '?subject=${Uri.encodeComponent(l.acercaReporteAsunto)}'
        '&body=${Uri.encodeComponent(cuerpo)}';
  }
  var abierto = false;
  try {
    abierto = await launchUrl(Uri.parse(uri));
  } catch (_) {}
  if (!abierto) mensajero.showSnackBar(SnackBar(content: Text(fallo)));
}

/// Pantalla "Acerca de": versión, novedades, reporte de problemas, soporte y
/// política de privacidad.
class AcercaDeScreen extends StatelessWidget {
  const AcercaDeScreen({super.key});

  Widget _fila(BuildContext context, IconData icono, String titulo, String sub,
      VoidCallback alTocar) {
    return Card(
      child: ListTile(
        leading: Icon(icono, color: context.acento),
        title: Text(titulo),
        subtitle: Text(sub),
        onTap: alTocar,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    return Scaffold(
      appBar: AppBarAtras(title: Text(l.acercaDe)),
      body: SafeArea(
        child: ListView(
          padding: rellenoFormulario(context),
          children: [
            const SizedBox(height: 8),
            const Center(
                child: Text('SOUND CHECK PRO',
                    style: TextStyle(fontSize: 20, letterSpacing: 1))),
            const SizedBox(height: 4),
            Center(child: Text(l.versionApp(kVersionApp))),
            const SizedBox(height: 16),
            _fila(context, Icons.auto_awesome, l.acercaNovedades,
                l.acercaNovedadesSub, () {
              showDialog<void>(
                context: context,
                builder: (_) => AlertDialog(
                  title: Text(l.acercaNovedades),
                  content: SingleChildScrollView(
                      child: Text(l.acercaNovedadesTexto)),
                  actions: [
                    TextButton(
                        onPressed: () => Navigator.pop(context),
                        child: Text(
                            MaterialLocalizations.of(context).okButtonLabel)),
                  ],
                ),
              );
            }),
            _fila(
                context,
                Icons.bug_report_outlined,
                l.acercaReportar,
                l.acercaReportarSub,
                () => escribirASoporte(context, conReporte: true)),
            _fila(
                context,
                Icons.mail_outline,
                l.acercaSoporte,
                l.acercaSoporteSub,
                () => escribirASoporte(context, conReporte: false)),
            _fila(context, Icons.shield_outlined, l.politicaDePrivacidad, '',
                () => abrirPoliticaPrivacidad(context)),
          ],
        ),
      ),
    );
  }
}

/// Enlace para unirse a una sala desde el navegador.
String enlaceDeSala(String codigo) => '$kUrlWeb?sala=$codigo';

/// Muestra el código QR y el enlace de la sala para que otros se unan: se
/// escanea con la cámara del celular y abre la web con el código cargado.
Future<void> mostrarCompartirSala(BuildContext context, String codigo) {
  return showDialog<void>(
    context: context,
    builder: (context) => AlertDialog(
      title: Text(context.l10n.compartirSalaTitulo),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Tamaño fijo: QrImageView usa un LayoutBuilder, que no se puede
            // medir dentro de un AlertDialog (falla en modo debug).
            SizedBox(
              width: 224,
              height: 224,
              child: ColoredBox(
                color: Colors.white,
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: QrImageView(
                    data: enlaceDeSala(codigo),
                    size: 200,
                    backgroundColor: Colors.white,
                    semanticsLabel: context.l10n.compartirSalaTitulo,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 12),
            Text(codigo,
                style: TextStyle(
                    fontSize: 28,
                    fontWeight: FontWeight.bold,
                    letterSpacing: 2,
                    color: context.acento)),
            const SizedBox(height: 8),
            Text(context.l10n.compartirSalaAyuda,
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 13)),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () {
            Clipboard.setData(ClipboardData(text: codigo));
            ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(content: Text(context.l10n.codigoDeSalaCopiado)));
          },
          child: Text(context.l10n.copiar),
        ),
        TextButton(
          onPressed: () =>
              Share.share(context.l10n.enlaceSalaTexto(enlaceDeSala(codigo))),
          child: Text(context.l10n.compartir),
        ),
        FilledButton(
          onPressed: () => Navigator.pop(context),
          child: Text(context.l10n.cerrar),
        ),
      ],
    ),
  );
}

/// Entra al panel del sonidista de la sala [codigo] (lo mismo que "Acceso
/// sonidista"), y lo deja guardado para volver a abrirlo al reabrir la app.
Future<void> entrarComoSonidista(BuildContext context, String codigo,
    {String? nombre,
    bool registrar = true,
    bool volverAMisSalas = false}) async {
  final prefs = await SharedPreferences.getInstance();
  await prefs.setString('tipo_login', 'sonidista');
  await prefs.setString('sala_id', codigo);
  // El nombre del sonidista también cuenta como "ocupado" en la sala: la
  // consola lo reserva al abrirse (ver _SonidistaPageState).
  if (nombre != null && nombre.trim().isNotEmpty) {
    await prefs.setString('nombre', nombre.trim());
  }
  if (registrar) {
    await _registrarSalaSiCorresponde(
        codigoSala: codigo, rolUsado: 'Sonidista');
  }
  if (!context.mounted) return;
  Navigator.pushAndRemoveUntil(
    context,
    MaterialPageRoute(
        builder: (_) => SonidistaPage(
            codigoSala: codigo, volverAMisSalas: volverAMisSalas)),
    (route) => false,
  );
}

/// Roles unidos para MOSTRAR ("Músico y Cantante" en el idioma de la app).
String textoRoles(AppLocalizations l, Set<UserRole> roles) {
  final nombres = [
    for (final r in UserRole.values)
      if (roles.contains(r)) r.nombre(l)
  ];
  if (nombres.isEmpty) return UserRole.musico.nombre(l);
  if (nombres.length == 1) return nombres.first;
  return l.rolesYUltimo(
      nombres.sublist(0, nombres.length - 1).join(', '), nombres.last);
}

/// Una persona puede tener varios roles a la vez (ej: canta y toca). Se
/// guardan en prefs/Firestore como un único texto legible ("Músico y
/// Cantante", siempre en español); para mostrarlo ver rolParaMostrar.
String etiquetaRoles(Set<UserRole> roles) {
  final nombres = [
    for (final r in UserRole.values)
      if (roles.contains(r)) r.etiqueta
  ];
  if (nombres.isEmpty) return UserRole.musico.etiqueta;
  if (nombres.length == 1) return nombres.first;
  return '${nombres.sublist(0, nombres.length - 1).join(', ')} y ${nombres.last}';
}

Set<UserRole> rolesDesdeEtiqueta(String? texto) {
  final t = (texto ?? '').toLowerCase().replaceAll('ú', 'u');
  final roles = {
    if (t.contains('musico')) UserRole.musico,
    if (t.contains('cantante')) UserRole.cantante,
  };
  return roles.isEmpty ? {UserRole.musico} : roles;
}

class AppConstants {
  /// Frases rápidas por defecto, en el idioma de la app. Quien envía el pedido
  /// manda este texto tal cual: el sonidista lo ve en el idioma de quien lo
  /// envió.
  static List<String> pedidosRapidos(AppLocalizations l) => [
        l.fraseNoMeEscucho,
        l.fraseHayAcople,
        l.fraseHayZumbido,
        l.fraseMicSinSonido,
        l.fraseListo,
      ];

  /// Las fuentes de los botones "Más / Menos" de Pedidos (en minúscula, para
  /// armar la frase: "Más voz", "Menos retorno"). Cada botón manda
  /// `pedirMas` o `pedirMenos` según el selector.
  static List<String> fuentesPedido(AppLocalizations l) => [
        l.fuenteVolumen,
        l.fuenteRetorno,
        l.fuenteVoz,
        l.fuenteGuitarra,
        l.fuenteTeclado,
        l.fuenteBajo,
        l.fuenteBateria,
        l.fuentePista,
        l.fuenteClick,
        l.fuenteReverb,
      ];
}

/// Primera letra en mayúscula (para el texto de un botón).
String capitalizar(String t) =>
    t.isEmpty ? t : t[0].toUpperCase() + t.substring(1);

/// Genera un código de sala de 8 caracteres alfanuméricos (excluye 0/O/1/I/L
/// para que no se confundan al leerlos en voz alta o escribirlos a mano).
/// 32^8 ≈ 1,1 billones de combinaciones, contra las 900.000 del PIN
/// numérico de 6 dígitos anterior.
String generarCodigoSala() {
  const alfabeto = '23456789ABCDEFGHJKMNPQRSTUVWXYZ';
  final random = Random.secure();
  return List.generate(8, (_) => alfabeto[random.nextInt(alfabeto.length)])
      .join();
}
