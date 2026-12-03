# Sound Check Pro (AppSonido): auditoría técnica y contexto general para otra IA

> **Para qué sirve este archivo.** Es un resumen autocontenido del proyecto: qué es, cómo está construido, en qué estado está y qué riesgos tiene. Está pensado para que una IA (o una persona nueva) pueda trabajar sin haber visto la conversación que lo originó.
> **Fecha de la auditoría:** 2-dic-2026. **Rama auditada:** `desarrollo` (último commit: `54757d4`, que incluye el correo de soporte `checkprosound@gmail.com` y la primera versión de este documento). **Actualizado el 2-dic-2026** (estado de Git, hoja de ruta de producto e idiomas). **Versión del código:** 1.3.3 (código 8).
> **Alcance y límites.** Se revisó el repositorio, se corrieron las pruebas y se compilaron la web y el paquete de Android. **No** se auditó el contenido de las consolas de Firebase, Cloudflare ni Google Play (solo lo que el repo y la documentación dicen de ellas), ni se hizo una prueba de intrusión. Los hallazgos son del código y de la configuración versionada. Lo que no se pudo verificar está marcado como *no verificado*.
> **Qué NO hay acá:** claves, contraseñas ni datos personales. Las claves públicas de Firebase están en el código a propósito (se protegen con reglas). La clave de firma de Android vive fuera del repositorio.
> **Documento hermano:** `CONTEXTO_PARA_IA.md` (≈1.600 líneas, historia detallada, decisiones y deudas). Este archivo es la versión corta y auditada; ante una duda de detalle, ir a ese.

---

## 1. Resumen ejecutivo

**Sound Check Pro** es una app para bandas en vivo. Un músico o cantante le pide cosas al sonidista ("más retorno", "menos guitarra") desde su celular, y el sonidista las ve en tiempo real en el suyo. Alrededor de eso hay un setlist compartido del show, una biblioteca de cifrados/PDF con transposición de acordes, secuencias (pistas de audio) y un cronograma de grupos.

| Dato | Valor |
|---|---|
| Plataformas | Android (Google Play, prueba cerrada) y Web (Cloudflare) |
| Tecnología | Flutter/Dart (una sola app), Firebase (Auth + Firestore), Cloudflare Worker + R2 + D1 |
| Tamaño | `main.dart` 22.119 líneas, 183 clases; Worker ≈1.000 líneas; ≈4.450 líneas de pruebas de Flutter |
| Idiomas | es (plantilla), en, pt, fr, it (726 textos) |
| Pruebas | 590 de la app, 70 del Worker, 72 de reglas: todas pasan |
| Estado | 1.3.2 publicada en Play (prueba cerrada, en revisión) y en la web; 1.3.3 armada, sin publicar |
| Equipo | Una persona dueña (Esteban Castelani) trabajando con asistentes de IA |
| Repo | `github.com/EstebanCastelani/bandasonido`, **público** |

**Veredicto general.** El producto funciona y está bien cubierto para su tamaño: lógica pura, pantallas, reglas de seguridad y servidor tienen pruebas, hay CI y la documentación es abundante. Los riesgos principales no son de calidad de código sino de **modelo de seguridad** (el código de sala es la única llave y App Check está apagado) y de **mantenibilidad** (todo el cliente en un solo archivo de 22.000 líneas). Detalle en la sección 13.

---

## 2. Qué es y para quién

### 2.1 Usuarios y roles (de uso, no de permisos)

- **Sonidista:** crea la sala, ve los pedidos en tiempo real, los marca como atendidos, responde en privado, escribe mensajes a toda la sala o a una persona, maneja el setlist y las secuencias.
- **Músico / cantante:** se une con un código de 8 caracteres, manda pedidos rápidos o escritos, ve el setlist, abre cifrados y PDFs, sube o baja el tono de las canciones.
- **Líder de grupo:** arma un cronograma mensual (quién toca cada fecha, canales, notas privadas) para su banda o iglesia.
- **Administrador:** puede dar la versión Pro gratis a ciertos correos (documento `admins/{uid}` creado a mano en Firebase).

El rol de sonidista se detecta por palabras clave en el rol escrito (decisión D-04 de `REQUISITOS.md`).

### 2.2 Funciones principales

1. **Salas y pedidos:** código de 8 caracteres (alfabeto sin 0/1/I/L/O), QR y enlace `?sala=CÓDIGO`. Pedidos rápidos (frases personalizables), personalizados y urgentes; estado visto/atendido; respuesta del sonidista.
2. **Setlist:** temas con estado `pendiente` / `pausado` ("En espera") / `tocado`, tema "Próximo", agregado múltiple, aviso de repetidos, exportar como texto con tonalidad.
3. **Cifrados y PDF:** visor con transposición de acordes (±12), editor de cifrado, colores invertidos, texto extraído del PDF, "Mi repertorio" (biblioteca personal).
4. **Secuencias:** pistas de audio con tono, tempo y volumen sincronizados en la sala.
5. **Cronograma de grupos:** grupos, integrantes con correo, fechas con filas y columnas configurables, restricción "solo los que participan" (por fecha o por mes), edición por líder y editores.
6. **Personalización:** paletas (7) y modo claro/oscuro, 5 idiomas, botones del inicio y del menú ☰ reordenables por arrastre, frases y "fuentes" propias.
7. **Cuenta:** registro con correo (con verificación) o Google, eliminación de cuenta, "Mis salas".
8. **Soporte:** pantalla "Acerca de" (versión, novedades, reportar un problema por correo, soporte), sala de ejemplo, estadísticas anónimas **opcionales** (apagadas por defecto, solo Android).

### 2.3 Modelo de negocio (pendiente)

Hay una capa "Pro" (repertorio, secuencias, cambio de tono, más espacio) pero hoy **todo está abierto** ("modo lanzamiento") hasta que exista cobro. Ver sección 9.4 para el interruptor.

---

## 3. Arquitectura

```
┌──────────────────────────── Cliente (Flutter) ────────────────────────────┐
│  Android (Play) · Web (Cloudflare)   —   frontend/lib/main.dart (único)   │
└───────┬──────────────────────┬───────────────────────┬────────────────────┘
        │ Firebase Auth        │ Cloud Firestore       │ HTTPS + token de Firebase
        │ (anónimo, correo,    │ (salas, pedidos,      ▼
        │  Google)             │  usuarios, grupos)   Cloudflare Worker (worker/src/index.js)
        ▼                      ▼                       ├─ R2  (archivos: PDF y audio, por huella SHA-256)
   Firebase (proyecto         reglas: firestore.rules  ├─ D1  (enlaces por cuenta, cuotas, desafíos)
   `appbandasonido`)                                   └─ cron (limpieza de invitados, salas y fechas viejas)

Otros servicios: Firebase Crashlytics (errores), Firebase Analytics (opcional), Google Play,
GitHub Actions (CI y despliegue de GitHub Pages), Cloudflare Workers (hosting de la web).
```

Decisiones de fondo (todas deliberadas; ver `CONTEXTO_PARA_IA.md` §9):

- **Sin backend propio para la lógica de la app.** El cliente habla directo con Firestore y las reglas hacen de guardia. El único servidor propio es el Worker de archivos.
- **Una sola base de código y un solo archivo de UI.** Por regla del proyecto (`AGENTS.md`), toda la UI vive en `frontend/lib/main.dart`; la única excepción aprobada es `frontend/lib/puente_web.dart` (interoperabilidad con el navegador). **No dividir `main.dart` sin confirmación explícita del dueño.**
- **"El código de sala es la llave."** Acceso a una sala = tener sesión de Firebase (aunque sea anónima) + conocer el código. No hay membresía real. Es un compromiso consciente para que los invitados no necesiten cuenta.
- **Archivos fuera de Firebase Storage.** Los PDF y audios van al Worker (R2), con una copia por huella SHA-256 y cuota por cuenta. Supabase fue el almacenamiento anterior y quedó vaciado (13-nov-2026); quedan 4 referencias en el código para abrir enlaces viejos.
- **Idioma:** `AppLocalizations` generado desde `lib/l10n/*.arb` (plantilla en español). El texto va por `context.l10n.clave`; fuera de widgets se usa `L10n.t`.

---

## 4. Estructura del repositorio

```
.
├── AGENTS.md / CONTEXTO_PARA_IA.md      reglas del proyecto y contexto histórico (leer primero)
├── README.md, REQUISITOS.md, DEFECTOS.md, BACKLOG.md, CHANGELOG.md, PROCESO.md, OPERACION.md,
│   PLAN_COSTOS.md, PLAY_STORE.md, AUDITORIA_*.md    gestión, calidad y operación
├── firestore.rules · storage.rules · firestore.indexes.json · firebase.json   reglas e índices
├── frontend/                  la app (Flutter)
│   ├── lib/main.dart          TODA la UI y la lógica (22.119 líneas)
│   ├── lib/puente_web.dart    interoperabilidad web (excepción aprobada)
│   ├── lib/l10n/              app_{es,en,pt,fr,it}.arb + archivos generados app_localizations*.dart
│   ├── test/                  8 archivos de pruebas (ver sección 11)
│   ├── android/               proyecto Android (firma por android/key.properties, fuera de Git)
│   ├── web/                   index.html, privacidad.html, íconos, _headers
│   ├── assets/                fuente RobotoMono, sonido de pedido, imágenes, íconos
│   └── tool/                  scripts de apoyo (ícono)
├── worker/                    servidor de archivos (Cloudflare Worker)
│   ├── src/index.js           rutas /b, /o, /vincular; cuotas; verificación de token
│   ├── src/limpieza*.js       tareas programadas (invitados, salas, fechas del cronograma)
│   ├── schema.sql             tablas D1: blobs, enlaces, desafios
│   └── test/                  pruebas con R2 y SQLite simulados
├── web-hosting/               wrangler.toml del hosting de la web en Cloudflare
├── rules-tests/               pruebas de las reglas de Firestore con el emulador
├── simulador/                 scripts de carga (pedidos simulados, informes de latencia)
├── docs/                      plan de pruebas, guía de lanzamiento, ficha de Play, video, política (borrador)
└── .github/                   workflows `deploy.yml` y `pruebas.yml`, dependabot, plantilla de PR
```

Archivos que **no** están en Git a propósito: `frontend/android/key.properties`, el `.jks`, `google-services.json` (está en `.gitignore`; ver nota en 13.8), `node_modules`, `build/`.

---

## 5. Frontend (Flutter)

### 5.1 Dependencias principales (`frontend/pubspec.yaml`)

| Paquete | Versión | Uso |
|---|---|---|
| `firebase_core` / `firebase_auth` / `cloud_firestore` | 4.x / 6.x / 6.x | núcleo, sesión, datos |
| `firebase_app_check` | 0.4.x | **instalado, sin activar** (ver 13.1) |
| `firebase_crashlytics` / `firebase_analytics` | 5.x / 12.x | errores (solo release en Android) / estadísticas opcionales |
| `google_sign_in` | ^6.2.1 | acceso con Google |
| `syncfusion_flutter_pdfviewer` / `_pdf` | ^28.2.4 | visor y extracción de texto de PDF |
| `file_picker` ^8, `share_plus` ^10, `url_launcher`, `path_provider`, `shared_preferences` | | archivos, compartir, enlaces, preferencias |
| `audioplayers`, `just_audio` | | reproductor de secuencias |
| `mobile_scanner`, `qr_flutter` | | escanear y mostrar QR |
| `wakelock_plus`, `vibration`, `http`, `crypto` | | pantalla encendida, vibración, red, huellas |

Se fijó la **serie 4 de Firebase** para quitar `play-services-safetynet`; pasar a la 5 exige un Kotlin más nuevo (no hecho). SDK de Dart `>=3.4.0 <4.0.0`.

### 5.2 Cómo está organizado `main.dart`

No hay carpetas: el orden aproximado del archivo es (líneas aprox.):

| Zona | Contenido |
|---|---|
| 1–600 | importaciones, `main()`, Crashlytics, App Check, constantes (`kMaximo*`, `kMax*`, `kUrlWeb`), `EstadisticasService`, enlaces de sala, `AcercaDeScreen`, soporte |
| 600–2500 | paletas y temas (`AppPalette`, `construirTema`), `ChordTransposer` (~1.500–1.900) y `CifradoEditable` (cifrado como texto), notación latina |
| 2500–4400 | servicios de datos: `AuthService`, `UsuarioService`, `ProGratisService`, `MisSalasService`, `CuentaService`, `FrasesService`, `FuentesService`, `MiembrosSalaService`, almacenamiento (Worker), `RepertorioService`, `SetlistService` |
| 4400–6100 | `SecuenciasService`, `MensajesSalaService`, `FirestoreService` (pedidos), `SplashScreen` |
| 6100–8400 | `BienvenidaScreen`, `AuthScreen`, `AlertasService/Screen`, adaptación de ancho, `AvisoSuperior` (tarjeta superior), guía de bienvenida |
| 8400–11300 | inicio (`IngressMenuScreen`), `AccesosInicioScreen`, `PlanProScreen`, `SalaEjemploScreen`, paletas/idioma, `MenuHamburguesa`, crear/unirse a sala, QR, `MisSalasScreen` |
| 11300–17800 | `RequestScreen` (sala del músico), frases, `MiRepertorioScreen`, `MisSecuenciasScreen`, `EditorCifradoScreen`, `CifradoViewerScreen`, `PdfViewerScreen` |
| 17800–19400 | `SonidistaPage` (consola) |
| 19400–22100 | cronograma: `GruposService`, `GruposScreen`, `CrearGrupoScreen`, `GrupoScreen`, `ColumnasEditorScreen`, `ReunionEditorScreen` |

> Las líneas se mueven con cada cambio: usar `grep -n "^class "` para ubicarse.

### 5.3 Convenciones que conviene respetar

- **Textos:** agregar la clave primero en `app_es.arb`, replicarla en `en/pt/fr/it` y correr `flutter gen-l10n`. Una prueba (`traducciones_test.dart`) falla si faltan claves o variables.
- **Barra superior:** `AppBarAtras` (botón "Atrás" con texto).
- **Avisos efímeros:** respuestas y mensajes del sonidista usan `AvisoSuperior` (tarjeta arriba, no tapa acordes); no repetir con `SnackBar` salvo confirmaciones simples.
- **Cuenta real vs anónima:** `AuthService.esUsuarioRegistrado` en la UI **y** `sign_in_provider != 'anonymous'` en las reglas. Siempre ambos lados.
- **Tope de textos:** pedido a mano 200 (`kMaxCaracteresPedido`), nombre 60 (`kMaxCaracteresNombre`), respuesta 300. Las reglas aceptan más (300 / 100 / 1000) a propósito.
- **Formato:** `dart format lib/main.dart lib/puente_web.dart test` es obligatorio (la CI lo exige).
- **Estado local:** `SharedPreferences` (`nombre`, `rol`, `sala_id`, `tipo_login`, `idioma_app`, `paleta_app`, `estadisticas_uso`, `guia_primera_vez_vista`…).
- **Transposición:** `ChordTransposer.transponerTexto`. Si el cifrado no trae sostenidos escritos, el resultado usa bemoles o sostenidos según el tono de destino (DF-06); los sostenidos del autor se respetan.
- **Constantes de modo lanzamiento:** `kFuncionesProGratisPorAhora = true` (ver 9.4).

---

## 6. Modelo de datos (Firestore, proyecto `appbandasonido`)

| Ruta | Contenido | Acceso (resumen de `firestore.rules`) |
|---|---|---|
| `salas/{id}/pedidos/{pid}` | nombre, rol, pedido, urgente, atendido, respuesta, visto, createdAt, sala_id | sesión + código; **campos y largos validados** (ver 8) |
| `salas/{id}/setlist/{iid}` | título, pdfUrl, subidoPor, orden, estado, proximo, tonalidad, cifradoTexto, cifradoVersion, transposicion | sesión + código; el tono solo con Pro (hoy abierto) |
| `salas/{id}/secuencias/{iid}` | título, URL de audio, semitonos, tempo, volumen | ídem |
| `salas/{id}/miembros/{uid}` | presencia de cuentas reales (para buscar bibliotecas de la sala) | lectura con código; escritura solo el propio uid con cuenta real |
| `salas/{id}/presentes/{nombre}` | quién está en la sala, **una persona por nombre**, con toma a las 12 h | validado por reglas |
| `salas/{id}/mensajes/{mid}` | mensajes de la consola (`texto`, `para`: `todos` o un nombre) | cualquiera con sesión y código (ver 13.1) |
| `usuarios/{uid}` | perfil: nombre, rol, `esPro`, `guiaVista`, `accesosMenu`, `accesosInicio`, `fuentesPedido` | solo el dueño; `esPro` no lo escribe el cliente |
| `usuarios/{uid}/frases`, `/mi_repertorio`, `/mis_secuencias`, `/mis_salas` | datos personales | dueño con cuenta real (el repertorio se lee con cualquier sesión) |
| `admins/{uid}` | administrador | solo lectura del propio documento |
| `pro_gratis/{correo}` | correos con Pro gratis | cada persona lee el suyo (correo verificado); escribe un administrador |
| `grupos/{id}` | nombre, `duenoUid`, `editores` (correos), columnas, tipos de reunión, aviso | dueño; editores con correo verificado; miembros por `acceso_grupos` |
| `grupos/{id}/integrantes`, `/correos`, `/reuniones/{rid}`, `/reuniones/{rid}/privado` | integrantes, **correos solo editores**, fechas, columnas "solo líder" | miembros leen integrantes y reuniones; editores todo |
| `acceso_grupos/{correo}/grupos/{id}` | "este correo es miembro de este grupo" | lo escribe un editor, lo lee su titular verificado |

Índices compuestos: `firestore.indexes.json` (pedidos por `atendido`+`createdAt`, por `nombre`+`createdAt`, etc.).
Cualquier otra colección está **cerrada** por defecto.

**Tamaños y topes** (`main.dart`): pedidos visibles 200, setlist 200, secuencias por sala 100, biblioteca 1.000, frases 100, fuentes 30.

---

## 7. Autenticación y roles de seguridad

1. **Sin sesión:** no debería ocurrir; toda pantalla que toca una sala llama `AuthService.asegurarSesion()`.
2. **Anónima:** se crea sola al entrar a una sala. Alcanza para pedidos y setlist; **no** para repertorio, frases ni Pro.
3. **Registrada:** correo y contraseña (con **verificación de correo**) o Google. Es la única que puede tener `esPro`.
4. **Cronograma:** exige correo verificado para ser miembro o editor (así nadie ve grupos ajenos registrándose con un correo que no es suyo).

`esPro` solo lo escribe la consola de Firebase (o el Admin SDK). Las reglas lo fuerzan a `false` al crear y prohíben cambiarlo.

---

## 8. Reglas de seguridad y pruebas de reglas

- **`firestore.rules`** (≈350 líneas): ver tabla de la sección 6. Estado del repo: incluye la **validación de pedidos** (solo los campos que escribe la app, tipos y largos, no se cambia el texto ni el autor de un pedido). **Esa versión NO está publicada todavía** (publicar con `firebase deploy --only firestore:rules`). Las reglas publicadas actualmente (2-dic-2026) son las anteriores, sin esa validación.
- **`storage.rules`:** reglas heredadas de Firebase Storage. La app ya no usa Firebase Storage (los archivos van al Worker/R2); *no verificado* si el servicio está habilitado en el proyecto.
- **`rules-tests/`:** 72 pruebas con el emulador (`cd rules-tests && npm test`; necesita Node, Java y `firebase-tools`). Cubren sala, presencia, mensajes, perfil, Pro, tono, cronograma y validación de pedidos.

---

## 9. Servidor de archivos (Cloudflare Worker + R2 + D1)

Resumen (detalle en `worker/README.md`):

- **Qué hace:** sube, baja y borra PDF y audios; guarda **una sola copia por huella SHA-256** (la calcula el servidor); aplica topes de tamaño (PDF ≤ 5 MB, audio ≤ 30 MB) y cuota por cuenta (500 MB gratis / 2 GB Pro); "vincular sin subir" con prueba de posesión de 4 trozos al azar.
- **Rutas:** `GET/HEAD /b/{huella}` y `/o/usuarios/{uid}/{canciones|secuencias}/{archivo}` (públicas); `PUT`/`DELETE` en esa ruta (solo la cuenta dueña, token de Firebase verificado contra el proyecto, **no invitados**); `POST /vincular/iniciar` y `/vincular/confirmar`.
- **Tareas programadas** (días 1, 11 y 21, 08:00 UTC): borra cuentas anónimas inactivas (90 días, activo), salas abandonadas (180 días, **desactivado**: `BORRAR_SALAS=false`) y, el día 1, fechas de cronograma de más de 4 meses.
- **Variables relevantes** (`wrangler.toml`): `CUOTA_GRATIS_MB`, `CUOTA_PRO_MB`, `LIMITE_PDFS_GRATIS`, `LIMITE_SECUENCIAS_GRATIS` (= 100000: sin tope), `ORIGENES_PERMITIDOS` (CORS). El secreto `GOOGLE_SERVICE_ACCOUNT` está en Cloudflare, no en el repo.
- **Pruebas:** `cd worker && node --test` (70).

### 9.4 Modo lanzamiento (hoy todo abierto): cómo volver a cobrar

Para volver a restringir lo Pro hay que cambiar **cuatro cosas a la vez**: `kFuncionesProGratisPorAhora = false` (app), `tonoAbierto()` a `false` (`firestore.rules`) y publicar, y en `wrangler.toml` `LIMITE_PDFS_GRATIS = 4`, `LIMITE_SECUENCIAS_GRATIS = 3` y redesplegar. Los archivos ya subidos no se borran.

---

## 10. Entornos, URLs y despliegue

| Qué | Dónde | Cómo se publica |
|---|---|---|
| Web de producción | `https://sound-check-pro-web.sound-check-pro-archivos.workers.dev` (es `kUrlWeb`: enlaces e invitaciones) | **Manual:** `flutter build web --release --dart-define=R2_WORKER_URL=…` y `cd web-hosting && npx wrangler deploy` |
| Web en GitHub Pages | `https://estebancastelani.github.io/bandasonido/` | **Automático** al unir a `main` (workflow `deploy.yml`: formato → análisis → pruebas → compilar → publicar) |
| Servidor de archivos | `https://sound-check-pro-archivos.sound-check-pro-archivos.workers.dev` | Manual: `cd worker && npx wrangler deploy` |
| Android | Google Play (`com.soundcheckpro.app`), **prueba cerrada "Alpha"** | Manual: `flutter build appbundle --release --obfuscate --split-debug-info=build/symbols --dart-define=R2_WORKER_URL=…` y subir el `.aab` en Play Console (el archivo pesa >10 MB; hay que elegirlo a mano) |
| Reglas de Firestore | proyecto Firebase `appbandasonido` | Manual: `firebase deploy --only firestore:rules` |

**Todas las compilaciones deben llevar** `--dart-define=R2_WORKER_URL=https://sound-check-pro-archivos.sound-check-pro-archivos.workers.dev`; sin eso la app no sabe a dónde subir archivos.
**Versionado:** `version: X.Y.Z+N` en `pubspec.yaml` **y** `kVersionApp` en `main.dart` (una prueba falla si no coinciden); el `+N` tiene que subir en cada envío a Play. Los tags son `vX.Y.Z` (hoy `v1.1.0`, `v1.3.0`, `v1.3.2`).
**Firma de Android:** `frontend/android/key.properties` (fuera de Git) apunta a la clave de subida; sin ese archivo el build queda firmado con la de depuración y no sirve para la tienda. Guardar `build/symbols` de cada versión.

### Orden de publicación de una versión (resumen de `docs/lanzamiento-1.3.3.md`)

1. Reglas de Firestore → 2. Web en Cloudflare (con la política de privacidad) → 3. Unir a `main` y etiquetar → 4. `.aab` a Play → 5. Actualizar "Seguridad de los datos" en Play Console si cambian los datos tratados.

---

## 11. Pruebas y CI

| Suite | Comando | Cantidad | Qué cubre |
|---|---|---|---|
| App (Flutter) | `cd frontend && flutter test` | 590 | lógica pura, transposición (125), pantallas, cronograma, desbordes (320 px, letra al doble, 5 idiomas), accesibilidad (etiquetas, 48 px, contraste en 7 paletas), traducciones |
| Worker | `cd worker && node --test` | 70 | rutas, cuotas, huellas, limpiezas |
| Reglas | `cd rules-tests && npm test` | 72 | reglas de Firestore con emulador |
| Estáticos | `dart format --output=none --set-exit-if-changed lib/main.dart lib/puente_web.dart test` y `flutter analyze --no-fatal-infos` | — | formato; 12 avisos informativos viejos (todos en `cronograma_test.dart`) |

**CI (GitHub Actions):**
- `deploy.yml`: en `main`, formato → análisis → pruebas → compilar web → publicar en Pages. Tiene un trabajo `android` apagado.
- `pruebas.yml`: en `main` y `desarrollo` (push y PR): app, Worker y reglas. No publica nada. Pasó en verde la primera vez (2-dic).
- Dependabot: una actualización mensual de paquetes de Dart y de Actions.

**Lo que las pruebas automáticas NO cubren:** pantallas que necesitan Firebase real (sala del músico, consola del sonidista, pedidos, cronograma), el flujo de subida de archivos de punta a punta, el cambio de tono con PDFs reales, ni el comportamiento con red mala o teléfono bloqueado. Eso se prueba a mano en celulares (ver `docs/plan-de-pruebas-1.3.2.md`).

---

## 12. Estado actual y ramas

- **Ramas:** `main` (publicada en GitHub Pages), `desarrollo` (trabajo; **10 commits por delante** de lo subido a GitHub: nada de la 1.3.3 está en `origin`), `respaldo-pre-1.3.2` (local, copia previa a limpiar un correo de un historial; se puede borrar).
- **1.3.2 (código 7):** publicada en la web y en GitHub (`main`, tag `v1.3.2`); en Play, enviada a revisión de la prueba cerrada.
- **1.3.3 (código 8):** armada (web y `.aab` firmado), **sin publicar y sin probar en celular**. Contiene: estadísticas opcionales, sala de ejemplo, pantalla Acerca de, mensajes del sonidista como tarjeta, aviso de sin conexión en la consola, ortografía de acordes por tono, exportar setlist con tonalidad, reglas con validación de pedidos (sin publicar), CI ampliada y pruebas nuevas.
- **Correo de soporte:** `checkprosound@gmail.com` (constante `kCorreoSoporte`).
- **Sin commitear al momento de escribir esto:** solo `docs/respaldo-frases-esteban-2026-11-15.txt` (respaldo personal de frases; el repo es público, no subir sin que el dueño lo pida). Todo lo demás está commiteado en `desarrollo`.
- **Idiomas:** el código vigente trae **5** archivos de traducción (`es`, `en`, `pt`, `fr`, `it`). `CONTEXTO_PARA_IA.md` §5 ítem 25 menciona una ampliación a 12 idiomas hecha en octubre y otro ítem posterior la reduce a 5; si alguien habla de 12, verificar contra `frontend/lib/l10n/`.
- **Play:** cuenta verificada; hace falta una prueba cerrada con testers durante 14 días antes de pedir producción (el dueño avisa cuándo).

---

## 13. Hallazgos de la auditoría

Gravedad: **Alta** = puede causar daño real o bloquea crecer; **Media** = riesgo o costo que conviene atender; **Baja** = mejora.

### 13.1 Seguridad

| # | Gravedad | Hallazgo | Evidencia | Recomendación |
|---|---|---|---|---|
| S1 | Alta | **El código de sala es la única llave.** Cualquiera con sesión anónima y el código puede leer y escribir pedidos, setlist y mensajes. Es una decisión de diseño documentada, pero deja la sala expuesta a quien adivine o reciba el código. | `firestore.rules` bloques `salas/*`; `CONTEXTO_PARA_IA.md` §6 | Activar App Check; evaluar membresía real por sala (decisión D-03 del dueño). |
| S2 | Alta | **App Check está apagado.** Cualquiera que conozca el proyecto puede hablar con Firestore sin pasar por la app. | `kAppCheckSiteKeyWeb = null` en `main.dart`; `OPERACION.md` §6 | Registrar reCAPTCHA (web) y Play Integrity (Android), medir en modo monitor y recién después exigir. Requiere acciones del dueño en las consolas. |
| S3 | Media | **Validación de pedidos lista pero sin publicar.** Hoy un pedido puede llevar cualquier campo y tamaño. | `firestore.rules` (repo) vs reglas publicadas | Publicar junto con la 1.3.3 (la app ya respeta los topes). |
| S4 | Media | **Cualquiera con sesión puede escribir mensajes "a todos"**, no solo el sonidista. Las reglas no distinguen al sonidista (el rol no viaja en el token). | bloque `mensajes` | Requiere cambio de diseño (por ejemplo, reclamo de rol firmado o dueño de sala). |
| S5 | Media | **Lecturas públicas de archivos** (PDF/audio): `GET /b/{huella}` no pide sesión; la ruta no es adivinable pero no es privada. Decisión de costos documentada. | `worker/README.md`; `PLAY_STORE.md` §7 | Documentarlo en la política (hecho); evaluar enlaces firmados si se suben contenidos sensibles. |
| S6 | Media | **Sesiones anónimas siguen abiertas** (hacen falta para invitados). | reglas `request.auth != null` | Cerrar solo cuando casi todos tengan cuenta; hoy no. |
| S7 | Media | **Restricción "solo los que participan" del cronograma es solo de pantalla:** los datos siguen legibles por los miembros del grupo. | `firestore.rules` (reuniones: lectura por miembro) | Si se necesita privacidad real, separar las fechas restringidas en otra colección. |
| S8 | Baja | `storage.rules` es heredado y no se usa. Si Firebase Storage está habilitado, queda superficie sin necesidad. | `storage.rules` | Verificar en consola y deshabilitar si no se usa. |
| S9 | Baja | **Repositorio público** con documentación operativa (URLs, nombres de recursos, estructura). Los secretos no están (verificado: sin claves privadas ni tokens en el historial reciente), pero hay información útil para un atacante. | repo | Mantener fuera de Git todo secreto (`google-services.json`, `key.properties`); revisar antes de cada push. |

> **Nota sobre `google-services.json`:** el archivo con la configuración de Firebase para Android está listado en `.gitignore` y no se sube; las claves de Firebase son públicas por diseño y se protegen con reglas y restricciones de la clave (la de navegador restringida por sitio web en Google Cloud y la de Android por app). Verificado el 2-dic-2026: la clave de navegador tiene solo sitios autorizados, sin `localhost`.

### 13.2 Mantenibilidad

| # | Gravedad | Hallazgo | Evidencia | Recomendación |
|---|---|---|---|---|
| M1 | Alta | **Un solo archivo de 22.119 líneas y 183 clases.** Todo cambio toca el mismo archivo, los conflictos de edición son probables, y cuesta ubicar y probar piezas aisladas. | `wc -l frontend/lib/main.dart` | Dividir por dominio (salas, cifrado, cronograma, servicios) con aprobación del dueño. Mientras tanto, extraer funciones puras testeables (como `setlistComoTexto`). |
| M2 | Media | **38 `catch (_) {}` silenciosos y 57 `debugPrint`.** Muchos errores se tragan sin dejar rastro; en producción se pierde diagnóstico. | `grep -c` en `main.dart` | Enviar los errores relevantes a Crashlytics (`recordError` no fatal) y dejar el silencio solo donde sea intencional. |
| M3 | Media | **Dependencias atrasadas:** Syncfusion 28 (hay 35), `file_picker` 8 (hay 13), `google_sign_in` 6 (hay 7), `share_plus` 10 (hay 12), Firebase serie 4 (hay 5). | `flutter pub outdated`; `OPERACION.md` §4 | Actualizar de a una, con prueba en celular. Dependabot ya abre PR. |
| M4 | Baja | Cadena de generación de textos: los 5 `app_localizations_*.dart` generados están versionados y se regeneran con `flutter gen-l10n`; cambiar un `.arb` sin regenerar rompe la compilación. | `l10n.yaml` | Mantener la prueba de traducciones y regenerar siempre. |
| M5 | Baja | Archivos de trabajo sueltos: `frontend/flutter_01.log`, `appsonido_frontend.iml`, `skills-lock.json`. | `ls frontend` | Limpiar o ignorar. |

### 13.3 Calidad y pruebas

| # | Gravedad | Hallazgo | Evidencia | Recomendación |
|---|---|---|---|---|
| Q1 | Media | **Sin pruebas automáticas de las pantallas que usan Firebase** (sala, consola, pedidos, cronograma, subidas). Es donde ocurrieron los errores reales (desbordes, estados de carga). | `test/` | BACKLOG B-09: pruebas con Firebase simulado o emulador. |
| Q2 | Media | **1.3.3 no se probó en celular.** Estadísticas, sala de ejemplo, Acerca de, tarjeta de mensajes, aviso sin conexión y ortografía de acordes están verificados solo por pruebas automáticas. | `docs/lanzamiento-1.3.3.md` | Seguir la lista de prueba de ese documento antes de publicar. |
| Q3 | Media | **Pendientes de la 1.3.2 sin probar en dispositivo:** subida de varios PDF, cuenta sin Pro, aviso de correo sin verificar; y dos sonidistas a la vez (B-05). | `docs/plan-de-pruebas-1.3.2.md` | Probar con 2 celulares. |
| Q4 | Baja | Los 12 avisos de `flutter analyze` son todos de estilo (`prefer_const_constructors`) en `cronograma_test.dart`. | `flutter analyze` | Corregir cuando se toque ese archivo. |
| Q5 | Baja | Cobertura de accesibilidad limitada a lo que se arma sin servidor; falta probar con un lector de pantalla real. | `test/accesibilidad_test.dart` | B-17. |

### 13.4 Operación

| # | Gravedad | Hallazgo | Evidencia | Recomendación |
|---|---|---|---|---|
| O1 | Media | **Despliegue fragmentado y manual:** GitHub Pages es automático, pero la web real (Cloudflare), el Worker, las reglas y Play son manuales. El rollback documentado nunca se ensayó. | `OPERACION.md` §1–2 | Automatizar el despliegue de Cloudflare desde la CI; ensayar el rollback una vez. |
| O2 | Media | **`main` estuvo meses atrasado** respecto de `desarrollo` (80 commits sin subir hasta el 2-dic). El trabajo vive solo en una máquina hasta que se sube. | `git log origin/desarrollo..` | Subir `desarrollo` con regularidad. |
| O3 | Media | **Sin protección de rama en `main`** (B-12) ni PR obligatorio. | `BACKLOG.md` | Activar en GitHub (acción del dueño). |
| O4 | Media | **Costos sin alertas confirmadas** (B-33): planes y cuotas de Firebase y Cloudflare no verificados desde las consolas. | `BACKLOG.md` | Configurar alertas de presupuesto. |
| O5 | Baja | `BORRAR_SALAS=false`: las salas abandonadas no se limpian; los pedidos no tienen retención (D-08). | `wrangler.toml` | Decidir y activar cuando haya volumen. |
| O6 | Baja | **Persona única (bus factor 1):** claves, cuentas de Google/Cloudflare/Firebase y la clave de subida de Android dependen de una persona. | `CONTEXTO_PARA_IA.md` | Respaldar la clave de subida en dos lugares fuera de los dispositivos y documentar el acceso a las consolas. |

### 13.5 Privacidad y cumplimiento

| # | Gravedad | Hallazgo | Recomendación |
|---|---|---|---|
| P1 | Media | **Estadísticas opcionales (1.3.3):** hay que actualizar "Seguridad de los datos" en Play Console (Actividad en la aplicación) y publicar la política nueva **junto** con la versión. | Seguir `docs/lanzamiento-1.3.3.md` §"Publicar". |
| P2 | Baja | La política de privacidad no fue revisada por una persona con conocimiento legal (menciona la ley argentina 25.326). | Revisión legal antes de producción. |
| P3 | Baja | La app guarda correos y nombres que carga el líder del cronograma (no los da cada persona). Ya está declarado en la política y en Play. | Mantener declarado; considerar aviso al integrante. |

### 13.6 Lo que está bien (conviene no deshacerlo)

- Pruebas en tres capas (app, Worker, reglas) y CI en dos workflows; las pruebas de reglas atraparon errores antes de publicar.
- Documentación operativa extensa y versionada (requisitos, defectos, backlog, operación, plan de costos, plan de Play).
- Textos completos en 5 idiomas, con prueba automática de consistencia.
- Validaciones de forma y tamaño en cliente, Worker y reglas (defensa en capas).
- Pruebas de desborde y accesibilidad con letra al doble y 320 px; contraste verificado en las 7 paletas.
- Modo offline: los pedidos esperan en cola y hay avisos de "sin conexión" en la sala y en la consola.
- Cuotas y limpieza automática del lado del servidor, no solo de la app.
- Ofuscación y reducción de código en release, con símbolos guardados.

---

## 14. Pendientes priorizados (resumen de `BACKLOG.md`)

1. **Publicar 1.3.3:** probar en celular → reglas → web → `main` + tag → `.aab` → Data Safety.
2. **Seguridad:** App Check (B-01), decidir D-03 (sala debe existir), validar quién escribe "a todos".
3. **Calidad:** pruebas de pantallas con Firebase (B-09), dos sonidistas (B-05), otros modelos de celular (B-27).
4. **Mantenibilidad:** dividir `main.dart` (B-20, requiere aprobación), reducir `catch` silenciosos.
5. **Operación:** alertas de costos (B-33), protección de `main` (B-12), ensayar rollback (B-07), automatizar el despliegue de Cloudflare.
6. **Producto:** notificaciones push para el sonidista (B-32, requiere plan Blaze), cuotas y cobro (Fases 1 y 8 de `PLAN_COSTOS.md`), importar setlist (B-21 parcial).
7. **Tienda:** ícono propio, capturas y descripciones de la ficha (B-28); prueba cerrada de 14 días y solicitar producción.

---

### 14.1 Hoja de ruta de producto (plan de evolución)

Existe un documento de planificación fuera del repositorio (`PLAN_EVOLUCION_SOUND_CHECK_PRO.md`, en el escritorio del dueño, 2-dic-2026; **no está versionado y no autoriza cambios ni commits**). Resumen:

- **Dirección:** pasar de "comunicación músico–sonidista" a una **plataforma integral para preparar y ejecutar ensayos y shows**, evolucionando la app actual sin reescribirla. Público: músicos/bandas y sonidistas.
- **Primera prioridad: módulo Escenario** (plano del escenario con elementos, integrantes e instrumentos, guardado y consulta por el sonidista). Después: Input List automática → Rider técnico en PDF → preferencias de monitoreo → eventos/shows → cronómetro e historial; funciones avanzadas (modo local, consolas digitales, 3D) solo como exploración.
- **Estructura:** 12 etapas (0 a 11), cada una cerrada con revisión del dueño. **La primera tarea autorizada es solo la Etapa 0** (leer documentación, revisar Git, correr pruebas, mapear lo reutilizable e informar) y luego detenerse.
- **Decisiones de producto aún abiertas** (no asumir): plano 2D vs vista ilustrada; a quién pertenece el escenario (sala, evento o plantilla con copias); quién edita y quién consulta; si el sonidista puede proponer cambios; coordenadas libres o grilla; catálogo inicial.
- **Restricciones que repite:** no dividir `main.dart`; sin backend, base de datos ni proveedor de archivos nuevos; no cambiar el modelo de acceso a salas sin aprobación; permisos validados en `firestore.rules` y no solo en pantalla; pruebas y traducciones por cada cambio; ni commit, ni push, ni despliegues sin orden explícita.
- **Relación con esta auditoría:** el plan asume que los hallazgos S1 (código de sala como única llave), S2 (App Check apagado) y S4 (cualquiera escribe "a todos") se evalúan **antes** de habilitar edición de datos técnicos por rol; el módulo Escenario hace más urgente la decisión sobre membresía real por sala.

## 15. Cómo trabajar en este proyecto (reglas para una IA)

**Reglas explícitas del dueño (`AGENTS.md`):**
- Leer `CONTEXTO_PARA_IA.md` antes de analizar o modificar.
- **No dividir `main.dart`** ni mover la UI a otros archivos sin confirmación (excepción: `puente_web.dart`).
- **Nunca** hacer `git commit` ni publicar/desplegar a producción sin confirmación explícita del dueño. Los commits se hacen cuando el dueño dice "commiteá" (y los despliegues cuando dice "publicá/lanzá").
- Al tocar código, correr las validaciones que correspondan: `flutter analyze --no-fatal-infos`, `flutter test`, `dart format`, `node --test` en `worker/`, `npm test` en `rules-tests/`.
- Respetar el modo lanzamiento y la infraestructura vigente (`CONTEXTO_PARA_IA.md` §5 ítems 51–56 y §7.3).

**Estilo de trabajo que funcionó:**
- El dueño escribe en español rioplatense, responde corto y le gusta **ver una maqueta antes de cambiar una pantalla**.
- Los cambios van en commits chicos por tema, con mensaje en español y la línea `Co-Authored-By` de la IA.
- Cada mejora se acompaña de pruebas y de una línea en `CHANGELOG.md` (sección de la versión en preparación).
- Un defecto nuevo se anota en `DEFECTOS.md`; un pendiente, en `BACKLOG.md`.

**Trampas técnicas conocidas (Windows):**
- `main.dart` y otros archivos están con saltos de línea CRLF en el disco. Los scripts de edición por reemplazo de texto deben normalizar (`split('\r\n').join('\n')`) y volver a escribir con CRLF, o los reemplazos multilínea no encuentran nada.
- Para editar con scripts, escribir el script en un archivo y ejecutarlo con `node`; las comillas y los `$` en comandos de shell rompen las ediciones.
- Después de tocar un `.arb`: `flutter gen-l10n` (los archivos generados están versionados).
- `dart format` sobre `main.dart` debe correrse siempre antes de commitear; la CI lo exige y un archivo sin formato mete cientos de líneas de ruido.
- Un build de release firmado con la clave de producción no se puede instalar encima de uno de depuración (firmas distintas): desinstalar o usar el mismo tipo.
- Las herramientas de automatización de navegador no pueden subir archivos de más de 10 MB: el `.aab` lo sube el dueño a mano.
- Xiaomi/Redmi: para controlar el celular por `adb` hay que activar la depuración USB con ajustes de seguridad y reiniciar; usar `input tap`/`keyevent`.

**No hacer sin avisar:** publicar reglas, desplegar web o Worker, subir a Play, cambiar claves/referentes en Google Cloud, borrar salas o datos reales, subir `docs/respaldo-frases-*.txt`.

---

## 16. Glosario

| Término | Significado |
|---|---|
| Sala | Espacio compartido por código de 8 caracteres para un ensayo o show |
| Sonidista | Quien maneja el sonido; ve los pedidos (consola) |
| Pedido | Solicitud rápida de un músico al sonidista ("Más voz") |
| Consola | Pantalla del sonidista (`SonidistaPage`) |
| Setlist | Lista de temas del show con estado y PDFs |
| Secuencia | Pista de audio que se reproduce en la sala |
| Cifrado | Letra con acordes; se puede transponer y editar |
| Mi repertorio | Biblioteca personal de PDFs/cifrados de una cuenta |
| Cronograma / grupo | Calendario mensual de quién toca cada fecha |
| Pro | Capa paga (hoy abierta a todos en "modo lanzamiento") |
| Modo lanzamiento | Estado temporal con todo lo Pro abierto hasta que haya cobro |
| Huella | SHA-256 de un archivo; identifica su única copia en R2 |
| App Check | Servicio de Firebase para verificar que el tráfico viene de la app real (pendiente) |
| Prueba cerrada / Alpha | Canal de pruebas de Google Play con testers |
| `DF-xx`, `B-xx`, `RQ-xx`, `D-xx` | Identificadores de defectos, backlog, requisitos y decisiones |

---

## 17. Mapa de documentos existentes

| Archivo | Para qué |
|---|---|
| `CONTEXTO_PARA_IA.md` | Contexto histórico completo: arquitectura, modelo de datos, decisiones, deudas, cómo levantar el proyecto |
| `AGENTS.md` | Reglas operativas para asistentes de IA |
| `REQUISITOS.md` / `DEFECTOS.md` / `BACKLOG.md` | Qué debe hacer la app, defectos conocidos, pendientes |
| `CHANGELOG.md` | Cambios por versión (1.3.3 en la parte superior) |
| `OPERACION.md` | Publicar, rollback, dependencias externas, runbook, seguridad pendiente |
| `PLAY_STORE.md` / `docs/ficha-play-store.md` | Publicación en Play, Seguridad de los datos, ficha |
| `PLAN_COSTOS.md` | Fases de reducción de costos y cuotas |
| `PROCESO.md` | Cómo se trabaja (sprints, retrospectivas) |
| `AUDITORIA_*.md` | Auditorías de usabilidad, testing y calidad (anteriores a esta) |
| `docs/lanzamiento-1.3.3.md` | Guía de publicación de la 1.3.3 y notas para Play |
| `docs/plan-de-pruebas-1.3.2.md` | Plan y resultados de pruebas con dos cuentas |
| `PLAN_EVOLUCION_SOUND_CHECK_PRO.md` (fuera del repo, en el escritorio del dueño) | Hoja de ruta de producto: módulo Escenario y plataforma integral (ver 14.1) |
| `worker/README.md`, `rules-tests/README.md`, `simulador/README.md` | Detalle de cada subproyecto |

---

## 18. Cómo verificar lo que dice este documento

```bash
# Tamaño y estructura
wc -l frontend/lib/main.dart && grep -c '^class ' frontend/lib/main.dart

# Pruebas
cd frontend && flutter pub get && flutter test                              # 590
dart format --output=none --set-exit-if-changed lib/main.dart lib/puente_web.dart test
flutter analyze --no-fatal-infos                                            # 12 avisos informativos
cd ../worker && node --test                                                 # 70
cd ../rules-tests && npm install && npm test                                # 72 (necesita Java y firebase-tools)

# Versión coherente
grep -n "^version:" frontend/pubspec.yaml && grep -n "kVersionApp =" frontend/lib/main.dart

# Interruptores del modo lanzamiento
grep -n "kFuncionesProGratisPorAhora =" frontend/lib/main.dart
grep -n "function tonoAbierto" -A2 firestore.rules
grep -n "LIMITE_PDFS_GRATIS\|LIMITE_SECUENCIAS_GRATIS" worker/wrangler.toml

# Estado de App Check
grep -n "kAppCheckSiteKeyWeb =" frontend/lib/main.dart                      # null = apagado

# Estado de Git
git status -sb && git log --oneline -10 && git tag
```

**Limitaciones de esta auditoría (para quien la continúe):** no se inspeccionaron las consolas de Firebase, Google Cloud, Cloudflare ni Play Console más allá de lo que el repositorio y las conversaciones con el dueño documentan; no se midió rendimiento en dispositivos reales ni se corrió una revisión de dependencias con una base de vulnerabilidades; los 590 tests de la app prueban lógica y pantallas armadas sin servidor, no la integración con Firebase real. Cualquier afirmación sobre el estado de producción (reglas publicadas, versión en Play) proviene de la documentación y de operaciones hechas durante esta sesión, y debe confirmarse en las consolas antes de decidir.
