# Contexto para IA — Sound Check Pro / AppSonido

> Leé esto antes de tocar el proyecto. Está escrito para que una IA (o una
> persona) que nunca vio este repo pueda seguir trabajando sin repetir
> decisiones ya tomadas ni redescubrir por qué las cosas están como están.

> **Actualización 14-nov-2026:** lo que describen §2, §3, §7 y §8 sobre Supabase, Spark/Blaze, "Pro abierto
> por ahora" y GitHub Pages quedó viejo. Para el estado real leé primero **§5 ítem 51** (todo lo hecho el
> 13 y 14-nov-2026: modelo Pro, Worker de Cloudflare, limpiezas automáticas, web en Cloudflare, firma de producción,
> QR, notas de sonido, borrar todo) y **§7.3** (infraestructura vigente). Lo anterior se conserva por la historia.

> **Estado real al 21-nov-2026 (si hay conflicto, prevalece este bloque):** el aviso de arriba también quedó
> viejo. Además de §5.51 y §7.3, leer **§5 ítems 52–54** (Cronograma de grupos, accesos del inicio Pro y
> versión 1.3.1) y `CHANGELOG.md`. Verificado hoy:
> - **Git:** `desarrollo` = `2da63a9` (v1.3.1 +6), 73 commits por delante de `origin/desarrollo`; `main` =
>   `8f5ab88` (1.2.1). Correr siempre `git status`: hay trabajo sin commitear.
> - **Infra:** archivos en **Cloudflare R2** (`storageProvider: 'cloudflare_r2'`); Supabase y Firebase Storage
>   ya no se usan. Firebase sigue en Spark. Claves de API restringidas el 17-nov.
> - **Play:** cuenta verificada; 1.2.1 y 1.3.0 en pruebas (1.3.0 publicada en prueba cerrada el 19-nov); el
>   celular tuvo la **1.3.1 (6) instalada desde Play** el 21-nov, aunque el CHANGELOG diga "sin subir a Play".
>   **Cambio del 21-nov con autorización del dueño:** se desinstaló esa build de Play (firma de Google) y se
>   instaló en su lugar el **APK debug del working tree** (`frontend/build/app/outputs/flutter-apk/app-debug.apk`).
>   Para volver a la de Play hay que reinstalarla desde la Play Store; se perdieron las preferencias locales.
> - **Correcciones a §8:** sí hay suite de tests (300 pruebas Dart pasan; no existe `widget_test.dart`);
>   `main.dart` tiene ~18.900 líneas; ya hay keystore de producción, paquete `com.soundcheckpro.app` y
>   huellas cargadas en Firebase.
> - **Trabajo sin commitear actual (no figura en §5):** guía de bienvenida recordada en la cuenta, tarjetas
>   "¿Qué querés hacer hoy?", botón de ayuda `?` por pantalla y coach marks de primera vez en la sala, con
>   ARBs, l10n generado y pruebas. **No incluir en commits** `docs/politica-de-privacidad-borrador.html`
>   (cambios del dueño) ni `docs/respaldo-frases-esteban-2026-11-15.txt` (respaldo sin trackear) sin permiso.
> - **Validaciones al 21-nov:** `flutter analyze --no-fatal-infos` → 12 infos, 0 errores; `flutter test` →
>   300 pruebas pasan; `npm test` en `rules-tests/` → 111 pruebas pasan.
> - **Verificado en el Redmi (21-nov, build debug del working tree):** guía de 4 tarjetas, tarjetas
>   "¿Qué querés hacer hoy?", ayuda `?` (en la consola está dentro de "Más opciones") y coach mark
>   "Tu primera sala" (solo en la pantalla del músico) funcionan; no hay crashes.
> - **Correcciones aplicadas el 21-nov (sin commitear):** `GuiaPrimeraVez._mostrarSiHaceFalta()` espera
>   ahora a `authStateChanges()` antes de mirar la cuenta: en el cold start `currentUser` todavía era
>   null, `uid` salía null y la guía se marcaba solo en el dispositivo. Además `main()` atrapa
>   `FirebaseException` con código `duplicate-app`: el `FirebaseInitProvider` de Android ya crea la app
>   DEFAULT, y el `initializeApp` posterior abortaba el `try`, salteando la persistencia offline de
>   Firestore, App Check y Crashlytics. Verificado en el celular: el error ya no aparece.
> - **Pendiente de publicar (NO hecho):** la cuenta `estbncastelani@gmail.com` tiene un documento
>   `usuarios/<uid>` antiguo **sin campo `esPro`** (solo createdAt, nombre, email, rol). La regla
>   `allow update` usaba `request.resource.data.esPro == resource.data.esPro`; leer con punto un campo
>   inexistente da error y Firestore contesta `permission-denied` a **cualquier** update del perfil
>   (también `guiaVista`, `pista_sala_vista` y `accesosMenu`). Corregido en `firestore.rules` y
>   `firestore.rules.propuesta` con `.get('esPro', false)` en ambos lados (sigue sin poder
>   auto-otorgarse Pro) y agregada una prueba de regresión en `rules-tests/reglas.test.mjs`.
>   **Falta desplegar las reglas a Firebase: no se hizo porque no hay confirmación explícita.** Hasta
>   entonces la guía se recuerda solo en el dispositivo.

## 1. Qué es esta app

**Sound Check Pro** (nombre visible en la UI; el repo se llama
`bandasonido`/`AppSonido` por razones históricas) es una app para bandas en
vivo. Objetivo: que un músico o cantante en el escenario pueda pedirle algo
al sonidista ("subime el retorno", "más voz") sin señas, y que el sonidista
vea esos pedidos en tiempo real desde su propio celular/tablet. Se fue
ampliando hacia una herramienta de banda más completa: setlist compartido
del show, biblioteca personal de partituras/cifrados en PDF con
transposición de acordes, secuencias (pistas de audio) que cada uno sube
a su cuenta y carga en la sala para reproducirlas en el show, y una
versión "Pro" pensada para monetizar más adelante.

**Objetivo final / visión:** app multiplataforma (hoy solo Web desplegada,
pensada para llegar a Android/iOS) que reemplaza la comunicación gestual en
un show por una app simple, rápida de usar con el show en curso (pantalla
siempre encendida, botones grandes, poco texto), con una capa opcional
paga para quien quiera manejar su repertorio de partituras.

## 2. Arquitectura: por qué es como es

**Todo Flutter + Firebase, sin backend propio.** Hubo un backend Spring
Boot + WebSocket + H2 al principio del proyecto (ver el primer commit del
repo) que se **borró por completo** cuando se detectó que el frontend real
nunca lo usaba — la app ya estaba construida directo contra Firebase
Firestore/Auth. No reintroducir un backend salvo que haya una razón de peso
y se documente acá por qué.

**Desde el 14-dic-2026 el código Dart está dividido en `part`** (ver §5 ítem 64; lo que sigue describe la etapa de archivo único): `frontend/lib/main.dart`
(~8.200 líneas a oct-2026, ~14.500 a 14-nov-2026 — y va a seguir creciendo; no confíes en este
número, correlo de nuevo con `wc -l` si te importa la cifra exacta). Es una
convención explícita del dueño del
proyecto, no un descuido — no dividir en múltiples archivos sin que te lo
pidan. **Única excepción (aprobada por el dueño, oct-2026):**
`frontend/lib/puente_web.dart`, el puente a lo que corre en JS del
navegador (conversor de MP3 y reproductor con tono y tempo). Usa
`dart:js_interop`, que no compila para Android, así que no puede estar en
`main.dart`. `main.dart` lo importa condicionalmente con prefijo
(`import 'main.dart' if (dart.library.js_interop) 'puente_web.dart' as
puente;`): fuera de la web el import apunta a `main.dart` mismo, que define
las mismas funciones en versión "no disponible" (`conversorMp3Disponible =
false`, `reproductorWebDisponible = false`, el resto tira error). Siempre se
llaman como `puente.xxx`. El truco del auto-import evita un segundo archivo
"stub". Si agregás algo al puente, agregá también su versión "no
disponible" en `main.dart` o el build de Android se rompe (verificalo con
`flutter build apk --debug`). La parte JS vive en `frontend/web/` (ver §5
ítems 20 y 21). Antes se llamaba `conversor_mp3_web.dart`. El archivo está organizado en secciones marcadas con comentarios
`// --- NOMBRE DE SECCIÓN ---`. Mapa actual (los números de línea van a
correrse con cada cambio, pero el orden de secciones se mantiene):

```
CONFIGURACIÓN DE FIREBASE          — FirebaseOptions hardcodeado (ver §4)
CONFIGURACIÓN DE SUPABASE          — Solo Storage, temporal (ver §7.1)
MODELOS Y CONSTANTES               — AppConstants.pedidosRapidos (frases default)
IDENTIDADES DE COLOR (PALETAS)     — AppPalette: 5 temas seleccionables
TRANSPOSICIÓN DE CIFRADOS          — ChordTransposer (lógica pura, sin Flutter)
EXTRACCIÓN DE CIFRADO DESDE PDF    — CifradoPdfExtractor (acordes en su columna, ver §9)
SERVICIO DE AUTENTICACIÓN          — AuthService (Google/email/anónimo)
SERVICIO DE USUARIOS Y FRASES      — UsuarioService, MisSalasService, FrasesService
SERVICIO DE COMPAÑEROS DE SALA     — MiembrosSalaService (presencia, ver §5 ítem 19)
SERVICIO DE REPERTORIO PERSONAL    — RepertorioService (PDFs en Storage)
SERVICIO DE SETLIST DE SALA        — SetlistService
SERVICIO DE SECUENCIAS             — SecuenciasService, ReproductorSecuencias, FilaSecuencia
SERVICIO DE BASE DE DATOS          — FirestoreService (pedidos de sala)
APLICACIÓN PRINCIPAL               — SoundCheckProApp (theme, paleta persistida)
PANTALLA DE CARGA Y REDIRECCIÓN    — SplashScreen (decide a dónde navegar)
PANTALLA DE PRESENTACIÓN           — BienvenidaScreen (primera pantalla sin sesión)
PANTALLA DE LOGIN / REGISTRO       — AuthScreen
MENÚ DE INGRESO                    — IngressMenuScreen (home post-login)
SELECTOR DE IDENTIDAD DE COLOR     — PaletaPickerScreen
PANTALLA DE CREACIÓN DE SALA       — CrearSalaScreen
PANTALLA PARA UNIRSE A SALA        — UnirmeSalaScreen
MIS SALAS                          — MisSalasScreen (historial multi-sala, función Pro)
PESTAÑAS VISIBLES DE LA SALA       — PestanaSala, PestanasSalaService, elegirPestanasSala, borrarSesionDeSala
PANTALLA DE PEDIDOS INDIVIDUAL     — RequestScreen (músico/cantante, tabs Pedidos/Setlist/Secuencias)
LISTA DE TEMAS COMPARTIDA          — SetlistTab (widget reusado en RequestScreen y SonidistaPage)
SECUENCIAS DE LA SALA              — SecuenciasTab (pestaña con reproductor, misma reutilización)
ADMINISTRACIÓN DE FRASES           — FrasesAdminScreen ("Mis frases")
MI REPERTORIO                      — MiRepertorioScreen (biblioteca de PDFs)
MIS SECUENCIAS                     — MisSecuenciasScreen (biblioteca de audios)
VISOR DE CIFRADO                   — CifradoViewerScreen (texto + transposición)
VISOR DE PDF                       — PdfViewerScreen (Syncfusion)
ACCESO SONIDISTA                   — SonidistaPinScreen
PANEL DE CONTROL DEL SONIDISTA     — SonidistaPage (StatefulWidget, tabs Pedidos/Setlist)
```

Para encontrar algo rápido: `grep -n "^// --- "` sobre el archivo te da
este mismo mapa actualizado.

## 3. Modelo de datos (Firestore)

```
usuarios/{uid}                        — perfil de cuenta real (no de invitado anónimo)
  nombre, rol (texto libre), email, esPro (bool), createdAt

usuarios/{uid}/frases/{fraseId}       — frases predefinidas propias del usuario
  texto, orden, createdAt

usuarios/{uid}/mi_repertorio/{id}     — biblioteca personal de partituras
  titulo, tonalidad, pdfUrl, storagePath, storageProvider, cifradoTexto, createdAt
  storageProvider: 'supabase' | 'firebase' (falta en docs viejos → tratar
  como 'firebase'). Ver §7.1 — migración temporal a Supabase Storage.

salas/{codigoSala}/pedidos/{id}       — pedidos en vivo de una sala
  pedido, nombre, rol, atendido, urgente, respuesta, createdAt
  urgente (bool): activa parpadeo + vibración/sonido en SonidistaPage.

salas/{codigoSala}/setlist/{id}       — lista de temas del show
  titulo, pdfUrl, cifradoTexto, subidoPor, orden, completado, completadoAt,
  estado, transposicion, createdAt
  estado (String): 'pendiente' | 'pausado' | 'tocado'. Reemplaza al binario
  completado/no-completado, pero completado (bool) se sigue escribiendo en
  paralelo (completado = estado=='tocado') para no romper documentos viejos
  que solo conocían ese campo — ver SetlistService.actualizarEstado.
  transposicion (int, semitonos): sincroniza en vivo la transposición del
  cifrado entre todos los que estén viendo el mismo tema en la sala — ver
  CifradoViewerScreen.

usuarios/{uid}/mis_secuencias/{id}   — biblioteca personal de secuencias (audios)
  titulo, audioUrl, storagePath, storageProvider ('supabase'), createdAt
  Sin límite de cantidad. Archivo en el bucket de Supabase, carpeta
  usuarios/{uid}/secuencias/. Solo el dueño lee/escribe.

salas/{codigoSala}/secuencias/{id}    — secuencias cargadas para el show de hoy
  titulo, audioUrl, subidoPor, orden, createdAt, semitonos, tempoPorcentaje,
  volumenPorcentaje
  semitonos (int, -12..12), tempoPorcentaje (int, 50..150) y
  volumenPorcentaje (int, 0..100): ajustes de esa secuencia en la sala,
  sincronizados a todos (faltan en docs viejos → 0, 100 y 100).
  Copia liviana de las elegidas desde mis_secuencias (no se comparte la
  biblioteca entera). El play NO se sincroniza entre dispositivos.

usuarios/{uid}/mis_salas/{codigoSala}  — historial de salas (función Pro)
  rolUsado, nombre, ultimoAcceso, nombreSala (opcional, editable)
  Doc id = el propio código de sala. Ver MisSalasScreen/MisSalasService y
  §5 (ítem "Multi-banda/multi-sala").

salas/{codigoSala}/miembros/{uid}     — presencia de cuentas reales en la sala
  nombre, ultimaConexion
  Doc id = uid del usuario. NO es función Pro y no depende de
  kFuncionesProGratisPorAhora — se registra sola (best-effort) al entrar a
  RequestScreen/SonidistaPage con cuenta registrada. Único propósito: que
  "Buscar en bibliotecas de la sala" sepa en qué usuarios/{uid}/mi_repertorio
  mirar. Ver MiembrosSalaService y §5 ítem 19.
```

`salas/{codigoSala}` en sí **no tiene un documento propio** — el código de
sala es solo un string que actúa como namespace de las subcolecciones. No
hay noción de "quién creó la sala" ni "quién es miembro"; es deliberadamente
simple (ver §6, modelo de seguridad).

**Cronograma de grupos:** `grupos/{id}` (+ `integrantes`, `correos`, `reuniones` y `reuniones/{id}/privado/datos`) y `acceso_grupos/{correo}/grupos/{id}`; ver §5 ítem 52.

**Firebase Storage:** `usuarios/{uid}/canciones/{archivo}.pdf` — los PDFs
de la biblioteca personal. Ver §7, todavía no está aprovisionado.

## 4. Autenticación — los tres niveles

Esto es la parte más fácil de romper si no se entiende bien:

1. **Sin sesión.** No debería pasar en la práctica: cualquier pantalla que
   toca una sala llama `AuthService.asegurarSesion()` antes de leer/escribir.
2. **Anónima.** Se crea sola, sin pedirle nada al usuario, apenas alguien
   crea/se une a una sala o entra como sonidista. Habilita las reglas de
   Firestore que exigen `request.auth != null` en `pedidos`/`setlist` sin
   forzar registro a los invitados. **Un usuario anónimo NO debe poder usar
   frases propias, repertorio personal, ni Pro** — eso se controla con
   `AuthService.esUsuarioRegistrado` (`currentUser != null &&
   !currentUser.isAnonymous`) en la UI, y con
   `request.auth.token.firebase.sign_in_provider != 'anonymous'` en las
   reglas de Firestore/Storage. Si agregás una función nueva que dependa de
   cuenta real, replicá este patrón en ambos lados (UI y reglas) — la UI
   sola no alcanza, cualquiera puede llamar al SDK directo.
3. **Registrada (email/contraseña o Google).** Habilita frases propias,
   repertorio, y es el único tipo de cuenta que puede tener `esPro: true`.

`esPro` **nunca lo puede escribir el propio cliente** — las reglas de
Firestore lo fuerzan a `false` en la creación y prohíben cambiarlo en
`update`. Hoy se activa a mano desde la consola de Firebase. Mientras no
haya cobro real, `kFuncionesProGratisPorAhora = true` (constante en
`main.dart`) libera la función de subir PDFs para cualquier cuenta
registrada sin chequear `esPro` — ver §8 para cómo revertir esto.

## 5. Funcionalidades implementadas (orden cronológico real)

1. Registro/login con email+contraseña y Google, recuperación de
   contraseña, primera pantalla de la app.
2. Frases predefinidas por usuario (antes eran una lista global fija).
3. Biblioteca personal de PDFs (subida vía `file_picker`, Storage + Firestore).
4. Setlist compartido de sala: agregar canciones desde la biblioteca propia
   o buscando en las de todos (`collectionGroup` sobre `mi_repertorio`),
   visor de PDF (Syncfusion), tachar/marcar temas tocados con indicador de
   "próximo tema", todo en tiempo real vía `StreamBuilder`.
5. Extracción best-effort de texto del PDF al subirlo + transposición de
   acordes por semitonos sobre ese texto (`ChordTransposer`), sin tocar el
   PDF original. Soporta formato `[C]texto` (ChordPro) y líneas de acordes
   sueltas.
6. `wakelock_plus`: pantalla siempre encendida mientras se está en una sala
   (activado a nivel de `RequestScreen`/`SonidistaPage`, **no** en las
   pantallas hijas de PDF/cifrado — ver nota de diseño en §9).
7. 5 identidades de color seleccionables (`AppPalette`: Consola, Placa,
   Wash, Luz de trabajo, Camarín — esta última pastel, agregada después),
   persistidas en `SharedPreferences`, aplicadas a **todo** el acento de la
   app vía `context.acento` (no queda ningún `Colors.deepPurple` hardcodeado).
8. Auditoría de seguridad + hardening: PIN de sala de 6 dígitos numéricos a
   8 caracteres alfanuméricos, Firebase Auth anónimo obligatorio para tocar
   una sala, reglas de Firestore/Storage versionadas en el repo
   (`firestore.rules`, `storage.rules`).
9. **Pedidos urgentes**: campo `urgente` (bool), toggle en `RequestScreen`
   al enviar (se resetea solo después de cada envío). En `SonidistaPage` se
   ven con ícono de alerta, texto en rojo y fondo parpadeante
   (`_UrgentBlink`, `AnimationController`).
10. **Notificación al sonidista**: `StreamSubscription` separado del
    `StreamBuilder` de la UI, escucha `DocumentChangeType.added` (ignorando
    el snapshot inicial) y dispara `HapticFeedback.vibrate()` (no-op en la
    mayoría de navegadores web) + un beep corto (`audioplayers`, asset
    `assets/sounds/pedido_nuevo.wav`, generado sintéticamente).
11. **Historial de pedidos atendidos** y **vista agrupada por rol** (con
    color determinístico por remitente) en `SonidistaPage`.
12. **Setlist**: reordenar por drag & drop (`ReorderableListView`, campo
    `orden`), estado intermedio `pausado` (corte técnico) además de
    tocado/pendiente, y exportar/compartir el setlist como texto plano
    (portapapeles o share sheet del sistema, sin depender de Storage).
13. **Multi-banda/multi-sala (función Pro)**: pantalla "Mis salas"
    (`MisSalasScreen`) — historial de salas con acceso directo, renombrar y
    eliminar del historial. Se registra automáticamente al crear/unirse a
    una sala o entrar como sonidista, solo si `AuthService.esUsuarioRegistrado`
    y (`kFuncionesProGratisPorAhora || esPro`) — ver `_registrarSalaSiCorresponde`.
14. **Firebase App Check**: scaffolding para reCAPTCHA v3 en Web
    (`kAppCheckSiteKeyWeb`, `_activarAppCheckSiCorresponde`), **desactivado
    por default** (constante en `null`) hasta generar el site key real — ver
    §7.2.
15. **Migración temporal de Storage a Supabase** (mientras no hay Blaze) —
    ver §7.1, es la sección más larga de este documento.
16. **Fixes del visor de PDF/cifrado en Web** (necesarios recién ahora,
    porque hasta la migración a Supabase nunca hubo un PDF real para
    probar el visor):
    - `web/index.html` necesitaba el script de `pdf.js` que
      `syncfusion_flutter_pdfviewer` requiere para renderizar en Web — sin
      esto, **tanto `SfPdfViewer.network` como `.memory` fallan siempre**
      con el mismo error genérico ("There was an error opening this
      document"), sin importar si el PDF es válido o de dónde viene. Ver
      §9 para el detalle completo de cómo se diagnosticó.
    - `RepertorioService.extraerTextoPdf` necesitaba `layoutText: true` en
      `PdfTextExtractor.extractText()` — sin eso, cada fragmento de texto
      quedaba en su propia línea en vez de reconstruir los renglones
      reales del PDF (afecta solo a **subidas nuevas**; canciones subidas
      antes de este fix mantienen el cifrado mal formateado, hay que
      volver a subirlas si se quiere corregir).
    - Nombres de archivo con espacios/tildes/paréntesis rompían la subida a
      Supabase Storage (`400 InvalidKey`) — `RepertorioService` ahora
      sanitiza el nombre (`_sanitizarNombreArchivo`, solo
      `[A-Za-z0-9._-]`) antes de armar el `storagePath`. Esto es específico
      de Supabase Storage, no aplicaba con Firebase Storage.
17. **Swipe entre canciones y hacia/desde Pedidos**: en `PdfViewerScreen` y
    `CifradoViewerScreen`, swipe izquierda/derecha pasa a la
    canción siguiente/anterior del setlist actual; swipe hacia arriba
    vuelve a la pestaña Pedidos de la sala; swipe hacia abajo estando en
    Pedidos reabre el último visor. `RequestScreen`/`SonidistaPage` pasaron
    de `DefaultTabController` a un `TabController` explícito para poder
    cambiar de pestaña programáticamente. El gesto se detecta con
    `Listener` (eventos de puntero crudos), no `GestureDetector` — así no
    compite por el gesto con el pan/zoom interno de `SfPdfViewer` ni con el
    scroll de las listas de pedidos.
18. **Buscador al agregar canción al setlist**: tanto "Desde mi biblioteca"
    como "Buscar en bibliotecas de la sala" (en el bottom sheet del botón
    "+" de `SetlistTab`) filtran por título o tonalidad. Nota: hubo un
    intento de agregar además un buscador sobre el setlist *ya armado* de
    la sala (filtrar los temas ya agregados), que se implementó y
    después se revirtió a pedido explícito — no volver a agregarlo salvo
    que se pida de nuevo.
19. **"Buscar en bibliotecas de la sala" acotado a la sala, no a toda la
    app — pero incluye la propia biblioteca.** La primera versión de este
    buscador (`RepertorioService.buscarEnTodasLasBibliotecas`) usaba un
    `collectionGroup('mi_repertorio')` que traía canciones de **cualquier
    cuenta registrada de toda la app**, no solo de la sala actual — y además
    nunca funcionó en la práctica, porque ese tipo de consulta necesita un
    índice de "collection group" en Firestore que no se crea automáticamente
    y nunca se creó (no hay `firestore.indexes.json` en el repo). Se
    reemplazó por `MiembrosSalaService` (`salas/{codigoSala}/miembros/{uid}`):
    cada cuenta registrada (no anónima) registra su propia presencia al
    entrar a `RequestScreen`/`SonidistaPage` (`registrarPresencia`,
    best-effort, no rompe el ingreso si falla) — **incluida la del propio
    usuario**, no solo la de sus compañeros. `MiembrosSalaService.
    obtenerPresentes` trae a todos los que pasaron por la sala (uno mismo
    incluido) y `RepertorioService.cancionesDeCompaneros` hace una consulta
    normal (sin índice especial) por cada uno, combinando los resultados del
    lado del cliente con el nombre del dueño (`propietarioNombre`, la propia
    cuenta incluida) mostrado en cada resultado. El filtro por texto se hace
    aparte, en memoria, vía `RepertorioService.filtrarPorTituloYTonalidad` —
    dos campos independientes (título y tonalidad, ambos deben coincidir),
    insensible a mayúsculas/tildes, actualizado en vivo con cada tecla sin
    volver a golpear Firestore. Ese mismo filtro se reutiliza en "Mi
    repertorio" y en "Desde mi biblioteca" (elegir canción propia para el
    setlist), así los tres buscadores de bibliotecas de la app comparten la
    misma lógica y el mismo look de dos campos lado a lado. Si nadie (ni el
    propio usuario) tiene biblioteca todavía en la sala, se muestra un
    mensaje en vez de buscar. Ver reglas para `miembros` en
    `firestore.rules`.
20. **Secuencias (pistas de audio)**: botón "MIS SECUENCIAS" en el menú
    (cuenta registrada) para subir audios sin límite (mp3/wav/m4a/aac/ogg,
    varios a la vez; el título sale del nombre del archivo y se puede
    renombrar). En la sala hay una pestaña nueva "SECUENCIAS" (en
    `RequestScreen` y `SonidistaPage`) donde se eligen con casillas las
    que se usan ese día, se reordenan, se quitan y se reproducen
    (play/pausa, barra de progreso, detener, "Repetir"). El sonidista solo
    reproduce. Una pista a la vez por dispositivo (`ReproductorSecuencias`)
    y la reproducción es local de cada dispositivo, no se sincroniza.
    `SecuenciasTab` usa `AutomaticKeepAliveClientMixin` para que la pista
    siga sonando al cambiar a Pedidos/Setlist (sin eso `TabBarView`
    destruye la pestaña y corta el audio). Los audios van al mismo bucket
    de Supabase que los PDFs: **el bucket tiene que aceptar tipos de audio**
    (ver §7.1). Con esta pestaña `SonidistaPage` pasó a tener 4 pestañas
    (Pedidos/Historial/Setlist/Secuencias), que en un celular no entraban
    (nombres cortados): su `TabBar` es `isScrollable: true`. La de
    `RequestScreen` (3 pestañas) entra sin eso.
    Estado a oct-2026: probado en la sala (aparecer en vivo, play/pausa,
    cortar una al dar play a otra, seguir sonando al cambiar de pestaña,
    reordenar, quitar, vista del sonidista). **No probado todavía**: subir
    audios desde "Mis secuencias" (necesita que el dueño inicie sesión con
    su cuenta; el bucket ya acepta audio).
21. **Tono, tempo y volumen de las secuencias (como Music Speed Changer)**:
    en la pestaña Secuencias de la sala, el botón de ajustes (ícono de
    controles, `_ajustarTonoYTempo` en `SecuenciasTab`) abre un panel con
    tono ±12 semitonos (botones de a uno), tempo 50-150% (deslizador +
    botones de a 1%), volumen 0-100% (deslizador + botones de a 5%) y
    "Restablecer". **Ninguno cambia a los otros**: `aplicarAjustes` solo
    manda al reproductor lo que cambió (antes mandaba tono y tempo juntos).
    Suena en vivo mientras se mueve y se guarda en el doc de la sala
    (`semitonos`/`tempoPorcentaje`/`volumenPorcentaje`,
    `SecuenciasService.actualizarAjustes`; los deslizadores se guardan al
    soltarlos) → **sincronizado a toda la sala** (decisión del dueño): si
    otro integrante lo cambia, la pista que está sonando acá se ajusta sola
    (`ReproductorSecuencias.aplicarAjustes`, llamado desde el
    `StreamBuilder`). La fila muestra "Tono −2 · Tempo 95% · Vol 80%". El
    sonidista ve el resumen pero no puede cambiarlo (igual que la
    transposición del setlist). En "Mis secuencias" no hay ajustes.
    **Fade out**: botón con flecha hacia abajo junto a "detener" mientras
    suena; baja el volumen en `ReproductorSecuencias.duracionFadeOut` (4 s)
    y frena (web: `rwFadeOut`; Android: baja `setVolume` de a pasos).
    **Sin chasquidos (web)**: play/pausa/stop/saltar/cambiar de pista usan
    fundidos de 15-40 ms (`nodoFundido`); un corte en seco de la onda suena
    como "click" en los parlantes.
    **Cómo suena**: el reproductor normal (audioplayers) solo cambia la
    velocidad; separar tono de tempo requiere procesar el audio. En web,
    `ReproductorSecuencias` usa `web/reproductor_secuencias.js`, que
    **reproduce mientras descarga** con un `<audio>` (no baja la pista
    entera): el **tempo** lo hace el navegador (`playbackRate` con
    `preservesPitch`, ya mantiene el tono) y el **tono** lo hace SoundTouch
    en vivo en el **hilo de audio** (`createMediaElementSource` →
    AudioWorklet `web/procesador_tono.js` → `SoundTouch` con solo
    `pitchSemitones`; `web/soundtouch.js` = soundtouchjs 0.3.0 de npm,
    checksum verificado, LGPL-2.1 → `web/soundtouch.LICENSE.txt`; solo se le
    quitó la línea final `sourceMappingURL` para no pedir un `.map`
    inexistente). Cadena: `<audio>` → [procesador de tono] → `nodoVolumen` →
    `nodoFundido` → salida. Con tono original el audio va directo, sin pasar
    por SoundTouch. Detalles que costaron (no deshacer):
    - **AudioWorklet, no ScriptProcessor.** La primera versión procesaba en
      un ScriptProcessor (hilo principal); con el hilo ocupado (Flutter
      dibujando, celular lento, pestaña en segundo plano) el navegador
      metía huecos en el audio. El worklet se carga apenas carga la página
      (`prepararCadena()` al importar el módulo; el contexto queda
      suspendido hasta el primer toque) para no tener que esperarlo con un
      `await` al dar play.
    - **Reserva de 8.192 muestras** (`RESERVA` en procesador_tono.js):
      SoundTouch devuelve audio en tandas de ~5.300 muestras a 48 kHz; con
      4.096 se quedaba sin audio y hacía huecos (simulado en Node: 3 a 8
      huecos en 20 s; con 8.192, ninguno). Agrega ~170 ms de demora al
      sonido con tono, inaudible para una secuencia.
    - **Calidad**: `stretch.setParameters(sampleRate, 0, 0, 8)` (SoundTouch
      calcula sus ventanas para 44,1 kHz por defecto y el contexto suele
      correr a 48 kHz) y búsqueda completa (`quickSeek = false`, ~2,5 ms por
      cada 85 ms de audio en una PC). Si un dispositivo usa más del 35% del
      tiempo procesando, pasa solo a la búsqueda rápida (`busquedaRapida` en
      `rwEstado`, no se avisa en la UI).
    - **Cambiar el tono, o el tempo con tono activo, mientras suena**:
      tocar los parámetros con audio a medio procesar empalma mal (medido:
      "click" de 0,25-0,36 en un tono puro). Se baja el volumen, se vacía
      SoundTouch y el audio vuelve con una rampa de 1.024 muestras apenas
      sale audio procesado (deja ~200 ms de silencio). Mientras se arrastra
      el deslizador de tempo con tono activo queda en silencio hasta
      soltarlo; sin tono el tempo cambia en vivo sin cortes.
    - Para medir sin dejar código de prueba: en una pestaña aparte,
      parchear `AudioNode.prototype.connect` para meter un AudioWorklet
      "grabador" antes de la salida e importar una segunda copia del módulo
      (`import('./reproductor_secuencias.js?prueba=' + Date.now())`), que
      arma su cadena ya con el grabador. Con un tono de 440 Hz se mide el
      salto máximo entre muestras (natural: ~0,021; un "click": >0,1) y la
      frecuencia real.
    Requiere `audio.crossOrigin = 'anonymous'` (Supabase manda CORS): sin
    eso el navegador entrega **silencio** al procesar audio de otro dominio,
    sin dar error. Al cambiar de pista hay que volver a poner el
    `playbackRate` (el navegador lo resetea). El reproductor es **uno solo
    para toda la página** (`ReproductorSecuencias._duenoWeb` decide qué
    pantalla lo controla) y Dart consulta su estado cada 200 ms. Se carga
    como `<script type="module">` en `web/index.html`. Orden al dar play:
    `rwDesbloquear()` → tempo/tono/repetir → `rwCargar(url)`, que ya llama a
    `audio.play()` sin `await` previo, dentro del toque del usuario (los
    navegadores de celular solo dejan iniciar audio así).
    **Historia (para no volver atrás):** la primera versión usaba el
    `PitchShifter` de SoundTouch sobre la pista entera: bajaba los 13 MB y
    decodificaba todo (~120 MB en memoria) antes de sonar → ~1,8 s en una PC
    con buena conexión y bastante más en celular con datos. La versión que
    reproduce mientras descarga empieza a sonar en ~0,6 s en la misma PC.
    **Android** sigue con audioplayers: el tempo funciona
    (`setPlaybackRate`, mantiene el tono) pero el tono no — el panel lo
    muestra deshabilitado con un aviso (decisión del dueño; para tenerlo
    habría que pasar Android a `just_audio`, que sí lo soporta).
    Probado en web (oct-2026): −2 semitonos y 98% aplicados en vivo; un
    cambio escrito por "otro integrante" (+3, 110%) llegó solo al
    reproductor. Con la versión que reproduce mientras descarga: suena a
    los 0,62 s del toque, sale señal con tono original y con −2 semitonos
    (medido con un AnalyserNode), y a 75% avanza a 0,75×. Con el
    procesador en el hilo de audio (medido con un tono de 440 Hz): +1, +2 y
    −1 salen exactos (1,01 / 2,00 / −1,00) y el tempo no se mueve al cambiar
    el tono; tempo 80% y 110% con tono exactos; pausa, play, saltar,
    volumen, detener, cambiar tono y cambiar tempo sin saltos (≤0,024); el
    fade out baja parejo y frena. El cambio de tono no se escuchó (se
    verificó por señal). No se probó en un celular real.
    **Reporte del dueño (oct-2026)**: "sube más de un semitono y cambia el
    tempo" en el celular. No se pudo reproducir; lo más probable es que haya
    sido una secuencia de la sala de prueba que quedó en +3 y 110% por una
    prueba de sincronización. Si vuelve a aparecer, pedir modelo de
    celular y navegador.
22. **Cada usuario elige qué pestañas ver en la sala** (oct-2026): botón
    con ícono de carrusel (`Icons.view_carousel_outlined`) en la barra de
    `RequestScreen` y de `SonidistaPage` → diálogo con casillas
    (`elegirPestanasSala`); tiene que quedar al menos una. Músico/cantante
    elige entre Pedidos, Setlist y Secuencias; el sonidista, entre Pedidos,
    Historial, Setlist y Secuencias (elección separada). Se guarda **en el
    dispositivo** (`SharedPreferences`, claves `pestanas_sala_musico` y
    `pestanas_sala_sonidista`; `PestanasSalaService`), así funciona también
    para invitados sin cuenta; no se sincroniza entre dispositivos ni con
    la cuenta. Detalles de implementación:
    - Las pestañas se arman desde un mapa `PestanaSala → contenido`
      (`_contenidoDePestanas`) filtrado por la elección; al cambiarla se
      vuelve a crear el `TabController` (por eso esas pantallas usan
      `TickerProviderStateMixin`), quedándose en la pestaña que se miraba
      si sigue visible.
    - Con una sola pestaña no se muestra la barra de pestañas. La del
      sonidista solo se desliza (`isScrollable`) con 4.
    - Si Pedidos está oculta, el swipe hacia arriba del visor de PDF/cifrado
      solo vuelve a la sala (`_irAPedidos` busca el índice real de
      Pedidos). El sonidista sigue recibiendo el aviso sonoro de pedidos
      nuevos aunque oculte Pedidos.
    - Ocultar Secuencias saca su pestaña de la pantalla y corta lo que esté
      sonando (el reproductor se libera con la pestaña).
    - **Al salir de la sala ya no se hace `prefs.clear()`**: se borran solo
      las claves de la sesión (`borrarSesionDeSala`: `tipo_login`,
      `sala_id`, `nombre`, `rol`). Antes, salir de una sala borraba también
      la paleta de colores elegida (y hubiera borrado las pestañas).

23. **Pantalla de presentación (`BienvenidaScreen`, oct-2026)**: primera
    pantalla para quien no tiene sesión (la muestra `SplashScreen` y
    también cerrar sesión de cuenta, en vez de ir directo a `AuthScreen`).
    Diseño del dueño (una imagen de referencia): logo de barras de onda con
    degradé celeste→violeta (`_PintorOnda`, dibujado por código), "SOUND
    CHECK **PRO**", subtítulo, tres botones y una tarjeta con las cuatro
    funciones. Botones: "Iniciar sesión" → `AuthScreen`; "Crear cuenta" →
    `AuthScreen(modoRegistroInicial: true)`; "Entrar como invitado" →
    `IngressMenuScreen` (lo mismo que hacía "Continuar sin cuenta", que
    sigue existiendo dentro de `AuthScreen`). Arriba quedan solo modo
    claro/oscuro y paleta (los de la imagen de referencia, más el de
    iniciar sesión, que sobraba).
    - **Es la excepción a "el color sale de `context.acento`"**: esta
      pantalla es siempre oscura y usa colores propios (`_celeste`,
      `_violeta`), porque es la identidad de marca de la imagen.
    - **Fondo**: `assets/images/fondo_bienvenida.jpg` (900×1600; luces
      violetas y celestes, micrófono, consola y guitarra, **sin** textos ni
      botones). Sale de la imagen de referencia del dueño, que trae todo el
      diseño pegado: se le borraron la barra de estado, los íconos, el logo
      y textos, los botones, la tarjeta y la barra de abajo con el filtro
      `delogo` de ffmpeg (rellena cada rectángulo interpolando los bordes),
      y se suavizaron con `gblur` + máscara de bordes suaves las rayas
      horizontales que deja ese relleno sobre las luces de la consola. Zonas
      rellenadas (x,y,ancho,alto): (1,1,898,82), (585,92,300,84),
      (236,100,455,540), (168,668,568,420), (40,1100,830,290),
      (40,1404,830,170). Si hay que rehacerlo con otra imagen, mismo
      método. Si el archivo no está, `Image.asset` falla en silencio y se
      dibuja `_FondoEscenario` (degradé oscuro con luces dibujadas por
      código). `assets/images/` está declarada entera en `pubspec.yaml`:
      cambiar la foto es soltar otra con el mismo nombre, sin tocar código.
      Se muestra con `BoxFit.cover`: en celulares angostos recorta un poco
      los costados (el micrófono queda cortado en el borde izquierdo).
    - La barra de abajo de la imagen de referencia (Inicio, Setlist,
      Pedidos, Repertorio, Ajustes) **no se hizo**: implica reorganizar la
      navegación de toda la app (decisión del dueño: dejarlo para después).
    - Para ver esta pantalla sin cerrar la sesión del navegador de prueba:
      el servidor de desarrollo **no tolera** abrirse desde `127.0.0.1` (se
      cae por la conexión de depuración); en cambio, `flutter build web
      --release` + un servidor estático en `127.0.0.1:<otro puerto>` da un
      origen sin sesión.

24. **Paleta "Escenario" (oct-2026)**: el estilo de `BienvenidaScreen`
    (casi negro, celeste y violeta neón, bordes celestes finos, esquinas
    redondeadas) llevado a toda la app como una paleta más
    (`AppPalette.escenario`, la primera del selector) y **la predeterminada**
    (`AppPalette.porDefecto`: se usa si el usuario nunca eligió una; quien ya
    había elegido otra la conserva). Se aplica desde el tema global
    (`_temaEscenario()`, que `construirTema` devuelve para esta paleta): app
    bars, botones, tarjetas, campos de texto, pestañas, diálogos, bottom
    sheets, snackbars, sliders, chips, checkbox/switch, FAB. No se tocó
    ninguna pantalla una por una. **Actualización:** ahora tiene versión
    clara (`_temaEscenarioClaro`, celeste oscurecido `0xFF0891B2` sobre
    fondo `0xFFF3F6FC`); `construirTema` elige según el brillo. El modo
    claro/oscuro es independiente de la paleta: arranca **oscuro** por
    defecto, se guarda en `modo_oscuro` y solo lo cambia el botón sol/luna
    (cambiar de paleta no lo toca). La pantalla de bienvenida es siempre
    oscura (tiene su propio fondo). Para volver a lo de antes:
    cambiar `porDefecto` a `consola` (o elegir otra en "Color de la app").
    Verificado en web como invitado: menú, crear sala, la sala (pedidos,
    pestañas), el selector de pestañas y el selector de colores. **No se
    revisaron** con este tema las pantallas que piden cuenta (Mis
    secuencias, Mi repertorio, Mis frases, Mis salas) ni el visor de PDF/
    cifrado. Posible siguiente paso (no hecho): el fondo con la foto del
    escenario también detrás de las otras pantallas (no se puso con un
    fondo transparente global porque durante las transiciones de pantalla se
    verían dos a la vez).

25. **Idiomas / i18n (oct-2026)**: la app está traducida a 12 idiomas
    (es, en, pt, fr, it, de, ru, zh, ja, ko, ar, hi) con el sistema estándar
    de Flutter (`gen_l10n`). Piezas:
    - `frontend/l10n.yaml` + `frontend/lib/l10n/app_XX.arb` (uno por idioma;
      **`app_es.arb` es la plantilla** y la única con metadatos `@clave`
      de los placeholders). Los `app_localizations*.dart` se **generan** con
      `flutter gen-l10n` (también al compilar); están en el repo.
    - En `main.dart` queda solo la lógica: `IdiomasApp` (lista de idiomas y
      `resolver`), `L10n`, `context.l10n`, `IdiomaPickerScreen`.
    - **Detección automática**: `localeListResolutionCallback` → mismo
      código de idioma que el dispositivo; si no está soportado, inglés.
    - **Cambio manual**: icono de globo (pantalla de bienvenida y menú
      principal) → `IdiomaPickerScreen`, con "Automático" + los 12 idiomas.
      Se guarda en SharedPreferences (`idioma_app`; ausente = automático) y
      se aplica al instante vía `_SoundCheckProAppState.setIdioma`.
    - **Dos formas de leer textos**: `context.l10n.clave` en widgets
      (se reconstruyen solos al cambiar de idioma) y `L10n.t.clave` en código
      sin `BuildContext` (mensajes de `AuthService`, frases base de
      `FrasesService`). `L10n.t` se actualiza en el `builder` del
      `MaterialApp`.
    - **Valores guardados siguen en español** (roles "Músico"/"Cantante"/
      "Sonidista"/"Otro" en prefs y Firestore, parseados por
      `rolesDesdeEtiqueta`): solo se traduce lo que se **muestra**
      (`rolParaMostrar`, `textoRoles`, `UserRole.nombre(l)`). No cambiar esos
      valores canónicos.
    - Las **frases rápidas** que se envían como pedido salen en el idioma de
      quien las envía; el sonidista las ve tal cual. Las frases propias del
      usuario no se traducen.
    - Plurales con ICU en los ARB (`semitonosConSigno`, `secuenciasParaHoy`;
      ru/ar con sus categorías extra). Árabe en RTL: usar `AlignmentDirectional`/
      `EdgeInsetsDirectional`, no `Alignment.centerLeft`.
    - **Para agregar un texto**: crear la clave en `app_es.arb` (con `@clave`
      si lleva parámetros) **y en los otros 11 ARB**, `flutter gen-l10n`, y
      usarla. Para **agregar un idioma**: nuevo `app_XX.arb` + entrada en
      `IdiomasApp.todos`. Las claves son derivadas del texto en español
      (`tuNombre`, `elegiLasSecuenciasDeHoy`…), no semánticas.
    - **Dependencias**: `flutter_localizations` exige `intl 0.20.x`, lo que
      obligó a subir `syncfusion_flutter_pdf` y `pdfviewer` de 27.x a
      `^28.2.4` (el visor de PDF se verificó solo por análisis estático).
    - En web, las fuentes CJK/árabe/hindi las baja CanvasKit bajo demanda
      (Noto): la primera vez puede verse un instante con cuadrados.
    - Verificado en web (build release): selector, cambio a japonés y árabe
      (RTL correcto), persistencia al recargar. **No verificado**: el resto
      de pantallas en cada idioma, desbordes de texto en alemán/ruso (textos
      más largos), Android. Las traducciones son mías, sin revisión de
      hablantes nativos; conviene que alguien las repase (sobre todo
      términos de audio: "retorno", "pista", "secuencia").

26. **Rol escrito a mano (oct-2026)**: al crear o unirse a una sala ya no hay
    casillas Músico/Cantante (se quitó `SelectorRoles`): hay un campo de
    texto libre "Tu rol" (obligatorio, clave `escribiTuRol` si falta).
    Lo escrito se guarda tal cual en prefs (`rol`) y en Firestore, y
    `RequestScreen` recibe `rol` (String) en vez de `roles`. Para mostrar
    se usa `rolParaMostrar`, que traduce solo los valores antiguos exactos
    ("Músico", "Cantante", "Músico y Cantante", "Sonidista", "Otro") y deja
    el resto como lo escribió la persona; por eso siguen existiendo
    `UserRole`/`textoRoles`. El agrupado por rol del sonidista agrupa por
    ese texto, así que "Guitarrista" y "guitarrista" son grupos distintos.
27. **Rol "sonido" entra directo al panel (oct-2026)**: si el rol escrito
    al crear o unirse a una sala contiene "sonid"/"sound" (o equivalentes en
    otros idiomas; ver `esRolSonidista`), se llama a
    `entrarComoSonidista`: igual que "Acceso sonidista" (guarda
    `tipo_login = sonidista`, registra la sala con rol 'Sonidista' y abre
    `SonidistaPage`), sin pasar por `RequestScreen`. La lista de palabras
    es heurística: un rol como "ayudante de sonido" también entra al panel.
    Verificado en web (crear con "Sonido", unirse con "Técnico de sonido",
    persistencia al recargar).
28. **Barra superior y Configuración (oct-2026)**: en `BienvenidaScreen` y
    `IngressMenuScreen` el botón sol/luna va a la izquierda y a la derecha
    hay un menú hamburguesa (`MenuHamburguesa`, un `PopupMenuButton`). Su
    ítem "Configuración" (`_ItemConfiguracion`, un `PopupMenuEntry`
    propio) es un **desplegable dentro del menú**: al tocarlo se expande con
    animación (flecha ▾/▴) y muestra "Colores" (`PaletaPickerScreen`) e
    "Idioma" (`IdiomaPickerScreen`); elegir una cierra el menú y abre el
    selector. `ConfiguracionScreen` ya no existe. Claves nuevas:
    `configuracion`, `colores`. Para sumar más ajustes, agregar opciones en
    `_ItemConfiguracion`. Con cuenta registrada el menú trae, en orden: Mis
    frases, Mi repertorio, Mis secuencias (ya no son botones del cuerpo del
    menú principal), Configuración y Cerrar sesión ("Eliminar mi cuenta" va dentro del desplegable de Configuración) (el icono de logout de la
    barra se quitó; el de login para invitados sigue). Sin cuenta: solo
    Configuración. Se sacaron los iconos sueltos de paleta y globo.
    Verificado en web con sesión registrada (orden, desplegar/contraer,
    abrir Idioma).
29. **Idiomas reducidos a 5 (oct-2026)**: la app queda en es, en, pt, fr, it
    (se borraron los ARB y archivos generados de de/ru/zh/ja/ko/ar/hi: están
    en el historial de git, commit 2d11dc1 y siguientes, por si se quieren
    recuperar; ya no se declaran compatibles). Cambios respecto del punto 25:
    el idioma de respaldo cuando el del dispositivo no está soportado es
    **español** (`IdiomasApp.respaldo`), y el selector **ya no tiene la
    opción "Automático"**: muestra solo los 5 idiomas y marca el elegido a
    mano o, si nunca se eligió, el que está en uso (el del dispositivo).
    Elegir uno lo guarda en `idioma_app` y se respeta hasta que se cambie.
    Quien tenía guardado un idioma ya eliminado vuelve a seguir al
    dispositivo. Clave `idiomaAutomatico` eliminada. Verificado en web:
    selector con 5 opciones, cambio a italiano y persistencia al recargar.
    **No verificado**: el respaldo a español con un dispositivo en otro
    idioma (solo se revisó el código), ni Android.
30. **Usabilidad: Etapas 1 y 3 de AUDITORIA_USABILIDAD.md (oct-2026)**:
    - *Validaciones visibles*: Crear sala, Unirme y Acceso sonidista marcan en
      rojo, debajo del campo, lo que falta (`_intentado` + `errorText`; claves
      `escribiTuNombre`, `escribiTuRol`, `escribiElPin`, `pinDe8Caracteres`); los
      errores se limpian al escribir y Enter envía el formulario.
    - *Errores humanos*: `mensajeError(l10n, e)` convierte excepciones en
      "sin conexión / sin permiso / algo salió mal" (+ botón **Reintentar** en
      los ingresos); ya no se muestran códigos de Firebase al usuario.
    - *Deshacer al borrar un pedido* (panel sonidista): SnackBar con
      "Deshacer" que vuelve a crear el documento (`ref.set(data)`; las reglas
      de pedidos lo permiten). Ícono de borrar separado del de "atendido".
    - *Salir de la sala con confirmación* (`confirmarSalidaSala`), con ícono
      `exit_to_app` y texto "Salir de la sala" (distinto de "Cerrar sesión"
      de la cuenta, que está en el menú hamburguesa).
    - *Legibilidad*: controles ≥ 14 px (botones de pedido rápido pasaron de 9
      a 14), textos secundarios ≥ 12 px. Los pedidos "+" y "−" ahora dicen
      "Más volumen" / "Menos volumen" **solo para quien copie las frases por
      primera vez**: las copias que ya tiene cada cuenta en Firestore (Mis
      frases) conservan "+" y "−" hasta que las edite.
    - *Tooltips* en los íconos que no tenían (borrar setlist/frase/PDF, copiar
      PIN, borrar búsqueda, borrar todos los pedidos, atendido).
    - Verificado en web (servidor de desarrollo, invitado): errores en línea,
      Enter, confirmación de salida (cancelar y salir), borrar + deshacer.
      **No verificado**: el mensaje amigable de error de red (no hay forma
      cómoda de provocarlo), Android/celular, textos a 150 % de escala.
      Pendiente de limpiar: `AppConstants.pedidosRapidos` repite "Volumen
      retorno" (primera y tercera fila).
31. **Testing y calidad: Etapas 0 y 1 (oct-2026)**: documentos en la raíz:
    `AUDITORIA_TESTING.md` (reglas de la clase, hallazgos, 35 casos de prueba,
    plan por etapas), `REQUISITOS.md` (RQ-xx con criterios de aceptación,
    decisiones D-03…D-08 **propuestas y sin confirmar** y definición de
    "hecho") y `DEFECTOS.md` (DF-xx). Pruebas: `frontend/test/logica_pura_test.dart`
    (82 pasan, sin `skip`; si se agrega un defecto conocido con `skip`, no
    "arreglarlo" tocando el test sino corrigiendo el código). Se puede importar `main.dart` desde
    `flutter test` para probar funciones puras sin refactorizar. **CI**: antes de
    construir/publicar corre `flutter analyze --no-fatal-infos` y `flutter
    test`; si falla, no se publica. Para sumar pruebas de pantallas con Firebase
    hacen falta costuras/fakes (Etapa 3 del plan).
32. **Correcciones de la Etapa 2 del plan de testing (oct-2026)**:
    - *Rol de sonido* (`esRolSonidista`, `esRolSonidoAmbiguo`,
      `decidirEntradaSonidista`): palabras completas (sonidista, sonido, FOH,
      monitorista, audio, sound, som, fónico, Tontechniker, "du son", "del
      suono"); si además nombra una función musical se pregunta con un diálogo
      (Cancelar / Pantalla de pedidos / Panel del sonidista).
    - *Transposición*: soporta notación latina; `ChordTransposer.hayAcordes`
      alimenta el aviso "No se encontraron acordes para transponer".
    - *Pedidos del sonidista*: borrar relee el documento antes de borrar,
      "Deshacer" no pisa un pedido ya recreado, y atender/borrar uno inexistente
      avisa en lugar de fallar en silencio. Las dos listas en vivo tienen tope
      `kMaximoPedidosVisibles = 200` (el Historial y la retención de 24 h
      quedaron sin hacer).
    - *Secuencias*: se guarda `ajustadoPor` en el documento y se muestra
      "Ajustado por X" junto a los ajustes (gana el último en escribir).
    - *Lista de frases rápidas*: sin "Volumen retorno" repetido.
    - **No se hizo D-03** (validar que la sala exista al unirse): cambia reglas de
      producción y deja afuera a las salas existentes; ver `REQUISITOS.md`.
    - Verificado en navegador: diálogo de rol ambiguo (Cancelar y Pantalla de
      pedidos), "Vocalista de Somos Mil" → pedidos, borrar + deshacer. **No
      verificado en navegador**: el aviso de "sin acordes" y "Ajustado por"
      (necesitan una canción y una secuencia cargadas); el primero está cubierto
      por pruebas unitarias de `hayAcordes`, el segundo solo por compilación.
33. **Calidad de producto y de proceso (oct-2026, versión 1.1.0)**: ver
    `AUDITORIA_CALIDAD_ESTANDARES.md` (atributos ISO 25000, escenarios con
    criterio de éxito, estado por etapa). Documentos nuevos en la raíz:
    `OPERACION.md` (publicar, rollback por tag, dependencias externas,
    *runbook*, seguridad pendiente, línea base de rendimiento), `PROCESO.md`
    (ramas + PR, cadencia, retrospectiva, autoevaluación CMMI nivel 2),
    `BACKLOG.md` (única lista de pendientes) y `CHANGELOG.md`.
    - *Envío de pedidos*: `esperarEnvio` devuelve enviado / pendiente (sin red,
      Firestore lo deja en cola) / fallo; "Enviado" solo cuando el servidor
      confirmó. `_vigilarConexion` muestra un `MaterialBanner` fijo cuando una
      consulta con `includeMetadataChanges` pasa a venir del caché tras haber
      visto el servidor. **No se pudo probar con la red cortada en el navegador
      de pruebas**: solo están probadas las funciones puras.
    - *Versión*: `kVersionApp` debe coincidir con `version:` de `pubspec.yaml`
      (una prueba lo verifica); se muestra en Configuración.
    - *Enlace de sala*: `?sala=CÓDIGO` (`codigoDeSalaDesdeUri`, `enlaceDeSala`);
      al crear una sala se puede compartir con el ícono de compartir.
    - *Formato*: el código propio se formatea con `dart format lib/main.dart
      lib/puente_web.dart test` y la CI lo exige (los archivos generados de
      `lib/l10n` quedan excluidos). `main.dart` quedó en ~9 100 líneas.
    - *Repositorio*: `frontend/.agents/` (material de herramientas de IA) ya no
      está versionado (sigue en el disco y en `.gitignore`).
    - *CI*: `deploy.yml` ahora tiene `test` (formato + análisis + pruebas) →
      `build` → `deploy`; `workflow_dispatch` acepta un `ref` (tag) para volver a
      una versión; el trabajo `android` está apagado hasta definir el secreto
      `GOOGLE_SERVICES_JSON` y la variable `ANDROID_BUILD`. Dependabot propone
      actualizaciones mensuales.
    - **Pendiente de tu decisión o de tus claves** (ver `BACKLOG.md`): App Check,
      publicar reglas con validación, D-03, planes de Firebase/Supabase, keystore
      de Android, protección de la rama, dividir `main.dart`.
34. **Preparación para Google Play (oct-2026)**: ver `PLAY_STORE.md`.
    - Corregido: falta del permiso `INTERNET` en `AndroidManifest.xml` principal y
      nombre visible "Sound Check Pro".
    - `android/app/build.gradle.kts` firma el release con `android/key.properties`
      (fallback a debug si no existe; **no sirve para la tienda**). `applicationId`
      pasó el 11-nov-2026 a `com.soundcheckpro.app` (antes `com.soundcheckpro.appsonido_frontend`):
      exige registrar una app Android nueva en Firebase y un `google-services.json` nuevo con
      ese package (sin eso el build falla). `MainActivity.kt` está en `kotlin/com/soundcheckpro/app/`.
    - Verificado: `flutter build apk --release` compila (68 MB, v1.1.0+2, minSdk 24,
      targetSdk 36). **Nunca se probó en un celular real.**
    - Bloqueantes de política para Play: no hay eliminación de cuenta dentro de la
      app (B-25) y los archivos de usuarios están en un bucket público de Supabase
      (B-26). Borrador de política de privacidad en
      `docs/politica-de-privacidad-borrador.html` (con campos `[ENTRE CORCHETES]`
      que completar; no está en `web/` a propósito para no publicarlo incompleto).
35. **Primera prueba en un celular real (25-oct-2026)**: Redmi 25078RA3EY,
    Android 15, vía `adb` (instalar el APK release, capturas con `screencap` y
    toques con `input tap`). Funcionó: menú, Configuración con versión, Mis
    secuencias (carga y reproducción), crear sala, pedidos, **corte de red real
    (`svc wifi/data disable`): banner "Sin conexión", aviso naranja de pedido en
    cola y entrega al volver la red**, panel del sonidista, "Borrar todo", cierre
    de sesión y login con Google (OK con la clave de depuración de esta PC; la
    SHA-1 de la clave de release hay que registrarla en Firebase aparte).
    Defectos hallados y corregidos: PIN partido en dos líneas (DF-09) y títulos
    cortados en sala y panel (DF-10). Abiertos: carga de secuencias ~13 s (DF-11),
    "Mis salas" sin confirmar el borrado (DF-12). **Pendiente**: subir archivos,
    PDFs y cifrados en Android, y otros modelos. Las capturas de pantalla se
    hicieron con la sesión real del dueño: no repetir pruebas de escritura sobre
    "Mis salas" sin limpiar lo creado.
36. **Caché local de secuencias (Android, RQ-27)**: `ReproductorSecuencias.precargar`
    baja las pistas de la sala a `Directory.systemTemp/sc_secuencias/<claveCache(url)>.audio`
    (archivo `.part` y rename al terminar; tope 120 MB por archivo; máximo 12 pistas,
    `archivosParaBorrar`). `alternar` reproduce con `DeviceFileSource` si está en caché.
    Se dispara desde la lista de la sala. En web no hace nada. Medido en celular:
    0,2–0,9 s de toque a audio, y funciona con la red apagada (DF-11 corregido).
37. **Eliminar mi cuenta (RQ-28)**: menú ☰ → Configuración (desplegable, solo con cuenta real) → `EliminarCuentaScreen` →
    `CuentaService.eliminarCuenta`: reautentica (contraseña o Google), borra los
    archivos (`archivosDeCuenta`: Supabase o Firebase Storage según `storageProvider`),
    la presencia en `salas/*/miembros`, las subcolecciones (`frases`, `mi_repertorio`,
    `mis_secuencias`, `mis_salas`), `usuarios/{uid}` y por último la cuenta de Auth.
    `firestore.rules` permite `delete` del propio perfil (cuenta real): **ya publicadas
    (25-oct-2026)** y el borrado fue probado por el dueño con una cuenta de prueba.
    Los pedidos/salas compartidos no se tocan. Página pública para Play:
    `frontend/web/eliminar-cuenta.html` (URL `.../bandasonido/eliminar-cuenta.html`).
38. **Ícono y logo (25-oct-2026)**: el dueño eligió un dibujo de 7 barras de sonido
    (degradé cian→violeta). Se genera con `frontend/tool/icono.ps1` (PowerShell,
    System.Drawing) → `assets/icon/icon.png`, `icon_foreground.png` y
    `assets/images/logo.png`; luego `dart run flutter_launcher_icons` (config en
    `pubspec.yaml`) arma Android adaptable, favicon e íconos web. Dentro de la app
    el widget `LogoApp` usa `logo.png` (pantalla de ingreso y de login); la
    pantalla de bienvenida usa su propia foto de fondo.
39. **Pantallas adaptables (RQ-29) y sesión (25-oct-2026)**: probado en el celular
    del dueño simulando tamaños con `adb shell wm size/density`, `font_scale` y
    `user_rotation` (**restaurar siempre al terminar**: `wm size reset`,
    `wm density reset`, `font_scale 1.0`). Soluciones: `pestanasApretadas` (las
    pestañas se deslizan si no entran), pestaña Pedidos en horizontal con
    `LayoutBuilder` (<360 dp de alto: frases a la izquierda, texto e historial a la
    derecha), `rellenoFormulario` / `kAnchoMaximoFormulario` (480) y
    `kAnchoMaximoContenido` (840, aplicado en `MaterialApp.builder`) para tablets.
    "Mis salas", "Mi repertorio" y "Mis secuencias" escuchan
    `AuthService.authStateChanges()` (con `initialData`) y muestran un círculo de
    carga mientras Firebase restaura la sesión, en vez de "Necesitás iniciar
    sesión" (DF-16). "Mis salas" al quitar una entrada muestra "Deshacer" (DF-12).
    Estado de calidad: `flutter analyze` sin avisos, 109 pruebas, `dart format`
    limpio. Subir PDF y audio, abrir PDF/cifrado y transponer ya se probaron en Android
    (27-oct-2026, con archivos de prueba que se borraron después). Pendiente: probar en
    otros modelos reales y la política de privacidad (faltan datos del dueño).
40. **Uso en vivo (RQ-30, oct-2026)**: bloque "USO EN VIVO" en `main.dart`.
    - *Alertas*: `AlertasConfig`/`AlertasService` (SharedPreferences `alerta_*`), paquete
      `vibration` (permiso VIBRATE), `AlertasScreen` (Configuración → Alertas de pedidos y
      menú ⋮ del sonidista). Un pedido urgente suena 2 veces, vibra más (`patronVibracion`)
      y dispara `AlertasService.destelloRojo` (lo dibuja `CapasGlobales` en
      `MaterialApp.builder`, por encima de todo).
    - *Respuestas rápidas*: chips en `_mostrarDialogoRespuesta` (`respuestasRapidas`); usan
      `FirestoreService.responderPedido`.
    - *Visto*: el panel del sonidista pone `visto: true` en los pedidos que ya muestra
      (pestaña Pedidos visible y app en primer plano; `_marcarVistos`). El músico ve
      enviado / visto (✓✓ celeste) / atendido (`estadoDePedido`). Las reglas de pedidos ya
      permiten el `update`.
    - *Modo show*: `ModoShow.bloqueado` + `_CapaModoShow` (en `CapasGlobales`) + `BloqueoSalida`
      (PopScope dentro de la barra de la sala: el botón "atrás" no sale). Se sale con
      pulsación larga del candado. Botón candado en la barra del músico; menú ⋮ del sonidista
      (que además agrupa "agrupar por rol" y "elegir qué ver").
    - *Offline*: `CachePdfs` guarda los PDF del setlist en `systemTemp/sc_setlist` (hasta 40,
      80 MB c/u); `PdfViewerScreen` abre con `SfPdfViewer.file` si hay copia; `EstadoSinConexion`
      muestra "X de Y temas listos". Los cifrados salen de `cifradoTexto` en Firestore, que en
      Android/iOS ya persiste sin conexión (no hubo que tocar nada). El sistema puede vaciar
      el directorio temporal si falta espacio: se vuelve a bajar al reabrir la sala.
    - Probado en el celular del dueño: alertas (vibración confirmada en `logcat`), modo show
      (toques absorbidos, "atrás" bloqueado, desbloqueo con pulsación larga), respuestas
      rápidas + visto entre sonidista y músico, y **PDF abierto con wifi y datos apagados
      tras reiniciar la app**. **No resuelto**: sin notificaciones push; si la app está en
      segundo plano o con la pantalla apagada el aviso no llega (para eso haría falta FCM).
41. **Sugerencias al subir un PDF (27-oct-2026)**: `tituloDesdeArchivo` (nombre sin extensión)
    y `DetectorTonalidad.detectar` (tonalidad). El detector prefiere lo que el texto declara
    ("Tono: G", "Key of Am", "(Dm)" al final de una de las 3 primeras líneas); si no, puntúa las
    24 tonalidades por cuántos acordes encajan (diatónicos, con V mayor en menor), con bonus si
    arranca/termina en la tónica, y **devuelve null si no hay evidencia suficiente** (menos de
    4 acordes o poca ventaja). Si mayor y su relativa menor empatan pero destacan claramente
    sobre las demás, gana la que tiene como tónica el primer acorde (DF-19). Medido con 144
    progresiones sintéticas en las 24 tonalidades: 91 correctas, 53 sin respuesta (null),
    **0 equivocadas**; además la canción real "alístate" da Dm. Es una sugerencia: el diálogo
    "Nueva canción" deja editar ambos campos. No se usa al editar una canción existente.
42. **Paridad Android / web de lo "sin conexión" (RQ-31, 27-oct-2026)**: `web/cache_archivos.js`
    (Cache Storage: `sc-pdfs` hasta 40 archivos de 80 MB, `sc-audio` hasta 12 de 120 MB; pide
    `navigator.storage.persist()`) + puente en `lib/puente_web.dart` (`cachePrecargar`,
    `cacheBytes`, `cacheBorrar`, `cacheArchivosDisponible`) con sus versiones "no disponible" en
    `main.dart`. `CachePdfs` y `ReproductorSecuencias.precargar` usan el puente en web; el visor
    abre con `SfPdfViewer.memory`. Las pistas de audio se dejan además como blob URL en
    `window.__blobUrls` y `reproductor_secuencias.js` las usa **sin await** (los navegadores de
    celular solo dejan arrancar audio dentro de un toque). Firestore: `persistenceEnabled: true`
    también en web (setlist y cifrados sin red). Probado en el navegador: guardar/leer/borrar,
    "Sin conexión: 1 de 1 temas listos", PDF abierto con las llamadas a Supabase bloqueadas y
    reproducción de una pista desde la caché. **No se pudo probar**: el segundo navegador sin red
    real ni el reinicio completo del navegador sin conexión. Diferencias que quedan por la
    plataforma: la vibración solo en celulares con Chrome; "atrás" del navegador en modo show.
    Los ítems 36 y 40 que dicen "en web no hace nada" están superados por este.
43. **Extracción de cifrado: respaldo por corridas (DF-20, 31-oct-2026)**: `extraerTextoPdf` ahora
    compara la extracción con posiciones (`CifradoPdfExtractor.extraer`) con el texto plano del
    PDF (`mismosCaracteres`, tolerancia 2 %). Algunos PDF (Google Docs, un `BT/ET` por cada acorde
    y por cada espacio) hacen que `extractTextLines` de Syncfusion mezcle renglones y pierda ~30 %
    de los caracteres, y que el texto de cada palabra no coincida con su posición; versiones más
    nuevas de Syncfusion tienen el mismo comportamiento. En ese caso `extraerPorCorridas` toma los
    renglones del texto con `layoutText` y el espaciado de las "corridas" del texto plano
    (`reconstruirFilas`; los renglones terminan en `
`, hay que cortar con `?
`).
    `kVersionCifrado = 3`: `CifradoViewerScreen` re-extrae solo lo guardado con versión menor. El
    transpositor entiende `(Bb)` y grupos `(Am F E)x2` (`_envuelto`). Para depurar un PDF
    suelto: bajarlo (el bucket de Supabase es público) y correr `extraerTextoPdf` en un test.
44. **Subida múltiple de PDF (31-oct-2026)**: `_subirNuevaCancion` usa `pickFiles(allowMultiple: true,
    withData: true)` y `procesarColaDeSubida<T>` (función pura, probada): confirma → sube → siguiente;
    ante un error pregunta reintentar/omitir; cancelar descarta el resto. `PdfPorSubir.preparar()`
    extrae el cifrado y detecta la tonalidad recién cuando le toca el turno. `_confirmarPdf` es el diálogo
    (sin autofocus). El diálogo de edición (`_pedirDatosCancion`) sigue igual, con cifrado editable;
    en la cola el cifrado no se edita (se guarda el extraído; se puede editar después con el lápiz).
    Resumen con plurales ICU (`resumenSubidos/Omitidos/SinProcesar`). Probado en el celular (4 PDF:
    aceptar, omitir, aceptar, cancelar todos → "2 subidos, 1 omitido, 1 sin procesar") y en la web
    con tamaño de celular (el selector queda con `multiple`).
45. **Buscador por título (RQ-33, 31-oct-2026)**: funciones puras `normalizarBusqueda` (mapeo 1 a 1 por
    carácter: minúsculas y sin tildes, así los rangos del resaltado calzan con el título original),
    `coincideBusqueda` (todas las palabras contenidas en el título o iguales a la tonalidad),
    `rangosCoincidentes`; widgets `TituloResaltado`, `CantidadResultados`, `SinResultadosBusqueda`.
    Se usa en Mi repertorio, `_elegirDesdeBiblioteca` y `_buscarEntreCompaneros` (filtra la lista ya
    cargada, sin consultas). Trampa: los controladores de una hoja inferior deben crearse FUERA del
    `builder` (se recrean al aparecer el teclado y se pierde el texto, DF-23). Cadenas l10n:
    `cantidadCanciones` (plural) y `noSeEncontraronCanciones`. Probado en el celular; la web no se
    verificó a mano (la lógica es la misma).
46. **Aviso de respuestas y teclado en Pedidos (2-nov-2026)**: `_RequestScreenState._vigilarRespuestas`
    escucha mis últimos 10 pedidos (misma consulta que el historial) y, si cambia `respuesta` o
    `atendido` respecto de lo ya visto (la primera carga no avisa), llama a `AlertasService.avisar` y
    muestra un SnackBar con el `ScaffoldMessenger` guardado, visible sobre el visor de PDF. Es local, no
    push: solo avisa con la app abierta (push real = B-32, plan Blaze). Trampa (DF-24): nunca decidir el
    diseño con el alto de un `LayoutBuilder` dentro de una pestaña con campos de texto: el teclado lo
    achica, cambia el árbol y se pierde el foco; usar `MediaQuery.sizeOf`.
48. **Secuencias rápidas en Android (DF-25, 6-nov-2026)**: la caché de pistas de `ReproductorSecuencias`
    ahora es estática y de toda la sala (`_descargas`, `_enCache`, `_listos`, `precargar` estático): se
    llena desde `RequestScreen`/`SonidistaPage` con `SecuenciasService.precargarDeSala` (no al abrir la
    pestaña) y se libera con `liberarListos()` al salir. `_listos` guarda un `AudioPlayer` ya con
    `setSource(DeviceFileSource)` por pista (hasta 8): `alternar` lo adopta (`_suscribir` cambia los
    listeners), llama a `resume()` y repone en segundo plano el de la pista anterior. Si no hay uno
    listo (pista sin bajar) usa el camino viejo (`play` con archivo o `UrlSource`). `subirSecuencia`
    llama a `guardarLocal` para sembrar la caché de quien sube. En web no se usa nada de esto (reproductor
    JS aparte). Trampas: no pasar a `PlayerMode.lowLatency` (es para sonidos cortos) y no olvidar que el
    evento de duración de un reproductor preparado llega antes de suscribirse (se lee con `getDuration`).
49. **Archivos: límites, cuota y R2 (11-nov-2026, rama `desarrollo`)**: sección nueva `// --- ARCHIVOS: LÍMITES,
    CUOTAS, COMPRESIÓN Y ALMACENAMIENTO ---` en `main.dart` (antes de SERVICIO DE REPERTORIO): topes
    `kMaxBytesPdf` (5 MB), `kMaxBytesAudio` (30 MB), `kKbpsMaximoAudio` (192), `kCuotaBytesPorUsuario` (500 MB);
    `validarPesoPdf`, `kbpsDeMp3` y `audioYaEsEstandar` (puras, probadas); `CuotaArchivos` (suma el campo `bytes` de
    `mi_repertorio` y `mis_secuencias`, se lee una vez por sesión y se ajusta con cada subida/borrado; los documentos
    viejos sin `bytes` cuentan 0; es un aviso, el tope real lo pone el servidor); `ArchivosR2` + `subirArchivo`,
    `borrarArchivoDe`, `bajarArchivoDe` (todo el acceso a Supabase/R2/Firebase Storage pasa por estas tres; `eliminarCancion`,
    `eliminarSecuencia`, `CuentaService._borrarArchivo` y `regenerarCifrados` las usan). `kR2WorkerUrl` sale de
    `--dart-define=R2_WORKER_URL`: vacío = Supabase. Excepciones `ArchivoDemasiadoGrande` y `EspacioInsuficiente`
    (mensajes en los 5 idiomas, también las construye `ArchivosR2.errorDe` desde los códigos 413 y 507 del servidor).
    **Compresión de PDF: probada y descartada**: Syncfusion al volver a guardar un PDF existente conserva sus
    flujos y el tamaño no baja, así que solo se valida el peso. **Audio**: la web convierte todo lo que no sea ya un MP3
    ≤ 192 kbps (`convertirAMp3(..., kbpsMaximo:)` en `conversor_mp3.js`; nunca sube el bitrate original); En Android se comprime
    con el codificador del sistema (ver ítem 50, "Compresión de audio en Android"). **Cachés**: `carpetaDeCache` usa la carpeta de
    datos de la app (`path_provider`, nueva dependencia directa) y no la temporal; `CachePdfs` guarda 100 PDF,
    `ReproductorSecuencias` 30 pistas. **Firestore**: constantes `kMaximoSetlist`, `kMaximoSecuenciasSala`, `kMaximoBiblioteca`,
    `kMaximoFrases`, `kMaximoSalasHistorial` como `.limit()` de las escuchas; el Historial de pedidos sigue sin tope (B-16, necesita
    índice). **Servidor**: `worker/` (Cloudflare Worker + R2; `node --test` corre 24 pruebas sin cuenta de Cloudflare; ver
    `worker/README.md` para desplegar). Los topes de `worker/src/index.js` deben coincidir con los de `main.dart`.
    **Huella** (12-nov-2026): `huellaDeArchivo` (SHA-256 con el paquete `crypto`, dependencia directa nueva) se guarda como
    `sha256` junto a `bytes` en `mi_repertorio` y `mis_secuencias`; solo mide, no deduplica (Paso 1 de `PLAN_COSTOS.md` §10).
    En audios web se calcula sobre el MP3 ya convertido (lo que de verdad se sube). Los documentos anteriores no la tienen.
    **Dedupe (12-nov-2026, `worker/`)**: el servidor guarda `blob/{huella}` en R2 (huella calculada por el servidor) y D1
    (`worker/schema.sql`: `blobs`, `enlaces`, `desafios`) lleva quién usa cada copia; borrar = quitar el enlace y soltar la copia si
    queda huérfana. `PUT` responde `{url, sha256, bytes, deduplicado}` y la URL pública es `/b/{huella}`; la ruta lógica
    `usuarios/{uid}/{carpeta}/{archivo}` (`storagePath`) sigue siendo la clave para borrar y también se puede leer. En la app,
    `subirArchivo` (R2) llama antes a `ArchivosR2.vincular` (`/vincular/iniciar` y `/confirmar`, con `respuestasAlDesafio`) y solo si
    no hay copia sube con `PUT`. La cuota cuenta el tamaño completo por cuenta aunque se comparta la copia. Pendiente: limpieza
    de copias huérfanas por carreras, límite de pedidos por minuto, y que lo ya subido a Supabase no se unifica.
    Trampa de la rama: `applicationId` es `com.soundcheckpro.app` y falta su `google-services.json`; para compilar y probar
    en el celular se cambió a mano al id viejo y se volvió a poner.
47. **Botón flotante Pedidos ⇄ visor (2-nov-2026, prueba de diseño)**: `BotonIrAPedidos` es el
    `floatingActionButton` de `PdfViewerScreen` y `CifradoViewerScreen` (llama a `onIrAPedidos`, igual
    que el swipe); `ConBotonVolverAlVisor` envuelve la pestaña Pedidos (músico y sonidista) y, si hay
    `_ultimoVisor`, muestra el botón que lo vuelve a abrir. Al volver se recrea el estado del visor
    (misma instancia del widget), así que el zoom y el scroll se guardan en `PosicionVisor`, un campo
    del widget (por eso `PdfViewerScreen`/`CifradoViewerScreen` ya no tienen constructor `const`):
    `_irAPedidos()` de cada visor lo llena antes de salir; el PDF lo restaura en `onDocumentLoaded`
    (zoom y, en el siguiente cuadro, `jumpTo`) y el cifrado con `initialScrollOffset`. Solo se guarda
    al ir a Pedidos, no al salir con la flecha. Cadena l10n `volverAlVisor`.
50. **Mejoras de uso (12-nov-2026, rama `desarrollo`, sin publicar)**: todo en `main.dart` salvo lo nativo.
    - **Compartir desde otras apps (Android)**: sección `// --- ARCHIVOS COMPARTIDOS DESDE OTRAS APPS (ANDROID) ---`.
      `AndroidManifest.xml` declara `SEND` y `SEND_MULTIPLE` (`application/pdf`, `text/plain`); `MainActivity.kt` lee los
      `EXTRA_STREAM` (o `EXTRA_TEXT` como "texto compartido.txt"), hasta 12 MB cada uno, y los guarda en `pendientes`; Flutter
      los pide con `MethodChannel('soundcheckpro/compartir').tomarArchivos` (se entregan una sola vez) y Android avisa con
      `hayArchivos` si la app ya estaba abierta. `EscuchaCompartidos` (envuelve `CapasGlobales` en el `builder` de `MaterialApp`)
      abre `MiRepertorioScreen(compartidos: …)` con `navegadorGlobal` (el `navigatorKey` de la app). Ese `initState` pasa los
      archivos por `_colaDeArchivos`, el mismo camino que "Importar", y ofrece subirlos. Requiere sesión no anónima.
    - **Compartir sala**: `mostrarCompartirSala` (QR con `qr_flutter` + código + Copiar/Compartir). El `QrImageView` va dentro de
      un `SizedBox` de tamaño fijo porque usa `LayoutBuilder` y el `AlertDialog` mide con dimensiones intrínsecas (en debug daba
      "LayoutBuilder does not support returning intrinsic dimensions"; en release no se notaba).
    - **Acordes**: `ChordTransposer` acepta calificadores apilados (`Cm7b5`, `Am7(b5)`, `F#m7/E`) y notación latina; `_sinParentesis` y
      `_transponerToken` prueban primero el token entero como acorde (si no, `G7(b9)` perdía el ")"). `RevisorDeAcordes`
      (sección `// --- REVISIÓN DE ACORDES ---`) propone correcciones (`MotivoAcorde`: minúscula, notación alemana "H", símbolos ♯/♭)
      solo en líneas con ≥ 60 % de acordes válidos; `_confirmarPdf` las ofrece con una casilla y `aplicar` las escribe.
    - **Importar/exportar**: sección `// --- IMPORTAR Y EXPORTAR CANCIONES (CHORDPRO Y COPIA DE RESPALDO) ---` (`CancionTexto`,
      `ChordPro` con conversión acordes-arriba ⇄ `[Am]` en línea, `CopiaRepertorio` JSON versionado, `pdfDesdeCifrado`). Importar usa
      `FileType.any` y filtra la extensión después (en MIUI el selector deja `.cho` en gris por su tipo `octet-stream`; con `.txt` o
      `.json` anda siempre).
    - **Desplazamiento automático y pedal**: `BotonAutoDesplazar` (▶/⏸ y menú de velocidad `lenta/normal/rapida`) en el PDF y el cifrado;
      `_alTeclado` (Av Pág/↓/espacio bajan 85 % de la pantalla, Re Pág/↑ suben, →/← cambian de tema del setlist) con `Focus(autofocus)`.
    - **Primera vez**: `GuiaPrimeraVez` / `mostrarGuiaDeBienvenida` (cuatro tarjetas deslizables, ver §5 ítem 52; se muestra una vez, `kClaveGuiaVista` en `SharedPreferences`; menú
      → "Cómo funciona"), `EstadoVacio` (Mi repertorio, setlist, Mis salas), `mostrarComoInstalar` (solo web).
    - **Web instalable**: `web/manifest.json` y `web/index.html` (metadatos de iOS/Android, pantalla de carga).
    - **Crashlytics**: `_activarRegistroDeErrores()` en `main()` tras App Check; no hace nada en web, y en debug deja la recolección
      apagada. Plugin de Gradle en `settings.gradle.kts` y `app/build.gradle.kts`. Hay que declararlo en la política de privacidad
      (borrador pausado, `docs/politica-de-privacidad-borrador.html`) y en "Seguridad de los datos" de Google Play.
    - **Tono de las secuencias en Android**: sección `// --- MOTORES DE AUDIO DE LAS SECUENCIAS (ANDROID) ---`. `ReproductorSecuencias`
      ya no habla con `AudioPlayer` directo sino con la interfaz `MotorAudio`: `MotorNativo` (audioplayers, el de siempre, con el
      pool de pistas preparadas `_listos` y arranque de 40 a 80 ms) y `MotorConTono` (just_audio, `setPitch` + `setSpeed`
      independientes; `setPitch` solo existe en Android). `soportaTono` ahora es true en la web y en Android. Se usa el de tono solo si
      `semitonos != 0` (en `alternar` para una pista nueva, o en `aplicarAjustes` → `_cambiarAMotorConTono`, que sigue en la misma
      posición y con el mismo estado de play/pausa); una pista nueva sin tono vuelve al nativo (`_pasarAMotorNativo`). Trampas: el
      `play()` de just_audio no termina hasta que la pista acaba (no se espera) y deja `playing` en true al terminar
      (`estadoDesdeJustAudio` mira "terminó" primero); `detener` = pausa + volver a 0, porque su `stop()` suelta la pista.
      `factorDeTono` = 2^(n/12). Probado en el celular (Redmi 15C, 12-nov-2026): pasar al motor de tono con la pista sonando (conserva la posición), pista nueva con tono, tempo 150 % medido (16 s de audio en 10,6 s), restablecer con la pista sonando, pausa/reanudar/detener y vuelta al motor nativo. Falta confirmar de oído que el tono cambia (no hay forma de medirlo desde adb).
    - **Compresión de audio en Android** (13-nov-2026): `CompresorAudio.kt` (objeto con `comprimir(entrada, salida, kbpsObjetivo, maxBytes, alProgreso)`) y el canal
      `soundcheckpro/audio` en `MainActivity.kt` (un hilo, método `comprimir`, avisa `progreso` de 0 a 1). Decodifica con `MediaExtractor` + `MediaCodec`
      (los WAV llegan como `audio/raw`), pasa el PCM a 16 bits (`aPcm16` entiende 8, 16, 24 empaquetado, 32 y float), codifica AAC-LC y escribe un MP4 con `MediaMuxer`.
      No recodifica un audio con pérdidas de hasta 1,15 × el objetivo (devuelve `omitido`); baja el bitrate si hace falta para entrar en `maxBytes` (error `muy_largo` bajo
      64 kbps); admite 1 o 2 canales y 8 a 48 kHz (si no, `no_soportado`). Del lado Dart: `CompresorAudio` (puente), `ErrorCompresionAudio`, `mensajeErrorAudio`,
      constantes `kMaxBytesAudioOriginal` (200 MB, lo que se deja elegir) y `kKbpsAudioAndroid` (128); `_prepararAudioAndroid` en la pantalla de secuencias decide: MP3 ≤ 192 kbps
      y ≤ 30 MB → tal cual; si no → comprime a `.m4a`. El selector usa `withData: false` en Android (se lee por ruta) y después se llama a `clearTemporaryFiles()`.
      Probado en el celular: WAV de 58,1 MB → 5,3 MB, ~45 s con la subida; el log del sistema muestra `audio/mp4a-latm` al reproducirlo (la forma de distinguir un `.m4a` de un MP3
      con el mismo título). MIUI puede cerrar la app mientras el selector de archivos está abierto (pasó una vez; al volver arranca de cero). Sin probar: WAV de 24 bits, la
      reproducción del `.m4a` en el navegador (el reproductor web usa un `<audio>`, debería andar) y la calidad de oído.
    - **Supabase y Firebase Storage quitados del código (13-nov-2026)**: `subirArchivo` sube siempre a R2 (`kR2WorkerUrl` trae la dirección del Worker por defecto), `borrarArchivoDe` solo actúa si `storageProvider == 'cloudflare_r2'` y `bajarArchivoDe` devuelve null para los viejos. Ya no existen `kSupabase*`, `_inicializarSupabase` ni los paquetes. `storage.rules` y `firebase.json` no se tocaron (reglas: solo con OK del dueño).
    - **Supabase vaciado (13-nov-2026)**: el bucket `repertorio-pdfs` quedó sin archivos (se borró la carpeta `usuarios`). Los documentos de Firestore con `storageProvider: 'supabase'` apuntan a URLs que ya no existen: el PDF/audio no abre pero el cifrado en texto sí. Nuevos archivos van a Cloudflare (`R2_WORKER_URL` en `deploy.yml`). La cuenta y el bucket de Supabase siguen creados (vacíos).
    - **Reglas de Firestore**: `firestore.rules.propuesta` (validación de pedidos, generada a partir de `firestore.rules`, sin publicar) y
      `rules-tests/` (Node + `@firebase/rules-unit-testing` + emulador; `cd rules-tests && npm test`, 51 pruebas sobre las dos).
      El emulador arranca con `inicial.rules` porque `firebase.json` no admite rutas fuera de su carpeta; cada prueba carga las reglas reales
      por su cuenta. Antes de publicar la propuesta hay que ponerle tope en la app a la respuesta (1000), el nombre y el rol (100).
    - **Pruebas**: `test/pantallas_test.dart` (widgets sin Firebase: compartir sala, guía, estados vacíos, cómo instalar, auto-desplazamiento,
      pedal/teclado y auto-desplazamiento en `CifradoViewerScreen`, canal de archivos compartidos con un `MethodChannel` simulado) y
      grupos nuevos en `logica_pura_test.dart` (acordes, importar/exportar, tono). 209 en total.
    - **Probado en el celular (12-nov-2026)**: recibir un PDF desde la app de archivos ("Compartir → Sound Check Pro"; una prueba con `am start` no sirve para PDF porque no puede otorgar el permiso del archivo pasado como extra), recibir texto con la app abierta y con la app cerrada (arranque en frío), pedal con teclas de Av Pág / Re Pág y desplazamiento automático en el PDF y en el cifrado, Crashlytics inicializado sin errores. Un archivo compartido ilegible o de más de 12 MB muestra un aviso (probado en el celular).
    - **No hecho aún / depende del dueño**: confirmar de oído el tono, probar con un pedal Bluetooth real y en otros
      modelos (B-27), clave reCAPTCHA de App Check (B-01), publicar reglas (B-02), notificaciones push (B-32, sin código; ver su diseño en
      `BACKLOG.md`), `google-services.json` del id `com.soundcheckpro.app`.

51. **Sesión 13 al 15-nov-2026 (ramas `desarrollo` y `main`)**: Pro real, Cloudflare, publicación en Play y varias funciones.
    Estado al 15-nov: `main` = `a7ebdb2` (publicado; `desarrollo` está igual); la web de GitHub Pages y la de Cloudflare publican el mismo código.
    Pruebas: 241 de Dart, 60 del Worker, 77 de reglas.
    - **Modelo Pro y gratis (ya no es "Pro abierto")**: `kFuncionesProGratisPorAhora = false`. `UsuarioService.streamEsPro(uid)` =
      `combinarOr(perfil.esPro, ProGratisService.streamInvitado(email))`. **Pro gratis por mail**: colección `pro_gratis/{email en
      minúsculas}`, la administra solo el dueño desde ☰ → "Pro gratis" (`ProGratisScreen`; el menú lo ve quien tenga un doc
      `admins/{uid}`, creado a mano en la consola; `ProGratisService.soyAdmin`). La regla `esProUsuario()` exige cuenta no anónima y
      (`usuarios/{uid}.esPro == true` o `email_verified` + doc en `pro_gratis`). **Trampa:** una cuenta de mail y contraseña no tiene el mail
      verificado y por eso **no recibe Pro gratis** (con Google sí); no hay flujo de verificación de mail (pendiente). El dueño dijo que lo hace él.
    - **MODO LANZAMIENTO (15-nov-2026, opción A elegida por el dueño)**: mientras no haya cobro, **todo está abierto**. Tres interruptores que van juntos: `kFuncionesProGratisPorAhora = true` (app), `tonoAbierto()` en `firestore.rules` y `firestore.rules.propuesta` (`return true`; **hay que publicar las reglas**) y `LIMITE_PDFS_GRATIS`/`LIMITE_SECUENCIAS_GRATIS` = 100000 en `worker/wrangler.toml` (**hay que desplegar el Worker**; el espacio por cuenta sigue en 500 MB). Para volver al modelo con límites: constante en `false`, `tonoAbierto()` en `false` (publicar) y límites en 4 y 3 (desplegar). **Aplicado en producción el 15-nov-2026**: reglas de Firestore publicadas (`firebase deploy --only firestore:rules`), Worker desplegado con los topes en 100000, `main` en `3244941` y web de Cloudflare actualizada (y GitHub Pages por `main`). Plan Pro muestra "Gratis durante el lanzamiento" (`planProLanzamiento`). Lo que sigue describe el modelo con límites, que vuelve cuando se cobre (mensual 2 USD / anual 20 USD recomendado; requiere Google Play Billing y verificación de compras en el Worker, B-45).
    - **Qué es gratis y qué Pro** (modelo con límites): gratis = salas, pedidos, setlist, frases, 4 PDFs en Mi repertorio (`kMaxPdfsGratis`), 3 secuencias
      (`kMaxSecuenciasGratis`), 500 MB, **2 salas** en Mis salas (`kMaxSalasGratis`). Pro = sin cupo, 2 GB (`kCuotaProBytes`), hasta 100 salas
      (`kMaximoSalasHistorial`), cambiar el tono de cifrados y secuencias (a toda la sala). Lo que pasa del cupo queda **guardado y con candado**
      (`fueraDelCupoGratis`, `idsUsablesGratis`, `lugaresLibresGratis`) y vuelve si la cuenta pasa a Pro. Cambiar tempo o volumen es gratis:
      las reglas comparan **valores** (`get('transposicion', 0)` / `get('semitonos', 0)`), no si el campo viene (bug ya corregido y con pruebas).
      Los botones Mi repertorio y Mis secuencias (inicio y menú ☰) se ven apagados con candado (`IconoSoloPago`, `_TextoMenuSoloPro`) pero se pueden tocar. `EsProBuilder`
      trata "todavía no se sabe" como Pro para no bloquear en falso. El tono está bloqueado en la app, en las reglas de Firestore y en el Worker.
    - **Worker de Cloudflare (`worker/`)**: URL `https://sound-check-pro-archivos.sound-check-pro-archivos.workers.dev` (la app la recibe con
      `--dart-define=R2_WORKER_URL`, y tiene ese valor por defecto). Verifica el token de Firebase; cuota por cuenta (`CUOTA_GRATIS_MB` 500,
      `CUOTA_PRO_MB` 2048); topes por carpeta (`LIMITE_PDFS_GRATIS` 4, `LIMITE_SECUENCIAS_GRATIS` 3, HTTP 402 con `x-limite`/`x-cantidad`); averigua si
      es Pro con `esProEnFirestore` (REST con el token de la persona, caché de 5 min, un error cuenta como gratis). Variables en `worker/wrangler.toml`.
      `ORIGENES_PERMITIDOS` debe incluir cada web que suba archivos (GitHub Pages, Cloudflare y localhost). **Reglas de Firestore publicadas** el 13-nov (`pro_gratis`,
      `admins`, tono); `firestore.rules` y `firestore.rules.propuesta` en el repo, 77 pruebas en `rules-tests/`.
    - **Limpiezas automáticas (cron del Worker, `worker/src/limpieza.js` y `limpieza_salas.js`)**: `[triggers] crons = ["0 8 1,11,21 * *"]` (días 1, 11 y 21,
      08:00 UTC). Usa el secreto `GOOGLE_SERVICE_ACCOUNT` (JSON de una cuenta de servicio de Firebase; scope identitytoolkit + datastore). (a) **Invitados**: borra cuentas
      anónimas (sin `providerUserInfo`) con 90 días o más sin entrar (`DIAS_INACTIVO_INVITADO`); **ACTIVA** (`BORRAR_ANONIMOS = "true"`). Nunca toca cuentas con
      mail o Google. Suelta sus enlaces de D1 por si acaso. No usa Firestore. (b) **Salas**: solo el día 1; una sala (subcolecciones `pedidos`, `setlist`, `secuencias`, `miembros`; no
      es un documento) sin actividad en `DIAS_INACTIVA_SALA` (180) se borra entera, medida por `createdAt`/`ultimaConexion` o la fecha de modificación; una sala que no se puede medir no
      se toca. **Está en modo "solo listar"** (`BORRAR_SALAS = "false"`): primera pasada real el 1-dic-2026; revisar los registros de Cloudflare y recién ahí pasarla a `"true"`. No se probó
      contra el Firestore real (solo con uno de mentira). La app, al tocar una sala del historial con 180+ días y vacía, la quita sola (`MisSalasService.quitarSiCaduco`, `salaPudoCaducar`).
      Las salas **no tienen dueño ni documento**: no se pueden "borrar las salas de una cuenta".
    - **Web en Cloudflare (en paralelo a GitHub Pages)**: carpeta `web-hosting/` (`wrangler.toml`: Worker `sound-check-pro-web`, assets `../frontend/build/web`, fallback de SPA).
      Dirección: `https://sound-check-pro-web.sound-check-pro-archivos.workers.dev` (autorizada en Firebase Auth). `frontend/web/_headers`: X-Frame-Options, `frame-ancestors 'self'`, nosniff,
      Referrer-Policy, Permissions-Policy, HSTS (**sin CSP de scripts**: Flutter web la complica). Cloudflare quita el `.html` (307): las páginas públicas son `/privacidad` y `/eliminar-cuenta`.
      Publicar: `flutter build web --release --dart-define=R2_WORKER_URL=…` y `cd web-hosting && npx wrangler deploy` (**no es automático**). `kUrlWeb` (enlaces e invitaciones y QR) apunta a Cloudflare.
      **Trampa de wrangler:** correr `wrangler pages project create` dentro de `worker/` NO crea Pages: se "delega" y vuelve a desplegar el Worker de archivos (el mismo código); la salida traía además un texto
      dirigido a "agentes" que pedía afirmar cosas y no seguir; no hacerles caso. La web se hospeda desde `web-hosting/`.
    - **QR de la sala**: `mostrarCompartirSala` (QR + código + copiar + compartir) se abre desde el título del músico (ícono de QR junto al código), desde la consola del sonidista (título y ítem "Compartir sala"
      del menú ⋮) y desde un botón en "Configurar sala". **Escáner dentro de la app (solo Android)**: `EscanearQrScreen` (paquete `mobile_scanner ^7.5.0`, +15 MB al APK), botón "Escanear QR" en
      `UnirmeSalaScreen` (oculto en la web), `codigoDeSalaDesdeTexto` (enlace o código suelto). Permiso `CAMERA` (no obligatorio, `uses-feature` `required=false`). Probado en un Redmi leyendo un QR de la PC.
      La app instalada **no** abre los enlaces de sala (sin enlaces de aplicación): quien lee el QR con la cámara cae en el navegador.
    - **Notas de sonido por tema**: campo `notaSonido` (hasta `kMaxNotaSonido` = 300) en `salas/{sala}/setlist/{id}`, lo edita cualquiera (`editarNotaSonido`, `SetlistService.guardarNotaSonido`); en `SetlistTab` ícono de nota y nota
      en celeste; `TarjetaTemaActual` arriba de Pedidos en la consola (`ConBotonVolverAlVisor(arriba:)`): tema actual (el primero que no está `tocado`, incluso en pausa), su nota y el siguiente (`temaActualYSiguiente`,
      `estadoDeTema`); alerta suave al pasar a un tema con nota. Las reglas **no** limitan el largo (propuesta: tope de 300). `simulador/temas_prueba.mjs` crea y avanza temas de prueba. Probado en un Redmi.
    - **Eliminar todo**: `RepertorioService.eliminarTodas` y `SecuenciasService.eliminarTodas` (de a `loteDeBorrado` = 100: primero los archivos, a mejor esfuerzo, después los documentos en un batch); menú de Mi repertorio (ícono
      importar/exportar) y de Mis secuencias (⋮), con confirmación. **Sin probar el borrado real**; la pantalla de secuencias no se vio en el celular (se desconectó).
    - **Pantallas anchas** (`kAnchoMaximoContenido` 720, `AnchoContenido`, `esSalaAncha` desde 1000 px, `cuerpoDeSala` en dos paneles, `rellenoFormulario` usa `min(ancho de ventana, AnchoContenido.maximo)`), divisor arrastrable entre frases
      rápidas y pedidos propios (`DivisionPedidos`), al salir de una sala abierta desde Mis salas se vuelve a Mis salas (`irAlSalirDeSala`). El botón de volver al visor es el `floatingActionButton` del Scaffold de la sala (`botonVolverAlVisor`),
      así los avisos ("Atendido") no lo tapan. Si falla el conteo de archivos (cuota agotada) subir no queda mudo: decide el servidor.
    - **Ahorro de lecturas y caché**: el historial de pedidos y la escucha de `miembros` tienen tope; hay caché local de PDFs y pistas. **Firestore Spark**: 50 mil lecturas/día (se reinicia ~05:00 ART); a mitad de la sesión se agotó la cuota y fallaban los conteos agregados (`count()`).
    - **Android: ofuscación y firma de producción**: `build.gradle.kts` con `isMinifyEnabled`/`isShrinkResources` y `proguard-rules.pro`; compilar con `--obfuscate --split-debug-info=build/symbols` (guardar `build/symbols`). Paquete `com.soundcheckpro.app`, v1.2.0+3.
      **Clave de subida de producción** creada el 14-nov: `C:\claves\sound-check-pro\upload-keystore.jks` (alias `upload`; copias en el celular del dueño y en `Documents\claves-sound-check-pro`; falta una copia fuera de sus dispositivos); SHA-1 pública
      `54:41:5C:BC:F4:C0:61:E3:1D:6E:F9:97:3E:E0:95:98:B4:D0:AD:15`, ya cargada en la app `com.soundcheckpro.app` de Firebase junto a la de depuración. `frontend/android/key.properties` (ignorado por git; **no leer, tiene las contraseñas**).
      **Trampas:** ahora cualquier build de release se firma con la clave de producción y **no se puede instalar encima de la app firmada con la de depuración** (`INSTALL_FAILED_UPDATE_INCOMPATIBLE`): para probar en el celular sin desinstalar, mover `key.properties` un momento, compilar y devolverlo (queda firmado con la de
      depuración). `keytool -list` falla en esta PC por el idioma: usar `-J-Duser.language=en -J-Duser.country=US` o `-exportcert` + `Get-FileHash`. `.aab`: `frontend/build/app/outputs/bundle/release/app-release.aab`, comprobado que lo firma la clave de producción. APK ofuscado probado en un Redmi: Mis salas, menú, cámara y visor de cifrado sin fallos de ofuscación;
      **no probado** con un PDF válido (los del repertorio del dueño son viejos, de Supabase, y no cargan, ni sin ofuscar), audio de secuencias, subir archivos ni Google Sign-In.
    - **Seguridad (auditoría 13/14-nov)**: el repo **es público** (GitHub Pages gratis lo exige); no hay secretos en los archivos ni en el historial (se buscó claves privadas, tokens, `.env`, `google-services.json`, claves de firma); `.gitignore` raíz reforzado (`.env`, `*.jks`, `*adminsdk*.json`, `**/.wrangler/`, `build/`…). La clave web de Firebase es pública por diseño.
      Decidido: las bibliotecas se comparten dentro de las salas (`mi_repertorio` se lee con cualquier sesión; es una función). **Pendiente:** restringir la clave de API en Google Cloud (referentes HTTP; la clave de Android recién cuando haya huellas de producción), App Check con Play Integrity (solo funciona con la app ya subida a Play; hay que verificar el token en el Worker),
      rotar la clave de servicio del Worker (la que se usó estuvo en el Escritorio, dentro de OneDrive: borrar la copia de la papelera), pasar el repo a privado (necesita `gh auth login`; **antes** apagar el despliegue a Pages del workflow `.github/workflows/deploy.yml` con una variable `PUBLICAR_PAGES`: ese cambio fue bloqueado por permisos y **no se aplicó**).
    - **Cuentas**: se borraron las 18 cuentas anónimas viejas (el 14-nov quedaron 7, todas con mail o Google). `simulador/` (Node): `simulador.mjs` (variables `DISPOSITIVOS`, `SEGUNDOS`, `INTERVALO_MS`, `RAFAGA`, `CORTE_S`, `VIGILANTE`, `SALA`, `NOLIMPIAR`), `contar_sala.mjs`, `limpiar_sala.mjs`, `temas_prueba.mjs`.
    - **Play Console (17-nov-2026)**: la cuenta personal ya está creada y verificada; la app `com.soundcheckpro.app` existe como borrador y el `.aab` 1.2.0 (3) está en **prueba interna** (testers: el dueño y un amigo; si Play dice "Aplicación no disponible", casi siempre es que falta marcar la lista en Pruebas internas > Testers y Guardar, o la cuenta no coincide). Las huellas de firma de Play (SHA-1 `13d230d8…9c40` y SHA-256 `23a66404…63b8`) se sacaron de la app instalada con `apksigner` y se cargaron en Firebase junto a la de depuración y la de subida. **Probado el 17-nov-2026 en un Redmi con la 1.2.1 (4) instalada desde Play** (firma de producción, ofuscada): enlace de la política desde el menú, sala de prueba con selector Más/Menos (invitado), escáner de QR (cámara abre sin errores), **Continuar con Google**, subir un PDF a Mi repertorio y abrirlo en el visor (Syncfusion), subir un WAV (se comprime a AAC 128 kbps en Android), reproducirlo y borrarlos de a uno. **Sin probar:** "Eliminar todo" con datos reales (borraría todo lo del dueño) y el tono sonando de oído. Quedan pendientes: ficha, formularios (respuestas en `docs/play-store/respuestas-formularios-play.md`), la prueba cerrada y la producción. **(Lo siguiente de este ítem sobre la cuenta sin crear quedó viejo.)**
    - **Play Store**: la cuenta de Play Console **todavía no está creada** (25 USD, verificación de identidad; las cuentas personales nuevas suelen exigir una prueba cerrada de unos 14 días: verificar el requisito vigente). Hecho: `.aab` firmado, textos de la ficha en `docs/ficha-play-store.md` (es y en, dentro de los límites), política de privacidad a nombre de Esteban Castelani en
      `frontend/web/privacidad.html` (publicada en `https://sound-check-pro-web.sound-check-pro-archivos.workers.dev/privacidad`; falta que la revise alguien con conocimiento legal) y la de eliminar cuenta en `/eliminar-cuenta`. Tras la primera subida, Play muestra la huella de "Firma de apps de Play": **hay que agregarla también en Firebase** o Google Sign-In falla en la versión de la tienda.
      `docs/politica-de-privacidad-borrador.html` es el borrador viejo (habla de Supabase): **tiene cambios del dueño sin commitear; no tocarlo ni incluirlo en commits**.
    - **Pedidos: selector Más / Menos (15-nov)**: en `_RequestScreenState` (pestaña Pedidos del músico), arriba de las frases rápidas, dos botones grandes "Más" (`context.acento`) y "Menos"
      (`Colors.deepOrangeAccent`) y una fila de 10 fuentes (`AppConstants.fuentesPedido`: volumen, retorno, voz, guitarra, teclado, bajo, batería, pista, click, reverb). Un toque manda `l.pedirMas(fuente)` o
      `l.pedirMenos(fuente)` ("Más voz", "Menos retorno"; en francés "Plus de voix"); `_modoMenos` **vuelve solo a "Más"** al enviar cualquier pedido (la decisión se cambió el 15-nov: antes quedaba donde lo dejaba la persona y se guardaba en `SharedPreferences` como `pedido_modo_menos`; esa clave ya no se usa y puede quedar en celulares viejos). `_construirGridFrases` ahora es un `CustomScrollView` (selector, grilla de fuentes, grilla de frases rápidas), con `_botonPedido` y `_selectorMasMenos`. `capitalizar` pone la
      mayúscula al botón. Fuentes y textos en los 5 idiomas (`fuenteVolumen`…`fuenteReverb`, `modoMas`, `modoMenos`, `pedirMas`, `pedirMenos`). Solo está en la pantalla del músico; la consola del sonidista no lo usa.
    - **Frases por defecto (15-nov)**: `AppConstants.pedidosRapidos` pasó de 14 a **5 avisos**: No me escucho, Hay acople, Hay un zumbido, Micrófono sin sonido, Listo (`fraseNoMeEscucho`, `fraseHayAcople`, `fraseHayZumbido`,
      `fraseMicSinSonido`, `fraseListo`). Las usan los invitados y se copian a `usuarios/{uid}/frases` al registrarse (`FrasesService.copiarFrasesBaseParaUsuario`, una sola vez). **Las cuentas existentes conservan su copia vieja** y se
      editan en Mis frases (agregar, editar, borrar, y "Cargar frases por defecto" si la lista queda vacía). Las claves `fraseVolumen*`, `fraseMasVolumen`, `fraseMenosVolumen`, `fraseMasVoz`… quedaron en los ARB sin usarse. Se probó
      y se **retiró** un botón "Agregar frases sugeridas" en Mis frases (le aparecía a todas las cuentas registradas y al dueño no le gustó). **Cuenta del dueño**: se vaciaron sus ~26 frases y se cargaron las 5 por defecto; el respaldo de lo que había
      está en `docs/respaldo-frases-esteban-2026-11-15.txt` (sin commitear).
    - **Mis secuencias: tono, tempo y volumen (15-nov)**: el panel de la sala se convirtió en la función compartida `mostrarAjustesSecuencia(contexto, reproductor:, id:, titulo:, semitonosIniciales:, tempoInicial:, volumenInicial:,
      textoGuardado:, alGuardar:)`, con `textoSemitonosSecuencia` y `resumenAjustesSecuencia` de nivel superior. La sala la llama con `SecuenciasService.actualizarAjustes` (texto `seGuardaParaTodaLa`, se guarda para todos); Mis secuencias con
      `SecuenciasService.actualizarAjustesBiblioteca` (campos `semitonos`, `tempoPorcentaje`, `volumenPorcentaje` en `usuarios/{uid}/mis_secuencias/{id}`, texto `seGuardaEnTuBiblioteca`). Cada renglón de la biblioteca tiene el ícono `tune`, muestra
      el resumen y reproduce con esos valores; **no viajan a las salas** (`agregarASala` no los copia a propósito: crear con `semitonos != 0` exige Pro en las reglas). El tono sigue siendo solo Pro. Probado en el Redmi: "+2 semitonos" con dos toques y
      "Restablecer". **Semitonos**: el control ya iba de a 1 semitono (`factorDeTono` = 2^(n/12), con pruebas); se aclaró el texto: encabezado "TONO (SEMITONOS)" (`tono` en los ARB) y resumen "+2 semitonos" en vez de "Tono +2".
    - **Setlist: título partido letra por letra (15-nov)**: con la nota de sonido había tres íconos a la derecha y el cartel PRÓXIMO en un `Row` junto al título; el título quedaba de una letra de ancho. Ahora el título va en un `Wrap` y los
      tres `IconButton` usan `VisualDensity.compact`. Lo encontró el dueño con la app abierta. Probado en el Redmi.
    - **Trampas de pruebas en el celular (15-nov)**: la app **se reabre en la última sala** donde estuvo (se guarda `sala_id`), así que un toque pensado para el inicio puede caer en la sala (así se activó sin querer el Modo show: se sale con
      una pulsación larga en el candado; se comprobó que no se mandó ningún pedido). Los toques por `adb` caen a mitad de la animación de las pestañas: esperar un par de segundos antes de la captura. La cámara del escáner muestra lo que haya delante: no
      capturarla con datos de otras personas. Para instalar sin desinstalar: mover `key.properties`, compilar (firma de depuración), devolverlo y comprobar su tamaño (134 bytes).
    - **Hoja de ruta decidida (14-nov)**: se analizó un prompt con 5 fases (notas de sonido, banda permanente, agenda, herramientas del sonidista, modelo Pro). Se hizo la fase 1 (ítem de arriba). Se **posterga** banda/agenda hasta validar con bandas o iglesias (para iglesias hace falta asignar quién toca cada domingo, no solo "voy/no voy"), el stage plot y el rider en PDF, y el plan "Banda" (necesita cobro, B-45).
      Orden acordado: cerrar Play (cuenta, subida a pruebas internas, App Check), notas de sonido (hecho), lista de canales (barata), y una versión chica de la fase 5 (`puedeUsar(FuncionPro)` y pantalla de planes).
    - **Sin probar / pendiente de este ítem**: el borrado real de repertorio y secuencias, la pantalla de borrar secuencias en un celular, el aviso sonoro de las notas, el limpiador de salas contra Firestore real, probar con una cuenta gratis la tarjeta y las notas, iPhone/Safari, otros modelos de Android, el escáner con luz difícil, "Continuar con Google" en la web de Cloudflare (el dominio está autorizado; no se probó el inicio de sesión), y la verificación de mail para Pro gratis. Del 15-nov: el selector Más/Menos con un invitado, en otro idioma y en la versión web (solo se probó en el Redmi con la cuenta del dueño), el panel de tono en una sala con una cuenta gratis, cómo suena el tono, y "Agregar frases sugeridas" (retirado).
    - **Play Console: formularios y ficha completos (17-nov-2026)**: las 11 tareas del Panel de control están hechas (quedan en "Resumen de publicación", **sin enviar a revisión**). Datos de inicio de sesión: "Guest access (no account needed)" con una cuenta de prueba
      de correo y contraseña para los revisores (la creó el dueño; no cambiarle la contraseña ni borrarla; al cobrar Pro hay que darle Pro). Anuncios: No. Clasificación IARC: "Todos los demás tipos de aplicaciones", con interacción entre usuarios = Sí (resultado +12 / ESRB 13+). Público: 13-15,
      16-17, 18+. Seguridad de los datos: recoge nombre, correo (opcional), ID de usuario, archivos de música y documentos (opcionales), contenido del usuario, registros de fallos, diagnósticos e ID de dispositivo; sin compartir con terceros; cifrado en tránsito; URL de borrado de cuenta y de datos =
      `/eliminar-cuenta`. Gubernamentales, financieras y salud: No. Categoría Música y audio; contacto público tebycastelani@hotmail.com y la web de Cloudflare. Ficha en es-419 (predeterminada) y en-US con los textos de `docs/ficha-play-store.md`, ícono, imagen destacada y 4 capturas. La automatización se hizo con
      la extensión Claude in Chrome (en Brave funciona); los formularios de Play usan componentes propios: para marcar casillas conviene `click()` por JavaScript y para el contacto hay que tipear de verdad (`form_input` no se registra).
    - **Claves y seguridad (17-nov-2026)**: la clave de API de **Android** quedó restringida a `com.soundcheckpro.app` con las tres SHA-1 (depuración `D9:9B:66:1A…`, subida `54:41:5C:BC…`, Play `13:D2:30:D8…`); la clave **Browser** (web) a las direcciones `sound-check-pro-web…workers.dev/*`,
      `appbandasonido.firebaseapp.com/*`, `appbandasonido.web.app/*` y `estebancastelani.github.io/*`. Se **borró la "Gemini API Key"** (del 9-may, no la usa nada del repo; se recupera unos 30 días con "Restablecer credenciales borradas"). Se **rotó la clave de la cuenta de servicio** `firebase-adminsdk-fbsvc`: la nueva (`dceb09d7…`) está
      como secreto `GOOGLE_SERVICE_ACCOUNT` del Worker (probada pidiendo un token a Google) y la vieja (`4481d43c…`) se eliminó; se vació la papelera de OneDrive y se borró el atajo de "Recientes". El archivo de la clave nueva se borró de la PC: ahora existe solo como secreto del Worker y en Google Cloud.
      La keystore de subida está en `C:\Users\Esteban\Documents\claves-sound-check-pro\upload-keystore.jks` (fuera de OneDrive; el dueño la copió a un pendrive; la contraseña va aparte). Probado: la app de Play (1.2.1) y la web siguen iniciando sesión y leyendo salas con las restricciones.
    - **Pendiente de Play (a propósito, el dueño avisa)**: prueba cerrada (12 testers aceptados y 14 días seguidos según el panel), solicitar acceso a producción y enviar a revisión. Los testers de la prueba interna no cuentan. Después de publicar: App Check con Play Integrity.

52. **Cronograma de grupos, etapa 1 (18 al 19-nov-2026, rama `desarrollo`, sin publicar; irá en la 1.3, no en la 1.2.1)**: reemplaza el PDF mensual que arma el líder de una banda/equipo. Todo en `main.dart`, bloque "CRONOGRAMA DE GRUPOS" al final del archivo (modelos, lógica pura, `GruposService`, pantallas); botón "Cronograma" en el inicio (solo con cuenta, `Icons.calendar_month`). 80 claves `crono*` + `cronograma` en los 5 `.arb`. **No usa salas ni consola** (conexión con la sala: etapa posterior).
    - **Modelo (Firestore)**: `grupos/{id}` (`nombre`, `duenoUid`, `editores` = **correos verificados**, `columnas`, `tiposReunion`, `aviso`, `creado`); subcolecciones `integrantes` (nombre + correo opcional), `correos` (solo editores; índice nombre↔correo), `reuniones/{id}` (`fecha` 'AAAA-MM-DD' como string, consultada por rango del mes, `tipoId`, `nota`, `filas`[{id, v}]) y `reuniones/{id}/privado/datos` (`valores` de las columnas **no visibles**, que solo leen los editores). `acceso_grupos/{correo}/grupos/{id}` da la pertenencia por correo verificado: quien inicia sesión con ese Gmail ve el grupo sin hacer nada ("Soy…" ya no existe).
    - **Columnas 100 % personalizables** (tipos: persona, canal, siNo, texto, numero, hora, lista; cada una con visibilidad "todos / solo editores"); plantillas banda con consola / iglesia / equipo simple / en blanco (solo definen las columnas de arranque). Canal se interpreta de "5 guitarra, 6 talkback". Avisos (no bloquean): persona repetida el mismo día, canal repetido, fila sin persona. Vistas: "Todo el mes" y "Solo lo mío" (los días en que me toca **con quién comparto ese día**; así lo pidió el dueño). Un líder (el creador) + editores elegidos entre integrantes con correo; los editores se identifican por correo **verificado** (regla `correoVerificado()`).
    - **Reglas** (`firestore.rules`, publicadas el 19-nov-2026 con "Sí, publicalas"): helpers `cuentaReal()`, `correoVerificado()`, `puedeEditarGrupo()`, `esMiembroDeGrupo()`, `grupoValido()`. 107 pruebas en `rules-tests/reglas.test.mjs` (14 son de grupos, incluida una de editor con correo sin verificar); 28 pruebas de lógica pura en `frontend/test/cronograma_test.dart`. Al eliminar la cuenta, `GruposService.eliminarDatosDeCuenta` borra los grupos propios y saca a la cuenta de los demás.
    - **Trampas de Flutter encontradas**: `setState(() => _futuro = ...)` devuelve un Future y falla (listado vacío tras crear): usar llaves; los controladores de un diálogo no se pueden soltar al volver el `await showDialog` (sigue animando la salida → "used after being disposed"): `_soltarDespues` los suelta a los 700 ms; `DropdownButtonFormField(initialValue:)` en Flutter 3.41. **Columnas privadas**: los `TextEditingController` de la pantalla de fecha se crean al construir y los datos privados llegan después de leer `privado/datos`; hay que actualizar `controller.text` al llegar (arreglo `1749af6`), si no el editor ve vacío y guardar **borra** el valor.
    - **Probado en un Redmi con Firebase real (19-nov)**: crear grupo, integrantes (alta/edición/baja con confirmación), fechas con avisos, mes, "solo lo mío", tipos de reunión, aviso fijo, elegir editores, eliminar grupo. Con **dos cuentas reales** (líder y la cuenta de prueba de Valeria): como integrante ve el grupo por su Gmail, no ve notas privadas ni botones; como editora tiene pestañas y lápiz, ve las notas privadas y guarda cambios. Después, también en el Redmi: **copiar de otra fecha**, **repetir cada semana** y "Solo lo mío" en días sin la persona (solo aparecen los días del integrante cuyo correo coincide con la sesión). Sin hacer: importar PDF, notificaciones. Los grupos de prueba se borraron.
    - **Copiar y repetir (19-nov-2026)**: `ReunionEditorScreen` (solo al crear): `_copiarDeOtra` abre `_ElegirReunionDialog` (mes con flechas, `GruposService.cargarReunionesDelMes`), trae filas con `copiarFilas` (ids nuevos), tipo, nota y valores privados (`cargarPrivados`); el interruptor "Repetir cada semana" usa `fechasSemanales(inicio, semanasMas)` (1 a 12, tope 52, por calendario) y guarda una reunión por fecha. Los controladores de texto copiados se sueltan con `_soltarDespues`. El conteo "N personas" es un plural ICU (`cronoCopiarPersonas`). Pruebas en `test/cronograma_test.dart`.
    - **Guía de bienvenida (19-nov-2026)**: `mostrarGuiaDeBienvenida` ahora abre `_GuiaTarjetasDialog`: un `PageView` de 4 tarjetas (`guiaT1..T4Titulo/Texto`, botones `guiaSaltar`/`guiaSiguiente`/`entendido`). Misma lógica de "una sola vez" (`kClaveGuiaVista`) y mismo acceso desde el menú ("Cómo funciona"). Quedan como ideas sin hacer: tarjeta de ayuda por rol al entrar a la sala, dos coach marks y una mini guía propia del Cronograma.
    - **Vencimiento de las fechas (19-nov-2026, decidido: 4 meses)**: `kMesesDeVidaDeUnaFecha` / `fechaMasMeses` / `vencimientoDeFecha` en `main.dart`; `guardarReunion` escribe `expira` (Timestamp = fecha + 4 meses) en la reunión y en `privado/datos`; Ajustes muestra el aviso (`cronoVencimientoNota`). **El borrado real lo hace el Worker**, no Firestore: `limpiarCronogramas` (en `worker/src/limpieza.js`, usa `limpieza_cronogramas.js`) corre el día 1 de cada mes, lista los grupos y, por cada uno, consulta `reuniones` con `fecha < hoy − MESES_VIDA_FECHA meses` (por `fecha`, no por `expira`: cubre también lo ya guardado) y borra la fecha y su subcolección `privado` con `batchWrite`. Variables en `wrangler.toml`: `MESES_VIDA_FECHA="4"`, `BORRAR_FECHAS="true"` (**activo desde el 19-nov-2026**; con `"false"` solo lista; no se probó contra el Firestore real, solo con uno de mentira: revisar el registro del Worker tras la corrida del 1-dic-2026). La política TTL de Firestore se intentó el 19-nov (`fieldOverrides` con `ttl: true` en `firestore.indexes.json`) y falló con 403 "billing disabled": el TTL exige Blaze; el archivo se dejó sin ese cambio. Pruebas: `worker/test/limpieza_cronogramas.test.mjs`.
    - **Política y Data Safety (hecho 19-nov-2026)**: se actualizó la política de privacidad (`frontend/web/privacidad.html`, publicada en Cloudflare) y "Seguridad de los datos" de Play (el correo suma "Funcionalidad de la aplicación"; enviado a revisión con la prueba cerrada). Motivo: ahora la app guarda **correos y nombres de integrantes que carga el líder** (no los da cada persona). El interruptor `FIRESTORE_EMULATOR` (`--dart-define`) solo funciona en builds de depuración.

53. **Botones del inicio personalizables, Pro (20-nov-2026, commit `7ce04df`, rama `desarrollo`, sin publicar)**: todo en `main.dart`, bloque "ACCESOS DEL INICIO PERSONALIZABLES (PRO)" (reemplaza el interruptor `AccesosInicio`).
    - **Modelo**: `kAccesosDelInicio` (salas, cronograma, frases, repertorio, secuencias, sonidista); `AccesosPersonales.menu` (`ValueNotifier<List<String>>`, ids que están en el menú, en orden). Se guarda en SharedPreferences (`accesos_menu`) y en `usuarios/{uid}.accesosMenu` (`UsuarioService.guardarAccesosMenu`/`streamAccesosMenu`; las reglas ya permiten cualquier campo salvo `esPro`). Migración: `accesos_en_inicio == false` → menú = frases, repertorio, secuencias. `limpiarLocal()` se llama en `AuthService.signOut`. Aviso de primera vez: clave `aviso_accesos_visto`, se muestra después de la guía.
    - **UI**: `_AccesosDeCuenta` (inicio; Pro → `LongPressDraggable<String>`, no Pro → long-press con SnackBar al Plan Pro); `MenuHamburguesa` es StatefulWidget con `DragTarget<String>` sobre ☰ y `_EntradaAccesosMenu` (entrada propia del popup con filas `LongPressDraggable`/`DragTarget`; un `ListView` no cabe en un popup por el `IntrinsicWidth`); `AccesosInicioScreen` (Configuración → "Pantalla de inicio": flechas, reordenar, restaurar).
    - **Probado en un Redmi (20-nov)** con `adb shell input motionevent` (DOWN, esperar 1 s, MOVE por pasos, UP): `input swipe` y `draganddrop` no sirven, porque el scroll gana al long-press. Sin comprobar: el aviso de primera vez y la sincronización entre dos dispositivos.

54. **Versión 1.3.1 (código 6, 21-nov-2026, armada, sin subir a Play)**: botones del inicio personalizables (punto 53), editor de canales del Cronograma y arreglo de sesión.
    - **Canales**: `_CanalesEditor` (al final de `main.dart`): filas número + instrumento; `normalizarCanales` (sin número se descarta, los repetidos se CONSERVAN, ordena por número), `instrumentosParaCanal` (opciones del canal o, si no, de la primera columna lista). "Agregar otro" llama a `_agregarInstrumento` de `ReunionEditorScreen`, que guarda las opciones en la columna canal del grupo (`GruposService.actualizar`). El valor guardado sigue siendo la lista `[{n, e}]` de siempre.
    - **Correo**: `sugerirCorreo` (distancia de edición ≤2 contra dominios comunes; solo sugiere). El botón de invitar por WhatsApp se probó y se sacó a pedido del dueño.
    - **Sesión**: `AuthService.esperarSesionRestaurada()` (espera `authStateChanges().first`, 8 s) se usa en la pantalla de carga y en `asegurarSesion`; `IngressMenuScreen` escucha `authStateChanges`. Causa probable del reporte de un Moto E22 (no confirmada en ese celular).
    - **Pruebas en el celular**: instalar la compilación de depuración por USB solo actualiza si ya hay una de depuración (la de Play tiene otra firma: hay que desinstalar). Para manejar la pantalla: `adb shell input tap`, `uiautomator dump` (la app expone `content-desc`) y comprobar la ventana en primer plano (`dumpsys window | grep mCurrentFocus`) antes de tocar: un toque perdido cayó una vez en WhatsApp.
55. **Versión 1.3.2 (código 7, 2-dic-2026)**: menú y botones del inicio arrastrables, Fuentes de frases, cronograma con mes/fechas solo para participantes, editor de cifrado, cambio de tono reforzado (115 pruebas), Firebase 4 (sin SafetyNet), pantalla Acerca de (soporte checkprosound@gmail.com, constante `kCorreoSoporte`), sala de ejemplo, CI también para Worker y reglas (`.github/workflows/pruebas.yml`). **Publicada el 2-dic-2026**: web en Cloudflare, GitHub (main + tag v1.3.2) y Play (prueba cerrada Alpha, código 7, enviada a revisión; notas en 5 idiomas). Ver CHANGELOG y `docs/plan-de-pruebas-1.3.2.md`.
56. **Versión 1.3.3 (código 8, 2-dic-2026, armada, sin publicar)**: estadísticas opcionales de uso (apagadas por defecto, `EstadisticasService`), sala de ejemplo, pantalla Acerca de, mensajes del sonidista como tarjeta superior, aviso de sin conexión en el panel del sonidista, ortografía de acordes según el tono (DF-06), exportar el setlist con tonalidad, reglas de Firestore con validación de pedidos (sin publicar), pruebas de desborde/accesibilidad/traducciones y CI para Worker y reglas. Ver CHANGELOG.
57. **Módulo Escenario y shows (rama `desarrollo`, sin publicar, 2-dic-2026)**: Etapas 3–9 del plan de evolución. Vive en `frontend/lib/escenario.dart` (excepción aprobada por el dueño a "toda la UI en main.dart"); `main.dart` solo agrega la pestaña y el borrado con la cuenta.
    - **Datos**: `salas/{codigo}/escenario/principal` (plano, `entradas`, `observaciones`, `version`), `.../notas/{canal}`, `salas/{codigo}/monitoreo/{uid}`, `salas/{codigo}/eventos/{id}` (con `fijado`, `bloques`, `reloj`, `observacionesPost`). El Worker los borra con la sala inactiva.
    - **Permisos**: escribe el escenario y los eventos solo la cuenta que lo creó; notas, cualquier sesión de la sala; monitoreo, cada sesión el suyo.
    - **Al cambiar lo que se guarda**: regenerar `rules-tests/contrato-app.json` (ver `frontend/test/escenario_contrato_test.dart`) y correr las pruebas de reglas. Las pruebas con almacén simulado no detectaron que las entradas no se guardaban.
    - **Publicar**: ver `docs/etapa-11-estabilizacion.md`; primero las reglas.
58. **Versión 1.3.4 (código 9) armada, sin publicar (3-dic-2026)**: guía en `docs/lanzamiento-1.3.4.md`. Cambios sobre el ítem 57: las cuentas con correo y contraseña no entran sin verificar el correo (`VerificarCorreoScreen`); al abrir en Android se ofrece la actualización de Google Play (`ActualizacionPlay`, no bloquea); la pestaña Escenario viene **desactivada** y quien entra a una sala con escenario ve un aviso (`AvisoEscenarioDeSala`). Para probar la web no usar `--profile`: `cloud_firestore_web` cancela las listas anteriores; usar `--release`. Pruebas en celular: `docs/etapa-11-estabilizacion.md`.
59. **Seguridad y salida de GitHub Pages (3-dic-2026)**: publicadas reglas (salas y repertorio piden cuenta registrada) y Worker (subir pide correo verificado); los arreglos de Android esperan la 1.3.5. Se quitó `deploy.yml` porque el dueño evalúa pasar el repo a privado: la única web vigente es la de Cloudflare. `estebancastelani.github.io` sigue autorizado en Auth, en la clave web y en `ORIGENES_PERMITIDOS`; se puede quitar después.
60. **Salas de las fechas del cronograma (3-dic-2026, sin commit; reglas publicadas, app sin publicar)**: campo `grupos/{id}.salasAutomaticas` (solo el dueño lo cambia; requiere publicar reglas). Código de sala = `codigoDeSalaDeFecha(grupoId, reunionId)` (no se guarda). Opción A elegida por el dueño: ven el botón quienes figuran en la fecha y quienes editan, pero la sala no se cierra en el servidor. Entradas: tarjeta de la fecha y "Mis próximas fechas" en Mis salas (máx. 5); el ingreso reutiliza `UnirmeSalaScreen` con `SalaDeFecha` y no registra historial. Probado en web contra emuladores; instalado en el celular del dueño (release firmado con la clave de depuración), falta que lo pruebe.
61. **Invitación por enlace al cronograma (3-dic-2026, sin commit; reglas y web publicadas, Android sin publicar)**: `grupos/{id}/invitacion/actual {codigo}` (editores), `invitaciones/{codigo} {grupoId, nombreGrupo}` (get con cuenta, sin listar), `solicitudes/{grupoId_uid}` (correo = el verificado de la cuenta; aprueba un editor). Enlace `kUrlWeb`+`unirse?i=`; Android: intent-filter `autoVerify` solo para `/unirse`, `flutter_deeplinking_enabled=false`, lo lee `MainActivity.kt` (canal `soundcheckpro/compartir`: `tomarEnlace`/`hayEnlace`). `InvitacionPendiente` (prefs) sobrevive al inicio de sesión. `assetlinks.json` lleva solo la huella de firma de Play: en un build firmado con otra clave forzar con `adb shell pm set-app-links --package com.soundcheckpro.app 1 <host>`. Probado en web contra emuladores; en el celular del dueño el enlace abre la app (forzado con adb, build firmado con la clave de depuración).
62. **Web vieja y acceso anónimo (4-dic-2026, preparado, sin publicar)**: `web-vieja/` reemplaza la app 1.0.0 de `appbandasonido.web.app` por un aviso que redirige a Cloudflare (no usar `hosting:disable`: se perdería `/__/auth/`). El proveedor Anónimo se **inhabilitó el 4-dic** en Authentication (para revertir, volver a habilitarlo); la app actual no crea sesiones anónimas y el Worker borra las inactivas a los 90 días.
63. **Preparación ante ataques (10-dic-2026; Worker publicado el 13-dic)**: guía en `docs/emergencias.md`. Worker con `SUBIDAS_PAUSADAS` y `TOPE_TOTAL_MB`; `firestore.emergencia.rules` se regenera con `rules-tests/reglas_emergencia.mjs` (una prueba lo exige al día: si cambiás `firestore.rules`, regeneralo); `scripts/respaldo.mjs` necesita una clave de solo lectura fuera del repo. El proveedor Anónimo ya está inhabilitado (4-dic).
64. **`main.dart` dividido en partes (14-dic-2026, pedido del dueño; sin commit)**: `frontend/lib/main.dart` queda con imports, lista de `part`, configuración de Firebase y `main()`; el resto está en `frontend/lib/partes/*.dart` (`part of '../main.dart'`), un archivo por área (modelos, cuentas, archivos, salas, pedidos, setlist, bibliotecas, visores, sonidista, cronograma_*...). Es la misma biblioteca: los miembros privados y el import condicional del puente web siguen igual. Fue un movimiento mecánico, sin cambios de código. Las menciones anteriores a "en `main.dart`" valen para alguna de las partes.
65. **Acceso a producción en Play (14-dic-2026)**: solicitud enviada (respuestas en `docs/play-store/borrador-acceso-produccion.md`); la 1.4.0 (código 10) sigue en la prueba cerrada. No pausar el canal ni quitar testers hasta la respuesta de Google.
66. **Cobro Pro (15-dic-2026, programado y apagado, sin commit)**: decisión del dueño: USD 2/mes por persona (anual aparte), plan de banda a definir; solo Android. `partes/cobro.dart` (`kCobroActivo`), `worker/src/compras.js` (`COBRO_ACTIVO`, tabla D1 `compras`). Pasos para encender en `docs/cobro.md`. El espacio por cuenta sin Pro es 100 MB desde el 14-dic (Worker publicado).
67. **Avisos del Cronograma (16-dic-2026, publicados en la 1.4.1; Worker publicado el 16-dic, app y web no; sin commit)**: `partes/avisos.dart`, `worker/src/avisos.js` (rutas `/avisos/*`, tablas D1 `dispositivos` y `avisos_enviados`), campo `cambio` en cada reunión. Decisiones del dueño: textos cortos sin nombres ni fechas; el aviso de cambio llega solo a quienes quedan en la fecha (a quien se quita no); el resaltado lo ven solo ellos y una sola vez. Activación y pendientes en `docs/avisos.md`.

## 6. Modelo de seguridad de las salas — trade-off consciente, no bug

`salas/{codigoSala}/pedidos` y `.../setlist` se leen/escriben con
**"conocer el código alcanza"** (`request.auth != null && salaId.size() >
0`). No hay concepto de "membresía" real de sala. Esto es intencional: la
banda no quiere que cada invitado tenga que crear una cuenta para un
ensayo. El PIN de 8 caracteres alfanuméricos (~1,1 billón de combinaciones)
+ exigir Firebase Auth (aunque sea anónimo) subieron mucho el costo de un
ataque de fuerza bruta comparado con el PIN numérico de 6 dígitos original,
pero **no es "seguro" en el sentido estricto** — sigue siendo "el código es
la llave". Si en algún momento hace falta cerrar esto del todo, las
opciones evaluadas fueron (de más simple a más robusta): PIN más largo aún
→ exigir vínculo real de membresía por sala → Firebase App Check
(reCAPTCHA web + Play Integrity Android) para bloquear tráfico que no venga
de la app real.

## 7. Estado de Firebase / infraestructura

- **Plan:** Spark (gratis) al momento de escribir esto. El dueño del
  proyecto estaba en proceso de activar **Blaze** (pago por uso) — revisar
  si ya se completó antes de asumir que Storage funciona.
- **Firebase Storage no está aprovisionado todavía** (requiere Blaze desde
  feb-2026). Hasta que se active, la subida de PDFs en `MiRepertorioScreen`
  va a fallar en producción aunque el código esté listo.
- **`storage.rules`** está escrito y versionado en el repo, pero **nunca
  se publicó** en la consola porque Storage no existe todavía. Publicarlo
  apenas se active Blaze (Firebase Console → Storage → Reglas, pegar el
  contenido del archivo).
- **`firestore.rules`** sí está publicado y vigente — el archivo en el repo
  refleja exactamente lo que está en producción (última publicación:
  21-oct-2026, con las reglas de `secuencias`/`mis_secuencias`). Si lo
  cambiás, hay que volver a publicarlo o las colecciones nuevas dan
  `permission-denied`.
  **Cómo publicarlo:** el Firebase CLI de la PC del dueño está logueado
  con su cuenta y tiene acceso a `appbandasonido`. El repo tiene el
  `firebase.json` de hosting en `frontend/`; en la **raíz** del repo hay un `firebase.json` y un
  `.firebaserc` mínimos solo para las reglas (`frontend/firebase.json` no puede
  apuntar fuera de su carpeta). Se publica desde la raíz:
  `firebase deploy --only firestore:rules`. Es
  producción: pedir OK al dueño antes de cada publicación. El compilador
  avisa "sub-expressions are not comparable" en los `salaId != null` —
  es preexistente e inofensivo (siempre da true, el `size() > 0` es el
  que filtra). La alternativa sin CLI es Firebase Console → Firestore →
  Reglas, pegando el archivo.
- Proveedores de Firebase Auth habilitados: Email/contraseña, Google,
  Anónimo (con limpieza automática de cuentas anónimas >30 días activada).
- Dominio autorizado para Auth: `estebancastelani.github.io` (además de los
  default de Firebase).
- La **Web API Key** de Firebase (`main.dart`, sección "Configuración de
  Firebase") está hardcodeada — esto es normal y esperado para apps
  Firebase, no es un secreto (la seguridad real la dan las reglas de
  Firestore/Storage, no ocultar esta key). Pendiente: restringirla por
  dominio (`https://estebancastelani.github.io/*`) en Google Cloud Console
  → Credenciales, para que nadie más pueda consumir la cuota del proyecto
  con ella. No se hizo porque requiere acceso a Google Cloud Console que no
  siempre está disponible en sesión.

### 7.3 Infraestructura vigente (14-nov-2026; reemplaza lo viejo de arriba)

- **Firebase (plan Spark)**: Auth (Email, Google, Anónimo), Firestore (reglas publicadas: salas, usuarios, `pro_gratis`, `admins`), Crashlytics. Cuotas diarias de Spark; sin TTL (necesita Blaze). **Ya no hay Firebase Storage ni Supabase**: los archivos van a Cloudflare.
- **Cloudflare**: Worker de archivos (`worker/`, R2 `sound-check-pro-archivos`, D1 con los enlaces y la cuota por cuenta, cron de limpieza, secreto `GOOGLE_SERVICE_ACCOUNT`) y la web (`web-hosting/`). Cuenta del dueño; cada despliegue con `npx wrangler deploy` (esta PC está logueada).
- **Dominios autorizados en Firebase Auth**: `localhost`, `appbandasonido.firebaseapp.com`, `appbandasonido.web.app`, `estebancastelani.github.io`, `sound-check-pro-web.sound-check-pro-archivos.workers.dev`.
- **GitHub**: repo `EstebanCastelani/bandasonido`; ramas `main` (publicada) y `desarrollo`; CI `.github/workflows/pruebas.yml` (app, Worker y reglas; no publica). **GitHub Pages se dejó de usar el 3-dic-2026** (§5 ítem 59). No hay dominio propio (el dueño no quiere pagarlo por ahora).
- **Google Play**: sin cuenta todavía; ver §5 ítem 51.

### 7.1 Migración temporal de Storage a Supabase (mientras no hay Blaze)

Mientras Firebase Storage no está aprovisionado (bullet de arriba),
`RepertorioService` (sección "SERVICIO DE REPERTORIO PERSONAL" en
`main.dart`) sube los PDFs a **Supabase Storage** en vez de Firebase
Storage. Es un parche deliberadamente acotado: **Firestore y Auth siguen
100% en Firebase**, Supabase solo se usa para guardar archivos.

- **Config del cliente**: sección nueva `// --- CONFIGURACIÓN DE SUPABASE
  ---` en `main.dart`, justo después de la config de Firebase. Constantes
  `kSupabaseUrl`, `kSupabaseAnonKey` (hardcodeada, mismo criterio que la Web
  API Key de Firebase: no es secreta, la seguridad la dan las políticas del
  bucket) y `kSupabaseRepertorioBucket = 'repertorio-pdfs'`. Se inicializa
  en `main()` con `_inicializarSupabase()`, en un `try/catch` separado del
  de Firebase para que un fallo acá no tumbe el resto de la app.
- **Sin sesión de Supabase Auth propia**: se le pasa a `Supabase.initialize`
  un `accessToken: () => FirebaseAuth.instance.currentUser?.getIdToken()`,
  o sea que cada request a Supabase viaja con el ID token de Firebase. Para
  que las políticas RLS puedan usar ese token (identificar al dueño real
  del archivo) hace falta que el proyecto de Supabase tenga **Firebase
  configurado como Third-Party Auth provider** — es un paso de dashboard,
  no de código (Authentication → Sign In / Providers → Third-Party Auth →
  Firebase, Project ID `appbandasonido`).
- **Modelo de acceso que replica `storage.rules`**: bucket **público** para
  lectura (igual que `allow read: if true` — necesario para que un
  invitado sin cuenta pueda ver un PDF que otro músico compartió en el
  setlist de sala) + políticas RLS que restringen `insert`/`delete` a
  `usuarios/{uid}/...` solo si el `uid` del path coincide con
  `auth.jwt()->>'sub'` y el sign-in provider no es `anonymous`.
- **Gotcha real que costó una sesión entera de debug — las políticas NO
  llevan `to authenticated`.** Firebase como Third-Party Auth provider
  verifica la firma del JWT, pero **no** le asigna solo el rol `authenticated`
  de Postgres al request (el propio dashboard de Supabase lo avisa en letra
  chica: *"you'll need to add custom code to set the authenticated role to
  all your present and future users"*). Una política con `to authenticated`
  contra un JWT de Firebase **siempre** rechaza con `403 — new row violates
  row-level security policy`, aunque el token sea válido y los claims
  matcheen perfecto (se verificó con curl, con el JWT real decodificado, y
  con una política de test sin condiciones — las tres pruebas fallaron
  igual mientras existió el `to authenticated`). La solución que quedó
  andando: sacar `to authenticated` de la política (queda aplicable a
  cualquier rol) y dejar que la seguridad la dé pura y exclusivamente el
  `with check`/`using` sobre `auth.jwt()` — si no hay JWT válido,
  `auth.jwt()->>'sub'` da `NULL` y la condición de path nunca matchea, así
  que sigue siendo seguro sin depender del mapeo de rol de Postgres.
- **Campo `storageProvider`** en `usuarios/{uid}/mi_repertorio/{id}`:
  `'supabase'` para lo subido por este parche, `'firebase'` (o el campo
  ausente, en docs viejos) para lo que ya estaba en Firebase Storage.
  `eliminarCancion` lee este campo antes de borrar el archivo, para pegarle
  al backend correcto. Permite convivir con archivos de ambos providers sin
  migrar nada.
- **Estado del lado de Supabase, a la fecha de este commit: configurado y
  probado end-to-end, subida de PDF funcionando.** Bucket `repertorio-pdfs`
  creado (público; hoy sin límite de tamaño propio y con PDF + tipos de
  audio permitidos, ver bullet de Secuencias más abajo), Firebase agregado
  como Third-Party Auth provider, y las políticas RLS de `insert`/`delete`
  sobre `storage.objects` corridas — **sin `to authenticated`** (ver el
  gotcha de arriba). El SQL real que quedó aplicado:

  ```sql
  create policy "Subida solo del dueño con cuenta real"
  on storage.objects for insert
  with check (
    bucket_id = 'repertorio-pdfs'
    and (storage.foldername(name))[1] = 'usuarios'
    and (storage.foldername(name))[2] = (auth.jwt()->>'sub')
    and coalesce(auth.jwt() -> 'firebase' ->> 'sign_in_provider', 'anonymous') <> 'anonymous'
  );

  create policy "Borrado solo del dueño"
  on storage.objects for delete
  using (
    bucket_id = 'repertorio-pdfs'
    and (storage.foldername(name))[1] = 'usuarios'
    and (storage.foldername(name))[2] = (auth.jwt()->>'sub')
  );

  -- Agregada el 21-oct-2026: sin SELECT, remove() no borra nada y no da
  -- error (ver bullet "Borrar no borraba el archivo" más abajo).
  create policy "Lectura API solo del dueño"
  on storage.objects for select
  using (
    bucket_id = 'repertorio-pdfs'
    and (storage.foldername(name))[1] = 'usuarios'
    and (storage.foldername(name))[2] = (auth.jwt()->>'sub')
  );
  ```
- **Secuencias (audios) en el mismo bucket**: `SecuenciasService` sube a
  `repertorio-pdfs` bajo `usuarios/{uid}/secuencias/` (las políticas RLS
  por carpeta de usuario ya lo cubren, no hacen falta políticas nuevas).
  Para eso el bucket acepta, en "Allowed MIME types": `application/pdf,
  audio/mpeg, audio/wav, audio/mp4, audio/aac, audio/ogg` (configurado el
  21-oct-2026 desde el dashboard: Storage → `repertorio-pdfs` → Edit
  bucket → Bucket settings). Si se agrega un formato nuevo en
  `SecuenciasService.extensionesPermitidas`, sumar también su MIME acá o
  la subida falla. El bucket no tiene límite de tamaño propio ("Restrict
  file size" apagado), así que rige el límite global del proyecto de
  Supabase: **50 MB por archivo, fijo en el plan gratis** (el dashboard no
  deja cambiarlo; solo Pro lo hace configurable). Un WAV estéreo de 44,1
  kHz supera ese tamaño a partir de ~5 minutos — pasó con el primer tema
  real que se intentó subir (61 MB), y Supabase lo rechazaba con un error
  poco claro. Por eso, **en web**, `MisSecuenciasScreen` convierte
  automáticamente a MP3 en el navegador los archivos que pasan
  `SecuenciasService.tamanoMaximoBytes` (solo esos; lo que entra se sube tal
  cual, decisión del dueño), apuntando a `tamanoObjetivoMp3Bytes` (48 MB):
  usa 320 kbps y baja el bitrate solo si el tema es tan largo que no entra.
  Al terminar muestra qué se convirtió (tamaño antes/después y kbps).
  **Fuera de la web** (Android) no hay conversor: se avisa que el archivo
  es demasiado grande y se sugiere convertirlo o usar la web.
  Piezas: `web/conversor_mp3.js` (`window.convertirAMp3`: decodifica con
  `OfflineAudioContext.decodeAudioData` a 44,1 kHz y elige el bitrate),
  `web/conversor_mp3_worker.js` (codifica en un Web Worker para no congelar
  la UI), `web/lame.min.js` (lamejs 1.2.1 de npm, sin modificar, checksum
  verificado contra el registro; licencia LGPL-3.0 →
  `web/lame.LICENSE.txt`, se mantiene como archivo separado y reemplazable
  para cumplirla) y `lib/puente_web.dart` (ver §2). Probado con el
  WAV real de 58 MB / 5:45: ~40 s en desktop, quedó en 13,2 MB a 320 kbps
  y se reproduce bien. En celulares va a tardar más y usa bastante memoria
  (el audio decodificado de un tema de 6 min ronda los 120 MB). Si se pasa
  a Supabase Pro o a Firebase Storage (Blaze), subir `tamanoMaximoBytes`.
- **Borrar no borraba el archivo en Supabase (resuelto el 21-oct-2026).**
  El bucket tenía solo políticas de INSERT y DELETE; la API de Storage
  necesita también **SELECT** sobre `storage.objects` para poder borrar, y
  sin ella `remove()` no borra nada **y no devuelve error**
  (`eliminarSecuencia`/`eliminarCancion` además lo tragan con un
  `try/catch`). Al eliminar una secuencia o un PDF se borraba el documento
  de Firestore pero el archivo quedaba en el bucket. Se agregó la política
  "Lectura API solo del dueño" (SQL arriba): misma condición de carpeta que
  la de borrado y sin `to authenticated`; el bucket ya era público para leer
  por URL, así que no expone nada nuevo. Verificado: subir y borrar una
  secuencia de prueba → el archivo pasó de responder 200 a 400.
  **Pendiente:** los archivos que quedaron huérfanos por lo borrado antes
  del fix (PDFs y secuencias) siguen en el bucket ocupando espacio. Uno
  conocido: `usuarios/V9830EiBhRMtEjaclGP77pwXmv93/secuencias/1792621013477_bautizados_en_fuego_VOL.mp3`
  (duplicado de una prueba). Para encontrar el resto: comparar los archivos
  de cada carpeta `usuarios/{uid}/` con los `storagePath` de
  `mi_repertorio`/`mis_secuencias`. Borrar archivos es irreversible: que lo
  confirme el dueño.
- **Para revertir cuando se active Blaze**: el plan fue diseñado para que
  la vuelta atrás sea acotada a `RepertorioService` — cambiar
  `subirCancion` para que vuelva a usar `FirebaseStorage.instance` (como
  antes de este parche) y ajustar el branch de `eliminarCancion`. No hace
  falta migrar los documentos de Firestore ya subidos a Supabase: quedan
  con `storageProvider: 'supabase'` y siguen funcionando (el bucket de
  Supabase no se apaga solo), o se migran aparte si en algún momento se
  quiere consolidar todo en un solo backend.

### 7.2 GitHub Pages: dos deploys compitiendo por el mismo sitio (histórico: Pages se dejó el 3-dic-2026)

Encontrado en producción: cada push a `main` dispara **dos workflows en
paralelo** — el custom `.github/workflows/deploy.yml` ("Deploy to GitHub
Pages", el que compila Flutter) y uno automático de GitHub llamado
**"pages build and deployment"** (Jekyll, arma el sitio a partir del
contenido crudo del repo). Ambos terminan casi al mismo segundo y publican
al mismo sitio — el que termina último gana. Cuando gana el de Jekyll, la
URL pública muestra el `README.md` renderizado en vez de la app.

Causa: el repo tiene la fuente de GitHub Pages configurada como **"Deploy
from a branch"** en vez de **"GitHub Actions"**. Mientras esté así, GitHub
sigue corriendo su propio build automático sin que el workflow custom
pueda evitarlo.

**Fix (pendiente, acción manual en GitHub, no es código):**
`github.com/EstebanCastelani/bandasonido/settings/pages` → "Build and
deployment" → "Source" → cambiar de "Deploy from a branch" a **"GitHub
Actions"**. Si al entrar a la URL pública aparece el README en vez de la
app, esto es lo primero para revisar.

## 8. Deudas técnicas y pendientes explícitos

**Bloqueantes para "app paga" real:**
- *(Actualización 14-nov-2026: `kFuncionesProGratisPorAhora` ya es `false` y Pro se aplica de verdad; ver §5 ítem 51. Lo que sigue de este punto describe el estado viejo.)*
- No hay ningún sistema de cobro (Stripe, Play Billing, etc.). `esPro` se
  activa a mano desde la consola de Firebase, o con la lista "Pro gratis" por mail. Antes,
  `kFuncionesProGratisPorAhora = true` en `main.dart` mantenía la función de
  subir PDFs abierta a cualquier cuenta registrada. Para reactivar el gate:
  poner esa constante en `false` y descomentar la condición `esPro == true`
  que ya está dejada comentada en `firestore.rules` y `storage.rules`.

**Bloqueantes para publicar en Play Store:**
- ~~No existe carpeta `android/`~~ Ya existe (`flutter create
  --platforms=android --org com.soundcheckpro .`, corrido para generar un
  APK de instalación directa a pedido del dueño del proyecto). Package id:
  `com.soundcheckpro.appsonido_frontend` (desde el 11-nov-2026 es `com.soundcheckpro.app`; la app
  instalada con el id viejo es otra app distinta para Android). Firmado con el keystore de debug
  por default (no hay keystore de release todavía) — sirve para instalar y
  probar en un celular real, **no** para subir a Play Store así como está.
  - Requirió instalar el Android SDK localmente (no estaba instalado):
    `C:\Android\sdk`, vía `flutter config --android-sdk` +
    `flutter doctor --android-licenses`. Paquetes: platform-tools,
    platforms;android-35, platforms;android-36, build-tools;28.0.3
    (y build-tools;35.0.0 + NDK + CMake que Gradle pidió solo durante el
    primer build).
  - El JDK de esta máquina es Temurin 25, que no es compatible con el
    Gradle 8.14 que trae `flutter create` por default — hubo que subir
    `frontend/android/gradle/wrapper/gradle-wrapper.properties` a
    `gradle-9.1.0-all.zip` para que compile. Si en otra máquina el build
    falla por versión de Gradle/JDK, revisar esto primero.
- **"Continuar con Google" ya está conectado para Android nativo.** Se
  registró una app Android en el proyecto de Firebase (`appbandasonido`)
  con package id `com.soundcheckpro.appsonido_frontend` (hay que sumar `com.soundcheckpro.app`,
  ver `PLAY_STORE.md` §2) y el SHA-1 del
  keystore de **debug** (`D9:9B:66:1A:02:8F:2B:A7:3F:FA:E1:0A:75:69:66:2A:
  18:F1:72:67`) — ver huella completa corriendo `keytool -list -v
  -keystore %USERPROFILE%\.android\debug.keystore -alias androiddebugkey
  -storepass android -keypass android` (en esta máquina hace falta agregar
  `-J-Duser.language=en -J-Duser.country=US` porque el `keytool` de
  Temurin 25 tiene un bug de formato con la locale es-AR). El
  `google-services.json` resultante vive en
  `frontend/android/app/google-services.json` — **no está en git**
  (gitignoreado a propósito, como los demás archivos de firma/credenciales
  — ver el bloque correspondiente en `frontend/.gitignore`), así que en
  otra máquina hay que volver a descargarlo desde Firebase Console o
  pedírselo al dueño del proyecto. El plugin `com.google.gms.google-
  services` ya está declarado en `android/settings.gradle.kts` y aplicado
  en `android/app/build.gradle.kts`; sin el `.json` el build de Android
  falla. El código Dart (`AuthService.signInWithGoogle` en main.dart) no
  necesitó cambios — ya usaba `GoogleSignIn()` nativo fuera de `kIsWeb`.
  **Importante:** este SHA-1 es el del keystore de *debug*, que Gradle
  regenera distinto por máquina si no existe `%USERPROFILE%\.android\
  debug.keystore` — si Google Sign-In empieza a fallar con
  `DEVELOPER_ERROR` después de compilar en otra PC, agregar el SHA-1 de
  esa máquina también en Firebase Console (Configuración del proyecto →
  la app Android → Agregar huella digital). Cuando se genere un keystore
  de release (ver punto siguiente), va a hacer falta agregar *ese* SHA-1
  también, o Google Sign-In va a fallar en los builds firmados para Play
  Store aunque funcione en este APK de debug.
- No hay keystore de firma generado ni `key.properties`. El `.gitignore` ya
  tiene las reglas para que esos archivos nunca se suban una vez que
  existan, pero hay que crearlos.
- Comando de build de producción (ya con `android/` existente):
  `flutter build appbundle --release --obfuscate --split-debug-info=build/symbols`
  (guardar `build/symbols` fuera del repo público — hace falta para leer
  crashes reales). El comando usado para el APK de prueba fue
  `flutter build apk --release` (sin `--obfuscate`, sin `.aab`) — no
  confundir uno con otro.

**Deuda de seguridad conocida (ver §6 para el detalle):**
- El modelo de acceso a salas por PIN sigue siendo fuerza-bruteable en
  teoría, solo que ahora mucho más caro.
- Falta restringir la Web API Key por dominio en Google Cloud Console.
- Firebase App Check tiene el scaffolding listo pero **desactivado**
  (`kAppCheckSiteKeyWeb = null` en `main.dart`) — falta generar el site key
  de reCAPTCHA v3 y pegarlo ahí. Play Integrity (Android) todavía no está
  configurado — ya existe `android/` (ver §8, bloqueantes de Play Store),
  pero App Check para Android no se armó, solo el de Web.

**Deuda de infraestructura de deploy (ver §7.2):**
- GitHub Pages está configurado como "Deploy from a branch" en vez de
  "GitHub Actions", lo que hace que compita con el workflow custom de
  Flutter y a veces gane, publicando el README en vez de la app. Pendiente
  que el dueño del proyecto cambie ese setting en GitHub.

**Deuda de infraestructura temporal (ver §7.1):**
- El repertorio personal sube PDFs a Supabase Storage en vez de Firebase
  Storage, mientras no se active Blaze. Ya probado end-to-end (subida real
  funcionando) — es deuda a mediano plazo, no un bloqueante activo.
- Cuando se active Blaze, hay que decidir si se revierte `RepertorioService`
  a Firebase Storage (dejando los archivos ya subidos a Supabase donde
  están) o si se migran esos archivos también — no está resuelto todavía,
  es una decisión pendiente.

**Deuda de código:**
- `main.dart` es un archivo único de ~8.200 líneas y creciendo. Es una decisión
  consciente del dueño del proyecto (ver §2), no lo dividas sin que te lo
  pidan explícitamente.
- Sin tests automatizados. `frontend/test/widget_test.dart` es el
  boilerplate default de Flutter (busca una clase `MyApp` que no existe) y
  falla — nadie lo arregló porque no hay suite de tests real todavía.
- `debugPrint` se usa en varios lugares para loguear excepciones; corre
  también en release (Flutter no lo tree-shakea solo). No filtra datos
  sensibles hoy, pero si agregás un log nuevo, no loguees objetos de
  usuario completos ni credenciales — envolver en `if (kDebugMode)` si el
  log es puramente de desarrollo.
- Dependencias con versiones fijadas por `^` bastante atrás de las últimas
  disponibles (confirmado con `flutter pub outdated` en su momento) —
  nadie las actualizó todavía, riesgo normal de mantenimiento.

**Sobre cambios sin commitear:** a esta altura del proyecto se acumularon
varias sesiones de trabajo (hardening de seguridad, features de
comunicación en vivo/setlist/multi-sala, App Check, esta migración a
Supabase) sin que se pidiera commitear nada — no es un descuido, es la
instrucción explícita del dueño del proyecto: **nunca commitear sin que lo
pida.** No confíes en una lista fija acá (queda vieja enseguida); corré
`git status`/`git diff` para ver el estado real antes de asumir qué está
commiteado y qué no.

## 9. Decisiones de diseño no obvias (para no deshacerlas por error)

- **Wakelock a nivel de sala, no de pantalla de PDF.** Si lo activás/
  desactivás en `PdfViewerScreen`/`CifradoViewerScreen` además de en
  `RequestScreen`/`SonidistaPage`, un `dispose()` de la pantalla hija va a
  apagar la pantalla siempre encendida aunque la pantalla de sala (que la
  sigue queriendo prendida) siga montada debajo — `wakelock_plus` no lleva
  conteo de referencias.
- **Transposición de acordes trabaja sobre texto, nunca sobre el PDF.** No
  existe (ni se planeó) reconocimiento de partituras escaneadas. Si el PDF
  subido es una foto, el campo de cifrado queda vacío y no hay
  transposición salvo que el usuario tipee el cifrado a mano.
- **El color de acento de toda la app sale de `context.acento`**
  (`Theme.of(context).colorScheme.primary`), nunca de `Colors.deepPurple`
  directo. Si agregás un widget nuevo con color de marca, usá
  `context.acento` para que respete la paleta elegida por el usuario.
- **Los colores semánticos (verde = tocado, rojo = eliminar) son fijos**,
  no cambian con la paleta — son estado, no identidad visual.
- La web **no se publica sola**: se compila y se sube a Cloudflare a mano
  (`OPERACION.md` §1).
- **`web/index.html` necesita el script de `pdf.js` sí o sí.**
  `syncfusion_flutter_pdfviewer` no renderiza nada en Web sin
  `<script src="//cdnjs.cloudflare.com/ajax/libs/pdf.js/2.11.338/pdf.min.js">`
  + configurar `pdfjsLib.GlobalWorkerOptions.workerSrc` (ver el `<body>` de
  `web/index.html`). Sin esto, `SfPdfViewer.network` y `.memory` fallan
  siempre con el mismo error genérico, sin importar si el PDF es válido —
  costó una sesión entera de debug descubrir que no era un problema de
  Supabase/CORS sino este script faltante. No lo borres.
- **`PdfTextExtractor.extractText()` necesita `layoutText: true`.** Sin ese
  parámetro (default `false`), el texto extraído queda con cada fragmento
  en su propia línea en vez de reconstruir los renglones visuales reales
  del PDF — se nota mucho en el cifrado (una palabra por línea). Ver
  `RepertorioService.extraerTextoPdf`.
- **El cifrado se reconstruye con la posición real de cada acorde, no con
  `extractText`.** `extractText(layoutText: true)` arregla los renglones pero
  pierde la posición horizontal: todos los acordes quedaban pegados a la
  izquierda en vez de sobre la sílaba correspondiente. `CifradoPdfExtractor`
  (main.dart) usa `extractTextLines` — que da la coordenada X de cada letra —
  y ubica cada acorde en la columna de la letra que tiene debajo en el PDF
  (las letras del PDF son de ancho variable, así que se mide contra cada
  carácter, no se copian los espacios). Detalles que costó descubrir: el
  extractor a veces parte un renglón en pedazos con la misma altura (ej. la
  última letra suelta) y hay que juntarlos; una línea cuenta como "de
  acordes" si ≥60% de sus palabras son acordes (`ChordTransposer.
  esLineaDeAcordes`) y se empareja con la línea de letra que sigue si está a
  ≤1,5 renglones. `extractText` queda solo como respaldo si falla.
  **Versionado del cifrado guardado (`cifradoVersion`, ver
  `kVersionCifrado`):** `mi_repertorio` y `setlist` guardan una *copia* del
  texto, así que lo subido con el extractor viejo seguía mostrándose mal
  (acordes pegados a la izquierda). Los documentos sin el campo o con una
  versión menor se consideran viejos: `CifradoViewerScreen` (si recibe
  `pdfUrl`) baja el PDF con `package:http`, lo vuelve a extraer, lo muestra
  y lo guarda vía `alRegenerar` (`SetlistService.actualizarCifrado` /
  `RepertorioService.guardarCifradoRegenerado`), así que la corrección es
  automática la primera vez que se abre cada tema, sin intervención del
  usuario. Subir un PDF, editar a mano el cifrado y el botón "Regenerar
  cifrados desde los PDF" de Mi repertorio (`RepertorioService.
  regenerarCifrados`, pisa también lo editado a mano) dejan el documento en
  la versión actual. `agregarAlSetlist` copia la versión de la canción de
  origen para que lo editado a mano no se pise al abrirlo en la sala. Un PDF
  sin texto seleccionable nunca pisa el cifrado guardado. Si cambia el
  formato del extractor otra vez, subir `kVersionCifrado`.
- **Los cifrados se muestran con una fuente monoespaciada propia
  (`RobotoMono`, `assets/fonts/`), no con `fontFamily: 'monospace'`.** En web
  (CanvasKit) la fuente genérica del sistema no está disponible y cae en una
  proporcional, lo que desalinea los acordes. El visor además achica la letra
  (mín. 9 pt) para que el renglón más largo entre sin partirse, y permite
  desplazar hacia el costado si aun así no entra. La transposición reescribe
  cada acorde en su misma columna (`ChordTransposer._transponerLinea`) para
  que C → C# no corra lo que sigue.
- **Los gestos de swipe (PdfViewerScreen/CifradoViewerScreen) usan
  `Listener`, no `GestureDetector`.** Es deliberado: `GestureDetector`
  compite por el gesto con el pan/zoom interno de `SfPdfViewer` y con el
  scroll de las listas de la app, y en la práctica no recibe los eventos.
  `Listener` opera por debajo de esa capa de arbitraje y sí funciona. Si
  agregás gestos nuevos sobre contenido con scroll/zoom propio, replicá
  este patrón en vez de `GestureDetector`.
  **Trampa de ese enfoque (ya corregida): un pellizco para hacer zoom
  cambiaba de canción.** Con eventos crudos hay que contar los dedos: si se
  guarda solo "dónde bajó el último dedo", al levantar un dedo del pellizco
  el movimiento se mide contra el punto donde había apoyado el *otro* y
  parece un swipe horizontal. `DetectorSwipe` (main.dart) lleva la cuenta de
  punteros activos y descarta el gesto entero si en algún momento hubo más
  de uno; además `PdfViewerScreen` ignora el swipe mientras el PDF tiene zoom
  (`onZoomLevelChanged`), para poder arrastrar la página ampliada sin cambiar
  de tema. Usá `DetectorSwipe` para cualquier swipe nuevo en vez de guardar un
  `Offset?` suelto.
  **Segunda trampa (corregida oct-2026): hacer scroll sacaba del visor.**
  `Listener` ve el arrastre aunque sea un scroll, así que bajar por la letra
  del cifrado (o por un PDF de varias páginas) arrastrando hacia arriba se
  tomaba como "swipe arriba → volver a Pedidos". Regla actual en ambos
  visores: se guarda la posición del scroll al apoyar el dedo
  (`_scrollAlBajar`: los `ScrollController` del cifrado, o
  `PdfViewerController.scrollOffset` del PDF) y, si al levantarlo cambió más
  de 2 px, el gesto fue un scroll y se ignora. Así el swipe solo vale cuando
  no había más para desplazar en esa dirección (al final de la letra, o si
  entra entera). Además el contenido del cifrado ocupa toda la pantalla
  (`SizedBox.expand`): con letra corta el scroll medía solo lo que el texto
  y el swipe no funcionaba sobre el espacio vacío. Verificado con una
  prueba de widget (arrastres reales: en el medio desplaza sin salir, al
  final vuelve a Pedidos, con letra corta vuelve a Pedidos); la prueba se
  borró después (no hay suite de tests). En el PDF solo se verificó que abre
  bien con el controlador nuevo, no el gesto en sí.

## 10. Cómo levantar el proyecto

```bash
cd frontend
flutter pub get
flutter run -d chrome
```

No hace falta nada de backend ni variables de entorno — todo apunta a
Firebase directo con la config hardcodeada en `main.dart`.

**Para una IA con navegador integrado (Claude Code, etc.):**
`.claude/launch.json` tiene la config `appsonido-frontend`, que levanta
`flutter run -d web-server --web-port 5000`. **El dueño quiere que se use
el puerto 5000**, no otro. Detalles que costaron tiempo:
- El web-server no recarga solo al editar `main.dart`: hay que detener y
  volver a levantar el servidor, y recargar la página.
- Al detener el preview a veces queda vivo el proceso `dartvm` ocupando el
  5000 (el siguiente arranque cae en otro puerto o falla con "Solo se
  permite un uso de cada dirección de socket"). Revisar quién escucha en
  el 5000 (`Get-NetTCPConnection -LocalPort 5000`) y cerrar ese `dartvm`.
- La primera carga tarda ~30 s (compilación de debug); si la página se
  abre antes, queda en blanco: esperar y recargar.
- Probar en tamaño celular (375×812): ahí aparecen los problemas reales
  de espacio (ej. las pestañas del sonidista). Después de cambiar el
  tamaño de la ventana, Flutter a veces dibuja mal hasta recargar.
- Cuidado al cambiar de pestaña: un clic durante la animación cae en la
  pestaña anterior (así se mandaron pedidos de prueba sin querer).

**Probar sin cuenta registrada:** "Continuar sin cuenta" alcanza para
crear/unirse a una sala y ver Pedidos/Setlist/Secuencias. Todo lo que
depende de cuenta real (Mi repertorio, Mis secuencias, Mis frases, Mis
salas) necesita que el dueño inicie sesión — una IA no debe tipear
contraseñas. Para cargar datos de prueba en una sala sin cuenta se puede
usar la REST API como invitado anónimo (es lo mismo que hace la app):
`POST identitytoolkit.googleapis.com/v1/accounts:signUp?key=<apiKey>` con
`{"returnSecureToken": true}` → `idToken`, y con ese token escribir en
`firestore.googleapis.com/v1/projects/appbandasonido/databases/(default)/documents/salas/<PIN>/...`.
Como audio de prueba sirve el asset de la app
(`http://localhost:5000/assets/assets/sounds/pedido_nuevo.wav`). **Borrar
los datos de prueba al terminar** — la base es la de producción.
