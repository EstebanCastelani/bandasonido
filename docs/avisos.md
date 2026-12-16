# Avisos del Cronograma (notificaciones)

Programado el 16-dic-2026 para la versión 1.4.1. **Worker publicado el 16-dic** (versión `ca44dc09-d400-452c-983c-61a405ed09a8`; vuelta atrás: `npx wrangler rollback 8fb5d9ce-43b4-4c0c-bf80-2ee5fd4668cb` en `worker/`). La app y la web todavía no.

**Probado el 16-dic en un Xiaomi (Android 15)**: llegan "está listo" y "hubo un cambio", también con la app sacada de recientes, y al tocarlos se abre el cronograma. Se usó una versión temporal del Worker (sin excluir a quien avisa), ya revertida a `ca44dc09`.

Ese mismo día se publicó el Worker con `reunionId` en el aviso de cambio (versión `065c8a44-8290-4ffe-bcba-5b86f0fb09cd`; vuelta atrás: `npx wrangler rollback ca44dc09-d400-452c-983c-61a405ed09a8`). El resaltado al tocar el aviso se probó en el teléfono, con la app cerrada, y funciona (el Worker quedó de nuevo en `065c8a44`).

## Qué hace

| Acción | Quién la hace | A quién le llega |
|---|---|---|
| Botón "Avisar que está listo" (mes actual o futuro) | dueño o editor | quienes figuran en ese mes |
| "¿Avisar el cambio?" al guardar una fecha que no pasó | dueño o editor | solo quienes quedan en esa fecha |

- El texto lo arma el servidor en el idioma de cada teléfono, sin nombres ni fechas.
- Tocarlo abre el cronograma en ese mes.
- El cambio avisado aparece resaltado arriba la primera vez que entra cada persona de esa fecha (se recuerda en el teléfono).
- Se avisa desde Android o la web; reciben solo teléfonos Android.

## Límites conocidos

- A quien se **saca** de una fecha no le llega nada: hay que avisarle por otro medio.
- Borrar una fecha o mover personas copiando un mes no ofrece avisar.
- Para recibir, cada integrante necesita la versión nueva, iniciar sesión con su correo del grupo, entrar una vez al Cronograma y aceptar las notificaciones.
- El mismo aviso no se puede repetir en menos de un minuto; hasta 40 teléfonos por aviso.

## Para publicarlo (cada paso con confirmación del dueño)

1. Probar con dos teléfonos (APK de prueba contra el Worker publicado).
2. Worker: aplicar `schema.sql` a D1 (las tablas también se crean solas) y `npx wrangler deploy` en `worker/`. Ojo: lleva también el código del cobro, que sigue apagado (`COBRO_ACTIVO`).
3. Si el envío falla con 403: en Google Cloud (proyecto `appbandasonido`), darle a la cuenta de servicio de `GOOGLE_SERVICE_ACCOUNT` el rol *Firebase Cloud Messaging API Admin* y tener habilitada la API *Firebase Cloud Messaging*.
4. Web: publicar (incluye la política de privacidad actualizada).
5. Play: en *Seguridad de los datos*, declarar *ID de dispositivo u otros ID* (recopilado, opcional, para funciones de la app).
6. Subir la versión a 1.4.1 y armar el AAB.

No hace falta publicar reglas de Firestore.
