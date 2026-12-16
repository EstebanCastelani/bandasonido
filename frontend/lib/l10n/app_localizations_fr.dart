// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for French (`fr`).
class AppLocalizationsFr extends AppLocalizations {
  AppLocalizationsFr([String locale = 'fr']) : super(locale);

  @override
  String get tuRolPodesMarcarMas =>
      'Votre rôle (vous pouvez en cocher plusieurs)';

  @override
  String get inicioDeSesionConGoogle => 'Connexion avec Google annulée.';

  @override
  String get elEmailNoEsValido => 'L’e-mail n’est pas valide.';

  @override
  String get estaCuentaFueDeshabilitada => 'Ce compte a été désactivé.';

  @override
  String get noExisteUnaCuentaCon =>
      'Aucun compte n’existe avec cet e-mail. Si vous vous êtes inscrit avec Google, touchez « Continuer avec Google » ; sinon, choisissez « Inscrivez-vous ».';

  @override
  String get emailOContrasenaIncorrectos =>
      'E-mail ou mot de passe incorrect. Si vous vous êtes inscrit avec Google, touchez « Continuer avec Google ».';

  @override
  String get yaExisteUnaCuentaCon =>
      'Un compte existe déjà avec cet e-mail. Connectez-vous, ou touchez « Continuer avec Google » si vous vous êtes inscrit ainsi.';

  @override
  String get laContrasenaDebeTenerAl =>
      'Le mot de passe doit contenir au moins 6 caractères.';

  @override
  String get errorDeAutenticacion => 'Erreur d’authentification.';

  @override
  String get pausar => 'Pause';

  @override
  String get reproducir => 'Lire';

  @override
  String noSePudoReproducir(Object error) {
    return 'Lecture impossible : $error';
  }

  @override
  String get bajandoElVolumen => 'Baisse du volume...';

  @override
  String fadeOutS(Object segundos) {
    return 'Fondu de sortie ($segundos s)';
  }

  @override
  String get detener => 'Arrêter';

  @override
  String get modoClaroOscuroParaEl =>
      'Mode clair/sombre (pour le reste de l’app)';

  @override
  String get colorDeLaApp => 'Couleur de l’app';

  @override
  String get comunicacionEnVivoEntreMusicos =>
      'Communication en direct\nentre musiciens et ingénieurs du son';

  @override
  String get iniciarSesion => 'Se connecter';

  @override
  String get crearCuenta => 'Créer un compte';

  @override
  String get entrarComoInvitado => 'Entrer en tant qu’invité';

  @override
  String get tiempoReal => 'Temps réel';

  @override
  String get sincronizacionInstantanea => 'Synchronisation\ninstantanée';

  @override
  String get urgente => 'Urgent';

  @override
  String get alertasVisualesYSonoras => 'Alertes visuelles\net sonores';

  @override
  String get multiSala => 'Multi-salle';

  @override
  String get manejaVariasBandasYShows => 'Gérez plusieurs\ngroupes et concerts';

  @override
  String get setlistEnVivo => 'Setlist en direct';

  @override
  String get listaDeTemasCompartida => 'Liste de morceaux\npartagée';

  @override
  String get completaEmailYContrasena =>
      'Renseignez l’e-mail et le mot de passe.';

  @override
  String get completaTuPerfil => 'Complétez votre profil';

  @override
  String get tuNombre => 'Votre nom';

  @override
  String get requerido => 'Obligatoire';

  @override
  String get tuRolEjSonidistaGuitarrista =>
      'Votre rôle (ex. : ingé son, guitariste)';

  @override
  String get guardar => 'Enregistrer';

  @override
  String get recuperarContrasena => 'Récupérer le mot de passe';

  @override
  String get tuEmail => 'Votre e-mail';

  @override
  String get cancelar => 'Annuler';

  @override
  String get enviarEmail => 'Envoyer l’e-mail';

  @override
  String get teEnviamosUnEmailPara =>
      'Nous vous avons envoyé un e-mail pour réinitialiser votre mot de passe.';

  @override
  String get tuRolEjSonidistaGuitarrista2 =>
      'Votre rôle (ex. : ingé son, guitariste, choriste)';

  @override
  String get email => 'E-mail';

  @override
  String get emailInvalido => 'E-mail invalide';

  @override
  String get contrasena => 'Mot de passe';

  @override
  String get minimo6Caracteres => '6 caractères minimum';

  @override
  String get olvidasteTuContrasena => 'Mot de passe oublié ?';

  @override
  String get registrarme => 'S’INSCRIRE';

  @override
  String get iniciarSesion2 => 'SE CONNECTER';

  @override
  String get yaTenesCuentaIniciarSesion => 'Déjà un compte ? Connectez-vous';

  @override
  String get noTenesCuentaRegistrarme => 'Pas de compte ? Inscrivez-vous';

  @override
  String get continuarConGoogle => 'Continuer avec Google';

  @override
  String get oConTuCorreo => 'ou avec votre e-mail';

  @override
  String get continuarSinCuenta => 'Continuer sans compte';

  @override
  String get cerrarSesionDeCuenta => 'Se déconnecter du compte';

  @override
  String sesion(Object usuario) {
    return 'Session : $usuario';
  }

  @override
  String get crearNuevaSala => 'CRÉER UNE NOUVELLE SALLE';

  @override
  String get unirmeASala => 'REJOINDRE UNE SALLE';

  @override
  String get misSalas => 'MES SALLES';

  @override
  String get misFrases => 'MES PHRASES';

  @override
  String get miRepertorio => 'MON RÉPERTOIRE';

  @override
  String get misSecuencias => 'MES SÉQUENCES';

  @override
  String get accesoSonidista => 'ACCÈS INGÉ SON';

  @override
  String get elegiLaIdentidadVisualDe =>
      'Choisissez l’identité visuelle de l’app. Elle est conservée sur cet appareil.';

  @override
  String get marcaAlMenosUnRol => 'Cochez au moins un rôle.';

  @override
  String errorAlIngresar(Object error) {
    return 'Erreur de connexion : $error';
  }

  @override
  String get configurarSala => 'Configurer la salle';

  @override
  String get tuPinDeSala => 'Le PIN de votre salle';

  @override
  String get pinCopiado => 'PIN copié';

  @override
  String get tuNombre2 => 'Votre nom';

  @override
  String get empezar => 'COMMENCER';

  @override
  String get unirseASala => 'Rejoindre une salle';

  @override
  String get codigoDeSala8Caracteres => 'Code de la salle (8 caractères)';

  @override
  String get unirme => 'REJOINDRE';

  @override
  String get nombreParaEstaSala => 'Nom de cette salle';

  @override
  String get ejBandaXEnsayoJueves => 'Ex. : Groupe X - Répétition du jeudi';

  @override
  String get misSalas2 => 'Mes salles';

  @override
  String get necesitasIniciarSesionParaTener =>
      'Vous devez vous connecter pour avoir un historique de salles.';

  @override
  String get guardarUnHistorialDeVarias =>
      'Garder un historique de plusieurs salles/groupes pour y revenir en un clic est une fonction Pro.';

  @override
  String get todaviaNoEntrasteANinguna =>
      'Vous n’avez encore rejoint aucune salle avec ce compte.';

  @override
  String get renombrar => 'Renommer';

  @override
  String get quitarDelHistorial => 'Retirer de l’historique';

  @override
  String get queQueresVerEnLa => 'Que voulez-vous voir dans la salle ?';

  @override
  String get seGuardaEnEsteDispositivo =>
      'Conservé sur cet appareil. Il doit en rester au moins une.';

  @override
  String urgenteEnviado(Object texto) {
    return 'Urgent envoyé ! : $texto';
  }

  @override
  String enviado(Object texto) {
    return 'Envoyé : $texto';
  }

  @override
  String get cerrarSesion => 'Se déconnecter';

  @override
  String get codigoDeSalaCopiado => 'Code de la salle copié';

  @override
  String sala(Object codigoSala) {
    return 'SALLE : $codigoSala';
  }

  @override
  String get pantallaSiempreEncendidaActivado =>
      'Écran toujours allumé : activé';

  @override
  String get pantallaSiempreEncendidaDesactivado =>
      'Écran toujours allumé : désactivé';

  @override
  String get elegirQueVerEnLa => 'Choisir ce qu’on voit dans la salle';

  @override
  String get escribirPedidoPersonalizado =>
      'Écrire une demande personnalisée...';

  @override
  String get pedidoUrgenteActivado => 'Demande urgente : activée';

  @override
  String get marcarElProximoPedidoComo =>
      'Marquer la prochaine demande comme urgente';

  @override
  String get misUltimosPedidos => 'MES DERNIÈRES DEMANDES';

  @override
  String error(Object error) {
    return 'Erreur : $error';
  }

  @override
  String get sinPedidosPropios => 'Aucune demande de votre part';

  @override
  String eliminandoPedido(Object pedido) {
    return 'Suppression de la demande : « $pedido »';
  }

  @override
  String consola(Object respuesta) {
    return 'Console : $respuesta';
  }

  @override
  String get desdeMiBiblioteca => 'Depuis ma bibliothèque';

  @override
  String get buscarEnBibliotecasDeLa =>
      'Chercher dans les bibliothèques de la salle';

  @override
  String get necesitasIniciarSesionParaUsar =>
      'Vous devez vous connecter pour utiliser votre bibliothèque.';

  @override
  String get tuBibliotecaEstaVacia => 'Votre bibliothèque est vide.';

  @override
  String get titulo => 'Titre...';

  @override
  String get tonalidad => 'Tonalité...';

  @override
  String get sinResultados => 'Aucun résultat.';

  @override
  String get noSePudoBuscarIntenta =>
      'Recherche impossible. Réessayez dans un instant.';

  @override
  String get todaviaNoHayBibliotecasPara =>
      'Aucune bibliothèque à explorer dans cette salle pour l’instant.';

  @override
  String de(Object propietario) {
    return 'de $propietario';
  }

  @override
  String get elSetlistEstaVacioNo =>
      'La setlist est vide, il n’y a rien à exporter.';

  @override
  String setlistSala(Object codigoSala) {
    return 'Setlist — Salle $codigoSala\n\n';
  }

  @override
  String get exportarSetlist => 'Exporter la setlist';

  @override
  String get copiadoAlPortapapeles => 'Copié dans le presse-papiers';

  @override
  String get copiar => 'Copier';

  @override
  String setlistSala2(Object codigoSala) {
    return 'Setlist - Salle $codigoSala';
  }

  @override
  String get compartir => 'Partager';

  @override
  String get cerrar => 'Fermer';

  @override
  String agregado(Object titulo) {
    return 'Ajouté : $titulo';
  }

  @override
  String get todaviaNoHayTemasEn =>
      'Aucun morceau dans la liste pour l’instant.';

  @override
  String get cambiarEstadoDelTema => 'Changer l’état du morceau';

  @override
  String get pendiente => 'Suivant';

  @override
  String get pausadoCorteTecnico => 'En attente';

  @override
  String get tocado => 'Terminé';

  @override
  String get pausado => 'EN ATTENTE';

  @override
  String get proximo => 'SUIVANT';

  @override
  String subidoPor(Object persona) {
    return 'Ajouté par $persona';
  }

  @override
  String get verCifradoTransponer => 'Voir les accords (transposer)';

  @override
  String get exportarCompartirSetlist => 'Exporter / partager la setlist';

  @override
  String get agregarCancion => 'Ajouter un morceau';

  @override
  String get necesitasIniciarSesionParaUsar2 =>
      'Vous devez vous connecter pour utiliser vos séquences.';

  @override
  String get noTenesSecuenciasTodaviaSubilas =>
      'Vous n’avez pas encore de séquences.\nImportez-les dans « Mes séquences » depuis le menu principal.';

  @override
  String get buscarSecuencia => 'Chercher une séquence...';

  @override
  String get yaEstaEnLaSala => 'Déjà dans la salle';

  @override
  String get elegiLasSecuenciasDeHoy => 'Choisissez les séquences du jour';

  @override
  String cargarALaSala(Object cantidad) {
    return 'AJOUTER $cantidad À LA SALLE';
  }

  @override
  String noSePudieronCargar(Object error) {
    return 'Impossible d’ajouter : $error';
  }

  @override
  String get quitarDeLaSala => 'Retirer de la salle';

  @override
  String quitarDeLasSecuenciasDe(Object titulo) {
    return 'Retirer « $titulo » des séquences du jour ? Elle reste dans la bibliothèque de la personne qui l’a importée.';
  }

  @override
  String get quitar => 'Retirer';

  @override
  String noSePudoGuardarEl(Object error) {
    return 'Impossible d’enregistrer le réglage : $error';
  }

  @override
  String get seGuardaParaTodaLa =>
      'Enregistré pour toute la salle. Tonalité, tempo et volume se règlent séparément.';

  @override
  String get tono => 'TONALITÉ (DEMI-TONS)';

  @override
  String get bajarUnSemitono => 'Baisser d’un demi-ton';

  @override
  String get subirUnSemitono => 'Monter d’un demi-ton';

  @override
  String get elCambioDeTonoPor =>
      'Le changement de tonalité ne fonctionne pour l’instant que sur la version web.';

  @override
  String get tempo => 'TEMPO';

  @override
  String get masLento1 => 'Plus lent (1 %)';

  @override
  String get masRapido1 => 'Plus rapide (1 %)';

  @override
  String get volumen => 'VOLUME';

  @override
  String get bajar5 => 'Baisser de 5 %';

  @override
  String get subir5 => 'Monter de 5 %';

  @override
  String get restablecerComoSeSubio => 'Réinitialiser (comme à l’import)';

  @override
  String noSePudieronCargarLas(Object error) {
    return 'Impossible de charger les séquences : $error';
  }

  @override
  String cargadaPor(Object persona) {
    return 'Ajoutée par $persona';
  }

  @override
  String get tonoTempoYVolumen => 'Tonalité, tempo et volume';

  @override
  String get repetir => 'Répéter';

  @override
  String get todaviaNoHaySecuenciasCargadas =>
      'Aucune séquence chargée pour aujourd’hui.';

  @override
  String get todaviaNoHaySecuenciasCargadas2 =>
      'Aucune séquence chargée pour aujourd’hui.\nAppuyez sur + pour les choisir dans « Mes séquences ».';

  @override
  String get cargarSecuenciasDeHoy => 'Charger les séquences du jour';

  @override
  String get nuevaFrase => 'Nouvelle phrase';

  @override
  String get textoDeLaFrase => 'Texte de la phrase';

  @override
  String get agregar => 'Ajouter';

  @override
  String get editarFrase => 'Modifier la phrase';

  @override
  String get misFrases2 => 'Mes phrases';

  @override
  String get necesitasIniciarSesionParaEditar =>
      'Vous devez vous connecter pour modifier vos phrases.';

  @override
  String get todaviaNoTenesFrasesPropias =>
      'Vous n’avez pas encore de phrases personnelles.';

  @override
  String get cargarFrasesPorDefecto => 'Charger les phrases par défaut';

  @override
  String get funcionPro => 'Fonction Pro';

  @override
  String get subirTusPropiasPartiturasCifrados =>
      'Importer vos propres partitions/grilles d’accords en PDF fait partie de Sound Check Pro. Activez votre compte Pro pour utiliser cette fonction.';

  @override
  String get entendido => 'Compris';

  @override
  String errorAlSubir(Object error) {
    return 'Erreur lors de l’import : $error';
  }

  @override
  String get nuevaCancion => 'Nouveau morceau';

  @override
  String get editarCancion => 'Modifier le morceau';

  @override
  String get titulo2 => 'Titre';

  @override
  String get tonalidadOpcional => 'Tonalité (facultatif)';

  @override
  String get cifradoEnTextoOpcionalPara =>
      'Accords en texte (facultatif, pour transposer)';

  @override
  String get pegaLosAcordesAcaEj =>
      'Collez les accords ici. Ex. : [C]Amazing [G]grace...';

  @override
  String get regenerarCifrados => 'Régénérer les accords';

  @override
  String get seVaAVolverA =>
      'Chaque PDF de votre bibliothèque sera relu pour reconstruire la grille d’accords, avec les accords placés comme dans le PDF d’origine.\n\nCela remplace la grille en texte enregistrée pour chaque morceau (y compris ce que vous avez modifié à la main). Les morceaux dont le PDF n’a pas de texte sélectionnable ne sont pas modifiés.';

  @override
  String get regenerar => 'Régénérer';

  @override
  String get preparando => 'Préparation...';

  @override
  String procesandoDe(Object hechas, Object total) {
    return 'Traitement $hechas sur $total...';
  }

  @override
  String actualizadas(Object cantidad) {
    return '$cantidad mis à jour';
  }

  @override
  String sinTextoEnElPdf(Object cantidad) {
    return '$cantidad sans texte dans le PDF';
  }

  @override
  String conError(Object cantidad) {
    return '$cantidad en erreur';
  }

  @override
  String cifrados(Object detalle) {
    return 'Accords : $detalle.';
  }

  @override
  String get eliminarCancion => 'Supprimer le morceau ?';

  @override
  String get seBorraDeTuBiblioteca =>
      'Il sera supprimé de votre bibliothèque. S’il figure dans la setlist d’une salle, il ne s’ouvrira plus.';

  @override
  String get eliminar => 'Supprimer';

  @override
  String get miRepertorio2 => 'Mon répertoire';

  @override
  String get regenerarCifradosDesdeLosPdf =>
      'Régénérer les accords à partir des PDF';

  @override
  String get necesitasIniciarSesionParaTener2 =>
      'Vous devez vous connecter pour avoir votre bibliothèque.';

  @override
  String get subirTusPropiasPartiturasEs =>
      'Importer vos propres partitions est une fonction Pro.';

  @override
  String get masInfo => 'Plus d’infos';

  @override
  String get todaviaNoSubisteNingunaCancion =>
      'Vous n’avez encore importé aucun morceau.';

  @override
  String tonalidad2(Object tonalidad) {
    return 'Tonalité : $tonalidad';
  }

  @override
  String get subirTusPropiasSecuenciasEs =>
      'Importer vos propres séquences fait partie de Sound Check Pro. Activez votre compte Pro pour utiliser cette fonction.';

  @override
  String get archivoDemasiadoGrande => 'Fichier trop volumineux';

  @override
  String get archivosDemasiadoGrandes => 'Fichiers trop volumineux';

  @override
  String elMaximoPorArchivoEs(Object lista, Object limite) {
    return '$lista\n\nLe maximum par fichier est de $limite. Convertissez en MP3 (à 192 kbps, un morceau entier fait environ 6 à 9 Mo) et réimportez, ou importez depuis la version web, qui convertit automatiquement.';
  }

  @override
  String convirtiendoAMp3(Object contador) {
    return 'Conversion en MP3$contador';
  }

  @override
  String convirtiendoAMp32(Object porcentaje, Object contador) {
    return 'Conversion en MP3 $porcentaje %$contador';
  }

  @override
  String subiendo(Object contador) {
    return 'Import en cours$contador';
  }

  @override
  String get secuenciasSubidas => 'Séquences importées';

  @override
  String get algunasSecuenciasNoSeSubieron =>
      'Certaines séquences n’ont pas été importées';

  @override
  String seConvirtieronAMp3Porque(Object limite, Object lista) {
    return 'Ces fichiers ont été convertis en MP3 pour ne pas dépasser $limite ni 192 kbps :\n$lista';
  }

  @override
  String noSePudieronSubir(Object lista) {
    return 'Import impossible :\n$lista';
  }

  @override
  String get renombrarSecuencia => 'Renommer la séquence';

  @override
  String get eliminarSecuencia => 'Supprimer la séquence';

  @override
  String eliminarDeTuBiblioteca(Object titulo) {
    return 'Supprimer « $titulo » de votre bibliothèque ?';
  }

  @override
  String get misSecuencias2 => 'Mes séquences';

  @override
  String get necesitasIniciarSesionParaTener3 =>
      'Vous devez vous connecter pour avoir des séquences.';

  @override
  String errorAlCargar(Object error) {
    return 'Erreur de chargement : $error';
  }

  @override
  String get todaviaNoSubisteSecuenciasToca =>
      'Vous n’avez pas encore importé de séquences.\nAppuyez sur le bouton ci-dessous pour importer vos pistes audio (MP3, WAV, M4A...).';

  @override
  String get subirSecuencias => 'Importer des séquences';

  @override
  String get restablecerTonoOriginal => 'Rétablir la tonalité d’origine';

  @override
  String get sincronizadoConTodaLaSala =>
      'Synchronisé avec toute la salle (touchez pour désynchroniser)';

  @override
  String get desincronizadoCambiosSoloLocalesToca =>
      'Désynchronisé — modifications locales uniquement (touchez pour resynchroniser)';

  @override
  String noSePudoCargarEl(Object error) {
    return 'Impossible de charger le PDF.\n$error';
  }

  @override
  String errorAlIngresarAlPanel(Object error) {
    return 'Erreur d’accès au panneau : $error';
  }

  @override
  String get accesoSonidista2 => 'Accès ingé son';

  @override
  String get pinDeSalaOCrear => 'PIN de la salle ou Créer une salle';

  @override
  String get accederAlPanel => 'ACCÉDER AU PANNEAU';

  @override
  String tuRespuesta(Object respuesta) {
    return 'Votre réponse : $respuesta';
  }

  @override
  String get responderPrivado => 'Répondre en privé';

  @override
  String responderA(Object musico) {
    return 'Répondre à $musico';
  }

  @override
  String pedido(Object pedido) {
    return 'Demande : « $pedido »';
  }

  @override
  String get escribirRespuestaPrivada => 'Écrire une réponse privée...';

  @override
  String get enviar => 'Envoyer';

  @override
  String consola2(Object codigoSala) {
    return 'Console : $codigoSala';
  }

  @override
  String get borrarTodo => 'Tout effacer ?';

  @override
  String get no => 'Non';

  @override
  String get si => 'Oui';

  @override
  String get agrupadoPorRolActivado => 'Groupé par rôle : activé';

  @override
  String get verAgrupadoPorRol => 'Afficher groupé par rôle';

  @override
  String errorDeConexion(Object error) {
    return 'Erreur de connexion : $error';
  }

  @override
  String get esperandoPedidos => 'En attente de demandes...';

  @override
  String get todaviaNoAtendisteNingunPedido =>
      'Vous n’avez traité aucune demande pour l’instant';

  @override
  String get nombreApp => 'Sound Check Pro';

  @override
  String get rolMusico => 'Musicien';

  @override
  String get rolCantante => 'Chanteur';

  @override
  String get rolSonidista => 'Ingénieur du son';

  @override
  String get rolOtro => 'Autre';

  @override
  String rolesYUltimo(String lista, String ultimo) {
    return '$lista et $ultimo';
  }

  @override
  String get paletaEscenarioNombre => 'Scène';

  @override
  String get paletaEscenarioTag => 'Néon cyan et violet';

  @override
  String get paletaConsolaNombre => 'Console';

  @override
  String get paletaConsolaTag => 'Violet, raffiné';

  @override
  String get paletaPlacaNombre => 'Plaque';

  @override
  String get paletaPlacaTag => 'Graphite + ambre VU';

  @override
  String get paletaWashNombre => 'Wash';

  @override
  String get paletaWashTag => 'Bleu canard de projecteur';

  @override
  String get paletaLuzDeTrabajoNombre => 'Lumière de service';

  @override
  String get paletaLuzDeTrabajoTag => 'Contraste maximal';

  @override
  String get paletaCamarinNombre => 'Loge';

  @override
  String get paletaCamarinTag => 'Rose pastel, doux';

  @override
  String get paletaManzanaNombre => 'Pomme';

  @override
  String get paletaManzanaTag => 'Vert pomme, frais';

  @override
  String agregarNCanciones(int n) {
    return 'Ajouter ($n)';
  }

  @override
  String get yaEstaEnElSetlist => 'Déjà dans le setlist';

  @override
  String yaEstaEnElSetlistEnTono(String tono) {
    return 'Déjà dans le setlist en $tono';
  }

  @override
  String get editarCifrado => 'Modifier les accords';

  @override
  String get editorCifradoAyuda =>
      'Faites glisser un accord pour le déplacer et touchez-le pour le corriger. Touchez un espace au-dessus des paroles pour en ajouter un. On modifie dans la tonalité d’origine.';

  @override
  String get acordeHint => 'Accord (ex. Am7)';

  @override
  String get editarLetra => 'Modifier les paroles';

  @override
  String get agregarLineaDebajo => 'Ajouter une ligne dessous';

  @override
  String get agregarNotaOSeccion => 'Ajouter une note ou une section';

  @override
  String get borrarLinea => 'Supprimer la ligne';

  @override
  String get borrarAcorde => 'Supprimer l’accord';

  @override
  String get descartarCambiosPregunta => 'Annuler les modifications ?';

  @override
  String get descartar => 'Annuler';

  @override
  String get seguirEditando => 'Continuer';

  @override
  String get cifradoGuardado => 'Accords enregistrés';

  @override
  String get textoDeLaLinea => 'Texte de la ligne';

  @override
  String get avisoCambioParaTodos =>
      'Tout le monde dans la salle verra ce changement.';

  @override
  String get volverAlOriginal => 'Revenir à l’original';

  @override
  String get volverAlOriginalPregunta =>
      'Revenir aux accords d’origine du PDF ? Vos modifications dans l’éditeur seront perdues.';

  @override
  String get noSePudoLeerElPdf => 'Impossible de lire le texte du PDF.';

  @override
  String get pestanaFrases => 'Phrases';

  @override
  String get pestanaFuentes => 'Sources';

  @override
  String get nombreDeLaFuenteHint => 'Ex. Violon';

  @override
  String get nuevaFuente => 'Nouvelle source';

  @override
  String get editarFuente => 'Modifier la source';

  @override
  String maximoDeFuentes(int n) {
    return 'Vous pouvez avoir jusqu’à $n sources.';
  }

  @override
  String get restablecerFuentes => 'Réinitialiser';

  @override
  String get restablecerFuentesPregunta =>
      'Revenir aux sources par défaut ? Celles que vous avez créées seront perdues.';

  @override
  String get fuentesAyuda =>
      'Ce sont les boutons Plus et Moins des demandes. Appuyez longuement pour les réordonner.';

  @override
  String get frasesAyuda =>
      'Ce sont les boutons de phrases des demandes. Appuyez longuement pour les réordonner.';

  @override
  String get verificaTuCorreo => 'Vérifiez votre e-mail';

  @override
  String verificaTuCorreoDetalle(String correo) {
    return 'Pour voir les plannings où vous avez été ajouté, vous devez vérifier $correo. Ouvrez l’e-mail que nous vous avons envoyé, touchez le lien, puis revenez ici.';
  }

  @override
  String get yaLoVerifique => 'Je l’ai vérifié';

  @override
  String get reenviarCorreo => 'Renvoyer l’e-mail';

  @override
  String correoDeVerificacionEnviado(String correo) {
    return 'Nous avons envoyé un e-mail à $correo. Vérifiez aussi vos spams.';
  }

  @override
  String get correoTodaviaSinVerificar =>
      'Pas encore vérifié. Ouvrez le lien de l’e-mail et réessayez.';

  @override
  String get accesosArrastrarAyuda =>
      'Appuyez longuement sur un bouton et faites-le glisser : pour le réordonner, ou pour le passer de l’accueil au menu ☰ et inversement.';

  @override
  String get accesosInicioVacio =>
      'Plus de boutons sur l’accueil. Faites-en glisser un ici.';

  @override
  String get cronoSoloParticipantes => 'Seulement les participants';

  @override
  String get cronoSoloParticipantesAyuda =>
      'Les autres voient qu’il y a une réunion ce jour-là, mais ne peuvent pas l’ouvrir.';

  @override
  String get cronoMesSoloParticipantes =>
      'Mois réservé aux personnes inscrites';

  @override
  String get cronoFechaSoloParticipantes =>
      'Réservé aux personnes qui participent à cette date.';

  @override
  String get cronoMesSoloParticipantesAyuda =>
      'Quiconque figure à une date du mois voit tout le mois ; les autres voient le mois mais ne peuvent pas l’ouvrir.';

  @override
  String get cronoMesBloqueado =>
      'Ce mois est réservé uniquement aux personnes inscrites au planning';

  @override
  String get atras => 'Retour';

  @override
  String get invertirColores => 'Inverser les couleurs';

  @override
  String get consolaTeRespondio => 'Console · vous a répondu';

  @override
  String cancionesAgregadas(int n) {
    return '$n chansons ajoutées';
  }

  @override
  String get pestanaPedidos => 'Demandes';

  @override
  String get pestanaHistorial => 'Historique';

  @override
  String get pestanaSetlist => 'Setlist';

  @override
  String get pestanaSecuencias => 'Séquences';

  @override
  String get fraseVolumenRetorno => 'Volume du retour';

  @override
  String get fraseVolumenAl2 => 'Volume sur le 2';

  @override
  String get fraseVolumenAl3 => 'Volume sur le 3';

  @override
  String get fraseVolumenAl4 => 'Volume sur le 4';

  @override
  String get fraseVolumenGuitarra => 'Volume de la guitare';

  @override
  String get fraseVolumenTeclado => 'Volume du clavier';

  @override
  String get fraseVolumenTalkback => 'Volume du talkback';

  @override
  String get fraseVolumenPista => 'Volume de la piste';

  @override
  String get fraseVolumenClick => 'Volume du clic';

  @override
  String get fraseVolumenCoordinador => 'Volume du coordinateur';

  @override
  String get fraseVolumenGeneral => 'Volume général';

  @override
  String get fraseListo => 'Prêt';

  @override
  String get tonoOriginal => 'Original';

  @override
  String semitonosConSigno(String signo, int cantidad) {
    String _temp0 = intl.Intl.pluralLogic(
      cantidad,
      locale: localeName,
      other: '$signo$cantidad demi-tons',
      one: '$signo$cantidad demi-ton',
    );
    return '$_temp0';
  }

  @override
  String ajusteTono(String valor) {
    return 'Tonalité $valor';
  }

  @override
  String ajusteTempo(int valor) {
    return 'Tempo $valor %';
  }

  @override
  String ajusteVolumen(int valor) {
    return 'Vol $valor %';
  }

  @override
  String secuenciasParaHoy(int cantidad) {
    String _temp0 = intl.Intl.pluralLogic(
      cantidad,
      locale: localeName,
      other: '$cantidad séquences pour aujourd’hui',
      one: '1 séquence pour aujourd’hui',
    );
    return '$_temp0';
  }

  @override
  String get idioma => 'Langue';

  @override
  String get idiomaDescripcion =>
      'Choisissez la langue de l’app. Elle est conservée sur cet appareil.';

  @override
  String get escribiTuRol => 'Saisissez votre rôle.';

  @override
  String get configuracion => 'Paramètres';

  @override
  String get colores => 'Couleurs';

  @override
  String get escribiTuNombre => 'Saisissez votre nom.';

  @override
  String get escribiElPin => 'Saisissez le PIN de la salle.';

  @override
  String get pinDe8Caracteres => 'Le code comporte 8 caractères.';

  @override
  String get errorSinConexion =>
      'Pas de connexion. Vérifiez votre internet et réessayez.';

  @override
  String get errorSinPermiso => 'Vous n’avez pas l’autorisation de faire cela.';

  @override
  String get errorGenerico => 'Une erreur s’est produite. Réessayez.';

  @override
  String get reintentar => 'Réessayer';

  @override
  String get deshacer => 'Annuler';

  @override
  String get pedidoEliminado => 'Demande supprimée';

  @override
  String get marcarAtendido => 'Marquer comme traitée';

  @override
  String get salirDeLaSala => 'Quitter la salle';

  @override
  String get salirDeLaSalaPregunta => 'Quitter la salle ?';

  @override
  String get salirDeLaSalaDetalle =>
      'Pour revenir, vous aurez besoin du code de la salle.';

  @override
  String get salir => 'Quitter';

  @override
  String get fraseMasVolumen => 'Plus de volume';

  @override
  String get fraseMenosVolumen => 'Moins de volume';

  @override
  String get borrarBusqueda => 'Effacer la recherche';

  @override
  String get borrarTodosLosPedidos => 'Supprimer toutes les demandes';

  @override
  String get entrarComoSonidistaPregunta =>
      'Entrer en tant qu’ingénieur du son ?';

  @override
  String get entrarComoSonidistaDetalle =>
      'Votre rôle mentionne le son. Vous pouvez entrer dans le panneau de l’ingénieur du son ou sur l’écran des demandes.';

  @override
  String get panelDelSonidista => 'Panneau de l’ingénieur du son';

  @override
  String get pantallaDePedidos => 'Écran des demandes';

  @override
  String get pedidoYaNoExiste => 'Cette demande n’existe plus.';

  @override
  String get noHayAcordesParaTransponer => 'Aucun accord à transposer.';

  @override
  String ajustadoPor(String persona) {
    return 'Réglé par $persona';
  }

  @override
  String get sinConexionAviso =>
      'Pas de connexion. Les demandes seront envoyées au retour du réseau.';

  @override
  String get pedidoPendienteSinConexion =>
      'Pas de connexion : la demande sera envoyée au retour du réseau. Ne fermez pas l’app.';

  @override
  String get noSePudoEnviarPedido => 'La demande n’a pas pu être envoyée.';

  @override
  String versionApp(String version) {
    return 'Version $version';
  }

  @override
  String get compartirEnlaceSala => 'Partager le lien de la salle';

  @override
  String enlaceSalaTexto(String enlace) {
    return 'Rejoignez ma salle sur Sound Check Pro : $enlace';
  }

  @override
  String get salaQuitadaDelHistorial => 'Salle retirée de l’historique';

  @override
  String get eliminarCuenta => 'Supprimer mon compte';

  @override
  String get eliminarCuentaExplicacion =>
      'Votre compte, votre profil, vos phrases, votre répertoire et vos séquences (avec les fichiers importés) ainsi que votre historique de salles seront supprimés définitivement. Cette action est irréversible. Les demandes et les salles partagées avec d’autres personnes ne sont pas supprimées.';

  @override
  String get eliminarCuentaContrasena => 'Mot de passe actuel (pour confirmer)';

  @override
  String get eliminarDefinitivamente => 'Supprimer définitivement';

  @override
  String get eliminarCuentaPregunta => 'Supprimer votre compte pour toujours ?';

  @override
  String get eliminandoCuenta => 'Suppression de votre compte…';

  @override
  String get cuentaEliminada => 'Votre compte et vos données ont été supprimés';

  @override
  String get noSePudoEliminarCuenta =>
      'Impossible de supprimer le compte. Vérifiez votre connexion et réessayez.';

  @override
  String get alertas => 'Alertes de demandes';

  @override
  String get alertasExplicacion =>
      'Comment la console vous prévient à l’arrivée d’une demande. Les urgentes sonnent deux fois, vibrent plus fort et clignotent en rouge.';

  @override
  String get alertaSonido => 'Son';

  @override
  String get alertaVolumen => 'Volume de l’alerte';

  @override
  String get alertaVibracion => 'Vibration';

  @override
  String get alertaDestello => 'Clignotement rouge si urgent';

  @override
  String get probarAlerta => 'Tester l’alerte';

  @override
  String get probarAlertaUrgente => 'Tester l’alerte urgente';

  @override
  String get respuestasRapidas => 'Réponses rapides';

  @override
  String get respRapidaYaEsta => 'C’est fait';

  @override
  String get respRapidaUnMomento => 'Un instant';

  @override
  String get respRapidaLoVeo => 'Je m’en occupe';

  @override
  String get respRapidaNoPuedoAhora => 'Pas possible maintenant';

  @override
  String get respRapidaRevisaCable => 'Vérifie ton câble';

  @override
  String get pedidoEnviado => 'Envoyé';

  @override
  String get pedidoVisto => 'Vu par l’ingénieur son';

  @override
  String get pedidoAtendido => 'Traité';

  @override
  String get masOpciones => 'Plus d’options';

  @override
  String get modoShow => 'Mode concert (verrouiller l’écran)';

  @override
  String get modoShowDesbloquear => 'Maintenez le cadenas pour déverrouiller';

  @override
  String get alertas2 => 'Alertes';

  @override
  String listosSinConexion(int listos, int total) {
    return 'Hors ligne : $listos sur $total morceaux prêts';
  }

  @override
  String get aceptarYSubir => 'Accepter';

  @override
  String get omitirEste => 'Ignorer celui-ci';

  @override
  String get cancelarTodos => 'Tout annuler';

  @override
  String get subiendoArchivo => 'Envoi…';

  @override
  String progresoCola(int actual, int total) {
    return '$actual sur $total';
  }

  @override
  String resumenSubidos(int cantidad) {
    String _temp0 = intl.Intl.pluralLogic(
      cantidad,
      locale: localeName,
      other: '$cantidad envoyés',
      one: '1 envoyé',
    );
    return '$_temp0';
  }

  @override
  String resumenOmitidos(int cantidad) {
    String _temp0 = intl.Intl.pluralLogic(
      cantidad,
      locale: localeName,
      other: '$cantidad ignorés',
      one: '1 ignoré',
    );
    return '$_temp0';
  }

  @override
  String resumenSinProcesar(int cantidad) {
    String _temp0 = intl.Intl.pluralLogic(
      cantidad,
      locale: localeName,
      other: '$cantidad non traités',
      one: '1 non traité',
    );
    return '$_temp0';
  }

  @override
  String cantidadCanciones(int cantidad) {
    String _temp0 = intl.Intl.pluralLogic(
      cantidad,
      locale: localeName,
      other: '$cantidad morceaux',
      one: '1 morceau',
    );
    return '$_temp0';
  }

  @override
  String noSeEncontraronCanciones(String busqueda) {
    return 'Aucun morceau trouvé pour « $busqueda »';
  }

  @override
  String get volverAlVisor => 'Retour au morceau';

  @override
  String archivoPesaMasDelMaximo(Object tamano, Object maximo) {
    return 'Le fichier fait $tamano et le maximum est de $maximo. Essayez une version plus légère.';
  }

  @override
  String espacioInsuficiente(Object usado, Object cuota) {
    return 'Espace insuffisant : vous utilisez $usado sur $cuota. Supprimez des morceaux ou des séquences pour libérer de la place.';
  }

  @override
  String get compartirSalaTitulo => 'Partager la salle';

  @override
  String get compartirSalaAyuda =>
      'Scannez le code avec la caméra du téléphone pour rejoindre, ou partagez le lien.';

  @override
  String corregirAcordes(int cantidad, String ejemplos) {
    String _temp0 = intl.Intl.pluralLogic(
      cantidad,
      locale: localeName,
      other: 'Corriger $cantidad accords mal écrits',
      one: 'Corriger 1 accord mal écrit',
    );
    return '$_temp0 ($ejemplos)';
  }

  @override
  String get exportarChordPro => 'Exporter le répertoire (ChordPro)';

  @override
  String get exportarCopia => 'Enregistrer une copie de sauvegarde';

  @override
  String get importarTexto => 'Importer des chansons depuis du texte';

  @override
  String get nadaParaExportar => 'Aucune chanson avec accords à exporter';

  @override
  String get importarSinCanciones => 'Aucune chanson trouvée dans les fichiers';

  @override
  String importarArchivoMal(String archivo) {
    return 'Impossible de lire $archivo';
  }

  @override
  String get comoFunciona => 'Comment ça marche';

  @override
  String get vacioRepertorioTitulo => 'Votre répertoire est vide';

  @override
  String get vacioRepertorioAyuda =>
      'Importez vos PDF de paroles et d’accords, ou des chansons depuis un fichier texte avec le menu ci-dessus.';

  @override
  String get subirUnPdf => 'Importer un PDF';

  @override
  String get vacioSetlistTitulo =>
      'Aucune chanson dans la liste pour l’instant';

  @override
  String get vacioSetlistAyuda =>
      'Touchez + pour ajouter des chansons de votre répertoire ou des bibliothèques de la salle.';

  @override
  String get vacioSalasTitulo => 'Vous n’avez rejoint aucune salle';

  @override
  String get vacioSalasAyuda =>
      'Quand vous rejoindrez une salle, elle apparaîtra ici pour y revenir vite.';

  @override
  String get instalarApp => 'Installer sur le téléphone';

  @override
  String get instalarAppTitulo => 'Installer l’application';

  @override
  String get instalarIphone =>
      'iPhone : ouvrez cette page dans Safari, touchez Partager et choisissez « Sur l’écran d’accueil ».';

  @override
  String get instalarAndroid =>
      'Android : dans Chrome, touchez le menu ⋮ et choisissez « Installer l’application » ou « Ajouter à l’écran d’accueil ».';

  @override
  String get autoDesplazamiento => 'Défilement automatique';

  @override
  String get velocidadLenta => 'Lent';

  @override
  String get velocidadNormal => 'Normal';

  @override
  String get velocidadRapida => 'Rapide';

  @override
  String comprimiendoAudio(Object contador) {
    return 'Compression de l\'audio$contador';
  }

  @override
  String comprimiendoAudio2(Object porcentaje, Object contador) {
    return 'Compression de l\'audio $porcentaje %$contador';
  }

  @override
  String seComprimieronAudios(Object lista) {
    return 'Compressés pour économiser de l\'espace (AAC, jusqu\'à 128 kbps) :\n$lista';
  }

  @override
  String get audioNoSoportado =>
      'Impossible de lire cet audio. Essayez un MP3 ou un WAV 16 bits.';

  @override
  String audioMuyLargo(Object limite) {
    return 'Cet audio est trop long pour tenir dans $limite. Essayez un audio plus court ou découpez-le.';
  }

  @override
  String archivoCompartidoIlegible(Object nombre) {
    return 'Impossible de lire « $nombre » ou il dépasse 12 Mo.';
  }

  @override
  String get soloAppPaga => 'App payante uniquement';

  @override
  String get planPro => 'Offre Pro';

  @override
  String get planProSubtitulo => 'Plus d’outils pour votre groupe';

  @override
  String get planProRepertorio =>
      'Mon répertoire sans limite : la version gratuite permet jusqu’à 4 PDF.';

  @override
  String get planProSecuencias =>
      'Mes séquences sans limite : la version gratuite permet jusqu’à 3 pistes audio.';

  @override
  String get planProTono =>
      'Monter et baisser la tonalité des grilles et des pistes ; tout le monde dans la salle la voit et l’entend.';

  @override
  String get planProPrecio => 'Prix : bientôt disponible';

  @override
  String get planProTuPlanPro => 'Votre offre : Pro';

  @override
  String get planProTuPlanGratis => 'Votre offre : gratuite';

  @override
  String get planProSiempreGratis =>
      'Toujours gratuit : créer et rejoindre des salles, envoyer et recevoir des demandes, le setlist et vos phrases.';

  @override
  String get accesosInicioTitulo => 'Écran d’accueil';

  @override
  String get accesosInicioSoloPro => 'Disponible avec la version Pro.';

  @override
  String get proGratisTitulo => 'Pro gratuit';

  @override
  String get proGratisAyuda =>
      'Les personnes avec ces e-mails ont Pro sans payer. Elles doivent se connecter à l’app avec ce même e-mail (vérifié).';

  @override
  String get proGratisMail => 'E-mail';

  @override
  String get proGratisNota => 'Note (facultatif)';

  @override
  String get proGratisMailInvalido => 'Cet e-mail ne semble pas valide.';

  @override
  String get proGratisAgregado => 'Ajouté.';

  @override
  String get proGratisQuitado => 'Retiré.';

  @override
  String get proGratisQuitarTitulo => 'Retirer le Pro gratuit de cet e-mail ?';

  @override
  String get proGratisVacio => 'Vous n’avez encore ajouté personne.';

  @override
  String get planProEspacio =>
      'Plus d’espace pour vos fichiers : 2 Go par compte.';

  @override
  String limiteGratisPdfs(int n) {
    return 'La version gratuite permet de garder jusqu’à $n PDF. Avec Pro, sans limite.';
  }

  @override
  String limiteGratisSecuencias(int n) {
    return 'La version gratuite permet de garder jusqu’à $n séquences. Avec Pro, sans limite.';
  }

  @override
  String limiteGratisSubidos(int n) {
    return 'À cause de la limite de la version gratuite, seuls les $n premiers sont envoyés.';
  }

  @override
  String get fueraDelCupoGratis =>
      'Hors du quota de la version gratuite. Il reste enregistré et revient avec Pro.';

  @override
  String get tonoSoloPro => 'Changer la tonalité est une fonction Pro.';

  @override
  String misSalasLimiteGratis(int n) {
    return 'La version gratuite garde vos $n dernières salles. Avec Pro, toutes.';
  }

  @override
  String get planProSalas =>
      'Mes salles sans limite : la version gratuite garde les 2 dernières.';

  @override
  String get salaYaNoExiste =>
      'Cette salle n’existe plus : elle a été supprimée après une longue inactivité.';

  @override
  String get escanearQr => 'Scanner le QR';

  @override
  String get escanearQrAyuda => 'Pointez la caméra vers le QR de la salle.';

  @override
  String get qrNoEsDeSala =>
      'Ce QR n’est pas celui d’une salle Sound Check Pro.';

  @override
  String get camaraNoDisponible =>
      'Impossible d’utiliser la caméra. Vérifiez l’autorisation ou saisissez le code.';

  @override
  String get notaDeSonido => 'Note de son';

  @override
  String get notaDeSonidoHint => 'Ex : monter la guitare pendant le solo';

  @override
  String get temaActualTitulo => 'Morceau en cours';

  @override
  String temaSiguiente(String titulo) {
    return 'Suivant : $titulo';
  }

  @override
  String get eliminarTodoRepertorio => 'Supprimer tout le répertoire';

  @override
  String get eliminarTodoPregunta =>
      'Supprimer tous les morceaux de votre répertoire ?';

  @override
  String get eliminarTodoAviso =>
      'Les fichiers PDF sont aussi supprimés. Action irréversible.';

  @override
  String eliminarTodoHecho(int n) {
    return '$n morceaux supprimés';
  }

  @override
  String get eliminarTodoNada => 'Aucun morceau à supprimer';

  @override
  String get eliminarTodasSecuencias => 'Supprimer toutes mes séquences';

  @override
  String get eliminarTodasSecuenciasPregunta =>
      'Supprimer toutes vos séquences ?';

  @override
  String get eliminarTodasSecuenciasAviso =>
      'Les fichiers audio sont aussi supprimés. Action irréversible.';

  @override
  String eliminarTodasSecuenciasHecho(int n) {
    return '$n séquences supprimées';
  }

  @override
  String get eliminarTodasSecuenciasNada => 'Aucune séquence à supprimer';

  @override
  String get seGuardaEnTuBiblioteca =>
      'Enregistré dans votre bibliothèque et utilisé quand vous la lisez ici.';

  @override
  String get fraseSubimeRetorno => 'Monte mon retour';

  @override
  String get fraseBajameRetorno => 'Baisse mon retour';

  @override
  String get fraseNoMeEscucho => 'Je ne m’entends pas';

  @override
  String get fraseHayAcople => 'Il y a du larsen';

  @override
  String get fraseHayZumbido => 'Il y a un bourdonnement';

  @override
  String get fraseMasVoz => 'Plus de voix';

  @override
  String get fraseMenosVoz => 'Moins de voix';

  @override
  String get fraseMasReverb => 'Plus de reverb';

  @override
  String get fraseMenosReverb => 'Moins de reverb';

  @override
  String get fraseMicSinSonido => 'Micro sans son';

  @override
  String get fuenteVolumen => 'volume';

  @override
  String get fuenteRetorno => 'retour';

  @override
  String get fuenteVoz => 'voix';

  @override
  String get fuenteGuitarra => 'guitare';

  @override
  String get fuenteTeclado => 'clavier';

  @override
  String get fuenteBajo => 'basse';

  @override
  String get fuenteBateria => 'batterie';

  @override
  String get fuentePista => 'piste';

  @override
  String get fuenteClick => 'click';

  @override
  String get fuenteReverb => 'reverb';

  @override
  String get modoMas => 'Plus';

  @override
  String get modoMenos => 'Moins';

  @override
  String pedirMas(String fuente) {
    return 'Plus de $fuente';
  }

  @override
  String pedirMenos(String fuente) {
    return 'Moins de $fuente';
  }

  @override
  String get planProLanzamiento =>
      'Gratuit pendant le lancement : tout est ouvert à tous, sans les limites ci-dessous. Plus tard, ces limites s’appliqueront à la version gratuite.';

  @override
  String get politicaDePrivacidad => 'Politique de confidentialité';

  @override
  String get noSePudoAbrirElEnlace => 'Impossible d’ouvrir le lien';

  @override
  String get cronograma => 'Planning';

  @override
  String get cronoCrearGrupo => 'Créer un groupe';

  @override
  String get cronoNombreGrupo => 'Nom du groupe';

  @override
  String get cronoPlantilla => 'Partir d’un modèle';

  @override
  String get cronoPlantillaAyuda =>
      'Le modèle ne définit que les colonnes de départ : vous pourrez toutes les modifier ensuite.';

  @override
  String get cronoPlantillaBanda => 'Groupe avec console';

  @override
  String get cronoPlantillaIglesia => 'Église';

  @override
  String get cronoPlantillaEquipo => 'Équipe simple';

  @override
  String get cronoPlantillaBlanco => 'Vide';

  @override
  String get acercaDe => 'À propos';

  @override
  String get acercaNovedades => 'Nouveautés';

  @override
  String get acercaNovedadesSub => 'Ce qui a changé dans cette version';

  @override
  String get acercaReportar => 'Signaler un problème';

  @override
  String get acercaReportarSub =>
      'Ouvre votre e-mail avec la version et l’appareil';

  @override
  String get acercaSoporte => 'Contacter le support';

  @override
  String get acercaSoporteSub => 'Écrivez-nous vos questions';

  @override
  String get acercaReporteAsunto => 'Problème dans Sound Check Pro';

  @override
  String get acercaReporteIntro => 'Dites-nous ce qui s’est passé :';

  @override
  String get acercaReporteTecnico => 'Détails techniques (ne pas supprimer) :';

  @override
  String get acercaNovedadesTexto =>
      '• Planning : invitez des membres avec un lien ou un QR et approuvez-les, sans saisir d’e-mails.\n• Salles automatiques pour chaque date : à activer dans les réglages du planning.\n• « Mes prochaines dates » dans Mes salles.\n• Améliorations de sécurité.';

  @override
  String get ejemploTitulo => 'Salle d’exemple';

  @override
  String get ejemploTarjetaSub =>
      'Entraînez-vous sans salle : rien n’est envoyé';

  @override
  String get ejemploAviso =>
      'C’est un entraînement : rien n’est envoyé à personne. Touchez les boutons comme le ferait un musicien.';

  @override
  String get ejemploPaso1 => 'Étape 1 sur 3 : touchez Plus ou Moins';

  @override
  String get ejemploPaso2 => 'Étape 2 sur 3 : choisissez quoi changer';

  @override
  String get ejemploPaso3 =>
      'Étape 3 sur 3 : voyez la réponse de l’ingénieur du son';

  @override
  String get ejemploRespuesta => 'Console : C’est fait (simulé)';

  @override
  String get ejemploFin =>
      'Voilà ! Dans une vraie salle, les demandes fonctionnent ainsi.';

  @override
  String get ejemploBotonReal => 'Rejoindre une vraie salle';

  @override
  String get ejemploRepetir => 'Réessayer';

  @override
  String get estadTitulo => 'Aider à améliorer l’appli';

  @override
  String get estadSub =>
      'Envoyer des statistiques d’usage anonymes. Sans noms, e-mails ni contenu.';

  @override
  String get estadQueSeEnvia => 'Ce qui est envoyé';

  @override
  String get estadDetalle =>
      'On compte seulement qu’une fonction a été utilisée : créer une salle, rejoindre une salle, envoyer une demande, ouvrir le planning ou s’entraîner dans la salle d’exemple. Google Analytics enregistre aussi des données techniques générales, comme le modèle du téléphone, la langue et le pays approximatif. Les noms, e-mails, codes de salle et ce que vous écrivez ne sont jamais envoyés, et l’identifiant publicitaire n’est pas utilisé. Vous pouvez le désactiver à tout moment.';

  @override
  String get estadPreguntaTitulo => 'Vous nous aidez à progresser ?';

  @override
  String get estadPreguntaTexto =>
      'Nous pouvons mesurer, de façon anonyme, les écrans utilisés pour savoir quoi corriger en premier. Aucun nom, e-mail ni texte saisi n’est envoyé. Vous pouvez changer cela à tout moment dans Réglages.';

  @override
  String get estadNo => 'Non merci';

  @override
  String get estadSi => 'Oui, aider';

  @override
  String get consolaMensaje => 'Console · message';

  @override
  String get sinConexionAvisoConsola =>
      'Pas de connexion : les demandes peuvent ne pas vous parvenir. Vérifiez votre internet.';

  @override
  String get escenarioPestana => 'Scène';

  @override
  String get escenarioNombreDefecto => 'Scène de la salle';

  @override
  String get escenarioNombre => 'Nom de la scène';

  @override
  String get escenarioVacio =>
      'Il n’y a pas encore de plan de scène dans cette salle. Créez-le pour que l’ingénieur du son voie comment le groupe est installé.';

  @override
  String get escenarioNecesitaCuenta =>
      'Il n’y a pas encore de plan de scène dans cette salle. Il faut un compte enregistré pour le créer.';

  @override
  String get escenarioCrear => 'Créer la scène';

  @override
  String get escenarioErrorCarga => 'Impossible de charger la scène.';

  @override
  String get escenarioGuardado => 'Enregistré';

  @override
  String get escenarioPendiente => 'Modifications non enregistrées';

  @override
  String get escenarioGuardando => 'Enregistrement…';

  @override
  String get escenarioSinConexion =>
      'Hors ligne : enregistrement au retour de la connexion';

  @override
  String get escenarioErrorGuardar => 'Impossible d’enregistrer.';

  @override
  String get escenarioConflicto => 'La scène a changé sur un autre appareil.';

  @override
  String get escenarioRecargar => 'Recharger';

  @override
  String get escenarioSoloDueno =>
      'Seule la personne qui a créé la scène peut la modifier.';

  @override
  String get escenarioPlanoVacio =>
      'Touchez un élément ci-dessous pour l’ajouter.';

  @override
  String get escenarioTocaUnElemento =>
      'Touchez un élément du plan pour voir ses détails.';

  @override
  String get escenarioFondo => 'FOND DE SCÈNE';

  @override
  String escenarioMaximo(int n) {
    return 'Vous avez atteint le maximum de $n éléments.';
  }

  @override
  String escenarioCanalN(int n) {
    return 'Canal $n';
  }

  @override
  String escenarioCanalCorto(int n) {
    return 'Ca $n';
  }

  @override
  String get escenarioEliminar => 'Supprimer la scène';

  @override
  String get escenarioEliminarConfirma =>
      'Supprimer la scène de cette salle ? Action irréversible.';

  @override
  String get escenarioElementoNombre => 'Nom';

  @override
  String get escenarioElementoIntegrante => 'Musicien';

  @override
  String get escenarioElementoCanal => 'Canal';

  @override
  String get escenarioElementoConexion => 'Micro ou connexion';

  @override
  String get escenarioElementoNotas => 'Notes';

  @override
  String get escenarioElementoEliminar => 'Supprimer l’élément';

  @override
  String get escenarioTipoVoz => 'Chant';

  @override
  String get escenarioTipoCoro => 'Choriste';

  @override
  String get escenarioTipoGuitarra => 'Guitare';

  @override
  String get escenarioTipoBajo => 'Basse';

  @override
  String get escenarioTipoTeclado => 'Clavier';

  @override
  String get escenarioTipoBateria => 'Batterie';

  @override
  String get escenarioTipoPercusion => 'Percussions';

  @override
  String get escenarioTipoMonitor => 'Retour de scène';

  @override
  String get escenarioTipoOtro => 'Autre';

  @override
  String escenarioNElementos(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n éléments',
      one: '1 élément',
    );
    return '$_temp0';
  }

  @override
  String escenarioNSinCanal(int n) {
    return '$n sans canal';
  }

  @override
  String get escenarioSinCanal => 'Sans canal';

  @override
  String get escenarioTodosConCanal => 'Tous ont un canal';

  @override
  String get escenarioVerLista => 'Voir en liste';

  @override
  String get escenarioVerPlano => 'Voir le plan';

  @override
  String escenarioActualizado(String fecha) {
    return 'Mis à jour : $fecha';
  }

  @override
  String get escenarioSinElementos => 'La scène n’a pas encore d’éléments.';

  @override
  String get escenarioVistaPlano => 'Plan';

  @override
  String get escenarioVistaEntradas => 'Input List';

  @override
  String get inputVacia =>
      'Il n’y a pas encore de canaux. Générez la liste à partir de la scène ou ajoutez des canaux à la main.';

  @override
  String get inputVaciaConsulta =>
      'La personne qui a créé la scène n’a pas encore préparé la Input List.';

  @override
  String get inputGenerar => 'Générer depuis la scène';

  @override
  String get inputAgregar => 'Ajouter un canal';

  @override
  String inputGeneradas(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n canaux ajoutés.',
      one: '1 canal ajouté.',
      zero: 'Aucun nouvel élément à ajouter.',
    );
    return '$_temp0';
  }

  @override
  String inputNCanales(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n canaux',
      one: '1 canal',
    );
    return '$_temp0';
  }

  @override
  String inputNRepetidos(int n) {
    return '$n avec numéro en double';
  }

  @override
  String inputNIncompletos(int n) {
    return '$n incomplets';
  }

  @override
  String inputNSinElemento(int n) {
    return '$n sans élément sur le plan';
  }

  @override
  String get inputTodoBien => 'Tout est complet';

  @override
  String get inputCampoFuente => 'Source';

  @override
  String get inputCampoMicrofono => 'Micro';

  @override
  String get inputCampoDI => 'Boîtier de direct (DI)';

  @override
  String get inputCampoSoporte => 'Pied';

  @override
  String get inputNotaSonido => 'Note du son';

  @override
  String get inputNotaSonidoAyuda =>
      'Toute personne de la salle peut laisser une note au propriétaire de la scène.';

  @override
  String get inputSoporteNinguno => 'Aucun';

  @override
  String get inputSoportePieAlto => 'Grand pied';

  @override
  String get inputSoportePieBajo => 'Petit pied';

  @override
  String get inputSoporteBoom => 'Perche (boom)';

  @override
  String get inputSoporteClip => 'Pince (clip)';

  @override
  String get inputSubir => 'Monter';

  @override
  String get inputBajar => 'Descendre';

  @override
  String get inputEliminar => 'Supprimer le canal';

  @override
  String inputMaximo(int n) {
    return 'Vous avez atteint le maximum de $n canaux.';
  }

  @override
  String get inputRepetido => 'Numéro en double';

  @override
  String get inputIncompleto => 'Micro ou DI manquant';

  @override
  String get inputSinElemento => 'Sans élément sur le plan';

  @override
  String get inputNuevoCanal => 'Nouveau canal';

  @override
  String get inputFuenteBombo => 'Grosse caisse';

  @override
  String get inputFuenteCaja => 'Caisse claire';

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
  String get inputTocaUnCanal => 'Touchez un canal pour voir ses détails.';

  @override
  String get riderBoton => 'Rider PDF';

  @override
  String get riderTitulo => 'Rider technique';

  @override
  String get riderPlano => 'Plan de scène';

  @override
  String get riderIntegrantes => 'Membres et instruments';

  @override
  String get riderObservaciones => 'Remarques';

  @override
  String get riderPublico => 'Public';

  @override
  String get riderSinDatos => 'Pas encore de données.';

  @override
  String get riderColElemento => 'Élément';

  @override
  String get riderColIntegrante => 'Membre';

  @override
  String get riderColConexion => 'Connexion';

  @override
  String get riderColNotas => 'Notes';

  @override
  String get riderColCanal => 'Canal';

  @override
  String get riderColFuente => 'Source';

  @override
  String get riderColMicrofono => 'Micro';

  @override
  String get riderColSoporte => 'Pied';

  @override
  String riderGeneradoCon(String fecha) {
    return 'Créé avec Sound Check Pro · $fecha';
  }

  @override
  String riderPagina(int n, int total) {
    return 'Page $n sur $total';
  }

  @override
  String get riderCompartir => 'Partager';

  @override
  String get riderGenerando => 'Création du PDF…';

  @override
  String get riderError => 'Impossible de créer le PDF. Réessayez.';

  @override
  String get riderErrorCompartir => 'Impossible de partager le PDF.';

  @override
  String get riderObsCampo => 'Remarques du rider';

  @override
  String get riderObsAyuda =>
      'Elles figurent dans le PDF. N\'ajoutez ni téléphone ni e-mail.';

  @override
  String get monitoreoBoton => 'Retours';

  @override
  String get monitoreoAviso =>
      'Ce sont des préférences et des demandes pour l\'ingénieur du son : l\'appli ne contrôle pas le volume réel d\'une console.';

  @override
  String get monitoreoMio => 'Mon retour';

  @override
  String get monitoreoNombre => 'Mon nom';

  @override
  String get monitoreoCual => 'Retour';

  @override
  String get monitoreoSinAsignar => 'Non attribué';

  @override
  String monitoreoMonitorN(int n) {
    return 'Retour $n';
  }

  @override
  String get monitoreoQueQuiero => 'Ce que je veux entendre';

  @override
  String get monitoreoNivelSin => 'Non indiqué';

  @override
  String get monitoreoNivelNada => 'Rien';

  @override
  String get monitoreoNivelPoco => 'Peu';

  @override
  String get monitoreoNivelNormal => 'Normal';

  @override
  String get monitoreoNivelMas => 'Plus';

  @override
  String get monitoreoClick => 'Click';

  @override
  String get monitoreoPistas => 'Pistes';

  @override
  String get monitoreoNota => 'Note pour l\'ingénieur du son';

  @override
  String get monitoreoGuardar => 'Enregistrer';

  @override
  String get monitoreoGuardado => 'Préférences enregistrées';

  @override
  String get monitoreoErrorGuardar =>
      'Impossible d\'enregistrer les préférences.';

  @override
  String get monitoreoResumen => 'Résumé pour l\'ingénieur du son';

  @override
  String get monitoreoResumenVacio =>
      'Personne n\'a encore indiqué de préférences.';

  @override
  String get monitoreoSinMonitor => 'Aucun retour attribué';

  @override
  String get monitoreoSinNombre => 'Sans nom';

  @override
  String get monitoreoTiempoReal =>
      'Pour demander quelque chose tout de suite, utilisez Demandes.';

  @override
  String get eventoBoton => 'Événements';

  @override
  String get eventoVacio =>
      'Aucun événement pour l\'instant. Créez le premier pour réunir la scène, le setlist et les retours d\'un show.';

  @override
  String get eventoVacioConsulta => 'Aucun événement n\'a encore été ajouté.';

  @override
  String get eventoNuevo => 'Nouvel événement';

  @override
  String get eventoNombre => 'Nom';

  @override
  String get eventoFecha => 'Date';

  @override
  String get eventoHora => 'Heure';

  @override
  String get eventoLugar => 'Lieu';

  @override
  String get eventoNotas => 'Notes';

  @override
  String get eventoEstado => 'Statut';

  @override
  String get eventoEstadoPreparacion => 'En préparation';

  @override
  String get eventoEstadoConfirmado => 'Confirmé';

  @override
  String get eventoEstadoRealizado => 'Réalisé';

  @override
  String get eventoEstadoCancelado => 'Annulé';

  @override
  String get eventoCronograma => 'Calendrier';

  @override
  String get eventoSinVincular => 'Non lié';

  @override
  String get eventoGuardar => 'Enregistrer';

  @override
  String get eventoGuardado => 'Événement enregistré';

  @override
  String get eventoErrorGuardar => 'Impossible d\'enregistrer l\'événement.';

  @override
  String get eventoNombreVacio => 'Saisissez un nom pour l\'événement.';

  @override
  String get eventoDuplicar => 'Dupliquer';

  @override
  String get eventoDuplicado => 'Événement dupliqué';

  @override
  String eventoCopia(String nombre) {
    return '$nombre (copie)';
  }

  @override
  String get eventoEliminar => 'Supprimer l\'événement';

  @override
  String get eventoEliminarConfirma =>
      'Supprimer cet événement ? Action irréversible.';

  @override
  String eventoMaximo(int n) {
    return 'Vous avez atteint le maximum de $n événements par salle.';
  }

  @override
  String get eventoSinFecha => 'Sans date';

  @override
  String get eventoResumen => 'Résumé du show';

  @override
  String get eventoEscenarioTitulo => 'Scène';

  @override
  String get eventoVersionVivo =>
      'En direct : suit les changements de la scène.';

  @override
  String eventoVersionFijada(String fecha) {
    return 'Version figée ($fecha)';
  }

  @override
  String get eventoFijarAviso =>
      'Les nouveaux changements de la scène n\'affectent pas cet événement.';

  @override
  String eventoElementosCanales(int e, int c) {
    return '$e éléments · $c canaux';
  }

  @override
  String get eventoFijar => 'Figer la version';

  @override
  String get eventoFijarDeNuevo => 'Figer à nouveau';

  @override
  String get eventoVolverVivo => 'Revenir au direct';

  @override
  String get eventoIntegrantes => 'Membres';

  @override
  String get eventoSinIntegrantes => 'Aucun membre indiqué sur la scène.';

  @override
  String get eventoSetlist => 'Setlist (en direct)';

  @override
  String eventoSetlistN(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n morceaux',
      one: '1 morceau',
      zero: 'Aucun morceau pour l\'instant',
    );
    return '$_temp0';
  }

  @override
  String eventoMonitoreoN(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n musiciens ont indiqué leurs préférences',
      one: '1 musicien a indiqué ses préférences',
      zero: 'Personne n\'a indiqué de préférences',
    );
    return '$_temp0';
  }

  @override
  String eventoHayReunion(String grupo) {
    return '$grupo : il y a une réunion ce jour-là';
  }

  @override
  String eventoNoHayReunion(String grupo) {
    return '$grupo : aucune réunion ajoutée ce jour-là';
  }

  @override
  String eventoCronogramaSinDato(String grupo) {
    return '$grupo : sans date ou sans accès au calendrier';
  }

  @override
  String get bloqueSet => 'Set';

  @override
  String get bloqueDescanso => 'Pause';

  @override
  String get bloqueCambio => 'Changement de scène';

  @override
  String get tiemposTitulo => 'Durées du show';

  @override
  String get bloqueAgregarSet => 'Ajouter un set';

  @override
  String get bloqueAgregarDescanso => 'Ajouter une pause';

  @override
  String get bloqueAgregarCambio => 'Ajouter un changement de scène';

  @override
  String get bloqueNombre => 'Nom';

  @override
  String get bloqueMenosMinutos => '5 minutes de moins';

  @override
  String get bloqueMasMinutos => '5 minutes de plus';

  @override
  String get bloqueSubir => 'Monter le bloc';

  @override
  String get bloqueBajar => 'Descendre le bloc';

  @override
  String get bloqueEliminar => 'Supprimer le bloc';

  @override
  String bloqueMaximo(int n) {
    return 'Vous avez atteint le maximum de $n blocs par événement.';
  }

  @override
  String tiemposTotal(String duracion) {
    return 'Durée estimée : $duracion';
  }

  @override
  String get tiemposSinPlan => 'Aucun bloc pour l\'instant.';

  @override
  String get eventoObsPost => 'Remarques après le show';

  @override
  String get eventoTabProximos => 'À venir';

  @override
  String get eventoTabHistorial => 'Historique';

  @override
  String get eventoHistorialVacio =>
      'Aucun show terminé ou annulé pour l\'instant.';

  @override
  String eventoDuro(String tiempo) {
    return 'A duré $tiempo';
  }

  @override
  String get relojBoton => 'Chronomètre';

  @override
  String get relojIniciar => 'Démarrer';

  @override
  String get relojReanudar => 'Reprendre';

  @override
  String get relojPausar => 'Pause';

  @override
  String get relojFinalizar => 'Terminer';

  @override
  String get relojReiniciar => 'Réinitialiser';

  @override
  String relojAhora(String bloque) {
    return 'Maintenant : $bloque';
  }

  @override
  String relojRestan(String tiempo) {
    return 'Reste $tiempo';
  }

  @override
  String relojTermina(String hora) {
    return 'se termine à $hora';
  }

  @override
  String relojSigue(String bloque, int min) {
    return 'Ensuite : $bloque · $min min';
  }

  @override
  String get relojUltimo => 'C\'est le dernier bloc.';

  @override
  String relojExcedido(String tiempo) {
    return 'Vous avez dépassé l\'estimation de $tiempo';
  }

  @override
  String get relojSinPlan => 'Aucun bloc : seul le temps est compté.';

  @override
  String get relojEstadoDetenido => 'Arrêté';

  @override
  String get relojEstadoPausado => 'En pause';

  @override
  String get relojEstadoCorriendo => 'En cours';

  @override
  String relojTerminado(String tiempo) {
    return 'Terminé : a duré $tiempo';
  }

  @override
  String relojAvisoCambio(String bloque) {
    return 'Changement : maintenant $bloque';
  }

  @override
  String get relojSoloDueno =>
      'Seul le propriétaire de la scène contrôle le chronomètre.';

  @override
  String get relojAvisoHora =>
      'Chaque appareil calcule le temps avec sa propre horloge : si elle est mal réglée, un petit écart est possible.';

  @override
  String cronoVacioConCuenta(String correo) {
    return 'Vous n’êtes dans aucun groupe avec le compte $correo. Si le responsable vous a ajouté avec un autre e-mail, demandez-lui d’utiliser celui-ci, ou connectez-vous avec l’e-mail qu’il a utilisé.';
  }

  @override
  String get cronoVacio =>
      'Vous n’êtes dans aucun groupe pour l’instant. Créez-en un ou demandez au responsable de vous ajouter avec votre e-mail.';

  @override
  String get cronoSoloCuentaReal =>
      'Pour utiliser le planning, connectez-vous avec votre compte.';

  @override
  String get cronoRolDueno => 'Responsable';

  @override
  String get cronoRolEditor => 'Éditeur';

  @override
  String get cronoRolMiembro => 'Membre';

  @override
  String get cronoTabMes => 'Mois';

  @override
  String get cronoTabIntegrantes => 'Membres';

  @override
  String get cronoTabAjustes => 'Réglages';

  @override
  String get cronoTodoElMes => 'Tout le mois';

  @override
  String get cronoSoloLoMio => 'Seulement le mien';

  @override
  String get cronoSinReuniones => 'Aucune date ce mois-ci.';

  @override
  String get cronoSinFechasTuyas => 'Vous n’avez aucune date ce mois-ci.';

  @override
  String get cronoNoSosIntegrante =>
      'Votre e-mail n’est pas dans la liste des membres de ce groupe, donc aucune date ne vous concerne. Demandez au responsable de l’ajouter.';

  @override
  String get cronoAgregarFecha => 'Ajouter une date';

  @override
  String get cronoEditarFecha => 'Modifier la date';

  @override
  String get cronoConfirmarEliminarFecha => 'Supprimer cette date ?';

  @override
  String get cronoFecha => 'Date';

  @override
  String get cronoTipoReunion => 'Type de réunion';

  @override
  String get cronoNota => 'Note';

  @override
  String get cronoAgregarFila => 'Ajouter une personne';

  @override
  String get cronoCanalesAyuda => 'Ex. : 5 guitare, 6 talkback';

  @override
  String get cronoCanalNumero => 'N°';

  @override
  String get cronoAgregarCanal => 'Canal';

  @override
  String get cronoQuitarCanal => 'Retirer le canal';

  @override
  String get cronoAgregarInstrumento => 'Ajouter un autre';

  @override
  String cronoAvisoPersonaRepetida(String nombre) {
    return '$nombre apparaît plusieurs fois à cette date.';
  }

  @override
  String cronoAvisoCanalRepetido(String numero) {
    return 'Le canal $numero est attribué deux fois.';
  }

  @override
  String get cronoAvisoFilaSinPersona =>
      'Une ligne contient des données mais aucune personne.';

  @override
  String get cronoAgregarIntegrante => 'Ajouter un membre';

  @override
  String get cronoEditarIntegrante => 'Modifier le membre';

  @override
  String get cronoNombre => 'Nom';

  @override
  String get cronoCorreo => 'E-mail (facultatif)';

  @override
  String get cronoCorreoInvalido => 'Cet e-mail n’est pas valide.';

  @override
  String get cronoCorreoRepetido => 'Cet e-mail est déjà dans la liste.';

  @override
  String cronoConfirmarQuitar(String nombre) {
    return 'Retirer $nombre ? Cette personne perd l’accès au groupe.';
  }

  @override
  String get cronoIntegrantesAyuda =>
      'Toute personne dont l’e-mail figure ici voit le planning en se connectant à l’appli avec cet e-mail. Avec l’invitation, inutile de le saisir.';

  @override
  String get cronoSinCorreo => 'Sans e-mail';

  @override
  String get cronoColumnas => 'Colonnes';

  @override
  String get cronoTiposReunion => 'Types de réunion';

  @override
  String get cronoTiposAyuda =>
      'Par exemple : Mercredi, Samedi, Culte, Répétition.';

  @override
  String get cronoSinTipos => 'Aucun type';

  @override
  String get cronoAviso => 'Avis épinglé';

  @override
  String get cronoAvisoAyuda =>
      'Il s’affiche au-dessus du mois pour tous les membres.';

  @override
  String get cronoEditores => 'Qui peut modifier';

  @override
  String get cronoEditoresAyuda =>
      'Vous ne pouvez choisir que des membres ayant un e-mail.';

  @override
  String get cronoSoloLider => 'Responsable seulement';

  @override
  String get cronoEliminarGrupo => 'Supprimer le groupe';

  @override
  String get cronoConfirmarEliminarGrupo =>
      'Supprimer le groupe et tout son planning ? Cette action est irréversible.';

  @override
  String get cronoSalirGrupo => 'Quitter le groupe';

  @override
  String get cronoConfirmarSalir =>
      'Quitter ce groupe ? Vous ne verrez plus le planning tant que le responsable ne vous aura pas rajouté.';

  @override
  String get cronoAgregarColumna => 'Ajouter une colonne';

  @override
  String get cronoEditarColumna => 'Modifier la colonne';

  @override
  String get cronoTipoColumna => 'Type de donnée';

  @override
  String get cronoTipoPersona => 'Personne';

  @override
  String get cronoTipoCanal => 'Canal';

  @override
  String get cronoTipoSiNo => 'Oui ou non';

  @override
  String get cronoTipoTexto => 'Texte';

  @override
  String get cronoTipoNumero => 'Nombre';

  @override
  String get cronoTipoHora => 'Heure';

  @override
  String get cronoTipoLista => 'Liste d’options';

  @override
  String get cronoOpciones => 'Options (séparées par des virgules)';

  @override
  String get cronoVisibleTodos => 'Visible par tous les membres';

  @override
  String get cronoColumnaPersonaFalta =>
      'Il doit y avoir au moins une colonne de type Personne.';

  @override
  String get cronoColIntegrante => 'Membre';

  @override
  String get cronoColDirige => 'Dirige';

  @override
  String get cronoColCanal => 'Canal';

  @override
  String get cronoColInstrumento => 'Instrument';

  @override
  String get cronoColNotaPrivada => 'Note privée';

  @override
  String get cronoColRol => 'Rôle';

  @override
  String get cronoColTarea => 'Tâche';

  @override
  String get cronoInstBateria => 'Batterie';

  @override
  String get cronoInstBajo => 'Basse';

  @override
  String get cronoInstTeclado => 'Clavier';

  @override
  String get cronoInstGuitarra => 'Guitare';

  @override
  String get cronoInstVoz => 'Voix';

  @override
  String get cronoCopiarDeOtra => 'Copier depuis une autre date';

  @override
  String get cronoCopiarTitulo => 'Copier depuis une autre date';

  @override
  String get cronoCopiarVacio => 'Aucune date ce mois-là.';

  @override
  String get cronoRepetirSemanal => 'Répéter chaque semaine';

  @override
  String get cronoRepetirSemanasMas => 'Semaines en plus';

  @override
  String cronoCopiarPersonas(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n personnes',
      one: '1 personne',
    );
    return '$_temp0';
  }

  @override
  String cronoRepetirResumen(int n) {
    return '$n dates seront créées, une par semaine.';
  }

  @override
  String get guiaT1Titulo => 'Pour les groupes en live';

  @override
  String get guiaT1Texto =>
      'Les musiciens demandent des choses à l’ingénieur du son depuis leur téléphone, sans crier ni faire de signes. Tout le monde partage le setlist, les paroles et les pistes.';

  @override
  String get guiaT2Titulo => 'Si vous êtes musicien';

  @override
  String get guiaT2Texto =>
      'Rejoignez avec le code à 8 caractères ou en scannant le QR. Touchez un bouton (par exemple « Plus de guitare ») et la demande arrive à l’ingénieur du son. Vous verrez quand il l’a vue et traitée.';

  @override
  String get guiaT3Titulo => 'Si vous êtes ingénieur du son';

  @override
  String get guiaT3Texto =>
      'Créez la salle et partagez le code ou le QR. Les demandes arrivent en direct sur votre console et vous pouvez marquer chacune comme traitée.';

  @override
  String get guiaT4Titulo => 'Votre répertoire et votre groupe';

  @override
  String get guiaT4Texto =>
      'Avec un compte, vous gardez vos PDF de paroles et d’accords, vos séquences et le planning de votre groupe. Vous pouvez revoir ce guide depuis le menu, dans « Comment ça marche ».';

  @override
  String get guiaSaltar => 'Passer';

  @override
  String get guiaSiguiente => 'Suivant';

  @override
  String get cronoVerDetalle => 'Afficher le détail';

  @override
  String get cronoVerCompacto => 'Vue compacte';

  @override
  String cronoVencimientoNota(int meses) {
    return 'Les dates sont supprimées automatiquement $meses mois après le jour de la réunion.';
  }

  @override
  String get accesosPersonalizarTitulo => 'Composez votre accueil';

  @override
  String get accesosPersonalizarAviso =>
      'Appuyez longuement sur un bouton et faites-le glisser vers l’icône ☰ pour le ranger dans le menu. Vous pourrez l’y ordonner à votre guise.';

  @override
  String get accesosProAviso => 'Personnaliser l’accueil est une fonction Pro.';

  @override
  String get accesosTusAccesos => 'Vos raccourcis';

  @override
  String get accesosEnElInicio => 'Sur l’accueil';

  @override
  String get accesosEnElMenu => 'Dans le menu ☰';

  @override
  String get accesosVolverATodo => 'Tout remettre par défaut';

  @override
  String get accesosMenuVacio =>
      'Vous n’avez encore envoyé aucun bouton dans le menu. Appuyez longuement sur l’un d’eux sur l’accueil et faites-le glisser vers ☰.';

  @override
  String get accesosMandarAlMenu => 'Envoyer dans le menu';

  @override
  String get accesosVolverAlInicio => 'Remettre sur l’accueil';

  @override
  String get accesosOrdenAyuda =>
      'Appuyez longuement puis faites glisser pour ordonner';

  @override
  String cronoCorreoSugerencia(String sugerido) {
    return 'Vouliez-vous dire $sugerido ?';
  }

  @override
  String get cronoCorregir => 'Corriger';

  @override
  String get inicioTarjetasTitulo => 'Que voulez-vous faire aujourd\'hui ?';

  @override
  String get tarjetaMusicoTitulo => 'Je joue ou je chante dans une salle';

  @override
  String get tarjetaMusicoSub => 'Entrez avec le code ou le QR';

  @override
  String get tarjetaSonidistaTitulo => 'Je suis sonorisateur';

  @override
  String get tarjetaSonidistaSub => 'Créez une salle et partagez le code';

  @override
  String get tarjetaGrupoTitulo => 'J\'organise mon groupe';

  @override
  String get tarjetaGrupoSub => 'Planning des dates et des membres';

  @override
  String get tarjetasAhoraNo => 'Pas maintenant';

  @override
  String get pistaSalaTitulo => 'Votre première salle';

  @override
  String get pistaSalaTexto =>
      '1. Choisissez Plus ou Moins.\n2. Touchez ce que vous voulez changer. Le sonorisateur le reçoit aussitôt.';

  @override
  String get ayudaDeEstaPantalla => 'Aide pour cet écran';

  @override
  String get ayudaSalaTitulo => 'La salle';

  @override
  String get ayudaSalaIntro =>
      'Ici vous dites au sonorisateur ce qu\'il vous faut, sans crier.';

  @override
  String get ayudaSalaPaso1 =>
      'Dans Demandes, choisissez Plus ou Moins et touchez ce que vous voulez changer (voix, retour, guitare…).';

  @override
  String get ayudaSalaPaso2 =>
      'Pour une urgence, utilisez le signe ! ou écrivez votre demande.';

  @override
  String get ayudaSalaPaso3 =>
      'Dans Setlist, vous voyez le morceau actuel et le suivant ; dans Séquences, les pistes de la salle.';

  @override
  String get ayudaConsolaTitulo => 'La console';

  @override
  String get ayudaConsolaIntro =>
      'Ici vous recevez en direct les demandes des musiciens.';

  @override
  String get ayudaConsolaPaso1 =>
      'Touchez le cercle d\'une demande une fois traitée : le musicien le voit aussitôt.';

  @override
  String get ayudaConsolaPaso2 =>
      'Partagez le code ou le QR (touchez le PIN en haut) pour qu\'ils entrent.';

  @override
  String get ayudaConsolaPaso3 =>
      'Dans Setlist, vous préparez la liste des morceaux et ajoutez des notes de son.';

  @override
  String get ayudaRepertorioTitulo => 'Mon répertoire';

  @override
  String get ayudaRepertorioIntro =>
      'Vos morceaux avec paroles et accords, toujours sous la main.';

  @override
  String get ayudaRepertorioPaso1 =>
      'Importez un PDF avec le bouton en bas à droite.';

  @override
  String get ayudaRepertorioPaso2 =>
      'Touchez un morceau pour le lire et changer sa tonalité.';

  @override
  String get ayudaRepertorioPaso3 =>
      'Dans une salle, ajoutez-le à la setlist pour que tous le voient.';

  @override
  String get ayudaSecuenciasTitulo => 'Mes séquences';

  @override
  String get ayudaSecuenciasIntro =>
      'Des pistes audio pour jouer avec une base.';

  @override
  String get ayudaSecuenciasPaso1 =>
      'Importez une piste avec le bouton du bas.';

  @override
  String get ayudaSecuenciasPaso2 =>
      'Touchez une piste pour la lire et ouvrez ses réglages pour changer tonalité, tempo et volume.';

  @override
  String get ayudaSecuenciasPaso3 =>
      'Avec Répéter, la piste recommence toute seule.';

  @override
  String get ayudaCronogramaListaTitulo => 'Planning';

  @override
  String get ayudaCronogramaListaIntro =>
      'Le calendrier de votre groupe : qui joue ou sert chaque jour.';

  @override
  String get ayudaCronogramaListaPaso1 =>
      'Créez un groupe avec le bouton du bas et choisissez un modèle.';

  @override
  String get ayudaCronogramaListaPaso2 =>
      'Ajoutez vos membres avec leur e-mail Google.';

  @override
  String get ayudaCronogramaListaPaso3 =>
      'Qui se connecte à l\'app avec cet e-mail voit le groupe tout seul.';

  @override
  String get ayudaGrupoTitulo => 'Votre groupe';

  @override
  String get ayudaGrupoIntro =>
      'Préparez le mois et chaque membre voit ses dates.';

  @override
  String get ayudaGrupoPaso1 =>
      'Dans Mois, vous voyez les dates ; « Seulement les miennes » n\'affiche que vos jours.';

  @override
  String get ayudaGrupoPaso2 =>
      'Si vous êtes responsable ou éditeur : Ajouter une date pour ajouter des personnes, canaux et instruments.';

  @override
  String get ayudaGrupoPaso3 =>
      'Copier depuis une autre date et Répéter chaque semaine vous font gagner du temps.';

  @override
  String get escribirALaSala => 'Écrire à la salle';

  @override
  String get mensajePara => 'À';

  @override
  String get mensajeParaTodos => 'Tout le monde';

  @override
  String get escribirMensaje => 'Écrivez votre message…';

  @override
  String get mensajeEnviado => 'Message envoyé';

  @override
  String get sinOtrosEnLaSala =>
      'Il n\'y a encore personne d\'autre dans la salle.';

  @override
  String mensajeDeConsola(String texto) {
    return 'Console : $texto';
  }

  @override
  String nombreYaEnLaSala(String nombre) {
    return 'Quelqu\'un dans la salle porte déjà le nom « $nombre ». Choisissez-en un autre.';
  }

  @override
  String get tuRolEnEstaSala => 'Votre rôle dans cette salle';

  @override
  String get tuRolEscribilo => 'Écrivez votre rôle';

  @override
  String get instrumentoOpcional => 'Instrument (facultatif)';

  @override
  String get rolEntraConsola =>
      'Vous entrez dans la console et recevez les demandes du groupe.';

  @override
  String get rolEntraPedidos => 'Vous entrez dans l\'écran des demandes.';

  @override
  String get codigoPropioEnlace => 'Choisir mon propre code';

  @override
  String get codigoPropioTitulo => 'Votre propre code';

  @override
  String get codigoPropioAyuda =>
      'Utile pour une salle fixe, par exemple celle de votre église. Utilisez 8 lettres ou chiffres.';

  @override
  String get codigoPropioDisponible => 'Disponible';

  @override
  String get codigoPropioEnUso =>
      'Ce code est déjà utilisé. Essayez-en un autre.';

  @override
  String get codigoPropioInvalido =>
      'Utilisez 8 lettres ou chiffres (sans 0, 1, I, L ni O).';

  @override
  String get codigoPropioUsar => 'Utiliser ce code';

  @override
  String entrarSalaNecesitaCuenta(String sala) {
    return 'Pour rejoindre la salle $sala, connectez-vous ou créez votre compte.';
  }

  @override
  String verificarParaEntrar(String correo) {
    return 'Nous avons envoyé un lien à $correo. Touchez-le puis revenez ici pour entrer.';
  }

  @override
  String get siNoLoVesSpam => 'Si vous ne le voyez pas, vérifiez les spams.';

  @override
  String get usarOtroCorreo => 'Utiliser un autre e-mail';

  @override
  String get avisoEscenario =>
      'Cette salle a un plan de scène avec la place de chacun.';

  @override
  String get avisoEscenarioVer => 'Voir';

  @override
  String get cronoSalasAutomaticas => 'Créer les salles automatiquement';

  @override
  String get cronoSalasAutomaticasAyuda =>
      'Chaque date a sa salle pour les personnes qui y figurent et pour les éditeurs.';

  @override
  String get cronoEntrarSala => 'Entrer dans la salle';

  @override
  String get misProximasFechas => 'Mes prochaines dates';

  @override
  String get salasRecientes => 'Salles récentes';

  @override
  String get cronoAnotados => 'Prévus à cette date';

  @override
  String get fechaHoy => 'Aujourd\'hui';

  @override
  String get fechaManana => 'Demain';

  @override
  String fechaEnDias(int n) {
    return 'Dans $n jours';
  }

  @override
  String get invInvitar => 'Inviter des membres';

  @override
  String get invAyuda =>
      'Toute personne ayant le lien peut demander à rejoindre ; elle n\'entre que si vous l\'approuvez.';

  @override
  String get invCrear => 'Créer une invitation';

  @override
  String get invCompartir => 'Partager le lien';

  @override
  String get invNueva => 'Générer un nouveau lien';

  @override
  String get invNuevaAviso => 'L\'ancien lien ne fonctionnera plus.';

  @override
  String get invDesactivar => 'Désactiver l\'invitation';

  @override
  String invMensaje(String grupo, String enlace) {
    return 'Rejoignez le planning « $grupo » sur Sound Check Pro : $enlace';
  }

  @override
  String get invTitulo => 'Invitation';

  @override
  String invTeInvitaron(String grupo) {
    return 'Vous avez été invité au planning « $grupo ».';
  }

  @override
  String get invTuCorreo => 'Votre e-mail (celui de votre compte)';

  @override
  String get invPedir => 'Demander à rejoindre';

  @override
  String get invEnviada =>
      'Demande envoyée. Vous verrez le planning une fois approuvé.';

  @override
  String get invInactiva =>
      'Cette invitation n\'est plus active. Demandez un nouveau lien.';

  @override
  String get invYaSosParte => 'Vous faites déjà partie de ce planning.';

  @override
  String get invAbrirCronograma => 'Ouvrir le planning';

  @override
  String get invNecesitaCuenta =>
      'Pour rejoindre, connectez-vous ou créez votre compte.';

  @override
  String get invIniciarSesion => 'Se connecter ou créer un compte';

  @override
  String get invVerificaCorreo =>
      'Vérifiez votre e-mail pour pouvoir rejoindre.';

  @override
  String get invAhoraNo => 'Pas maintenant';

  @override
  String get invAbrirEnApp => 'Ouvrir dans l\'application';

  @override
  String invSolicitudes(int n) {
    return 'Demandes pour rejoindre ($n)';
  }

  @override
  String get invEnTuLista => 'Dans votre liste, il s’agit de';

  @override
  String get invNuevoIntegrante => 'Nouveau membre';

  @override
  String get invAprobar => 'Approuver';

  @override
  String get invRechazar => 'Refuser';

  @override
  String proMensual(String precio) {
    return 'Mensuel : $precio';
  }

  @override
  String proAnual(String precio) {
    return 'Annuel : $precio';
  }

  @override
  String get proRestaurar => 'Restaurer l’achat';

  @override
  String get proAdministrar => 'Gérer l’abonnement';

  @override
  String get proSoloAndroid =>
      'La version Pro s’achète depuis l’application Android.';

  @override
  String get proActivada => 'C’est fait ! Votre compte est Pro.';

  @override
  String get proPendiente =>
      'Le paiement est en attente. Pro s’active dès sa confirmation.';

  @override
  String get proError =>
      'Impossible de terminer. Si vous avez été débité, touchez « Restaurer l’achat ».';

  @override
  String get proRenovacion =>
      'L’abonnement se renouvelle automatiquement. Résiliez-le quand vous voulez dans Google Play.';

  @override
  String get cronoAvisarListo => 'Prévenir que c’est prêt';

  @override
  String cronoAvisarListoConfirmar(String mes) {
    return 'Les personnes présentes en $mes seront prévenues.';
  }

  @override
  String get cronoAvisarCambioTitulo => 'Prévenir du changement ?';

  @override
  String get cronoAvisarCambioTexto =>
      'Seules les personnes de cette date le reçoivent.';

  @override
  String get cronoAvisar => 'Prévenir';

  @override
  String get cronoNoAvisar => 'Ne pas prévenir';

  @override
  String cronoAvisoEnviado(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: 'Notification envoyée à $n téléphones.',
      one: 'Notification envoyée à 1 téléphone.',
      zero: 'Il n’y avait personne à prévenir.',
    );
    return '$_temp0';
  }

  @override
  String cronoAvisoSinApp(String nombres) {
    return 'Non reçu par : $nombres.';
  }

  @override
  String get cronoAvisoReciente =>
      'Vous venez de prévenir. Réessayez dans une minute.';

  @override
  String get cronoAvisoError => 'Impossible d’envoyer la notification.';

  @override
  String cronoCambio(String fecha) {
    return 'Modifié : $fecha';
  }

  @override
  String get cronoSeSumo => 'ajouté';

  @override
  String get cronoVer => 'Voir';
}
