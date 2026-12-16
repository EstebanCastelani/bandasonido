import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_en.dart';
import 'app_localizations_es.dart';
import 'app_localizations_fr.dart';
import 'app_localizations_it.dart';
import 'app_localizations_pt.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'l10n/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale)
      : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations)!;
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegate, GlobalCupertinoLocalizations.delegate,
  /// and GlobalWidgetsLocalizations.delegate.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
    delegate,
    GlobalMaterialLocalizations.delegate,
    GlobalCupertinoLocalizations.delegate,
    GlobalWidgetsLocalizations.delegate,
  ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[
    Locale('en'),
    Locale('es'),
    Locale('fr'),
    Locale('it'),
    Locale('pt')
  ];

  /// No description provided for @tuRolPodesMarcarMas.
  ///
  /// In es, this message translates to:
  /// **'Tu rol (podés marcar más de uno)'**
  String get tuRolPodesMarcarMas;

  /// No description provided for @inicioDeSesionConGoogle.
  ///
  /// In es, this message translates to:
  /// **'Inicio de sesión con Google cancelado.'**
  String get inicioDeSesionConGoogle;

  /// No description provided for @elEmailNoEsValido.
  ///
  /// In es, this message translates to:
  /// **'El email no es válido.'**
  String get elEmailNoEsValido;

  /// No description provided for @estaCuentaFueDeshabilitada.
  ///
  /// In es, this message translates to:
  /// **'Esta cuenta fue deshabilitada.'**
  String get estaCuentaFueDeshabilitada;

  /// No description provided for @noExisteUnaCuentaCon.
  ///
  /// In es, this message translates to:
  /// **'No existe una cuenta con ese email. Si te registraste con Google, tocá «Continuar con Google»; si todavía no tenés cuenta, elegí «Registrarme».'**
  String get noExisteUnaCuentaCon;

  /// No description provided for @emailOContrasenaIncorrectos.
  ///
  /// In es, this message translates to:
  /// **'Email o contraseña incorrectos. Si te registraste con Google, tocá «Continuar con Google».'**
  String get emailOContrasenaIncorrectos;

  /// No description provided for @yaExisteUnaCuentaCon.
  ///
  /// In es, this message translates to:
  /// **'Ya existe una cuenta con ese email. Iniciá sesión, o tocá «Continuar con Google» si te registraste así.'**
  String get yaExisteUnaCuentaCon;

  /// No description provided for @laContrasenaDebeTenerAl.
  ///
  /// In es, this message translates to:
  /// **'La contraseña debe tener al menos 6 caracteres.'**
  String get laContrasenaDebeTenerAl;

  /// No description provided for @errorDeAutenticacion.
  ///
  /// In es, this message translates to:
  /// **'Error de autenticación.'**
  String get errorDeAutenticacion;

  /// No description provided for @pausar.
  ///
  /// In es, this message translates to:
  /// **'Pausar'**
  String get pausar;

  /// No description provided for @reproducir.
  ///
  /// In es, this message translates to:
  /// **'Reproducir'**
  String get reproducir;

  /// No description provided for @noSePudoReproducir.
  ///
  /// In es, this message translates to:
  /// **'No se pudo reproducir: {error}'**
  String noSePudoReproducir(Object error);

  /// No description provided for @bajandoElVolumen.
  ///
  /// In es, this message translates to:
  /// **'Bajando el volumen...'**
  String get bajandoElVolumen;

  /// No description provided for @fadeOutS.
  ///
  /// In es, this message translates to:
  /// **'Fade out ({segundos} s)'**
  String fadeOutS(Object segundos);

  /// No description provided for @detener.
  ///
  /// In es, this message translates to:
  /// **'Detener'**
  String get detener;

  /// No description provided for @modoClaroOscuroParaEl.
  ///
  /// In es, this message translates to:
  /// **'Modo claro/oscuro (para el resto de la app)'**
  String get modoClaroOscuroParaEl;

  /// No description provided for @colorDeLaApp.
  ///
  /// In es, this message translates to:
  /// **'Color de la app'**
  String get colorDeLaApp;

  /// No description provided for @comunicacionEnVivoEntreMusicos.
  ///
  /// In es, this message translates to:
  /// **'Comunicación en vivo\nentre músicos y sonidistas'**
  String get comunicacionEnVivoEntreMusicos;

  /// No description provided for @iniciarSesion.
  ///
  /// In es, this message translates to:
  /// **'Iniciar sesión'**
  String get iniciarSesion;

  /// No description provided for @crearCuenta.
  ///
  /// In es, this message translates to:
  /// **'Crear cuenta'**
  String get crearCuenta;

  /// No description provided for @entrarComoInvitado.
  ///
  /// In es, this message translates to:
  /// **'Entrar como invitado'**
  String get entrarComoInvitado;

  /// No description provided for @tiempoReal.
  ///
  /// In es, this message translates to:
  /// **'Tiempo real'**
  String get tiempoReal;

  /// No description provided for @sincronizacionInstantanea.
  ///
  /// In es, this message translates to:
  /// **'Sincronización\ninstantánea'**
  String get sincronizacionInstantanea;

  /// No description provided for @urgente.
  ///
  /// In es, this message translates to:
  /// **'Urgente'**
  String get urgente;

  /// No description provided for @alertasVisualesYSonoras.
  ///
  /// In es, this message translates to:
  /// **'Alertas visuales\ny sonoras'**
  String get alertasVisualesYSonoras;

  /// No description provided for @multiSala.
  ///
  /// In es, this message translates to:
  /// **'Multi-sala'**
  String get multiSala;

  /// No description provided for @manejaVariasBandasYShows.
  ///
  /// In es, this message translates to:
  /// **'Manejá varias\nbandas y shows'**
  String get manejaVariasBandasYShows;

  /// No description provided for @setlistEnVivo.
  ///
  /// In es, this message translates to:
  /// **'Setlist en vivo'**
  String get setlistEnVivo;

  /// No description provided for @listaDeTemasCompartida.
  ///
  /// In es, this message translates to:
  /// **'Lista de temas\ncompartida'**
  String get listaDeTemasCompartida;

  /// No description provided for @completaEmailYContrasena.
  ///
  /// In es, this message translates to:
  /// **'Completá email y contraseña.'**
  String get completaEmailYContrasena;

  /// No description provided for @completaTuPerfil.
  ///
  /// In es, this message translates to:
  /// **'Completá tu perfil'**
  String get completaTuPerfil;

  /// No description provided for @tuNombre.
  ///
  /// In es, this message translates to:
  /// **'Tu nombre'**
  String get tuNombre;

  /// No description provided for @requerido.
  ///
  /// In es, this message translates to:
  /// **'Requerido'**
  String get requerido;

  /// No description provided for @tuRolEjSonidistaGuitarrista.
  ///
  /// In es, this message translates to:
  /// **'Tu rol (ej: sonidista, guitarrista)'**
  String get tuRolEjSonidistaGuitarrista;

  /// No description provided for @guardar.
  ///
  /// In es, this message translates to:
  /// **'Guardar'**
  String get guardar;

  /// No description provided for @recuperarContrasena.
  ///
  /// In es, this message translates to:
  /// **'Recuperar contraseña'**
  String get recuperarContrasena;

  /// No description provided for @tuEmail.
  ///
  /// In es, this message translates to:
  /// **'Tu email'**
  String get tuEmail;

  /// No description provided for @cancelar.
  ///
  /// In es, this message translates to:
  /// **'Cancelar'**
  String get cancelar;

  /// No description provided for @enviarEmail.
  ///
  /// In es, this message translates to:
  /// **'Enviar email'**
  String get enviarEmail;

  /// No description provided for @teEnviamosUnEmailPara.
  ///
  /// In es, this message translates to:
  /// **'Te enviamos un email para restablecer tu contraseña.'**
  String get teEnviamosUnEmailPara;

  /// No description provided for @tuRolEjSonidistaGuitarrista2.
  ///
  /// In es, this message translates to:
  /// **'Tu rol (ej: sonidista, guitarrista, corista)'**
  String get tuRolEjSonidistaGuitarrista2;

  /// No description provided for @email.
  ///
  /// In es, this message translates to:
  /// **'Email'**
  String get email;

  /// No description provided for @emailInvalido.
  ///
  /// In es, this message translates to:
  /// **'Email inválido'**
  String get emailInvalido;

  /// No description provided for @contrasena.
  ///
  /// In es, this message translates to:
  /// **'Contraseña'**
  String get contrasena;

  /// No description provided for @minimo6Caracteres.
  ///
  /// In es, this message translates to:
  /// **'Mínimo 6 caracteres'**
  String get minimo6Caracteres;

  /// No description provided for @olvidasteTuContrasena.
  ///
  /// In es, this message translates to:
  /// **'¿Olvidaste tu contraseña?'**
  String get olvidasteTuContrasena;

  /// No description provided for @registrarme.
  ///
  /// In es, this message translates to:
  /// **'REGISTRARME'**
  String get registrarme;

  /// No description provided for @iniciarSesion2.
  ///
  /// In es, this message translates to:
  /// **'INICIAR SESIÓN'**
  String get iniciarSesion2;

  /// No description provided for @yaTenesCuentaIniciarSesion.
  ///
  /// In es, this message translates to:
  /// **'¿Ya tenés cuenta? Iniciar sesión'**
  String get yaTenesCuentaIniciarSesion;

  /// No description provided for @noTenesCuentaRegistrarme.
  ///
  /// In es, this message translates to:
  /// **'¿No tenés cuenta? Registrarme'**
  String get noTenesCuentaRegistrarme;

  /// No description provided for @continuarConGoogle.
  ///
  /// In es, this message translates to:
  /// **'Continuar con Google'**
  String get continuarConGoogle;

  /// No description provided for @oConTuCorreo.
  ///
  /// In es, this message translates to:
  /// **'o con tu correo'**
  String get oConTuCorreo;

  /// No description provided for @continuarSinCuenta.
  ///
  /// In es, this message translates to:
  /// **'Continuar sin cuenta'**
  String get continuarSinCuenta;

  /// No description provided for @cerrarSesionDeCuenta.
  ///
  /// In es, this message translates to:
  /// **'Cerrar sesión de cuenta'**
  String get cerrarSesionDeCuenta;

  /// No description provided for @sesion.
  ///
  /// In es, this message translates to:
  /// **'Sesión: {usuario}'**
  String sesion(Object usuario);

  /// No description provided for @crearNuevaSala.
  ///
  /// In es, this message translates to:
  /// **'CREAR NUEVA SALA'**
  String get crearNuevaSala;

  /// No description provided for @unirmeASala.
  ///
  /// In es, this message translates to:
  /// **'UNIRME A SALA'**
  String get unirmeASala;

  /// No description provided for @misSalas.
  ///
  /// In es, this message translates to:
  /// **'MIS SALAS'**
  String get misSalas;

  /// No description provided for @misFrases.
  ///
  /// In es, this message translates to:
  /// **'MIS FRASES'**
  String get misFrases;

  /// No description provided for @miRepertorio.
  ///
  /// In es, this message translates to:
  /// **'MI REPERTORIO'**
  String get miRepertorio;

  /// No description provided for @misSecuencias.
  ///
  /// In es, this message translates to:
  /// **'MIS SECUENCIAS'**
  String get misSecuencias;

  /// No description provided for @accesoSonidista.
  ///
  /// In es, this message translates to:
  /// **'ACCESO SONIDISTA'**
  String get accesoSonidista;

  /// No description provided for @elegiLaIdentidadVisualDe.
  ///
  /// In es, this message translates to:
  /// **'Elegí la identidad visual de la app. Se guarda en este dispositivo.'**
  String get elegiLaIdentidadVisualDe;

  /// No description provided for @marcaAlMenosUnRol.
  ///
  /// In es, this message translates to:
  /// **'Marcá al menos un rol.'**
  String get marcaAlMenosUnRol;

  /// No description provided for @errorAlIngresar.
  ///
  /// In es, this message translates to:
  /// **'Error al ingresar: {error}'**
  String errorAlIngresar(Object error);

  /// No description provided for @configurarSala.
  ///
  /// In es, this message translates to:
  /// **'Configurar Sala'**
  String get configurarSala;

  /// No description provided for @tuPinDeSala.
  ///
  /// In es, this message translates to:
  /// **'Tu PIN de Sala'**
  String get tuPinDeSala;

  /// No description provided for @pinCopiado.
  ///
  /// In es, this message translates to:
  /// **'PIN copiado'**
  String get pinCopiado;

  /// No description provided for @tuNombre2.
  ///
  /// In es, this message translates to:
  /// **'Tu Nombre'**
  String get tuNombre2;

  /// No description provided for @empezar.
  ///
  /// In es, this message translates to:
  /// **'EMPEZAR'**
  String get empezar;

  /// No description provided for @unirseASala.
  ///
  /// In es, this message translates to:
  /// **'Unirse a Sala'**
  String get unirseASala;

  /// No description provided for @codigoDeSala8Caracteres.
  ///
  /// In es, this message translates to:
  /// **'Código de sala (8 caracteres)'**
  String get codigoDeSala8Caracteres;

  /// No description provided for @unirme.
  ///
  /// In es, this message translates to:
  /// **'UNIRME'**
  String get unirme;

  /// No description provided for @nombreParaEstaSala.
  ///
  /// In es, this message translates to:
  /// **'Nombre para esta sala'**
  String get nombreParaEstaSala;

  /// No description provided for @ejBandaXEnsayoJueves.
  ///
  /// In es, this message translates to:
  /// **'Ej: Banda X - Ensayo jueves'**
  String get ejBandaXEnsayoJueves;

  /// No description provided for @misSalas2.
  ///
  /// In es, this message translates to:
  /// **'Mis salas'**
  String get misSalas2;

  /// No description provided for @necesitasIniciarSesionParaTener.
  ///
  /// In es, this message translates to:
  /// **'Necesitás iniciar sesión para tener un historial de salas.'**
  String get necesitasIniciarSesionParaTener;

  /// No description provided for @guardarUnHistorialDeVarias.
  ///
  /// In es, this message translates to:
  /// **'Guardar un historial de varias salas/bandas para volver a entrar con un toque es una función Pro.'**
  String get guardarUnHistorialDeVarias;

  /// No description provided for @todaviaNoEntrasteANinguna.
  ///
  /// In es, this message translates to:
  /// **'Todavía no entraste a ninguna sala con esta cuenta.'**
  String get todaviaNoEntrasteANinguna;

  /// No description provided for @renombrar.
  ///
  /// In es, this message translates to:
  /// **'Renombrar'**
  String get renombrar;

  /// No description provided for @quitarDelHistorial.
  ///
  /// In es, this message translates to:
  /// **'Quitar del historial'**
  String get quitarDelHistorial;

  /// No description provided for @queQueresVerEnLa.
  ///
  /// In es, this message translates to:
  /// **'¿Qué querés ver en la sala?'**
  String get queQueresVerEnLa;

  /// No description provided for @seGuardaEnEsteDispositivo.
  ///
  /// In es, this message translates to:
  /// **'Se guarda en este dispositivo. Tiene que quedar al menos una.'**
  String get seGuardaEnEsteDispositivo;

  /// No description provided for @urgenteEnviado.
  ///
  /// In es, this message translates to:
  /// **'¡Urgente enviado!: {texto}'**
  String urgenteEnviado(Object texto);

  /// No description provided for @enviado.
  ///
  /// In es, this message translates to:
  /// **'Enviado: {texto}'**
  String enviado(Object texto);

  /// No description provided for @cerrarSesion.
  ///
  /// In es, this message translates to:
  /// **'Cerrar Sesión'**
  String get cerrarSesion;

  /// No description provided for @codigoDeSalaCopiado.
  ///
  /// In es, this message translates to:
  /// **'Código de sala copiado'**
  String get codigoDeSalaCopiado;

  /// No description provided for @sala.
  ///
  /// In es, this message translates to:
  /// **'SALA: {codigoSala}'**
  String sala(Object codigoSala);

  /// No description provided for @pantallaSiempreEncendidaActivado.
  ///
  /// In es, this message translates to:
  /// **'Pantalla siempre encendida: activado'**
  String get pantallaSiempreEncendidaActivado;

  /// No description provided for @pantallaSiempreEncendidaDesactivado.
  ///
  /// In es, this message translates to:
  /// **'Pantalla siempre encendida: desactivado'**
  String get pantallaSiempreEncendidaDesactivado;

  /// No description provided for @elegirQueVerEnLa.
  ///
  /// In es, this message translates to:
  /// **'Elegir qué ver en la sala'**
  String get elegirQueVerEnLa;

  /// No description provided for @escribirPedidoPersonalizado.
  ///
  /// In es, this message translates to:
  /// **'Escribir pedido personalizado...'**
  String get escribirPedidoPersonalizado;

  /// No description provided for @pedidoUrgenteActivado.
  ///
  /// In es, this message translates to:
  /// **'Pedido urgente: activado'**
  String get pedidoUrgenteActivado;

  /// No description provided for @marcarElProximoPedidoComo.
  ///
  /// In es, this message translates to:
  /// **'Marcar el próximo pedido como urgente'**
  String get marcarElProximoPedidoComo;

  /// No description provided for @misUltimosPedidos.
  ///
  /// In es, this message translates to:
  /// **'MIS ÚLTIMOS PEDIDOS'**
  String get misUltimosPedidos;

  /// No description provided for @error.
  ///
  /// In es, this message translates to:
  /// **'Error: {error}'**
  String error(Object error);

  /// No description provided for @sinPedidosPropios.
  ///
  /// In es, this message translates to:
  /// **'Sin pedidos propios'**
  String get sinPedidosPropios;

  /// No description provided for @eliminandoPedido.
  ///
  /// In es, this message translates to:
  /// **'Eliminando pedido: \"{pedido}\"'**
  String eliminandoPedido(Object pedido);

  /// No description provided for @consola.
  ///
  /// In es, this message translates to:
  /// **'Consola: {respuesta}'**
  String consola(Object respuesta);

  /// No description provided for @desdeMiBiblioteca.
  ///
  /// In es, this message translates to:
  /// **'Desde mi biblioteca'**
  String get desdeMiBiblioteca;

  /// No description provided for @buscarEnBibliotecasDeLa.
  ///
  /// In es, this message translates to:
  /// **'Buscar en bibliotecas de la sala'**
  String get buscarEnBibliotecasDeLa;

  /// No description provided for @necesitasIniciarSesionParaUsar.
  ///
  /// In es, this message translates to:
  /// **'Necesitás iniciar sesión para usar tu biblioteca.'**
  String get necesitasIniciarSesionParaUsar;

  /// No description provided for @tuBibliotecaEstaVacia.
  ///
  /// In es, this message translates to:
  /// **'Tu biblioteca está vacía.'**
  String get tuBibliotecaEstaVacia;

  /// No description provided for @titulo.
  ///
  /// In es, this message translates to:
  /// **'Título...'**
  String get titulo;

  /// No description provided for @tonalidad.
  ///
  /// In es, this message translates to:
  /// **'Tonalidad...'**
  String get tonalidad;

  /// No description provided for @sinResultados.
  ///
  /// In es, this message translates to:
  /// **'Sin resultados.'**
  String get sinResultados;

  /// No description provided for @noSePudoBuscarIntenta.
  ///
  /// In es, this message translates to:
  /// **'No se pudo buscar. Intentá de nuevo en un momento.'**
  String get noSePudoBuscarIntenta;

  /// No description provided for @todaviaNoHayBibliotecasPara.
  ///
  /// In es, this message translates to:
  /// **'Todavía no hay bibliotecas para buscar en esta sala.'**
  String get todaviaNoHayBibliotecasPara;

  /// No description provided for @de.
  ///
  /// In es, this message translates to:
  /// **'de {propietario}'**
  String de(Object propietario);

  /// No description provided for @elSetlistEstaVacioNo.
  ///
  /// In es, this message translates to:
  /// **'El setlist está vacío, no hay nada para exportar.'**
  String get elSetlistEstaVacioNo;

  /// No description provided for @setlistSala.
  ///
  /// In es, this message translates to:
  /// **'Setlist — Sala {codigoSala}\n\n'**
  String setlistSala(Object codigoSala);

  /// No description provided for @exportarSetlist.
  ///
  /// In es, this message translates to:
  /// **'Exportar setlist'**
  String get exportarSetlist;

  /// No description provided for @copiadoAlPortapapeles.
  ///
  /// In es, this message translates to:
  /// **'Copiado al portapapeles'**
  String get copiadoAlPortapapeles;

  /// No description provided for @copiar.
  ///
  /// In es, this message translates to:
  /// **'Copiar'**
  String get copiar;

  /// No description provided for @setlistSala2.
  ///
  /// In es, this message translates to:
  /// **'Setlist - Sala {codigoSala}'**
  String setlistSala2(Object codigoSala);

  /// No description provided for @compartir.
  ///
  /// In es, this message translates to:
  /// **'Compartir'**
  String get compartir;

  /// No description provided for @cerrar.
  ///
  /// In es, this message translates to:
  /// **'Cerrar'**
  String get cerrar;

  /// No description provided for @agregado.
  ///
  /// In es, this message translates to:
  /// **'Agregado: {titulo}'**
  String agregado(Object titulo);

  /// No description provided for @todaviaNoHayTemasEn.
  ///
  /// In es, this message translates to:
  /// **'Todavía no hay temas en la lista.'**
  String get todaviaNoHayTemasEn;

  /// No description provided for @cambiarEstadoDelTema.
  ///
  /// In es, this message translates to:
  /// **'Cambiar estado del tema'**
  String get cambiarEstadoDelTema;

  /// No description provided for @pendiente.
  ///
  /// In es, this message translates to:
  /// **'Próximo'**
  String get pendiente;

  /// No description provided for @pausadoCorteTecnico.
  ///
  /// In es, this message translates to:
  /// **'Pendiente'**
  String get pausadoCorteTecnico;

  /// No description provided for @tocado.
  ///
  /// In es, this message translates to:
  /// **'Finalizado'**
  String get tocado;

  /// No description provided for @pausado.
  ///
  /// In es, this message translates to:
  /// **'PENDIENTE'**
  String get pausado;

  /// No description provided for @proximo.
  ///
  /// In es, this message translates to:
  /// **'PRÓXIMO'**
  String get proximo;

  /// No description provided for @subidoPor.
  ///
  /// In es, this message translates to:
  /// **'Subido por {persona}'**
  String subidoPor(Object persona);

  /// No description provided for @verCifradoTransponer.
  ///
  /// In es, this message translates to:
  /// **'Ver cifrado (transponer)'**
  String get verCifradoTransponer;

  /// No description provided for @exportarCompartirSetlist.
  ///
  /// In es, this message translates to:
  /// **'Exportar / compartir setlist'**
  String get exportarCompartirSetlist;

  /// No description provided for @agregarCancion.
  ///
  /// In es, this message translates to:
  /// **'Agregar canción'**
  String get agregarCancion;

  /// No description provided for @necesitasIniciarSesionParaUsar2.
  ///
  /// In es, this message translates to:
  /// **'Necesitás iniciar sesión para usar tus secuencias.'**
  String get necesitasIniciarSesionParaUsar2;

  /// No description provided for @noTenesSecuenciasTodaviaSubilas.
  ///
  /// In es, this message translates to:
  /// **'No tenés secuencias todavía.\nSubilas desde \"Mis secuencias\" en el menú principal.'**
  String get noTenesSecuenciasTodaviaSubilas;

  /// No description provided for @buscarSecuencia.
  ///
  /// In es, this message translates to:
  /// **'Buscar secuencia...'**
  String get buscarSecuencia;

  /// No description provided for @yaEstaEnLaSala.
  ///
  /// In es, this message translates to:
  /// **'Ya está en la sala'**
  String get yaEstaEnLaSala;

  /// No description provided for @elegiLasSecuenciasDeHoy.
  ///
  /// In es, this message translates to:
  /// **'Elegí las secuencias de hoy'**
  String get elegiLasSecuenciasDeHoy;

  /// No description provided for @cargarALaSala.
  ///
  /// In es, this message translates to:
  /// **'CARGAR {cantidad} A LA SALA'**
  String cargarALaSala(Object cantidad);

  /// No description provided for @noSePudieronCargar.
  ///
  /// In es, this message translates to:
  /// **'No se pudieron cargar: {error}'**
  String noSePudieronCargar(Object error);

  /// No description provided for @quitarDeLaSala.
  ///
  /// In es, this message translates to:
  /// **'Quitar de la sala'**
  String get quitarDeLaSala;

  /// No description provided for @quitarDeLasSecuenciasDe.
  ///
  /// In es, this message translates to:
  /// **'¿Quitar \"{titulo}\" de las secuencias de hoy? Sigue estando en la biblioteca de quien la subió.'**
  String quitarDeLasSecuenciasDe(Object titulo);

  /// No description provided for @quitar.
  ///
  /// In es, this message translates to:
  /// **'Quitar'**
  String get quitar;

  /// No description provided for @noSePudoGuardarEl.
  ///
  /// In es, this message translates to:
  /// **'No se pudo guardar el ajuste: {error}'**
  String noSePudoGuardarEl(Object error);

  /// No description provided for @seGuardaParaTodaLa.
  ///
  /// In es, this message translates to:
  /// **'Se guarda para toda la sala. Tono, tempo y volumen se cambian por separado.'**
  String get seGuardaParaTodaLa;

  /// No description provided for @tono.
  ///
  /// In es, this message translates to:
  /// **'TONO (SEMITONOS)'**
  String get tono;

  /// No description provided for @bajarUnSemitono.
  ///
  /// In es, this message translates to:
  /// **'Bajar un semitono'**
  String get bajarUnSemitono;

  /// No description provided for @subirUnSemitono.
  ///
  /// In es, this message translates to:
  /// **'Subir un semitono'**
  String get subirUnSemitono;

  /// No description provided for @elCambioDeTonoPor.
  ///
  /// In es, this message translates to:
  /// **'El cambio de tono por ahora solo funciona en la versión web.'**
  String get elCambioDeTonoPor;

  /// No description provided for @tempo.
  ///
  /// In es, this message translates to:
  /// **'TEMPO'**
  String get tempo;

  /// No description provided for @masLento1.
  ///
  /// In es, this message translates to:
  /// **'Más lento (1%)'**
  String get masLento1;

  /// No description provided for @masRapido1.
  ///
  /// In es, this message translates to:
  /// **'Más rápido (1%)'**
  String get masRapido1;

  /// No description provided for @volumen.
  ///
  /// In es, this message translates to:
  /// **'VOLUMEN'**
  String get volumen;

  /// No description provided for @bajar5.
  ///
  /// In es, this message translates to:
  /// **'Bajar 5%'**
  String get bajar5;

  /// No description provided for @subir5.
  ///
  /// In es, this message translates to:
  /// **'Subir 5%'**
  String get subir5;

  /// No description provided for @restablecerComoSeSubio.
  ///
  /// In es, this message translates to:
  /// **'Restablecer (como se subió)'**
  String get restablecerComoSeSubio;

  /// No description provided for @noSePudieronCargarLas.
  ///
  /// In es, this message translates to:
  /// **'No se pudieron cargar las secuencias: {error}'**
  String noSePudieronCargarLas(Object error);

  /// No description provided for @cargadaPor.
  ///
  /// In es, this message translates to:
  /// **'Cargada por {persona}'**
  String cargadaPor(Object persona);

  /// No description provided for @tonoTempoYVolumen.
  ///
  /// In es, this message translates to:
  /// **'Tono, tempo y volumen'**
  String get tonoTempoYVolumen;

  /// No description provided for @repetir.
  ///
  /// In es, this message translates to:
  /// **'Repetir'**
  String get repetir;

  /// No description provided for @todaviaNoHaySecuenciasCargadas.
  ///
  /// In es, this message translates to:
  /// **'Todavía no hay secuencias cargadas para hoy.'**
  String get todaviaNoHaySecuenciasCargadas;

  /// No description provided for @todaviaNoHaySecuenciasCargadas2.
  ///
  /// In es, this message translates to:
  /// **'Todavía no hay secuencias cargadas para hoy.\nTocá + para elegirlas de \"Mis secuencias\".'**
  String get todaviaNoHaySecuenciasCargadas2;

  /// No description provided for @cargarSecuenciasDeHoy.
  ///
  /// In es, this message translates to:
  /// **'Cargar secuencias de hoy'**
  String get cargarSecuenciasDeHoy;

  /// No description provided for @nuevaFrase.
  ///
  /// In es, this message translates to:
  /// **'Nueva frase'**
  String get nuevaFrase;

  /// No description provided for @textoDeLaFrase.
  ///
  /// In es, this message translates to:
  /// **'Texto de la frase'**
  String get textoDeLaFrase;

  /// No description provided for @agregar.
  ///
  /// In es, this message translates to:
  /// **'Agregar'**
  String get agregar;

  /// No description provided for @editarFrase.
  ///
  /// In es, this message translates to:
  /// **'Editar frase'**
  String get editarFrase;

  /// No description provided for @misFrases2.
  ///
  /// In es, this message translates to:
  /// **'Mis frases'**
  String get misFrases2;

  /// No description provided for @necesitasIniciarSesionParaEditar.
  ///
  /// In es, this message translates to:
  /// **'Necesitás iniciar sesión para editar tus frases.'**
  String get necesitasIniciarSesionParaEditar;

  /// No description provided for @todaviaNoTenesFrasesPropias.
  ///
  /// In es, this message translates to:
  /// **'Todavía no tenés frases propias cargadas.'**
  String get todaviaNoTenesFrasesPropias;

  /// No description provided for @cargarFrasesPorDefecto.
  ///
  /// In es, this message translates to:
  /// **'Cargar frases por defecto'**
  String get cargarFrasesPorDefecto;

  /// No description provided for @funcionPro.
  ///
  /// In es, this message translates to:
  /// **'Función Pro'**
  String get funcionPro;

  /// No description provided for @subirTusPropiasPartiturasCifrados.
  ///
  /// In es, this message translates to:
  /// **'Subir tus propias partituras/cifrados en PDF es parte de Sound Check Pro. Activá tu cuenta Pro para usar esta función.'**
  String get subirTusPropiasPartiturasCifrados;

  /// No description provided for @entendido.
  ///
  /// In es, this message translates to:
  /// **'Entendido'**
  String get entendido;

  /// No description provided for @errorAlSubir.
  ///
  /// In es, this message translates to:
  /// **'Error al subir: {error}'**
  String errorAlSubir(Object error);

  /// No description provided for @nuevaCancion.
  ///
  /// In es, this message translates to:
  /// **'Nueva canción'**
  String get nuevaCancion;

  /// No description provided for @editarCancion.
  ///
  /// In es, this message translates to:
  /// **'Editar canción'**
  String get editarCancion;

  /// No description provided for @titulo2.
  ///
  /// In es, this message translates to:
  /// **'Título'**
  String get titulo2;

  /// No description provided for @tonalidadOpcional.
  ///
  /// In es, this message translates to:
  /// **'Tonalidad (opcional)'**
  String get tonalidadOpcional;

  /// No description provided for @cifradoEnTextoOpcionalPara.
  ///
  /// In es, this message translates to:
  /// **'Cifrado en texto (opcional, para transponer)'**
  String get cifradoEnTextoOpcionalPara;

  /// No description provided for @pegaLosAcordesAcaEj.
  ///
  /// In es, this message translates to:
  /// **'Pegá los acordes acá. Ej: [C]Amazing [G]grace...'**
  String get pegaLosAcordesAcaEj;

  /// No description provided for @regenerarCifrados.
  ///
  /// In es, this message translates to:
  /// **'Regenerar cifrados'**
  String get regenerarCifrados;

  /// No description provided for @seVaAVolverA.
  ///
  /// In es, this message translates to:
  /// **'Se va a volver a leer cada PDF de tu biblioteca para rearmar el cifrado con los acordes ubicados como en el PDF original.\n\nEsto reemplaza el cifrado en texto que tengas guardado en cada canción (incluido lo que hayas editado a mano). Las canciones cuyo PDF no tiene texto seleccionable no se tocan.'**
  String get seVaAVolverA;

  /// No description provided for @regenerar.
  ///
  /// In es, this message translates to:
  /// **'Regenerar'**
  String get regenerar;

  /// No description provided for @preparando.
  ///
  /// In es, this message translates to:
  /// **'Preparando...'**
  String get preparando;

  /// No description provided for @procesandoDe.
  ///
  /// In es, this message translates to:
  /// **'Procesando {hechas} de {total}...'**
  String procesandoDe(Object hechas, Object total);

  /// No description provided for @actualizadas.
  ///
  /// In es, this message translates to:
  /// **'{cantidad} actualizadas'**
  String actualizadas(Object cantidad);

  /// No description provided for @sinTextoEnElPdf.
  ///
  /// In es, this message translates to:
  /// **'{cantidad} sin texto en el PDF'**
  String sinTextoEnElPdf(Object cantidad);

  /// No description provided for @conError.
  ///
  /// In es, this message translates to:
  /// **'{cantidad} con error'**
  String conError(Object cantidad);

  /// No description provided for @cifrados.
  ///
  /// In es, this message translates to:
  /// **'Cifrados: {detalle}.'**
  String cifrados(Object detalle);

  /// No description provided for @eliminarCancion.
  ///
  /// In es, this message translates to:
  /// **'¿Eliminar canción?'**
  String get eliminarCancion;

  /// No description provided for @seBorraDeTuBiblioteca.
  ///
  /// In es, this message translates to:
  /// **'Se borra de tu biblioteca. Si está en el setlist de alguna sala, va a dejar de abrir.'**
  String get seBorraDeTuBiblioteca;

  /// No description provided for @eliminar.
  ///
  /// In es, this message translates to:
  /// **'Eliminar'**
  String get eliminar;

  /// No description provided for @miRepertorio2.
  ///
  /// In es, this message translates to:
  /// **'Mi repertorio'**
  String get miRepertorio2;

  /// No description provided for @regenerarCifradosDesdeLosPdf.
  ///
  /// In es, this message translates to:
  /// **'Regenerar cifrados desde los PDF'**
  String get regenerarCifradosDesdeLosPdf;

  /// No description provided for @necesitasIniciarSesionParaTener2.
  ///
  /// In es, this message translates to:
  /// **'Necesitás iniciar sesión para tener tu biblioteca.'**
  String get necesitasIniciarSesionParaTener2;

  /// No description provided for @subirTusPropiasPartiturasEs.
  ///
  /// In es, this message translates to:
  /// **'Subir tus propias partituras es una función Pro.'**
  String get subirTusPropiasPartiturasEs;

  /// No description provided for @masInfo.
  ///
  /// In es, this message translates to:
  /// **'Más info'**
  String get masInfo;

  /// No description provided for @todaviaNoSubisteNingunaCancion.
  ///
  /// In es, this message translates to:
  /// **'Todavía no subiste ninguna canción.'**
  String get todaviaNoSubisteNingunaCancion;

  /// No description provided for @tonalidad2.
  ///
  /// In es, this message translates to:
  /// **'Tonalidad: {tonalidad}'**
  String tonalidad2(Object tonalidad);

  /// No description provided for @subirTusPropiasSecuenciasEs.
  ///
  /// In es, this message translates to:
  /// **'Subir tus propias secuencias es parte de Sound Check Pro. Activá tu cuenta Pro para usar esta función.'**
  String get subirTusPropiasSecuenciasEs;

  /// No description provided for @archivoDemasiadoGrande.
  ///
  /// In es, this message translates to:
  /// **'Archivo demasiado grande'**
  String get archivoDemasiadoGrande;

  /// No description provided for @archivosDemasiadoGrandes.
  ///
  /// In es, this message translates to:
  /// **'Archivos demasiado grandes'**
  String get archivosDemasiadoGrandes;

  /// No description provided for @elMaximoPorArchivoEs.
  ///
  /// In es, this message translates to:
  /// **'{lista}\n\nEl máximo por archivo es {limite}. Convertilo a MP3 (a 192 kbps una canción entera ocupa unos 6-9 MB) y volvé a subirlo, o subilo desde la versión web, que lo convierte sola.'**
  String elMaximoPorArchivoEs(Object lista, Object limite);

  /// No description provided for @convirtiendoAMp3.
  ///
  /// In es, this message translates to:
  /// **'Convirtiendo a MP3{contador}'**
  String convirtiendoAMp3(Object contador);

  /// No description provided for @convirtiendoAMp32.
  ///
  /// In es, this message translates to:
  /// **'Convirtiendo a MP3 {porcentaje}%{contador}'**
  String convirtiendoAMp32(Object porcentaje, Object contador);

  /// No description provided for @subiendo.
  ///
  /// In es, this message translates to:
  /// **'Subiendo{contador}'**
  String subiendo(Object contador);

  /// No description provided for @secuenciasSubidas.
  ///
  /// In es, this message translates to:
  /// **'Secuencias subidas'**
  String get secuenciasSubidas;

  /// No description provided for @algunasSecuenciasNoSeSubieron.
  ///
  /// In es, this message translates to:
  /// **'Algunas secuencias no se subieron'**
  String get algunasSecuenciasNoSeSubieron;

  /// No description provided for @seConvirtieronAMp3Porque.
  ///
  /// In es, this message translates to:
  /// **'Se convirtieron a MP3 para que no pasen de {limite} ni de 192 kbps:\n{lista}'**
  String seConvirtieronAMp3Porque(Object limite, Object lista);

  /// No description provided for @noSePudieronSubir.
  ///
  /// In es, this message translates to:
  /// **'No se pudieron subir:\n{lista}'**
  String noSePudieronSubir(Object lista);

  /// No description provided for @renombrarSecuencia.
  ///
  /// In es, this message translates to:
  /// **'Renombrar secuencia'**
  String get renombrarSecuencia;

  /// No description provided for @eliminarSecuencia.
  ///
  /// In es, this message translates to:
  /// **'Eliminar secuencia'**
  String get eliminarSecuencia;

  /// No description provided for @eliminarDeTuBiblioteca.
  ///
  /// In es, this message translates to:
  /// **'¿Eliminar \"{titulo}\" de tu biblioteca?'**
  String eliminarDeTuBiblioteca(Object titulo);

  /// No description provided for @misSecuencias2.
  ///
  /// In es, this message translates to:
  /// **'Mis secuencias'**
  String get misSecuencias2;

  /// No description provided for @necesitasIniciarSesionParaTener3.
  ///
  /// In es, this message translates to:
  /// **'Necesitás iniciar sesión para tener tus secuencias.'**
  String get necesitasIniciarSesionParaTener3;

  /// No description provided for @errorAlCargar.
  ///
  /// In es, this message translates to:
  /// **'Error al cargar: {error}'**
  String errorAlCargar(Object error);

  /// No description provided for @todaviaNoSubisteSecuenciasToca.
  ///
  /// In es, this message translates to:
  /// **'Todavía no subiste secuencias.\nTocá el botón de abajo para cargar tus pistas de audio (MP3, WAV, M4A...).'**
  String get todaviaNoSubisteSecuenciasToca;

  /// No description provided for @subirSecuencias.
  ///
  /// In es, this message translates to:
  /// **'Subir secuencias'**
  String get subirSecuencias;

  /// No description provided for @restablecerTonoOriginal.
  ///
  /// In es, this message translates to:
  /// **'Restablecer tono original'**
  String get restablecerTonoOriginal;

  /// No description provided for @sincronizadoConTodaLaSala.
  ///
  /// In es, this message translates to:
  /// **'Sincronizado con toda la sala (tocá para desincronizar)'**
  String get sincronizadoConTodaLaSala;

  /// No description provided for @desincronizadoCambiosSoloLocalesToca.
  ///
  /// In es, this message translates to:
  /// **'Desincronizado — cambios solo locales (tocá para volver a sincronizar)'**
  String get desincronizadoCambiosSoloLocalesToca;

  /// No description provided for @noSePudoCargarEl.
  ///
  /// In es, this message translates to:
  /// **'No se pudo cargar el PDF.\n{error}'**
  String noSePudoCargarEl(Object error);

  /// No description provided for @errorAlIngresarAlPanel.
  ///
  /// In es, this message translates to:
  /// **'Error al ingresar al panel: {error}'**
  String errorAlIngresarAlPanel(Object error);

  /// No description provided for @accesoSonidista2.
  ///
  /// In es, this message translates to:
  /// **'Acceso Sonidista'**
  String get accesoSonidista2;

  /// No description provided for @pinDeSalaOCrear.
  ///
  /// In es, this message translates to:
  /// **'PIN de Sala o Crear Sala'**
  String get pinDeSalaOCrear;

  /// No description provided for @accederAlPanel.
  ///
  /// In es, this message translates to:
  /// **'ACCEDER AL PANEL'**
  String get accederAlPanel;

  /// No description provided for @tuRespuesta.
  ///
  /// In es, this message translates to:
  /// **'Tu respuesta: {respuesta}'**
  String tuRespuesta(Object respuesta);

  /// No description provided for @responderPrivado.
  ///
  /// In es, this message translates to:
  /// **'Responder privado'**
  String get responderPrivado;

  /// No description provided for @responderA.
  ///
  /// In es, this message translates to:
  /// **'Responder a {musico}'**
  String responderA(Object musico);

  /// No description provided for @pedido.
  ///
  /// In es, this message translates to:
  /// **'Pedido: \"{pedido}\"'**
  String pedido(Object pedido);

  /// No description provided for @escribirRespuestaPrivada.
  ///
  /// In es, this message translates to:
  /// **'Escribir respuesta privada...'**
  String get escribirRespuestaPrivada;

  /// No description provided for @enviar.
  ///
  /// In es, this message translates to:
  /// **'Enviar'**
  String get enviar;

  /// No description provided for @consola2.
  ///
  /// In es, this message translates to:
  /// **'Consola: {codigoSala}'**
  String consola2(Object codigoSala);

  /// No description provided for @borrarTodo.
  ///
  /// In es, this message translates to:
  /// **'¿Borrar todo?'**
  String get borrarTodo;

  /// No description provided for @no.
  ///
  /// In es, this message translates to:
  /// **'No'**
  String get no;

  /// No description provided for @si.
  ///
  /// In es, this message translates to:
  /// **'Sí'**
  String get si;

  /// No description provided for @agrupadoPorRolActivado.
  ///
  /// In es, this message translates to:
  /// **'Agrupado por rol: activado'**
  String get agrupadoPorRolActivado;

  /// No description provided for @verAgrupadoPorRol.
  ///
  /// In es, this message translates to:
  /// **'Ver agrupado por rol'**
  String get verAgrupadoPorRol;

  /// No description provided for @errorDeConexion.
  ///
  /// In es, this message translates to:
  /// **'Error de conexión: {error}'**
  String errorDeConexion(Object error);

  /// No description provided for @esperandoPedidos.
  ///
  /// In es, this message translates to:
  /// **'Esperando pedidos...'**
  String get esperandoPedidos;

  /// No description provided for @todaviaNoAtendisteNingunPedido.
  ///
  /// In es, this message translates to:
  /// **'Todavía no atendiste ningún pedido'**
  String get todaviaNoAtendisteNingunPedido;

  /// No description provided for @nombreApp.
  ///
  /// In es, this message translates to:
  /// **'Sound Check Pro'**
  String get nombreApp;

  /// No description provided for @rolMusico.
  ///
  /// In es, this message translates to:
  /// **'Músico'**
  String get rolMusico;

  /// No description provided for @rolCantante.
  ///
  /// In es, this message translates to:
  /// **'Cantante'**
  String get rolCantante;

  /// No description provided for @rolSonidista.
  ///
  /// In es, this message translates to:
  /// **'Sonidista'**
  String get rolSonidista;

  /// No description provided for @rolOtro.
  ///
  /// In es, this message translates to:
  /// **'Otro'**
  String get rolOtro;

  /// No description provided for @rolesYUltimo.
  ///
  /// In es, this message translates to:
  /// **'{lista} y {ultimo}'**
  String rolesYUltimo(String lista, String ultimo);

  /// No description provided for @paletaEscenarioNombre.
  ///
  /// In es, this message translates to:
  /// **'Escenario'**
  String get paletaEscenarioNombre;

  /// No description provided for @paletaEscenarioTag.
  ///
  /// In es, this message translates to:
  /// **'Neón celeste y violeta'**
  String get paletaEscenarioTag;

  /// No description provided for @paletaConsolaNombre.
  ///
  /// In es, this message translates to:
  /// **'Consola'**
  String get paletaConsolaNombre;

  /// No description provided for @paletaConsolaTag.
  ///
  /// In es, this message translates to:
  /// **'Violeta, refinado'**
  String get paletaConsolaTag;

  /// No description provided for @paletaPlacaNombre.
  ///
  /// In es, this message translates to:
  /// **'Placa'**
  String get paletaPlacaNombre;

  /// No description provided for @paletaPlacaTag.
  ///
  /// In es, this message translates to:
  /// **'Grafito + ámbar VU'**
  String get paletaPlacaTag;

  /// No description provided for @paletaWashNombre.
  ///
  /// In es, this message translates to:
  /// **'Wash'**
  String get paletaWashNombre;

  /// No description provided for @paletaWashTag.
  ///
  /// In es, this message translates to:
  /// **'Teal de luz de escenario'**
  String get paletaWashTag;

  /// No description provided for @paletaLuzDeTrabajoNombre.
  ///
  /// In es, this message translates to:
  /// **'Luz de trabajo'**
  String get paletaLuzDeTrabajoNombre;

  /// No description provided for @paletaLuzDeTrabajoTag.
  ///
  /// In es, this message translates to:
  /// **'Máximo contraste'**
  String get paletaLuzDeTrabajoTag;

  /// No description provided for @paletaCamarinNombre.
  ///
  /// In es, this message translates to:
  /// **'Camarín'**
  String get paletaCamarinNombre;

  /// No description provided for @paletaCamarinTag.
  ///
  /// In es, this message translates to:
  /// **'Rosa pastel, suave'**
  String get paletaCamarinTag;

  /// No description provided for @paletaManzanaNombre.
  ///
  /// In es, this message translates to:
  /// **'Manzana'**
  String get paletaManzanaNombre;

  /// No description provided for @paletaManzanaTag.
  ///
  /// In es, this message translates to:
  /// **'Verde manzana, fresco'**
  String get paletaManzanaTag;

  /// No description provided for @agregarNCanciones.
  ///
  /// In es, this message translates to:
  /// **'Agregar ({n})'**
  String agregarNCanciones(int n);

  /// No description provided for @yaEstaEnElSetlist.
  ///
  /// In es, this message translates to:
  /// **'Ya está en el setlist'**
  String get yaEstaEnElSetlist;

  /// No description provided for @yaEstaEnElSetlistEnTono.
  ///
  /// In es, this message translates to:
  /// **'Ya está en el setlist en {tono}'**
  String yaEstaEnElSetlistEnTono(String tono);

  /// No description provided for @editarCifrado.
  ///
  /// In es, this message translates to:
  /// **'Editar cifrado'**
  String get editarCifrado;

  /// No description provided for @editorCifradoAyuda.
  ///
  /// In es, this message translates to:
  /// **'Arrastrá un acorde para moverlo y tocá para corregirlo. Tocá un espacio sobre la letra para agregar uno. Se edita en el tono original.'**
  String get editorCifradoAyuda;

  /// No description provided for @acordeHint.
  ///
  /// In es, this message translates to:
  /// **'Acorde (ej. Am7)'**
  String get acordeHint;

  /// No description provided for @editarLetra.
  ///
  /// In es, this message translates to:
  /// **'Editar letra'**
  String get editarLetra;

  /// No description provided for @agregarLineaDebajo.
  ///
  /// In es, this message translates to:
  /// **'Agregar línea debajo'**
  String get agregarLineaDebajo;

  /// No description provided for @agregarNotaOSeccion.
  ///
  /// In es, this message translates to:
  /// **'Agregar nota o sección'**
  String get agregarNotaOSeccion;

  /// No description provided for @borrarLinea.
  ///
  /// In es, this message translates to:
  /// **'Borrar línea'**
  String get borrarLinea;

  /// No description provided for @borrarAcorde.
  ///
  /// In es, this message translates to:
  /// **'Borrar acorde'**
  String get borrarAcorde;

  /// No description provided for @descartarCambiosPregunta.
  ///
  /// In es, this message translates to:
  /// **'¿Descartar los cambios?'**
  String get descartarCambiosPregunta;

  /// No description provided for @descartar.
  ///
  /// In es, this message translates to:
  /// **'Descartar'**
  String get descartar;

  /// No description provided for @seguirEditando.
  ///
  /// In es, this message translates to:
  /// **'Seguir editando'**
  String get seguirEditando;

  /// No description provided for @cifradoGuardado.
  ///
  /// In es, this message translates to:
  /// **'Cifrado guardado'**
  String get cifradoGuardado;

  /// No description provided for @textoDeLaLinea.
  ///
  /// In es, this message translates to:
  /// **'Texto de la línea'**
  String get textoDeLaLinea;

  /// No description provided for @avisoCambioParaTodos.
  ///
  /// In es, this message translates to:
  /// **'Este cambio lo van a ver todos en la sala.'**
  String get avisoCambioParaTodos;

  /// No description provided for @volverAlOriginal.
  ///
  /// In es, this message translates to:
  /// **'Volver al original'**
  String get volverAlOriginal;

  /// No description provided for @volverAlOriginalPregunta.
  ///
  /// In es, this message translates to:
  /// **'¿Volver al cifrado original del PDF? Se pierden los cambios que hiciste en el editor.'**
  String get volverAlOriginalPregunta;

  /// No description provided for @noSePudoLeerElPdf.
  ///
  /// In es, this message translates to:
  /// **'No se pudo leer el texto del PDF.'**
  String get noSePudoLeerElPdf;

  /// No description provided for @pestanaFrases.
  ///
  /// In es, this message translates to:
  /// **'Frases'**
  String get pestanaFrases;

  /// No description provided for @pestanaFuentes.
  ///
  /// In es, this message translates to:
  /// **'Fuentes'**
  String get pestanaFuentes;

  /// No description provided for @nombreDeLaFuenteHint.
  ///
  /// In es, this message translates to:
  /// **'Ej. Violín'**
  String get nombreDeLaFuenteHint;

  /// No description provided for @nuevaFuente.
  ///
  /// In es, this message translates to:
  /// **'Nueva fuente'**
  String get nuevaFuente;

  /// No description provided for @editarFuente.
  ///
  /// In es, this message translates to:
  /// **'Editar fuente'**
  String get editarFuente;

  /// No description provided for @maximoDeFuentes.
  ///
  /// In es, this message translates to:
  /// **'Podés tener hasta {n} fuentes.'**
  String maximoDeFuentes(int n);

  /// No description provided for @restablecerFuentes.
  ///
  /// In es, this message translates to:
  /// **'Restablecer'**
  String get restablecerFuentes;

  /// No description provided for @restablecerFuentesPregunta.
  ///
  /// In es, this message translates to:
  /// **'¿Volver a las fuentes de siempre? Se pierden las que armaste.'**
  String get restablecerFuentesPregunta;

  /// No description provided for @fuentesAyuda.
  ///
  /// In es, this message translates to:
  /// **'Son los botones Más y Menos de Pedidos. Mantené apretado para ordenarlos.'**
  String get fuentesAyuda;

  /// No description provided for @frasesAyuda.
  ///
  /// In es, this message translates to:
  /// **'Son los botones de frases de Pedidos. Mantené apretado para ordenarlos.'**
  String get frasesAyuda;

  /// No description provided for @verificaTuCorreo.
  ///
  /// In es, this message translates to:
  /// **'Verificá tu correo'**
  String get verificaTuCorreo;

  /// No description provided for @verificaTuCorreoDetalle.
  ///
  /// In es, this message translates to:
  /// **'Para ver los cronogramas donde te agregaron, tenés que verificar {correo}. Abrí el mail que te enviamos y tocá el enlace; después volvé acá.'**
  String verificaTuCorreoDetalle(String correo);

  /// No description provided for @yaLoVerifique.
  ///
  /// In es, this message translates to:
  /// **'Ya lo verifiqué'**
  String get yaLoVerifique;

  /// No description provided for @reenviarCorreo.
  ///
  /// In es, this message translates to:
  /// **'Reenviar correo'**
  String get reenviarCorreo;

  /// No description provided for @correoDeVerificacionEnviado.
  ///
  /// In es, this message translates to:
  /// **'Te enviamos un correo a {correo}. Revisá también el spam.'**
  String correoDeVerificacionEnviado(String correo);

  /// No description provided for @correoTodaviaSinVerificar.
  ///
  /// In es, this message translates to:
  /// **'Todavía no figura como verificado. Abrí el enlace del correo y probá de nuevo.'**
  String get correoTodaviaSinVerificar;

  /// No description provided for @accesosArrastrarAyuda.
  ///
  /// In es, this message translates to:
  /// **'Mantené apretado un botón y arrastralo: para ordenarlo, o para pasarlo del inicio al menú ☰ y al revés.'**
  String get accesosArrastrarAyuda;

  /// No description provided for @accesosInicioVacio.
  ///
  /// In es, this message translates to:
  /// **'No quedan botones en el inicio. Arrastrá uno acá.'**
  String get accesosInicioVacio;

  /// No description provided for @cronoSoloParticipantes.
  ///
  /// In es, this message translates to:
  /// **'Solo los que participan'**
  String get cronoSoloParticipantes;

  /// No description provided for @cronoSoloParticipantesAyuda.
  ///
  /// In es, this message translates to:
  /// **'Los demás ven que hay reunión ese día, pero no pueden abrirla.'**
  String get cronoSoloParticipantesAyuda;

  /// No description provided for @cronoMesSoloParticipantes.
  ///
  /// In es, this message translates to:
  /// **'Mes solo para quienes figuran'**
  String get cronoMesSoloParticipantes;

  /// No description provided for @cronoFechaSoloParticipantes.
  ///
  /// In es, this message translates to:
  /// **'Solo para quienes participan en esta fecha.'**
  String get cronoFechaSoloParticipantes;

  /// No description provided for @cronoMesSoloParticipantesAyuda.
  ///
  /// In es, this message translates to:
  /// **'Quien figura en alguna fecha del mes ve todo el mes; quien no figura ve el mes pero no lo puede abrir.'**
  String get cronoMesSoloParticipantesAyuda;

  /// No description provided for @cronoMesBloqueado.
  ///
  /// In es, this message translates to:
  /// **'Este mes es solamente para los que figuran en el cronograma'**
  String get cronoMesBloqueado;

  /// No description provided for @atras.
  ///
  /// In es, this message translates to:
  /// **'Atrás'**
  String get atras;

  /// No description provided for @invertirColores.
  ///
  /// In es, this message translates to:
  /// **'Invertir colores'**
  String get invertirColores;

  /// No description provided for @consolaTeRespondio.
  ///
  /// In es, this message translates to:
  /// **'Consola · te respondió'**
  String get consolaTeRespondio;

  /// No description provided for @cancionesAgregadas.
  ///
  /// In es, this message translates to:
  /// **'{n} canciones agregadas'**
  String cancionesAgregadas(int n);

  /// No description provided for @pestanaPedidos.
  ///
  /// In es, this message translates to:
  /// **'Pedidos'**
  String get pestanaPedidos;

  /// No description provided for @pestanaHistorial.
  ///
  /// In es, this message translates to:
  /// **'Historial'**
  String get pestanaHistorial;

  /// No description provided for @pestanaSetlist.
  ///
  /// In es, this message translates to:
  /// **'Setlist'**
  String get pestanaSetlist;

  /// No description provided for @pestanaSecuencias.
  ///
  /// In es, this message translates to:
  /// **'Secuencias'**
  String get pestanaSecuencias;

  /// No description provided for @fraseVolumenRetorno.
  ///
  /// In es, this message translates to:
  /// **'Volumen retorno'**
  String get fraseVolumenRetorno;

  /// No description provided for @fraseVolumenAl2.
  ///
  /// In es, this message translates to:
  /// **'Volumen al 2'**
  String get fraseVolumenAl2;

  /// No description provided for @fraseVolumenAl3.
  ///
  /// In es, this message translates to:
  /// **'Volumen al 3'**
  String get fraseVolumenAl3;

  /// No description provided for @fraseVolumenAl4.
  ///
  /// In es, this message translates to:
  /// **'Volumen al 4'**
  String get fraseVolumenAl4;

  /// No description provided for @fraseVolumenGuitarra.
  ///
  /// In es, this message translates to:
  /// **'Volumen guitarra'**
  String get fraseVolumenGuitarra;

  /// No description provided for @fraseVolumenTeclado.
  ///
  /// In es, this message translates to:
  /// **'Volumen teclado'**
  String get fraseVolumenTeclado;

  /// No description provided for @fraseVolumenTalkback.
  ///
  /// In es, this message translates to:
  /// **'Volumen Talkback'**
  String get fraseVolumenTalkback;

  /// No description provided for @fraseVolumenPista.
  ///
  /// In es, this message translates to:
  /// **'Volumen pista'**
  String get fraseVolumenPista;

  /// No description provided for @fraseVolumenClick.
  ///
  /// In es, this message translates to:
  /// **'Volumen click'**
  String get fraseVolumenClick;

  /// No description provided for @fraseVolumenCoordinador.
  ///
  /// In es, this message translates to:
  /// **'Volumen coordinador'**
  String get fraseVolumenCoordinador;

  /// No description provided for @fraseVolumenGeneral.
  ///
  /// In es, this message translates to:
  /// **'Volumen general'**
  String get fraseVolumenGeneral;

  /// No description provided for @fraseListo.
  ///
  /// In es, this message translates to:
  /// **'Listo'**
  String get fraseListo;

  /// No description provided for @tonoOriginal.
  ///
  /// In es, this message translates to:
  /// **'Original'**
  String get tonoOriginal;

  /// No description provided for @semitonosConSigno.
  ///
  /// In es, this message translates to:
  /// **'{cantidad, plural, =1{{signo}{cantidad} semitono} other{{signo}{cantidad} semitonos}}'**
  String semitonosConSigno(String signo, int cantidad);

  /// No description provided for @ajusteTono.
  ///
  /// In es, this message translates to:
  /// **'Tono {valor}'**
  String ajusteTono(String valor);

  /// No description provided for @ajusteTempo.
  ///
  /// In es, this message translates to:
  /// **'Tempo {valor}%'**
  String ajusteTempo(int valor);

  /// No description provided for @ajusteVolumen.
  ///
  /// In es, this message translates to:
  /// **'Vol {valor}%'**
  String ajusteVolumen(int valor);

  /// No description provided for @secuenciasParaHoy.
  ///
  /// In es, this message translates to:
  /// **'{cantidad, plural, =1{1 secuencia para hoy} other{{cantidad} secuencias para hoy}}'**
  String secuenciasParaHoy(int cantidad);

  /// No description provided for @idioma.
  ///
  /// In es, this message translates to:
  /// **'Idioma'**
  String get idioma;

  /// No description provided for @idiomaDescripcion.
  ///
  /// In es, this message translates to:
  /// **'Elegí el idioma de la app. Se guarda en este dispositivo.'**
  String get idiomaDescripcion;

  /// No description provided for @escribiTuRol.
  ///
  /// In es, this message translates to:
  /// **'Escribí tu rol.'**
  String get escribiTuRol;

  /// No description provided for @configuracion.
  ///
  /// In es, this message translates to:
  /// **'Configuración'**
  String get configuracion;

  /// No description provided for @colores.
  ///
  /// In es, this message translates to:
  /// **'Colores'**
  String get colores;

  /// No description provided for @escribiTuNombre.
  ///
  /// In es, this message translates to:
  /// **'Escribí tu nombre.'**
  String get escribiTuNombre;

  /// No description provided for @escribiElPin.
  ///
  /// In es, this message translates to:
  /// **'Escribí el PIN de la sala.'**
  String get escribiElPin;

  /// No description provided for @pinDe8Caracteres.
  ///
  /// In es, this message translates to:
  /// **'El código tiene 8 caracteres.'**
  String get pinDe8Caracteres;

  /// No description provided for @errorSinConexion.
  ///
  /// In es, this message translates to:
  /// **'No hay conexión. Revisá tu internet e intentá de nuevo.'**
  String get errorSinConexion;

  /// No description provided for @errorSinPermiso.
  ///
  /// In es, this message translates to:
  /// **'No tenés permiso para hacer esto.'**
  String get errorSinPermiso;

  /// No description provided for @errorGenerico.
  ///
  /// In es, this message translates to:
  /// **'Algo salió mal. Intentá de nuevo.'**
  String get errorGenerico;

  /// No description provided for @reintentar.
  ///
  /// In es, this message translates to:
  /// **'Reintentar'**
  String get reintentar;

  /// No description provided for @deshacer.
  ///
  /// In es, this message translates to:
  /// **'Deshacer'**
  String get deshacer;

  /// No description provided for @pedidoEliminado.
  ///
  /// In es, this message translates to:
  /// **'Pedido eliminado'**
  String get pedidoEliminado;

  /// No description provided for @marcarAtendido.
  ///
  /// In es, this message translates to:
  /// **'Marcar como atendido'**
  String get marcarAtendido;

  /// No description provided for @salirDeLaSala.
  ///
  /// In es, this message translates to:
  /// **'Salir de la sala'**
  String get salirDeLaSala;

  /// No description provided for @salirDeLaSalaPregunta.
  ///
  /// In es, this message translates to:
  /// **'¿Salir de la sala?'**
  String get salirDeLaSalaPregunta;

  /// No description provided for @salirDeLaSalaDetalle.
  ///
  /// In es, this message translates to:
  /// **'Para volver a entrar vas a necesitar el código de la sala.'**
  String get salirDeLaSalaDetalle;

  /// No description provided for @salir.
  ///
  /// In es, this message translates to:
  /// **'Salir'**
  String get salir;

  /// No description provided for @fraseMasVolumen.
  ///
  /// In es, this message translates to:
  /// **'Más volumen'**
  String get fraseMasVolumen;

  /// No description provided for @fraseMenosVolumen.
  ///
  /// In es, this message translates to:
  /// **'Menos volumen'**
  String get fraseMenosVolumen;

  /// No description provided for @borrarBusqueda.
  ///
  /// In es, this message translates to:
  /// **'Borrar búsqueda'**
  String get borrarBusqueda;

  /// No description provided for @borrarTodosLosPedidos.
  ///
  /// In es, this message translates to:
  /// **'Borrar todos los pedidos'**
  String get borrarTodosLosPedidos;

  /// No description provided for @entrarComoSonidistaPregunta.
  ///
  /// In es, this message translates to:
  /// **'¿Entrar como sonidista?'**
  String get entrarComoSonidistaPregunta;

  /// No description provided for @entrarComoSonidistaDetalle.
  ///
  /// In es, this message translates to:
  /// **'Tu rol menciona sonido. Podés entrar al panel del sonidista o a la pantalla de pedidos.'**
  String get entrarComoSonidistaDetalle;

  /// No description provided for @panelDelSonidista.
  ///
  /// In es, this message translates to:
  /// **'Panel del sonidista'**
  String get panelDelSonidista;

  /// No description provided for @pantallaDePedidos.
  ///
  /// In es, this message translates to:
  /// **'Pantalla de pedidos'**
  String get pantallaDePedidos;

  /// No description provided for @pedidoYaNoExiste.
  ///
  /// In es, this message translates to:
  /// **'Ese pedido ya no existe.'**
  String get pedidoYaNoExiste;

  /// No description provided for @noHayAcordesParaTransponer.
  ///
  /// In es, this message translates to:
  /// **'No se encontraron acordes para transponer.'**
  String get noHayAcordesParaTransponer;

  /// No description provided for @ajustadoPor.
  ///
  /// In es, this message translates to:
  /// **'Ajustado por {persona}'**
  String ajustadoPor(String persona);

  /// No description provided for @sinConexionAviso.
  ///
  /// In es, this message translates to:
  /// **'Sin conexión. Los pedidos se enviarán cuando vuelva la red.'**
  String get sinConexionAviso;

  /// No description provided for @pedidoPendienteSinConexion.
  ///
  /// In es, this message translates to:
  /// **'Sin conexión: el pedido se enviará cuando vuelva la red. No cierres la app.'**
  String get pedidoPendienteSinConexion;

  /// No description provided for @noSePudoEnviarPedido.
  ///
  /// In es, this message translates to:
  /// **'No se pudo enviar el pedido.'**
  String get noSePudoEnviarPedido;

  /// No description provided for @versionApp.
  ///
  /// In es, this message translates to:
  /// **'Versión {version}'**
  String versionApp(String version);

  /// No description provided for @compartirEnlaceSala.
  ///
  /// In es, this message translates to:
  /// **'Compartir enlace de la sala'**
  String get compartirEnlaceSala;

  /// No description provided for @enlaceSalaTexto.
  ///
  /// In es, this message translates to:
  /// **'Unite a mi sala en Sound Check Pro: {enlace}'**
  String enlaceSalaTexto(String enlace);

  /// No description provided for @salaQuitadaDelHistorial.
  ///
  /// In es, this message translates to:
  /// **'Sala quitada del historial'**
  String get salaQuitadaDelHistorial;

  /// No description provided for @eliminarCuenta.
  ///
  /// In es, this message translates to:
  /// **'Eliminar mi cuenta'**
  String get eliminarCuenta;

  /// No description provided for @eliminarCuentaExplicacion.
  ///
  /// In es, this message translates to:
  /// **'Se van a borrar de forma permanente tu cuenta, tu perfil, tus frases, tu repertorio y tus secuencias (con los archivos que subiste) y tu historial de salas. Esto no se puede deshacer. Los pedidos y las salas que comparten otras personas no se borran.'**
  String get eliminarCuentaExplicacion;

  /// No description provided for @eliminarCuentaContrasena.
  ///
  /// In es, this message translates to:
  /// **'Contraseña actual (para confirmar)'**
  String get eliminarCuentaContrasena;

  /// No description provided for @eliminarDefinitivamente.
  ///
  /// In es, this message translates to:
  /// **'Eliminar definitivamente'**
  String get eliminarDefinitivamente;

  /// No description provided for @eliminarCuentaPregunta.
  ///
  /// In es, this message translates to:
  /// **'¿Eliminar tu cuenta para siempre?'**
  String get eliminarCuentaPregunta;

  /// No description provided for @eliminandoCuenta.
  ///
  /// In es, this message translates to:
  /// **'Eliminando tu cuenta…'**
  String get eliminandoCuenta;

  /// No description provided for @cuentaEliminada.
  ///
  /// In es, this message translates to:
  /// **'Tu cuenta y tus datos fueron eliminados'**
  String get cuentaEliminada;

  /// No description provided for @noSePudoEliminarCuenta.
  ///
  /// In es, this message translates to:
  /// **'No se pudo eliminar la cuenta. Revisá tu conexión y probá de nuevo.'**
  String get noSePudoEliminarCuenta;

  /// No description provided for @alertas.
  ///
  /// In es, this message translates to:
  /// **'Alertas de pedidos'**
  String get alertas;

  /// No description provided for @alertasExplicacion.
  ///
  /// In es, this message translates to:
  /// **'Cómo te avisa la consola cuando llega un pedido. Los urgentes suenan dos veces, vibran más fuerte y hacen un destello rojo.'**
  String get alertasExplicacion;

  /// No description provided for @alertaSonido.
  ///
  /// In es, this message translates to:
  /// **'Sonido'**
  String get alertaSonido;

  /// No description provided for @alertaVolumen.
  ///
  /// In es, this message translates to:
  /// **'Volumen del aviso'**
  String get alertaVolumen;

  /// No description provided for @alertaVibracion.
  ///
  /// In es, this message translates to:
  /// **'Vibración'**
  String get alertaVibracion;

  /// No description provided for @alertaDestello.
  ///
  /// In es, this message translates to:
  /// **'Destello rojo en urgentes'**
  String get alertaDestello;

  /// No description provided for @probarAlerta.
  ///
  /// In es, this message translates to:
  /// **'Probar alerta'**
  String get probarAlerta;

  /// No description provided for @probarAlertaUrgente.
  ///
  /// In es, this message translates to:
  /// **'Probar alerta urgente'**
  String get probarAlertaUrgente;

  /// No description provided for @respuestasRapidas.
  ///
  /// In es, this message translates to:
  /// **'Respuestas rápidas'**
  String get respuestasRapidas;

  /// No description provided for @respRapidaYaEsta.
  ///
  /// In es, this message translates to:
  /// **'Ya está'**
  String get respRapidaYaEsta;

  /// No description provided for @respRapidaUnMomento.
  ///
  /// In es, this message translates to:
  /// **'Un momento'**
  String get respRapidaUnMomento;

  /// No description provided for @respRapidaLoVeo.
  ///
  /// In es, this message translates to:
  /// **'Lo veo'**
  String get respRapidaLoVeo;

  /// No description provided for @respRapidaNoPuedoAhora.
  ///
  /// In es, this message translates to:
  /// **'No puedo ahora'**
  String get respRapidaNoPuedoAhora;

  /// No description provided for @respRapidaRevisaCable.
  ///
  /// In es, this message translates to:
  /// **'Revisá tu cable'**
  String get respRapidaRevisaCable;

  /// No description provided for @pedidoEnviado.
  ///
  /// In es, this message translates to:
  /// **'Enviado'**
  String get pedidoEnviado;

  /// No description provided for @pedidoVisto.
  ///
  /// In es, this message translates to:
  /// **'Visto por el sonidista'**
  String get pedidoVisto;

  /// No description provided for @pedidoAtendido.
  ///
  /// In es, this message translates to:
  /// **'Atendido'**
  String get pedidoAtendido;

  /// No description provided for @masOpciones.
  ///
  /// In es, this message translates to:
  /// **'Más opciones'**
  String get masOpciones;

  /// No description provided for @modoShow.
  ///
  /// In es, this message translates to:
  /// **'Modo show (bloquear pantalla)'**
  String get modoShow;

  /// No description provided for @modoShowDesbloquear.
  ///
  /// In es, this message translates to:
  /// **'Mantené apretado el candado para desbloquear'**
  String get modoShowDesbloquear;

  /// No description provided for @alertas2.
  ///
  /// In es, this message translates to:
  /// **'Alertas'**
  String get alertas2;

  /// No description provided for @listosSinConexion.
  ///
  /// In es, this message translates to:
  /// **'Sin conexión: {listos} de {total} temas listos'**
  String listosSinConexion(int listos, int total);

  /// No description provided for @aceptarYSubir.
  ///
  /// In es, this message translates to:
  /// **'Aceptar'**
  String get aceptarYSubir;

  /// No description provided for @omitirEste.
  ///
  /// In es, this message translates to:
  /// **'Omitir este'**
  String get omitirEste;

  /// No description provided for @cancelarTodos.
  ///
  /// In es, this message translates to:
  /// **'Cancelar todos'**
  String get cancelarTodos;

  /// No description provided for @subiendoArchivo.
  ///
  /// In es, this message translates to:
  /// **'Subiendo…'**
  String get subiendoArchivo;

  /// No description provided for @progresoCola.
  ///
  /// In es, this message translates to:
  /// **'{actual} de {total}'**
  String progresoCola(int actual, int total);

  /// No description provided for @resumenSubidos.
  ///
  /// In es, this message translates to:
  /// **'{cantidad, plural, =1{1 subido} other{{cantidad} subidos}}'**
  String resumenSubidos(int cantidad);

  /// No description provided for @resumenOmitidos.
  ///
  /// In es, this message translates to:
  /// **'{cantidad, plural, =1{1 omitido} other{{cantidad} omitidos}}'**
  String resumenOmitidos(int cantidad);

  /// No description provided for @resumenSinProcesar.
  ///
  /// In es, this message translates to:
  /// **'{cantidad, plural, =1{1 sin procesar} other{{cantidad} sin procesar}}'**
  String resumenSinProcesar(int cantidad);

  /// No description provided for @cantidadCanciones.
  ///
  /// In es, this message translates to:
  /// **'{cantidad, plural, =1{1 canción} other{{cantidad} canciones}}'**
  String cantidadCanciones(int cantidad);

  /// No description provided for @noSeEncontraronCanciones.
  ///
  /// In es, this message translates to:
  /// **'No se encontraron canciones con “{busqueda}”'**
  String noSeEncontraronCanciones(String busqueda);

  /// No description provided for @volverAlVisor.
  ///
  /// In es, this message translates to:
  /// **'Volver a la canción'**
  String get volverAlVisor;

  /// No description provided for @archivoPesaMasDelMaximo.
  ///
  /// In es, this message translates to:
  /// **'El archivo pesa {tamano} y el máximo es {maximo}. Probá con una versión más liviana.'**
  String archivoPesaMasDelMaximo(Object tamano, Object maximo);

  /// No description provided for @espacioInsuficiente.
  ///
  /// In es, this message translates to:
  /// **'No hay espacio suficiente: usás {usado} de {cuota}. Eliminá canciones o secuencias para liberar lugar.'**
  String espacioInsuficiente(Object usado, Object cuota);

  /// No description provided for @compartirSalaTitulo.
  ///
  /// In es, this message translates to:
  /// **'Compartir sala'**
  String get compartirSalaTitulo;

  /// No description provided for @compartirSalaAyuda.
  ///
  /// In es, this message translates to:
  /// **'Escaneá el código con la cámara del celular para unirte, o compartí el enlace.'**
  String get compartirSalaAyuda;

  /// No description provided for @corregirAcordes.
  ///
  /// In es, this message translates to:
  /// **'{cantidad, plural, =1{Corregir 1 acorde mal escrito} other{Corregir {cantidad} acordes mal escritos}} ({ejemplos})'**
  String corregirAcordes(int cantidad, String ejemplos);

  /// No description provided for @exportarChordPro.
  ///
  /// In es, this message translates to:
  /// **'Exportar repertorio (ChordPro)'**
  String get exportarChordPro;

  /// No description provided for @exportarCopia.
  ///
  /// In es, this message translates to:
  /// **'Guardar copia de respaldo'**
  String get exportarCopia;

  /// No description provided for @importarTexto.
  ///
  /// In es, this message translates to:
  /// **'Importar canciones de texto'**
  String get importarTexto;

  /// No description provided for @nadaParaExportar.
  ///
  /// In es, this message translates to:
  /// **'No hay canciones con cifrado para exportar'**
  String get nadaParaExportar;

  /// No description provided for @importarSinCanciones.
  ///
  /// In es, this message translates to:
  /// **'No se encontraron canciones en los archivos'**
  String get importarSinCanciones;

  /// No description provided for @importarArchivoMal.
  ///
  /// In es, this message translates to:
  /// **'No se pudo leer {archivo}'**
  String importarArchivoMal(String archivo);

  /// No description provided for @comoFunciona.
  ///
  /// In es, this message translates to:
  /// **'Cómo funciona'**
  String get comoFunciona;

  /// No description provided for @vacioRepertorioTitulo.
  ///
  /// In es, this message translates to:
  /// **'Tu repertorio está vacío'**
  String get vacioRepertorioTitulo;

  /// No description provided for @vacioRepertorioAyuda.
  ///
  /// In es, this message translates to:
  /// **'Subí tus PDF de letra y acordes, o importá canciones de un archivo de texto desde el menú de arriba.'**
  String get vacioRepertorioAyuda;

  /// No description provided for @subirUnPdf.
  ///
  /// In es, this message translates to:
  /// **'Subir un PDF'**
  String get subirUnPdf;

  /// No description provided for @vacioSetlistTitulo.
  ///
  /// In es, this message translates to:
  /// **'Todavía no hay temas en la lista'**
  String get vacioSetlistTitulo;

  /// No description provided for @vacioSetlistAyuda.
  ///
  /// In es, this message translates to:
  /// **'Tocá + para sumar canciones de tu repertorio o de las bibliotecas de la sala.'**
  String get vacioSetlistAyuda;

  /// No description provided for @vacioSalasTitulo.
  ///
  /// In es, this message translates to:
  /// **'Todavía no entraste a ninguna sala'**
  String get vacioSalasTitulo;

  /// No description provided for @vacioSalasAyuda.
  ///
  /// In es, this message translates to:
  /// **'Cuando entres a una sala va a aparecer acá para volver rápido.'**
  String get vacioSalasAyuda;

  /// No description provided for @instalarApp.
  ///
  /// In es, this message translates to:
  /// **'Instalar en el celular'**
  String get instalarApp;

  /// No description provided for @instalarAppTitulo.
  ///
  /// In es, this message translates to:
  /// **'Instalar la app'**
  String get instalarAppTitulo;

  /// No description provided for @instalarIphone.
  ///
  /// In es, this message translates to:
  /// **'iPhone: abrí esta página en Safari, tocá Compartir y elegí \"Agregar a pantalla de inicio\".'**
  String get instalarIphone;

  /// No description provided for @instalarAndroid.
  ///
  /// In es, this message translates to:
  /// **'Android: en Chrome tocá el menú ⋮ y elegí \"Instalar app\" o \"Agregar a pantalla de inicio\".'**
  String get instalarAndroid;

  /// No description provided for @autoDesplazamiento.
  ///
  /// In es, this message translates to:
  /// **'Desplazamiento automático'**
  String get autoDesplazamiento;

  /// No description provided for @velocidadLenta.
  ///
  /// In es, this message translates to:
  /// **'Lento'**
  String get velocidadLenta;

  /// No description provided for @velocidadNormal.
  ///
  /// In es, this message translates to:
  /// **'Normal'**
  String get velocidadNormal;

  /// No description provided for @velocidadRapida.
  ///
  /// In es, this message translates to:
  /// **'Rápido'**
  String get velocidadRapida;

  /// No description provided for @comprimiendoAudio.
  ///
  /// In es, this message translates to:
  /// **'Comprimiendo audio{contador}'**
  String comprimiendoAudio(Object contador);

  /// No description provided for @comprimiendoAudio2.
  ///
  /// In es, this message translates to:
  /// **'Comprimiendo audio {porcentaje}%{contador}'**
  String comprimiendoAudio2(Object porcentaje, Object contador);

  /// No description provided for @seComprimieronAudios.
  ///
  /// In es, this message translates to:
  /// **'Se comprimieron para ahorrar espacio (AAC, hasta 128 kbps):\n{lista}'**
  String seComprimieronAudios(Object lista);

  /// No description provided for @audioNoSoportado.
  ///
  /// In es, this message translates to:
  /// **'No se pudo leer este audio. Probá con un MP3 o un WAV de 16 bits.'**
  String get audioNoSoportado;

  /// No description provided for @audioMuyLargo.
  ///
  /// In es, this message translates to:
  /// **'Este audio dura demasiado para entrar en {limite}. Probá con uno más corto o dividilo en partes.'**
  String audioMuyLargo(Object limite);

  /// No description provided for @archivoCompartidoIlegible.
  ///
  /// In es, this message translates to:
  /// **'No se pudo leer \"{nombre}\" o pesa más de 12 MB.'**
  String archivoCompartidoIlegible(Object nombre);

  /// No description provided for @soloAppPaga.
  ///
  /// In es, this message translates to:
  /// **'Solo app paga'**
  String get soloAppPaga;

  /// No description provided for @planPro.
  ///
  /// In es, this message translates to:
  /// **'Plan Pro'**
  String get planPro;

  /// No description provided for @planProSubtitulo.
  ///
  /// In es, this message translates to:
  /// **'Más herramientas para tu banda'**
  String get planProSubtitulo;

  /// No description provided for @planProRepertorio.
  ///
  /// In es, this message translates to:
  /// **'Mi repertorio sin límite: la versión gratis permite hasta 4 PDFs.'**
  String get planProRepertorio;

  /// No description provided for @planProSecuencias.
  ///
  /// In es, this message translates to:
  /// **'Mis secuencias sin límite: la versión gratis permite hasta 3 pistas de audio.'**
  String get planProSecuencias;

  /// No description provided for @planProTono.
  ///
  /// In es, this message translates to:
  /// **'Subir y bajar el tono de cifrados y secuencias; lo ven y lo escuchan todos en la sala.'**
  String get planProTono;

  /// No description provided for @planProPrecio.
  ///
  /// In es, this message translates to:
  /// **'Precio: próximamente'**
  String get planProPrecio;

  /// No description provided for @planProTuPlanPro.
  ///
  /// In es, this message translates to:
  /// **'Tu plan: Pro'**
  String get planProTuPlanPro;

  /// No description provided for @planProTuPlanGratis.
  ///
  /// In es, this message translates to:
  /// **'Tu plan: gratis'**
  String get planProTuPlanGratis;

  /// No description provided for @planProSiempreGratis.
  ///
  /// In es, this message translates to:
  /// **'Siempre gratis: crear y unirte a salas, enviar y recibir pedidos, el setlist y tus frases.'**
  String get planProSiempreGratis;

  /// No description provided for @accesosInicioTitulo.
  ///
  /// In es, this message translates to:
  /// **'Pantalla de inicio'**
  String get accesosInicioTitulo;

  /// No description provided for @accesosInicioSoloPro.
  ///
  /// In es, this message translates to:
  /// **'Disponible con la versión Pro.'**
  String get accesosInicioSoloPro;

  /// No description provided for @proGratisTitulo.
  ///
  /// In es, this message translates to:
  /// **'Pro gratis'**
  String get proGratisTitulo;

  /// No description provided for @proGratisAyuda.
  ///
  /// In es, this message translates to:
  /// **'Las personas con estos mails tienen Pro sin pagar. Tienen que entrar a la app con ese mismo mail (verificado).'**
  String get proGratisAyuda;

  /// No description provided for @proGratisMail.
  ///
  /// In es, this message translates to:
  /// **'Mail'**
  String get proGratisMail;

  /// No description provided for @proGratisNota.
  ///
  /// In es, this message translates to:
  /// **'Nota (opcional)'**
  String get proGratisNota;

  /// No description provided for @proGratisMailInvalido.
  ///
  /// In es, this message translates to:
  /// **'Ese mail no parece válido.'**
  String get proGratisMailInvalido;

  /// No description provided for @proGratisAgregado.
  ///
  /// In es, this message translates to:
  /// **'Agregado.'**
  String get proGratisAgregado;

  /// No description provided for @proGratisQuitado.
  ///
  /// In es, this message translates to:
  /// **'Quitado.'**
  String get proGratisQuitado;

  /// No description provided for @proGratisQuitarTitulo.
  ///
  /// In es, this message translates to:
  /// **'¿Quitar el Pro gratis a este mail?'**
  String get proGratisQuitarTitulo;

  /// No description provided for @proGratisVacio.
  ///
  /// In es, this message translates to:
  /// **'Todavía no agregaste a nadie.'**
  String get proGratisVacio;

  /// No description provided for @planProEspacio.
  ///
  /// In es, this message translates to:
  /// **'Más espacio para tus archivos: 2 GB por cuenta.'**
  String get planProEspacio;

  /// No description provided for @limiteGratisPdfs.
  ///
  /// In es, this message translates to:
  /// **'Con la versión gratis podés guardar hasta {n} PDFs. Con Pro, sin ese límite.'**
  String limiteGratisPdfs(int n);

  /// No description provided for @limiteGratisSecuencias.
  ///
  /// In es, this message translates to:
  /// **'Con la versión gratis podés guardar hasta {n} secuencias. Con Pro, sin ese límite.'**
  String limiteGratisSecuencias(int n);

  /// No description provided for @limiteGratisSubidos.
  ///
  /// In es, this message translates to:
  /// **'Por el límite de la versión gratis, solo se suben los primeros {n}.'**
  String limiteGratisSubidos(int n);

  /// No description provided for @fueraDelCupoGratis.
  ///
  /// In es, this message translates to:
  /// **'Fuera del cupo de la versión gratis. Queda guardado y vuelve con Pro.'**
  String get fueraDelCupoGratis;

  /// No description provided for @tonoSoloPro.
  ///
  /// In es, this message translates to:
  /// **'El tono es una función Pro.'**
  String get tonoSoloPro;

  /// No description provided for @misSalasLimiteGratis.
  ///
  /// In es, this message translates to:
  /// **'La versión gratis guarda tus últimas {n} salas. Con Pro, todas.'**
  String misSalasLimiteGratis(int n);

  /// No description provided for @planProSalas.
  ///
  /// In es, this message translates to:
  /// **'Mis salas sin límite: la versión gratis guarda las últimas 2.'**
  String get planProSalas;

  /// No description provided for @salaYaNoExiste.
  ///
  /// In es, this message translates to:
  /// **'Esa sala ya no existe: se borró por estar mucho tiempo sin actividad.'**
  String get salaYaNoExiste;

  /// No description provided for @escanearQr.
  ///
  /// In es, this message translates to:
  /// **'Escanear QR'**
  String get escanearQr;

  /// No description provided for @escanearQrAyuda.
  ///
  /// In es, this message translates to:
  /// **'Apuntá la cámara al QR de la sala.'**
  String get escanearQrAyuda;

  /// No description provided for @qrNoEsDeSala.
  ///
  /// In es, this message translates to:
  /// **'Ese QR no es de una sala de Sound Check Pro.'**
  String get qrNoEsDeSala;

  /// No description provided for @camaraNoDisponible.
  ///
  /// In es, this message translates to:
  /// **'No se pudo usar la cámara. Revisá el permiso o escribí el código.'**
  String get camaraNoDisponible;

  /// No description provided for @notaDeSonido.
  ///
  /// In es, this message translates to:
  /// **'Nota de sonido'**
  String get notaDeSonido;

  /// No description provided for @notaDeSonidoHint.
  ///
  /// In es, this message translates to:
  /// **'Ej: subir la guitarra en el solo'**
  String get notaDeSonidoHint;

  /// No description provided for @temaActualTitulo.
  ///
  /// In es, this message translates to:
  /// **'Tema actual'**
  String get temaActualTitulo;

  /// No description provided for @temaSiguiente.
  ///
  /// In es, this message translates to:
  /// **'Siguiente: {titulo}'**
  String temaSiguiente(String titulo);

  /// No description provided for @eliminarTodoRepertorio.
  ///
  /// In es, this message translates to:
  /// **'Eliminar todo el repertorio'**
  String get eliminarTodoRepertorio;

  /// No description provided for @eliminarTodoPregunta.
  ///
  /// In es, this message translates to:
  /// **'¿Eliminar todas las canciones de tu repertorio?'**
  String get eliminarTodoPregunta;

  /// No description provided for @eliminarTodoAviso.
  ///
  /// In es, this message translates to:
  /// **'Se borran también los archivos PDF. No se puede deshacer.'**
  String get eliminarTodoAviso;

  /// No description provided for @eliminarTodoHecho.
  ///
  /// In es, this message translates to:
  /// **'Se eliminaron {n} canciones'**
  String eliminarTodoHecho(int n);

  /// No description provided for @eliminarTodoNada.
  ///
  /// In es, this message translates to:
  /// **'No había canciones para eliminar'**
  String get eliminarTodoNada;

  /// No description provided for @eliminarTodasSecuencias.
  ///
  /// In es, this message translates to:
  /// **'Eliminar todas mis secuencias'**
  String get eliminarTodasSecuencias;

  /// No description provided for @eliminarTodasSecuenciasPregunta.
  ///
  /// In es, this message translates to:
  /// **'¿Eliminar todas tus secuencias?'**
  String get eliminarTodasSecuenciasPregunta;

  /// No description provided for @eliminarTodasSecuenciasAviso.
  ///
  /// In es, this message translates to:
  /// **'Se borran también los archivos de audio. No se puede deshacer.'**
  String get eliminarTodasSecuenciasAviso;

  /// No description provided for @eliminarTodasSecuenciasHecho.
  ///
  /// In es, this message translates to:
  /// **'Se eliminaron {n} secuencias'**
  String eliminarTodasSecuenciasHecho(int n);

  /// No description provided for @eliminarTodasSecuenciasNada.
  ///
  /// In es, this message translates to:
  /// **'No había secuencias para eliminar'**
  String get eliminarTodasSecuenciasNada;

  /// No description provided for @seGuardaEnTuBiblioteca.
  ///
  /// In es, this message translates to:
  /// **'Se guarda en tu biblioteca y se usa cuando la reproducís acá.'**
  String get seGuardaEnTuBiblioteca;

  /// No description provided for @fraseSubimeRetorno.
  ///
  /// In es, this message translates to:
  /// **'Subime el retorno'**
  String get fraseSubimeRetorno;

  /// No description provided for @fraseBajameRetorno.
  ///
  /// In es, this message translates to:
  /// **'Bajame el retorno'**
  String get fraseBajameRetorno;

  /// No description provided for @fraseNoMeEscucho.
  ///
  /// In es, this message translates to:
  /// **'No me escucho'**
  String get fraseNoMeEscucho;

  /// No description provided for @fraseHayAcople.
  ///
  /// In es, this message translates to:
  /// **'Hay acople'**
  String get fraseHayAcople;

  /// No description provided for @fraseHayZumbido.
  ///
  /// In es, this message translates to:
  /// **'Hay un zumbido'**
  String get fraseHayZumbido;

  /// No description provided for @fraseMasVoz.
  ///
  /// In es, this message translates to:
  /// **'Más voz'**
  String get fraseMasVoz;

  /// No description provided for @fraseMenosVoz.
  ///
  /// In es, this message translates to:
  /// **'Menos voz'**
  String get fraseMenosVoz;

  /// No description provided for @fraseMasReverb.
  ///
  /// In es, this message translates to:
  /// **'Más reverb'**
  String get fraseMasReverb;

  /// No description provided for @fraseMenosReverb.
  ///
  /// In es, this message translates to:
  /// **'Menos reverb'**
  String get fraseMenosReverb;

  /// No description provided for @fraseMicSinSonido.
  ///
  /// In es, this message translates to:
  /// **'Micrófono sin sonido'**
  String get fraseMicSinSonido;

  /// No description provided for @fuenteVolumen.
  ///
  /// In es, this message translates to:
  /// **'volumen'**
  String get fuenteVolumen;

  /// No description provided for @fuenteRetorno.
  ///
  /// In es, this message translates to:
  /// **'retorno'**
  String get fuenteRetorno;

  /// No description provided for @fuenteVoz.
  ///
  /// In es, this message translates to:
  /// **'voz'**
  String get fuenteVoz;

  /// No description provided for @fuenteGuitarra.
  ///
  /// In es, this message translates to:
  /// **'guitarra'**
  String get fuenteGuitarra;

  /// No description provided for @fuenteTeclado.
  ///
  /// In es, this message translates to:
  /// **'teclado'**
  String get fuenteTeclado;

  /// No description provided for @fuenteBajo.
  ///
  /// In es, this message translates to:
  /// **'bajo'**
  String get fuenteBajo;

  /// No description provided for @fuenteBateria.
  ///
  /// In es, this message translates to:
  /// **'batería'**
  String get fuenteBateria;

  /// No description provided for @fuentePista.
  ///
  /// In es, this message translates to:
  /// **'pista'**
  String get fuentePista;

  /// No description provided for @fuenteClick.
  ///
  /// In es, this message translates to:
  /// **'click'**
  String get fuenteClick;

  /// No description provided for @fuenteReverb.
  ///
  /// In es, this message translates to:
  /// **'reverb'**
  String get fuenteReverb;

  /// No description provided for @modoMas.
  ///
  /// In es, this message translates to:
  /// **'Más'**
  String get modoMas;

  /// No description provided for @modoMenos.
  ///
  /// In es, this message translates to:
  /// **'Menos'**
  String get modoMenos;

  /// No description provided for @pedirMas.
  ///
  /// In es, this message translates to:
  /// **'Más {fuente}'**
  String pedirMas(String fuente);

  /// No description provided for @pedirMenos.
  ///
  /// In es, this message translates to:
  /// **'Menos {fuente}'**
  String pedirMenos(String fuente);

  /// No description provided for @planProLanzamiento.
  ///
  /// In es, this message translates to:
  /// **'Gratis durante el lanzamiento: todo está abierto para todos, sin los límites de abajo. Más adelante, esos límites se aplicarán a la versión gratis.'**
  String get planProLanzamiento;

  /// No description provided for @politicaDePrivacidad.
  ///
  /// In es, this message translates to:
  /// **'Política de privacidad'**
  String get politicaDePrivacidad;

  /// No description provided for @noSePudoAbrirElEnlace.
  ///
  /// In es, this message translates to:
  /// **'No se pudo abrir el enlace'**
  String get noSePudoAbrirElEnlace;

  /// No description provided for @cronograma.
  ///
  /// In es, this message translates to:
  /// **'Cronograma'**
  String get cronograma;

  /// No description provided for @cronoCrearGrupo.
  ///
  /// In es, this message translates to:
  /// **'Crear grupo'**
  String get cronoCrearGrupo;

  /// No description provided for @cronoNombreGrupo.
  ///
  /// In es, this message translates to:
  /// **'Nombre del grupo'**
  String get cronoNombreGrupo;

  /// No description provided for @cronoPlantilla.
  ///
  /// In es, this message translates to:
  /// **'Empezar desde una plantilla'**
  String get cronoPlantilla;

  /// No description provided for @cronoPlantillaAyuda.
  ///
  /// In es, this message translates to:
  /// **'La plantilla solo define las columnas de arranque: después las podés cambiar todas.'**
  String get cronoPlantillaAyuda;

  /// No description provided for @cronoPlantillaBanda.
  ///
  /// In es, this message translates to:
  /// **'Banda con consola'**
  String get cronoPlantillaBanda;

  /// No description provided for @cronoPlantillaIglesia.
  ///
  /// In es, this message translates to:
  /// **'Iglesia'**
  String get cronoPlantillaIglesia;

  /// No description provided for @cronoPlantillaEquipo.
  ///
  /// In es, this message translates to:
  /// **'Equipo simple'**
  String get cronoPlantillaEquipo;

  /// No description provided for @cronoPlantillaBlanco.
  ///
  /// In es, this message translates to:
  /// **'En blanco'**
  String get cronoPlantillaBlanco;

  /// No description provided for @acercaDe.
  ///
  /// In es, this message translates to:
  /// **'Acerca de'**
  String get acercaDe;

  /// No description provided for @acercaNovedades.
  ///
  /// In es, this message translates to:
  /// **'Novedades'**
  String get acercaNovedades;

  /// No description provided for @acercaNovedadesSub.
  ///
  /// In es, this message translates to:
  /// **'Qué cambió en esta versión'**
  String get acercaNovedadesSub;

  /// No description provided for @acercaReportar.
  ///
  /// In es, this message translates to:
  /// **'Reportar un problema'**
  String get acercaReportar;

  /// No description provided for @acercaReportarSub.
  ///
  /// In es, this message translates to:
  /// **'Abre tu correo con la versión y el dispositivo'**
  String get acercaReportarSub;

  /// No description provided for @acercaSoporte.
  ///
  /// In es, this message translates to:
  /// **'Contacto de soporte'**
  String get acercaSoporte;

  /// No description provided for @acercaSoporteSub.
  ///
  /// In es, this message translates to:
  /// **'Escribinos con tus dudas'**
  String get acercaSoporteSub;

  /// No description provided for @acercaReporteAsunto.
  ///
  /// In es, this message translates to:
  /// **'Problema en Sound Check Pro'**
  String get acercaReporteAsunto;

  /// No description provided for @acercaReporteIntro.
  ///
  /// In es, this message translates to:
  /// **'Contanos qué pasó:'**
  String get acercaReporteIntro;

  /// No description provided for @acercaReporteTecnico.
  ///
  /// In es, this message translates to:
  /// **'Datos técnicos (no los borres):'**
  String get acercaReporteTecnico;

  /// No description provided for @acercaNovedadesTexto.
  ///
  /// In es, this message translates to:
  /// **'• Cronograma: invitá integrantes con un enlace o un QR y aprobalos, sin escribir correos.\n• Salas automáticas para cada fecha: activalas en los ajustes del cronograma.\n• «Mis próximas fechas» en Mis salas.\n• Mejoras de seguridad.'**
  String get acercaNovedadesTexto;

  /// No description provided for @ejemploTitulo.
  ///
  /// In es, this message translates to:
  /// **'Sala de ejemplo'**
  String get ejemploTitulo;

  /// No description provided for @ejemploTarjetaSub.
  ///
  /// In es, this message translates to:
  /// **'Practicá sin sala: nada se envía'**
  String get ejemploTarjetaSub;

  /// No description provided for @ejemploAviso.
  ///
  /// In es, this message translates to:
  /// **'Es una práctica: nada se envía a nadie. Tocá los botones como lo haría un músico.'**
  String get ejemploAviso;

  /// No description provided for @ejemploPaso1.
  ///
  /// In es, this message translates to:
  /// **'Paso 1 de 3: tocá Más o Menos'**
  String get ejemploPaso1;

  /// No description provided for @ejemploPaso2.
  ///
  /// In es, this message translates to:
  /// **'Paso 2 de 3: elegí qué querés cambiar'**
  String get ejemploPaso2;

  /// No description provided for @ejemploPaso3.
  ///
  /// In es, this message translates to:
  /// **'Paso 3 de 3: mirá cómo te responde el sonidista'**
  String get ejemploPaso3;

  /// No description provided for @ejemploRespuesta.
  ///
  /// In es, this message translates to:
  /// **'Consola: Listo, lo hago (simulado)'**
  String get ejemploRespuesta;

  /// No description provided for @ejemploFin.
  ///
  /// In es, this message translates to:
  /// **'¡Eso es todo! Así de simple se pide en una sala real.'**
  String get ejemploFin;

  /// No description provided for @ejemploBotonReal.
  ///
  /// In es, this message translates to:
  /// **'Unirme a una sala real'**
  String get ejemploBotonReal;

  /// No description provided for @ejemploRepetir.
  ///
  /// In es, this message translates to:
  /// **'Probar de nuevo'**
  String get ejemploRepetir;

  /// No description provided for @estadTitulo.
  ///
  /// In es, this message translates to:
  /// **'Ayudar a mejorar la app'**
  String get estadTitulo;

  /// No description provided for @estadSub.
  ///
  /// In es, this message translates to:
  /// **'Enviar estadísticas anónimas de uso. Sin nombres, correos ni contenido.'**
  String get estadSub;

  /// No description provided for @estadQueSeEnvia.
  ///
  /// In es, this message translates to:
  /// **'Qué se envía'**
  String get estadQueSeEnvia;

  /// No description provided for @estadDetalle.
  ///
  /// In es, this message translates to:
  /// **'Solo se cuenta que se usó una función: crear una sala, unirse a una sala, enviar un pedido, abrir el cronograma o practicar con la sala de ejemplo. Además, Google Analytics registra datos técnicos generales, como el modelo del celular, el idioma y el país aproximado. No se envían nombres, correos, códigos de sala ni lo que escribís, y no se usa el identificador de publicidad. Podés apagarlo cuando quieras.'**
  String get estadDetalle;

  /// No description provided for @estadPreguntaTitulo.
  ///
  /// In es, this message translates to:
  /// **'¿Nos ayudás a mejorar?'**
  String get estadPreguntaTitulo;

  /// No description provided for @estadPreguntaTexto.
  ///
  /// In es, this message translates to:
  /// **'Podemos medir, de forma anónima, qué pantallas se usan para saber qué arreglar primero. No se envían nombres, correos ni lo que escribís. Lo cambiás cuando quieras en Configuración.'**
  String get estadPreguntaTexto;

  /// No description provided for @estadNo.
  ///
  /// In es, this message translates to:
  /// **'No, gracias'**
  String get estadNo;

  /// No description provided for @estadSi.
  ///
  /// In es, this message translates to:
  /// **'Sí, ayudar'**
  String get estadSi;

  /// No description provided for @consolaMensaje.
  ///
  /// In es, this message translates to:
  /// **'Consola · mensaje'**
  String get consolaMensaje;

  /// No description provided for @sinConexionAvisoConsola.
  ///
  /// In es, this message translates to:
  /// **'Sin conexión: puede que no te estén llegando los pedidos. Revisá tu internet.'**
  String get sinConexionAvisoConsola;

  /// No description provided for @escenarioPestana.
  ///
  /// In es, this message translates to:
  /// **'Escenario'**
  String get escenarioPestana;

  /// No description provided for @escenarioNombreDefecto.
  ///
  /// In es, this message translates to:
  /// **'Escenario de la sala'**
  String get escenarioNombreDefecto;

  /// No description provided for @escenarioNombre.
  ///
  /// In es, this message translates to:
  /// **'Nombre del escenario'**
  String get escenarioNombre;

  /// No description provided for @escenarioVacio.
  ///
  /// In es, this message translates to:
  /// **'Todavía no hay escenario en esta sala. Creá el plano para que el sonidista vea cómo está armada la banda.'**
  String get escenarioVacio;

  /// No description provided for @escenarioNecesitaCuenta.
  ///
  /// In es, this message translates to:
  /// **'Todavía no hay escenario en esta sala. Para crearlo necesitás una cuenta registrada.'**
  String get escenarioNecesitaCuenta;

  /// No description provided for @escenarioCrear.
  ///
  /// In es, this message translates to:
  /// **'Crear escenario'**
  String get escenarioCrear;

  /// No description provided for @escenarioErrorCarga.
  ///
  /// In es, this message translates to:
  /// **'No se pudo cargar el escenario.'**
  String get escenarioErrorCarga;

  /// No description provided for @escenarioGuardado.
  ///
  /// In es, this message translates to:
  /// **'Guardado'**
  String get escenarioGuardado;

  /// No description provided for @escenarioPendiente.
  ///
  /// In es, this message translates to:
  /// **'Cambios sin guardar'**
  String get escenarioPendiente;

  /// No description provided for @escenarioGuardando.
  ///
  /// In es, this message translates to:
  /// **'Guardando…'**
  String get escenarioGuardando;

  /// No description provided for @escenarioSinConexion.
  ///
  /// In es, this message translates to:
  /// **'Sin conexión: se guarda al volver'**
  String get escenarioSinConexion;

  /// No description provided for @escenarioErrorGuardar.
  ///
  /// In es, this message translates to:
  /// **'No se pudo guardar.'**
  String get escenarioErrorGuardar;

  /// No description provided for @escenarioConflicto.
  ///
  /// In es, this message translates to:
  /// **'El escenario cambió en otro dispositivo.'**
  String get escenarioConflicto;

  /// No description provided for @escenarioRecargar.
  ///
  /// In es, this message translates to:
  /// **'Recargar'**
  String get escenarioRecargar;

  /// No description provided for @escenarioSoloDueno.
  ///
  /// In es, this message translates to:
  /// **'Solo quien creó el escenario puede editarlo.'**
  String get escenarioSoloDueno;

  /// No description provided for @escenarioPlanoVacio.
  ///
  /// In es, this message translates to:
  /// **'Tocá un elemento de abajo para agregarlo.'**
  String get escenarioPlanoVacio;

  /// No description provided for @escenarioTocaUnElemento.
  ///
  /// In es, this message translates to:
  /// **'Tocá un elemento del plano para ver sus datos.'**
  String get escenarioTocaUnElemento;

  /// No description provided for @escenarioFondo.
  ///
  /// In es, this message translates to:
  /// **'FONDO DEL ESCENARIO'**
  String get escenarioFondo;

  /// No description provided for @escenarioMaximo.
  ///
  /// In es, this message translates to:
  /// **'Llegaste al máximo de {n} elementos.'**
  String escenarioMaximo(int n);

  /// No description provided for @escenarioCanalN.
  ///
  /// In es, this message translates to:
  /// **'Canal {n}'**
  String escenarioCanalN(int n);

  /// No description provided for @escenarioCanalCorto.
  ///
  /// In es, this message translates to:
  /// **'Ca {n}'**
  String escenarioCanalCorto(int n);

  /// No description provided for @escenarioEliminar.
  ///
  /// In es, this message translates to:
  /// **'Eliminar escenario'**
  String get escenarioEliminar;

  /// No description provided for @escenarioEliminarConfirma.
  ///
  /// In es, this message translates to:
  /// **'¿Eliminar el escenario de esta sala? No se puede deshacer.'**
  String get escenarioEliminarConfirma;

  /// No description provided for @escenarioElementoNombre.
  ///
  /// In es, this message translates to:
  /// **'Nombre'**
  String get escenarioElementoNombre;

  /// No description provided for @escenarioElementoIntegrante.
  ///
  /// In es, this message translates to:
  /// **'Integrante'**
  String get escenarioElementoIntegrante;

  /// No description provided for @escenarioElementoCanal.
  ///
  /// In es, this message translates to:
  /// **'Canal'**
  String get escenarioElementoCanal;

  /// No description provided for @escenarioElementoConexion.
  ///
  /// In es, this message translates to:
  /// **'Micrófono o conexión'**
  String get escenarioElementoConexion;

  /// No description provided for @escenarioElementoNotas.
  ///
  /// In es, this message translates to:
  /// **'Notas'**
  String get escenarioElementoNotas;

  /// No description provided for @escenarioElementoEliminar.
  ///
  /// In es, this message translates to:
  /// **'Eliminar elemento'**
  String get escenarioElementoEliminar;

  /// No description provided for @escenarioTipoVoz.
  ///
  /// In es, this message translates to:
  /// **'Voz'**
  String get escenarioTipoVoz;

  /// No description provided for @escenarioTipoCoro.
  ///
  /// In es, this message translates to:
  /// **'Corista'**
  String get escenarioTipoCoro;

  /// No description provided for @escenarioTipoGuitarra.
  ///
  /// In es, this message translates to:
  /// **'Guitarra'**
  String get escenarioTipoGuitarra;

  /// No description provided for @escenarioTipoBajo.
  ///
  /// In es, this message translates to:
  /// **'Bajo'**
  String get escenarioTipoBajo;

  /// No description provided for @escenarioTipoTeclado.
  ///
  /// In es, this message translates to:
  /// **'Teclado'**
  String get escenarioTipoTeclado;

  /// No description provided for @escenarioTipoBateria.
  ///
  /// In es, this message translates to:
  /// **'Batería'**
  String get escenarioTipoBateria;

  /// No description provided for @escenarioTipoPercusion.
  ///
  /// In es, this message translates to:
  /// **'Percusión'**
  String get escenarioTipoPercusion;

  /// No description provided for @escenarioTipoMonitor.
  ///
  /// In es, this message translates to:
  /// **'Monitor de piso'**
  String get escenarioTipoMonitor;

  /// No description provided for @escenarioTipoOtro.
  ///
  /// In es, this message translates to:
  /// **'Otro'**
  String get escenarioTipoOtro;

  /// No description provided for @escenarioNElementos.
  ///
  /// In es, this message translates to:
  /// **'{n, plural, =1{1 elemento} other{{n} elementos}}'**
  String escenarioNElementos(int n);

  /// No description provided for @escenarioNSinCanal.
  ///
  /// In es, this message translates to:
  /// **'{n} sin canal'**
  String escenarioNSinCanal(int n);

  /// No description provided for @escenarioSinCanal.
  ///
  /// In es, this message translates to:
  /// **'Sin canal'**
  String get escenarioSinCanal;

  /// No description provided for @escenarioTodosConCanal.
  ///
  /// In es, this message translates to:
  /// **'Todos con canal'**
  String get escenarioTodosConCanal;

  /// No description provided for @escenarioVerLista.
  ///
  /// In es, this message translates to:
  /// **'Ver como lista'**
  String get escenarioVerLista;

  /// No description provided for @escenarioVerPlano.
  ///
  /// In es, this message translates to:
  /// **'Ver plano'**
  String get escenarioVerPlano;

  /// No description provided for @escenarioActualizado.
  ///
  /// In es, this message translates to:
  /// **'Actualizado: {fecha}'**
  String escenarioActualizado(String fecha);

  /// No description provided for @escenarioSinElementos.
  ///
  /// In es, this message translates to:
  /// **'El escenario todavía no tiene elementos.'**
  String get escenarioSinElementos;

  /// No description provided for @escenarioVistaPlano.
  ///
  /// In es, this message translates to:
  /// **'Plano'**
  String get escenarioVistaPlano;

  /// No description provided for @escenarioVistaEntradas.
  ///
  /// In es, this message translates to:
  /// **'Input List'**
  String get escenarioVistaEntradas;

  /// No description provided for @inputVacia.
  ///
  /// In es, this message translates to:
  /// **'Todavía no hay canales. Generá la lista a partir del escenario o agregá canales a mano.'**
  String get inputVacia;

  /// No description provided for @inputVaciaConsulta.
  ///
  /// In es, this message translates to:
  /// **'Quien creó el escenario todavía no armó la Input List.'**
  String get inputVaciaConsulta;

  /// No description provided for @inputGenerar.
  ///
  /// In es, this message translates to:
  /// **'Generar desde el escenario'**
  String get inputGenerar;

  /// No description provided for @inputAgregar.
  ///
  /// In es, this message translates to:
  /// **'Agregar canal'**
  String get inputAgregar;

  /// No description provided for @inputGeneradas.
  ///
  /// In es, this message translates to:
  /// **'{n, plural, =0{No hay elementos nuevos para sumar.} =1{Se agregó 1 canal.} other{Se agregaron {n} canales.}}'**
  String inputGeneradas(int n);

  /// No description provided for @inputNCanales.
  ///
  /// In es, this message translates to:
  /// **'{n, plural, =1{1 canal} other{{n} canales}}'**
  String inputNCanales(int n);

  /// No description provided for @inputNRepetidos.
  ///
  /// In es, this message translates to:
  /// **'{n} con número repetido'**
  String inputNRepetidos(int n);

  /// No description provided for @inputNIncompletos.
  ///
  /// In es, this message translates to:
  /// **'{n} incompletos'**
  String inputNIncompletos(int n);

  /// No description provided for @inputNSinElemento.
  ///
  /// In es, this message translates to:
  /// **'{n} sin elemento en el plano'**
  String inputNSinElemento(int n);

  /// No description provided for @inputTodoBien.
  ///
  /// In es, this message translates to:
  /// **'Todo completo'**
  String get inputTodoBien;

  /// No description provided for @inputCampoFuente.
  ///
  /// In es, this message translates to:
  /// **'Fuente'**
  String get inputCampoFuente;

  /// No description provided for @inputCampoMicrofono.
  ///
  /// In es, this message translates to:
  /// **'Micrófono'**
  String get inputCampoMicrofono;

  /// No description provided for @inputCampoDI.
  ///
  /// In es, this message translates to:
  /// **'Caja directa (DI)'**
  String get inputCampoDI;

  /// No description provided for @inputCampoSoporte.
  ///
  /// In es, this message translates to:
  /// **'Soporte'**
  String get inputCampoSoporte;

  /// No description provided for @inputNotaSonido.
  ///
  /// In es, this message translates to:
  /// **'Nota del sonido'**
  String get inputNotaSonido;

  /// No description provided for @inputNotaSonidoAyuda.
  ///
  /// In es, this message translates to:
  /// **'Cualquiera de la sala puede dejar una nota para el dueño del escenario.'**
  String get inputNotaSonidoAyuda;

  /// No description provided for @inputSoporteNinguno.
  ///
  /// In es, this message translates to:
  /// **'Ninguno'**
  String get inputSoporteNinguno;

  /// No description provided for @inputSoportePieAlto.
  ///
  /// In es, this message translates to:
  /// **'Pie alto'**
  String get inputSoportePieAlto;

  /// No description provided for @inputSoportePieBajo.
  ///
  /// In es, this message translates to:
  /// **'Pie bajo'**
  String get inputSoportePieBajo;

  /// No description provided for @inputSoporteBoom.
  ///
  /// In es, this message translates to:
  /// **'Jirafa (boom)'**
  String get inputSoporteBoom;

  /// No description provided for @inputSoporteClip.
  ///
  /// In es, this message translates to:
  /// **'Pinza (clip)'**
  String get inputSoporteClip;

  /// No description provided for @inputSubir.
  ///
  /// In es, this message translates to:
  /// **'Subir'**
  String get inputSubir;

  /// No description provided for @inputBajar.
  ///
  /// In es, this message translates to:
  /// **'Bajar'**
  String get inputBajar;

  /// No description provided for @inputEliminar.
  ///
  /// In es, this message translates to:
  /// **'Eliminar canal'**
  String get inputEliminar;

  /// No description provided for @inputMaximo.
  ///
  /// In es, this message translates to:
  /// **'Llegaste al máximo de {n} canales.'**
  String inputMaximo(int n);

  /// No description provided for @inputRepetido.
  ///
  /// In es, this message translates to:
  /// **'Número repetido'**
  String get inputRepetido;

  /// No description provided for @inputIncompleto.
  ///
  /// In es, this message translates to:
  /// **'Falta micrófono o DI'**
  String get inputIncompleto;

  /// No description provided for @inputSinElemento.
  ///
  /// In es, this message translates to:
  /// **'Sin elemento en el plano'**
  String get inputSinElemento;

  /// No description provided for @inputNuevoCanal.
  ///
  /// In es, this message translates to:
  /// **'Canal nuevo'**
  String get inputNuevoCanal;

  /// No description provided for @inputFuenteBombo.
  ///
  /// In es, this message translates to:
  /// **'Bombo'**
  String get inputFuenteBombo;

  /// No description provided for @inputFuenteCaja.
  ///
  /// In es, this message translates to:
  /// **'Caja'**
  String get inputFuenteCaja;

  /// No description provided for @inputFuenteTom.
  ///
  /// In es, this message translates to:
  /// **'Tom {n}'**
  String inputFuenteTom(int n);

  /// No description provided for @inputFuenteOverheadL.
  ///
  /// In es, this message translates to:
  /// **'Overhead L'**
  String get inputFuenteOverheadL;

  /// No description provided for @inputFuenteOverheadR.
  ///
  /// In es, this message translates to:
  /// **'Overhead R'**
  String get inputFuenteOverheadR;

  /// No description provided for @inputFuenteIzq.
  ///
  /// In es, this message translates to:
  /// **'{nombre} L'**
  String inputFuenteIzq(String nombre);

  /// No description provided for @inputFuenteDer.
  ///
  /// In es, this message translates to:
  /// **'{nombre} R'**
  String inputFuenteDer(String nombre);

  /// No description provided for @inputTocaUnCanal.
  ///
  /// In es, this message translates to:
  /// **'Tocá un canal para ver sus datos.'**
  String get inputTocaUnCanal;

  /// No description provided for @riderBoton.
  ///
  /// In es, this message translates to:
  /// **'Rider PDF'**
  String get riderBoton;

  /// No description provided for @riderTitulo.
  ///
  /// In es, this message translates to:
  /// **'Rider técnico'**
  String get riderTitulo;

  /// No description provided for @riderPlano.
  ///
  /// In es, this message translates to:
  /// **'Plano de escenario'**
  String get riderPlano;

  /// No description provided for @riderIntegrantes.
  ///
  /// In es, this message translates to:
  /// **'Integrantes e instrumentos'**
  String get riderIntegrantes;

  /// No description provided for @riderObservaciones.
  ///
  /// In es, this message translates to:
  /// **'Observaciones'**
  String get riderObservaciones;

  /// No description provided for @riderPublico.
  ///
  /// In es, this message translates to:
  /// **'Público'**
  String get riderPublico;

  /// No description provided for @riderSinDatos.
  ///
  /// In es, this message translates to:
  /// **'Sin datos todavía.'**
  String get riderSinDatos;

  /// No description provided for @riderColElemento.
  ///
  /// In es, this message translates to:
  /// **'Elemento'**
  String get riderColElemento;

  /// No description provided for @riderColIntegrante.
  ///
  /// In es, this message translates to:
  /// **'Integrante'**
  String get riderColIntegrante;

  /// No description provided for @riderColConexion.
  ///
  /// In es, this message translates to:
  /// **'Conexión'**
  String get riderColConexion;

  /// No description provided for @riderColNotas.
  ///
  /// In es, this message translates to:
  /// **'Notas'**
  String get riderColNotas;

  /// No description provided for @riderColCanal.
  ///
  /// In es, this message translates to:
  /// **'Canal'**
  String get riderColCanal;

  /// No description provided for @riderColFuente.
  ///
  /// In es, this message translates to:
  /// **'Fuente'**
  String get riderColFuente;

  /// No description provided for @riderColMicrofono.
  ///
  /// In es, this message translates to:
  /// **'Micrófono'**
  String get riderColMicrofono;

  /// No description provided for @riderColSoporte.
  ///
  /// In es, this message translates to:
  /// **'Soporte'**
  String get riderColSoporte;

  /// No description provided for @riderGeneradoCon.
  ///
  /// In es, this message translates to:
  /// **'Generado con Sound Check Pro · {fecha}'**
  String riderGeneradoCon(String fecha);

  /// No description provided for @riderPagina.
  ///
  /// In es, this message translates to:
  /// **'Página {n} de {total}'**
  String riderPagina(int n, int total);

  /// No description provided for @riderCompartir.
  ///
  /// In es, this message translates to:
  /// **'Compartir'**
  String get riderCompartir;

  /// No description provided for @riderGenerando.
  ///
  /// In es, this message translates to:
  /// **'Armando el PDF…'**
  String get riderGenerando;

  /// No description provided for @riderError.
  ///
  /// In es, this message translates to:
  /// **'No se pudo armar el PDF. Probá de nuevo.'**
  String get riderError;

  /// No description provided for @riderErrorCompartir.
  ///
  /// In es, this message translates to:
  /// **'No se pudo compartir el PDF.'**
  String get riderErrorCompartir;

  /// No description provided for @riderObsCampo.
  ///
  /// In es, this message translates to:
  /// **'Observaciones del Rider'**
  String get riderObsCampo;

  /// No description provided for @riderObsAyuda.
  ///
  /// In es, this message translates to:
  /// **'Salen en el PDF. No pongas teléfonos ni correos.'**
  String get riderObsAyuda;

  /// No description provided for @monitoreoBoton.
  ///
  /// In es, this message translates to:
  /// **'Monitoreo'**
  String get monitoreoBoton;

  /// No description provided for @monitoreoAviso.
  ///
  /// In es, this message translates to:
  /// **'Son preferencias y pedidos para el sonidista: la app no controla el volumen real de ninguna consola.'**
  String get monitoreoAviso;

  /// No description provided for @monitoreoMio.
  ///
  /// In es, this message translates to:
  /// **'Mi monitor'**
  String get monitoreoMio;

  /// No description provided for @monitoreoNombre.
  ///
  /// In es, this message translates to:
  /// **'Mi nombre'**
  String get monitoreoNombre;

  /// No description provided for @monitoreoCual.
  ///
  /// In es, this message translates to:
  /// **'Monitor'**
  String get monitoreoCual;

  /// No description provided for @monitoreoSinAsignar.
  ///
  /// In es, this message translates to:
  /// **'Sin asignar'**
  String get monitoreoSinAsignar;

  /// No description provided for @monitoreoMonitorN.
  ///
  /// In es, this message translates to:
  /// **'Monitor {n}'**
  String monitoreoMonitorN(int n);

  /// No description provided for @monitoreoQueQuiero.
  ///
  /// In es, this message translates to:
  /// **'Qué quiero escuchar'**
  String get monitoreoQueQuiero;

  /// No description provided for @monitoreoNivelSin.
  ///
  /// In es, this message translates to:
  /// **'Sin indicar'**
  String get monitoreoNivelSin;

  /// No description provided for @monitoreoNivelNada.
  ///
  /// In es, this message translates to:
  /// **'Nada'**
  String get monitoreoNivelNada;

  /// No description provided for @monitoreoNivelPoco.
  ///
  /// In es, this message translates to:
  /// **'Poco'**
  String get monitoreoNivelPoco;

  /// No description provided for @monitoreoNivelNormal.
  ///
  /// In es, this message translates to:
  /// **'Normal'**
  String get monitoreoNivelNormal;

  /// No description provided for @monitoreoNivelMas.
  ///
  /// In es, this message translates to:
  /// **'Más'**
  String get monitoreoNivelMas;

  /// No description provided for @monitoreoClick.
  ///
  /// In es, this message translates to:
  /// **'Click'**
  String get monitoreoClick;

  /// No description provided for @monitoreoPistas.
  ///
  /// In es, this message translates to:
  /// **'Pistas'**
  String get monitoreoPistas;

  /// No description provided for @monitoreoNota.
  ///
  /// In es, this message translates to:
  /// **'Nota para el sonidista'**
  String get monitoreoNota;

  /// No description provided for @monitoreoGuardar.
  ///
  /// In es, this message translates to:
  /// **'Guardar'**
  String get monitoreoGuardar;

  /// No description provided for @monitoreoGuardado.
  ///
  /// In es, this message translates to:
  /// **'Preferencias guardadas'**
  String get monitoreoGuardado;

  /// No description provided for @monitoreoErrorGuardar.
  ///
  /// In es, this message translates to:
  /// **'No se pudieron guardar las preferencias.'**
  String get monitoreoErrorGuardar;

  /// No description provided for @monitoreoResumen.
  ///
  /// In es, this message translates to:
  /// **'Resumen para el sonidista'**
  String get monitoreoResumen;

  /// No description provided for @monitoreoResumenVacio.
  ///
  /// In es, this message translates to:
  /// **'Todavía nadie indicó preferencias.'**
  String get monitoreoResumenVacio;

  /// No description provided for @monitoreoSinMonitor.
  ///
  /// In es, this message translates to:
  /// **'Sin monitor asignado'**
  String get monitoreoSinMonitor;

  /// No description provided for @monitoreoSinNombre.
  ///
  /// In es, this message translates to:
  /// **'Sin nombre'**
  String get monitoreoSinNombre;

  /// No description provided for @monitoreoTiempoReal.
  ///
  /// In es, this message translates to:
  /// **'Para pedir algo en el momento, usá Pedidos.'**
  String get monitoreoTiempoReal;

  /// No description provided for @eventoBoton.
  ///
  /// In es, this message translates to:
  /// **'Eventos'**
  String get eventoBoton;

  /// No description provided for @eventoVacio.
  ///
  /// In es, this message translates to:
  /// **'Todavía no hay eventos. Creá el primero para reunir el escenario, el setlist y el monitoreo de un show.'**
  String get eventoVacio;

  /// No description provided for @eventoVacioConsulta.
  ///
  /// In es, this message translates to:
  /// **'Todavía no hay eventos cargados.'**
  String get eventoVacioConsulta;

  /// No description provided for @eventoNuevo.
  ///
  /// In es, this message translates to:
  /// **'Nuevo evento'**
  String get eventoNuevo;

  /// No description provided for @eventoNombre.
  ///
  /// In es, this message translates to:
  /// **'Nombre'**
  String get eventoNombre;

  /// No description provided for @eventoFecha.
  ///
  /// In es, this message translates to:
  /// **'Fecha'**
  String get eventoFecha;

  /// No description provided for @eventoHora.
  ///
  /// In es, this message translates to:
  /// **'Hora'**
  String get eventoHora;

  /// No description provided for @eventoLugar.
  ///
  /// In es, this message translates to:
  /// **'Lugar'**
  String get eventoLugar;

  /// No description provided for @eventoNotas.
  ///
  /// In es, this message translates to:
  /// **'Notas'**
  String get eventoNotas;

  /// No description provided for @eventoEstado.
  ///
  /// In es, this message translates to:
  /// **'Estado'**
  String get eventoEstado;

  /// No description provided for @eventoEstadoPreparacion.
  ///
  /// In es, this message translates to:
  /// **'En preparación'**
  String get eventoEstadoPreparacion;

  /// No description provided for @eventoEstadoConfirmado.
  ///
  /// In es, this message translates to:
  /// **'Confirmado'**
  String get eventoEstadoConfirmado;

  /// No description provided for @eventoEstadoRealizado.
  ///
  /// In es, this message translates to:
  /// **'Realizado'**
  String get eventoEstadoRealizado;

  /// No description provided for @eventoEstadoCancelado.
  ///
  /// In es, this message translates to:
  /// **'Cancelado'**
  String get eventoEstadoCancelado;

  /// No description provided for @eventoCronograma.
  ///
  /// In es, this message translates to:
  /// **'Cronograma'**
  String get eventoCronograma;

  /// No description provided for @eventoSinVincular.
  ///
  /// In es, this message translates to:
  /// **'Sin vincular'**
  String get eventoSinVincular;

  /// No description provided for @eventoGuardar.
  ///
  /// In es, this message translates to:
  /// **'Guardar'**
  String get eventoGuardar;

  /// No description provided for @eventoGuardado.
  ///
  /// In es, this message translates to:
  /// **'Evento guardado'**
  String get eventoGuardado;

  /// No description provided for @eventoErrorGuardar.
  ///
  /// In es, this message translates to:
  /// **'No se pudo guardar el evento.'**
  String get eventoErrorGuardar;

  /// No description provided for @eventoNombreVacio.
  ///
  /// In es, this message translates to:
  /// **'Escribí un nombre para el evento.'**
  String get eventoNombreVacio;

  /// No description provided for @eventoDuplicar.
  ///
  /// In es, this message translates to:
  /// **'Duplicar'**
  String get eventoDuplicar;

  /// No description provided for @eventoDuplicado.
  ///
  /// In es, this message translates to:
  /// **'Evento duplicado'**
  String get eventoDuplicado;

  /// No description provided for @eventoCopia.
  ///
  /// In es, this message translates to:
  /// **'{nombre} (copia)'**
  String eventoCopia(String nombre);

  /// No description provided for @eventoEliminar.
  ///
  /// In es, this message translates to:
  /// **'Eliminar evento'**
  String get eventoEliminar;

  /// No description provided for @eventoEliminarConfirma.
  ///
  /// In es, this message translates to:
  /// **'¿Eliminar este evento? No se puede deshacer.'**
  String get eventoEliminarConfirma;

  /// No description provided for @eventoMaximo.
  ///
  /// In es, this message translates to:
  /// **'Llegaste al máximo de {n} eventos por sala.'**
  String eventoMaximo(int n);

  /// No description provided for @eventoSinFecha.
  ///
  /// In es, this message translates to:
  /// **'Sin fecha'**
  String get eventoSinFecha;

  /// No description provided for @eventoResumen.
  ///
  /// In es, this message translates to:
  /// **'Resumen del show'**
  String get eventoResumen;

  /// No description provided for @eventoEscenarioTitulo.
  ///
  /// In es, this message translates to:
  /// **'Escenario'**
  String get eventoEscenarioTitulo;

  /// No description provided for @eventoVersionVivo.
  ///
  /// In es, this message translates to:
  /// **'En vivo: sigue los cambios del escenario.'**
  String get eventoVersionVivo;

  /// No description provided for @eventoVersionFijada.
  ///
  /// In es, this message translates to:
  /// **'Versión fijada ({fecha})'**
  String eventoVersionFijada(String fecha);

  /// No description provided for @eventoFijarAviso.
  ///
  /// In es, this message translates to:
  /// **'Los cambios nuevos del escenario no afectan este evento.'**
  String get eventoFijarAviso;

  /// No description provided for @eventoElementosCanales.
  ///
  /// In es, this message translates to:
  /// **'{e} elementos · {c} canales'**
  String eventoElementosCanales(int e, int c);

  /// No description provided for @eventoFijar.
  ///
  /// In es, this message translates to:
  /// **'Fijar versión'**
  String get eventoFijar;

  /// No description provided for @eventoFijarDeNuevo.
  ///
  /// In es, this message translates to:
  /// **'Fijar de nuevo'**
  String get eventoFijarDeNuevo;

  /// No description provided for @eventoVolverVivo.
  ///
  /// In es, this message translates to:
  /// **'Volver al vivo'**
  String get eventoVolverVivo;

  /// No description provided for @eventoIntegrantes.
  ///
  /// In es, this message translates to:
  /// **'Integrantes'**
  String get eventoIntegrantes;

  /// No description provided for @eventoSinIntegrantes.
  ///
  /// In es, this message translates to:
  /// **'Sin integrantes anotados en el escenario.'**
  String get eventoSinIntegrantes;

  /// No description provided for @eventoSetlist.
  ///
  /// In es, this message translates to:
  /// **'Setlist (en vivo)'**
  String get eventoSetlist;

  /// No description provided for @eventoSetlistN.
  ///
  /// In es, this message translates to:
  /// **'{n, plural, =0{Sin temas todavía} =1{1 tema} other{{n} temas}}'**
  String eventoSetlistN(int n);

  /// No description provided for @eventoMonitoreoN.
  ///
  /// In es, this message translates to:
  /// **'{n, plural, =0{Nadie indicó preferencias} =1{1 músico indicó preferencias} other{{n} músicos indicaron preferencias}}'**
  String eventoMonitoreoN(int n);

  /// No description provided for @eventoHayReunion.
  ///
  /// In es, this message translates to:
  /// **'{grupo}: hay reunión ese día'**
  String eventoHayReunion(String grupo);

  /// No description provided for @eventoNoHayReunion.
  ///
  /// In es, this message translates to:
  /// **'{grupo}: no hay reunión cargada ese día'**
  String eventoNoHayReunion(String grupo);

  /// No description provided for @eventoCronogramaSinDato.
  ///
  /// In es, this message translates to:
  /// **'{grupo}: sin fecha o sin acceso al Cronograma'**
  String eventoCronogramaSinDato(String grupo);

  /// No description provided for @bloqueSet.
  ///
  /// In es, this message translates to:
  /// **'Set'**
  String get bloqueSet;

  /// No description provided for @bloqueDescanso.
  ///
  /// In es, this message translates to:
  /// **'Descanso'**
  String get bloqueDescanso;

  /// No description provided for @bloqueCambio.
  ///
  /// In es, this message translates to:
  /// **'Cambio de escenario'**
  String get bloqueCambio;

  /// No description provided for @tiemposTitulo.
  ///
  /// In es, this message translates to:
  /// **'Tiempos del show'**
  String get tiemposTitulo;

  /// No description provided for @bloqueAgregarSet.
  ///
  /// In es, this message translates to:
  /// **'Agregar set'**
  String get bloqueAgregarSet;

  /// No description provided for @bloqueAgregarDescanso.
  ///
  /// In es, this message translates to:
  /// **'Agregar descanso'**
  String get bloqueAgregarDescanso;

  /// No description provided for @bloqueAgregarCambio.
  ///
  /// In es, this message translates to:
  /// **'Agregar cambio de escenario'**
  String get bloqueAgregarCambio;

  /// No description provided for @bloqueNombre.
  ///
  /// In es, this message translates to:
  /// **'Nombre'**
  String get bloqueNombre;

  /// No description provided for @bloqueMenosMinutos.
  ///
  /// In es, this message translates to:
  /// **'5 minutos menos'**
  String get bloqueMenosMinutos;

  /// No description provided for @bloqueMasMinutos.
  ///
  /// In es, this message translates to:
  /// **'5 minutos más'**
  String get bloqueMasMinutos;

  /// No description provided for @bloqueSubir.
  ///
  /// In es, this message translates to:
  /// **'Subir bloque'**
  String get bloqueSubir;

  /// No description provided for @bloqueBajar.
  ///
  /// In es, this message translates to:
  /// **'Bajar bloque'**
  String get bloqueBajar;

  /// No description provided for @bloqueEliminar.
  ///
  /// In es, this message translates to:
  /// **'Eliminar bloque'**
  String get bloqueEliminar;

  /// No description provided for @bloqueMaximo.
  ///
  /// In es, this message translates to:
  /// **'Llegaste al máximo de {n} bloques por evento.'**
  String bloqueMaximo(int n);

  /// No description provided for @tiemposTotal.
  ///
  /// In es, this message translates to:
  /// **'Duración estimada: {duracion}'**
  String tiemposTotal(String duracion);

  /// No description provided for @tiemposSinPlan.
  ///
  /// In es, this message translates to:
  /// **'Sin bloques todavía.'**
  String get tiemposSinPlan;

  /// No description provided for @eventoObsPost.
  ///
  /// In es, this message translates to:
  /// **'Observaciones posteriores'**
  String get eventoObsPost;

  /// No description provided for @eventoTabProximos.
  ///
  /// In es, this message translates to:
  /// **'Próximos'**
  String get eventoTabProximos;

  /// No description provided for @eventoTabHistorial.
  ///
  /// In es, this message translates to:
  /// **'Historial'**
  String get eventoTabHistorial;

  /// No description provided for @eventoHistorialVacio.
  ///
  /// In es, this message translates to:
  /// **'Todavía no hay shows realizados o cancelados.'**
  String get eventoHistorialVacio;

  /// No description provided for @eventoDuro.
  ///
  /// In es, this message translates to:
  /// **'Duró {tiempo}'**
  String eventoDuro(String tiempo);

  /// No description provided for @relojBoton.
  ///
  /// In es, this message translates to:
  /// **'Cronómetro'**
  String get relojBoton;

  /// No description provided for @relojIniciar.
  ///
  /// In es, this message translates to:
  /// **'Iniciar'**
  String get relojIniciar;

  /// No description provided for @relojReanudar.
  ///
  /// In es, this message translates to:
  /// **'Reanudar'**
  String get relojReanudar;

  /// No description provided for @relojPausar.
  ///
  /// In es, this message translates to:
  /// **'Pausar'**
  String get relojPausar;

  /// No description provided for @relojFinalizar.
  ///
  /// In es, this message translates to:
  /// **'Finalizar'**
  String get relojFinalizar;

  /// No description provided for @relojReiniciar.
  ///
  /// In es, this message translates to:
  /// **'Reiniciar'**
  String get relojReiniciar;

  /// No description provided for @relojAhora.
  ///
  /// In es, this message translates to:
  /// **'Ahora: {bloque}'**
  String relojAhora(String bloque);

  /// No description provided for @relojRestan.
  ///
  /// In es, this message translates to:
  /// **'Restan {tiempo}'**
  String relojRestan(String tiempo);

  /// No description provided for @relojTermina.
  ///
  /// In es, this message translates to:
  /// **'termina a las {hora}'**
  String relojTermina(String hora);

  /// No description provided for @relojSigue.
  ///
  /// In es, this message translates to:
  /// **'Sigue: {bloque} · {min} min'**
  String relojSigue(String bloque, int min);

  /// No description provided for @relojUltimo.
  ///
  /// In es, this message translates to:
  /// **'Es el último bloque.'**
  String get relojUltimo;

  /// No description provided for @relojExcedido.
  ///
  /// In es, this message translates to:
  /// **'Pasaste el tiempo estimado en {tiempo}'**
  String relojExcedido(String tiempo);

  /// No description provided for @relojSinPlan.
  ///
  /// In es, this message translates to:
  /// **'No hay bloques cargados: solo se cuenta el tiempo.'**
  String get relojSinPlan;

  /// No description provided for @relojEstadoDetenido.
  ///
  /// In es, this message translates to:
  /// **'Detenido'**
  String get relojEstadoDetenido;

  /// No description provided for @relojEstadoPausado.
  ///
  /// In es, this message translates to:
  /// **'En pausa'**
  String get relojEstadoPausado;

  /// No description provided for @relojEstadoCorriendo.
  ///
  /// In es, this message translates to:
  /// **'En marcha'**
  String get relojEstadoCorriendo;

  /// No description provided for @relojTerminado.
  ///
  /// In es, this message translates to:
  /// **'Terminó: duró {tiempo}'**
  String relojTerminado(String tiempo);

  /// No description provided for @relojAvisoCambio.
  ///
  /// In es, this message translates to:
  /// **'Cambio: ahora {bloque}'**
  String relojAvisoCambio(String bloque);

  /// No description provided for @relojSoloDueno.
  ///
  /// In es, this message translates to:
  /// **'Solo quien es dueño del escenario controla el cronómetro.'**
  String get relojSoloDueno;

  /// No description provided for @relojAvisoHora.
  ///
  /// In es, this message translates to:
  /// **'Cada dispositivo calcula el tiempo con su propia hora: si la hora está mal puesta, puede haber una pequeña diferencia.'**
  String get relojAvisoHora;

  /// No description provided for @cronoVacioConCuenta.
  ///
  /// In es, this message translates to:
  /// **'Todavía no estás en ningún grupo con la cuenta {correo}. Si el líder te agregó con otro correo, pedile que use este mismo, o iniciá sesión con el correo con el que te agregó.'**
  String cronoVacioConCuenta(String correo);

  /// No description provided for @cronoVacio.
  ///
  /// In es, this message translates to:
  /// **'Todavía no estás en ningún grupo. Creá uno o pedile al líder que te agregue con tu correo.'**
  String get cronoVacio;

  /// No description provided for @cronoSoloCuentaReal.
  ///
  /// In es, this message translates to:
  /// **'Para usar el cronograma, iniciá sesión con tu cuenta.'**
  String get cronoSoloCuentaReal;

  /// No description provided for @cronoRolDueno.
  ///
  /// In es, this message translates to:
  /// **'Líder'**
  String get cronoRolDueno;

  /// No description provided for @cronoRolEditor.
  ///
  /// In es, this message translates to:
  /// **'Editor'**
  String get cronoRolEditor;

  /// No description provided for @cronoRolMiembro.
  ///
  /// In es, this message translates to:
  /// **'Integrante'**
  String get cronoRolMiembro;

  /// No description provided for @cronoTabMes.
  ///
  /// In es, this message translates to:
  /// **'Mes'**
  String get cronoTabMes;

  /// No description provided for @cronoTabIntegrantes.
  ///
  /// In es, this message translates to:
  /// **'Integrantes'**
  String get cronoTabIntegrantes;

  /// No description provided for @cronoTabAjustes.
  ///
  /// In es, this message translates to:
  /// **'Ajustes'**
  String get cronoTabAjustes;

  /// No description provided for @cronoTodoElMes.
  ///
  /// In es, this message translates to:
  /// **'Todo el mes'**
  String get cronoTodoElMes;

  /// No description provided for @cronoSoloLoMio.
  ///
  /// In es, this message translates to:
  /// **'Solo lo mío'**
  String get cronoSoloLoMio;

  /// No description provided for @cronoSinReuniones.
  ///
  /// In es, this message translates to:
  /// **'No hay fechas cargadas este mes.'**
  String get cronoSinReuniones;

  /// No description provided for @cronoSinFechasTuyas.
  ///
  /// In es, this message translates to:
  /// **'No tenés fechas este mes.'**
  String get cronoSinFechasTuyas;

  /// No description provided for @cronoNoSosIntegrante.
  ///
  /// In es, this message translates to:
  /// **'Tu correo no está en la lista de integrantes de este grupo, así que no hay fechas tuyas. Pedile al líder que lo agregue.'**
  String get cronoNoSosIntegrante;

  /// No description provided for @cronoAgregarFecha.
  ///
  /// In es, this message translates to:
  /// **'Agregar fecha'**
  String get cronoAgregarFecha;

  /// No description provided for @cronoEditarFecha.
  ///
  /// In es, this message translates to:
  /// **'Editar fecha'**
  String get cronoEditarFecha;

  /// No description provided for @cronoConfirmarEliminarFecha.
  ///
  /// In es, this message translates to:
  /// **'¿Eliminar esta fecha?'**
  String get cronoConfirmarEliminarFecha;

  /// No description provided for @cronoFecha.
  ///
  /// In es, this message translates to:
  /// **'Fecha'**
  String get cronoFecha;

  /// No description provided for @cronoTipoReunion.
  ///
  /// In es, this message translates to:
  /// **'Tipo de reunión'**
  String get cronoTipoReunion;

  /// No description provided for @cronoNota.
  ///
  /// In es, this message translates to:
  /// **'Nota'**
  String get cronoNota;

  /// No description provided for @cronoAgregarFila.
  ///
  /// In es, this message translates to:
  /// **'Agregar persona'**
  String get cronoAgregarFila;

  /// No description provided for @cronoCanalesAyuda.
  ///
  /// In es, this message translates to:
  /// **'Ej.: 5 guitarra, 6 talkback'**
  String get cronoCanalesAyuda;

  /// No description provided for @cronoCanalNumero.
  ///
  /// In es, this message translates to:
  /// **'N.º'**
  String get cronoCanalNumero;

  /// No description provided for @cronoAgregarCanal.
  ///
  /// In es, this message translates to:
  /// **'Canal'**
  String get cronoAgregarCanal;

  /// No description provided for @cronoQuitarCanal.
  ///
  /// In es, this message translates to:
  /// **'Quitar canal'**
  String get cronoQuitarCanal;

  /// No description provided for @cronoAgregarInstrumento.
  ///
  /// In es, this message translates to:
  /// **'Agregar otro'**
  String get cronoAgregarInstrumento;

  /// No description provided for @cronoAvisoPersonaRepetida.
  ///
  /// In es, this message translates to:
  /// **'{nombre} aparece más de una vez en esta fecha.'**
  String cronoAvisoPersonaRepetida(String nombre);

  /// No description provided for @cronoAvisoCanalRepetido.
  ///
  /// In es, this message translates to:
  /// **'El canal {numero} está asignado dos veces.'**
  String cronoAvisoCanalRepetido(String numero);

  /// No description provided for @cronoAvisoFilaSinPersona.
  ///
  /// In es, this message translates to:
  /// **'Hay una fila con datos pero sin persona.'**
  String get cronoAvisoFilaSinPersona;

  /// No description provided for @cronoAgregarIntegrante.
  ///
  /// In es, this message translates to:
  /// **'Agregar integrante'**
  String get cronoAgregarIntegrante;

  /// No description provided for @cronoEditarIntegrante.
  ///
  /// In es, this message translates to:
  /// **'Editar integrante'**
  String get cronoEditarIntegrante;

  /// No description provided for @cronoNombre.
  ///
  /// In es, this message translates to:
  /// **'Nombre'**
  String get cronoNombre;

  /// No description provided for @cronoCorreo.
  ///
  /// In es, this message translates to:
  /// **'Correo (opcional)'**
  String get cronoCorreo;

  /// No description provided for @cronoCorreoInvalido.
  ///
  /// In es, this message translates to:
  /// **'Ese correo no es válido.'**
  String get cronoCorreoInvalido;

  /// No description provided for @cronoCorreoRepetido.
  ///
  /// In es, this message translates to:
  /// **'Ese correo ya está en la lista.'**
  String get cronoCorreoRepetido;

  /// No description provided for @cronoConfirmarQuitar.
  ///
  /// In es, this message translates to:
  /// **'¿Quitar a {nombre}? Pierde el acceso al grupo.'**
  String cronoConfirmarQuitar(String nombre);

  /// No description provided for @cronoIntegrantesAyuda.
  ///
  /// In es, this message translates to:
  /// **'Quien tenga su correo acá ve el cronograma al iniciar sesión en la app con ese correo. Con la invitación no hace falta escribirlo.'**
  String get cronoIntegrantesAyuda;

  /// No description provided for @cronoSinCorreo.
  ///
  /// In es, this message translates to:
  /// **'Sin correo'**
  String get cronoSinCorreo;

  /// No description provided for @cronoColumnas.
  ///
  /// In es, this message translates to:
  /// **'Columnas'**
  String get cronoColumnas;

  /// No description provided for @cronoTiposReunion.
  ///
  /// In es, this message translates to:
  /// **'Tipos de reunión'**
  String get cronoTiposReunion;

  /// No description provided for @cronoTiposAyuda.
  ///
  /// In es, this message translates to:
  /// **'Por ejemplo: Miércoles, Sábado, Culto, Ensayo.'**
  String get cronoTiposAyuda;

  /// No description provided for @cronoSinTipos.
  ///
  /// In es, this message translates to:
  /// **'Sin tipos'**
  String get cronoSinTipos;

  /// No description provided for @cronoAviso.
  ///
  /// In es, this message translates to:
  /// **'Aviso fijo'**
  String get cronoAviso;

  /// No description provided for @cronoAvisoAyuda.
  ///
  /// In es, this message translates to:
  /// **'Se muestra arriba del mes a todos los integrantes.'**
  String get cronoAvisoAyuda;

  /// No description provided for @cronoEditores.
  ///
  /// In es, this message translates to:
  /// **'Quiénes pueden editar'**
  String get cronoEditores;

  /// No description provided for @cronoEditoresAyuda.
  ///
  /// In es, this message translates to:
  /// **'Solo se pueden elegir integrantes que tengan correo.'**
  String get cronoEditoresAyuda;

  /// No description provided for @cronoSoloLider.
  ///
  /// In es, this message translates to:
  /// **'Solo el líder'**
  String get cronoSoloLider;

  /// No description provided for @cronoEliminarGrupo.
  ///
  /// In es, this message translates to:
  /// **'Eliminar el grupo'**
  String get cronoEliminarGrupo;

  /// No description provided for @cronoConfirmarEliminarGrupo.
  ///
  /// In es, this message translates to:
  /// **'¿Eliminar el grupo y todo su cronograma? No se puede deshacer.'**
  String get cronoConfirmarEliminarGrupo;

  /// No description provided for @cronoSalirGrupo.
  ///
  /// In es, this message translates to:
  /// **'Salir del grupo'**
  String get cronoSalirGrupo;

  /// No description provided for @cronoConfirmarSalir.
  ///
  /// In es, this message translates to:
  /// **'¿Salir de este grupo? Dejás de ver el cronograma hasta que el líder te vuelva a agregar.'**
  String get cronoConfirmarSalir;

  /// No description provided for @cronoAgregarColumna.
  ///
  /// In es, this message translates to:
  /// **'Agregar columna'**
  String get cronoAgregarColumna;

  /// No description provided for @cronoEditarColumna.
  ///
  /// In es, this message translates to:
  /// **'Editar columna'**
  String get cronoEditarColumna;

  /// No description provided for @cronoTipoColumna.
  ///
  /// In es, this message translates to:
  /// **'Tipo de dato'**
  String get cronoTipoColumna;

  /// No description provided for @cronoTipoPersona.
  ///
  /// In es, this message translates to:
  /// **'Persona'**
  String get cronoTipoPersona;

  /// No description provided for @cronoTipoCanal.
  ///
  /// In es, this message translates to:
  /// **'Canal'**
  String get cronoTipoCanal;

  /// No description provided for @cronoTipoSiNo.
  ///
  /// In es, this message translates to:
  /// **'Sí o no'**
  String get cronoTipoSiNo;

  /// No description provided for @cronoTipoTexto.
  ///
  /// In es, this message translates to:
  /// **'Texto'**
  String get cronoTipoTexto;

  /// No description provided for @cronoTipoNumero.
  ///
  /// In es, this message translates to:
  /// **'Número'**
  String get cronoTipoNumero;

  /// No description provided for @cronoTipoHora.
  ///
  /// In es, this message translates to:
  /// **'Hora'**
  String get cronoTipoHora;

  /// No description provided for @cronoTipoLista.
  ///
  /// In es, this message translates to:
  /// **'Lista de opciones'**
  String get cronoTipoLista;

  /// No description provided for @cronoOpciones.
  ///
  /// In es, this message translates to:
  /// **'Opciones (separadas por coma)'**
  String get cronoOpciones;

  /// No description provided for @cronoVisibleTodos.
  ///
  /// In es, this message translates to:
  /// **'La ven todos los integrantes'**
  String get cronoVisibleTodos;

  /// No description provided for @cronoColumnaPersonaFalta.
  ///
  /// In es, this message translates to:
  /// **'Tiene que haber al menos una columna de tipo Persona.'**
  String get cronoColumnaPersonaFalta;

  /// No description provided for @cronoColIntegrante.
  ///
  /// In es, this message translates to:
  /// **'Integrante'**
  String get cronoColIntegrante;

  /// No description provided for @cronoColDirige.
  ///
  /// In es, this message translates to:
  /// **'Dirige'**
  String get cronoColDirige;

  /// No description provided for @cronoColCanal.
  ///
  /// In es, this message translates to:
  /// **'Canal'**
  String get cronoColCanal;

  /// No description provided for @cronoColInstrumento.
  ///
  /// In es, this message translates to:
  /// **'Instrumento'**
  String get cronoColInstrumento;

  /// No description provided for @cronoColNotaPrivada.
  ///
  /// In es, this message translates to:
  /// **'Nota privada'**
  String get cronoColNotaPrivada;

  /// No description provided for @cronoColRol.
  ///
  /// In es, this message translates to:
  /// **'Rol'**
  String get cronoColRol;

  /// No description provided for @cronoColTarea.
  ///
  /// In es, this message translates to:
  /// **'Tarea'**
  String get cronoColTarea;

  /// No description provided for @cronoInstBateria.
  ///
  /// In es, this message translates to:
  /// **'Batería'**
  String get cronoInstBateria;

  /// No description provided for @cronoInstBajo.
  ///
  /// In es, this message translates to:
  /// **'Bajo'**
  String get cronoInstBajo;

  /// No description provided for @cronoInstTeclado.
  ///
  /// In es, this message translates to:
  /// **'Teclado'**
  String get cronoInstTeclado;

  /// No description provided for @cronoInstGuitarra.
  ///
  /// In es, this message translates to:
  /// **'Guitarra'**
  String get cronoInstGuitarra;

  /// No description provided for @cronoInstVoz.
  ///
  /// In es, this message translates to:
  /// **'Voz'**
  String get cronoInstVoz;

  /// No description provided for @cronoCopiarDeOtra.
  ///
  /// In es, this message translates to:
  /// **'Copiar de otra fecha'**
  String get cronoCopiarDeOtra;

  /// No description provided for @cronoCopiarTitulo.
  ///
  /// In es, this message translates to:
  /// **'Copiar de otra fecha'**
  String get cronoCopiarTitulo;

  /// No description provided for @cronoCopiarVacio.
  ///
  /// In es, this message translates to:
  /// **'No hay fechas ese mes.'**
  String get cronoCopiarVacio;

  /// No description provided for @cronoRepetirSemanal.
  ///
  /// In es, this message translates to:
  /// **'Repetir cada semana'**
  String get cronoRepetirSemanal;

  /// No description provided for @cronoRepetirSemanasMas.
  ///
  /// In es, this message translates to:
  /// **'Semanas más'**
  String get cronoRepetirSemanasMas;

  /// No description provided for @cronoCopiarPersonas.
  ///
  /// In es, this message translates to:
  /// **'{n, plural, =1{1 persona} other{{n} personas}}'**
  String cronoCopiarPersonas(int n);

  /// No description provided for @cronoRepetirResumen.
  ///
  /// In es, this message translates to:
  /// **'Se van a crear {n} fechas, una por semana.'**
  String cronoRepetirResumen(int n);

  /// No description provided for @guiaT1Titulo.
  ///
  /// In es, this message translates to:
  /// **'Para bandas en vivo'**
  String get guiaT1Titulo;

  /// No description provided for @guiaT1Texto.
  ///
  /// In es, this message translates to:
  /// **'Los músicos le piden cosas al sonidista desde el celular, sin gritar ni hacer señas. Todos comparten el setlist, las letras y las pistas.'**
  String get guiaT1Texto;

  /// No description provided for @guiaT2Titulo.
  ///
  /// In es, this message translates to:
  /// **'Si sos músico'**
  String get guiaT2Titulo;

  /// No description provided for @guiaT2Texto.
  ///
  /// In es, this message translates to:
  /// **'Unite con el código de 8 caracteres o escaneando el QR. Tocá un botón (por ejemplo “Más guitarra”) y el pedido le llega al sonidista. Vas a ver cuándo lo vio y lo atendió.'**
  String get guiaT2Texto;

  /// No description provided for @guiaT3Titulo.
  ///
  /// In es, this message translates to:
  /// **'Si sos sonidista'**
  String get guiaT3Titulo;

  /// No description provided for @guiaT3Texto.
  ///
  /// In es, this message translates to:
  /// **'Creá la sala y compartí el código o el QR. Los pedidos llegan en vivo a tu consola y podés marcar cada uno como atendido.'**
  String get guiaT3Texto;

  /// No description provided for @guiaT4Titulo.
  ///
  /// In es, this message translates to:
  /// **'Tu repertorio y tu grupo'**
  String get guiaT4Titulo;

  /// No description provided for @guiaT4Texto.
  ///
  /// In es, this message translates to:
  /// **'Con una cuenta guardás tus PDF de letras y acordes, tus secuencias y el cronograma de tu grupo. Podés volver a ver esta guía desde el menú, en “Cómo funciona”.'**
  String get guiaT4Texto;

  /// No description provided for @guiaSaltar.
  ///
  /// In es, this message translates to:
  /// **'Saltar'**
  String get guiaSaltar;

  /// No description provided for @guiaSiguiente.
  ///
  /// In es, this message translates to:
  /// **'Siguiente'**
  String get guiaSiguiente;

  /// No description provided for @cronoVerDetalle.
  ///
  /// In es, this message translates to:
  /// **'Ver con detalle'**
  String get cronoVerDetalle;

  /// No description provided for @cronoVerCompacto.
  ///
  /// In es, this message translates to:
  /// **'Ver compacto'**
  String get cronoVerCompacto;

  /// No description provided for @cronoVencimientoNota.
  ///
  /// In es, this message translates to:
  /// **'Las fechas se borran solas {meses} meses después del día de la reunión.'**
  String cronoVencimientoNota(int meses);

  /// No description provided for @accesosPersonalizarTitulo.
  ///
  /// In es, this message translates to:
  /// **'Armá tu inicio'**
  String get accesosPersonalizarTitulo;

  /// No description provided for @accesosPersonalizarAviso.
  ///
  /// In es, this message translates to:
  /// **'Mantené apretado un botón y arrastralo al ícono ☰ para guardarlo en el menú. Ahí lo ordenás como quieras.'**
  String get accesosPersonalizarAviso;

  /// No description provided for @accesosProAviso.
  ///
  /// In es, this message translates to:
  /// **'Personalizar el inicio es una función Pro.'**
  String get accesosProAviso;

  /// No description provided for @accesosTusAccesos.
  ///
  /// In es, this message translates to:
  /// **'Tus accesos'**
  String get accesosTusAccesos;

  /// No description provided for @accesosEnElInicio.
  ///
  /// In es, this message translates to:
  /// **'En el inicio'**
  String get accesosEnElInicio;

  /// No description provided for @accesosEnElMenu.
  ///
  /// In es, this message translates to:
  /// **'En el menú ☰'**
  String get accesosEnElMenu;

  /// No description provided for @accesosVolverATodo.
  ///
  /// In es, this message translates to:
  /// **'Volver todo a como venía'**
  String get accesosVolverATodo;

  /// No description provided for @accesosMenuVacio.
  ///
  /// In es, this message translates to:
  /// **'Todavía no mandaste ningún botón al menú. Mantené apretado uno en el inicio y arrastralo al ☰.'**
  String get accesosMenuVacio;

  /// No description provided for @accesosMandarAlMenu.
  ///
  /// In es, this message translates to:
  /// **'Mandar al menú'**
  String get accesosMandarAlMenu;

  /// No description provided for @accesosVolverAlInicio.
  ///
  /// In es, this message translates to:
  /// **'Volver al inicio'**
  String get accesosVolverAlInicio;

  /// No description provided for @accesosOrdenAyuda.
  ///
  /// In es, this message translates to:
  /// **'Mantené apretado y arrastrá para ordenar'**
  String get accesosOrdenAyuda;

  /// No description provided for @cronoCorreoSugerencia.
  ///
  /// In es, this message translates to:
  /// **'¿Quisiste decir {sugerido}?'**
  String cronoCorreoSugerencia(String sugerido);

  /// No description provided for @cronoCorregir.
  ///
  /// In es, this message translates to:
  /// **'Corregir'**
  String get cronoCorregir;

  /// No description provided for @inicioTarjetasTitulo.
  ///
  /// In es, this message translates to:
  /// **'¿Qué querés hacer hoy?'**
  String get inicioTarjetasTitulo;

  /// No description provided for @tarjetaMusicoTitulo.
  ///
  /// In es, this message translates to:
  /// **'Toco o canto en una sala'**
  String get tarjetaMusicoTitulo;

  /// No description provided for @tarjetaMusicoSub.
  ///
  /// In es, this message translates to:
  /// **'Entrá con el código o el QR'**
  String get tarjetaMusicoSub;

  /// No description provided for @tarjetaSonidistaTitulo.
  ///
  /// In es, this message translates to:
  /// **'Soy sonidista'**
  String get tarjetaSonidistaTitulo;

  /// No description provided for @tarjetaSonidistaSub.
  ///
  /// In es, this message translates to:
  /// **'Creá una sala y compartí el código'**
  String get tarjetaSonidistaSub;

  /// No description provided for @tarjetaGrupoTitulo.
  ///
  /// In es, this message translates to:
  /// **'Organizo mi grupo'**
  String get tarjetaGrupoTitulo;

  /// No description provided for @tarjetaGrupoSub.
  ///
  /// In es, this message translates to:
  /// **'Cronograma de fechas e integrantes'**
  String get tarjetaGrupoSub;

  /// No description provided for @tarjetasAhoraNo.
  ///
  /// In es, this message translates to:
  /// **'Ahora no'**
  String get tarjetasAhoraNo;

  /// No description provided for @pistaSalaTitulo.
  ///
  /// In es, this message translates to:
  /// **'Tu primera sala'**
  String get pistaSalaTitulo;

  /// No description provided for @pistaSalaTexto.
  ///
  /// In es, this message translates to:
  /// **'1. Elegí Más o Menos.\n2. Tocá qué querés cambiar. Le llega al sonidista al instante.'**
  String get pistaSalaTexto;

  /// No description provided for @ayudaDeEstaPantalla.
  ///
  /// In es, this message translates to:
  /// **'Ayuda de esta pantalla'**
  String get ayudaDeEstaPantalla;

  /// No description provided for @ayudaSalaTitulo.
  ///
  /// In es, this message translates to:
  /// **'La sala'**
  String get ayudaSalaTitulo;

  /// No description provided for @ayudaSalaIntro.
  ///
  /// In es, this message translates to:
  /// **'Acá le avisás al sonidista lo que necesitás, sin gritar.'**
  String get ayudaSalaIntro;

  /// No description provided for @ayudaSalaPaso1.
  ///
  /// In es, this message translates to:
  /// **'En Pedidos, elegí Más o Menos y tocá qué querés cambiar (voz, retorno, guitarra…).'**
  String get ayudaSalaPaso1;

  /// No description provided for @ayudaSalaPaso2.
  ///
  /// In es, this message translates to:
  /// **'Para algo urgente usá el signo ! o escribí tu propio pedido.'**
  String get ayudaSalaPaso2;

  /// No description provided for @ayudaSalaPaso3.
  ///
  /// In es, this message translates to:
  /// **'En Setlist ves el tema actual y el próximo; en Secuencias, las pistas de la sala.'**
  String get ayudaSalaPaso3;

  /// No description provided for @ayudaConsolaTitulo.
  ///
  /// In es, this message translates to:
  /// **'La consola'**
  String get ayudaConsolaTitulo;

  /// No description provided for @ayudaConsolaIntro.
  ///
  /// In es, this message translates to:
  /// **'Acá recibís los pedidos de los músicos en vivo.'**
  String get ayudaConsolaIntro;

  /// No description provided for @ayudaConsolaPaso1.
  ///
  /// In es, this message translates to:
  /// **'Tocá el círculo de un pedido cuando lo atendiste: el músico lo ve al instante.'**
  String get ayudaConsolaPaso1;

  /// No description provided for @ayudaConsolaPaso2.
  ///
  /// In es, this message translates to:
  /// **'Compartí el código o el QR (tocá el PIN de arriba) para que entren.'**
  String get ayudaConsolaPaso2;

  /// No description provided for @ayudaConsolaPaso3.
  ///
  /// In es, this message translates to:
  /// **'En Setlist armás la lista de temas y ponés notas de sonido.'**
  String get ayudaConsolaPaso3;

  /// No description provided for @ayudaRepertorioTitulo.
  ///
  /// In es, this message translates to:
  /// **'Mi repertorio'**
  String get ayudaRepertorioTitulo;

  /// No description provided for @ayudaRepertorioIntro.
  ///
  /// In es, this message translates to:
  /// **'Tus canciones con letra y acordes, siempre a mano.'**
  String get ayudaRepertorioIntro;

  /// No description provided for @ayudaRepertorioPaso1.
  ///
  /// In es, this message translates to:
  /// **'Subí un PDF con el botón de abajo a la derecha.'**
  String get ayudaRepertorioPaso1;

  /// No description provided for @ayudaRepertorioPaso2.
  ///
  /// In es, this message translates to:
  /// **'Tocá una canción para leerla y cambiarle el tono.'**
  String get ayudaRepertorioPaso2;

  /// No description provided for @ayudaRepertorioPaso3.
  ///
  /// In es, this message translates to:
  /// **'En una sala, sumala al setlist para que todos la vean.'**
  String get ayudaRepertorioPaso3;

  /// No description provided for @ayudaSecuenciasTitulo.
  ///
  /// In es, this message translates to:
  /// **'Mis secuencias'**
  String get ayudaSecuenciasTitulo;

  /// No description provided for @ayudaSecuenciasIntro.
  ///
  /// In es, this message translates to:
  /// **'Pistas de audio para tocar con base.'**
  String get ayudaSecuenciasIntro;

  /// No description provided for @ayudaSecuenciasPaso1.
  ///
  /// In es, this message translates to:
  /// **'Subí una pista con el botón de abajo.'**
  String get ayudaSecuenciasPaso1;

  /// No description provided for @ayudaSecuenciasPaso2.
  ///
  /// In es, this message translates to:
  /// **'Tocá una pista para reproducirla y abrí sus ajustes para cambiar tono, tempo y volumen.'**
  String get ayudaSecuenciasPaso2;

  /// No description provided for @ayudaSecuenciasPaso3.
  ///
  /// In es, this message translates to:
  /// **'Con Repetir, la pista vuelve a empezar sola.'**
  String get ayudaSecuenciasPaso3;

  /// No description provided for @ayudaCronogramaListaTitulo.
  ///
  /// In es, this message translates to:
  /// **'Cronograma'**
  String get ayudaCronogramaListaTitulo;

  /// No description provided for @ayudaCronogramaListaIntro.
  ///
  /// In es, this message translates to:
  /// **'El calendario de tu grupo: quién toca o sirve cada día.'**
  String get ayudaCronogramaListaIntro;

  /// No description provided for @ayudaCronogramaListaPaso1.
  ///
  /// In es, this message translates to:
  /// **'Creá un grupo con el botón de abajo y elegí una plantilla.'**
  String get ayudaCronogramaListaPaso1;

  /// No description provided for @ayudaCronogramaListaPaso2.
  ///
  /// In es, this message translates to:
  /// **'Cargá a tus integrantes con su correo de Google.'**
  String get ayudaCronogramaListaPaso2;

  /// No description provided for @ayudaCronogramaListaPaso3.
  ///
  /// In es, this message translates to:
  /// **'Quien entre a la app con ese correo ve el grupo solo.'**
  String get ayudaCronogramaListaPaso3;

  /// No description provided for @ayudaGrupoTitulo.
  ///
  /// In es, this message translates to:
  /// **'Tu grupo'**
  String get ayudaGrupoTitulo;

  /// No description provided for @ayudaGrupoIntro.
  ///
  /// In es, this message translates to:
  /// **'Armá el mes y cada integrante ve sus fechas.'**
  String get ayudaGrupoIntro;

  /// No description provided for @ayudaGrupoPaso1.
  ///
  /// In es, this message translates to:
  /// **'En Mes ves las fechas; «Solo lo mío» muestra solo tus días.'**
  String get ayudaGrupoPaso1;

  /// No description provided for @ayudaGrupoPaso2.
  ///
  /// In es, this message translates to:
  /// **'Si sos líder o editor: Agregar fecha para sumar personas, canales e instrumentos.'**
  String get ayudaGrupoPaso2;

  /// No description provided for @ayudaGrupoPaso3.
  ///
  /// In es, this message translates to:
  /// **'Copiar de otra fecha y Repetir cada semana te ahorran trabajo.'**
  String get ayudaGrupoPaso3;

  /// No description provided for @escribirALaSala.
  ///
  /// In es, this message translates to:
  /// **'Escribir a la sala'**
  String get escribirALaSala;

  /// No description provided for @mensajePara.
  ///
  /// In es, this message translates to:
  /// **'Para'**
  String get mensajePara;

  /// No description provided for @mensajeParaTodos.
  ///
  /// In es, this message translates to:
  /// **'Todos'**
  String get mensajeParaTodos;

  /// No description provided for @escribirMensaje.
  ///
  /// In es, this message translates to:
  /// **'Escribí tu mensaje…'**
  String get escribirMensaje;

  /// No description provided for @mensajeEnviado.
  ///
  /// In es, this message translates to:
  /// **'Mensaje enviado'**
  String get mensajeEnviado;

  /// No description provided for @sinOtrosEnLaSala.
  ///
  /// In es, this message translates to:
  /// **'Todavía no hay nadie más en la sala.'**
  String get sinOtrosEnLaSala;

  /// No description provided for @mensajeDeConsola.
  ///
  /// In es, this message translates to:
  /// **'Consola: {texto}'**
  String mensajeDeConsola(String texto);

  /// No description provided for @nombreYaEnLaSala.
  ///
  /// In es, this message translates to:
  /// **'Ya hay alguien en la sala con el nombre «{nombre}». Elegí otro.'**
  String nombreYaEnLaSala(String nombre);

  /// No description provided for @tuRolEnEstaSala.
  ///
  /// In es, this message translates to:
  /// **'Tu rol en esta sala'**
  String get tuRolEnEstaSala;

  /// No description provided for @tuRolEscribilo.
  ///
  /// In es, this message translates to:
  /// **'Escribí tu rol'**
  String get tuRolEscribilo;

  /// No description provided for @instrumentoOpcional.
  ///
  /// In es, this message translates to:
  /// **'Instrumento (opcional)'**
  String get instrumentoOpcional;

  /// No description provided for @rolEntraConsola.
  ///
  /// In es, this message translates to:
  /// **'Entrás a la consola y recibís los pedidos de la banda.'**
  String get rolEntraConsola;

  /// No description provided for @rolEntraPedidos.
  ///
  /// In es, this message translates to:
  /// **'Entrás a la pantalla de pedidos.'**
  String get rolEntraPedidos;

  /// No description provided for @codigoPropioEnlace.
  ///
  /// In es, this message translates to:
  /// **'Elegir mi propio código'**
  String get codigoPropioEnlace;

  /// No description provided for @codigoPropioTitulo.
  ///
  /// In es, this message translates to:
  /// **'Tu propio código'**
  String get codigoPropioTitulo;

  /// No description provided for @codigoPropioAyuda.
  ///
  /// In es, this message translates to:
  /// **'Sirve para una sala fija, por ejemplo la de tu iglesia. Usá 8 letras o números.'**
  String get codigoPropioAyuda;

  /// No description provided for @codigoPropioDisponible.
  ///
  /// In es, this message translates to:
  /// **'Disponible'**
  String get codigoPropioDisponible;

  /// No description provided for @codigoPropioEnUso.
  ///
  /// In es, this message translates to:
  /// **'Ese código ya está en uso. Probá con otro.'**
  String get codigoPropioEnUso;

  /// No description provided for @codigoPropioInvalido.
  ///
  /// In es, this message translates to:
  /// **'Usá 8 letras o números (sin 0, 1, I, L ni O).'**
  String get codigoPropioInvalido;

  /// No description provided for @codigoPropioUsar.
  ///
  /// In es, this message translates to:
  /// **'Usar este código'**
  String get codigoPropioUsar;

  /// No description provided for @entrarSalaNecesitaCuenta.
  ///
  /// In es, this message translates to:
  /// **'Para entrar a la sala {sala}, iniciá sesión o creá tu cuenta.'**
  String entrarSalaNecesitaCuenta(String sala);

  /// No description provided for @verificarParaEntrar.
  ///
  /// In es, this message translates to:
  /// **'Te enviamos un enlace a {correo}. Tocalo y volvé acá para entrar.'**
  String verificarParaEntrar(String correo);

  /// No description provided for @siNoLoVesSpam.
  ///
  /// In es, this message translates to:
  /// **'Si no lo ves, revisá el spam.'**
  String get siNoLoVesSpam;

  /// No description provided for @usarOtroCorreo.
  ///
  /// In es, this message translates to:
  /// **'Usar otro correo'**
  String get usarOtroCorreo;

  /// No description provided for @avisoEscenario.
  ///
  /// In es, this message translates to:
  /// **'Esta sala tiene un escenario con la ubicación de la banda.'**
  String get avisoEscenario;

  /// No description provided for @avisoEscenarioVer.
  ///
  /// In es, this message translates to:
  /// **'Verlo'**
  String get avisoEscenarioVer;

  /// No description provided for @cronoSalasAutomaticas.
  ///
  /// In es, this message translates to:
  /// **'Crear salas automáticamente'**
  String get cronoSalasAutomaticas;

  /// No description provided for @cronoSalasAutomaticasAyuda.
  ///
  /// In es, this message translates to:
  /// **'Cada fecha tiene su sala para quienes figuran en ella y quienes editan.'**
  String get cronoSalasAutomaticasAyuda;

  /// No description provided for @cronoEntrarSala.
  ///
  /// In es, this message translates to:
  /// **'Entrar a la sala'**
  String get cronoEntrarSala;

  /// No description provided for @misProximasFechas.
  ///
  /// In es, this message translates to:
  /// **'Mis próximas fechas'**
  String get misProximasFechas;

  /// No description provided for @salasRecientes.
  ///
  /// In es, this message translates to:
  /// **'Salas recientes'**
  String get salasRecientes;

  /// No description provided for @cronoAnotados.
  ///
  /// In es, this message translates to:
  /// **'Anotados para esta fecha'**
  String get cronoAnotados;

  /// No description provided for @fechaHoy.
  ///
  /// In es, this message translates to:
  /// **'Hoy'**
  String get fechaHoy;

  /// No description provided for @fechaManana.
  ///
  /// In es, this message translates to:
  /// **'Mañana'**
  String get fechaManana;

  /// No description provided for @fechaEnDias.
  ///
  /// In es, this message translates to:
  /// **'En {n} días'**
  String fechaEnDias(int n);

  /// No description provided for @invInvitar.
  ///
  /// In es, this message translates to:
  /// **'Invitar integrantes'**
  String get invInvitar;

  /// No description provided for @invAyuda.
  ///
  /// In es, this message translates to:
  /// **'Quien tenga el enlace puede pedir unirse; entra solo si lo aprobás.'**
  String get invAyuda;

  /// No description provided for @invCrear.
  ///
  /// In es, this message translates to:
  /// **'Crear invitación'**
  String get invCrear;

  /// No description provided for @invCompartir.
  ///
  /// In es, this message translates to:
  /// **'Compartir enlace'**
  String get invCompartir;

  /// No description provided for @invNueva.
  ///
  /// In es, this message translates to:
  /// **'Generar un enlace nuevo'**
  String get invNueva;

  /// No description provided for @invNuevaAviso.
  ///
  /// In es, this message translates to:
  /// **'El enlace anterior va a dejar de funcionar.'**
  String get invNuevaAviso;

  /// No description provided for @invDesactivar.
  ///
  /// In es, this message translates to:
  /// **'Desactivar la invitación'**
  String get invDesactivar;

  /// No description provided for @invMensaje.
  ///
  /// In es, this message translates to:
  /// **'Sumate al cronograma «{grupo}» en Sound Check Pro: {enlace}'**
  String invMensaje(String grupo, String enlace);

  /// No description provided for @invTitulo.
  ///
  /// In es, this message translates to:
  /// **'Invitación'**
  String get invTitulo;

  /// No description provided for @invTeInvitaron.
  ///
  /// In es, this message translates to:
  /// **'Te invitaron al cronograma «{grupo}».'**
  String invTeInvitaron(String grupo);

  /// No description provided for @invTuCorreo.
  ///
  /// In es, this message translates to:
  /// **'Tu correo (el de tu cuenta)'**
  String get invTuCorreo;

  /// No description provided for @invPedir.
  ///
  /// In es, this message translates to:
  /// **'Pedir unirme'**
  String get invPedir;

  /// No description provided for @invEnviada.
  ///
  /// In es, this message translates to:
  /// **'Solicitud enviada. Vas a ver el cronograma cuando te aprueben.'**
  String get invEnviada;

  /// No description provided for @invInactiva.
  ///
  /// In es, this message translates to:
  /// **'Esta invitación ya no está activa. Pedí un enlace nuevo.'**
  String get invInactiva;

  /// No description provided for @invYaSosParte.
  ///
  /// In es, this message translates to:
  /// **'Ya sos parte de este cronograma.'**
  String get invYaSosParte;

  /// No description provided for @invAbrirCronograma.
  ///
  /// In es, this message translates to:
  /// **'Abrir cronograma'**
  String get invAbrirCronograma;

  /// No description provided for @invNecesitaCuenta.
  ///
  /// In es, this message translates to:
  /// **'Para unirte, iniciá sesión o creá tu cuenta.'**
  String get invNecesitaCuenta;

  /// No description provided for @invIniciarSesion.
  ///
  /// In es, this message translates to:
  /// **'Iniciar sesión o crear cuenta'**
  String get invIniciarSesion;

  /// No description provided for @invVerificaCorreo.
  ///
  /// In es, this message translates to:
  /// **'Verificá tu correo para poder unirte.'**
  String get invVerificaCorreo;

  /// No description provided for @invAhoraNo.
  ///
  /// In es, this message translates to:
  /// **'Ahora no'**
  String get invAhoraNo;

  /// No description provided for @invAbrirEnApp.
  ///
  /// In es, this message translates to:
  /// **'Abrir en la app'**
  String get invAbrirEnApp;

  /// No description provided for @invSolicitudes.
  ///
  /// In es, this message translates to:
  /// **'Solicitudes para unirse ({n})'**
  String invSolicitudes(int n);

  /// No description provided for @invEnTuLista.
  ///
  /// In es, this message translates to:
  /// **'En tu lista es'**
  String get invEnTuLista;

  /// No description provided for @invNuevoIntegrante.
  ///
  /// In es, this message translates to:
  /// **'Integrante nuevo'**
  String get invNuevoIntegrante;

  /// No description provided for @invAprobar.
  ///
  /// In es, this message translates to:
  /// **'Aprobar'**
  String get invAprobar;

  /// No description provided for @invRechazar.
  ///
  /// In es, this message translates to:
  /// **'Rechazar'**
  String get invRechazar;

  /// No description provided for @proMensual.
  ///
  /// In es, this message translates to:
  /// **'Mensual: {precio}'**
  String proMensual(String precio);

  /// No description provided for @proAnual.
  ///
  /// In es, this message translates to:
  /// **'Anual: {precio}'**
  String proAnual(String precio);

  /// No description provided for @proRestaurar.
  ///
  /// In es, this message translates to:
  /// **'Restaurar compra'**
  String get proRestaurar;

  /// No description provided for @proAdministrar.
  ///
  /// In es, this message translates to:
  /// **'Administrar suscripción'**
  String get proAdministrar;

  /// No description provided for @proSoloAndroid.
  ///
  /// In es, this message translates to:
  /// **'La versión Pro se compra desde la app de Android.'**
  String get proSoloAndroid;

  /// No description provided for @proActivada.
  ///
  /// In es, this message translates to:
  /// **'¡Listo! Tu cuenta ya es Pro.'**
  String get proActivada;

  /// No description provided for @proPendiente.
  ///
  /// In es, this message translates to:
  /// **'El pago está pendiente. Activamos Pro cuando se confirme.'**
  String get proPendiente;

  /// No description provided for @proError.
  ///
  /// In es, this message translates to:
  /// **'No se pudo completar. Si se hizo el cobro, tocá «Restaurar compra».'**
  String get proError;

  /// No description provided for @proRenovacion.
  ///
  /// In es, this message translates to:
  /// **'La suscripción se renueva sola. Podés cancelarla cuando quieras en Google Play.'**
  String get proRenovacion;

  /// No description provided for @cronoAvisarListo.
  ///
  /// In es, this message translates to:
  /// **'Avisar que está listo'**
  String get cronoAvisarListo;

  /// No description provided for @cronoAvisarListoConfirmar.
  ///
  /// In es, this message translates to:
  /// **'Se avisa a quienes figuran en {mes}.'**
  String cronoAvisarListoConfirmar(String mes);

  /// No description provided for @cronoAvisarCambioTitulo.
  ///
  /// In es, this message translates to:
  /// **'¿Avisar el cambio?'**
  String get cronoAvisarCambioTitulo;

  /// No description provided for @cronoAvisarCambioTexto.
  ///
  /// In es, this message translates to:
  /// **'Les llega solo a quienes están en esa fecha.'**
  String get cronoAvisarCambioTexto;

  /// No description provided for @cronoAvisar.
  ///
  /// In es, this message translates to:
  /// **'Avisar'**
  String get cronoAvisar;

  /// No description provided for @cronoNoAvisar.
  ///
  /// In es, this message translates to:
  /// **'No avisar'**
  String get cronoNoAvisar;

  /// No description provided for @cronoAvisoEnviado.
  ///
  /// In es, this message translates to:
  /// **'{n, plural, =0{No había a quién avisar.} =1{Aviso enviado a 1 teléfono.} other{Aviso enviado a {n} teléfonos.}}'**
  String cronoAvisoEnviado(int n);

  /// No description provided for @cronoAvisoSinApp.
  ///
  /// In es, this message translates to:
  /// **'No les llegó a: {nombres}.'**
  String cronoAvisoSinApp(String nombres);

  /// No description provided for @cronoAvisoReciente.
  ///
  /// In es, this message translates to:
  /// **'Ya avisaste recién. Probá en un minuto.'**
  String get cronoAvisoReciente;

  /// No description provided for @cronoAvisoError.
  ///
  /// In es, this message translates to:
  /// **'No se pudo enviar el aviso.'**
  String get cronoAvisoError;

  /// No description provided for @cronoCambio.
  ///
  /// In es, this message translates to:
  /// **'Cambió: {fecha}'**
  String cronoCambio(String fecha);

  /// No description provided for @cronoSeSumo.
  ///
  /// In es, this message translates to:
  /// **'se sumó'**
  String get cronoSeSumo;

  /// No description provided for @cronoVer.
  ///
  /// In es, this message translates to:
  /// **'Ver'**
  String get cronoVer;
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['en', 'es', 'fr', 'it', 'pt'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'en':
      return AppLocalizationsEn();
    case 'es':
      return AppLocalizationsEs();
    case 'fr':
      return AppLocalizationsFr();
    case 'it':
      return AppLocalizationsIt();
    case 'pt':
      return AppLocalizationsPt();
  }

  throw FlutterError(
      'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
      'an issue with the localizations generation tool. Please file an issue '
      'on GitHub with a reproducible sample app and the gen-l10n configuration '
      'that was used.');
}
