// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get tuRolPodesMarcarMas => 'Your role (you can pick more than one)';

  @override
  String get inicioDeSesionConGoogle => 'Google sign-in was cancelled.';

  @override
  String get elEmailNoEsValido => 'The email is not valid.';

  @override
  String get estaCuentaFueDeshabilitada => 'This account has been disabled.';

  @override
  String get noExisteUnaCuentaCon =>
      'There is no account with that email. If you signed up with Google, tap “Continue with Google”; if you don’t have an account yet, choose “Sign up”.';

  @override
  String get emailOContrasenaIncorrectos =>
      'Incorrect email or password. If you signed up with Google, tap “Continue with Google”.';

  @override
  String get yaExisteUnaCuentaCon =>
      'An account with that email already exists. Sign in, or tap “Continue with Google” if you signed up that way.';

  @override
  String get laContrasenaDebeTenerAl =>
      'The password must be at least 6 characters long.';

  @override
  String get errorDeAutenticacion => 'Authentication error.';

  @override
  String get pausar => 'Pause';

  @override
  String get reproducir => 'Play';

  @override
  String noSePudoReproducir(Object error) {
    return 'Could not play: $error';
  }

  @override
  String get bajandoElVolumen => 'Fading out...';

  @override
  String fadeOutS(Object segundos) {
    return 'Fade out ($segundos s)';
  }

  @override
  String get detener => 'Stop';

  @override
  String get modoClaroOscuroParaEl =>
      'Light/dark mode (for the rest of the app)';

  @override
  String get colorDeLaApp => 'App color';

  @override
  String get comunicacionEnVivoEntreMusicos =>
      'Live communication\nbetween musicians and sound engineers';

  @override
  String get iniciarSesion => 'Sign in';

  @override
  String get crearCuenta => 'Create account';

  @override
  String get entrarComoInvitado => 'Continue as guest';

  @override
  String get tiempoReal => 'Real time';

  @override
  String get sincronizacionInstantanea => 'Instant\nsync';

  @override
  String get urgente => 'Urgent';

  @override
  String get alertasVisualesYSonoras => 'Visual and\naudible alerts';

  @override
  String get multiSala => 'Multi-room';

  @override
  String get manejaVariasBandasYShows => 'Manage several\nbands and shows';

  @override
  String get setlistEnVivo => 'Live setlist';

  @override
  String get listaDeTemasCompartida => 'Shared\nsong list';

  @override
  String get completaEmailYContrasena => 'Enter your email and password.';

  @override
  String get completaTuPerfil => 'Complete your profile';

  @override
  String get tuNombre => 'Your name';

  @override
  String get requerido => 'Required';

  @override
  String get tuRolEjSonidistaGuitarrista =>
      'Your role (e.g. sound engineer, guitarist)';

  @override
  String get guardar => 'Save';

  @override
  String get recuperarContrasena => 'Reset password';

  @override
  String get tuEmail => 'Your email';

  @override
  String get cancelar => 'Cancel';

  @override
  String get enviarEmail => 'Send email';

  @override
  String get teEnviamosUnEmailPara =>
      'We sent you an email to reset your password.';

  @override
  String get tuRolEjSonidistaGuitarrista2 =>
      'Your role (e.g. sound engineer, guitarist, backing vocalist)';

  @override
  String get email => 'Email';

  @override
  String get emailInvalido => 'Invalid email';

  @override
  String get contrasena => 'Password';

  @override
  String get minimo6Caracteres => 'At least 6 characters';

  @override
  String get olvidasteTuContrasena => 'Forgot your password?';

  @override
  String get registrarme => 'SIGN UP';

  @override
  String get iniciarSesion2 => 'SIGN IN';

  @override
  String get yaTenesCuentaIniciarSesion => 'Already have an account? Sign in';

  @override
  String get noTenesCuentaRegistrarme => 'Don’t have an account? Sign up';

  @override
  String get continuarConGoogle => 'Continue with Google';

  @override
  String get oConTuCorreo => 'or with your email';

  @override
  String get continuarSinCuenta => 'Continue without an account';

  @override
  String get cerrarSesionDeCuenta => 'Sign out of your account';

  @override
  String sesion(Object usuario) {
    return 'Signed in as: $usuario';
  }

  @override
  String get crearNuevaSala => 'CREATE NEW ROOM';

  @override
  String get unirmeASala => 'JOIN A ROOM';

  @override
  String get misSalas => 'MY ROOMS';

  @override
  String get misFrases => 'MY PHRASES';

  @override
  String get miRepertorio => 'MY REPERTOIRE';

  @override
  String get misSecuencias => 'MY TRACKS';

  @override
  String get accesoSonidista => 'SOUND ENGINEER ACCESS';

  @override
  String get elegiLaIdentidadVisualDe =>
      'Choose the look of the app. It is saved on this device.';

  @override
  String get marcaAlMenosUnRol => 'Select at least one role.';

  @override
  String errorAlIngresar(Object error) {
    return 'Error signing in: $error';
  }

  @override
  String get configurarSala => 'Room setup';

  @override
  String get tuPinDeSala => 'Your room PIN';

  @override
  String get pinCopiado => 'PIN copied';

  @override
  String get tuNombre2 => 'Your name';

  @override
  String get empezar => 'START';

  @override
  String get unirseASala => 'Join a room';

  @override
  String get codigoDeSala8Caracteres => 'Room code (8 characters)';

  @override
  String get unirme => 'JOIN';

  @override
  String get nombreParaEstaSala => 'Name for this room';

  @override
  String get ejBandaXEnsayoJueves => 'E.g. Band X - Thursday rehearsal';

  @override
  String get misSalas2 => 'My rooms';

  @override
  String get necesitasIniciarSesionParaTener =>
      'You need to sign in to keep a room history.';

  @override
  String get guardarUnHistorialDeVarias =>
      'Keeping a history of several rooms/bands so you can rejoin with one tap is a Pro feature.';

  @override
  String get todaviaNoEntrasteANinguna =>
      'You haven’t joined any room with this account yet.';

  @override
  String get renombrar => 'Rename';

  @override
  String get quitarDelHistorial => 'Remove from history';

  @override
  String get queQueresVerEnLa => 'What do you want to see in the room?';

  @override
  String get seGuardaEnEsteDispositivo =>
      'Saved on this device. At least one must remain.';

  @override
  String urgenteEnviado(Object texto) {
    return 'Urgent request sent!: $texto';
  }

  @override
  String enviado(Object texto) {
    return 'Sent: $texto';
  }

  @override
  String get cerrarSesion => 'Sign out';

  @override
  String get codigoDeSalaCopiado => 'Room code copied';

  @override
  String sala(Object codigoSala) {
    return 'ROOM: $codigoSala';
  }

  @override
  String get pantallaSiempreEncendidaActivado => 'Keep screen on: enabled';

  @override
  String get pantallaSiempreEncendidaDesactivado => 'Keep screen on: disabled';

  @override
  String get elegirQueVerEnLa => 'Choose what to see in the room';

  @override
  String get escribirPedidoPersonalizado => 'Write a custom request...';

  @override
  String get pedidoUrgenteActivado => 'Urgent request: enabled';

  @override
  String get marcarElProximoPedidoComo => 'Mark the next request as urgent';

  @override
  String get misUltimosPedidos => 'MY LATEST REQUESTS';

  @override
  String error(Object error) {
    return 'Error: $error';
  }

  @override
  String get sinPedidosPropios => 'No requests of your own';

  @override
  String eliminandoPedido(Object pedido) {
    return 'Deleting request: \"$pedido\"';
  }

  @override
  String consola(Object respuesta) {
    return 'Console: $respuesta';
  }

  @override
  String get desdeMiBiblioteca => 'From my library';

  @override
  String get buscarEnBibliotecasDeLa => 'Search the room’s libraries';

  @override
  String get necesitasIniciarSesionParaUsar =>
      'You need to sign in to use your library.';

  @override
  String get tuBibliotecaEstaVacia => 'Your library is empty.';

  @override
  String get titulo => 'Title...';

  @override
  String get tonalidad => 'Key...';

  @override
  String get sinResultados => 'No results.';

  @override
  String get noSePudoBuscarIntenta =>
      'Search failed. Please try again in a moment.';

  @override
  String get todaviaNoHayBibliotecasPara =>
      'There are no libraries to search in this room yet.';

  @override
  String de(Object propietario) {
    return 'from $propietario';
  }

  @override
  String get elSetlistEstaVacioNo =>
      'The setlist is empty, there is nothing to export.';

  @override
  String setlistSala(Object codigoSala) {
    return 'Setlist — Room $codigoSala\n\n';
  }

  @override
  String get exportarSetlist => 'Export setlist';

  @override
  String get copiadoAlPortapapeles => 'Copied to the clipboard';

  @override
  String get copiar => 'Copy';

  @override
  String setlistSala2(Object codigoSala) {
    return 'Setlist - Room $codigoSala';
  }

  @override
  String get compartir => 'Share';

  @override
  String get cerrar => 'Close';

  @override
  String agregado(Object titulo) {
    return 'Added: $titulo';
  }

  @override
  String get todaviaNoHayTemasEn => 'There are no songs in the list yet.';

  @override
  String get cambiarEstadoDelTema => 'Change song status';

  @override
  String get pendiente => 'Next';

  @override
  String get pausadoCorteTecnico => 'Pending';

  @override
  String get tocado => 'Finished';

  @override
  String get pausado => 'PENDING';

  @override
  String get proximo => 'NEXT';

  @override
  String subidoPor(Object persona) {
    return 'Uploaded by $persona';
  }

  @override
  String get verCifradoTransponer => 'View chord chart (transpose)';

  @override
  String get exportarCompartirSetlist => 'Export / share setlist';

  @override
  String get agregarCancion => 'Add song';

  @override
  String get necesitasIniciarSesionParaUsar2 =>
      'You need to sign in to use your tracks.';

  @override
  String get noTenesSecuenciasTodaviaSubilas =>
      'You don’t have any tracks yet.\nUpload them from \"My tracks\" in the main menu.';

  @override
  String get buscarSecuencia => 'Search tracks...';

  @override
  String get yaEstaEnLaSala => 'Already in the room';

  @override
  String get elegiLasSecuenciasDeHoy => 'Choose today’s tracks';

  @override
  String cargarALaSala(Object cantidad) {
    return 'ADD $cantidad TO THE ROOM';
  }

  @override
  String noSePudieronCargar(Object error) {
    return 'Could not add them: $error';
  }

  @override
  String get quitarDeLaSala => 'Remove from the room';

  @override
  String quitarDeLasSecuenciasDe(Object titulo) {
    return 'Remove \"$titulo\" from today’s tracks? It stays in the library of whoever uploaded it.';
  }

  @override
  String get quitar => 'Remove';

  @override
  String noSePudoGuardarEl(Object error) {
    return 'Could not save the setting: $error';
  }

  @override
  String get seGuardaParaTodaLa =>
      'Saved for the whole room. Pitch, tempo and volume are changed separately.';

  @override
  String get tono => 'PITCH (SEMITONES)';

  @override
  String get bajarUnSemitono => 'Down one semitone';

  @override
  String get subirUnSemitono => 'Up one semitone';

  @override
  String get elCambioDeTonoPor =>
      'Pitch change only works in the web version for now.';

  @override
  String get tempo => 'TEMPO';

  @override
  String get masLento1 => 'Slower (1%)';

  @override
  String get masRapido1 => 'Faster (1%)';

  @override
  String get volumen => 'VOLUME';

  @override
  String get bajar5 => 'Down 5%';

  @override
  String get subir5 => 'Up 5%';

  @override
  String get restablecerComoSeSubio => 'Reset (as uploaded)';

  @override
  String noSePudieronCargarLas(Object error) {
    return 'Could not load the tracks: $error';
  }

  @override
  String cargadaPor(Object persona) {
    return 'Added by $persona';
  }

  @override
  String get tonoTempoYVolumen => 'Pitch, tempo and volume';

  @override
  String get repetir => 'Repeat';

  @override
  String get todaviaNoHaySecuenciasCargadas =>
      'No tracks have been added for today yet.';

  @override
  String get todaviaNoHaySecuenciasCargadas2 =>
      'No tracks have been added for today yet.\nTap + to pick them from \"My tracks\".';

  @override
  String get cargarSecuenciasDeHoy => 'Add today’s tracks';

  @override
  String get nuevaFrase => 'New phrase';

  @override
  String get textoDeLaFrase => 'Phrase text';

  @override
  String get agregar => 'Add';

  @override
  String get editarFrase => 'Edit phrase';

  @override
  String get misFrases2 => 'My phrases';

  @override
  String get necesitasIniciarSesionParaEditar =>
      'You need to sign in to edit your phrases.';

  @override
  String get todaviaNoTenesFrasesPropias =>
      'You don’t have any phrases of your own yet.';

  @override
  String get cargarFrasesPorDefecto => 'Load default phrases';

  @override
  String get funcionPro => 'Pro feature';

  @override
  String get subirTusPropiasPartiturasCifrados =>
      'Uploading your own scores/chord charts as PDF is part of Sound Check Pro. Activate your Pro account to use this feature.';

  @override
  String get entendido => 'Got it';

  @override
  String errorAlSubir(Object error) {
    return 'Upload error: $error';
  }

  @override
  String get nuevaCancion => 'New song';

  @override
  String get editarCancion => 'Edit song';

  @override
  String get titulo2 => 'Title';

  @override
  String get tonalidadOpcional => 'Key (optional)';

  @override
  String get cifradoEnTextoOpcionalPara =>
      'Chord chart as text (optional, for transposing)';

  @override
  String get pegaLosAcordesAcaEj =>
      'Paste the chords here. E.g. [C]Amazing [G]grace...';

  @override
  String get regenerarCifrados => 'Rebuild chord charts';

  @override
  String get seVaAVolverA =>
      'Every PDF in your library will be read again to rebuild the chord chart with the chords placed as in the original PDF.\n\nThis replaces the chord chart text saved in each song (including anything you edited by hand). Songs whose PDF has no selectable text are left untouched.';

  @override
  String get regenerar => 'Rebuild';

  @override
  String get preparando => 'Preparing...';

  @override
  String procesandoDe(Object hechas, Object total) {
    return 'Processing $hechas of $total...';
  }

  @override
  String actualizadas(Object cantidad) {
    return '$cantidad updated';
  }

  @override
  String sinTextoEnElPdf(Object cantidad) {
    return '$cantidad with no text in the PDF';
  }

  @override
  String conError(Object cantidad) {
    return '$cantidad with errors';
  }

  @override
  String cifrados(Object detalle) {
    return 'Chord charts: $detalle.';
  }

  @override
  String get eliminarCancion => 'Delete song?';

  @override
  String get seBorraDeTuBiblioteca =>
      'It is removed from your library. If it is in the setlist of a room, it will stop opening.';

  @override
  String get eliminar => 'Delete';

  @override
  String get miRepertorio2 => 'My repertoire';

  @override
  String get regenerarCifradosDesdeLosPdf =>
      'Rebuild chord charts from the PDFs';

  @override
  String get necesitasIniciarSesionParaTener2 =>
      'You need to sign in to have a library.';

  @override
  String get subirTusPropiasPartiturasEs =>
      'Uploading your own scores is a Pro feature.';

  @override
  String get masInfo => 'More info';

  @override
  String get todaviaNoSubisteNingunaCancion =>
      'You haven’t uploaded any songs yet.';

  @override
  String tonalidad2(Object tonalidad) {
    return 'Key: $tonalidad';
  }

  @override
  String get subirTusPropiasSecuenciasEs =>
      'Uploading your own tracks is part of Sound Check Pro. Activate your Pro account to use this feature.';

  @override
  String get archivoDemasiadoGrande => 'File too large';

  @override
  String get archivosDemasiadoGrandes => 'Files too large';

  @override
  String elMaximoPorArchivoEs(Object lista, Object limite) {
    return '$lista\n\nThe maximum per file is $limite. Convert it to MP3 (at 192 kbps a whole song takes about 6-9 MB) and upload it again, or upload it from the web version, which converts it automatically.';
  }

  @override
  String convirtiendoAMp3(Object contador) {
    return 'Converting to MP3$contador';
  }

  @override
  String convirtiendoAMp32(Object porcentaje, Object contador) {
    return 'Converting to MP3 $porcentaje%$contador';
  }

  @override
  String subiendo(Object contador) {
    return 'Uploading$contador';
  }

  @override
  String get secuenciasSubidas => 'Tracks uploaded';

  @override
  String get algunasSecuenciasNoSeSubieron => 'Some tracks were not uploaded';

  @override
  String seConvirtieronAMp3Porque(Object limite, Object lista) {
    return 'These were converted to MP3 so they stay under $limite and 192 kbps:\n$lista';
  }

  @override
  String noSePudieronSubir(Object lista) {
    return 'Could not upload:\n$lista';
  }

  @override
  String get renombrarSecuencia => 'Rename track';

  @override
  String get eliminarSecuencia => 'Delete track';

  @override
  String eliminarDeTuBiblioteca(Object titulo) {
    return 'Delete \"$titulo\" from your library?';
  }

  @override
  String get misSecuencias2 => 'My tracks';

  @override
  String get necesitasIniciarSesionParaTener3 =>
      'You need to sign in to have tracks.';

  @override
  String errorAlCargar(Object error) {
    return 'Error loading: $error';
  }

  @override
  String get todaviaNoSubisteSecuenciasToca =>
      'You haven’t uploaded any tracks yet.\nTap the button below to upload your audio tracks (MP3, WAV, M4A...).';

  @override
  String get subirSecuencias => 'Upload tracks';

  @override
  String get restablecerTonoOriginal => 'Reset to original pitch';

  @override
  String get sincronizadoConTodaLaSala =>
      'Synced with the whole room (tap to unsync)';

  @override
  String get desincronizadoCambiosSoloLocalesToca =>
      'Not synced — changes are local only (tap to sync again)';

  @override
  String noSePudoCargarEl(Object error) {
    return 'Could not load the PDF.\n$error';
  }

  @override
  String errorAlIngresarAlPanel(Object error) {
    return 'Error entering the panel: $error';
  }

  @override
  String get accesoSonidista2 => 'Sound engineer access';

  @override
  String get pinDeSalaOCrear => 'Room PIN or Create room';

  @override
  String get accederAlPanel => 'ENTER THE PANEL';

  @override
  String tuRespuesta(Object respuesta) {
    return 'Your reply: $respuesta';
  }

  @override
  String get responderPrivado => 'Reply privately';

  @override
  String responderA(Object musico) {
    return 'Reply to $musico';
  }

  @override
  String pedido(Object pedido) {
    return 'Request: \"$pedido\"';
  }

  @override
  String get escribirRespuestaPrivada => 'Write a private reply...';

  @override
  String get enviar => 'Send';

  @override
  String consola2(Object codigoSala) {
    return 'Console: $codigoSala';
  }

  @override
  String get borrarTodo => 'Delete everything?';

  @override
  String get no => 'No';

  @override
  String get si => 'Yes';

  @override
  String get agrupadoPorRolActivado => 'Grouped by role: enabled';

  @override
  String get verAgrupadoPorRol => 'View grouped by role';

  @override
  String errorDeConexion(Object error) {
    return 'Connection error: $error';
  }

  @override
  String get esperandoPedidos => 'Waiting for requests...';

  @override
  String get todaviaNoAtendisteNingunPedido =>
      'You haven’t handled any request yet';

  @override
  String get nombreApp => 'Sound Check Pro';

  @override
  String get rolMusico => 'Musician';

  @override
  String get rolCantante => 'Singer';

  @override
  String get rolSonidista => 'Sound engineer';

  @override
  String get rolOtro => 'Other';

  @override
  String rolesYUltimo(String lista, String ultimo) {
    return '$lista and $ultimo';
  }

  @override
  String get paletaEscenarioNombre => 'Stage';

  @override
  String get paletaEscenarioTag => 'Cyan and violet neon';

  @override
  String get paletaConsolaNombre => 'Console';

  @override
  String get paletaConsolaTag => 'Violet, refined';

  @override
  String get paletaPlacaNombre => 'Plate';

  @override
  String get paletaPlacaTag => 'Graphite + VU amber';

  @override
  String get paletaWashNombre => 'Wash';

  @override
  String get paletaWashTag => 'Stage-light teal';

  @override
  String get paletaLuzDeTrabajoNombre => 'Work light';

  @override
  String get paletaLuzDeTrabajoTag => 'Maximum contrast';

  @override
  String get paletaCamarinNombre => 'Dressing room';

  @override
  String get paletaCamarinTag => 'Soft pastel pink';

  @override
  String get paletaManzanaNombre => 'Apple';

  @override
  String get paletaManzanaTag => 'Fresh apple green';

  @override
  String agregarNCanciones(int n) {
    return 'Add ($n)';
  }

  @override
  String get yaEstaEnElSetlist => 'Already in the setlist';

  @override
  String yaEstaEnElSetlistEnTono(String tono) {
    return 'Already in the setlist in $tono';
  }

  @override
  String get editarCifrado => 'Edit chords';

  @override
  String get editorCifradoAyuda =>
      'Drag a chord to move it and tap to fix it. Tap an empty spot above the lyrics to add one. You edit in the original key.';

  @override
  String get acordeHint => 'Chord (e.g. Am7)';

  @override
  String get editarLetra => 'Edit lyrics';

  @override
  String get agregarLineaDebajo => 'Add line below';

  @override
  String get agregarNotaOSeccion => 'Add note or section';

  @override
  String get borrarLinea => 'Delete line';

  @override
  String get borrarAcorde => 'Delete chord';

  @override
  String get descartarCambiosPregunta => 'Discard changes?';

  @override
  String get descartar => 'Discard';

  @override
  String get seguirEditando => 'Keep editing';

  @override
  String get cifradoGuardado => 'Chords saved';

  @override
  String get textoDeLaLinea => 'Line text';

  @override
  String get avisoCambioParaTodos =>
      'Everyone in the room will see this change.';

  @override
  String get volverAlOriginal => 'Restore original';

  @override
  String get volverAlOriginalPregunta =>
      'Restore the original chords from the PDF? Your edits in the editor will be lost.';

  @override
  String get noSePudoLeerElPdf => 'Couldn’t read the text from the PDF.';

  @override
  String get pestanaFrases => 'Phrases';

  @override
  String get pestanaFuentes => 'Sources';

  @override
  String get nombreDeLaFuenteHint => 'E.g. Violin';

  @override
  String get nuevaFuente => 'New source';

  @override
  String get editarFuente => 'Edit source';

  @override
  String maximoDeFuentes(int n) {
    return 'You can have up to $n sources.';
  }

  @override
  String get restablecerFuentes => 'Reset';

  @override
  String get restablecerFuentesPregunta =>
      'Go back to the default sources? The ones you made will be lost.';

  @override
  String get fuentesAyuda =>
      'These are the More and Less buttons in Requests. Press and hold to reorder.';

  @override
  String get frasesAyuda =>
      'These are the phrase buttons in Requests. Press and hold to reorder.';

  @override
  String get verificaTuCorreo => 'Verify your email';

  @override
  String verificaTuCorreoDetalle(String correo) {
    return 'To see the schedules you were added to, you need to verify $correo. Open the email we sent you, tap the link, and come back here.';
  }

  @override
  String get yaLoVerifique => 'I verified it';

  @override
  String get reenviarCorreo => 'Resend email';

  @override
  String correoDeVerificacionEnviado(String correo) {
    return 'We sent an email to $correo. Check your spam folder too.';
  }

  @override
  String get correoTodaviaSinVerificar =>
      'It isn’t verified yet. Open the link in the email and try again.';

  @override
  String get accesosArrastrarAyuda =>
      'Press and hold a button and drag it: to reorder it, or to move it from the home screen to the ☰ menu and back.';

  @override
  String get accesosInicioVacio =>
      'No buttons left on the home screen. Drag one here.';

  @override
  String get cronoSoloParticipantes => 'Only those taking part';

  @override
  String get cronoSoloParticipantesAyuda =>
      'Everyone else sees there is a meeting that day, but can’t open it.';

  @override
  String get cronoMesSoloParticipantes => 'Month only for those listed';

  @override
  String get cronoFechaSoloParticipantes =>
      'Only for people taking part on this date.';

  @override
  String get cronoMesSoloParticipantesAyuda =>
      'Anyone listed on a date this month sees the whole month; anyone not listed sees the month but can’t open it.';

  @override
  String get cronoMesBloqueado =>
      'This month is only for those listed in the schedule';

  @override
  String get atras => 'Back';

  @override
  String get invertirColores => 'Invert colors';

  @override
  String get consolaTeRespondio => 'Console · replied to you';

  @override
  String cancionesAgregadas(int n) {
    return '$n songs added';
  }

  @override
  String get pestanaPedidos => 'Requests';

  @override
  String get pestanaHistorial => 'History';

  @override
  String get pestanaSetlist => 'Setlist';

  @override
  String get pestanaSecuencias => 'Tracks';

  @override
  String get fraseVolumenRetorno => 'Monitor volume';

  @override
  String get fraseVolumenAl2 => 'Volume to 2';

  @override
  String get fraseVolumenAl3 => 'Volume to 3';

  @override
  String get fraseVolumenAl4 => 'Volume to 4';

  @override
  String get fraseVolumenGuitarra => 'Guitar volume';

  @override
  String get fraseVolumenTeclado => 'Keys volume';

  @override
  String get fraseVolumenTalkback => 'Talkback volume';

  @override
  String get fraseVolumenPista => 'Backing track volume';

  @override
  String get fraseVolumenClick => 'Click volume';

  @override
  String get fraseVolumenCoordinador => 'Coordinator volume';

  @override
  String get fraseVolumenGeneral => 'Master volume';

  @override
  String get fraseListo => 'Done';

  @override
  String get tonoOriginal => 'Original';

  @override
  String semitonosConSigno(String signo, int cantidad) {
    String _temp0 = intl.Intl.pluralLogic(
      cantidad,
      locale: localeName,
      other: '$signo$cantidad semitones',
      one: '$signo$cantidad semitone',
    );
    return '$_temp0';
  }

  @override
  String ajusteTono(String valor) {
    return 'Pitch $valor';
  }

  @override
  String ajusteTempo(int valor) {
    return 'Tempo $valor%';
  }

  @override
  String ajusteVolumen(int valor) {
    return 'Vol $valor%';
  }

  @override
  String secuenciasParaHoy(int cantidad) {
    String _temp0 = intl.Intl.pluralLogic(
      cantidad,
      locale: localeName,
      other: '$cantidad tracks for today',
      one: '1 track for today',
    );
    return '$_temp0';
  }

  @override
  String get idioma => 'Language';

  @override
  String get idiomaDescripcion =>
      'Choose the app language. It is saved on this device.';

  @override
  String get escribiTuRol => 'Enter your role.';

  @override
  String get configuracion => 'Settings';

  @override
  String get colores => 'Colors';

  @override
  String get escribiTuNombre => 'Enter your name.';

  @override
  String get escribiElPin => 'Enter the room PIN.';

  @override
  String get pinDe8Caracteres => 'The code has 8 characters.';

  @override
  String get errorSinConexion =>
      'No connection. Check your internet and try again.';

  @override
  String get errorSinPermiso => 'You don’t have permission to do this.';

  @override
  String get errorGenerico => 'Something went wrong. Please try again.';

  @override
  String get reintentar => 'Retry';

  @override
  String get deshacer => 'Undo';

  @override
  String get pedidoEliminado => 'Request deleted';

  @override
  String get marcarAtendido => 'Mark as handled';

  @override
  String get salirDeLaSala => 'Leave the room';

  @override
  String get salirDeLaSalaPregunta => 'Leave the room?';

  @override
  String get salirDeLaSalaDetalle => 'To come back you’ll need the room code.';

  @override
  String get salir => 'Leave';

  @override
  String get fraseMasVolumen => 'More volume';

  @override
  String get fraseMenosVolumen => 'Less volume';

  @override
  String get borrarBusqueda => 'Clear search';

  @override
  String get borrarTodosLosPedidos => 'Delete all requests';

  @override
  String get entrarComoSonidistaPregunta => 'Enter as sound engineer?';

  @override
  String get entrarComoSonidistaDetalle =>
      'Your role mentions sound. You can enter the sound engineer panel or the requests screen.';

  @override
  String get panelDelSonidista => 'Sound engineer panel';

  @override
  String get pantallaDePedidos => 'Requests screen';

  @override
  String get pedidoYaNoExiste => 'That request no longer exists.';

  @override
  String get noHayAcordesParaTransponer => 'No chords found to transpose.';

  @override
  String ajustadoPor(String persona) {
    return 'Adjusted by $persona';
  }

  @override
  String get sinConexionAviso =>
      'No connection. Requests will be sent when the network is back.';

  @override
  String get pedidoPendienteSinConexion =>
      'No connection: the request will be sent when the network is back. Don’t close the app.';

  @override
  String get noSePudoEnviarPedido => 'The request could not be sent.';

  @override
  String versionApp(String version) {
    return 'Version $version';
  }

  @override
  String get compartirEnlaceSala => 'Share room link';

  @override
  String enlaceSalaTexto(String enlace) {
    return 'Join my room in Sound Check Pro: $enlace';
  }

  @override
  String get salaQuitadaDelHistorial => 'Room removed from history';

  @override
  String get eliminarCuenta => 'Delete my account';

  @override
  String get eliminarCuentaExplicacion =>
      'Your account, profile, phrases, repertoire and sequences (including the files you uploaded) and your room history will be permanently deleted. This cannot be undone. Requests and rooms shared with other people are not deleted.';

  @override
  String get eliminarCuentaContrasena => 'Current password (to confirm)';

  @override
  String get eliminarDefinitivamente => 'Delete permanently';

  @override
  String get eliminarCuentaPregunta => 'Delete your account forever?';

  @override
  String get eliminandoCuenta => 'Deleting your account…';

  @override
  String get cuentaEliminada => 'Your account and data were deleted';

  @override
  String get noSePudoEliminarCuenta =>
      'The account could not be deleted. Check your connection and try again.';

  @override
  String get alertas => 'Request alerts';

  @override
  String get alertasExplicacion =>
      'How the console alerts you when a request arrives. Urgent ones sound twice, vibrate harder and flash red.';

  @override
  String get alertaSonido => 'Sound';

  @override
  String get alertaVolumen => 'Alert volume';

  @override
  String get alertaVibracion => 'Vibration';

  @override
  String get alertaDestello => 'Red flash on urgent';

  @override
  String get probarAlerta => 'Test alert';

  @override
  String get probarAlertaUrgente => 'Test urgent alert';

  @override
  String get respuestasRapidas => 'Quick replies';

  @override
  String get respRapidaYaEsta => 'Done';

  @override
  String get respRapidaUnMomento => 'One moment';

  @override
  String get respRapidaLoVeo => 'On it';

  @override
  String get respRapidaNoPuedoAhora => 'Can’t right now';

  @override
  String get respRapidaRevisaCable => 'Check your cable';

  @override
  String get pedidoEnviado => 'Sent';

  @override
  String get pedidoVisto => 'Seen by the sound engineer';

  @override
  String get pedidoAtendido => 'Done';

  @override
  String get masOpciones => 'More options';

  @override
  String get modoShow => 'Show mode (lock screen)';

  @override
  String get modoShowDesbloquear => 'Press and hold the lock to unlock';

  @override
  String get alertas2 => 'Alerts';

  @override
  String listosSinConexion(int listos, int total) {
    return 'Offline: $listos of $total songs ready';
  }

  @override
  String get aceptarYSubir => 'Accept';

  @override
  String get omitirEste => 'Skip this one';

  @override
  String get cancelarTodos => 'Cancel all';

  @override
  String get subiendoArchivo => 'Uploading…';

  @override
  String progresoCola(int actual, int total) {
    return '$actual of $total';
  }

  @override
  String resumenSubidos(int cantidad) {
    String _temp0 = intl.Intl.pluralLogic(
      cantidad,
      locale: localeName,
      other: '$cantidad uploaded',
      one: '1 uploaded',
    );
    return '$_temp0';
  }

  @override
  String resumenOmitidos(int cantidad) {
    String _temp0 = intl.Intl.pluralLogic(
      cantidad,
      locale: localeName,
      other: '$cantidad skipped',
      one: '1 skipped',
    );
    return '$_temp0';
  }

  @override
  String resumenSinProcesar(int cantidad) {
    String _temp0 = intl.Intl.pluralLogic(
      cantidad,
      locale: localeName,
      other: '$cantidad not processed',
      one: '1 not processed',
    );
    return '$_temp0';
  }

  @override
  String cantidadCanciones(int cantidad) {
    String _temp0 = intl.Intl.pluralLogic(
      cantidad,
      locale: localeName,
      other: '$cantidad songs',
      one: '1 song',
    );
    return '$_temp0';
  }

  @override
  String noSeEncontraronCanciones(String busqueda) {
    return 'No songs found for “$busqueda”';
  }

  @override
  String get volverAlVisor => 'Back to the song';

  @override
  String archivoPesaMasDelMaximo(Object tamano, Object maximo) {
    return 'The file is $tamano and the maximum is $maximo. Try a lighter version.';
  }

  @override
  String espacioInsuficiente(Object usado, Object cuota) {
    return 'Not enough space: you are using $usado of $cuota. Delete songs or sequences to free up room.';
  }

  @override
  String get compartirSalaTitulo => 'Share room';

  @override
  String get compartirSalaAyuda =>
      'Scan the code with your phone camera to join, or share the link.';

  @override
  String corregirAcordes(int cantidad, String ejemplos) {
    String _temp0 = intl.Intl.pluralLogic(
      cantidad,
      locale: localeName,
      other: 'Fix $cantidad misspelled chords',
      one: 'Fix 1 misspelled chord',
    );
    return '$_temp0 ($ejemplos)';
  }

  @override
  String get exportarChordPro => 'Export repertoire (ChordPro)';

  @override
  String get exportarCopia => 'Save backup copy';

  @override
  String get importarTexto => 'Import songs from text';

  @override
  String get nadaParaExportar => 'There are no songs with chords to export';

  @override
  String get importarSinCanciones => 'No songs were found in the files';

  @override
  String importarArchivoMal(String archivo) {
    return 'Could not read $archivo';
  }

  @override
  String get comoFunciona => 'How it works';

  @override
  String get vacioRepertorioTitulo => 'Your repertoire is empty';

  @override
  String get vacioRepertorioAyuda =>
      'Upload your lyric and chord PDFs, or import songs from a text file using the menu above.';

  @override
  String get subirUnPdf => 'Upload a PDF';

  @override
  String get vacioSetlistTitulo => 'There are no songs in the list yet';

  @override
  String get vacioSetlistAyuda =>
      'Tap + to add songs from your repertoire or the room libraries.';

  @override
  String get vacioSalasTitulo => 'You have not joined any room yet';

  @override
  String get vacioSalasAyuda =>
      'When you join a room it will show up here so you can get back quickly.';

  @override
  String get instalarApp => 'Install on your phone';

  @override
  String get instalarAppTitulo => 'Install the app';

  @override
  String get instalarIphone =>
      'iPhone: open this page in Safari, tap Share and choose \"Add to Home Screen\".';

  @override
  String get instalarAndroid =>
      'Android: in Chrome tap the ⋮ menu and choose \"Install app\" or \"Add to Home screen\".';

  @override
  String get autoDesplazamiento => 'Auto-scroll';

  @override
  String get velocidadLenta => 'Slow';

  @override
  String get velocidadNormal => 'Normal';

  @override
  String get velocidadRapida => 'Fast';

  @override
  String comprimiendoAudio(Object contador) {
    return 'Compressing audio$contador';
  }

  @override
  String comprimiendoAudio2(Object porcentaje, Object contador) {
    return 'Compressing audio $porcentaje%$contador';
  }

  @override
  String seComprimieronAudios(Object lista) {
    return 'Compressed to save space (AAC, up to 128 kbps):\n$lista';
  }

  @override
  String get audioNoSoportado =>
      'This audio could not be read. Try an MP3 or a 16-bit WAV.';

  @override
  String audioMuyLargo(Object limite) {
    return 'This audio is too long to fit in $limite. Try a shorter one or split it into parts.';
  }

  @override
  String archivoCompartidoIlegible(Object nombre) {
    return '\"$nombre\" could not be read or is larger than 12 MB.';
  }

  @override
  String get soloAppPaga => 'Paid app only';

  @override
  String get planPro => 'Pro plan';

  @override
  String get planProSubtitulo => 'More tools for your band';

  @override
  String get planProRepertorio =>
      'My repertoire with no limit: the free version allows up to 4 PDFs.';

  @override
  String get planProSecuencias =>
      'My tracks with no limit: the free version allows up to 3 audio tracks.';

  @override
  String get planProTono =>
      'Raise and lower the key of chord sheets and tracks; everyone in the room sees and hears it.';

  @override
  String get planProPrecio => 'Price: coming soon';

  @override
  String get planProTuPlanPro => 'Your plan: Pro';

  @override
  String get planProTuPlanGratis => 'Your plan: free';

  @override
  String get planProSiempreGratis =>
      'Always free: create and join rooms, send and receive requests, the setlist and your phrases.';

  @override
  String get accesosInicioTitulo => 'Home screen';

  @override
  String get accesosInicioSoloPro => 'Available with the Pro version.';

  @override
  String get proGratisTitulo => 'Free Pro';

  @override
  String get proGratisAyuda =>
      'People with these emails get Pro for free. They must sign in to the app with that same (verified) email.';

  @override
  String get proGratisMail => 'Email';

  @override
  String get proGratisNota => 'Note (optional)';

  @override
  String get proGratisMailInvalido => 'That email does not look valid.';

  @override
  String get proGratisAgregado => 'Added.';

  @override
  String get proGratisQuitado => 'Removed.';

  @override
  String get proGratisQuitarTitulo => 'Remove free Pro from this email?';

  @override
  String get proGratisVacio => 'You have not added anyone yet.';

  @override
  String get planProEspacio => 'More space for your files: 2 GB per account.';

  @override
  String limiteGratisPdfs(int n) {
    return 'The free version lets you keep up to $n PDFs. With Pro, no limit.';
  }

  @override
  String limiteGratisSecuencias(int n) {
    return 'The free version lets you keep up to $n tracks. With Pro, no limit.';
  }

  @override
  String limiteGratisSubidos(int n) {
    return 'Because of the free version limit, only the first $n are uploaded.';
  }

  @override
  String get fueraDelCupoGratis =>
      'Outside the free version allowance. It stays saved and comes back with Pro.';

  @override
  String get tonoSoloPro => 'Changing the key is a Pro feature.';

  @override
  String misSalasLimiteGratis(int n) {
    return 'The free version keeps your last $n rooms. With Pro, all of them.';
  }

  @override
  String get planProSalas =>
      'My rooms without limit: the free version keeps the last 2.';

  @override
  String get salaYaNoExiste =>
      'That room no longer exists: it was deleted after a long time without activity.';

  @override
  String get escanearQr => 'Scan QR';

  @override
  String get escanearQrAyuda => 'Point the camera at the room’s QR code.';

  @override
  String get qrNoEsDeSala => 'That QR is not a Sound Check Pro room.';

  @override
  String get camaraNoDisponible =>
      'The camera could not be used. Check the permission or type the code.';

  @override
  String get notaDeSonido => 'Sound note';

  @override
  String get notaDeSonidoHint => 'E.g. bring up the guitar in the solo';

  @override
  String get temaActualTitulo => 'Current song';

  @override
  String temaSiguiente(String titulo) {
    return 'Next: $titulo';
  }

  @override
  String get eliminarTodoRepertorio => 'Delete the whole repertoire';

  @override
  String get eliminarTodoPregunta => 'Delete all the songs in your repertoire?';

  @override
  String get eliminarTodoAviso =>
      'The PDF files are deleted too. This can’t be undone.';

  @override
  String eliminarTodoHecho(int n) {
    return '$n songs deleted';
  }

  @override
  String get eliminarTodoNada => 'There were no songs to delete';

  @override
  String get eliminarTodasSecuencias => 'Delete all my tracks';

  @override
  String get eliminarTodasSecuenciasPregunta => 'Delete all your tracks?';

  @override
  String get eliminarTodasSecuenciasAviso =>
      'The audio files are deleted too. This can’t be undone.';

  @override
  String eliminarTodasSecuenciasHecho(int n) {
    return '$n tracks deleted';
  }

  @override
  String get eliminarTodasSecuenciasNada => 'There were no tracks to delete';

  @override
  String get seGuardaEnTuBiblioteca =>
      'Saved in your library and used when you play it here.';

  @override
  String get fraseSubimeRetorno => 'Turn up my monitor';

  @override
  String get fraseBajameRetorno => 'Turn down my monitor';

  @override
  String get fraseNoMeEscucho => 'I can’t hear myself';

  @override
  String get fraseHayAcople => 'Feedback!';

  @override
  String get fraseHayZumbido => 'There’s a buzz';

  @override
  String get fraseMasVoz => 'More vocals';

  @override
  String get fraseMenosVoz => 'Less vocals';

  @override
  String get fraseMasReverb => 'More reverb';

  @override
  String get fraseMenosReverb => 'Less reverb';

  @override
  String get fraseMicSinSonido => 'Mic has no sound';

  @override
  String get fuenteVolumen => 'volume';

  @override
  String get fuenteRetorno => 'monitor';

  @override
  String get fuenteVoz => 'vocals';

  @override
  String get fuenteGuitarra => 'guitar';

  @override
  String get fuenteTeclado => 'keys';

  @override
  String get fuenteBajo => 'bass';

  @override
  String get fuenteBateria => 'drums';

  @override
  String get fuentePista => 'track';

  @override
  String get fuenteClick => 'click';

  @override
  String get fuenteReverb => 'reverb';

  @override
  String get modoMas => 'More';

  @override
  String get modoMenos => 'Less';

  @override
  String pedirMas(String fuente) {
    return 'More $fuente';
  }

  @override
  String pedirMenos(String fuente) {
    return 'Less $fuente';
  }

  @override
  String get planProLanzamiento =>
      'Free during the launch: everything is open to everyone, without the limits below. Later, those limits will apply to the free version.';

  @override
  String get politicaDePrivacidad => 'Privacy policy';

  @override
  String get noSePudoAbrirElEnlace => 'The link could not be opened';

  @override
  String get cronograma => 'Schedule';

  @override
  String get cronoCrearGrupo => 'Create group';

  @override
  String get cronoNombreGrupo => 'Group name';

  @override
  String get cronoPlantilla => 'Start from a template';

  @override
  String get cronoPlantillaAyuda =>
      'The template only sets the starting columns: you can change them all later.';

  @override
  String get cronoPlantillaBanda => 'Band with mixing desk';

  @override
  String get cronoPlantillaIglesia => 'Church';

  @override
  String get cronoPlantillaEquipo => 'Simple team';

  @override
  String get cronoPlantillaBlanco => 'Blank';

  @override
  String get acercaDe => 'About';

  @override
  String get acercaNovedades => 'What’s new';

  @override
  String get acercaNovedadesSub => 'What changed in this version';

  @override
  String get acercaReportar => 'Report a problem';

  @override
  String get acercaReportarSub =>
      'Opens your email with the version and device';

  @override
  String get acercaSoporte => 'Support contact';

  @override
  String get acercaSoporteSub => 'Write to us with your questions';

  @override
  String get acercaReporteAsunto => 'Problem in Sound Check Pro';

  @override
  String get acercaReporteIntro => 'Tell us what happened:';

  @override
  String get acercaReporteTecnico => 'Technical details (don’t delete):';

  @override
  String get acercaNovedadesTexto =>
      '• Schedule: invite members with a link or QR code and approve them, no typing of emails.\n• Automatic rooms for each date: turn them on in the schedule settings.\n• “My upcoming dates” in My rooms.\n• Security improvements.';

  @override
  String get ejemploTitulo => 'Example room';

  @override
  String get ejemploTarjetaSub => 'Practice without a room: nothing is sent';

  @override
  String get ejemploAviso =>
      'This is practice: nothing is sent to anyone. Tap the buttons like a musician would.';

  @override
  String get ejemploPaso1 => 'Step 1 of 3: tap More or Less';

  @override
  String get ejemploPaso2 => 'Step 2 of 3: choose what to change';

  @override
  String get ejemploPaso3 => 'Step 3 of 3: see how the sound engineer replies';

  @override
  String get ejemploRespuesta => 'Console: Done, on it (simulated)';

  @override
  String get ejemploFin =>
      'That’s it! Requests in a real room work just like this.';

  @override
  String get ejemploBotonReal => 'Join a real room';

  @override
  String get ejemploRepetir => 'Try again';

  @override
  String get estadTitulo => 'Help improve the app';

  @override
  String get estadSub =>
      'Send anonymous usage statistics. No names, emails or content.';

  @override
  String get estadQueSeEnvia => 'What is sent';

  @override
  String get estadDetalle =>
      'We only count that a feature was used: creating a room, joining a room, sending a request, opening the schedule or practicing in the example room. Google Analytics also records general technical data, such as phone model, language and approximate country. Names, emails, room codes and what you type are never sent, and the advertising ID is not used. You can turn it off any time.';

  @override
  String get estadPreguntaTitulo => 'Help us improve?';

  @override
  String get estadPreguntaTexto =>
      'We can anonymously measure which screens are used so we know what to fix first. No names, emails or anything you type is sent. You can change this any time in Settings.';

  @override
  String get estadNo => 'No, thanks';

  @override
  String get estadSi => 'Yes, help';

  @override
  String get consolaMensaje => 'Console · message';

  @override
  String get sinConexionAvisoConsola =>
      'No connection: requests may not be reaching you. Check your internet.';

  @override
  String get escenarioPestana => 'Stage';

  @override
  String get escenarioNombreDefecto => 'Room stage';

  @override
  String get escenarioNombre => 'Stage name';

  @override
  String get escenarioVacio =>
      'There is no stage plot in this room yet. Create it so the sound engineer can see how the band is set up.';

  @override
  String get escenarioNecesitaCuenta =>
      'There is no stage plot in this room yet. You need a registered account to create it.';

  @override
  String get escenarioCrear => 'Create stage';

  @override
  String get escenarioErrorCarga => 'Couldn’t load the stage.';

  @override
  String get escenarioGuardado => 'Saved';

  @override
  String get escenarioPendiente => 'Unsaved changes';

  @override
  String get escenarioGuardando => 'Saving…';

  @override
  String get escenarioSinConexion =>
      'No connection: it will save when you’re back online';

  @override
  String get escenarioErrorGuardar => 'Couldn’t save.';

  @override
  String get escenarioConflicto => 'The stage changed on another device.';

  @override
  String get escenarioRecargar => 'Reload';

  @override
  String get escenarioSoloDueno =>
      'Only the person who created the stage can edit it.';

  @override
  String get escenarioPlanoVacio => 'Tap an item below to add it.';

  @override
  String get escenarioTocaUnElemento =>
      'Tap an item on the plot to see its details.';

  @override
  String get escenarioFondo => 'STAGE BACK';

  @override
  String escenarioMaximo(int n) {
    return 'You reached the maximum of $n items.';
  }

  @override
  String escenarioCanalN(int n) {
    return 'Channel $n';
  }

  @override
  String escenarioCanalCorto(int n) {
    return 'Ch $n';
  }

  @override
  String get escenarioEliminar => 'Delete stage';

  @override
  String get escenarioEliminarConfirma =>
      'Delete this room’s stage? This can’t be undone.';

  @override
  String get escenarioElementoNombre => 'Name';

  @override
  String get escenarioElementoIntegrante => 'Member';

  @override
  String get escenarioElementoCanal => 'Channel';

  @override
  String get escenarioElementoConexion => 'Microphone or connection';

  @override
  String get escenarioElementoNotas => 'Notes';

  @override
  String get escenarioElementoEliminar => 'Delete item';

  @override
  String get escenarioTipoVoz => 'Vocals';

  @override
  String get escenarioTipoCoro => 'Backing vocals';

  @override
  String get escenarioTipoGuitarra => 'Guitar';

  @override
  String get escenarioTipoBajo => 'Bass';

  @override
  String get escenarioTipoTeclado => 'Keyboard';

  @override
  String get escenarioTipoBateria => 'Drums';

  @override
  String get escenarioTipoPercusion => 'Percussion';

  @override
  String get escenarioTipoMonitor => 'Floor monitor';

  @override
  String get escenarioTipoOtro => 'Other';

  @override
  String escenarioNElementos(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n items',
      one: '1 item',
    );
    return '$_temp0';
  }

  @override
  String escenarioNSinCanal(int n) {
    return '$n without channel';
  }

  @override
  String get escenarioSinCanal => 'No channel';

  @override
  String get escenarioTodosConCanal => 'All have a channel';

  @override
  String get escenarioVerLista => 'View as list';

  @override
  String get escenarioVerPlano => 'View plot';

  @override
  String escenarioActualizado(String fecha) {
    return 'Updated: $fecha';
  }

  @override
  String get escenarioSinElementos => 'The stage has no items yet.';

  @override
  String get escenarioVistaPlano => 'Plot';

  @override
  String get escenarioVistaEntradas => 'Input List';

  @override
  String get inputVacia =>
      'There are no channels yet. Generate the list from the stage or add channels by hand.';

  @override
  String get inputVaciaConsulta =>
      'The person who created the stage hasn’t built the Input List yet.';

  @override
  String get inputGenerar => 'Generate from the stage';

  @override
  String get inputAgregar => 'Add channel';

  @override
  String inputGeneradas(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n channels added.',
      one: '1 channel added.',
      zero: 'There are no new items to add.',
    );
    return '$_temp0';
  }

  @override
  String inputNCanales(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n channels',
      one: '1 channel',
    );
    return '$_temp0';
  }

  @override
  String inputNRepetidos(int n) {
    return '$n with a repeated number';
  }

  @override
  String inputNIncompletos(int n) {
    return '$n incomplete';
  }

  @override
  String inputNSinElemento(int n) {
    return '$n without a stage item';
  }

  @override
  String get inputTodoBien => 'All complete';

  @override
  String get inputCampoFuente => 'Source';

  @override
  String get inputCampoMicrofono => 'Microphone';

  @override
  String get inputCampoDI => 'Direct box (DI)';

  @override
  String get inputCampoSoporte => 'Stand';

  @override
  String get inputNotaSonido => 'Sound note';

  @override
  String get inputNotaSonidoAyuda =>
      'Anyone in the room can leave a note for the stage owner.';

  @override
  String get inputSoporteNinguno => 'None';

  @override
  String get inputSoportePieAlto => 'Tall stand';

  @override
  String get inputSoportePieBajo => 'Short stand';

  @override
  String get inputSoporteBoom => 'Boom stand';

  @override
  String get inputSoporteClip => 'Clip';

  @override
  String get inputSubir => 'Move up';

  @override
  String get inputBajar => 'Move down';

  @override
  String get inputEliminar => 'Delete channel';

  @override
  String inputMaximo(int n) {
    return 'You reached the maximum of $n channels.';
  }

  @override
  String get inputRepetido => 'Repeated number';

  @override
  String get inputIncompleto => 'Missing microphone or DI';

  @override
  String get inputSinElemento => 'No stage item';

  @override
  String get inputNuevoCanal => 'New channel';

  @override
  String get inputFuenteBombo => 'Kick';

  @override
  String get inputFuenteCaja => 'Snare';

  @override
  String inputFuenteTom(int n) {
    return 'Tom $n';
  }

  @override
  String get inputFuenteOverheadL => 'Overhead L';

  @override
  String get inputFuenteOverheadR => 'Overhead R';

  @override
  String inputFuenteIzq(String nombre) {
    return '$nombre L';
  }

  @override
  String inputFuenteDer(String nombre) {
    return '$nombre R';
  }

  @override
  String get inputTocaUnCanal => 'Tap a channel to see its details.';

  @override
  String get riderBoton => 'Rider PDF';

  @override
  String get riderTitulo => 'Technical rider';

  @override
  String get riderPlano => 'Stage plot';

  @override
  String get riderIntegrantes => 'Members and instruments';

  @override
  String get riderObservaciones => 'Notes';

  @override
  String get riderPublico => 'Audience';

  @override
  String get riderSinDatos => 'No data yet.';

  @override
  String get riderColElemento => 'Element';

  @override
  String get riderColIntegrante => 'Member';

  @override
  String get riderColConexion => 'Connection';

  @override
  String get riderColNotas => 'Notes';

  @override
  String get riderColCanal => 'Channel';

  @override
  String get riderColFuente => 'Source';

  @override
  String get riderColMicrofono => 'Microphone';

  @override
  String get riderColSoporte => 'Stand';

  @override
  String riderGeneradoCon(String fecha) {
    return 'Made with Sound Check Pro · $fecha';
  }

  @override
  String riderPagina(int n, int total) {
    return 'Page $n of $total';
  }

  @override
  String get riderCompartir => 'Share';

  @override
  String get riderGenerando => 'Building the PDF…';

  @override
  String get riderError => 'Couldn\'t build the PDF. Try again.';

  @override
  String get riderErrorCompartir => 'Couldn\'t share the PDF.';

  @override
  String get riderObsCampo => 'Rider notes';

  @override
  String get riderObsAyuda =>
      'They appear in the PDF. Don\'t add phone numbers or emails.';

  @override
  String get monitoreoBoton => 'Monitoring';

  @override
  String get monitoreoAviso =>
      'These are preferences and requests for the sound engineer: the app does not control the real volume of any console.';

  @override
  String get monitoreoMio => 'My monitor';

  @override
  String get monitoreoNombre => 'My name';

  @override
  String get monitoreoCual => 'Monitor';

  @override
  String get monitoreoSinAsignar => 'Not assigned';

  @override
  String monitoreoMonitorN(int n) {
    return 'Monitor $n';
  }

  @override
  String get monitoreoQueQuiero => 'What I want to hear';

  @override
  String get monitoreoNivelSin => 'Not set';

  @override
  String get monitoreoNivelNada => 'None';

  @override
  String get monitoreoNivelPoco => 'Low';

  @override
  String get monitoreoNivelNormal => 'Normal';

  @override
  String get monitoreoNivelMas => 'More';

  @override
  String get monitoreoClick => 'Click';

  @override
  String get monitoreoPistas => 'Tracks';

  @override
  String get monitoreoNota => 'Note for the sound engineer';

  @override
  String get monitoreoGuardar => 'Save';

  @override
  String get monitoreoGuardado => 'Preferences saved';

  @override
  String get monitoreoErrorGuardar => 'Couldn\'t save the preferences.';

  @override
  String get monitoreoResumen => 'Summary for the sound engineer';

  @override
  String get monitoreoResumenVacio => 'Nobody has set preferences yet.';

  @override
  String get monitoreoSinMonitor => 'No monitor assigned';

  @override
  String get monitoreoSinNombre => 'No name';

  @override
  String get monitoreoTiempoReal =>
      'To ask for something right now, use Requests.';

  @override
  String get eventoBoton => 'Events';

  @override
  String get eventoVacio =>
      'There are no events yet. Create the first one to bring together the stage, setlist and monitoring of a show.';

  @override
  String get eventoVacioConsulta => 'No events have been added yet.';

  @override
  String get eventoNuevo => 'New event';

  @override
  String get eventoNombre => 'Name';

  @override
  String get eventoFecha => 'Date';

  @override
  String get eventoHora => 'Time';

  @override
  String get eventoLugar => 'Venue';

  @override
  String get eventoNotas => 'Notes';

  @override
  String get eventoEstado => 'Status';

  @override
  String get eventoEstadoPreparacion => 'In preparation';

  @override
  String get eventoEstadoConfirmado => 'Confirmed';

  @override
  String get eventoEstadoRealizado => 'Done';

  @override
  String get eventoEstadoCancelado => 'Cancelled';

  @override
  String get eventoCronograma => 'Schedule';

  @override
  String get eventoSinVincular => 'Not linked';

  @override
  String get eventoGuardar => 'Save';

  @override
  String get eventoGuardado => 'Event saved';

  @override
  String get eventoErrorGuardar => 'Couldn\'t save the event.';

  @override
  String get eventoNombreVacio => 'Enter a name for the event.';

  @override
  String get eventoDuplicar => 'Duplicate';

  @override
  String get eventoDuplicado => 'Event duplicated';

  @override
  String eventoCopia(String nombre) {
    return '$nombre (copy)';
  }

  @override
  String get eventoEliminar => 'Delete event';

  @override
  String get eventoEliminarConfirma =>
      'Delete this event? This can\'t be undone.';

  @override
  String eventoMaximo(int n) {
    return 'You reached the maximum of $n events per room.';
  }

  @override
  String get eventoSinFecha => 'No date';

  @override
  String get eventoResumen => 'Show summary';

  @override
  String get eventoEscenarioTitulo => 'Stage';

  @override
  String get eventoVersionVivo => 'Live: follows the stage changes.';

  @override
  String eventoVersionFijada(String fecha) {
    return 'Version locked ($fecha)';
  }

  @override
  String get eventoFijarAviso => 'New stage changes don\'t affect this event.';

  @override
  String eventoElementosCanales(int e, int c) {
    return '$e items · $c channels';
  }

  @override
  String get eventoFijar => 'Lock version';

  @override
  String get eventoFijarDeNuevo => 'Lock again';

  @override
  String get eventoVolverVivo => 'Back to live';

  @override
  String get eventoIntegrantes => 'Members';

  @override
  String get eventoSinIntegrantes => 'No members listed on the stage.';

  @override
  String get eventoSetlist => 'Setlist (live)';

  @override
  String eventoSetlistN(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n songs',
      one: '1 song',
      zero: 'No songs yet',
    );
    return '$_temp0';
  }

  @override
  String eventoMonitoreoN(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n musicians set preferences',
      one: '1 musician set preferences',
      zero: 'Nobody has set preferences',
    );
    return '$_temp0';
  }

  @override
  String eventoHayReunion(String grupo) {
    return '$grupo: there is a meeting that day';
  }

  @override
  String eventoNoHayReunion(String grupo) {
    return '$grupo: no meeting added that day';
  }

  @override
  String eventoCronogramaSinDato(String grupo) {
    return '$grupo: no date or no access to the Schedule';
  }

  @override
  String get bloqueSet => 'Set';

  @override
  String get bloqueDescanso => 'Break';

  @override
  String get bloqueCambio => 'Stage change';

  @override
  String get tiemposTitulo => 'Show timing';

  @override
  String get bloqueAgregarSet => 'Add set';

  @override
  String get bloqueAgregarDescanso => 'Add break';

  @override
  String get bloqueAgregarCambio => 'Add stage change';

  @override
  String get bloqueNombre => 'Name';

  @override
  String get bloqueMenosMinutos => '5 minutes less';

  @override
  String get bloqueMasMinutos => '5 minutes more';

  @override
  String get bloqueSubir => 'Move block up';

  @override
  String get bloqueBajar => 'Move block down';

  @override
  String get bloqueEliminar => 'Delete block';

  @override
  String bloqueMaximo(int n) {
    return 'You reached the maximum of $n blocks per event.';
  }

  @override
  String tiemposTotal(String duracion) {
    return 'Estimated length: $duracion';
  }

  @override
  String get tiemposSinPlan => 'No blocks yet.';

  @override
  String get eventoObsPost => 'Notes after the show';

  @override
  String get eventoTabProximos => 'Upcoming';

  @override
  String get eventoTabHistorial => 'History';

  @override
  String get eventoHistorialVacio => 'No finished or cancelled shows yet.';

  @override
  String eventoDuro(String tiempo) {
    return 'Lasted $tiempo';
  }

  @override
  String get relojBoton => 'Stopwatch';

  @override
  String get relojIniciar => 'Start';

  @override
  String get relojReanudar => 'Resume';

  @override
  String get relojPausar => 'Pause';

  @override
  String get relojFinalizar => 'Finish';

  @override
  String get relojReiniciar => 'Reset';

  @override
  String relojAhora(String bloque) {
    return 'Now: $bloque';
  }

  @override
  String relojRestan(String tiempo) {
    return '$tiempo left';
  }

  @override
  String relojTermina(String hora) {
    return 'ends at $hora';
  }

  @override
  String relojSigue(String bloque, int min) {
    return 'Next: $bloque · $min min';
  }

  @override
  String get relojUltimo => 'This is the last block.';

  @override
  String relojExcedido(String tiempo) {
    return 'You went over the estimate by $tiempo';
  }

  @override
  String get relojSinPlan => 'No blocks added: only the time is counted.';

  @override
  String get relojEstadoDetenido => 'Stopped';

  @override
  String get relojEstadoPausado => 'Paused';

  @override
  String get relojEstadoCorriendo => 'Running';

  @override
  String relojTerminado(String tiempo) {
    return 'Finished: lasted $tiempo';
  }

  @override
  String relojAvisoCambio(String bloque) {
    return 'Change: now $bloque';
  }

  @override
  String get relojSoloDueno => 'Only the stage owner controls the stopwatch.';

  @override
  String get relojAvisoHora =>
      'Each device works out the time with its own clock: if a clock is wrong there may be a small difference.';

  @override
  String cronoVacioConCuenta(String correo) {
    return 'You are not in any group yet with the account $correo. If the leader added you with a different email, ask them to use this one, or sign in with the email they used.';
  }

  @override
  String get cronoVacio =>
      'You are not in any group yet. Create one or ask the leader to add you with your email.';

  @override
  String get cronoSoloCuentaReal =>
      'To use the schedule, sign in with your account.';

  @override
  String get cronoRolDueno => 'Leader';

  @override
  String get cronoRolEditor => 'Editor';

  @override
  String get cronoRolMiembro => 'Member';

  @override
  String get cronoTabMes => 'Month';

  @override
  String get cronoTabIntegrantes => 'Members';

  @override
  String get cronoTabAjustes => 'Settings';

  @override
  String get cronoTodoElMes => 'Whole month';

  @override
  String get cronoSoloLoMio => 'Only mine';

  @override
  String get cronoSinReuniones => 'There are no dates this month.';

  @override
  String get cronoSinFechasTuyas => 'You have no dates this month.';

  @override
  String get cronoNoSosIntegrante =>
      'Your email is not in this group’s member list, so there are no dates for you. Ask the leader to add it.';

  @override
  String get cronoAgregarFecha => 'Add date';

  @override
  String get cronoEditarFecha => 'Edit date';

  @override
  String get cronoConfirmarEliminarFecha => 'Delete this date?';

  @override
  String get cronoFecha => 'Date';

  @override
  String get cronoTipoReunion => 'Meeting type';

  @override
  String get cronoNota => 'Note';

  @override
  String get cronoAgregarFila => 'Add person';

  @override
  String get cronoCanalesAyuda => 'E.g.: 5 guitar, 6 talkback';

  @override
  String get cronoCanalNumero => 'No.';

  @override
  String get cronoAgregarCanal => 'Channel';

  @override
  String get cronoQuitarCanal => 'Remove channel';

  @override
  String get cronoAgregarInstrumento => 'Add other';

  @override
  String cronoAvisoPersonaRepetida(String nombre) {
    return '$nombre appears more than once on this date.';
  }

  @override
  String cronoAvisoCanalRepetido(String numero) {
    return 'Channel $numero is assigned twice.';
  }

  @override
  String get cronoAvisoFilaSinPersona =>
      'There is a row with data but no person.';

  @override
  String get cronoAgregarIntegrante => 'Add member';

  @override
  String get cronoEditarIntegrante => 'Edit member';

  @override
  String get cronoNombre => 'Name';

  @override
  String get cronoCorreo => 'Email (optional)';

  @override
  String get cronoCorreoInvalido => 'That email is not valid.';

  @override
  String get cronoCorreoRepetido => 'That email is already in the list.';

  @override
  String cronoConfirmarQuitar(String nombre) {
    return 'Remove $nombre? They lose access to the group.';
  }

  @override
  String get cronoIntegrantesAyuda =>
      'Anyone whose email is here sees the schedule when they sign in to the app with that email. With the invitation you don’t need to type it.';

  @override
  String get cronoSinCorreo => 'No email';

  @override
  String get cronoColumnas => 'Columns';

  @override
  String get cronoTiposReunion => 'Meeting types';

  @override
  String get cronoTiposAyuda =>
      'For example: Wednesday, Saturday, Service, Rehearsal.';

  @override
  String get cronoSinTipos => 'No types';

  @override
  String get cronoAviso => 'Pinned notice';

  @override
  String get cronoAvisoAyuda => 'It is shown above the month to all members.';

  @override
  String get cronoEditores => 'Who can edit';

  @override
  String get cronoEditoresAyuda =>
      'You can only choose members who have an email.';

  @override
  String get cronoSoloLider => 'Leader only';

  @override
  String get cronoEliminarGrupo => 'Delete the group';

  @override
  String get cronoConfirmarEliminarGrupo =>
      'Delete the group and its whole schedule? This cannot be undone.';

  @override
  String get cronoSalirGrupo => 'Leave the group';

  @override
  String get cronoConfirmarSalir =>
      'Leave this group? You stop seeing the schedule until the leader adds you again.';

  @override
  String get cronoAgregarColumna => 'Add column';

  @override
  String get cronoEditarColumna => 'Edit column';

  @override
  String get cronoTipoColumna => 'Data type';

  @override
  String get cronoTipoPersona => 'Person';

  @override
  String get cronoTipoCanal => 'Channel';

  @override
  String get cronoTipoSiNo => 'Yes or no';

  @override
  String get cronoTipoTexto => 'Text';

  @override
  String get cronoTipoNumero => 'Number';

  @override
  String get cronoTipoHora => 'Time';

  @override
  String get cronoTipoLista => 'List of options';

  @override
  String get cronoOpciones => 'Options (comma separated)';

  @override
  String get cronoVisibleTodos => 'Visible to all members';

  @override
  String get cronoColumnaPersonaFalta =>
      'There must be at least one Person column.';

  @override
  String get cronoColIntegrante => 'Member';

  @override
  String get cronoColDirige => 'Leads';

  @override
  String get cronoColCanal => 'Channel';

  @override
  String get cronoColInstrumento => 'Instrument';

  @override
  String get cronoColNotaPrivada => 'Private note';

  @override
  String get cronoColRol => 'Role';

  @override
  String get cronoColTarea => 'Task';

  @override
  String get cronoInstBateria => 'Drums';

  @override
  String get cronoInstBajo => 'Bass';

  @override
  String get cronoInstTeclado => 'Keyboard';

  @override
  String get cronoInstGuitarra => 'Guitar';

  @override
  String get cronoInstVoz => 'Vocals';

  @override
  String get cronoCopiarDeOtra => 'Copy from another date';

  @override
  String get cronoCopiarTitulo => 'Copy from another date';

  @override
  String get cronoCopiarVacio => 'No dates that month.';

  @override
  String get cronoRepetirSemanal => 'Repeat every week';

  @override
  String get cronoRepetirSemanasMas => 'More weeks';

  @override
  String cronoCopiarPersonas(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n people',
      one: '1 person',
    );
    return '$_temp0';
  }

  @override
  String cronoRepetirResumen(int n) {
    return '$n dates will be created, one per week.';
  }

  @override
  String get guiaT1Titulo => 'Made for live bands';

  @override
  String get guiaT1Texto =>
      'Musicians ask the sound engineer for things from their phone, with no shouting or hand signals. Everyone shares the setlist, lyrics and tracks.';

  @override
  String get guiaT2Titulo => 'If you are a musician';

  @override
  String get guiaT2Texto =>
      'Join with the 8-character code or by scanning the QR. Tap a button (for example “More guitar”) and the request reaches the sound engineer. You will see when they saw it and handled it.';

  @override
  String get guiaT3Titulo => 'If you are the sound engineer';

  @override
  String get guiaT3Texto =>
      'Create the room and share the code or the QR. Requests arrive live on your console and you can mark each one as handled.';

  @override
  String get guiaT4Titulo => 'Your repertoire and your group';

  @override
  String get guiaT4Texto =>
      'With an account you keep your lyric and chord PDFs, your sequences and your group schedule. You can see this guide again from the menu, under “How it works”.';

  @override
  String get guiaSaltar => 'Skip';

  @override
  String get guiaSiguiente => 'Next';

  @override
  String get cronoVerDetalle => 'Show details';

  @override
  String get cronoVerCompacto => 'Compact view';

  @override
  String cronoVencimientoNota(int meses) {
    return 'Dates are deleted automatically $meses months after the meeting day.';
  }

  @override
  String get accesosPersonalizarTitulo => 'Set up your home screen';

  @override
  String get accesosPersonalizarAviso =>
      'Press and hold a button and drag it to the ☰ icon to move it into the menu. There you can put them in any order.';

  @override
  String get accesosProAviso => 'Customizing the home screen is a Pro feature.';

  @override
  String get accesosTusAccesos => 'Your shortcuts';

  @override
  String get accesosEnElInicio => 'On the home screen';

  @override
  String get accesosEnElMenu => 'In the ☰ menu';

  @override
  String get accesosVolverATodo => 'Reset everything';

  @override
  String get accesosMenuVacio =>
      'You haven’t moved any button to the menu yet. Press and hold one on the home screen and drag it to ☰.';

  @override
  String get accesosMandarAlMenu => 'Move to menu';

  @override
  String get accesosVolverAlInicio => 'Back to the home screen';

  @override
  String get accesosOrdenAyuda => 'Press and hold, then drag to reorder';

  @override
  String cronoCorreoSugerencia(String sugerido) {
    return 'Did you mean $sugerido?';
  }

  @override
  String get cronoCorregir => 'Fix it';

  @override
  String get inicioTarjetasTitulo => 'What do you want to do today?';

  @override
  String get tarjetaMusicoTitulo => 'I play or sing in a room';

  @override
  String get tarjetaMusicoSub => 'Join with the code or the QR';

  @override
  String get tarjetaSonidistaTitulo => 'I\'m the sound engineer';

  @override
  String get tarjetaSonidistaSub => 'Create a room and share the code';

  @override
  String get tarjetaGrupoTitulo => 'I organize my group';

  @override
  String get tarjetaGrupoSub => 'Schedule of dates and members';

  @override
  String get tarjetasAhoraNo => 'Not now';

  @override
  String get pistaSalaTitulo => 'Your first room';

  @override
  String get pistaSalaTexto =>
      '1. Choose More or Less.\n2. Tap what you want to change. It reaches the sound engineer instantly.';

  @override
  String get ayudaDeEstaPantalla => 'Help for this screen';

  @override
  String get ayudaSalaTitulo => 'The room';

  @override
  String get ayudaSalaIntro =>
      'Here you tell the sound engineer what you need, without shouting.';

  @override
  String get ayudaSalaPaso1 =>
      'In Requests, choose More or Less and tap what you want to change (vocals, monitor, guitar…).';

  @override
  String get ayudaSalaPaso2 =>
      'For something urgent use the ! sign or write your own request.';

  @override
  String get ayudaSalaPaso3 =>
      'In Setlist you see the current and next song; in Sequences, the room tracks.';

  @override
  String get ayudaConsolaTitulo => 'The console';

  @override
  String get ayudaConsolaIntro =>
      'Here you receive the musicians\' requests live.';

  @override
  String get ayudaConsolaPaso1 =>
      'Tap a request\'s circle when you have handled it: the musician sees it instantly.';

  @override
  String get ayudaConsolaPaso2 =>
      'Share the code or the QR (tap the PIN at the top) so they can join.';

  @override
  String get ayudaConsolaPaso3 =>
      'In Setlist you build the song list and add sound notes.';

  @override
  String get ayudaRepertorioTitulo => 'My repertoire';

  @override
  String get ayudaRepertorioIntro =>
      'Your songs with lyrics and chords, always at hand.';

  @override
  String get ayudaRepertorioPaso1 =>
      'Upload a PDF with the button at the bottom right.';

  @override
  String get ayudaRepertorioPaso2 =>
      'Tap a song to read it and change its key.';

  @override
  String get ayudaRepertorioPaso3 =>
      'In a room, add it to the setlist so everyone sees it.';

  @override
  String get ayudaSecuenciasTitulo => 'My sequences';

  @override
  String get ayudaSecuenciasIntro => 'Audio tracks to play along with.';

  @override
  String get ayudaSecuenciasPaso1 =>
      'Upload a track with the button at the bottom.';

  @override
  String get ayudaSecuenciasPaso2 =>
      'Tap a track to play it and open its settings to change key, tempo and volume.';

  @override
  String get ayudaSecuenciasPaso3 =>
      'With Repeat, the track starts over by itself.';

  @override
  String get ayudaCronogramaListaTitulo => 'Schedule';

  @override
  String get ayudaCronogramaListaIntro =>
      'Your group\'s calendar: who plays or serves each day.';

  @override
  String get ayudaCronogramaListaPaso1 =>
      'Create a group with the button at the bottom and choose a template.';

  @override
  String get ayudaCronogramaListaPaso2 =>
      'Add your members with their Google email.';

  @override
  String get ayudaCronogramaListaPaso3 =>
      'Whoever signs in to the app with that email sees the group on their own.';

  @override
  String get ayudaGrupoTitulo => 'Your group';

  @override
  String get ayudaGrupoIntro =>
      'Plan the month and each member sees their dates.';

  @override
  String get ayudaGrupoPaso1 =>
      'In Month you see the dates; \"Just mine\" shows only your days.';

  @override
  String get ayudaGrupoPaso2 =>
      'If you are the leader or an editor: Add date to add people, channels and instruments.';

  @override
  String get ayudaGrupoPaso3 =>
      'Copy from another date and Repeat every week save you work.';

  @override
  String get escribirALaSala => 'Write to the room';

  @override
  String get mensajePara => 'To';

  @override
  String get mensajeParaTodos => 'Everyone';

  @override
  String get escribirMensaje => 'Write your message…';

  @override
  String get mensajeEnviado => 'Message sent';

  @override
  String get sinOtrosEnLaSala => 'There is nobody else in the room yet.';

  @override
  String mensajeDeConsola(String texto) {
    return 'Console: $texto';
  }

  @override
  String nombreYaEnLaSala(String nombre) {
    return 'Someone in the room already has the name \"$nombre\". Choose another one.';
  }

  @override
  String get tuRolEnEstaSala => 'Your role in this room';

  @override
  String get tuRolEscribilo => 'Write your role';

  @override
  String get instrumentoOpcional => 'Instrument (optional)';

  @override
  String get rolEntraConsola =>
      'You enter the console and receive the band\'s requests.';

  @override
  String get rolEntraPedidos => 'You enter the requests screen.';

  @override
  String get codigoPropioEnlace => 'Choose my own code';

  @override
  String get codigoPropioTitulo => 'Your own code';

  @override
  String get codigoPropioAyuda =>
      'Useful for a fixed room, for example your church\'s. Use 8 letters or numbers.';

  @override
  String get codigoPropioDisponible => 'Available';

  @override
  String get codigoPropioEnUso =>
      'That code is already in use. Try another one.';

  @override
  String get codigoPropioInvalido =>
      'Use 8 letters or numbers (no 0, 1, I, L or O).';

  @override
  String get codigoPropioUsar => 'Use this code';

  @override
  String entrarSalaNecesitaCuenta(String sala) {
    return 'To join room $sala, sign in or create your account.';
  }

  @override
  String verificarParaEntrar(String correo) {
    return 'We sent a link to $correo. Tap it and come back here to sign in.';
  }

  @override
  String get siNoLoVesSpam => 'If you don’t see it, check your spam folder.';

  @override
  String get usarOtroCorreo => 'Use another email';

  @override
  String get avisoEscenario =>
      'This room has a stage plot showing where the band stands.';

  @override
  String get avisoEscenarioVer => 'View it';

  @override
  String get cronoSalasAutomaticas => 'Create rooms automatically';

  @override
  String get cronoSalasAutomaticasAyuda =>
      'Each date gets its own room for the people listed on it and the editors.';

  @override
  String get cronoEntrarSala => 'Enter the room';

  @override
  String get misProximasFechas => 'My upcoming dates';

  @override
  String get salasRecientes => 'Recent rooms';

  @override
  String get cronoAnotados => 'Listed for this date';

  @override
  String get fechaHoy => 'Today';

  @override
  String get fechaManana => 'Tomorrow';

  @override
  String fechaEnDias(int n) {
    return 'In $n days';
  }

  @override
  String get invInvitar => 'Invite members';

  @override
  String get invAyuda =>
      'Anyone with the link can ask to join; they only get in if you approve.';

  @override
  String get invCrear => 'Create invitation';

  @override
  String get invCompartir => 'Share link';

  @override
  String get invNueva => 'Create a new link';

  @override
  String get invNuevaAviso => 'The previous link will stop working.';

  @override
  String get invDesactivar => 'Turn off the invitation';

  @override
  String invMensaje(String grupo, String enlace) {
    return 'Join the schedule “$grupo” on Sound Check Pro: $enlace';
  }

  @override
  String get invTitulo => 'Invitation';

  @override
  String invTeInvitaron(String grupo) {
    return 'You were invited to the schedule “$grupo”.';
  }

  @override
  String get invTuCorreo => 'Your email (the one on your account)';

  @override
  String get invPedir => 'Ask to join';

  @override
  String get invEnviada =>
      'Request sent. You will see the schedule once you are approved.';

  @override
  String get invInactiva =>
      'This invitation is no longer active. Ask for a new link.';

  @override
  String get invYaSosParte => 'You are already part of this schedule.';

  @override
  String get invAbrirCronograma => 'Open schedule';

  @override
  String get invNecesitaCuenta => 'To join, sign in or create your account.';

  @override
  String get invIniciarSesion => 'Sign in or create account';

  @override
  String get invVerificaCorreo => 'Verify your email to be able to join.';

  @override
  String get invAhoraNo => 'Not now';

  @override
  String get invAbrirEnApp => 'Open in the app';

  @override
  String invSolicitudes(int n) {
    return 'Requests to join ($n)';
  }

  @override
  String get invEnTuLista => 'In your list this is';

  @override
  String get invNuevoIntegrante => 'New member';

  @override
  String get invAprobar => 'Approve';

  @override
  String get invRechazar => 'Reject';

  @override
  String proMensual(String precio) {
    return 'Monthly: $precio';
  }

  @override
  String proAnual(String precio) {
    return 'Yearly: $precio';
  }

  @override
  String get proRestaurar => 'Restore purchase';

  @override
  String get proAdministrar => 'Manage subscription';

  @override
  String get proSoloAndroid => 'Pro is purchased from the Android app.';

  @override
  String get proActivada => 'Done! Your account is now Pro.';

  @override
  String get proPendiente =>
      'The payment is pending. Pro turns on once it is confirmed.';

  @override
  String get proError =>
      'It could not be completed. If you were charged, tap “Restore purchase”.';

  @override
  String get proRenovacion =>
      'The subscription renews automatically. You can cancel it any time in Google Play.';

  @override
  String get cronoAvisarListo => 'Notify that it is ready';

  @override
  String cronoAvisarListoConfirmar(String mes) {
    return 'Everyone listed in $mes will be notified.';
  }

  @override
  String get cronoAvisarCambioTitulo => 'Notify the change?';

  @override
  String get cronoAvisarCambioTexto => 'Only the people on that date get it.';

  @override
  String get cronoAvisar => 'Notify';

  @override
  String get cronoNoAvisar => 'Don’t notify';

  @override
  String cronoAvisoEnviado(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: 'Notification sent to $n phones.',
      one: 'Notification sent to 1 phone.',
      zero: 'There was no one to notify.',
    );
    return '$_temp0';
  }

  @override
  String cronoAvisoSinApp(String nombres) {
    return 'It did not reach: $nombres.';
  }

  @override
  String get cronoAvisoReciente => 'You just sent it. Try again in a minute.';

  @override
  String get cronoAvisoError => 'The notification could not be sent.';

  @override
  String cronoCambio(String fecha) {
    return 'Changed: $fecha';
  }

  @override
  String get cronoSeSumo => 'joined';

  @override
  String get cronoVer => 'View';
}
