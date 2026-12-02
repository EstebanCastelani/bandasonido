# Publicar Sound Check Pro en Google Play

Guía paso a paso. 🔑 = lo tenés que hacer vos (cuentas, claves, decisiones). Estado verificado el 25-oct-2026.

## 0. Estado actual

| Tema | Estado |
|---|---|
| Build de release | ✔ `flutter build apk --release` compila (APK de 68 MB, versión `1.1.0`, código `2`, `minSdk 24`, `targetSdk 36`) |
| Permiso de internet | ✔ **Corregido hoy**: el manifiesto principal no lo declaraba (Flutter solo lo agrega en debug/profile), por lo que una versión de tienda no habría podido conectarse a Firebase ni a Supabase |
| Nombre visible | ✔ **Corregido hoy**: era `appsonido_frontend`, ahora "Sound Check Pro" |
| Firma de release | ◐ El build ya lee `android/key.properties` (ejemplo en `android/key.properties.example`). **Sin ese archivo se firma con la clave de depuración y ese archivo NO sirve para Play Store** (verificado: el APK actual figura firmado por "Android Debug") |
| Probado en un celular real | ◐ **Probado el 25-oct-2026** en un Redmi 25078RA3EY (Android 15, 720 × 1600): menú, secuencias (carga y reproducción), crear sala, pedidos, **corte de red con aviso y reenvío**, panel del sonidista, "Borrar todo", cierre y **login con Google** (confirmado por vos). Además, **tamaños y orientación** (RQ-29): simulados en tu celular desde 320 dp de ancho hasta tablet de 800 × 1280 dp, vertical y horizontal, con letra al 130–150 %. **El 27-oct-2026 también se probó en el celular**: subir un PDF (con extracción automática del cifrado) y un audio, abrirlos, reproducir la secuencia, transponer un cifrado y borrar lo subido. Falta: probar en otros modelos reales |
| Identificador de la app | ✔ **`com.soundcheckpro.app`** (13-nov-2026): app Android registrada en Firebase y `google-services.json` nuevo en `frontend/android/app/` (ignorado por Git; contiene también la app vieja). `flutter build apk --release` compila con ese identificador. **Falta 🔑:** la huella SHA-1 de la clave de firma en esa app de Firebase (para Google Sign-In) |
| Política de privacidad | ✘ Hay un borrador en `docs/politica-de-privacidad-borrador.html` (ver §6) |
| Eliminar cuenta dentro de la app | ◐ **Implementada** (menú → Configuración → "Eliminar mi cuenta"). Reglas publicadas, borrado probado y enlace web publicado (ver §7) |
| Ícono propio, capturas, descripción | ◐ **Ícono de la app hecho** (barras de sonido). Para la ficha de Play falta el ícono de 512 × 512 (`frontend/assets/icon/icon.png` está en 1024 × 1024: se reduce), la imagen destacada, las capturas y las descripciones 🔑 |

## 1. Primero: probar en un celular real 🔑
Antes de gastar tiempo en la tienda, comprobá que la app anda en Android:
> **Ya se hizo una primera ronda en un celular real** (ver §0). Esta sección sirve para repetirla con otros modelos y para lo que falta.

1. En el celular: activá **Opciones de desarrollador → Depuración USB** y conectalo.
2. En la carpeta `frontend`: `flutter devices` (tiene que aparecer) y luego `flutter run --release`.
3. Probá como invitado y con cuenta: crear y unirse a una sala, enviar pedidos, el panel del sonidista, cifrados y PDF, secuencias (subir un audio, reproducir, cambiar tono/tempo/volumen), login con Google, cambio de idioma y de paleta, y qué pasa al cortar el wifi (debe aparecer el aviso "Sin conexión").
4. Anotá lo que falle en `DEFECTOS.md` (formato DF-xx).

## 2. Identificador de la app (decidido: `com.soundcheckpro.app`) 🔑
**Pasos que faltan (vos, en Firebase):** 1) Firebase → ⚙️ Configuración del proyecto → *Tus apps* → **Agregar app → Android**, paquete `com.soundcheckpro.app`, con la SHA-1 de debug (y después la de tu clave de subida, §3). 2) Descargar el nuevo `google-services.json` y reemplazar `frontend/android/app/google-services.json`. Con eso compila.
Ojo: la app instalada hoy en el celular tiene el id viejo; la nueva se instala como otra app y hay que volver a iniciar sesión.

Nota original: el *applicationId* **no se puede cambiar una vez publicada** y tiene que coincidir con la app Android registrada en Firebase.
- **Si lo dejás** (`com.soundcheckpro.appsonido_frontend`): no cambia nada. Solo se ve en la dirección de la ficha de Play (`…/details?id=com.soundcheckpro.appsonido_frontend`), no en el celular.
- **Si lo cambiás** (por ejemplo `com.soundcheckpro.app`), hacelo **antes** del primer envío:
  1. Firebase → ⚙️ Configuración del proyecto → *Tus apps* → **Agregar app → Android** con el nuevo nombre de paquete (y la huella SHA-1 del §3).
  2. Descargá el nuevo `google-services.json` a `frontend/android/app/` (no se sube a Git).
  3. En `android/app/build.gradle.kts` cambiá `namespace` y `applicationId`; mové `MainActivity.kt` a la carpeta del nuevo paquete y corregí su línea `package`.
  4. `flutter clean` y `flutter build apk --release`. Avisame y lo hago yo con el nombre que elijas.

## 3. Crear la clave de firma (keystore) 🔑
1. Abrí una terminal y ejecutá (guardá el archivo **fuera del repositorio**, p. ej. `C:\claves\sound-check-pro\`):
   ```bash
   keytool -genkey -v -keystore C:\claves\sound-check-pro\upload-keystore.jks -storetype JKS -keyalg RSA -keysize 2048 -validity 10000 -alias upload
   ```
   Te pide contraseñas y datos de identificación. **Anotá las contraseñas y hacé una copia del `.jks` en dos lugares** (si lo perdés tendrás que pedirle a Google un reseteo de la clave de subida).
2. Copiá `frontend/android/key.properties.example` como `frontend/android/key.properties` y completá las contraseñas, el alias (`upload`) y la ruta al `.jks`. Ese archivo está en `.gitignore`: no lo subas.
3. (Hecho el 14-nov-2026: clave en `C:clavessound-check-pro`, SHA-1 `54:41:5C:BC:…:AD:15` ya cargada en la app `com.soundcheckpro.app` de Firebase; el `.aab` firmado con ella coincide.) En esta PC `keytool -list` falla por el idioma: agregar `-J-Duser.language=en -J-Duser.country=US` o usar `-exportcert` y `Get-FileHash`. Para comprobar con qué clave quedó firmado un `.aab`: `keytool -J-Duser.language=en -J-Duser.country=US -printcert -jarfile app-release.aab`.
   Sacá la huella SHA-1 de la clave: `keytool -list -v -keystore C:\claves\sound-check-pro\upload-keystore.jks -alias upload`.
4. **Registrá la SHA-1 en Firebase** (⚙️ → *Tus apps* → app Android → *Agregar huella digital*). **Sin esto, "Continuar con Google" deja de funcionar en la versión de la tienda.**
**Hecho el 17-nov-2026:** con la app ya instalada desde Play (prueba interna) se leyó el certificado real con `apksigner verify --print-certs` sobre el `base.apk` bajado del celular (`adb pull`; `keytool -jarfile` falla porque el APK solo trae firma v2/v3). La firma de apps de Play es **SHA-1 `13:D2:30:D8:D4:2A:5E:E6:BD:9E:57:9F:7C:63:91:16:E8:2F:9C:40`** y SHA-256 `23:A6:64:04:93:A0:14:1B:DD:AF:43:BC:CF:62:7C:27:11:72:3C:71:1D:EC:77:4D:CA:16:7F:63:31:02:63:B8`; las dos están cargadas en Firebase (`firebase apps:android:sha:create`). En este panel de Play Console no se encontró la pantalla de firma de apps (Integridad de la app y Ajustes avanzados no la tienen).
5. Recomendado: usar **Play App Signing** (se activa solo al crear la app en Play Console). Google guarda la clave que firma lo que reciben los usuarios y vos solo conservás la clave de subida. Después de tu primera subida, en Play Console → *Integridad de la app* aparece la **SHA-1 de la clave de firma de la app**: agregala también en Firebase.

## 4. Generar el paquete para la tienda
1. Subí el número de compilación en `frontend/pubspec.yaml` (`version: 1.1.0+3`: el número después del `+` **tiene que ser mayor en cada envío**). Mantené `kVersionApp` en `main.dart` igual a la parte `X.Y.Z`.
2. `cd frontend` y compilar ofuscado: `flutter build appbundle --release --obfuscate --split-debug-info=build/symbols --dart-define=R2_WORKER_URL=https://sound-check-pro-archivos.sound-check-pro-archivos.workers.dev`. **Guardá la carpeta `build/symbols` de cada versión** (sin ella no se pueden leer los errores de esa versión) y subila a Crashlytics si querés trazas legibles. El release ya reduce y ofusca el código nativo con R8 (`proguard-rules.pro`).
3. El archivo queda en `frontend/build/app/outputs/bundle/release/app-release.aab`. Comprobá que **no** esté firmado con "Android Debug": con `key.properties` bien cargado, está firmado con tu clave de subida.

## 5. Cuenta y ficha de Play Console 🔑
1. Creá la cuenta en `play.google.com/console` (pago único de aproximadamente 25 USD y verificación de identidad).
2. **Crear app** → nombre "Sound Check Pro", idioma predeterminado español, tipo *App*, gratuita.
3. Las cuentas personales nuevas suelen tener que hacer una **prueba cerrada con un mínimo de testers durante unos 14 días** antes de poder publicar en producción: verificá el requisito vigente en el panel.
4. Material de la ficha: ícono de 512 × 512, imagen destacada de 1024 × 500, al menos dos capturas de pantalla de celular, descripción corta (80 caracteres) y larga. Categoría sugerida: *Música y audio*.
5. Datos de contacto (correo) y la URL de la **política de privacidad** (ver §6).
6. Completá los formularios: **Seguridad de los datos**, **Clasificación de contenido**, **Público objetivo** y **Anuncios** (la app no tiene).

### Formulario "Seguridad de los datos" (lo que recopila la app)
| Dato | ¿Se recopila? | Para qué | ¿Se comparte con terceros? |
|---|---|---|---|
| Nombre | Sí (el que escribe la persona) | Funcionalidad de la app | Procesado por Firebase (Google) |
| Correo electrónico | Solo con cuenta | Autenticación | Firebase / Google Sign-In |
| Contenido del usuario (pedidos, frases, setlist, PDFs, audios) | Sí | Funcionalidad de la app | Firebase y **Cloudflare** (los archivos, en un almacenamiento accesible por enlace; Supabase ya no se usa) |
| Registros de fallas y diagnóstico (modelo del celular, versión de Android, detalle técnico del error; sin contenido) | Sí, solo en la app instalada | Análisis de fallas | Firebase Crashlytics (Google) |
| ID de usuario (también el anónimo de invitados) | Sí | Autenticación | Firebase |
| Cámara | Solo se pide el permiso al usar "Escanear QR" en Unirme a sala; las imágenes no se guardan ni se envían | Funcionalidad de la app | No |
| Actividad en la aplicación (que se usó una función; sin contenido) y datos técnicos generales | **Solo si la persona lo acepta** (opcional, apagado por defecto; desde la 1.3.3) | Analítica | Google Analytics para Firebase (sin identificador de publicidad) |
| Ubicación, contactos, fotos, publicidad | **No** | — | — |
Cifrado en tránsito: sí (HTTPS). Eliminación: ver §7.

## 6. Política de privacidad
**Hecha (14-nov-2026)** en `frontend/web/privacidad.html`, a nombre de Esteban Castelani, con los datos reales de la app (Firebase, Cloudflare, Crashlytics, cámara del QR, eliminación automática de invitados y salas inactivas). Se publica con la web de Cloudflare (ver `OPERACION.md` §1, paso 5). Direcciones públicas para Play Console:
- **Política de privacidad:** `https://sound-check-pro-web.sound-check-pro-archivos.workers.dev/privacidad`
- **Eliminar la cuenta (enlace web):** `https://sound-check-pro-web.sound-check-pro-archivos.workers.dev/eliminar-cuenta`

Pendiente: que la revise una persona con conocimiento legal (menciona la ley argentina 25.326; no es asesoramiento), y actualizarla y su fecha cada vez que cambie qué datos guarda la app. El borrador viejo de `docs/` quedó desactualizado (hablaba de Supabase).

## 7. Bloqueantes de política que hay que resolver antes
1. **Eliminar la cuenta desde la app.** Play exige una opción **dentro de la app** y un **enlace web** para pedir la eliminación. La opción dentro de la app ya existe (menú → Configuración → "Eliminar mi cuenta"). Pendientes 🔑: (a) ~~publicar `firestore.rules`~~ **hecho el 25-oct-2026**, (b) ~~probarlo con una cuenta de prueba~~ **probado por el dueño el 25-oct-2026: funciona**, (c) ~~enlace web~~ **publicado**: `https://estebancastelani.github.io/bandasonido/eliminar-cuenta.html` (pegar esa URL en Play Console → Seguridad de los datos).
2. **Archivos en un bucket público.** Los PDFs y audios que suben los usuarios quedan en un bucket de Supabase accesible por enlace (la ruta no es adivinable, pero no está protegida). La política de privacidad y el formulario de datos tienen que decirlo con claridad; si preferís que sean privados hay que pasar a enlaces firmados (ítem B-26).
3. **App Check en Android.** Si activás la exigencia de App Check en Firestore, hay que registrar antes un proveedor para Android (Play Integrity) o la app dejaría de funcionar (ver `OPERACION.md` §6).

## 8. Lista final antes de enviar
- [ ] Probada en celular real (§1)
- [ ] Identificador decidido y Firebase actualizado (§2)
- [ ] `key.properties` creado, SHA-1 registrada en Firebase, copia de seguridad del `.jks` (§3)
- [ ] `.aab` generado y firmado con tu clave (§4)
- [ ] Política de privacidad publicada y enlazada (§6)
- [ ] Eliminación de cuenta implementada y enlace de pedido de borrado (§7)
- [ ] Ficha completa: ícono, capturas, descripciones, formularios (§5)
- [ ] Prueba cerrada hecha, si Play la exige para tu cuenta
- [ ] `CHANGELOG.md` actualizado y tag de la versión (`OPERACION.md` §1)
