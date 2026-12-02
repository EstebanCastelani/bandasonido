# Plan de pruebas de la 1.3.2 (antes de subirla)

Objetivo: recorrer **todo lo nuevo** con dos "personas" distintas, en el celular y en la web, y marcar qué anduvo y qué no. No se sube nada a Play ni se publica la web hasta cerrar esta lista.

## 0. Preparación (una sola vez)

| Qué | Cómo | Hecho |
|---|---|---|
| Reglas de Firestore nuevas publicadas | `firebase deploy --only firestore:rules` (proyecto `appbandasonido`). **Necesita tu OK explícito.** Sin esto, "Unirme a sala" dice "ya hay alguien con ese nombre". | ☐ |
| APK de prueba en el celular | `flutter build apk --debug --dart-define=R2_WORKER_URL=https://sound-check-pro-archivos.sound-check-pro-archivos.workers.dev` y se instala desde Descargas (aceptar Play Protect). | ☐ |
| Web de prueba | `flutter build web --release --dart-define=R2_WORKER_URL=…` y servirla en `localhost` (no se publica en Cloudflare). Entra con Firebase real. | ☐ |
| Dos identidades **distintas** | Persona A (tu cuenta, en la web) y Persona B (otra cuenta de Gmail de prueba, en el celular). Deben ser dos correos diferentes. | ☐ |

### Qué se puede probar con "celular + web" y qué no
- **Sí, con dos cuentas distintas (A en la web, B en el celular):** mensajes del sonidista, nombres únicos en la sala, setlist y "próximo" en vivo, cronograma como líder y como integrante, pedidos y respuestas.
- **Sí, con la misma cuenta en los dos:** que el orden de los botones del inicio, las frases y las fuentes se sincronicen entre dispositivos.
- **Con la misma cuenta NO sirve para:** roles (líder/integrante), nombres repetidos en una sala, y "solo para quienes figuran".
- **Una limitación de la web:** no hay cámara para escanear QR ni ciertas funciones de Android (compartir desde otras apps, desplazamiento por pedal Bluetooth).

## 1. Cuentas y entrada (celular, cuenta B)
1. ☐ Abrir la app sin sesión: la pantalla de iniciar sesión tiene **Continuar con Google arriba**, el correo debajo y **no** aparece "Continuar sin cuenta" ni modo invitado.
2. ☐ Entrar con un correo equivocado: el mensaje sugiere "Continuar con Google".
3. ☐ Registrarse con correo y contraseña (cuenta nueva): llega el correo de verificación.
4. ☐ En **Cronograma** sin verificar: aparece el aviso "Verificá tu correo" con *Ya lo verifiqué* y *Reenviar correo*.
5. ☐ Verificar y tocar *Ya lo verifiqué*: la lista carga.
6. ☑ Cerrar la app y abrirla: no pide iniciar sesión de nuevo. (probado también tras reiniciar el celular)

## 2. Inicio y menú ☰ (celular)
1. ☑ El inicio muestra los botones; **no** hay "Acceso sonidista". (probado 2-dic en el Redmi de Valeria)
2. ☐ Mantener apretado un botón del inicio y arrastrarlo **entre otros dos**: queda donde se soltó.
3. ☐ Arrastrarlo al ícono ☰: pasa al menú.
4. ☑ Abrir el menú, mantener apretado un botón de "Tus accesos" y **sacarlo hacia el inicio** (probado: queda justo donde se suelta): el menú se cierra, el arrastre sigue y queda donde se suelta.
5. ☐ Dentro del menú: ordenar arrastrando; la flecha ← lo devuelve al inicio; tocar lo abre.
6. ☑ Configuración → Pantalla de inicio: arrastrar entre las dos listas; "Volver a todo". (probado: ordenar y pasar al menú)
7. ☑ El menú desplegable de Configuración abre (Colores, Idioma, Alertas, Pantalla de inicio, Eliminar cuenta, versión) y cada opción abre su pantalla.
8. ☐ **Misma cuenta en web y celular:** acomodar el inicio en uno y ver que el otro lo copia.
9. ☐ Todas las pantallas muestran **"← Atrás"** y vuelve bien; en pantallas con título largo no se desborda.

## 3. Salas (celular B + web A)
1. ☐ **Crear sala** (A, web): el nombre y el rol vienen precargados y se pueden editar; fichas Sonidista / Músico / Cantante / Otro; "Elegir mi propio código" con un código de 8 caracteres.
2. ☐ **Unirme a sala** (B, celular) con el código: nombre, rol e instrumento precargados.
3. ☐ B intenta entrar con **el mismo nombre** que A: aparece "Ya hay alguien en la sala con el nombre …".
4. ☐ B sale de la sala y vuelve a entrar con su nombre: entra.
5. ☐ Entrar por **QR/enlace sin sesión**: pide registrarse y, al terminar, sigue directo a la sala.
6. ☐ La barra de la sala **no se desborda** (código a la derecha del nombre); el "?" abre la ayuda.
7. ☑ Tarjetas de la primera vez ("¿Qué querés hacer hoy?") aparecen **una sola vez**.

## 4. Pedidos y mensajes (B músico → A sonidista)
1. ☐ Botones **Más / Menos** con las fuentes; frases rápidas; enviar "Más voz" llega al sonidista.
2. ☐ Mis frases → pestaña **Fuentes**: agregar "Violín", renombrar, borrar, **arrastrar para ordenar**, "Restablecer". Pedidos usa el nuevo orden.
3. ☐ Mis frases → pestaña **Frases**: arrastrar para ordenar.
4. ☐ El sonidista (A) toca el botón de mensaje y escribe **a todos** y **a una persona**: B lo recibe.
5. ☐ Pedido urgente (!), respuesta del sonidista, "Mis últimos pedidos".

## 5. Setlist (B y A)
1. ☐ **+ → Desde mi biblioteca**: tildar **varias** canciones y "Agregar (N)".
2. ☐ Las canciones **ya agregadas aparecen apagadas** ("Ya está en el setlist"); la misma en **otro tono** se puede agregar y avisa el tono.
3. ☐ Las nuevas entran como **Pendiente**; la primera, si no había, queda como **Próximo**.
4. ☐ Menú de estado: Próximo / Pendiente / Finalizado. Finalizar el próximo: el cartel **baja solo** al siguiente.
5. ☐ Marcar a mano otro tema como Próximo.
6. ☐ La tarjeta "Tema actual" del sonidista coincide con el cartel de la lista.
7. ☐ Otro dispositivo ve los cambios en vivo.
8. ☐ Cerrar el diálogo **Nota de sonido** no muestra pantalla roja.

## 6. Visor de cifrado y cambio de tono
1. ☐ Abre con **fondo blanco y letras negras**; el botón de colores invertidos lo pasa a negro/blanco y se recuerda.
2. ☐ La barra (en un celular angosto) muestra: Atrás, título, lápiz, invertir; y abajo play, velocidad, −, número, +, reiniciar (y sincronizar en sala). No se corta nada.
3. ☐ Subir y bajar el tono en estas canciones: **Abre mis ojos oh Cristo, Baruj Hashem, Glorioso día, Melodía de unción, Soy nueva criatura, Ven es hora de adorarle, Yahweh se manifestará**. Verificar sobre todo las líneas **"Intro E", "Instrumental D", "Em x2", "//Em D C Am//"**.
4. ☐ **Editor de cifrado** (lápiz): arrastrar un acorde sobre la letra, tocarlo para corregir/borrar, tocar un espacio para agregar, editar la letra, agregar nota/sección, Guardar.
5. ☐ En una **sala**, Guardar pide confirmar "Este cambio lo van a ver todos"; el otro dispositivo lo ve. **Volver al original** deshace.
6. ☐ El sonidista **no** ve el lápiz.
7. ☐ Desplazamiento automático y swipe entre temas siguen andando.

## 7. Mi repertorio
1. ☐ Subir **varios PDFs** a la vez: primero se pregunta por todos (botón **Aceptar**/Omitir) y **después** se suben.
2. ☐ Cancelar a la mitad: se suben solo los ya aceptados.
3. ☐ Buscar por título y tonalidad.

## 8. Cronograma (A líder en la web, B integrante en el celular)
1. ☐ A crea un grupo, agrega a B **con su correo de Gmail** y arma un mes con fechas.
2. ☐ El mes y el año se ven **grandes** arriba.
3. ☐ B ve el grupo y el mes; "Solo lo mío" muestra sus días.
4. ☐ A activa **"Mes solo para quienes figuran"**:
   - ☐ B **figura** en una fecha: ve todo el mes.
   - ☐ Quitar a B de todas las fechas: B ve el mes pero con el candado y el texto "Este mes es solamente para los que figuran en el cronograma".
5. ☐ A marca **una fecha** "Solo los que participan": B (sin figurar en ella) la ve con candado y no la abre.
6. ☐ Una fecha nueva en un mes restringido arranca restringida.
7. ☐ Un integrante con el correo mal escrito ("gmial.com"): el aviso propone corregirlo.

## 9. Pro abierto para todos (modo lanzamiento)
1. ☐ Con una cuenta **sin Pro**: acomodar el inicio, cambiar el tono, ver Mis salas sin límite y subir más de 4 PDFs.

## 9 bis. Firebase actualizado (se cambió de versión mayor)
1. ☐ Iniciar sesión con Google y con correo y contraseña.
2. ☐ Que las salas, pedidos y el setlist sigan sincronizando en vivo (Firestore).
3. ☐ Cerrar sesión y volver a entrar; cerrar la app y abrirla (la sesión se mantiene).
4. ☐ Subir un PDF y bajarlo (el servidor de archivos usa el token de Firebase).
5. ☐ Dejar la app abierta un rato sin conexión y volver a conectar.

## 10. Generales
1. ☐ Cambiar el color de la app (incluida **Manzana**) en claro y oscuro.
2. ☐ Cambiar el idioma a inglés y portugués y recorrer pantallas nuevas.
3. ☐ Con el celular **sin internet**: abrir una sala ya cargada y ver el aviso.
4. ☐ Rotar la pantalla, bajar el brillo, batería baja.

## Cómo anotar los resultados
Marcar cada casilla. Lo que falle: pantalla, pasos, qué se esperaba y qué pasó (captura si se puede). Si algo falla con datos reales, **no borrar** la sala o el grupo de prueba: guardarlos para repetirlo.

## Cuando todo esté tildado
1. Actualizar `CHANGELOG.md` y `CONTEXTO_PARA_IA.md`.
2. Commit en bloques (con tu confirmación).
3. Versión 1.3.2: `pubspec.yaml` + `kVersionApp`, AAB, subir a la prueba cerrada y publicar la web (con tu confirmación).

---

## Resultados de la prueba del 2-dic-2026 (celular de Valeria + web con la cuenta de Esteban)

Probado con la sala `PRUEBA25` (creada desde la web como sonidista, con código propio) y el celular como cantante, con Firebase real y las reglas nuevas publicadas.

| Prueba | Resultado |
|---|---|
| Iniciar sesión con Google en la web (Firebase actualizado) | ✅ |
| Crear sala: nombre y rol precargados, fichas de rol, **código propio** | ✅ |
| Unirme a sala desde el celular, con nombre/rol precargados | ✅ |
| Pedido "Más volumen" del celular llega al instante a la consola web | ✅ |
| El sonidista responde con una respuesta rápida; el celular la recibe | ✅ |
| **Tarjeta de respuesta** arriba, 5 s, sobre el Setlist ("Consola · te respondió / Lo veo") sin tapar contenido | ✅ |
| En **Pedidos** no aparece la tarjeta; la respuesta se ve en "Mis últimos pedidos" | ✅ |
| Barra de la sala con el código visible, sin desbordar | ✅ |
| Menú ☰ nuevo, Configuración desplegable, "Atrás", arrastres entre inicio y menú | ✅ |
| **Nombre repetido**: el celular entró con el mismo nombre que el sonidista | ❌ **Falla encontrada y corregida en el código** (falta probar con APK nuevo) |

### Falla encontrada: el sonidista no reservaba su nombre
La consola del sonidista nunca anotaba su nombre en `salas/{id}/presentes`, así que otra persona podía entrar con el mismo. Corregido: al abrir la consola se reserva el nombre guardado en la sesión y se libera al salir (`entrarComoSonidista(..., nombre:)`, `_reservarNombreDelSonidista`). Pendiente: reconstruir el APK y repetir "entrar con el mismo nombre que el sonidista" (debe dar "Ya hay alguien en la sala con el nombre …").

### Segunda vuelta (APK y web reconstruidos con la corrección)
| Prueba | Resultado |
|---|---|
| Actualizar la app (APK nuevo sobre el anterior) sin perder la sesión ni la sala | ✅ |
| **Nombre repetido** contra el sonidista: "Ya hay alguien en la sala con el nombre «Esteban Castelani». Elegí otro." | ✅ (corregido) |
| Entrar con otro nombre ("Valeria") y rol/instrumento (Teclado) | ✅ |
| El sonidista le escribe **a todos** desde la web; el celular lo recibe ("Consola: …") | ✅ |
| Observación: el mensaje del sonidista llega como aviso abajo (con ✕) y la respuesta a un pedido como la tarjeta de arriba: dos estilos | ⚠ a decidir |

Pendiente de probar: mensaje a **una persona**, setlist (varias canciones, apagadas, Próximo), visor y editor de cifrado, repertorio, cronograma con dos cuentas y cuenta sin Pro.

### Tercera vuelta (celular de Valeria, 2-dic, setlist y visor de cifrado)
| Prueba | Resultado |
|---|---|
| Elegir varias canciones a la vez en "Desde mi biblioteca" y "Agregar (3)" (web) | ✅ |
| Las canciones entran como Pendiente y la primera como Próximo; el celular las ve en vivo | ✅ |
| Menú de estado (Próximo / Pendiente / Finalizado); al **Finalizar** el Próximo, el cartel **baja solo** al siguiente | ✅ |
| Visor del cifrado: fondo blanco y letras negras, barra de dos filas sin cortarse (Atrás, título, lápiz, invertir / play, velocidad, −, +, sincronizar) | ✅ |
| Botón de **invertir colores** (fondo negro, letras blancas) | ✅ |
| Cambio de tono +2 en "Baruj Hashem": todas las líneas cambian, incluida "Intro //Am x2 F E//" → "Intro //Bm x2 G F#//" | ✅ |
| "Intro violín ///Am///" no cambiaba de tono | ❌ **corregido en el código** (etiqueta + hasta 2 palabras sueltas + acordes); APK reinstalado, falta repetir la prueba |
| Celular en horizontal: sala en pantalla ancha (Pedidos al costado) | ✅ se ve bien |

Pendiente: repetir "Intro violín" con el APK nuevo, editor de cifrado, mensaje a una persona, repertorio con varios PDFs, cronograma con dos cuentas, cuenta sin Pro, y la limpieza final.

### Cuarta vuelta (celular de Valeria, 2-dic)
| Prueba | Resultado |
|---|---|
| "Intro violín ///Am///" ahora cambia de tono (con el APK nuevo) | ✅ |
| Editor de cifrado: acordes como cajitas sobre la letra, "Volver al original", Guardar, texto de ayuda | ✅ |
| Arrastrar un acorde con el dedo (Am se movió a la derecha) | ✅ |
| Salir del editor con cambios pregunta "¿Descartar los cambios?" (Seguir editando / Descartar) | ✅ |
| Observación: en una línea como "Intro violín ///Am///" las palabras "Intro" y "violín" también aparecen como cajitas (inofensivo) | ⚠ menor |

Pendiente: mensaje a una persona, repertorio con varios PDFs, cronograma con dos cuentas, cuenta sin Pro y limpieza final.

## Resultados 5 (2-dic, web líder + Redmi de Valeria)
- Editor de cifrado: "Intro:" y "Coro" se muestran como texto común; los acordes, como fichas. OK.
- Cronograma, mes con candado ("Este mes es solamente para los que figuran en el cronograma"): Valeria, que no figura en ninguna fecha, ve el mes bloqueado. OK.
- Cronograma, fecha "Solo los que participan": con el candado del mes apagado, Valeria ve la tarjeta con candado y no puede abrirla. OK.
- Título del mes/año grande en web y celular. OK.
- Pendiente: aviso de correo sin verificar, mensaje a una sola persona, subida de varios PDF, cuenta sin Pro, limpieza final.
- Mensaje privado del sonidista a una persona (Valeria): llegó solo a ella y se muestra en "Mis últimos pedidos" ("Consola: …"); como estaba en la pantalla de pedidos, no apareció la tarjeta superior (correcto). OK.
