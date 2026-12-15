# Cobro de la versión Pro

Decidido el 14-dic-2026: **suscripción personal, mensual y anual, a USD 2 por mes** (anual sugerido: USD 20). El plan por banda se define después. **Está programado y apagado**: nada se muestra ni se cobra todavía.

## Qué está hecho
- App (Android): pantalla Plan Pro con los dos planes (precio que informa Google Play), comprar, restaurar y administrar. `kCobroActivo = false` en `frontend/lib/partes/cobro.dart`.
- Servidor: `POST /compras/verificar` comprueba la compra con Google, la confirma y pone `esPro` en la cuenta; el cron la vuelve a revisar y lo quita al vencer (no toca el Pro regalado a mano). `COBRO_ACTIVO = "false"` en `worker/wrangler.toml`. Sin publicar.
- Una compra solo sirve para la cuenta que la hizo.

## Lo que tiene que hacer el dueño 🔑
1. **Perfil de pagos de comerciante** en Play Console (datos fiscales y bancarios). Sin esto no se pueden crear productos.
2. Consultar con un contador cómo facturar esos ingresos en Argentina.
3. **Cuenta de servicio con permiso en Play:** en Google Cloud (proyecto `appbandasonido`) activar la *Google Play Android Developer API*; en Play Console → Usuarios y permisos, invitar el correo de la cuenta de servicio del Worker con *Ver datos financieros* y *Gestionar pedidos y suscripciones* (puede tardar hasta un día en funcionar).

## En Play Console, en este orden
1. Subir a la prueba cerrada una versión que incluya la librería de compras (la próxima).
2. Monetizar → Suscripciones → crear el producto con id **`pro`** y dos planes base: **`mensual`** (USD 2) y **`anual`** (USD 20). Los ids tienen que ser exactamente esos. Revisar el precio para Argentina.
3. Configuración → **Pruebas de licencias**: agregar tu correo para comprar sin que se cobre.

## Encender
1. Worker: `COBRO_ACTIVO = "true"` y `npx wrangler deploy`.
2. App: `kCobroActivo = true`, subir el número de versión y publicar.
3. Probar con una cuenta de pruebas de licencia: comprar, ver "Tu plan: Pro", cancelar y comprobar que vence.
4. **Cuando quieras que rijan los límites** de la versión gratis (hoy todo está abierto): `kFuncionesProGratisPorAhora = false` (app), `tonoAbierto()` en `false` en `firestore.rules` (publicar) y `LIMITE_PDFS_GRATIS = "4"`, `LIMITE_SECUENCIAS_GRATIS = "3"` en el Worker (publicar). Avisar antes a quienes ya usan la app. Dar Pro a la cuenta de revisores de Play.

## Textos legales al encender
Agregar a `frontend/web/privacidad.html` (y publicar la web):

> **Compras:** si te suscribís a la versión Pro, el pago lo procesa Google Play; no recibimos los datos de tu tarjeta. Guardamos el comprobante de la compra, tu identificador de usuario y la fecha de vencimiento para activar y renovar Pro.

En Play → Seguridad de los datos: sumar **Información financiera → Historial de compras** (se recoge, no se comparte, para la funcionalidad de la app). Revisar la descripción de la ficha: el apartado "Gratis durante el lanzamiento" cambia.

## Límites conocidos
- La compra es **solo en Android**; quien compra tiene Pro también en la web.
- Los avisos de cancelación o reembolso se toman en la revisión del servidor (dentro del día), no al instante.
- Al eliminar la cuenta no se cancela la suscripción: la persona la cancela en Google Play (conviene avisarlo en la pantalla de eliminar).
- No se probó contra Google Play: hace falta el producto creado.
