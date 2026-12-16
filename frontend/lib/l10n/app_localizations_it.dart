// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Italian (`it`).
class AppLocalizationsIt extends AppLocalizations {
  AppLocalizationsIt([String locale = 'it']) : super(locale);

  @override
  String get tuRolPodesMarcarMas => 'Il tuo ruolo (puoi sceglierne più di uno)';

  @override
  String get inicioDeSesionConGoogle => 'Accesso con Google annullato.';

  @override
  String get elEmailNoEsValido => 'L’e-mail non è valida.';

  @override
  String get estaCuentaFueDeshabilitada =>
      'Questo account è stato disattivato.';

  @override
  String get noExisteUnaCuentaCon =>
      'Non esiste un account con questa e-mail. Se ti sei registrato con Google, tocca «Continua con Google»; se non hai ancora un account, scegli «Registrati».';

  @override
  String get emailOContrasenaIncorrectos =>
      'E-mail o password errati. Se ti sei registrato con Google, tocca «Continua con Google».';

  @override
  String get yaExisteUnaCuentaCon =>
      'Esiste già un account con questa e-mail. Accedi, oppure tocca «Continua con Google» se ti sei registrato così.';

  @override
  String get laContrasenaDebeTenerAl =>
      'La password deve avere almeno 6 caratteri.';

  @override
  String get errorDeAutenticacion => 'Errore di autenticazione.';

  @override
  String get pausar => 'Pausa';

  @override
  String get reproducir => 'Riproduci';

  @override
  String noSePudoReproducir(Object error) {
    return 'Impossibile riprodurre: $error';
  }

  @override
  String get bajandoElVolumen => 'Abbassamento del volume...';

  @override
  String fadeOutS(Object segundos) {
    return 'Dissolvenza ($segundos s)';
  }

  @override
  String get detener => 'Ferma';

  @override
  String get modoClaroOscuroParaEl =>
      'Modalità chiara/scura (per il resto dell’app)';

  @override
  String get colorDeLaApp => 'Colore dell’app';

  @override
  String get comunicacionEnVivoEntreMusicos =>
      'Comunicazione dal vivo\ntra musicisti e fonici';

  @override
  String get iniciarSesion => 'Accedi';

  @override
  String get crearCuenta => 'Crea account';

  @override
  String get entrarComoInvitado => 'Entra come ospite';

  @override
  String get tiempoReal => 'Tempo reale';

  @override
  String get sincronizacionInstantanea => 'Sincronizzazione\nistantanea';

  @override
  String get urgente => 'Urgente';

  @override
  String get alertasVisualesYSonoras => 'Avvisi visivi\ne sonori';

  @override
  String get multiSala => 'Multi-sala';

  @override
  String get manejaVariasBandasYShows => 'Gestisci più\nband e concerti';

  @override
  String get setlistEnVivo => 'Scaletta dal vivo';

  @override
  String get listaDeTemasCompartida => 'Elenco dei brani\ncondiviso';

  @override
  String get completaEmailYContrasena => 'Inserisci e-mail e password.';

  @override
  String get completaTuPerfil => 'Completa il tuo profilo';

  @override
  String get tuNombre => 'Il tuo nome';

  @override
  String get requerido => 'Obbligatorio';

  @override
  String get tuRolEjSonidistaGuitarrista =>
      'Il tuo ruolo (es.: fonico, chitarrista)';

  @override
  String get guardar => 'Salva';

  @override
  String get recuperarContrasena => 'Recupera password';

  @override
  String get tuEmail => 'La tua e-mail';

  @override
  String get cancelar => 'Annulla';

  @override
  String get enviarEmail => 'Invia e-mail';

  @override
  String get teEnviamosUnEmailPara =>
      'Ti abbiamo inviato un’e-mail per reimpostare la password.';

  @override
  String get tuRolEjSonidistaGuitarrista2 =>
      'Il tuo ruolo (es.: fonico, chitarrista, corista)';

  @override
  String get email => 'E-mail';

  @override
  String get emailInvalido => 'E-mail non valida';

  @override
  String get contrasena => 'Password';

  @override
  String get minimo6Caracteres => 'Minimo 6 caratteri';

  @override
  String get olvidasteTuContrasena => 'Hai dimenticato la password?';

  @override
  String get registrarme => 'REGISTRATI';

  @override
  String get iniciarSesion2 => 'ACCEDI';

  @override
  String get yaTenesCuentaIniciarSesion => 'Hai già un account? Accedi';

  @override
  String get noTenesCuentaRegistrarme => 'Non hai un account? Registrati';

  @override
  String get continuarConGoogle => 'Continua con Google';

  @override
  String get oConTuCorreo => 'oppure con la tua email';

  @override
  String get continuarSinCuenta => 'Continua senza account';

  @override
  String get cerrarSesionDeCuenta => 'Esci dall’account';

  @override
  String sesion(Object usuario) {
    return 'Sessione: $usuario';
  }

  @override
  String get crearNuevaSala => 'CREA NUOVA SALA';

  @override
  String get unirmeASala => 'ENTRA IN UNA SALA';

  @override
  String get misSalas => 'LE MIE SALE';

  @override
  String get misFrases => 'LE MIE FRASI';

  @override
  String get miRepertorio => 'IL MIO REPERTORIO';

  @override
  String get misSecuencias => 'LE MIE SEQUENZE';

  @override
  String get accesoSonidista => 'ACCESSO FONICO';

  @override
  String get elegiLaIdentidadVisualDe =>
      'Scegli l’identità visiva dell’app. Viene salvata su questo dispositivo.';

  @override
  String get marcaAlMenosUnRol => 'Seleziona almeno un ruolo.';

  @override
  String errorAlIngresar(Object error) {
    return 'Errore di accesso: $error';
  }

  @override
  String get configurarSala => 'Configura sala';

  @override
  String get tuPinDeSala => 'Il PIN della tua sala';

  @override
  String get pinCopiado => 'PIN copiato';

  @override
  String get tuNombre2 => 'Il tuo nome';

  @override
  String get empezar => 'INIZIA';

  @override
  String get unirseASala => 'Entra in una sala';

  @override
  String get codigoDeSala8Caracteres => 'Codice sala (8 caratteri)';

  @override
  String get unirme => 'ENTRA';

  @override
  String get nombreParaEstaSala => 'Nome per questa sala';

  @override
  String get ejBandaXEnsayoJueves => 'Es.: Band X - Prove del giovedì';

  @override
  String get misSalas2 => 'Le mie sale';

  @override
  String get necesitasIniciarSesionParaTener =>
      'Devi accedere per avere una cronologia delle sale.';

  @override
  String get guardarUnHistorialDeVarias =>
      'Conservare una cronologia di più sale/band per rientrare con un tocco è una funzione Pro.';

  @override
  String get todaviaNoEntrasteANinguna =>
      'Non sei ancora entrato in nessuna sala con questo account.';

  @override
  String get renombrar => 'Rinomina';

  @override
  String get quitarDelHistorial => 'Rimuovi dalla cronologia';

  @override
  String get queQueresVerEnLa => 'Cosa vuoi vedere nella sala?';

  @override
  String get seGuardaEnEsteDispositivo =>
      'Viene salvato su questo dispositivo. Ne deve restare almeno una.';

  @override
  String urgenteEnviado(Object texto) {
    return 'Urgente inviato!: $texto';
  }

  @override
  String enviado(Object texto) {
    return 'Inviato: $texto';
  }

  @override
  String get cerrarSesion => 'Esci';

  @override
  String get codigoDeSalaCopiado => 'Codice sala copiato';

  @override
  String sala(Object codigoSala) {
    return 'SALA: $codigoSala';
  }

  @override
  String get pantallaSiempreEncendidaActivado =>
      'Schermo sempre acceso: attivato';

  @override
  String get pantallaSiempreEncendidaDesactivado =>
      'Schermo sempre acceso: disattivato';

  @override
  String get elegirQueVerEnLa => 'Scegli cosa vedere nella sala';

  @override
  String get escribirPedidoPersonalizado =>
      'Scrivi una richiesta personalizzata...';

  @override
  String get pedidoUrgenteActivado => 'Richiesta urgente: attivata';

  @override
  String get marcarElProximoPedidoComo =>
      'Segna la prossima richiesta come urgente';

  @override
  String get misUltimosPedidos => 'LE MIE ULTIME RICHIESTE';

  @override
  String error(Object error) {
    return 'Errore: $error';
  }

  @override
  String get sinPedidosPropios => 'Nessuna richiesta tua';

  @override
  String eliminandoPedido(Object pedido) {
    return 'Eliminazione della richiesta: \"$pedido\"';
  }

  @override
  String consola(Object respuesta) {
    return 'Mixer: $respuesta';
  }

  @override
  String get desdeMiBiblioteca => 'Dalla mia libreria';

  @override
  String get buscarEnBibliotecasDeLa => 'Cerca nelle librerie della sala';

  @override
  String get necesitasIniciarSesionParaUsar =>
      'Devi accedere per usare la tua libreria.';

  @override
  String get tuBibliotecaEstaVacia => 'La tua libreria è vuota.';

  @override
  String get titulo => 'Titolo...';

  @override
  String get tonalidad => 'Tonalità...';

  @override
  String get sinResultados => 'Nessun risultato.';

  @override
  String get noSePudoBuscarIntenta =>
      'Impossibile cercare. Riprova tra un attimo.';

  @override
  String get todaviaNoHayBibliotecasPara =>
      'Non ci sono ancora librerie da consultare in questa sala.';

  @override
  String de(Object propietario) {
    return 'di $propietario';
  }

  @override
  String get elSetlistEstaVacioNo =>
      'La scaletta è vuota, non c’è nulla da esportare.';

  @override
  String setlistSala(Object codigoSala) {
    return 'Scaletta — Sala $codigoSala\n\n';
  }

  @override
  String get exportarSetlist => 'Esporta scaletta';

  @override
  String get copiadoAlPortapapeles => 'Copiato negli appunti';

  @override
  String get copiar => 'Copia';

  @override
  String setlistSala2(Object codigoSala) {
    return 'Scaletta - Sala $codigoSala';
  }

  @override
  String get compartir => 'Condividi';

  @override
  String get cerrar => 'Chiudi';

  @override
  String agregado(Object titulo) {
    return 'Aggiunto: $titulo';
  }

  @override
  String get todaviaNoHayTemasEn => 'Non ci sono ancora brani nell’elenco.';

  @override
  String get cambiarEstadoDelTema => 'Cambia lo stato del brano';

  @override
  String get pendiente => 'Prossimo';

  @override
  String get pausadoCorteTecnico => 'In attesa';

  @override
  String get tocado => 'Concluso';

  @override
  String get pausado => 'IN ATTESA';

  @override
  String get proximo => 'PROSSIMO';

  @override
  String subidoPor(Object persona) {
    return 'Aggiunto da $persona';
  }

  @override
  String get verCifradoTransponer => 'Vedi accordi (trasponi)';

  @override
  String get exportarCompartirSetlist => 'Esporta / condividi scaletta';

  @override
  String get agregarCancion => 'Aggiungi brano';

  @override
  String get necesitasIniciarSesionParaUsar2 =>
      'Devi accedere per usare le tue sequenze.';

  @override
  String get noTenesSecuenciasTodaviaSubilas =>
      'Non hai ancora sequenze.\nCaricale in \"Le mie sequenze\" dal menu principale.';

  @override
  String get buscarSecuencia => 'Cerca sequenza...';

  @override
  String get yaEstaEnLaSala => 'Già nella sala';

  @override
  String get elegiLasSecuenciasDeHoy => 'Scegli le sequenze di oggi';

  @override
  String cargarALaSala(Object cantidad) {
    return 'AGGIUNGI $cantidad ALLA SALA';
  }

  @override
  String noSePudieronCargar(Object error) {
    return 'Impossibile aggiungere: $error';
  }

  @override
  String get quitarDeLaSala => 'Rimuovi dalla sala';

  @override
  String quitarDeLasSecuenciasDe(Object titulo) {
    return 'Rimuovere \"$titulo\" dalle sequenze di oggi? Resta nella libreria di chi l’ha caricata.';
  }

  @override
  String get quitar => 'Rimuovi';

  @override
  String noSePudoGuardarEl(Object error) {
    return 'Impossibile salvare la regolazione: $error';
  }

  @override
  String get seGuardaParaTodaLa =>
      'Viene salvata per tutta la sala. Tonalità, tempo e volume si regolano separatamente.';

  @override
  String get tono => 'TONALITÀ (SEMITONI)';

  @override
  String get bajarUnSemitono => 'Abbassa di un semitono';

  @override
  String get subirUnSemitono => 'Alza di un semitono';

  @override
  String get elCambioDeTonoPor =>
      'Per ora il cambio di tonalità funziona solo nella versione web.';

  @override
  String get tempo => 'TEMPO';

  @override
  String get masLento1 => 'Più lento (1%)';

  @override
  String get masRapido1 => 'Più veloce (1%)';

  @override
  String get volumen => 'VOLUME';

  @override
  String get bajar5 => 'Abbassa del 5%';

  @override
  String get subir5 => 'Alza del 5%';

  @override
  String get restablecerComoSeSubio => 'Ripristina (come caricata)';

  @override
  String noSePudieronCargarLas(Object error) {
    return 'Impossibile caricare le sequenze: $error';
  }

  @override
  String cargadaPor(Object persona) {
    return 'Aggiunta da $persona';
  }

  @override
  String get tonoTempoYVolumen => 'Tonalità, tempo e volume';

  @override
  String get repetir => 'Ripeti';

  @override
  String get todaviaNoHaySecuenciasCargadas =>
      'Non ci sono ancora sequenze caricate per oggi.';

  @override
  String get todaviaNoHaySecuenciasCargadas2 =>
      'Non ci sono ancora sequenze caricate per oggi.\nTocca + per sceglierle da \"Le mie sequenze\".';

  @override
  String get cargarSecuenciasDeHoy => 'Carica le sequenze di oggi';

  @override
  String get nuevaFrase => 'Nuova frase';

  @override
  String get textoDeLaFrase => 'Testo della frase';

  @override
  String get agregar => 'Aggiungi';

  @override
  String get editarFrase => 'Modifica frase';

  @override
  String get misFrases2 => 'Le mie frasi';

  @override
  String get necesitasIniciarSesionParaEditar =>
      'Devi accedere per modificare le tue frasi.';

  @override
  String get todaviaNoTenesFrasesPropias => 'Non hai ancora frasi personali.';

  @override
  String get cargarFrasesPorDefecto => 'Carica le frasi predefinite';

  @override
  String get funcionPro => 'Funzione Pro';

  @override
  String get subirTusPropiasPartiturasCifrados =>
      'Caricare le tue partiture/accordi in PDF fa parte di Sound Check Pro. Attiva il tuo account Pro per usare questa funzione.';

  @override
  String get entendido => 'Ho capito';

  @override
  String errorAlSubir(Object error) {
    return 'Errore durante il caricamento: $error';
  }

  @override
  String get nuevaCancion => 'Nuovo brano';

  @override
  String get editarCancion => 'Modifica brano';

  @override
  String get titulo2 => 'Titolo';

  @override
  String get tonalidadOpcional => 'Tonalità (facoltativa)';

  @override
  String get cifradoEnTextoOpcionalPara =>
      'Accordi in testo (facoltativo, per trasporre)';

  @override
  String get pegaLosAcordesAcaEj =>
      'Incolla qui gli accordi. Es.: [C]Amazing [G]grace...';

  @override
  String get regenerarCifrados => 'Rigenera accordi';

  @override
  String get seVaAVolverA =>
      'Ogni PDF della tua libreria verrà riletto per ricostruire gli accordi posizionati come nel PDF originale.\n\nQuesto sostituisce il testo degli accordi salvato per ogni brano (comprese le modifiche fatte a mano). I brani il cui PDF non ha testo selezionabile non vengono modificati.';

  @override
  String get regenerar => 'Rigenera';

  @override
  String get preparando => 'Preparazione...';

  @override
  String procesandoDe(Object hechas, Object total) {
    return 'Elaborazione $hechas di $total...';
  }

  @override
  String actualizadas(Object cantidad) {
    return '$cantidad aggiornati';
  }

  @override
  String sinTextoEnElPdf(Object cantidad) {
    return '$cantidad senza testo nel PDF';
  }

  @override
  String conError(Object cantidad) {
    return '$cantidad con errore';
  }

  @override
  String cifrados(Object detalle) {
    return 'Accordi: $detalle.';
  }

  @override
  String get eliminarCancion => 'Eliminare il brano?';

  @override
  String get seBorraDeTuBiblioteca =>
      'Verrà rimosso dalla tua libreria. Se è nella scaletta di una sala, non si aprirà più.';

  @override
  String get eliminar => 'Elimina';

  @override
  String get miRepertorio2 => 'Il mio repertorio';

  @override
  String get regenerarCifradosDesdeLosPdf => 'Rigenera gli accordi dai PDF';

  @override
  String get necesitasIniciarSesionParaTener2 =>
      'Devi accedere per avere la tua libreria.';

  @override
  String get subirTusPropiasPartiturasEs =>
      'Caricare le tue partiture è una funzione Pro.';

  @override
  String get masInfo => 'Più info';

  @override
  String get todaviaNoSubisteNingunaCancion =>
      'Non hai ancora caricato nessun brano.';

  @override
  String tonalidad2(Object tonalidad) {
    return 'Tonalità: $tonalidad';
  }

  @override
  String get subirTusPropiasSecuenciasEs =>
      'Caricare le tue sequenze fa parte di Sound Check Pro. Attiva il tuo account Pro per usare questa funzione.';

  @override
  String get archivoDemasiadoGrande => 'File troppo grande';

  @override
  String get archivosDemasiadoGrandes => 'File troppo grandi';

  @override
  String elMaximoPorArchivoEs(Object lista, Object limite) {
    return '$lista\n\nIl massimo per file è $limite. Converti in MP3 (a 192 kbps un brano intero occupa circa 6-9 MB) e caricalo di nuovo, oppure caricalo dalla versione web, che converte automaticamente.';
  }

  @override
  String convirtiendoAMp3(Object contador) {
    return 'Conversione in MP3$contador';
  }

  @override
  String convirtiendoAMp32(Object porcentaje, Object contador) {
    return 'Conversione in MP3 $porcentaje%$contador';
  }

  @override
  String subiendo(Object contador) {
    return 'Caricamento$contador';
  }

  @override
  String get secuenciasSubidas => 'Sequenze caricate';

  @override
  String get algunasSecuenciasNoSeSubieron =>
      'Alcune sequenze non sono state caricate';

  @override
  String seConvirtieronAMp3Porque(Object limite, Object lista) {
    return 'Sono stati convertiti in MP3 per non superare $limite né 192 kbps:\n$lista';
  }

  @override
  String noSePudieronSubir(Object lista) {
    return 'Impossibile caricare:\n$lista';
  }

  @override
  String get renombrarSecuencia => 'Rinomina sequenza';

  @override
  String get eliminarSecuencia => 'Elimina sequenza';

  @override
  String eliminarDeTuBiblioteca(Object titulo) {
    return 'Eliminare \"$titulo\" dalla tua libreria?';
  }

  @override
  String get misSecuencias2 => 'Le mie sequenze';

  @override
  String get necesitasIniciarSesionParaTener3 =>
      'Devi accedere per avere delle sequenze.';

  @override
  String errorAlCargar(Object error) {
    return 'Errore di caricamento: $error';
  }

  @override
  String get todaviaNoSubisteSecuenciasToca =>
      'Non hai ancora caricato sequenze.\nTocca il pulsante qui sotto per caricare le tue tracce audio (MP3, WAV, M4A...).';

  @override
  String get subirSecuencias => 'Carica sequenze';

  @override
  String get restablecerTonoOriginal => 'Ripristina la tonalità originale';

  @override
  String get sincronizadoConTodaLaSala =>
      'Sincronizzato con tutta la sala (tocca per disattivare)';

  @override
  String get desincronizadoCambiosSoloLocalesToca =>
      'Non sincronizzato — modifiche solo locali (tocca per sincronizzare di nuovo)';

  @override
  String noSePudoCargarEl(Object error) {
    return 'Impossibile caricare il PDF.\n$error';
  }

  @override
  String errorAlIngresarAlPanel(Object error) {
    return 'Errore di accesso al pannello: $error';
  }

  @override
  String get accesoSonidista2 => 'Accesso fonico';

  @override
  String get pinDeSalaOCrear => 'PIN della sala o Crea sala';

  @override
  String get accederAlPanel => 'ACCEDI AL PANNELLO';

  @override
  String tuRespuesta(Object respuesta) {
    return 'La tua risposta: $respuesta';
  }

  @override
  String get responderPrivado => 'Rispondi in privato';

  @override
  String responderA(Object musico) {
    return 'Rispondi a $musico';
  }

  @override
  String pedido(Object pedido) {
    return 'Richiesta: \"$pedido\"';
  }

  @override
  String get escribirRespuestaPrivada => 'Scrivi una risposta privata...';

  @override
  String get enviar => 'Invia';

  @override
  String consola2(Object codigoSala) {
    return 'Mixer: $codigoSala';
  }

  @override
  String get borrarTodo => 'Cancellare tutto?';

  @override
  String get no => 'No';

  @override
  String get si => 'Sì';

  @override
  String get agrupadoPorRolActivado => 'Raggruppato per ruolo: attivato';

  @override
  String get verAgrupadoPorRol => 'Vedi raggruppato per ruolo';

  @override
  String errorDeConexion(Object error) {
    return 'Errore di connessione: $error';
  }

  @override
  String get esperandoPedidos => 'In attesa di richieste...';

  @override
  String get todaviaNoAtendisteNingunPedido =>
      'Non hai ancora gestito nessuna richiesta';

  @override
  String get nombreApp => 'Sound Check Pro';

  @override
  String get rolMusico => 'Musicista';

  @override
  String get rolCantante => 'Cantante';

  @override
  String get rolSonidista => 'Fonico';

  @override
  String get rolOtro => 'Altro';

  @override
  String rolesYUltimo(String lista, String ultimo) {
    return '$lista e $ultimo';
  }

  @override
  String get paletaEscenarioNombre => 'Palco';

  @override
  String get paletaEscenarioTag => 'Neon ciano e viola';

  @override
  String get paletaConsolaNombre => 'Mixer';

  @override
  String get paletaConsolaTag => 'Viola, raffinato';

  @override
  String get paletaPlacaNombre => 'Piastra';

  @override
  String get paletaPlacaTag => 'Grafite + ambra VU';

  @override
  String get paletaWashNombre => 'Wash';

  @override
  String get paletaWashTag => 'Verde petrolio da luce di scena';

  @override
  String get paletaLuzDeTrabajoNombre => 'Luce di servizio';

  @override
  String get paletaLuzDeTrabajoTag => 'Contrasto massimo';

  @override
  String get paletaCamarinNombre => 'Camerino';

  @override
  String get paletaCamarinTag => 'Rosa pastello, morbido';

  @override
  String get paletaManzanaNombre => 'Mela';

  @override
  String get paletaManzanaTag => 'Verde mela, fresco';

  @override
  String agregarNCanciones(int n) {
    return 'Aggiungi ($n)';
  }

  @override
  String get yaEstaEnElSetlist => 'Già nel setlist';

  @override
  String yaEstaEnElSetlistEnTono(String tono) {
    return 'Già nel setlist in $tono';
  }

  @override
  String get editarCifrado => 'Modifica accordi';

  @override
  String get editorCifradoAyuda =>
      'Trascina un accordo per spostarlo e toccalo per correggerlo. Tocca uno spazio sopra il testo per aggiungerne uno. Si modifica nella tonalità originale.';

  @override
  String get acordeHint => 'Accordo (es. Am7)';

  @override
  String get editarLetra => 'Modifica testo';

  @override
  String get agregarLineaDebajo => 'Aggiungi riga sotto';

  @override
  String get agregarNotaOSeccion => 'Aggiungi nota o sezione';

  @override
  String get borrarLinea => 'Elimina riga';

  @override
  String get borrarAcorde => 'Elimina accordo';

  @override
  String get descartarCambiosPregunta => 'Annullare le modifiche?';

  @override
  String get descartar => 'Annulla';

  @override
  String get seguirEditando => 'Continua a modificare';

  @override
  String get cifradoGuardado => 'Accordi salvati';

  @override
  String get textoDeLaLinea => 'Testo della riga';

  @override
  String get avisoCambioParaTodos =>
      'Tutti nella sala vedranno questa modifica.';

  @override
  String get volverAlOriginal => 'Torna all’originale';

  @override
  String get volverAlOriginalPregunta =>
      'Tornare agli accordi originali del PDF? Le modifiche fatte nell’editor andranno perse.';

  @override
  String get noSePudoLeerElPdf => 'Impossibile leggere il testo del PDF.';

  @override
  String get pestanaFrases => 'Frasi';

  @override
  String get pestanaFuentes => 'Fonti';

  @override
  String get nombreDeLaFuenteHint => 'Es. Violino';

  @override
  String get nuevaFuente => 'Nuova fonte';

  @override
  String get editarFuente => 'Modifica fonte';

  @override
  String maximoDeFuentes(int n) {
    return 'Puoi avere fino a $n fonti.';
  }

  @override
  String get restablecerFuentes => 'Ripristina';

  @override
  String get restablecerFuentesPregunta =>
      'Tornare alle fonti predefinite? Quelle che hai creato andranno perse.';

  @override
  String get fuentesAyuda =>
      'Sono i pulsanti Più e Meno delle richieste. Tieni premuto per riordinarli.';

  @override
  String get frasesAyuda =>
      'Sono i pulsanti delle frasi delle richieste. Tieni premuto per riordinarli.';

  @override
  String get verificaTuCorreo => 'Verifica la tua email';

  @override
  String verificaTuCorreoDetalle(String correo) {
    return 'Per vedere i programmi in cui sei stato aggiunto devi verificare $correo. Apri l’email che ti abbiamo inviato, tocca il link e torna qui.';
  }

  @override
  String get yaLoVerifique => 'L’ho verificata';

  @override
  String get reenviarCorreo => 'Reinvia email';

  @override
  String correoDeVerificacionEnviado(String correo) {
    return 'Abbiamo inviato un’email a $correo. Controlla anche lo spam.';
  }

  @override
  String get correoTodaviaSinVerificar =>
      'Non risulta ancora verificata. Apri il link nell’email e riprova.';

  @override
  String get accesosArrastrarAyuda =>
      'Tieni premuto un pulsante e trascinalo: per riordinarlo, o per spostarlo dalla schermata iniziale al menu ☰ e viceversa.';

  @override
  String get accesosInicioVacio =>
      'Nessun pulsante nella schermata iniziale. Trascinane uno qui.';

  @override
  String get cronoSoloParticipantes => 'Solo chi partecipa';

  @override
  String get cronoSoloParticipantesAyuda =>
      'Gli altri vedono che quel giorno c’è una riunione, ma non possono aprirla.';

  @override
  String get cronoMesSoloParticipantes => 'Mese solo per chi è in elenco';

  @override
  String get cronoFechaSoloParticipantes =>
      'Solo per chi partecipa a questa data.';

  @override
  String get cronoMesSoloParticipantesAyuda =>
      'Chi compare in una data del mese vede tutto il mese; gli altri vedono il mese ma non possono aprirlo.';

  @override
  String get cronoMesBloqueado =>
      'Questo mese è solo per chi compare nel programma';

  @override
  String get atras => 'Indietro';

  @override
  String get invertirColores => 'Inverti i colori';

  @override
  String get consolaTeRespondio => 'Console · ti ha risposto';

  @override
  String cancionesAgregadas(int n) {
    return '$n brani aggiunti';
  }

  @override
  String get pestanaPedidos => 'Richieste';

  @override
  String get pestanaHistorial => 'Cronologia';

  @override
  String get pestanaSetlist => 'Scaletta';

  @override
  String get pestanaSecuencias => 'Sequenze';

  @override
  String get fraseVolumenRetorno => 'Volume del monitor';

  @override
  String get fraseVolumenAl2 => 'Volume sul 2';

  @override
  String get fraseVolumenAl3 => 'Volume sul 3';

  @override
  String get fraseVolumenAl4 => 'Volume sul 4';

  @override
  String get fraseVolumenGuitarra => 'Volume della chitarra';

  @override
  String get fraseVolumenTeclado => 'Volume della tastiera';

  @override
  String get fraseVolumenTalkback => 'Volume del talkback';

  @override
  String get fraseVolumenPista => 'Volume della traccia';

  @override
  String get fraseVolumenClick => 'Volume del click';

  @override
  String get fraseVolumenCoordinador => 'Volume del coordinatore';

  @override
  String get fraseVolumenGeneral => 'Volume generale';

  @override
  String get fraseListo => 'Pronto';

  @override
  String get tonoOriginal => 'Originale';

  @override
  String semitonosConSigno(String signo, int cantidad) {
    String _temp0 = intl.Intl.pluralLogic(
      cantidad,
      locale: localeName,
      other: '$signo$cantidad semitoni',
      one: '$signo$cantidad semitono',
    );
    return '$_temp0';
  }

  @override
  String ajusteTono(String valor) {
    return 'Tonalità $valor';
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
      other: '$cantidad sequenze per oggi',
      one: '1 sequenza per oggi',
    );
    return '$_temp0';
  }

  @override
  String get idioma => 'Lingua';

  @override
  String get idiomaDescripcion =>
      'Scegli la lingua dell’app. Viene salvata su questo dispositivo.';

  @override
  String get escribiTuRol => 'Scrivi il tuo ruolo.';

  @override
  String get configuracion => 'Impostazioni';

  @override
  String get colores => 'Colori';

  @override
  String get escribiTuNombre => 'Scrivi il tuo nome.';

  @override
  String get escribiElPin => 'Scrivi il PIN della sala.';

  @override
  String get pinDe8Caracteres => 'Il codice ha 8 caratteri.';

  @override
  String get errorSinConexion =>
      'Nessuna connessione. Controlla internet e riprova.';

  @override
  String get errorSinPermiso => 'Non hai il permesso di farlo.';

  @override
  String get errorGenerico => 'Qualcosa è andato storto. Riprova.';

  @override
  String get reintentar => 'Riprova';

  @override
  String get deshacer => 'Annulla';

  @override
  String get pedidoEliminado => 'Richiesta eliminata';

  @override
  String get marcarAtendido => 'Segna come gestita';

  @override
  String get salirDeLaSala => 'Esci dalla sala';

  @override
  String get salirDeLaSalaPregunta => 'Uscire dalla sala?';

  @override
  String get salirDeLaSalaDetalle =>
      'Per rientrare ti servirà il codice della sala.';

  @override
  String get salir => 'Esci';

  @override
  String get fraseMasVolumen => 'Più volume';

  @override
  String get fraseMenosVolumen => 'Meno volume';

  @override
  String get borrarBusqueda => 'Cancella la ricerca';

  @override
  String get borrarTodosLosPedidos => 'Elimina tutte le richieste';

  @override
  String get entrarComoSonidistaPregunta => 'Entrare come fonico?';

  @override
  String get entrarComoSonidistaDetalle =>
      'Il tuo ruolo parla di audio. Puoi entrare nel pannello del fonico o nella schermata delle richieste.';

  @override
  String get panelDelSonidista => 'Pannello del fonico';

  @override
  String get pantallaDePedidos => 'Schermata delle richieste';

  @override
  String get pedidoYaNoExiste => 'Quella richiesta non esiste più.';

  @override
  String get noHayAcordesParaTransponer => 'Nessun accordo da trasporre.';

  @override
  String ajustadoPor(String persona) {
    return 'Regolato da $persona';
  }

  @override
  String get sinConexionAviso =>
      'Nessuna connessione. Le richieste verranno inviate al ritorno della rete.';

  @override
  String get pedidoPendienteSinConexion =>
      'Nessuna connessione: la richiesta verrà inviata al ritorno della rete. Non chiudere l’app.';

  @override
  String get noSePudoEnviarPedido => 'Impossibile inviare la richiesta.';

  @override
  String versionApp(String version) {
    return 'Versione $version';
  }

  @override
  String get compartirEnlaceSala => 'Condividi il link della sala';

  @override
  String enlaceSalaTexto(String enlace) {
    return 'Unisciti alla mia sala su Sound Check Pro: $enlace';
  }

  @override
  String get salaQuitadaDelHistorial => 'Sala rimossa dalla cronologia';

  @override
  String get eliminarCuenta => 'Elimina il mio account';

  @override
  String get eliminarCuentaExplicacion =>
      'Il tuo account, il profilo, le frasi, il repertorio e le sequenze (con i file caricati) e la cronologia delle sale verranno eliminati in modo permanente. L’azione non si può annullare. Le richieste e le sale condivise con altre persone non vengono eliminate.';

  @override
  String get eliminarCuentaContrasena => 'Password attuale (per confermare)';

  @override
  String get eliminarDefinitivamente => 'Elimina definitivamente';

  @override
  String get eliminarCuentaPregunta => 'Eliminare il tuo account per sempre?';

  @override
  String get eliminandoCuenta => 'Eliminazione dell’account…';

  @override
  String get cuentaEliminada =>
      'Il tuo account e i tuoi dati sono stati eliminati';

  @override
  String get noSePudoEliminarCuenta =>
      'Impossibile eliminare l’account. Controlla la connessione e riprova.';

  @override
  String get alertas => 'Avvisi delle richieste';

  @override
  String get alertasExplicacion =>
      'Come ti avvisa la console quando arriva una richiesta. Quelle urgenti suonano due volte, vibrano più forte e lampeggiano in rosso.';

  @override
  String get alertaSonido => 'Suono';

  @override
  String get alertaVolumen => 'Volume dell’avviso';

  @override
  String get alertaVibracion => 'Vibrazione';

  @override
  String get alertaDestello => 'Lampeggio rosso se urgente';

  @override
  String get probarAlerta => 'Prova avviso';

  @override
  String get probarAlertaUrgente => 'Prova avviso urgente';

  @override
  String get respuestasRapidas => 'Risposte rapide';

  @override
  String get respRapidaYaEsta => 'Fatto';

  @override
  String get respRapidaUnMomento => 'Un momento';

  @override
  String get respRapidaLoVeo => 'Ci penso io';

  @override
  String get respRapidaNoPuedoAhora => 'Ora non posso';

  @override
  String get respRapidaRevisaCable => 'Controlla il cavo';

  @override
  String get pedidoEnviado => 'Inviato';

  @override
  String get pedidoVisto => 'Visto dal fonico';

  @override
  String get pedidoAtendido => 'Gestito';

  @override
  String get masOpciones => 'Altre opzioni';

  @override
  String get modoShow => 'Modalità show (blocca schermo)';

  @override
  String get modoShowDesbloquear => 'Tieni premuto il lucchetto per sbloccare';

  @override
  String get alertas2 => 'Avvisi';

  @override
  String listosSinConexion(int listos, int total) {
    return 'Offline: $listos di $total brani pronti';
  }

  @override
  String get aceptarYSubir => 'Accetta';

  @override
  String get omitirEste => 'Salta questo';

  @override
  String get cancelarTodos => 'Annulla tutti';

  @override
  String get subiendoArchivo => 'Caricamento…';

  @override
  String progresoCola(int actual, int total) {
    return '$actual di $total';
  }

  @override
  String resumenSubidos(int cantidad) {
    String _temp0 = intl.Intl.pluralLogic(
      cantidad,
      locale: localeName,
      other: '$cantidad caricati',
      one: '1 caricato',
    );
    return '$_temp0';
  }

  @override
  String resumenOmitidos(int cantidad) {
    String _temp0 = intl.Intl.pluralLogic(
      cantidad,
      locale: localeName,
      other: '$cantidad saltati',
      one: '1 saltato',
    );
    return '$_temp0';
  }

  @override
  String resumenSinProcesar(int cantidad) {
    String _temp0 = intl.Intl.pluralLogic(
      cantidad,
      locale: localeName,
      other: '$cantidad non elaborati',
      one: '1 non elaborato',
    );
    return '$_temp0';
  }

  @override
  String cantidadCanciones(int cantidad) {
    String _temp0 = intl.Intl.pluralLogic(
      cantidad,
      locale: localeName,
      other: '$cantidad brani',
      one: '1 brano',
    );
    return '$_temp0';
  }

  @override
  String noSeEncontraronCanciones(String busqueda) {
    return 'Nessun brano trovato con “$busqueda”';
  }

  @override
  String get volverAlVisor => 'Torna al brano';

  @override
  String archivoPesaMasDelMaximo(Object tamano, Object maximo) {
    return 'Il file pesa $tamano e il massimo è $maximo. Prova con una versione più leggera.';
  }

  @override
  String espacioInsuficiente(Object usado, Object cuota) {
    return 'Spazio insufficiente: usi $usado su $cuota. Elimina brani o sequenze per liberare spazio.';
  }

  @override
  String get compartirSalaTitulo => 'Condividi sala';

  @override
  String get compartirSalaAyuda =>
      'Inquadra il codice con la fotocamera del telefono per entrare, oppure condividi il link.';

  @override
  String corregirAcordes(int cantidad, String ejemplos) {
    String _temp0 = intl.Intl.pluralLogic(
      cantidad,
      locale: localeName,
      other: 'Correggi $cantidad accordi scritti male',
      one: 'Correggi 1 accordo scritto male',
    );
    return '$_temp0 ($ejemplos)';
  }

  @override
  String get exportarChordPro => 'Esporta repertorio (ChordPro)';

  @override
  String get exportarCopia => 'Salva copia di backup';

  @override
  String get importarTexto => 'Importa brani da testo';

  @override
  String get nadaParaExportar => 'Nessun brano con accordi da esportare';

  @override
  String get importarSinCanciones => 'Nessun brano trovato nei file';

  @override
  String importarArchivoMal(String archivo) {
    return 'Impossibile leggere $archivo';
  }

  @override
  String get comoFunciona => 'Come funziona';

  @override
  String get vacioRepertorioTitulo => 'Il tuo repertorio è vuoto';

  @override
  String get vacioRepertorioAyuda =>
      'Carica i tuoi PDF con testo e accordi, oppure importa brani da un file di testo dal menu in alto.';

  @override
  String get subirUnPdf => 'Carica un PDF';

  @override
  String get vacioSetlistTitulo => 'Non ci sono ancora brani nell’elenco';

  @override
  String get vacioSetlistAyuda =>
      'Tocca + per aggiungere brani dal tuo repertorio o dalle librerie della sala.';

  @override
  String get vacioSalasTitulo => 'Non sei ancora entrato in nessuna sala';

  @override
  String get vacioSalasAyuda =>
      'Quando entrerai in una sala comparirà qui per tornarci subito.';

  @override
  String get instalarApp => 'Installa sul telefono';

  @override
  String get instalarAppTitulo => 'Installa l’app';

  @override
  String get instalarIphone =>
      'iPhone: apri questa pagina in Safari, tocca Condividi e scegli « Aggiungi a Home ».';

  @override
  String get instalarAndroid =>
      'Android: in Chrome tocca il menu ⋮ e scegli « Installa app » o « Aggiungi a schermata Home ».';

  @override
  String get autoDesplazamiento => 'Scorrimento automatico';

  @override
  String get velocidadLenta => 'Lento';

  @override
  String get velocidadNormal => 'Normale';

  @override
  String get velocidadRapida => 'Veloce';

  @override
  String comprimiendoAudio(Object contador) {
    return 'Compressione audio$contador';
  }

  @override
  String comprimiendoAudio2(Object porcentaje, Object contador) {
    return 'Compressione audio $porcentaje%$contador';
  }

  @override
  String seComprimieronAudios(Object lista) {
    return 'Compressi per risparmiare spazio (AAC, fino a 128 kbps):\n$lista';
  }

  @override
  String get audioNoSoportado =>
      'Impossibile leggere questo audio. Prova con un MP3 o un WAV a 16 bit.';

  @override
  String audioMuyLargo(Object limite) {
    return 'Questo audio è troppo lungo per stare in $limite. Prova con uno più corto o dividilo in parti.';
  }

  @override
  String archivoCompartidoIlegible(Object nombre) {
    return 'Impossibile leggere \"$nombre\" o supera i 12 MB.';
  }

  @override
  String get soloAppPaga => 'Solo app a pagamento';

  @override
  String get planPro => 'Piano Pro';

  @override
  String get planProSubtitulo => 'Più strumenti per la tua band';

  @override
  String get planProRepertorio =>
      'Il mio repertorio senza limite: la versione gratuita permette fino a 4 PDF.';

  @override
  String get planProSecuencias =>
      'Le mie sequenze senza limite: la versione gratuita permette fino a 3 tracce audio.';

  @override
  String get planProTono =>
      'Alzare e abbassare la tonalità di cifrari e tracce; tutti nella sala la vedono e la sentono.';

  @override
  String get planProPrecio => 'Prezzo: prossimamente';

  @override
  String get planProTuPlanPro => 'Il tuo piano: Pro';

  @override
  String get planProTuPlanGratis => 'Il tuo piano: gratuito';

  @override
  String get planProSiempreGratis =>
      'Sempre gratis: creare e unirsi alle sale, inviare e ricevere richieste, la setlist e le tue frasi.';

  @override
  String get accesosInicioTitulo => 'Schermata iniziale';

  @override
  String get accesosInicioSoloPro => 'Disponibile con la versione Pro.';

  @override
  String get proGratisTitulo => 'Pro gratis';

  @override
  String get proGratisAyuda =>
      'Le persone con queste e-mail hanno Pro senza pagare. Devono accedere all’app con la stessa e-mail (verificata).';

  @override
  String get proGratisMail => 'E-mail';

  @override
  String get proGratisNota => 'Nota (facoltativa)';

  @override
  String get proGratisMailInvalido => 'Questa e-mail non sembra valida.';

  @override
  String get proGratisAgregado => 'Aggiunto.';

  @override
  String get proGratisQuitado => 'Rimosso.';

  @override
  String get proGratisQuitarTitulo => 'Togliere il Pro gratis a questa e-mail?';

  @override
  String get proGratisVacio => 'Non hai ancora aggiunto nessuno.';

  @override
  String get planProEspacio => 'Più spazio per i tuoi file: 2 GB per account.';

  @override
  String limiteGratisPdfs(int n) {
    return 'La versione gratuita permette di tenere fino a $n PDF. Con Pro, senza limite.';
  }

  @override
  String limiteGratisSecuencias(int n) {
    return 'La versione gratuita permette di tenere fino a $n sequenze. Con Pro, senza limite.';
  }

  @override
  String limiteGratisSubidos(int n) {
    return 'Per il limite della versione gratuita, vengono caricati solo i primi $n.';
  }

  @override
  String get fueraDelCupoGratis =>
      'Fuori dalla quota della versione gratuita. Resta salvato e torna con Pro.';

  @override
  String get tonoSoloPro => 'Cambiare la tonalità è una funzione Pro.';

  @override
  String misSalasLimiteGratis(int n) {
    return 'La versione gratuita conserva le tue ultime $n sale. Con Pro, tutte.';
  }

  @override
  String get planProSalas =>
      'Le mie sale senza limite: la versione gratuita conserva le ultime 2.';

  @override
  String get salaYaNoExiste =>
      'Questa sala non esiste più: è stata eliminata per lunga inattività.';

  @override
  String get escanearQr => 'Scansiona QR';

  @override
  String get escanearQrAyuda => 'Inquadra il QR della sala con la fotocamera.';

  @override
  String get qrNoEsDeSala => 'Questo QR non è di una sala Sound Check Pro.';

  @override
  String get camaraNoDisponible =>
      'Impossibile usare la fotocamera. Controlla il permesso o digita il codice.';

  @override
  String get notaDeSonido => 'Nota di suono';

  @override
  String get notaDeSonidoHint => 'Es: alzare la chitarra nell’assolo';

  @override
  String get temaActualTitulo => 'Brano attuale';

  @override
  String temaSiguiente(String titulo) {
    return 'Prossimo: $titulo';
  }

  @override
  String get eliminarTodoRepertorio => 'Elimina tutto il repertorio';

  @override
  String get eliminarTodoPregunta =>
      'Eliminare tutti i brani del tuo repertorio?';

  @override
  String get eliminarTodoAviso =>
      'Vengono eliminati anche i file PDF. Non si può annullare.';

  @override
  String eliminarTodoHecho(int n) {
    return '$n brani eliminati';
  }

  @override
  String get eliminarTodoNada => 'Non c’erano brani da eliminare';

  @override
  String get eliminarTodasSecuencias => 'Elimina tutte le mie sequenze';

  @override
  String get eliminarTodasSecuenciasPregunta =>
      'Eliminare tutte le tue sequenze?';

  @override
  String get eliminarTodasSecuenciasAviso =>
      'Vengono eliminati anche i file audio. Non si può annullare.';

  @override
  String eliminarTodasSecuenciasHecho(int n) {
    return '$n sequenze eliminate';
  }

  @override
  String get eliminarTodasSecuenciasNada => 'Non c’erano sequenze da eliminare';

  @override
  String get seGuardaEnTuBiblioteca =>
      'Salvato nella tua libreria e usato quando la riproduci qui.';

  @override
  String get fraseSubimeRetorno => 'Alza il mio ritorno';

  @override
  String get fraseBajameRetorno => 'Abbassa il mio ritorno';

  @override
  String get fraseNoMeEscucho => 'Non mi sento';

  @override
  String get fraseHayAcople => 'C’è feedback';

  @override
  String get fraseHayZumbido => 'C’è un ronzio';

  @override
  String get fraseMasVoz => 'Più voce';

  @override
  String get fraseMenosVoz => 'Meno voce';

  @override
  String get fraseMasReverb => 'Più riverbero';

  @override
  String get fraseMenosReverb => 'Meno riverbero';

  @override
  String get fraseMicSinSonido => 'Microfono senza suono';

  @override
  String get fuenteVolumen => 'volume';

  @override
  String get fuenteRetorno => 'ritorno';

  @override
  String get fuenteVoz => 'voce';

  @override
  String get fuenteGuitarra => 'chitarra';

  @override
  String get fuenteTeclado => 'tastiera';

  @override
  String get fuenteBajo => 'basso';

  @override
  String get fuenteBateria => 'batteria';

  @override
  String get fuentePista => 'traccia';

  @override
  String get fuenteClick => 'click';

  @override
  String get fuenteReverb => 'riverbero';

  @override
  String get modoMas => 'Più';

  @override
  String get modoMenos => 'Meno';

  @override
  String pedirMas(String fuente) {
    return 'Più $fuente';
  }

  @override
  String pedirMenos(String fuente) {
    return 'Meno $fuente';
  }

  @override
  String get planProLanzamiento =>
      'Gratis durante il lancio: tutto è aperto a tutti, senza i limiti qui sotto. Più avanti, questi limiti varranno per la versione gratuita.';

  @override
  String get politicaDePrivacidad => 'Informativa sulla privacy';

  @override
  String get noSePudoAbrirElEnlace => 'Impossibile aprire il link';

  @override
  String get cronograma => 'Programma';

  @override
  String get cronoCrearGrupo => 'Crea gruppo';

  @override
  String get cronoNombreGrupo => 'Nome del gruppo';

  @override
  String get cronoPlantilla => 'Parti da un modello';

  @override
  String get cronoPlantillaAyuda =>
      'Il modello definisce solo le colonne iniziali: poi puoi modificarle tutte.';

  @override
  String get cronoPlantillaBanda => 'Band con mixer';

  @override
  String get cronoPlantillaIglesia => 'Chiesa';

  @override
  String get cronoPlantillaEquipo => 'Squadra semplice';

  @override
  String get cronoPlantillaBlanco => 'Vuoto';

  @override
  String get acercaDe => 'Informazioni';

  @override
  String get acercaNovedades => 'Novità';

  @override
  String get acercaNovedadesSub => 'Cosa è cambiato in questa versione';

  @override
  String get acercaReportar => 'Segnala un problema';

  @override
  String get acercaReportarSub =>
      'Apre la tua email con versione e dispositivo';

  @override
  String get acercaSoporte => 'Contatto assistenza';

  @override
  String get acercaSoporteSub => 'Scrivici con i tuoi dubbi';

  @override
  String get acercaReporteAsunto => 'Problema in Sound Check Pro';

  @override
  String get acercaReporteIntro => 'Raccontaci cosa è successo:';

  @override
  String get acercaReporteTecnico => 'Dati tecnici (non cancellare):';

  @override
  String get acercaNovedadesTexto =>
      '• Calendario: invita i membri con un link o un QR e approvali, senza scrivere email.\n• Stanze automatiche per ogni data: attivale nelle impostazioni del calendario.\n• «Le mie prossime date» in Le mie stanze.\n• Miglioramenti di sicurezza.';

  @override
  String get ejemploTitulo => 'Sala di esempio';

  @override
  String get ejemploTarjetaSub => 'Esercitati senza sala: non si invia nulla';

  @override
  String get ejemploAviso =>
      'È una prova: non viene inviato nulla a nessuno. Tocca i pulsanti come farebbe un musicista.';

  @override
  String get ejemploPaso1 => 'Passo 1 di 3: tocca Più o Meno';

  @override
  String get ejemploPaso2 => 'Passo 2 di 3: scegli cosa cambiare';

  @override
  String get ejemploPaso3 => 'Passo 3 di 3: guarda come risponde il fonico';

  @override
  String get ejemploRespuesta => 'Console: Fatto (simulato)';

  @override
  String get ejemploFin =>
      'Ecco fatto! In una sala vera le richieste funzionano così.';

  @override
  String get ejemploBotonReal => 'Entra in una sala vera';

  @override
  String get ejemploRepetir => 'Riprova';

  @override
  String get estadTitulo => 'Aiutaci a migliorare l’app';

  @override
  String get estadSub =>
      'Invia statistiche d’uso anonime. Senza nomi, email né contenuti.';

  @override
  String get estadQueSeEnvia => 'Cosa viene inviato';

  @override
  String get estadDetalle =>
      'Si conta solo che una funzione è stata usata: creare una sala, entrare in una sala, inviare una richiesta, aprire il programma o esercitarsi nella sala di esempio. Google Analytics registra anche dati tecnici generali, come il modello del telefono, la lingua e il paese approssimativo. Non vengono mai inviati nomi, email, codici sala né ciò che scrivi, e non si usa l’identificativo pubblicitario. Puoi disattivarlo quando vuoi.';

  @override
  String get estadPreguntaTitulo => 'Ci aiuti a migliorare?';

  @override
  String get estadPreguntaTexto =>
      'Possiamo misurare, in modo anonimo, quali schermate si usano per sapere cosa correggere per primo. Non vengono inviati nomi, email né ciò che scrivi. Puoi cambiarlo quando vuoi in Impostazioni.';

  @override
  String get estadNo => 'No, grazie';

  @override
  String get estadSi => 'Sì, aiuta';

  @override
  String get consolaMensaje => 'Console · messaggio';

  @override
  String get sinConexionAvisoConsola =>
      'Nessuna connessione: potresti non ricevere le richieste. Controlla internet.';

  @override
  String get escenarioPestana => 'Palco';

  @override
  String get escenarioNombreDefecto => 'Palco della sala';

  @override
  String get escenarioNombre => 'Nome del palco';

  @override
  String get escenarioVacio =>
      'Non c’è ancora un palco in questa sala. Crealo perché il fonico veda come è disposta la band.';

  @override
  String get escenarioNecesitaCuenta =>
      'Non c’è ancora un palco in questa sala. Serve un account registrato per crearlo.';

  @override
  String get escenarioCrear => 'Crea palco';

  @override
  String get escenarioErrorCarga => 'Impossibile caricare il palco.';

  @override
  String get escenarioGuardado => 'Salvato';

  @override
  String get escenarioPendiente => 'Modifiche non salvate';

  @override
  String get escenarioGuardando => 'Salvataggio…';

  @override
  String get escenarioSinConexion => 'Nessuna connessione: si salva al ritorno';

  @override
  String get escenarioErrorGuardar => 'Impossibile salvare.';

  @override
  String get escenarioConflicto =>
      'Il palco è cambiato su un altro dispositivo.';

  @override
  String get escenarioRecargar => 'Ricarica';

  @override
  String get escenarioSoloDueno =>
      'Solo chi ha creato il palco può modificarlo.';

  @override
  String get escenarioPlanoVacio =>
      'Tocca un elemento qui sotto per aggiungerlo.';

  @override
  String get escenarioTocaUnElemento =>
      'Tocca un elemento del piano per vedere i dettagli.';

  @override
  String get escenarioFondo => 'FONDO PALCO';

  @override
  String escenarioMaximo(int n) {
    return 'Hai raggiunto il massimo di $n elementi.';
  }

  @override
  String escenarioCanalN(int n) {
    return 'Canale $n';
  }

  @override
  String escenarioCanalCorto(int n) {
    return 'Ca $n';
  }

  @override
  String get escenarioEliminar => 'Elimina palco';

  @override
  String get escenarioEliminarConfirma =>
      'Eliminare il palco di questa sala? Non si può annullare.';

  @override
  String get escenarioElementoNombre => 'Nome';

  @override
  String get escenarioElementoIntegrante => 'Membro';

  @override
  String get escenarioElementoCanal => 'Canale';

  @override
  String get escenarioElementoConexion => 'Microfono o connessione';

  @override
  String get escenarioElementoNotas => 'Note';

  @override
  String get escenarioElementoEliminar => 'Elimina elemento';

  @override
  String get escenarioTipoVoz => 'Voce';

  @override
  String get escenarioTipoCoro => 'Corista';

  @override
  String get escenarioTipoGuitarra => 'Chitarra';

  @override
  String get escenarioTipoBajo => 'Basso';

  @override
  String get escenarioTipoTeclado => 'Tastiera';

  @override
  String get escenarioTipoBateria => 'Batteria';

  @override
  String get escenarioTipoPercusion => 'Percussioni';

  @override
  String get escenarioTipoMonitor => 'Monitor da palco';

  @override
  String get escenarioTipoOtro => 'Altro';

  @override
  String escenarioNElementos(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n elementi',
      one: '1 elemento',
    );
    return '$_temp0';
  }

  @override
  String escenarioNSinCanal(int n) {
    return '$n senza canale';
  }

  @override
  String get escenarioSinCanal => 'Senza canale';

  @override
  String get escenarioTodosConCanal => 'Tutti con canale';

  @override
  String get escenarioVerLista => 'Vedi come elenco';

  @override
  String get escenarioVerPlano => 'Vedi piano';

  @override
  String escenarioActualizado(String fecha) {
    return 'Aggiornato: $fecha';
  }

  @override
  String get escenarioSinElementos => 'Il palco non ha ancora elementi.';

  @override
  String get escenarioVistaPlano => 'Piano';

  @override
  String get escenarioVistaEntradas => 'Input List';

  @override
  String get inputVacia =>
      'Non ci sono ancora canali. Genera l’elenco dal palco o aggiungi i canali a mano.';

  @override
  String get inputVaciaConsulta =>
      'Chi ha creato il palco non ha ancora preparato la Input List.';

  @override
  String get inputGenerar => 'Genera dal palco';

  @override
  String get inputAgregar => 'Aggiungi canale';

  @override
  String inputGeneradas(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n canali aggiunti.',
      one: '1 canale aggiunto.',
      zero: 'Nessun elemento nuovo da aggiungere.',
    );
    return '$_temp0';
  }

  @override
  String inputNCanales(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n canali',
      one: '1 canale',
    );
    return '$_temp0';
  }

  @override
  String inputNRepetidos(int n) {
    return '$n con numero ripetuto';
  }

  @override
  String inputNIncompletos(int n) {
    return '$n incompleti';
  }

  @override
  String inputNSinElemento(int n) {
    return '$n senza elemento nel piano';
  }

  @override
  String get inputTodoBien => 'Tutto completo';

  @override
  String get inputCampoFuente => 'Sorgente';

  @override
  String get inputCampoMicrofono => 'Microfono';

  @override
  String get inputCampoDI => 'Direct box (DI)';

  @override
  String get inputCampoSoporte => 'Supporto';

  @override
  String get inputNotaSonido => 'Nota del fonico';

  @override
  String get inputNotaSonidoAyuda =>
      'Chiunque nella sala può lasciare una nota al proprietario del palco.';

  @override
  String get inputSoporteNinguno => 'Nessuno';

  @override
  String get inputSoportePieAlto => 'Asta alta';

  @override
  String get inputSoportePieBajo => 'Asta bassa';

  @override
  String get inputSoporteBoom => 'Giraffa (boom)';

  @override
  String get inputSoporteClip => 'Clip';

  @override
  String get inputSubir => 'Su';

  @override
  String get inputBajar => 'Giù';

  @override
  String get inputEliminar => 'Elimina canale';

  @override
  String inputMaximo(int n) {
    return 'Hai raggiunto il massimo di $n canali.';
  }

  @override
  String get inputRepetido => 'Numero ripetuto';

  @override
  String get inputIncompleto => 'Manca microfono o DI';

  @override
  String get inputSinElemento => 'Senza elemento nel piano';

  @override
  String get inputNuevoCanal => 'Nuovo canale';

  @override
  String get inputFuenteBombo => 'Cassa';

  @override
  String get inputFuenteCaja => 'Rullante';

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
  String get inputTocaUnCanal => 'Tocca un canale per vedere i dettagli.';

  @override
  String get riderBoton => 'Rider PDF';

  @override
  String get riderTitulo => 'Rider tecnico';

  @override
  String get riderPlano => 'Pianta del palco';

  @override
  String get riderIntegrantes => 'Membri e strumenti';

  @override
  String get riderObservaciones => 'Note';

  @override
  String get riderPublico => 'Pubblico';

  @override
  String get riderSinDatos => 'Ancora nessun dato.';

  @override
  String get riderColElemento => 'Elemento';

  @override
  String get riderColIntegrante => 'Membro';

  @override
  String get riderColConexion => 'Connessione';

  @override
  String get riderColNotas => 'Note';

  @override
  String get riderColCanal => 'Canale';

  @override
  String get riderColFuente => 'Sorgente';

  @override
  String get riderColMicrofono => 'Microfono';

  @override
  String get riderColSoporte => 'Supporto';

  @override
  String riderGeneradoCon(String fecha) {
    return 'Creato con Sound Check Pro · $fecha';
  }

  @override
  String riderPagina(int n, int total) {
    return 'Pagina $n di $total';
  }

  @override
  String get riderCompartir => 'Condividi';

  @override
  String get riderGenerando => 'Creazione del PDF…';

  @override
  String get riderError => 'Impossibile creare il PDF. Riprova.';

  @override
  String get riderErrorCompartir => 'Impossibile condividere il PDF.';

  @override
  String get riderObsCampo => 'Note del rider';

  @override
  String get riderObsAyuda =>
      'Compaiono nel PDF. Non inserire telefoni o e-mail.';

  @override
  String get monitoreoBoton => 'Monitor';

  @override
  String get monitoreoAviso =>
      'Sono preferenze e richieste per il fonico: l\'app non controlla il volume reale di nessun mixer.';

  @override
  String get monitoreoMio => 'Il mio monitor';

  @override
  String get monitoreoNombre => 'Il mio nome';

  @override
  String get monitoreoCual => 'Monitor';

  @override
  String get monitoreoSinAsignar => 'Non assegnato';

  @override
  String monitoreoMonitorN(int n) {
    return 'Monitor $n';
  }

  @override
  String get monitoreoQueQuiero => 'Cosa voglio sentire';

  @override
  String get monitoreoNivelSin => 'Non indicato';

  @override
  String get monitoreoNivelNada => 'Niente';

  @override
  String get monitoreoNivelPoco => 'Poco';

  @override
  String get monitoreoNivelNormal => 'Normale';

  @override
  String get monitoreoNivelMas => 'Di più';

  @override
  String get monitoreoClick => 'Click';

  @override
  String get monitoreoPistas => 'Tracce';

  @override
  String get monitoreoNota => 'Nota per il fonico';

  @override
  String get monitoreoGuardar => 'Salva';

  @override
  String get monitoreoGuardado => 'Preferenze salvate';

  @override
  String get monitoreoErrorGuardar => 'Impossibile salvare le preferenze.';

  @override
  String get monitoreoResumen => 'Riepilogo per il fonico';

  @override
  String get monitoreoResumenVacio => 'Nessuno ha ancora indicato preferenze.';

  @override
  String get monitoreoSinMonitor => 'Nessun monitor assegnato';

  @override
  String get monitoreoSinNombre => 'Senza nome';

  @override
  String get monitoreoTiempoReal =>
      'Per chiedere qualcosa subito, usa Richieste.';

  @override
  String get eventoBoton => 'Eventi';

  @override
  String get eventoVacio =>
      'Non ci sono ancora eventi. Crea il primo per riunire palco, scaletta e monitor di uno show.';

  @override
  String get eventoVacioConsulta => 'Non ci sono ancora eventi.';

  @override
  String get eventoNuevo => 'Nuovo evento';

  @override
  String get eventoNombre => 'Nome';

  @override
  String get eventoFecha => 'Data';

  @override
  String get eventoHora => 'Ora';

  @override
  String get eventoLugar => 'Luogo';

  @override
  String get eventoNotas => 'Note';

  @override
  String get eventoEstado => 'Stato';

  @override
  String get eventoEstadoPreparacion => 'In preparazione';

  @override
  String get eventoEstadoConfirmado => 'Confermato';

  @override
  String get eventoEstadoRealizado => 'Svolto';

  @override
  String get eventoEstadoCancelado => 'Annullato';

  @override
  String get eventoCronograma => 'Cronoprogramma';

  @override
  String get eventoSinVincular => 'Non collegato';

  @override
  String get eventoGuardar => 'Salva';

  @override
  String get eventoGuardado => 'Evento salvato';

  @override
  String get eventoErrorGuardar => 'Impossibile salvare l\'evento.';

  @override
  String get eventoNombreVacio => 'Scrivi un nome per l\'evento.';

  @override
  String get eventoDuplicar => 'Duplica';

  @override
  String get eventoDuplicado => 'Evento duplicato';

  @override
  String eventoCopia(String nombre) {
    return '$nombre (copia)';
  }

  @override
  String get eventoEliminar => 'Elimina evento';

  @override
  String get eventoEliminarConfirma =>
      'Eliminare questo evento? Non si può annullare.';

  @override
  String eventoMaximo(int n) {
    return 'Hai raggiunto il massimo di $n eventi per sala.';
  }

  @override
  String get eventoSinFecha => 'Senza data';

  @override
  String get eventoResumen => 'Riepilogo dello show';

  @override
  String get eventoEscenarioTitulo => 'Palco';

  @override
  String get eventoVersionVivo => 'In diretta: segue le modifiche del palco.';

  @override
  String eventoVersionFijada(String fecha) {
    return 'Versione bloccata ($fecha)';
  }

  @override
  String get eventoFijarAviso =>
      'Le nuove modifiche del palco non influiscono su questo evento.';

  @override
  String eventoElementosCanales(int e, int c) {
    return '$e elementi · $c canali';
  }

  @override
  String get eventoFijar => 'Blocca versione';

  @override
  String get eventoFijarDeNuevo => 'Blocca di nuovo';

  @override
  String get eventoVolverVivo => 'Torna alla diretta';

  @override
  String get eventoIntegrantes => 'Membri';

  @override
  String get eventoSinIntegrantes => 'Nessun membro indicato sul palco.';

  @override
  String get eventoSetlist => 'Scaletta (in diretta)';

  @override
  String eventoSetlistN(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n brani',
      one: '1 brano',
      zero: 'Ancora nessun brano',
    );
    return '$_temp0';
  }

  @override
  String eventoMonitoreoN(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n musicisti hanno indicato preferenze',
      one: '1 musicista ha indicato preferenze',
      zero: 'Nessuno ha indicato preferenze',
    );
    return '$_temp0';
  }

  @override
  String eventoHayReunion(String grupo) {
    return '$grupo: c\'è una riunione quel giorno';
  }

  @override
  String eventoNoHayReunion(String grupo) {
    return '$grupo: nessuna riunione per quel giorno';
  }

  @override
  String eventoCronogramaSinDato(String grupo) {
    return '$grupo: senza data o senza accesso al cronoprogramma';
  }

  @override
  String get bloqueSet => 'Set';

  @override
  String get bloqueDescanso => 'Pausa';

  @override
  String get bloqueCambio => 'Cambio palco';

  @override
  String get tiemposTitulo => 'Tempi dello show';

  @override
  String get bloqueAgregarSet => 'Aggiungi set';

  @override
  String get bloqueAgregarDescanso => 'Aggiungi pausa';

  @override
  String get bloqueAgregarCambio => 'Aggiungi cambio palco';

  @override
  String get bloqueNombre => 'Nome';

  @override
  String get bloqueMenosMinutos => '5 minuti in meno';

  @override
  String get bloqueMasMinutos => '5 minuti in più';

  @override
  String get bloqueSubir => 'Sposta su';

  @override
  String get bloqueBajar => 'Sposta giù';

  @override
  String get bloqueEliminar => 'Elimina blocco';

  @override
  String bloqueMaximo(int n) {
    return 'Hai raggiunto il massimo di $n blocchi per evento.';
  }

  @override
  String tiemposTotal(String duracion) {
    return 'Durata stimata: $duracion';
  }

  @override
  String get tiemposSinPlan => 'Ancora nessun blocco.';

  @override
  String get eventoObsPost => 'Note dopo lo show';

  @override
  String get eventoTabProximos => 'Prossimi';

  @override
  String get eventoTabHistorial => 'Storico';

  @override
  String get eventoHistorialVacio => 'Ancora nessuno show svolto o annullato.';

  @override
  String eventoDuro(String tiempo) {
    return 'Durata $tiempo';
  }

  @override
  String get relojBoton => 'Cronometro';

  @override
  String get relojIniciar => 'Avvia';

  @override
  String get relojReanudar => 'Riprendi';

  @override
  String get relojPausar => 'Pausa';

  @override
  String get relojFinalizar => 'Termina';

  @override
  String get relojReiniciar => 'Azzera';

  @override
  String relojAhora(String bloque) {
    return 'Ora: $bloque';
  }

  @override
  String relojRestan(String tiempo) {
    return 'Restano $tiempo';
  }

  @override
  String relojTermina(String hora) {
    return 'finisce alle $hora';
  }

  @override
  String relojSigue(String bloque, int min) {
    return 'Segue: $bloque · $min min';
  }

  @override
  String get relojUltimo => 'È l\'ultimo blocco.';

  @override
  String relojExcedido(String tiempo) {
    return 'Hai superato la stima di $tiempo';
  }

  @override
  String get relojSinPlan => 'Nessun blocco: si conta solo il tempo.';

  @override
  String get relojEstadoDetenido => 'Fermo';

  @override
  String get relojEstadoPausado => 'In pausa';

  @override
  String get relojEstadoCorriendo => 'In corso';

  @override
  String relojTerminado(String tiempo) {
    return 'Finito: è durato $tiempo';
  }

  @override
  String relojAvisoCambio(String bloque) {
    return 'Cambio: ora $bloque';
  }

  @override
  String get relojSoloDueno =>
      'Solo il proprietario del palco controlla il cronometro.';

  @override
  String get relojAvisoHora =>
      'Ogni dispositivo calcola il tempo con il proprio orologio: se è sbagliato può esserci una piccola differenza.';

  @override
  String cronoVacioConCuenta(String correo) {
    return 'Non fai ancora parte di nessun gruppo con l’account $correo. Se il responsabile ti ha aggiunto con un’altra email, chiedigli di usare questa, oppure accedi con l’email che ha usato.';
  }

  @override
  String get cronoVacio =>
      'Non fai ancora parte di nessun gruppo. Creane uno o chiedi al responsabile di aggiungerti con la tua email.';

  @override
  String get cronoSoloCuentaReal =>
      'Per usare il programma, accedi con il tuo account.';

  @override
  String get cronoRolDueno => 'Responsabile';

  @override
  String get cronoRolEditor => 'Editor';

  @override
  String get cronoRolMiembro => 'Membro';

  @override
  String get cronoTabMes => 'Mese';

  @override
  String get cronoTabIntegrantes => 'Membri';

  @override
  String get cronoTabAjustes => 'Impostazioni';

  @override
  String get cronoTodoElMes => 'Tutto il mese';

  @override
  String get cronoSoloLoMio => 'Solo il mio';

  @override
  String get cronoSinReuniones => 'Nessuna data questo mese.';

  @override
  String get cronoSinFechasTuyas => 'Non hai date questo mese.';

  @override
  String get cronoNoSosIntegrante =>
      'La tua email non è nella lista dei membri di questo gruppo, quindi non ci sono date per te. Chiedi al responsabile di aggiungerla.';

  @override
  String get cronoAgregarFecha => 'Aggiungi data';

  @override
  String get cronoEditarFecha => 'Modifica data';

  @override
  String get cronoConfirmarEliminarFecha => 'Eliminare questa data?';

  @override
  String get cronoFecha => 'Data';

  @override
  String get cronoTipoReunion => 'Tipo di riunione';

  @override
  String get cronoNota => 'Nota';

  @override
  String get cronoAgregarFila => 'Aggiungi persona';

  @override
  String get cronoCanalesAyuda => 'Es.: 5 chitarra, 6 talkback';

  @override
  String get cronoCanalNumero => 'N.';

  @override
  String get cronoAgregarCanal => 'Canale';

  @override
  String get cronoQuitarCanal => 'Rimuovi canale';

  @override
  String get cronoAgregarInstrumento => 'Aggiungi altro';

  @override
  String cronoAvisoPersonaRepetida(String nombre) {
    return '$nombre compare più di una volta in questa data.';
  }

  @override
  String cronoAvisoCanalRepetido(String numero) {
    return 'Il canale $numero è assegnato due volte.';
  }

  @override
  String get cronoAvisoFilaSinPersona =>
      'C’è una riga con dati ma senza persona.';

  @override
  String get cronoAgregarIntegrante => 'Aggiungi membro';

  @override
  String get cronoEditarIntegrante => 'Modifica membro';

  @override
  String get cronoNombre => 'Nome';

  @override
  String get cronoCorreo => 'Email (facoltativa)';

  @override
  String get cronoCorreoInvalido => 'Questa email non è valida.';

  @override
  String get cronoCorreoRepetido => 'Questa email è già nella lista.';

  @override
  String cronoConfirmarQuitar(String nombre) {
    return 'Rimuovere $nombre? Perde l’accesso al gruppo.';
  }

  @override
  String get cronoIntegrantesAyuda =>
      'Chi ha la propria email qui vede il programma accedendo all’app con quella email. Con l’invito non serve scriverla.';

  @override
  String get cronoSinCorreo => 'Senza email';

  @override
  String get cronoColumnas => 'Colonne';

  @override
  String get cronoTiposReunion => 'Tipi di riunione';

  @override
  String get cronoTiposAyuda => 'Per esempio: Mercoledì, Sabato, Culto, Prova.';

  @override
  String get cronoSinTipos => 'Nessun tipo';

  @override
  String get cronoAviso => 'Avviso fisso';

  @override
  String get cronoAvisoAyuda =>
      'Viene mostrato sopra il mese a tutti i membri.';

  @override
  String get cronoEditores => 'Chi può modificare';

  @override
  String get cronoEditoresAyuda =>
      'Puoi scegliere solo membri che hanno un’email.';

  @override
  String get cronoSoloLider => 'Solo il responsabile';

  @override
  String get cronoEliminarGrupo => 'Elimina il gruppo';

  @override
  String get cronoConfirmarEliminarGrupo =>
      'Eliminare il gruppo e tutto il suo programma? Non si può annullare.';

  @override
  String get cronoSalirGrupo => 'Esci dal gruppo';

  @override
  String get cronoConfirmarSalir =>
      'Uscire da questo gruppo? Non vedrai più il programma finché il responsabile non ti aggiunge di nuovo.';

  @override
  String get cronoAgregarColumna => 'Aggiungi colonna';

  @override
  String get cronoEditarColumna => 'Modifica colonna';

  @override
  String get cronoTipoColumna => 'Tipo di dato';

  @override
  String get cronoTipoPersona => 'Persona';

  @override
  String get cronoTipoCanal => 'Canale';

  @override
  String get cronoTipoSiNo => 'Sì o no';

  @override
  String get cronoTipoTexto => 'Testo';

  @override
  String get cronoTipoNumero => 'Numero';

  @override
  String get cronoTipoHora => 'Ora';

  @override
  String get cronoTipoLista => 'Elenco di opzioni';

  @override
  String get cronoOpciones => 'Opzioni (separate da virgola)';

  @override
  String get cronoVisibleTodos => 'Visibile a tutti i membri';

  @override
  String get cronoColumnaPersonaFalta =>
      'Deve esserci almeno una colonna di tipo Persona.';

  @override
  String get cronoColIntegrante => 'Membro';

  @override
  String get cronoColDirige => 'Dirige';

  @override
  String get cronoColCanal => 'Canale';

  @override
  String get cronoColInstrumento => 'Strumento';

  @override
  String get cronoColNotaPrivada => 'Nota privata';

  @override
  String get cronoColRol => 'Ruolo';

  @override
  String get cronoColTarea => 'Compito';

  @override
  String get cronoInstBateria => 'Batteria';

  @override
  String get cronoInstBajo => 'Basso';

  @override
  String get cronoInstTeclado => 'Tastiera';

  @override
  String get cronoInstGuitarra => 'Chitarra';

  @override
  String get cronoInstVoz => 'Voce';

  @override
  String get cronoCopiarDeOtra => 'Copia da un’altra data';

  @override
  String get cronoCopiarTitulo => 'Copia da un’altra data';

  @override
  String get cronoCopiarVacio => 'Nessuna data in quel mese.';

  @override
  String get cronoRepetirSemanal => 'Ripeti ogni settimana';

  @override
  String get cronoRepetirSemanasMas => 'Settimane in più';

  @override
  String cronoCopiarPersonas(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n persone',
      one: '1 persona',
    );
    return '$_temp0';
  }

  @override
  String cronoRepetirResumen(int n) {
    return 'Verranno create $n date, una a settimana.';
  }

  @override
  String get guiaT1Titulo => 'Per band dal vivo';

  @override
  String get guiaT1Texto =>
      'I musicisti chiedono cose al fonico dal telefono, senza gridare né fare cenni. Tutti condividono la scaletta, i testi e le basi.';

  @override
  String get guiaT2Titulo => 'Se sei un musicista';

  @override
  String get guiaT2Texto =>
      'Entra con il codice di 8 caratteri o inquadrando il QR. Tocca un pulsante (ad esempio « Più chitarra ») e la richiesta arriva al fonico. Vedrai quando l’ha vista e gestita.';

  @override
  String get guiaT3Titulo => 'Se sei il fonico';

  @override
  String get guiaT3Texto =>
      'Crea la sala e condividi il codice o il QR. Le richieste arrivano dal vivo sulla tua console e puoi segnare ognuna come gestita.';

  @override
  String get guiaT4Titulo => 'Il tuo repertorio e il tuo gruppo';

  @override
  String get guiaT4Texto =>
      'Con un account conservi i tuoi PDF con testi e accordi, le tue sequenze e il programma del tuo gruppo. Puoi rivedere questa guida dal menu, in « Come funziona ».';

  @override
  String get guiaSaltar => 'Salta';

  @override
  String get guiaSiguiente => 'Avanti';

  @override
  String get cronoVerDetalle => 'Mostra i dettagli';

  @override
  String get cronoVerCompacto => 'Vista compatta';

  @override
  String cronoVencimientoNota(int meses) {
    return 'Le date vengono eliminate in automatico $meses mesi dopo il giorno della riunione.';
  }

  @override
  String get accesosPersonalizarTitulo => 'Organizza la tua home';

  @override
  String get accesosPersonalizarAviso =>
      'Tieni premuto un pulsante e trascinalo sull’icona ☰ per spostarlo nel menu. Lì lo ordini come vuoi.';

  @override
  String get accesosProAviso => 'Personalizzare la home è una funzione Pro.';

  @override
  String get accesosTusAccesos => 'I tuoi accessi';

  @override
  String get accesosEnElInicio => 'Nella home';

  @override
  String get accesosEnElMenu => 'Nel menu ☰';

  @override
  String get accesosVolverATodo => 'Ripristina tutto';

  @override
  String get accesosMenuVacio =>
      'Non hai ancora spostato nessun pulsante nel menu. Tieni premuto un pulsante nella home e trascinalo su ☰.';

  @override
  String get accesosMandarAlMenu => 'Sposta nel menu';

  @override
  String get accesosVolverAlInicio => 'Riporta nella home';

  @override
  String get accesosOrdenAyuda => 'Tieni premuto e trascina per ordinare';

  @override
  String cronoCorreoSugerencia(String sugerido) {
    return 'Intendevi $sugerido?';
  }

  @override
  String get cronoCorregir => 'Correggi';

  @override
  String get inicioTarjetasTitulo => 'Cosa vuoi fare oggi?';

  @override
  String get tarjetaMusicoTitulo => 'Suono o canto in una stanza';

  @override
  String get tarjetaMusicoSub => 'Entra con il codice o il QR';

  @override
  String get tarjetaSonidistaTitulo => 'Sono il fonico';

  @override
  String get tarjetaSonidistaSub => 'Crea una stanza e condividi il codice';

  @override
  String get tarjetaGrupoTitulo => 'Organizzo il mio gruppo';

  @override
  String get tarjetaGrupoSub => 'Calendario di date e membri';

  @override
  String get tarjetasAhoraNo => 'Non ora';

  @override
  String get pistaSalaTitulo => 'La tua prima stanza';

  @override
  String get pistaSalaTexto =>
      '1. Scegli Più o Meno.\n2. Tocca ciò che vuoi cambiare. Arriva subito al fonico.';

  @override
  String get ayudaDeEstaPantalla => 'Aiuto per questa schermata';

  @override
  String get ayudaSalaTitulo => 'La stanza';

  @override
  String get ayudaSalaIntro =>
      'Qui dici al fonico ciò che ti serve, senza urlare.';

  @override
  String get ayudaSalaPaso1 =>
      'In Richieste, scegli Più o Meno e tocca ciò che vuoi cambiare (voce, ritorno, chitarra…).';

  @override
  String get ayudaSalaPaso2 =>
      'Per qualcosa di urgente usa il segno ! o scrivi la tua richiesta.';

  @override
  String get ayudaSalaPaso3 =>
      'In Setlist vedi il brano attuale e il prossimo; in Sequenze, le basi della stanza.';

  @override
  String get ayudaConsolaTitulo => 'La console';

  @override
  String get ayudaConsolaIntro =>
      'Qui ricevi in diretta le richieste dei musicisti.';

  @override
  String get ayudaConsolaPaso1 =>
      'Tocca il cerchio di una richiesta quando l\'hai gestita: il musicista la vede subito.';

  @override
  String get ayudaConsolaPaso2 =>
      'Condividi il codice o il QR (tocca il PIN in alto) per farli entrare.';

  @override
  String get ayudaConsolaPaso3 =>
      'In Setlist prepari l\'elenco dei brani e aggiungi note di suono.';

  @override
  String get ayudaRepertorioTitulo => 'Il mio repertorio';

  @override
  String get ayudaRepertorioIntro =>
      'I tuoi brani con testo e accordi, sempre a portata di mano.';

  @override
  String get ayudaRepertorioPaso1 =>
      'Carica un PDF con il pulsante in basso a destra.';

  @override
  String get ayudaRepertorioPaso2 =>
      'Tocca un brano per leggerlo e cambiarne il tono.';

  @override
  String get ayudaRepertorioPaso3 =>
      'In una stanza, aggiungilo alla setlist perché tutti lo vedano.';

  @override
  String get ayudaSecuenciasTitulo => 'Le mie sequenze';

  @override
  String get ayudaSecuenciasIntro => 'Tracce audio per suonare con una base.';

  @override
  String get ayudaSecuenciasPaso1 =>
      'Carica una traccia con il pulsante in basso.';

  @override
  String get ayudaSecuenciasPaso2 =>
      'Tocca una traccia per riprodurla e apri le impostazioni per cambiare tono, tempo e volume.';

  @override
  String get ayudaSecuenciasPaso3 =>
      'Con Ripeti, la traccia ricomincia da sola.';

  @override
  String get ayudaCronogramaListaTitulo => 'Calendario';

  @override
  String get ayudaCronogramaListaIntro =>
      'Il calendario del tuo gruppo: chi suona o serve ogni giorno.';

  @override
  String get ayudaCronogramaListaPaso1 =>
      'Crea un gruppo con il pulsante in basso e scegli un modello.';

  @override
  String get ayudaCronogramaListaPaso2 =>
      'Aggiungi i tuoi membri con la loro email Google.';

  @override
  String get ayudaCronogramaListaPaso3 =>
      'Chi accede all\'app con quell\'email vede il gruppo da solo.';

  @override
  String get ayudaGrupoTitulo => 'Il tuo gruppo';

  @override
  String get ayudaGrupoIntro =>
      'Prepara il mese e ogni membro vede le sue date.';

  @override
  String get ayudaGrupoPaso1 =>
      'In Mese vedi le date; «Solo le mie» mostra solo i tuoi giorni.';

  @override
  String get ayudaGrupoPaso2 =>
      'Se sei responsabile o editor: Aggiungi data per inserire persone, canali e strumenti.';

  @override
  String get ayudaGrupoPaso3 =>
      'Copia da un\'altra data e Ripeti ogni settimana ti fanno risparmiare lavoro.';

  @override
  String get escribirALaSala => 'Scrivi alla stanza';

  @override
  String get mensajePara => 'A';

  @override
  String get mensajeParaTodos => 'Tutti';

  @override
  String get escribirMensaje => 'Scrivi il tuo messaggio…';

  @override
  String get mensajeEnviado => 'Messaggio inviato';

  @override
  String get sinOtrosEnLaSala => 'Non c\'è ancora nessun altro nella stanza.';

  @override
  String mensajeDeConsola(String texto) {
    return 'Console: $texto';
  }

  @override
  String nombreYaEnLaSala(String nombre) {
    return 'Qualcuno nella stanza ha già il nome «$nombre». Scegline un altro.';
  }

  @override
  String get tuRolEnEstaSala => 'Il tuo ruolo in questa stanza';

  @override
  String get tuRolEscribilo => 'Scrivi il tuo ruolo';

  @override
  String get instrumentoOpcional => 'Strumento (facoltativo)';

  @override
  String get rolEntraConsola =>
      'Entri nella console e ricevi le richieste della band.';

  @override
  String get rolEntraPedidos => 'Entri nella schermata delle richieste.';

  @override
  String get codigoPropioEnlace => 'Scegli il mio codice';

  @override
  String get codigoPropioTitulo => 'Il tuo codice';

  @override
  String get codigoPropioAyuda =>
      'Utile per una stanza fissa, ad esempio quella della tua chiesa. Usa 8 lettere o numeri.';

  @override
  String get codigoPropioDisponible => 'Disponibile';

  @override
  String get codigoPropioEnUso => 'Quel codice è già in uso. Provane un altro.';

  @override
  String get codigoPropioInvalido =>
      'Usa 8 lettere o numeri (senza 0, 1, I, L né O).';

  @override
  String get codigoPropioUsar => 'Usa questo codice';

  @override
  String entrarSalaNecesitaCuenta(String sala) {
    return 'Per entrare nella stanza $sala, accedi o crea il tuo account.';
  }

  @override
  String verificarParaEntrar(String correo) {
    return 'Abbiamo inviato un link a $correo. Toccalo e torna qui per entrare.';
  }

  @override
  String get siNoLoVesSpam => 'Se non lo vedi, controlla lo spam.';

  @override
  String get usarOtroCorreo => 'Usa un’altra email';

  @override
  String get avisoEscenario =>
      'Questa sala ha un palco con la posizione della band.';

  @override
  String get avisoEscenarioVer => 'Vedi';

  @override
  String get cronoSalasAutomaticas => 'Crea stanze automaticamente';

  @override
  String get cronoSalasAutomaticasAyuda =>
      'Ogni data ha la sua stanza per chi vi compare e per chi modifica.';

  @override
  String get cronoEntrarSala => 'Entra nella stanza';

  @override
  String get misProximasFechas => 'Le mie prossime date';

  @override
  String get salasRecientes => 'Stanze recenti';

  @override
  String get cronoAnotados => 'In programma per questa data';

  @override
  String get fechaHoy => 'Oggi';

  @override
  String get fechaManana => 'Domani';

  @override
  String fechaEnDias(int n) {
    return 'Tra $n giorni';
  }

  @override
  String get invInvitar => 'Invita i membri';

  @override
  String get invAyuda =>
      'Chi ha il link può chiedere di unirsi; entra solo se lo approvi.';

  @override
  String get invCrear => 'Crea invito';

  @override
  String get invCompartir => 'Condividi link';

  @override
  String get invNueva => 'Genera un nuovo link';

  @override
  String get invNuevaAviso => 'Il link precedente smetterà di funzionare.';

  @override
  String get invDesactivar => 'Disattiva l\'invito';

  @override
  String invMensaje(String grupo, String enlace) {
    return 'Unisciti al calendario «$grupo» su Sound Check Pro: $enlace';
  }

  @override
  String get invTitulo => 'Invito';

  @override
  String invTeInvitaron(String grupo) {
    return 'Ti hanno invitato al calendario «$grupo».';
  }

  @override
  String get invTuCorreo => 'La tua email (quella del tuo account)';

  @override
  String get invPedir => 'Chiedi di unirti';

  @override
  String get invEnviada =>
      'Richiesta inviata. Vedrai il calendario quando sarai approvato.';

  @override
  String get invInactiva =>
      'Questo invito non è più attivo. Chiedi un nuovo link.';

  @override
  String get invYaSosParte => 'Fai già parte di questo calendario.';

  @override
  String get invAbrirCronograma => 'Apri calendario';

  @override
  String get invNecesitaCuenta => 'Per unirti, accedi o crea il tuo account.';

  @override
  String get invIniciarSesion => 'Accedi o crea account';

  @override
  String get invVerificaCorreo => 'Verifica la tua email per poterti unire.';

  @override
  String get invAhoraNo => 'Non ora';

  @override
  String get invAbrirEnApp => 'Apri nell\'app';

  @override
  String invSolicitudes(int n) {
    return 'Richieste di adesione ($n)';
  }

  @override
  String get invEnTuLista => 'Nel tuo elenco è';

  @override
  String get invNuevoIntegrante => 'Nuovo membro';

  @override
  String get invAprobar => 'Approva';

  @override
  String get invRechazar => 'Rifiuta';

  @override
  String proMensual(String precio) {
    return 'Mensile: $precio';
  }

  @override
  String proAnual(String precio) {
    return 'Annuale: $precio';
  }

  @override
  String get proRestaurar => 'Ripristina acquisto';

  @override
  String get proAdministrar => 'Gestisci abbonamento';

  @override
  String get proSoloAndroid => 'La versione Pro si acquista dall’app Android.';

  @override
  String get proActivada => 'Fatto! Il tuo account ora è Pro.';

  @override
  String get proPendiente =>
      'Il pagamento è in attesa. Pro si attiva alla conferma.';

  @override
  String get proError =>
      'Non è stato possibile completare. Se è stato addebitato, tocca «Ripristina acquisto».';

  @override
  String get proRenovacion =>
      'L’abbonamento si rinnova da solo. Puoi annullarlo quando vuoi in Google Play.';

  @override
  String get cronoAvisarListo => 'Avvisa che è pronto';

  @override
  String cronoAvisarListoConfirmar(String mes) {
    return 'Sarà avvisato chi è presente in $mes.';
  }

  @override
  String get cronoAvisarCambioTitulo => 'Avvisare della modifica?';

  @override
  String get cronoAvisarCambioTexto => 'Arriva solo a chi è in quella data.';

  @override
  String get cronoAvisar => 'Avvisa';

  @override
  String get cronoNoAvisar => 'Non avvisare';

  @override
  String cronoAvisoEnviado(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: 'Avviso inviato a $n telefoni.',
      one: 'Avviso inviato a 1 telefono.',
      zero: 'Non c’era nessuno da avvisare.',
    );
    return '$_temp0';
  }

  @override
  String cronoAvisoSinApp(String nombres) {
    return 'Non è arrivato a: $nombres.';
  }

  @override
  String get cronoAvisoReciente =>
      'Hai appena avvisato. Riprova tra un minuto.';

  @override
  String get cronoAvisoError => 'Impossibile inviare l’avviso.';

  @override
  String cronoCambio(String fecha) {
    return 'Modificata: $fecha';
  }

  @override
  String get cronoSeSumo => 'si è aggiunto';

  @override
  String get cronoVer => 'Apri';
}
