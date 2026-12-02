# Notificaciones push: evaluación (Etapa 9)

Estado: **solo evaluación; no se implementó nada.** El plan pide no introducir
notificaciones sin evaluar costos y permisos. Esta nota deja el análisis para
decidir más adelante.

## Qué se querría avisar

- Cambio de bloque durante el show (ya existe dentro de la app: aviso en pantalla
  y vibración mientras el cronómetro está abierto).
- Cambios en un evento (fecha, hora, lugar, estado) o en la versión fijada.
- Recordatorio previo al show.

## Lo que hoy tiene la app

- Firebase Auth y Firestore; **no** hay `firebase_messaging` ni notificaciones
  locales instaladas. Android solo declara `INTERNET` y `CAMERA`.
- Cloudflare Worker con cuenta de servicio de Firebase (ya firma un JWT para
  limpiar Firestore) y cron diario.
- Las sesiones de sala pueden ser **invitados anónimos**: no tienen correo, y su
  identidad dura lo que dure la sesión.

## Opciones

| Opción | Qué hace | Costo | Esfuerzo |
|---|---|---|---|
| A. Nada nuevo | Avisos solo con la app abierta (lo actual) | 0 | 0 |
| B. Notificaciones locales | Un recordatorio programado en el dispositivo (por ejemplo, "el show empieza en 1 h") | 0 | Bajo |
| C. Push con FCM | Avisos con la app cerrada, enviados por el Worker | 0 (FCM es gratis) | Alto |

### B. Notificaciones locales
- Paquete tipo `flutter_local_notifications`.
- Android 13 o superior: permiso `POST_NOTIFICATIONS` pedido en tiempo de
  ejecución. Alarmas exactas (`SCHEDULE_EXACT_ALARM`) tienen restricciones y
  revisión en Play: conviene evitarlas y aceptar una precisión de unos minutos.
- Web: casi no sirve (la pestaña debe estar viva).
- Datos: no salen del dispositivo, así que **no cambian** la ficha de Seguridad de
  los datos.

### C. Push con FCM
- Paquete `firebase_messaging`; en Android pide `POST_NOTIFICATIONS` (13+).
- Web: requiere service worker, clave VAPID y permiso del navegador; en iOS Safari
  solo funciona si la web está instalada en la pantalla de inicio.
- Hay que **guardar un token por dispositivo** (en Firestore). Es un identificador
  de dispositivo: se declara en Seguridad de los datos (Play) y en la política de
  privacidad, y hay que borrarlo al cerrar sesión y al eliminar la cuenta.
- Envío: el Worker puede llamar a la API HTTP v1 de FCM con la cuenta de servicio
  (otro alcance OAuth). No hace falta el plan Blaze de Firebase porque no se usan
  Cloud Functions. Habría que decidir qué evento dispara el envío (el cron del
  Worker solo corre una vez al día: para "cambió el evento" haría falta que la app
  del dueño pida el envío, o un Cloud Function).
- Invitados anónimos: el token se perdería al cerrar la sesión; solo tiene sentido
  para cuentas registradas.
- Fiabilidad: Android puede retrasar mensajes de prioridad normal (ahorro de
  batería). Para un aviso durante el show en vivo **no es confiable**.

## Recomendación

1. **No implementar push ahora.** Durante el show los músicos ya están mirando la
   app (el cronómetro está abierto); el aviso en pantalla más la vibración cubre
   ese caso sin permisos nuevos.
2. Si se quiere un recordatorio previo, empezar por **B (notificaciones locales)**
   con un interruptor en Ajustes, desactivado por defecto, y sin alarmas exactas.
3. Reevaluar **C** solo si aparece un caso validado con usuarios (por ejemplo,
   "avisar a la banda que cambió el horario") y después de definir: quién envía,
   a quién, con qué frecuencia, cómo se da de baja y qué se declara en la política
   de privacidad y en Play.

## Antes de decidir, validar con usuarios

- ¿Les molesta recibir avisos fuera de la app durante un show?
- ¿Qué cambios justifican un aviso (hora, lugar, estado, plan de tiempos)?
- ¿Aceptan dar el permiso de notificaciones al instalar o preferirían decidirlo
  después?
