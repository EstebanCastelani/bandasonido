# Cambios por versión

Formato: [Keep a Changelog](https://keepachangelog.com/es-ES/1.1.0/). La versión se escribe en `frontend/pubspec.yaml` (`version: X.Y.Z+N`) y en `kVersionApp` de `frontend/lib/main.dart` (una prueba verifica que coincidan); cada versión publicada lleva un tag `vX.Y.Z` en Git. Para volver a una versión anterior ver `OPERACION.md`.

## [1.4.1] — avisos del Cronograma (16-dic-2026, código 11)

_Guía en `docs/lanzamiento-1.4.1.md`. Incluye el orden del código, el cobro Pro (apagado) y el tope de 100 MB en la app, de las entradas de abajo._

- Notificaciones en Android: "Avisar que está listo" (a quienes figuran en el mes) y "¿Avisar el cambio?" al editar una fecha (solo a quienes están en ella). El cambio aparece resaltado la primera vez que cada uno de ellos entra. Guía en `docs/avisos.md`. En *Mis salas*, las fechas del Cronograma cargan más rápido (consultas en paralelo y primero lo guardado en el equipo). Worker publicado el 16-dic (`ca44dc09`, incluye el cobro apagado); app y web sin publicar. Probado en un teléfono real el 16-dic; tocar el aviso de un cambio muestra esa fecha resaltada (Worker `065c8a44`, publicado el 16-dic).

## [Sin versión] — preparación ante ataques (10-dic-2026; Worker publicado el 13-dic)

- Worker: `SUBIDAS_PAUSADAS` (corta subidas y enlaces, rige desde el panel de Cloudflare) y `TOPE_TOTAL_MB` (no guarda copias nuevas pasado el espacio total). Pruebas nuevas; **Worker publicado el 13-dic** (versión `1b61a20f-99e4-49ff-86f0-929b994f08ae`; vuelta atrás: `npx wrangler rollback fbc34999-08f1-4090-85dd-5be5af4cdfc3` en `worker/`). La pausa no se probó en vivo con una cuenta real.
- `firestore.emergencia.rules` (solo lectura, generado de `firestore.rules`) y `firebase.emergencia.json`, con pruebas.
- `scripts/respaldo.mjs`: copia de Firestore y D1 a la computadora. Guía en `docs/emergencias.md`.

## [Sin versión] — cobro de la versión Pro, programado y apagado (15-dic-2026)

- Suscripción personal mensual y anual por Google Play (`in_app_purchase`), verificada en el Worker (`/compras/verificar` y revisión por cron). `kCobroActivo` y `COBRO_ACTIVO` en false. Guía en `docs/cobro.md`. Sin publicar ni probar contra Play.

## [Sin versión] — espacio por cuenta a 100 MB (14-dic-2026)

- Worker publicado (versión `8fb5d9ce-43b4-4c0c-bf80-2ee5fd4668cb`; vuelta atrás: `npx wrangler rollback 1b61a20f-99e4-49ff-86f0-929b994f08ae`). La constante de la app cambia en la próxima versión. No se borra ningún archivo.

## [Sin versión] — orden del código (14-dic-2026)

- `main.dart` (23.700 líneas) se dividió en 24 archivos `part` en `frontend/lib/partes/`, sin cambiar código.

## [1.4.0] — web publicada; Android en revisión de Google Play (3-dic-2026, código 10)

_Salas e invitación en el Cronograma, endurecimiento de seguridad y salida de GitHub Pages. Reemplaza al borrador 1.3.4 de Play. Guía en `docs/lanzamiento-1.4.0.md`._

### invitación por enlace al cronograma (3-dic-2026; reglas y web publicadas, Android sin publicar)

- En Integrantes: "Invitar integrantes" (enlace y QR; generar uno nuevo o desactivarlo).
- Quien abre el enlace pide unirse con el correo verificado de su cuenta (no se escribe); dueño y editores aprueban eligiendo a quién de la lista corresponde (se sugiere por correo o nombre) o como integrante nuevo.
- Android abre `/unirse` en la app (enlace verificado: `frontend/web/.well-known/assetlinks.json` con la firma de Google Play); si no, la web, que en Android ofrece "Abrir en la app".
- Colecciones nuevas `invitaciones`, `solicitudes` y `grupos/{id}/invitacion`. **Publicado el 3-dic:** reglas (comprobadas en la consola) y web de Cloudflare, versión `09356ae8-9190-4a3f-b3b0-958b89fe3ceb` (incluye también las salas del cronograma; vuelta atrás: `npx wrangler rollback 7709682c-7464-47ec-ae8c-59ce962ba8b6` en `web-hosting/`). Google ya responde el archivo de verificación. Falta publicar la versión de Android.

### salas de las fechas del cronograma (3-dic-2026; reglas y web publicadas, Android sin publicar)

- Interruptor "Crear salas automáticamente" en Ajustes del cronograma, por grupo, apagado de entrada y solo para quien lo creó.
- Con el interruptor encendido, quien figura en una fecha (y quien edita) ve "Entrar a la sala"; "Mis salas" suma "Mis próximas fechas". El ingreso trae nombre y rol de la fecha.
- El código de cada sala se calcula a partir del grupo y la fecha: no se guarda ni requiere servidor, y las fechas ya cargadas también tienen sala. Estas salas no ocupan lugar en el historial.
- Quién ve el botón se decide en la app; el código sigue siendo la única llave de la sala.
- Reglas con el campo nuevo `salasAutomaticas` **publicadas el 3-dic** (comprobadas en la consola). Vuelta atrás: reglas del commit `781b5d7`.

### se deja GitHub Pages (3-dic-2026)

- Se quitó `deploy.yml`: unir a `main` ya no publica la web. La web vigente es la de Cloudflare y se publica a mano (`OPERACION.md` §1). Paso previo para pasar el repositorio a privado.
- El trabajo opcional de Android pasó a `pruebas.yml`.

### endurecimiento de seguridad (3-dic-2026; reglas y Worker publicados, Android pendiente)

- **Publicado el 3-dic:** reglas de Firestore (comprobadas en la consola: idénticas a `firestore.rules`) y Worker `fbc34999…` (borrados como estaban: invitados y fechas activos, salas no). Vuelta atrás: reglas del tag `v1.3.4` y `npx wrangler rollback b7bfeb8f-e85d-42f9-a52b-2dc478f1abe7`.

- Reglas: las salas y el repertorio piden cuenta registrada (ya no hay modo invitado); topes de tamaño y enlaces solo `https` en setlist y secuencias; campos fijos en miembros.
- Worker: subir y enlazar archivos piden el correo verificado; `nosniff` en las descargas; renovación de claves acotada.
- Android: lo compartido por otras apps se lee solo de su proveedor y con tope; sin copias de seguridad del sistema.
- 954 pruebas de la app, 93 del Worker y 116 de reglas. Sin probar en celular.

## [1.3.4] — armada, sin publicar (3-dic-2026, código 9)

_Módulo Escenario completo, verificación obligatoria de correo y actualización desde Google Play. 954 pruebas de la app, 92 del Worker y 114 de reglas. Probado en un Redmi y la web contra emuladores; **sin publicar** y sin probar contra Firebase real. Hay que publicar las reglas de Firestore antes de que alguien use el escenario. Orden de publicación y notas en `docs/lanzamiento-1.3.4.md`._

### Verificación de correo obligatoria
- **Quien se registró con correo y contraseña no entra a la app hasta verificar el correo** (también las cuentas ya creadas; con Google no cambia). Pantalla "Verificá tu correo" con Ya lo verifiqué, Reenviar correo, Continuar con Google (solo Gmail) y Usar otro correo; al volver desde el mail se comprueba sola. El correo se manda como mucho una vez por hora al abrir la app. No se retoma una sala guardada ni se atienden archivos compartidos sin verificar.
- Es un control de la app: las reglas del servidor siguen exigiendo el correo verificado solo donde ya lo hacían (cronograma y Pro de regalo), así que las versiones anteriores no cambian.
- **Correos de la cuenta:** la app los pide en el idioma en uso. En Firebase (ya activo): plantilla en español, remitente "Sound Check Pro" y nombre público del proyecto "Sound Check Pro".
- Probado con 907 pruebas de la app y en la web contra los emuladores (registro, ingreso sin verificar, verificar y entrar). **Sin probar en celular**, ni el botón de Google ni la reapertura con una sesión sin verificar.

### Arreglos del Escenario tras las pruebas en celular (3-dic-2026)
- El final de la pestaña ya no queda detrás de la barra de navegación de Android.
- Los elementos nuevos buscan un lugar libre del plano (los monitores, adelante); recién con el plano lleno se encima alguno.
- El Rider PDF se comparte con su nombre (`rider-….pdf`) y no con uno al azar; lo mismo la exportación del repertorio.
- Los botones de minutos del cronómetro dicen "5 minutos menos" y "5 minutos más".
- "La web no recibe eventos ni monitoreo": **no es un error de la versión publicada.** Solo pasa en compilaciones web `--profile` (`cloud_firestore_web` 5.7.3 junto con `firebase_core_web` 3.12.0 hace que cada lista nueva cancele la anterior). En `--release` se comprobó contra los emuladores que llegan. Para probar la web no usar `--profile`.
- 908 pruebas de la app. **Falta confirmar en el celular** el margen inferior y el nombre del PDF.

### Actualización desde Google Play (3-dic-2026)
- Al abrir la app en Android, si Play tiene una versión nueva aparece **su pantalla de actualización a pantalla completa** (paquete `in_app_update`). Si se cierra, la app sigue funcionando y se vuelve a ofrecer en la próxima apertura: no bloquea a nadie. Sin red, en la web o en un APK que no viene de Play no hace nada.
- Funciona **desde la versión que la incluye**: las anteriores no se ven afectadas.
- 5 pruebas de la lógica; el APK de release compila. **No se pudo probar contra Play**: hace falta instalar esta versión desde la prueba cerrada y publicar después una con código mayor.
- Retoque: la fila del fondo del plano ya no tapa el rótulo "FONDO DEL ESCENARIO".

### Arrastrar elementos en el celular (3-dic-2026)
- **No se podían arrastrar los elementos del plano en pantalla táctil:** las pestañas de la sala y la lista reclamaban el dedo antes. Ahora cada elemento tiene su propio reconocedor de arrastre; quien solo consulta sigue deslizando como siempre.
- 11 pruebas que imitan el umbral táctil de distintos equipos (924 en total) y comprobado en un Redmi. Resultados de la tanda manual en `docs/etapa-11-estabilizacion.md`.

### Escenario editado desde otro dispositivo (3-dic-2026)
- Al recargar, o cuando llega un cambio de otro dispositivo, el nombre y las fichas muestran lo nuevo (antes conservaban el texto anterior y se podía volver a escribir encima).
- Ante un conflicto ya no aparece además "No se pudo guardar / Reintentar": solo "Recargar".
- 926 pruebas de la app; el cambio remoto se comprobó en un Redmi.

### Escenario desactivado por defecto (3-dic-2026)
- La pestaña **Escenario no se muestra hasta que cada persona la activa** en "Elegir qué ver en la sala", tanto en la consola del sonidista como en la pantalla de músico. La elección se guarda en el dispositivo, por separado para cada pantalla. Quien ya había elegido sus pestañas la conserva como estaba.
- 4 pruebas nuevas (930 en total) y comprobado en un Redmi, también con la letra grande.

### Aviso de sala con escenario (3-dic-2026)
- Quien entra a una sala que ya tiene escenario y no activó la pestaña ve **"Esta sala tiene un escenario con la ubicación de la banda"**, con **Verlo** (activa la pestaña y va a ella) y **Ahora no**. Sale una vez por sala en cada dispositivo y no se le muestra a quien lo creó. Suma una lectura de Firestore al entrar, solo con la pestaña desactivada.
- Con letra grande ya no se recorta el texto del selector "Monitor".
- 24 pruebas del aviso (954 en total). Comprobado en un Redmi contra emuladores, como sonidista y como músico: aparece, "Verlo" activa la pestaña y la conserva al reabrir, y "Ahora no" no vuelve a salir. **Sin probar en la web** ni en pantallas anchas.

### Escenario (nuevo)
- **Pestaña "Escenario" en la sala**: plano 2D donde la banda ubica a cada integrante e instrumento (voz, corista, guitarra, bajo, teclado, batería, percusión, monitor de piso y "otro"), con nombre, integrante, canal, micrófono o conexión y notas. Hasta 40 elementos; las posiciones se guardan como proporción del escenario, así se ven igual en cualquier pantalla.
- **Dueño del escenario:** quien lo crea (con cuenta registrada) es el único que lo edita; el resto de la sala lo consulta. Se hace cumplir en `firestore.rules` (versión que sube de a uno: un guardado desde un dispositivo desactualizado se rechaza y la app avisa "El escenario cambió en otro dispositivo").
- **Autoguardado** a los 1,5 s, con indicador (guardando, guardado, sin conexión: se guarda al volver) y guardado al salir de la pantalla.
- El código vive en un archivo nuevo, `frontend/lib/escenario.dart` (excepción aprobada a la regla de `main.dart`); la CI y `PROCESO.md` ya lo incluyen en el chequeo de formato.
- **Worker:** la limpieza de salas cuenta el escenario como actividad y lo borra con la sala.
- **Reglas:** `salas/{codigo}/escenario/principal` con 10 pruebas nuevas (82 en total). Worker: 72 pruebas.
- **Vista de consulta (Etapa 4):** quien no es dueño ve cuántos elementos hay y cuántos no tienen canal (los monitores no cuentan), con una marca de aviso sobre cada elemento incompleto, cuándo se actualizó el escenario y el botón **Ver como lista** (ordenada por canal; pensada también para lectores de pantalla y pantallas chicas). Si el escenario está vacío lo explica.
- **Varias personas:** las pruebas simulan un almacén que imita las reglas (versión de a uno): quien consulta ve en vivo lo que guarda el dueño, quien consulta nunca escribe, y si dos dispositivos del dueño editan a la vez el segundo recibe el aviso de conflicto y recarga.
- **Eliminar la cuenta borra los escenarios que creó** (D-T2): al crear el escenario se anota `escenarioDueno` en `usuarios/{uid}/mis_salas/{codigo}` y la eliminación de la cuenta existente los borra (solo si el `duenoUid` es el suyo).
- **Prueba de desborde:** la lista y la ficha entran en 320 px con la letra al doble en los 5 idiomas (el indicador de canal se pasó debajo del nombre porque a la derecha ocupaba toda la fila).

### Input List (Etapa 5)
- **Input List automática:** el dueño toca **Generar desde el escenario** y la app sugiere los canales según una banda estándar (bombo, caja, toms, overheads, bajo, guitarras, teclados, percusión, voces, coros), numerados por grupos de consola. Se puede agregar, editar, reordenar y eliminar canales a mano (máx. 64). Se guarda dentro del documento del escenario (`entradas`).
- **Vista Plano / Input List** con aviso de canales repetidos, incompletos y sin elemento. Quien no es dueño la consulta sin editar.
- **Nota del sonidista por canal:** cualquier sesión de la sala deja una nota corta (máx. 200) por canal para el dueño (`escenario/principal/notas/{canal}`).
- **Reglas y Worker:** `entradas` opcional (lista ≤ 64) y reglas de las notas con 19 pruebas nuevas; el Worker borra también las notas al limpiar una sala inactiva.
- Pruebas de desborde (320 px, letra al doble, 5 idiomas) y de accesibilidad (etiquetas, 48 px, contraste en las 7 paletas) de la Input List. Los botones de acción usan el estilo con borde porque el relleno celeste con texto blanco no alcanza el contraste en la paleta "escenario".

Los 5 idiomas incluyen los textos nuevos (46 claves de Escenario + las de Input List).

### Rider técnico en PDF (Etapa 6)
- **Botón Rider PDF** en la pestaña Escenario (lo ve cualquiera de la sala): abre una vista previa del PDF y permite compartirlo. Se genera en el dispositivo (A4); no se sube a ningún servidor ni se guarda.
- **Contenido:** nombre del escenario, plano dibujado con sus elementos, integrantes e instrumentos, Input List ordenada por canal y observaciones. Aguanta escenarios grandes (varias páginas con encabezado repetido y "Página n de N"). No incluye el código de la sala ni datos de contacto; las observaciones son un campo libre de hasta 500 caracteres que edita el dueño (se guardan en el escenario, reglas actualizadas).
- Los caracteres que la fuente del PDF no dibuja (emojis, ♯, otros alfabetos) se reemplazan por algo parecido o "?".
- **Arreglo importante:** al guardar, el escenario no escribía las `entradas` (la Input List) en Firestore; las pruebas con almacén simulado no lo detectaban. Ahora se guardan y hay una prueba que lo cubre.
- Pruebas: contenido del PDF en 5 idiomas, escenario vacío, escenario grande, caracteres raros, pantalla del dueño/consulta, compartir (con y sin error) y desborde en 320 px con letra al doble; 2 pruebas de reglas nuevas. 23 textos nuevos por idioma.
- Pendiente: sección de monitoreo dentro del Rider (ahora que existen las preferencias, ver Etapa 7).

### Preferencias de monitoreo (Etapa 7)
- **Botón Monitoreo** junto a Rider PDF: cada músico (también un invitado) indica, por fuente (las del escenario, menos los monitores, más click y pistas), un nivel orientativo — Sin indicar / Nada / Poco / Normal / Más —, elige su monitor del plano, deja su nombre y una nota corta (≤200) y guarda. Sin escenario con fuentes se ofrece una lista fija por tipo.
- **Resumen para el sonidista** (lo ve toda la sala): agrupado por monitor en el orden del plano; los que no eligieron monitor, o eligieron uno borrado, quedan en "Sin monitor asignado". Ignora fuentes que ya no existen.
- Aviso claro de que son **preferencias y pedidos**: la app no controla el volumen real de ninguna consola. Para pedir algo en el momento se usa Pedidos (decisión: no se convierten automáticamente en pedidos; los pedidos históricos no se tocan).
- **Datos:** `salas/{codigo}/monitoreo/{uid}` (un documento por sesión; solo uno escribe el suyo). Reglas con 5 pruebas nuevas; el Worker lo limpia con la sala inactiva (prueba nueva).
- Es por sala: la versión "por evento sin alterar la plantilla" queda para la gestión de eventos (Etapa 8).
- Los botones Guardar y Compartir pasaron a estilo con borde por el contraste en la paleta "escenario". 24 textos nuevos por idioma. Pruebas de lógica, pantalla, desborde (320 px, letra al doble, 5 idiomas) y contraste/áreas táctiles en las 7 paletas.

### Eventos / shows (Etapa 8)
- **Botón Eventos** junto a Rider PDF y Monitoreo: lista de eventos de la sala (hasta 20; los próximos primero, con el más cercano arriba, y después los realizados o cancelados) y ficha con nombre, fecha, hora, lugar, estado (En preparación / Confirmado / Realizado / Cancelado) y notas. Los crea, edita, duplica y borra quien es dueño del escenario; el resto consulta.
- **Resumen del show** (lo ven todos): escenario con cantidad de elementos y canales, integrantes (salen del plano y de la Input List, sin repetir), setlist de la sala en vivo, cuántos músicos indicaron preferencias de monitoreo y el Rider PDF del evento. No se duplica nada: el evento solo guarda sus propios datos.
- **Versión fijada:** el evento sigue al escenario vivo hasta que se toca **Fijar versión**; ahí guarda una copia congelada (plano, Input List y observaciones) y el Rider y el resumen usan esa copia, así los cambios posteriores no alteran un show armado ni uno pasado. **Volver al vivo** quita la copia.
- **Duplicar** crea un evento nuevo en preparación, sin fecha, con el lugar, la hora, el vínculo y la versión fijada del original (configuración habitual); el original no cambia.
- **Cronograma de grupos:** vínculo opcional a un grupo (solo se guardan su id y su nombre; no se copian datos). Si hay fecha, el resumen dice si ese grupo tiene una reunión ese día, o que no se puede saber (sin acceso).
- **Datos:** `salas/{codigo}/eventos/{id}`; reglas con 7 pruebas nuevas (solo el dueño del escenario de esa sala escribe, fecha/hora/estado/largos validados, copia fijada acotada a 40 elementos y 64 canales); el Worker lo limpia con la sala inactiva (prueba nueva). 42 textos nuevos por idioma.
- Pruebas: lógica pura, ida y vuelta de datos, orden, versión fijada, duplicar, pantallas (crear, validar, fecha/hora, consulta, fijar, duplicar, máximo, eliminar, error, Cronograma, Rider), desborde en 320 px y contraste en las 7 paletas.

### Tiempos, cronómetro e historial (Etapa 9)
- **Tiempos del show:** cada evento puede tener hasta 20 bloques (Set, Descanso, Cambio de escenario) con nombre y minutos estimados (de 5 en 5), que se pueden subir, bajar y quitar. El resumen muestra la duración total estimada y, si el evento tiene hora, a qué hora empieza cada bloque.
- **Cronómetro compartido:** botón Cronómetro en el resumen del evento. Todos ven el mismo tiempo, el bloque en curso ("Ahora"), lo que resta, a qué hora termina y cuál sigue; si se pasa del total estimado dice cuánto. Solo quien es dueño del escenario lo controla (Iniciar, Pausar, Reanudar, Finalizar, Reiniciar). No se escribe cada segundo: se guarda la hora de inicio y lo acumulado, y cada pantalla calcula con su propia hora (se avisa que una hora mal puesta puede dar una pequeña diferencia). Al cambiar de bloque con la pantalla abierta aparece un aviso y vibra.
- **Historial:** la lista de eventos tiene las pestañas Próximos e Historial (realizados y cancelados, con la duración real y las observaciones posteriores). Cada evento tiene el campo Observaciones posteriores (≤500). Reutilizar una configuración anterior sigue siendo Duplicar (copia también el plan de tiempos, no el reloj ni lo anotado después).
- **Datos y reglas:** `bloques` (≤20), `observacionesPost` (≤500) y `reloj` (estado, acumulado ≤24 h, hora de inicio) dentro del evento; 2 pruebas de reglas nuevas con muchos casos (107 en total). 38 textos nuevos por idioma.
- **Notificaciones push:** solo se evaluó (`docs/notificaciones-push-evaluacion.md`): costos, permisos, privacidad y recomendación; no se implementó nada ni se pide ningún permiso nuevo.
- Pruebas: formato de tiempos, bloques, cronómetro (estados, reanudar, límites), posición en el plan, pantallas (plan, historial, control, consulta, error, aviso de cambio), desborde en 320 px y contraste en las 7 paletas.

### Limpiezas del servidor por tandas (sin publicar)
- **Problema comprobado en el panel de Cloudflare:** la corrida del 1-dic-2026 hizo exactamente 50 llamadas externas, el máximo del plan gratis, y aun así figuraba "Success" (el error se atrapaba) con los registros desactivados.
- El cron pasa a correr cada hora y avanza una sola tarea sin pasar de 45 llamadas; lo pendiente se guarda en D1 (tabla `tareas`, la crea el Worker). La frecuencia de cada pasada no cambia.
- Una sala en uso se descarta con una sola consulta; las notas se borran primero para no quedar huérfanas; los invitados sin archivos cuestan una sola consulta a D1.
- Los errores se ven (ejecución fallida) y se activan los registros. 17 pruebas nuevas (92 en el Worker).
- **Al publicar:** en las primeras horas se hacen las pasadas del período en curso, con `BORRAR_ANONIMOS` y `BORRAR_FECHAS` en "true" (borrados que no se pueden deshacer). `BORRAR_SALAS` sigue en "false".

### Estabilización antes de publicar (Etapa 11, preparación)
- **Eliminar la cuenta** ahora borra, además del escenario propio, sus eventos y las notas del sonido (antes los eventos quedaban sin que nadie pudiera borrarlos), y las preferencias de monitoreo en las salas del historial.
- El historial de salas ya no descarta como "caducada" una sala que tiene escenario.
- **Contrato app–reglas:** `escenario_contrato_test.dart` genera con las funciones de guardado de la app el archivo `rules-tests/contrato-app.json`, y 7 pruebas de reglas comprueban que se aceptan.
- Política de privacidad (en el repositorio, sin publicar): escenario, monitoreo y eventos.
- Compilan Web (release) y Android (debug). Plan de pruebas manuales, orden de publicación y vuelta atrás en `docs/etapa-11-estabilizacion.md`.

## [1.3.3] — 2-dic-2026 (código 8) — armada, sin publicar

_Probada con pruebas automáticas (590 de la app, 70 del Worker, 72 de reglas); **sin probar todavía en celular**: estadísticas opcionales, sala de ejemplo, Acerca de, mensajes como tarjeta, aviso de sin conexión del sonidista y ortografía de acordes. **Para publicarla, en este orden:** (1) publicar las reglas de Firestore (`firebase deploy --only firestore:rules`), (2) desplegar la web en Cloudflare junto con la política de privacidad nueva, (3) subir el .aab a Play (prueba cerrada) y (4) actualizar "Seguridad de los datos" en Play Console (Actividad en la aplicación, opcional, apagada por defecto)._

### Pantallas en celulares chicos
- La guía de bienvenida se desbordaba ("Saltar" y "Siguiente" no cabían en una fila) con letra grande en celulares angostos: ahora los botones pasan a la línea siguiente. Pruebas nuevas (`test/desbordes_test.dart`) abren las pantallas y diálogos que se arman sin servidor en 320 px de ancho, letra al doble y los 5 idiomas, para detectar desbordes antes de publicar.

### Accesibilidad (pruebas)
- Pruebas nuevas (`test/accesibilidad_test.dart`) verifican en las pantallas y diálogos que se arman sin servidor que cada botón tiene etiqueta para lectores de pantalla, áreas táctiles de 48 px y contraste de texto suficiente en las 7 paletas (claro y oscuro). Hoy todo cumple; las pantallas que necesitan Firebase quedan para revisar a mano.

### Seguridad
- **Reglas de Firestore con validación de pedidos** (antes solo era una propuesta): un pedido solo puede llevar los campos que escribe la app, con tipos y largos válidos (pedido 1–300, nombre y rol hasta 100, respuesta hasta 1000), y no se puede cambiar el texto ni el autor de un pedido ya mandado. Probado con el emulador (72 pruebas). **Sin publicar todavía**: hay que correr `firebase deploy --only firestore:rules` junto con la 1.3.3.
- El nombre con el que se entra a una sala ahora tiene tope de 60 caracteres en la app. Se eliminó `firestore.rules.propuesta` (ya es `firestore.rules`).

### Mensajes y traducciones
- Los mensajes que el sonidista escribe a la sala o a una persona ahora aparecen como la tarjeta de arriba (igual que las respuestas a los pedidos), durante 10 segundos y sin tapar acordes ni letra; antes salían como una barra abajo.
- Pruebas nuevas (`test/traducciones_test.dart`): los 5 idiomas tienen los mismos textos y las mismas variables, sin vacíos ni llaves sueltas. Hoy todo coincide.

### Sonidista
- **Aviso de sin conexión en el panel del sonidista** (B-04): si se pierde la conexión con el servidor aparece un cartel fijo ("puede que no te estén llegando los pedidos"), igual que ya tenían los músicos. Se saca solo al volver la red o al salir de la sala.

### Cambio de tono
- **Ortografía de acordes según el tono de destino** (DF-06): `C G Am F` subido 3 semitonos ahora da `Eb Bb Cm Ab` (antes `D# A# Cm G#`). Si el cifrado no trae sostenidos escritos, se usan bemoles cuando el tono de destino es de bemoles y sostenidos en los demás; el tono se toma del primer acorde. Los sostenidos que escribió el autor se respetan y un acorde que ya traía bemol sigue con bemol. Tests de transposición: 123 → 133.

### Setlist
- **Exportar el setlist** (copiar o compartir como texto) ahora incluye la tonalidad de cada tema entre paréntesis ("1. [ ] Glorioso día (G)"). La lógica pasó a una función con pruebas propias (`setlistComoTexto`).

### Estadísticas opcionales de uso
- **Ayudar a mejorar la app**: aviso de una sola vez (después de la guía; también para quienes ya la vieron) y interruptor en Configuración. **Apagado por defecto**; solo cuenta que se usó una función (sala creada/unida, pedido enviado, cronograma abierto, práctica de ejemplo) con Google Analytics para Firebase. Nunca nombres, correos, códigos ni texto. Sin identificador de publicidad (se quitó el permiso del manifiesto). No corre en la web.
- Política de privacidad actualizada (2-dic-2026) y fila nueva en la tabla de "Seguridad de los datos" de `PLAY_STORE.md`.

## [1.3.2] — 2-dic-2026 (código 7) — publicada: web (Cloudflare), GitHub y Play (prueba cerrada Alpha, en revisión)

_Probado con pruebas automáticas (487 de la app, 70 del Worker, 137 de reglas) y en un celular (Redmi) más la web con dos cuentas reales (ver `docs/plan-de-pruebas-1.3.2.md`). Las reglas de Firestore ya están publicadas (2-dic). **Sin probar todavía en dispositivo:** subida de varios PDF a Mi repertorio, cuenta sin Pro y el aviso de correo sin verificar._

### Cuentas y entrada
- **Sala de ejemplo**: práctica guiada en 3 pasos (Más/Menos, qué cambiar, respuesta simulada del sonidista) sin servidor ni salas reales. Está en "¿Qué querés hacer hoy?" de la primera vez y en el menú ☰.
- Pantalla nueva **Acerca de** (menú ☰): versión, novedades, "Reportar un problema" (abre el correo con versión, sistema, idioma y cuenta) y contacto de soporte (checkprosound@gmail.com), además de la política de privacidad.
- Cronograma: si no aparece ningún grupo, la pantalla dice con qué cuenta (correo) estás y qué hacer si el líder te agregó con otro correo; y si falla la lectura del servidor ya no queda una lista vacía engañosa, sino error con "Reintentar".
- Sin modo invitado ni "Continuar sin cuenta": hay que registrarse. Entrar por QR o enlace sin sesión pide registrarse y sigue a la sala. La pantalla de ingreso pone **Continuar con Google arriba**, el correo debajo y muestra la sala pendiente.
- Los mensajes de error de ingreso sugieren "Continuar con Google" si te registraste así.
- Correo con contraseña: se envía el correo de verificación, y el Cronograma avisa "Verificá tu correo" (Ya lo verifiqué / Reenviar). Era lo que dejaba el cronograma vacío a quienes se registraron con correo.

### Salas
- El sonidista puede **escribirle a la sala** (a todos o a una persona). Los **nombres son únicos por sala**. Se saca "Acceso sonidista": el rol se elige con fichas (Sonidista / Músico / Cantante / Otro) al crear o unirse, con nombre y rol precargados y **código propio** opcional.
- **Ayuda "?"** en las pantallas más usadas, tarjetas de primera vez ("¿Qué querés hacer hoy?") y una pista en la primera sala.
- La guía de bienvenida y la sesión se recuerdan en la cuenta (no reaparecen al reinstalar ni al actualizar). Scroll en todos los diálogos y pantallas.

### Pedidos, frases y setlist
- **Fuentes de Más/Menos personalizables** (Mis frases → Fuentes) y **frases y fuentes se ordenan arrastrando**.
- Setlist: **elegir varias canciones a la vez**, las ya agregadas aparecen apagadas (la misma en otro tono se puede agregar y avisa), estados **Próximo / Pendiente / Finalizado**, el **Próximo baja solo** al finalizar uno y se puede marcar a mano; la tarjeta de la consola usa el mismo criterio. Las canciones entran como Pendiente.
- Subir varios PDFs: primero se acepta o se omite cada uno y **después** se suben todos. El botón dice "Aceptar".

### Cifrado y tono
- **Editor visual del cifrado** (arrastrar acordes, corregir, agregar, letra, notas) en el visor; en una sala pide confirmar que lo ven todos y tiene "Volver al original".
- El visor abre con **fondo blanco y letras negras** y un botón para **invertir los colores**; los controles pasan a una segunda fila de la barra.
- **Cambio de tono**: ahora sube también líneas como "Em x2", "//Em D C Am//", "Intro E" (etiqueta + un solo acorde), ♯/♭ y E#/B#/Fb/Cb, y conserva el fin de línea. 115 pruebas nuevas.

### Inicio y menú
- Los botones del inicio se **acomodan arrastrando** y se pasan al menú ☰ y de vuelta, también arrastrando **desde el menú hacia el inicio** (el menú pasó a ser un `MenuAnchor` y no una ruta). Pantalla de configuración con las dos listas. Las funciones Pro quedan abiertas para todos mientras `kFuncionesProGratisPorAhora` sea true.
- Botones de volver con el texto **"Atrás"**; nueva paleta de color **Manzana**.

### Cronograma
- **"Mes solo para quienes figuran"**: quien figura en alguna fecha ve todo el mes; quien no, ve el mes con un candado. Y **"Solo los que participan"** por fecha. Es una restricción de pantalla (los datos siguen legibles para un miembro técnico). El mes y el año se ven más grandes.

### Arreglos
- Barra de la sala desbordada (código de sala), pantalla roja al cerrar el diálogo "Nota de sonido", `\r` perdido al transponer, y títulos que no entraban.

### Firebase actualizado (2-dic-2026)
- Por el aviso de Play Console del 22-nov ("SafetyNet Attestation está obsoleta"): `firebase_core` 3→4.15, `firebase_auth` 5→6.7, `cloud_firestore` 5→6.10, `firebase_app_check` 0.3→0.4.9 y `firebase_crashlytics` 4→5. Ya no entra `play-services-safetynet` (revisado en las dependencias y en el AAB). Un cambio en el código: `activate(webProvider: …)` pasó a `providerWeb:`. Se quedó en Firebase 4 (y no en el 5) porque el 5 pide un Kotlin más nuevo que el del proyecto. `google_sign_in` sigue en 6.x. Compilan el APK, el AAB ofuscado y la web; **falta probar en el celular** ingreso, Google, Firestore y Crashlytics.

### Reglas de Firestore (publicadas el 2-dic-2026)
- `salas/{id}/presentes` (por nombre) y `mensajes`; `firestore.rules` y `firestore.rules.propuesta` ya las traen; 137 pruebas.

## [1.3.1] — armada, sin subir a Play todavía (21-nov-2026)

_Versión 1.3.1 (código 6). Trae los botones del inicio personalizables, el nuevo editor de canales del Cronograma, el aviso de correo mal escrito y un arreglo para que la sesión no parezca cerrarse sola. Probada en un Redmi con Firebase real (compilación de prueba). Falta subirla a la prueba cerrada._

### Cronograma y sesión (20 y 21-nov-2026)
- **Canales con número e instrumento**: cada canal es una fila (número + lista de instrumentos) con **"+ Canal"** para sumar otra y una ✕ para quitarla. La lista de instrumentos tiene **"Agregar otro"**: lo que escribís queda guardado en el grupo y disponible para todos los editores. Las fechas viejas con `5 guitarra, 6 talkback` se abren ya separadas. En el mes se ve `Ana · 5 Guitarra, 6 Talkback`. La plantilla "Banda con consola" ya trae el canal con sus instrumentos, sin columna Instrumento aparte (los grupos viejos la conservan).
- **Los números de canal repetidos no se descartan**: se conservan y aparece el aviso "El canal 5 está asignado dos veces".
- **Aviso de correo mal escrito** al cargar un integrante: si el dominio parece un error (`gmial.com`, `gmail.con`, `hotmial.com`) sale "¿Quisiste decir…?" con **Corregir**; si se vuelve a tocar Guardar, se respeta lo escrito. (La invitación por WhatsApp que se probó se sacó a pedido del dueño.)
- **La sesión ya no parece cerrarse sola**: la app esperaba mal a que Firebase restaurara la cuenta al abrir; en celulares lentos (por ejemplo un Moto E22) caía en la bienvenida, y con una sala guardada podía entrar como anónimo pisando la cuenta. Ahora espera el primer aviso de Firebase (hasta 8 s) antes de decidir; el menú de inicio se rehace solo cuando la sesión termina de restaurarse. No se pudo probar en el celular que lo reportó.
- Textos nuevos en los 5 idiomas; 296 pruebas pasan.

### Botones del inicio personalizables (parte de la 1.3.1)

### Botones del inicio personalizables (Pro, 20-nov-2026)
- **Mantené apretado un botón del inicio y arrastralo al menú ☰** (Mis salas, Cronograma, Mis frases, Mi repertorio, Mis secuencias, Acceso sonidista). En el menú, sección "Tus accesos", se reordenan arrastrando y se abren con un toque. Es una función **Pro**: sin Pro, mantener apretado avisa con un botón al Plan Pro.
- **Nueva pantalla "Pantalla de inicio"** (Configuración): listas "En el inicio" y "En el menú", flechas para mover cada botón, reordenar y **"Volver todo a como venía"**. Reemplaza al interruptor viejo de mostrar frases, repertorio y secuencias en el inicio (quien lo había apagado conserva ese resultado).
- **Se guarda en la cuenta** (`usuarios/{uid}.accesosMenu`, sin cambios en las reglas) y en el celular; al cerrar sesión se limpia lo local. Aviso la primera vez (después de la guía de bienvenida). Textos en los 5 idiomas y pruebas de pantalla (291 en total).
- **Probado en un Redmi con Firebase real**: arrastrar al menú, reordenar dentro del menú, abrir un acceso, mover con flechas y restaurar. Sin comprobar: el aviso de primera vez y la sincronización entre dos celulares.

## [1.3.0] — publicada en la prueba cerrada (19-nov-2026)

_Versión 1.3.0 (código 5). Trae el **Cronograma de grupos**, la **guía de bienvenida en tarjetas** y el borrado automático de fechas viejas. **Aprobada por Google y publicada en la prueba cerrada el 19-nov-2026 a las 18:53**; tag `v1.3.0` sobre el commit `ea54708` (el del AAB subido). Todavía no está en producción ni en la web (la web sigue en la 1.2.1). El borrado de fechas del Worker ya está activo._

### Cronograma de grupos, etapa 1 (18 al 19-nov-2026, sin publicar; irá en la 1.3)
- **Nuevo "Cronograma" en el inicio** (con cuenta): reemplaza el PDF mensual del líder. Crear grupos desde una plantilla (banda con consola, iglesia, equipo simple, en blanco), cargar integrantes con su Gmail y armar las fechas del mes. Quien inicia sesión con un Gmail cargado ve el grupo sin hacer nada; ve **"Todo el mes"** o **"Solo lo mío"** (sus días y con quién comparte).
- **Columnas 100 % personalizables** (persona, canal, sí/no, texto, número, hora, lista), cada una visible para todos o solo para editores; tipos de reunión y aviso fijo arriba del mes. Avisos (no bloquean) por persona o canal repetido y fila sin persona.
- **Un líder y editores a elección**: el líder puede dar permiso de edición a integrantes con correo; se identifican por correo verificado. Las columnas "solo editores" se guardan en un documento aparte que solo ellos pueden leer.
- **Reglas de Firestore nuevas, ya publicadas (19-nov)**; 107 pruebas de reglas (14 de grupos) y 28 de lógica pura. Al eliminar la cuenta se borran los grupos propios y se sale de los demás. Textos en los 5 idiomas.
- **Probado en un Redmi con Firebase real**, incluso con dos cuentas (líder e integrante/editora). Arreglos encontrados al probar: el listado quedaba vacío tras crear un grupo, los diálogos mostraban un error rojo al cerrarse (controladores soltados antes de tiempo), la etiqueta del correo se cortaba y la nota privada llegaba **vacía** al editor (y guardar la borraba). Después se probaron también, con Firebase real: **copiar de otra fecha**, **repetir cada semana** y **"Solo lo mío" en días sin la persona** (solo muestra los días de quien tiene su correo cargado). Sin hacer: importar el PDF de un cronograma y las notificaciones.
- **Copiar de otra fecha** (al crear una fecha): elegís un mes y una fecha, y trae sus filas, el tipo, la nota y los valores de las columnas privadas. **Repetir cada semana**: crea una fecha por semana, de 1 a 12 semanas más, cada una con sus propias filas. Las dos aparecen solo al crear, no al editar. Textos en los 5 idiomas, con singular y plural ("1 persona") y 6 pruebas nuevas.
- **Guía de bienvenida en tarjetas deslizables**: pasó de un cuadro de texto con tres pasos a cuatro tarjetas con ícono y puntitos (qué es la app, si sos músico, si sos sonidista, repertorio y grupo), con Saltar / Siguiente / Entendido. Se muestra sola la primera vez y se vuelve a abrir desde el menú, en "Cómo funciona". Se quitaron las claves viejas `guiaTitulo` y `guiaPaso1-3`. Probada en un Redmi (primera vez, menú, cierre) y con pruebas de pantalla.
- **Las fechas del Cronograma se borran solas a los 4 meses** (decisión del dueño, 19-nov): una tarea del Worker de Cloudflare (`worker/src/limpieza_cronogramas.js`, el día 1 de cada mes junto con la de salas) borra las fechas cuyo día pasó hace `MESES_VIDA_FECHA` (4) meses o más, y su documento de columnas privadas; el grupo, los integrantes y las columnas se quedan. **Activada el 19-nov-2026 (`BORRAR_FECHAS = "true"`, Worker desplegado)**: hoy no hay fechas de más de 4 meses, así que la primera vez que va a borrar algo es cuando alguna cumpla ese plazo (marzo de 2027); la primera corrida es el 1-dic-2026 y no se probó contra el Firestore real, solo con uno de mentira. No se usó la política de vencimiento (TTL) de Firestore porque pide el plan de pago (Blaze): Firebase respondió 403 "billing disabled". La app igual guarda un campo `expira` (fecha + 4 meses) en cada fecha, por si algún día se pasa a Blaze, y muestra en Ajustes "Las fechas se borran solas 4 meses después del día de la reunión". 10 pruebas nuevas del Worker (70 en total), 4 de la app (284) y 1 de reglas (109). La política de privacidad actualizada ya está publicada en Cloudflare.
- **Política de privacidad y Data Safety al día (19-nov)**: la política con los datos del Cronograma está publicada en Cloudflare, y en Play se sumó "Funcionalidad de la aplicación" al correo. Se envió a revisión junto con la prueba cerrada 1.2.1.

## [1.2.1] — en la prueba cerrada (código 4; la 1.2.0, código 3, estuvo en la prueba interna)

_Lo que sigue es de las versiones 1.2.0 y 1.2.1, ya subidas a Play._

### Seguridad y publicación (17-nov-2026)
- Claves de API de Firebase restringidas por aplicación (Android y web), clave de Gemini sin uso eliminada y clave de la cuenta de servicio del Worker rotada.
- Google Play Console: formularios de contenido, seguridad de los datos y ficha (español e inglés) completos; falta la prueba cerrada y la revisión.

### Cambiado
- **La política de privacidad se lee bien en el celular**: la tabla de datos pasaba el ancho de la pantalla; en pantallas de hasta 640 px ahora cada fila es una tarjeta (Dato, Cuándo, Para qué). Publicado en Cloudflare; en pantallas anchas sigue siendo tabla.
- **Política de privacidad dentro de la app** (requisito de Google Play): nuevo ítem "Política de privacidad" en el menú ☰ (con y sin cuenta, en los 5 idiomas) que abre `.../privacidad` en el navegador (`kUrlPoliticaPrivacidad`, paquete `url_launcher`, y `<queries>` https en el manifiesto para Android 11+). **Versión 1.2.1 (código 4)**: el paquete 1.2.0 (3) ya subido a pruebas internas no tiene este enlace. Probado: análisis y 241 pruebas; no se vio en pantalla (hay que subir la 4 a Play).
- **Modo lanzamiento: todo abierto mientras no haya cobro** (decisión del 15-nov-2026, opción A): `kFuncionesProGratisPorAhora = true` en la app; el Worker pasa los topes de PDFs y secuencias a 100000 (el espacio por cuenta sigue en 500 MB); las reglas de Firestore tienen una función `tonoAbierto()` en `true` (cualquier cuenta con sesión cambia el tono). La pantalla Plan Pro avisa "Gratis durante el lanzamiento" y los botones de inicio ya no se ven apagados. **Aplicado el 15-nov-2026: reglas publicadas, Worker desplegado, `main` y web de Cloudflare actualizados.** Para volver atrás: la constante en `false`, `tonoAbierto()` en `false` (y publicar las reglas) y `LIMITE_*` en 4 y 3. 77 pruebas de reglas pasan con el interruptor en `true` y en `false`; la ficha de Play Store cambió a "Gratis durante el lanzamiento".
- **Setlist: el título del tema ya no se parte letra por letra**: con la nota de sonido había tres íconos a la derecha y el cartel PRÓXIMO al lado del título, y a títulos cortos como "voy cantando" les quedaba un ancho de una letra. Ahora el título va en un Wrap (el cartel baja si no entra) y los íconos son más compactos.
- **Pedidos: selector Más / Menos y menos botones**: arriba de las frases rápidas hay dos botones grandes "Más" (celeste) y "Menos" (naranja) y una fila de 10 fuentes (Volumen, Retorno, Voz, Guitarra, Teclado, Bajo, Batería, Pista, Click, Reverb): un toque manda "Más voz" o "Menos retorno" según el selector, que **vuelve solo a "Más" después de enviar un pedido** (para no mandar un "Menos" sin querer). Reemplaza a los pares de frases "Más X" / "Menos X". Las frases por defecto (invitados y cuentas nuevas) pasan a ser 5 avisos: No me escucho, Hay acople, Hay un zumbido, Micrófono sin sonido y Listo. Las frases que cada cuenta ya tiene guardadas no cambian y se siguen pudiendo agregar, editar y borrar. Textos en los 5 idiomas, pruebas del selector.
- **Tono de las secuencias, claro en semitonos**: el control ya subía y bajaba de a 1 semitono (factor 2^(n/12), probado); ahora el panel dice "TONO (SEMITONOS)" en los 5 idiomas y el resumen del renglón muestra "+2 semitonos" en vez de "Tono +2", que se leía como tonos enteros.
- **Tono, tempo y volumen también en Mis secuencias**: cada secuencia de la biblioteca tiene el mismo botón de ajustes que en la sala (el ícono de controles), con el mismo panel de tono (solo Pro), tempo y volumen. Lo que ajustes se guarda en la biblioteca, se ve en el renglón ("Tono +2 · Tempo 95%") y se usa al reproducirla ahí; no viaja a las salas. El panel pasó a ser una función compartida (`mostrarAjustesSecuencia`), así que la sala y la biblioteca usan el mismo código. Sin probar en pantalla (el celular estaba desconectado): hay que revisar que el panel de la sala siga igual.
- **Política de privacidad publicada** (`frontend/web/privacidad.html`) a nombre de Esteban Castelani, con los datos reales de la app, en `/privacidad` de la web de Cloudflare; la página de eliminar cuenta queda en `/eliminar-cuenta`. Son las dos direcciones que pide Play Console.
- **Eliminar todas las secuencias de una vez**: en Mis secuencias, menú de la barra de arriba, "Eliminar todas mis secuencias" (en rojo) con confirmación; borra los audios y los datos de a 100 y avisa cuántas eliminó. Corta el audio que esté sonando. Igual que el del repertorio; no se pudo ver en pantalla (el celular se desconectó). Textos en los 5 idiomas.
- **Eliminar todo el repertorio de una vez**: en Mi repertorio, menú de importar y exportar, nueva opción "Eliminar todo el repertorio" (en rojo) con un cuadro de confirmación ("Se borran también los archivos PDF. No se puede deshacer"). Borra los archivos y los documentos de a 100 y avisa cuántas eliminó. Probado en un Redmi hasta el cuadro de confirmación (cancelando); el borrado en sí no se probó con datos reales. Textos en los 5 idiomas.
- **Los enlaces y el QR de invitación apuntan a la web de Cloudflare** (`kUrlWeb`): `https://sound-check-pro-web.sound-check-pro-archivos.workers.dev/`. Los enlaces viejos de GitHub Pages siguen abriendo la app mientras el repositorio sea público. OPERACION.md explica cómo publicar en Cloudflare.
- **Notas de sonido por tema**: cada tema del setlist puede llevar una nota de hasta 300 caracteres ("subir la guitarra en el solo"), que edita cualquiera de la sala desde el ícono de nota en la lista. La consola del sonidista muestra arriba de Pedidos una tarjeta con el tema actual (el primero sin tocar, incluido uno en pausa), su nota y el siguiente, en vivo al tachar temas, y suena la alerta suave al pasar a un tema con nota (según la configuración de cada uno). No requiere cambiar reglas de Firestore (el campo no está restringido); se podría sumar el tope de 300 en las reglas. Probado en un Redmi con una sala de prueba (ya limpia). 3 pruebas nuevas (233 en total). `simulador/temas_prueba.mjs` crea y avanza temas de prueba.
- **Escáner de QR dentro de la app (Android)**: en "Unirme a sala" hay un botón "Escanear QR" que abre la cámara, lee el QR de una sala (o el código suelto) y carga el código. Pide el permiso de cámara solo al usarlo (no es obligatoria). No aparece en la web (ahí se escanea con la cámara del celular). Usa `mobile_scanner` y suma unos 15 MB al APK. Probado en un Redmi leyendo un QR de la pantalla de la PC. Textos en los 5 idiomas y pruebas del lector de códigos (230 en total).
- **El QR de la sala se encuentra: botón en la creación, en la consola del sonidista y en el músico**: al crear la sala hay un botón de QR junto a compartir y copiar; la consola del sonidista tiene "Compartir sala" en el menú de los tres puntos y el título abre el mismo cuadro; en la pantalla del músico el ícono junto al código ahora es un QR. Probado en un Redmi.
- **Web en Cloudflare (en paralelo a GitHub Pages)**: carpeta `web-hosting/` con la configuración para servir la web desde Cloudflare (Workers con assets) en `https://sound-check-pro-web.sound-check-pro-archivos.workers.dev`, con encabezados de seguridad (`frontend/web/_headers`: X-Frame-Options, frame-ancestors, nosniff, Referrer-Policy, Permissions-Policy, HSTS). El servidor de archivos ya permite ese origen. GitHub Pages sigue publicando hasta que el repositorio pase a privado. Falta autorizar el dominio nuevo en Firebase para iniciar sesión con Google.
- **Android: build de release ofuscado y reducido**: R8 con reducción de código y recursos (`proguard-rules.pro`) y compilación con `--obfuscate --split-debug-info` (comando en PLAY_STORE.md). El APK pasó de 70,8 a 64,9 MB; los nombres de las clases de Dart ya no se leen en el binario. Probado en un Redmi: abre sin errores. `.gitignore` raíz reforzado (claves, .env, cuentas de servicio, exportaciones de usuarios, build).
- **Mis salas quita solas las salas borradas por inactividad**: si una sala del historial lleva 180 días o más sin abrirse y ya está vacía, al tocarla la app la saca de la lista y avisa "Esa sala ya no existe" en vez de entrar a una sala vacía. Ante cualquier duda (sin red, error) entra normalmente. Textos en los 5 idiomas, 2 pruebas nuevas (227 en total).
- **Limpieza de salas abandonadas (solo lista por ahora)**: el día 1 de cada mes el Worker busca salas sin actividad (pedidos, setlist, secuencias o conexiones) hace 180 días y, con `BORRAR_SALAS="true"`, las borra enteras. Con `"false"` (hoy) solo registra cuáles borraría. Las salas sin datos medibles no se tocan. 60 pruebas del Worker pasan; falta verificarla contra Firestore real.
- **Mis salas ya no está bloqueada para cuentas gratis**: antes mostraba solo un aviso de función Pro. Ahora una cuenta gratis ve sus últimas 2 salas (`kMaxSalasGratis`); con Pro, todas (hasta 100). Las demás quedan guardadas y vuelven con Pro. Pantalla Plan Pro actualizada. Textos en los 5 idiomas.
- **Limpieza automática de invitados**: el Worker tiene un cron (días 1, 11 y 21 de cada mes) que borra las cuentas anónimas sin entrar hace 90 días y suelta sus archivos si los tuvieran; nunca toca cuentas con mail o Google. No usa Firestore. Queda en modo "solo listar" (`BORRAR_ANONIMOS="false"`) y necesita el secreto `GOOGLE_SERVICE_ACCOUNT`. Las salas no se borran: no pertenecen a ninguna cuenta. 52 pruebas del Worker pasan.
- **Mi repertorio y Mis secuencias se ven apagados con candado en cuentas gratis**: en la pantalla de inicio y en el menú ☰ los dos botones aparecen atenuados y con un candado que lleva a Plan Pro. Siguen siendo tocables (abren su pantalla con el cupo gratis de 4 PDFs y 3 pistas). Con Pro o Pro gratis se ven normales.
- **El botón de volver al PDF ya no se tapa**: en la pantalla de Pedidos los avisos ("Atendido: Volumen al 2") se ponían encima del botón que vuelve al PDF o cifrado y se perdían toques mientras estaban visibles. Ahora es el botón flotante del Scaffold de la sala y los avisos se acomodan arriba. Probado en un Galaxy J7: 8 ciclos seguidos ir y volver sin fallos, con el aviso de sin conexión y con avisos de atendido en pantalla.
- **Subir PDF o secuencia con la cuota de Firestore agotada**: si no se podía contar lo que ya subiste (sin red, cuota agotada), el botón de subir no hacía nada y no avisaba; ahora deja seguir y decide el servidor, que aplica el mismo límite.
- **Simulador**: `SALA=CODIGO` suma carga a una sala real con celulares de verdad, y `contar_sala.mjs` cuenta los pedidos por autor para verificar una prueba.
- **Arreglo en las reglas del tono**: con las reglas anteriores, una cuenta sin Pro no podía cambiar el tempo ni el volumen de una secuencia de la sala (Firestore rechazaba la escritura), porque tomaba como cambio de tono el campo `semitonos: 0` recién agregado. Ahora se compara el valor (`get('semitonos', 0)`) y lo mismo para `transposicion`. Ya desplegado; 4 pruebas nuevas del emulador. Encontrado probando con un Galaxy J7 (Android 8.1) con una cuenta gratuita.
- **Letra grande (accesibilidad)**: los botones de frases ya no cortan las palabras largas ("coordinador") cuando el tamaño de letra del teléfono está al 150 %; la guía de bienvenida ya no promete cambiar el tono sin Pro. Probado en un Samsung A04.
- **Pantallas anchas (tablet horizontal, notebook, netbook, monitor)**: en las salas, con 1000 px o más de ancho, el sonidista ve Pedidos a la izquierda y Historial, Setlist y Secuencias a la derecha, y el músico ve sus frases y pedidos a la izquierda y el setlist y las secuencias a la derecha; las salas usan hasta 1600 px de ancho y al salir vuelve la columna normal de 720 px (antes 840). Entre 800 y 1000 px, la pantalla del músico pone las frases al costado del texto y los pedidos. **Arreglo:** en una ventana ancha (monitor de 1366 px o más) el inicio y los formularios quedaban sin lugar (el título se veía en vertical y faltaban los botones) porque el margen se calculaba con el ancho de la ventana y no el de la columna. Probado en la web a 1366×768, 1024×600 y 768×1024.
- **El tono es solo para Pro** (cifrados y secuencias): una cuenta sin Pro no puede subir ni bajar el tono, ni siquiera para sí misma; ve el tono que puso quien sí tiene Pro y un candado que lleva al Plan Pro. Lo que cambia quien tiene Pro lo ven y escuchan todos en la sala. El tempo y el volumen de las secuencias siguen libres. Lo hacen valer las reglas de Firestore (`esProUsuario()`: `esPro` en el perfil o mail verificado en Pro gratis), no solo la app; `firestore.rules` y `firestore.rules.propuesta` actualizadas con 6 pruebas nuevas en cada una. **Las reglas todavía no están desplegadas.**
- **Salir de una sala entrando desde Mis salas**: ahora vuelve a la lista de Mis salas (con el inicio debajo) para elegir la sala correcta, en vez de mandar al inicio. Aplica a la pantalla de músico y a la del sonidista; si se entra de otra forma, sigue yendo al inicio.
- **Pantalla de pedidos del músico ajustable**: una barrita sobre "Mis últimos pedidos" se arrastra hacia abajo o arriba para dar más lugar a las frases o a los pedidos hechos (mínimo 20 %, máximo 85 % para las frases). Se guarda en el dispositivo. Probado en un Redmi 15C. En horizontal no cambia.
- **Cupo de la versión gratis** (reemplaza lo anterior de Mi repertorio y Mis secuencias apagados): una cuenta sin Pro puede tener hasta 4 PDFs y 3 secuencias (`kMaxPdfsGratis`, `kMaxSecuenciasGratis`). Mi repertorio y Mis secuencias vuelven a verse normales en el inicio. Si una cuenta deja de ser Pro con más archivos, **no se borra nada**: solo se usan los más viejos hasta el cupo; el resto se ve con un candado (se puede eliminar para liberar lugar) y, en los selectores de la sala, también. Si vuelve a ser Pro, vuelve todo. Subir de a varios recorta a lo que entra y avisa. El Worker aplica el mismo límite (`LIMITE_PDFS_GRATIS`, `LIMITE_SECUENCIAS_GRATIS`; error 402) comprobando Pro con el token de la persona, así que el celular no lo puede saltear. Textos en 5 idiomas; Plan Pro actualizado; 4 pruebas nuevas en la app y 5 en el Worker. **Pendiente:** desplegar el Worker y probar en un dispositivo. Los 500 MB de espacio normal ya no hacen falta (el cupo limita a ~110 MB): se puede bajar `CUOTA_GRATIS_MB`.
- **Pro y gratis ya se distinguen**: `kFuncionesProGratisPorAhora` pasa a `false`. Mi repertorio, Mis secuencias y el interruptor de la pantalla de inicio quedan solo para quien tiene Pro (`esPro` o mail en Pro gratis); el resto los ve apagados con el candado, que lleva al Plan Pro. Lo ya guardado por cuentas gratuitas no se borra. Todavía no se bloquea subir o bajar el tono (B-45). **Antes de publicar en main:** cargar en Pro gratis tu mail y el de quienes ya lo usan.
- **Más espacio con Pro**: el servidor de archivos (Worker) da 2 GB por cuenta a quien tiene Pro (`esPro` o mail en Pro gratis) y mantiene el espacio normal (500 MB hoy; se baja a 100 cuando Pro se cobre, con `CUOTA_GRATIS_MB` en `worker/wrangler.toml`, sin borrar nada). El Worker lo comprueba en Firestore con el propio token de la persona, sin claves nuevas, y solo cuando lo que sube no entra en el espacio normal. La app avisa con el tope correcto y la pantalla Plan Pro lo menciona. 3 pruebas del Worker y 3 de la comprobación nuevas. **El Worker todavía no está desplegado con este cambio** (`cd worker && npx wrangler deploy`).
- **Lista de mails con Pro gratis** (menú ⋮ → Pro gratis, solo para administradores): se agregan y quitan mails; quien entra con ese mail verificado tiene Pro sin pagar. Los administradores son las cuentas con un documento `admins/{uid}` creado a mano en la consola de Firebase. Reglas nuevas para `pro_gratis` y `admins` ya publicadas (cada persona solo lee el documento de su propio mail); 5 pruebas nuevas en `rules-tests/`. Sin probar la pantalla en un dispositivo.
- **Caché local también fuera del setlist**: un PDF que se abre desde Mi repertorio o desde el buscador (y no estaba guardado) se baja una vez al celular o navegador y las próximas veces se abre de ahí; una pista que suena por red (Mis secuencias, etc.) se guarda en segundo plano para la próxima. Respeta los topes ya existentes (100 PDF / 80 MB, pistas guardadas), que borran lo más viejo. Así se gasta menos de los 100.000 pedidos diarios del Worker. Sin probar todavía en el celular.
- **Historial de la sala con tope**: ahora lee solo los últimos 200 pedidos atendidos (antes todos, y cada pedido atendido nuevo hacía releer todo el historial). Usa un índice que ya existía en Firestore; `firestore.indexes.json` quedó sincronizado con el proyecto y `firebase.json` lo referencia. Sin probar todavía en un celular o en la web con una sala real.
- **Menos lecturas de Firestore en las salas**: el aviso de "sin conexión" ya no escucha el último pedido de la sala (que le costaba una lectura a cada músico por cada pedido nuevo) sino el documento de presencia propio, que casi nunca cambia. Verificado con el simulador (carpeta `simulador/`): 20 dispositivos, cortes de red de 15 s, 378 pedidos entregados al 100 %. Sin probar todavía el aviso en el celular.
- **Dónde ver Mis frases, Mi repertorio y Mis secuencias** (Configuración → Pantalla de inicio): quien tiene la versión Pro puede apagar un interruptor para sacarlos de la pantalla de inicio y dejarlos solo en el menú de arriba a la derecha; la elección se guarda en el dispositivo. Quien no tiene Pro no puede usar el interruptor (aparece bloqueado) y los ve siempre en el inicio, para que vea lo que se pierde; esto no depende de `kFuncionesProGratisPorAhora`. Probado en un Redmi 15C.
- **Pantalla "Plan Pro"** (menú ⋮ → Plan Pro, o tocando el candado de un botón apagado): explica qué incluye Pro (Mi repertorio, Mis secuencias, y subir y bajar el tono en una sala donde haya alguien con Pro), muestra "Precio: próximamente" y tu plan actual (Pro o gratis). Todavía no cobra ni lleva ningún enlace de pago. Los textos están en los 5 idiomas.
- **Pantalla de inicio con cuenta**: ahora muestra, en este orden, Crear nueva sala, Unirme a sala, Mis salas, Mis frases, Mi repertorio, Mis secuencias y Acceso sonidista (Mis frases es gratis). "Mi repertorio" y "Mis secuencias" se ven apagados y con un candado (que dice "Solo app paga" al mantenerlo apretado) para quien no tiene la app paga (`esPro`); siguen usables mientras `kFuncionesProGratisPorAhora` sea `true`. El menú ⋮ conserva los mismos accesos. Sin probar en pantalla (celular desconectado).
- **Se quitaron Supabase y Firebase Storage del código** (13-nov-2026): la app ya no los usa ni los lleva como dependencias (`supabase_flutter`, `firebase_storage`). Los archivos van siempre a Cloudflare, cuya dirección ahora viene incluida en la app (no hace falta `--dart-define`). Un archivo viejo de Supabase o Firebase ya no se baja ni se borra: solo queda su fila. Versión 1.2.0+3. Compila (APK de publicación de 70,4 MB), 214 pruebas en verde; **no se probó en el celular después de este cambio**.
- **Se vació el bucket de Supabase** (13-nov-2026, decisión del dueño, único usuario): se borraron todos los PDF y audios viejos. Las canciones y secuencias que ya estaban en las listas conservan su título, tonalidad y texto de cifrado (el visor de cifrados y la transposición siguen andando), pero su PDF o audio original ya no abre; hay que volver a subirlo a Cloudflare. El código todavía puede leer de Supabase por si apareciera una URL vieja.

### Agregado
- **Servidor de archivos de Cloudflare desplegado** (13-nov-2026): R2 activado, bucket y base D1 creados y el Worker en `https://sound-check-pro-archivos.sound-check-pro-archivos.workers.dev`. Una versión de la app compilada con `--dart-define=R2_WORKER_URL=<esa dirección>` sube, baja y borra por ahí (probado en un Redmi 15C: subida con compresión, descarga con `Range`, borrado). La web publicada ya compila con esa opción (probada: PDF y audio suben, abren y se borran de Cloudflare); las compilaciones de Android de publicación hay que hacerlas con ella.
- **Las secuencias se comprimen solas en Android** (`PLAN_COSTOS.md`, Fase 2): al subir un audio (WAV, FLAC, M4A, OGG o un MP3 de más de 192 kbps) el celular lo pasa a AAC de 128 kbps (`.m4a`) con el codificador del sistema, mostrando "Comprimiendo audio 40 %". Un MP3 de hasta 192 kbps o un audio con pérdidas que ya es liviano se sube tal cual. Ya se pueden elegir archivos de hasta 200 MB (antes se rechazaba todo lo que pasara de 30 MB) y lo que se sube nunca pasa de 30 MB; el selector ya no carga el archivo entero en memoria. Probado en un Redmi 15C con un WAV de 58,1 MB: quedó en 5,3 MB (−91 %) en unos 45 segundos con la subida, y suena (5:45, decodificado como AAC). **Falta oír la calidad, probar WAV de 24 bits y reproducirlo en la web.** Si Android no puede leer el audio, la app lo dice ("probá con un MP3 o un WAV de 16 bits").
- **Cambio de tono de las secuencias en Android**: los botones − / + de "Ajustes de la pista" ahora funcionan también en Android (±12 semitonos), con el tempo y el volumen independientes, como en la web. Mientras el tono es el original suena el reproductor de siempre (arranque casi instantáneo); al pedir otro tono pasa a un segundo reproductor (`just_audio`) en el mismo punto de la pista, que tarda un poco más en abrir el archivo. Si otra persona de la sala cambia el tono de una pista que está sonando, también se pasa solo. Probado en un Redmi 15C: el cambio con la pista sonando sigue en el mismo punto, el tempo al 150 % avanza 1,5 veces más rápido, pausa, reanudar y detener andan y una pista sin tono vuelve al arranque instantáneo. **Falta confirmar de oído que el tono suena distinto.**
- **Pruebas de las reglas de seguridad con el emulador** (`rules-tests/`, 51 pruebas): comprueban las reglas publicadas y una propuesta con validación de los pedidos (`firestore.rules.propuesta`, **sin publicar**; `firestore.rules` no se tocó). Encontraron que la propuesta de `OPERACION.md` rompía "Deshacer" en un pedido ya visto.
- **Recibir un PDF o un cifrado desde otra app (Android)**: en WhatsApp, Archivos o el navegador, "Compartir → Sound Check Pro" abre "Mi repertorio" con el archivo listo para subir (PDF tal cual; archivos de texto con acordes se convierten en PDF). Soporta varios archivos y texto suelto, hasta 12 MB cada uno (uno más grande o ilegible muestra el aviso "No se pudo leer … o pesa más de 12 MB"). Funciona con la app cerrada o abierta (`MainActivity.kt`, canal `soundcheckpro/compartir`). Probado en un Redmi 15C compartiendo un PDF desde la app de archivos del sistema y texto con la app abierta y cerrada.
- **Compartir una sala con QR y enlace**: tocar el encabezado de la sala (código y nombre) abre un diálogo con el código QR, el código en grande y los botones Copiar y Compartir (el enlace abre la web ya con la sala).
- **Revisor de acordes al subir un PDF**: si el cifrado tiene acordes mal escritos ("am" en minúscula, "H" alemana por Si, "c♯m" con símbolos), el diálogo "Nueva canción" ofrece corregirlos con una casilla ("Corregir acordes"); es conservador: solo mira líneas que son casi todas acordes y nunca toca la letra.
- **Importar y exportar canciones**: en "Mi repertorio", menú ⋮: *Importar* lee ChordPro (`.cho`, `.crd`, `.chopro`, `.pro`), texto con los acordes arriba de la letra y la copia de respaldo (`.json`); *Exportar ChordPro* y *Exportar copia de respaldo* comparten todo el repertorio. Lo importado se convierte en PDF con su cifrado, título y tonalidad.
- **Desplazamiento automático del PDF y del cifrado**, con velocidad lenta, normal o rápida (botón ▶ en la barra del visor), y **pedal Bluetooth o teclado** en ambos visores: Av Pág, ↓ o espacio bajan casi una pantalla; Re Pág o ↑ suben; → y ← pasan al tema siguiente o anterior del setlist (los pedales Bluetooth suelen mandar estas teclas).
- **Primera vez guiada y pantallas vacías con ayuda**: al ingresar por primera vez aparece una guía de tres pasos (crear sala, mandar pedidos, subir PDF; se reabre desde el menú → "Cómo funciona"); "Mi repertorio", el setlist y "Mis salas" vacíos muestran qué hacer y un botón directo en vez de una lista en blanco.
- **Web instalable (iPhone y Android)**: manifiesto y metadatos de aplicación (nombre, íconos, colores, pantalla completa), pantalla de carga mientras arranca y, en la web, menú → "Instalar en el celular" con las instrucciones para cada sistema.
- **Registro de fallas (Crashlytics)**: las caídas y los errores no controlados en Android e iOS se informan a la consola de Firebase para poder corregirlos en celulares que no son el propio. Se apaga en modo debug y en la web. Ver `PLAY_STORE.md` (declaración de datos) y la política de privacidad.
- **Una sola copia de cada archivo idéntico** (`PLAN_COSTOS.md` §10, sin desplegar): el servidor de Cloudflare (`worker/`) guarda los archivos por su huella SHA-256 (calculada por él) y una base D1 anota qué cuentas usan cada copia, que se borra recién cuando no la usa nadie. Al subir, la app primero intenta enlazarse a una copia existente con una prueba de posesión (huella de 4 trozos al azar), sin volver a subirla; si no existe, sube normal. Cada cuenta paga en su cuota el tamaño completo. No cambia nada de lo que se ve; solo rige si la app se compila con `R2_WORKER_URL`.
- **Huella de cada archivo** (preparación para no guardar duplicados, `PLAN_COSTOS.md` §10): al subir un PDF o una secuencia se guarda su huella SHA-256 (`sha256`) en sus datos de Firestore. Todavía no se usa para nada más: sirve para medir cuántos archivos se repiten cuando haya usuarios. No cambia nada de lo que se ve.
- **Archivos más baratos de guardar y bajar** (`PLAN_COSTOS.md`, Fases 0 a 3): tope de **5 MB por PDF** y de **30 MB por audio**, con aviso claro antes de subir; espacio máximo de **500 MB por cuenta** (se guarda el tamaño de cada archivo); en la web todo audio que no sea ya un MP3 de hasta **192 kbps** se convierte a MP3 de hasta 192 kbps (sin inflar los que ya pesaban menos); topes en todas las escuchas en vivo de Firestore; y la caché de PDF y pistas pasó a la carpeta de datos de la app (Android ya no la vacía) con más retención (100 PDF y 30 pistas; en la web 100 PDF y 20 pistas). Los celulares vuelven a bajar sus archivos una sola vez.
- **Servidor de archivos de Cloudflare R2** (carpeta `worker/`, sin desplegar): sube, borra y baja con el token de Firebase, aplica los mismos topes y la cuota en el servidor y no cobra por descarga. La app lo usa solo si se compila con `--dart-define=R2_WORKER_URL=...`; si no, sigue en Supabase. Cada documento guarda su `storageProvider` (`cloudflare_r2`, `supabase` o `firebase`) y los tres conviven.
- **Botón flotante para ir a Pedidos y volver al PDF/cifrado** (prueba de diseño): un botón chico y translúcido (⇈) abajo a la derecha del visor lleva a la pestaña Pedidos, y en Pedidos aparece otro (⇊) que vuelve a la última canción abierta. Sirve también en PDF largos, donde deslizar hacia arriba solo hace scroll. Los gestos de deslizar siguen funcionando. Al volver, el visor recuerda el **zoom y la posición exacta** (PDF: zoom y desplazamiento; cifrado: desplazamiento vertical y horizontal).
- **Aviso de respuesta de la consola**: cuando el sonidista responde o marca como atendido un pedido mío, el celular vibra, suena (según Configuración → Alertas) y aparece un cartel "Consola: …" o "Atendido: …" en cualquier pantalla de la sala, incluso mirando un PDF o un cifrado.
- **Buscador por título** en "Mi repertorio", en "Desde mi biblioteca" y en "Buscar en bibliotecas de la sala" (RQ-33): encuentra el texto en cualquier parte del título, sin importar mayúsculas ni tildes, con varias palabras en cualquier orden; el mismo campo filtra por tonalidad si escribís "Dm". Filtra en vivo sobre la lista ya cargada (sin consultas nuevas), resalta lo coincidente, muestra "N canciones" y, si no hay resultados, "No se encontraron canciones con “xxx”" con botón **Borrar búsqueda**.
- **Subir varios PDF juntos a "Mi repertorio"**: se eligen todos de una vez y se confirman de a uno ("2 de 5", título y tonalidad sugeridos y editables) con **Aceptar y subir / Omitir este / Cancelar todos**; si una subida falla se puede reintentar u omitir sin perder el resto, y al final aparece un resumen ("3 subidos, 1 omitido").
- **La web también funciona sin conexión** (RQ-31): los PDF del setlist y las secuencias de la sala se guardan en el navegador (Cache Storage), con el aviso "Sin conexión: X de Y temas listos"; el setlist y los cifrados quedan guardados por Firestore. Ya no es solo de Android.
- Al subir un PDF a "Mi repertorio", el título se completa solo con el nombre del archivo (sin la extensión) y la **tonalidad se sugiere** a partir del cifrado (`DetectorTonalidad`): primero la que declara el texto ("Tono: G", "(Dm)" en el título) y, si no, la que mejor encaja con los acordes. Si no está segura, la deja vacía. Ambos campos se pueden cambiar antes de guardar.
- **Uso en vivo** (RQ-30): *Alertas de pedidos* configurables (sonido, volumen, vibración, destello rojo en urgentes; Configuración → Alertas de pedidos y menú ⋮ del sonidista); *respuestas rápidas* de un toque para el sonidista; el músico ve si su pedido fue *enviado, visto o atendido*; *modo show* (candado en la barra del músico y menú ⋮ del sonidista); y los *PDF del setlist se guardan en el celular* para abrirse sin conexión, con el aviso "Sin conexión: X de Y temas listos".
- El logo de las pantallas de ingreso y de inicio de sesión ahora es el mismo dibujo del ícono (barras de sonido) en vez del conector genérico.
- Ícono propio de la app (barras de sonido, degradé cian a violeta) para Android (adaptable), web y favicon. Se regenera con `tool/icono.ps1` y `dart run flutter_launcher_icons`.
- Android: las secuencias de la sala se guardan en el celular apenas aparecen en la lista. Empiezan a sonar casi al instante al tocar "play" (0,2 a 0,9 s medidos, antes 1 a 13 s) y siguen sonando sin conexión. Guarda hasta 12 pistas.

### Agregado
- **Eliminar mi cuenta** (menú → Configuración): borra el perfil, las frases, el repertorio y las secuencias con sus archivos, el historial de salas y la cuenta de acceso, tras volver a confirmar la identidad (contraseña o Google) y una confirmación final. Reglas publicadas y borrado probado. Página web de pedido de eliminación: `eliminar-cuenta.html`.

### Cambiado
- Android: el identificador de la app pasa a `com.soundcheckpro.app` (antes `com.soundcheckpro.appsonido_frontend`) para publicar en Google Play. Requiere agregar la app en Firebase y un `google-services.json` nuevo (ver `PLAY_STORE.md` §2).

### Corregido
- Subir un PDF: el diálogo "Nueva canción" soltaba sus controladores de texto mientras todavía se estaba cerrando; en la web (modo desarrollo) eso dejaba la pantalla roja con "Assertion failed … _dependents.isEmpty" al tocar el buscador justo después de subir. Ahora se sueltan después de la animación (DF-26).
- Secuencias en Android: la primera pista tardaba en arrancar. Las pistas de la sala solo se empezaban a bajar al abrir la pestaña Secuencias y de a una; si tocabas play antes de que terminara, sonaba por internet (lento). Ahora se bajan apenas entrás a la sala (de a tres a la vez), la persona que sube la secuencia ya la deja guardada en su celular, y cada pista guardada queda abierta y preparada en un reproductor: al tocar play arranca en 40 a 80 ms (antes 70 a 400 ms con la pista ya guardada, y varios segundos si no lo estaba) (DF-25).
- Sala (músico): el campo "Escribir pedido personalizado" no abría el teclado en celulares comunes: al abrirse el teclado la pantalla se achicaba, el diseño cambiaba al de horizontal, se recreaba el campo y el teclado se cerraba al instante. Ahora el diseño depende del alto de la pantalla y no del espacio libre (DF-24).
- "Desde mi biblioteca": el texto escrito en el buscador se borraba al cerrarse el teclado y los resultados quedaban tapados por el teclado (DF-23).
- Al agregar una canción al setlist de una sala, ya no se abre el teclado solo en "Desde mi biblioteca" ni en "Buscar en bibliotecas de la sala": solo aparece al tocar un campo (DF-22).
- Cifrados: "Grande y fuerte" y otros PDF exportados de editores en línea ya no salen con letras y acordes mezclados; los grupos como "(Am F E)x2" ahora se transponen. Las canciones guardadas se corrigen solas al abrir su cifrado (DF-20, DF-21).
- Sugerencia de tonalidad: cuando el cifrado encaja igual en una tonalidad mayor y en su relativa menor (por ejemplo Mi mayor y Do# menor) se elige la que empieza la canción, en vez de dejar el campo vacío (DF-19).
- Cifrados: los acordes opcionales entre paréntesis, como "(Bb)", ahora se transponen. La sugerencia de tonalidad al subir un PDF ya no confunde un "(Bb)" suelto con la tonalidad (DF-17, DF-18).
- "Mis salas", "Mi repertorio" y "Mis secuencias": ya no muestran "Necesitás iniciar sesión" cuando la sesión está iniciada pero todavía se está restaurando, y el mensaje queda centrado (DF-16).
- Pantallas: las pestañas de la sala se deslizan en pantallas angostas o con letra grande; en horizontal las frases rápidas ya no quedan aplastadas; en tablets los formularios y el contenido se centran con ancho máximo (DF-13, DF-14, DF-15).
- "Mis salas": al quitar una sala aparece un aviso con "Deshacer".
- Código: `flutter analyze` queda sin avisos (se reemplazó `withOpacity` en desuso y se agregaron controles de pantalla activa antes de navegar).
- Android: el manifiesto principal no declaraba el permiso de internet, por lo que una versión de release no podía conectarse a Firebase ni a Supabase.
- Android: el nombre visible de la app era `appsonido_frontend`; ahora es "Sound Check Pro".

- Celulares: el PIN de la sala ya no se parte en dos líneas al crearla; el título de la sala muestra nombre, rol y código completos, y el del panel del sonidista muestra "Consola" y el PIN en dos líneas.

### Cambiado
- Android: la firma de release se lee de `android/key.properties` (si no existe, se usa la clave de depuración solo para pruebas). Ver `PLAY_STORE.md`.

## [1.1.0] — 2026-10-24
Primera versión con número propio: reúne todo lo hecho desde el lanzamiento inicial (la versión `1.0.0+1` nunca se había actualizado).

### Agregado
- Idiomas: español, inglés, portugués, francés e italiano; detección automática del idioma del dispositivo (español si no está soportado) y selector manual.
- Pantalla de bienvenida y estilo "Escenario" (con versión clara); modo claro/oscuro independiente de la paleta.
- Menú hamburguesa con Mis frases, Mi repertorio, Mis secuencias, Configuración (Colores e Idioma) y Cerrar sesión.
- El rol se escribe a mano al crear o unirse a una sala; un rol de sonido entra directo al panel del sonidista (con pregunta si el rol mezcla funciones).
- Transposición de cifrado en notación latina (Do-Re-Mi) y aviso cuando no hay acordes.
- Secuencias: tono, tempo y volumen sincronizados con la sala; se muestra quién hizo el último ajuste.
- Validaciones en línea, mensajes de error entendibles con "Reintentar", "Deshacer" al borrar un pedido y confirmación al salir de la sala.
- Aviso de falta de conexión en la sala y confirmación real del envío de pedidos ("Enviado" solo cuando llegó).
- Enlace para unirse a una sala (`?sala=CÓDIGO`) y botón para compartirlo al crearla.
- Versión visible en Configuración.

### Cambiado
- Tope de 200 pedidos visibles en el panel del sonidista y de 200 caracteres por pedido escrito a mano.
- Textos más grandes en los controles (≥ 14 px).
- Syncfusion PDF actualizado a 28.x (requisito de `flutter_localizations`).
- pdf.js ya no bloquea el arranque de la app.
- El despliegue pasa primero por formato, análisis y pruebas; no se publica si algo falla.

### Corregido
- DF-01…DF-03, DF-05 y DF-07 (ver `DEFECTOS.md`).

## [1.0.0] — lanzamiento inicial
