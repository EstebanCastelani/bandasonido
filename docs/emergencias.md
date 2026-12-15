# Guía de emergencia: si alguien ataca o abusa de Sound Check Pro

Pensada para leerse con apuro. Marca 🔑 lo que solo puede hacer el dueño. El Worker con la pausa y el tope se publicó el 13-dic-2026 (versión `1b61a20f…`; vuelta atrás: `npx wrangler rollback fbc34999-08f1-4090-85dd-5be5af4cdfc3` en `worker/`). Las reglas de solo lectura y la copia de seguridad están preparadas, sin publicar ni correr contra la base real.

## Dejar todo listo (una vez)

1. 🔑 **Verificación en dos pasos** en tu cuenta de Google, en Cloudflare y en GitHub, con los códigos de respaldo guardados fuera de la computadora. Quien tome tu cuenta de Google controla Firebase, Play y los datos.
2. 🔑 **Copia de la clave de firma de Android** (`upload-keystore.jks`) y de su contraseña, en dos lugares.
3. ~~Publicar el Worker con la pausa de subidas y el tope total~~ (hecho el 13-dic). **Ojo:** cada `wrangler deploy` vuelve a poner `SUBIDAS_PAUSADAS` como figura en `wrangler.toml` ("false"); si la pausa está activa, cambialo ahí también.
4. 🔑 **Alertas de Cloudflare**: Notificaciones → agregar avisos de uso de R2 y de facturación.
5. 🔑 **Clave de solo lectura para las copias** (Google Cloud Console → IAM → Cuentas de servicio → crear una con el rol "Lector de Cloud Datastore" → Claves → JSON). Guardala **fuera del repositorio**; nunca la subas.

## Cada semana (5 minutos)

- Firebase → Authentication → Usuarios: cuántas cuentas nuevas y de dónde. Muchas en pocas horas sin una subida a Play son sospechosas.
- Cloudflare → R2: espacio usado (hoy ≈ 220 MB de 10 GB).
- Firebase → Uso: lecturas y escrituras de Firestore contra el cupo diario.
- Correr la copia de seguridad (abajo).

## Interruptores

| Si pasa esto | Qué hacer | Efecto |
|---|---|---|
| Suben archivos en masa o el almacenamiento crece de golpe | Cloudflare → Workers → `sound-check-pro-archivos` → Settings → Variables: `SUBIDAS_PAUSADAS` = `true` | Nadie sube ni enlaza archivos; se puede leer y borrar. Rige al instante. En la app se ve un error al subir. **Volver a `false`** al terminar |
| El espacio total se acerca al límite | `TOPE_TOTAL_MB` (8192 por defecto) | Al llegar, no se guardan copias nuevas |
| Escriben basura en la base | Publicar las reglas de solo lectura (abajo) | La app sigue mostrando lo cargado, pero **no se pueden enviar pedidos ni crear salas** hasta volver |
| Una cuenta abusa | Firebase → Authentication → Usuarios → ⋮ → **Inhabilitar cuenta** | Entra de nuevo solo si la volvés a habilitar. La sesión abierta puede seguir activa hasta una hora |
| Una sala recibe spam | Crear una sala nueva con otro código | Quien conoce el código anterior puede seguir entrando a esa |
| Una publicación de la web rompió algo | `cd web-hosting && npx wrangler rollback <id anterior>` | Vuelve la versión anterior |
| Un cambio de reglas rompió algo | Publicar de nuevo `firestore.rules` del commit anterior | — |

**Reglas de solo lectura** (desde la raíz del repositorio):

```powershell
firebase deploy --only firestore:rules --config firebase.emergencia.json --project appbandasonido
```

Para volver a las normales:

```powershell
firebase deploy --only firestore:rules --project appbandasonido
```

`firestore.emergencia.rules` se genera solo a partir de `firestore.rules` (`cd rules-tests && node reglas_emergencia.mjs`); una prueba avisa si quedó desactualizado.

## Copia de seguridad

El plan gratis de Firebase no tiene copias. El script lee la base y la guarda en tu computadora, **fuera del repositorio** (lleva correos de personas: cuidala como un dato personal):

```powershell
$env:GOOGLE_APPLICATION_CREDENTIALS = "C:\ruta\clave-respaldo.json"
node scripts/respaldo.mjs
```

- Copia usuarios, grupos con todo lo que cuelga de ellos, accesos, invitaciones, solicitudes y la lista de Pro gratis, más los datos de archivos de Cloudflare (D1). Con `--todo` suma las salas.
- Sale en `Documentos\respaldos-sound-check-pro\AAAA-MM-DD`, un archivo por colección en formato de la API de Firestore.
- **Los archivos PDF y de audio (R2) no se copian**: sus datos en D1 sí. Los PDF originales los tienen quienes los subieron.
- **Todavía no hay un script de restauración.** Con la copia en mano se escribe cuando haga falta; no improvisar encima de la base viva.
- Probado contra una base local; falta correrlo una vez contra la real con la clave de solo lectura.

## Si sospechás que tomaron una cuenta tuya

1. Cambiar la contraseña y cerrar las demás sesiones (Google → Seguridad).
2. Revisar en Firebase y Cloudflare accesos y cambios recientes.
3. Rotar lo que pudo verse: la clave de la cuenta de servicio del Worker (`GOOGLE_SERVICE_ACCOUNT`), las claves de API restringidas y la contraseña de la cuenta de revisores de Play.
4. Si hubo acceso a datos personales (correos), avisar a las personas afectadas.

## Qué no hacer

- **No borrar cuentas desconocidas**: no mejora la seguridad, es irreversible y podés sacar a alguien de tu grupo o interferir con la revisión de Google. Inhabilitar sí.
- No apagar el proveedor de Google ni el de correo para frenar registros sin pensarlo: también deja afuera a tu banda.
- No publicar apurado: cada interruptor de arriba se prueba primero y se puede revertir.
