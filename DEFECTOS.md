# Defectos conocidos

Registro vivo de defectos (parte de la Etapa 7 del plan de testing, adelantado para respaldar las pruebas marcadas `skip`). Formato por defecto: **ID · severidad · estado · cómo reproducir · esperado · obtenido · prueba · decisión relacionada**.

Estados: **Abierto** · **Esperando decisión** · **En curso** · **Corregido** (con commit).

## Abiertos

### DF-04 · Media · Esperando decisión (D-03, no aplicada)
Unirse con un código de 8 caracteres inexistente entra a una sala vacía sin aviso.
- **Reproducir:** Unirme a sala → código `ZZZZZZZZ` + nombre + rol.
- **Esperado (propuesto):** aviso "Esa sala no existe. Revisá el código." y no entrar.
- **Obtenido:** entra a la sala vacía.
- **Por qué sigue abierto:** la corrección propuesta cambia las reglas de Firestore de producción y deja sin acceso a las salas ya creadas (no tienen el documento `salas/{código}`); necesita autorización y una migración.
- **Prueba:** pendiente (Etapa 3, requiere servicios simulados).

### DF-06 · Baja · Resuelto (2-dic-2026)
La transposición escribe sostenidos aunque el texto original no tenga alteraciones: `C G Am F` +3 → `D# A# Cm G#` (un músico espera `Eb Bb Cm Ab`).
- **Solución:** si el cifrado no trae sostenidos escritos, el resultado usa bemoles cuando el tono de destino es de bemoles (F, Bb, Eb, Ab, Db; Dm, Gm, Cm, Fm, Bbm, Ebm) y sostenidos en los demás; el tono se toma del primer acorde. Un acorde que ya traía bemol sigue con bemol y los sostenidos escritos por el autor se respetan. `C G Am F` +3 → `Eb Bb Cm Ab`.
- **Prueba:** grupo "Ortografía según el tono de destino (DF-06)" en `frontend/test/transposicion_test.dart`.

### DF-08 · Media · Parcial
Las consultas en tiempo real de la sala (`snapshots()`) no tenían límite. **Hecho:** las dos listas de pedidos del panel del sonidista tienen tope de 200 (`kMaximoPedidosVisibles`). **Falta:** el Historial (consulta de atendidos) y la conservación por tiempo; otros `snapshots()` de la app (12 en total) siguen sin límite.
- **Decisión relacionada:** D-08.
- **Prueba:** hay una que fija el valor del tope; falta medir lecturas (Etapa 6).

## Corregidos

### DF-01 · Corregido (24-oct-2026, D-04)
"Vocalista de Somos Mil" ya no entra al panel del sonidista: la detección usa palabras completas (la palabra "som" no coincide con "Somos"). Pruebas: `esRolSonidista / esRolSonidoAmbiguo`. Verificado también en el navegador (entra a pedidos).

### DF-02 · Corregido (24-oct-2026, D-04)
"Ingeniero de audio", "Operador de audio", "FOH", "Monitorista" (y equivalentes en pt/fr/de/it) entran al panel. Un rol que mezcla función musical y de sonido ("Músico y sonidista") **pregunta** a dónde entrar. Verificado en el navegador (diálogo, "Cancelar" y "Pantalla de pedidos"; la opción "Panel del sonidista" comparte el mismo código que la entrada directa, que ya estaba verificada).

### DF-03 · Corregido (24-oct-2026, D-05)
La transposición soporta Do-Re-Mi-Fa-Sol-La-Si (con `#`/`b`, menores, séptimas y bajos) conservando la notación; en líneas de acordes exige al menos dos elementos para no confundir palabras como "Si" o "Sol". Si el texto no tiene acordes se muestra "No se encontraron acordes para transponer." (**el aviso no se verificó en el navegador**, solo `hayAcordes` con pruebas).

### DF-05 · Corregido (24-oct-2026, D-07)
(Riesgo identificado por inspección de código; nunca se reprodujo.) Borrar relee el pedido antes de eliminarlo y guarda la versión más reciente; "Deshacer" no pisa si ya fue recreado; atender o borrar un pedido que ya no existe avisa "Ese pedido ya no existe." en vez de fallar en silencio. Verificado en el navegador el camino normal (borrar y deshacer); **el caso con dos sonidistas simultáneos sigue sin probarse** (Etapa 5).

### DF-07 · Corregido (24-oct-2026)
La lista de pedidos rápidos ya no repite "Volumen retorno". Pruebas: `Pedidos rápidos`. (Las cuentas que ya copiaron sus frases conservan la lista anterior.)

### DF-09 · Corregido (25-oct-2026)
En un celular, el PIN de la sala se partía en dos líneas ("Y53XUK6" / "W") en "Configurar sala" porque el ícono de compartir le sacaba ancho. Ahora el PIN va en una sola línea y se achica si hace falta. Verificado en un celular real.

### DF-10 · Corregido (25-oct-2026)
En un celular, el título de la sala del músico quedaba en "QA…" (la "pastilla" con el código ocupaba el ancho) y el del panel del sonidista en "Conso…" (sin PIN visible). Ahora la sala muestra "Nombre (Rol)" con "SALA: CÓDIGO" debajo (tocable para copiar), y el panel muestra "Consola" con el PIN debajo. Verificado en un celular real.

### DF-11 · Corregido (25-oct-2026)
En Android, una secuencia larga tardaba entre 1 y 13 segundos en empezar a sonar al tocar "play" (según la red y si el servidor estaba "frío"). Ahora las pistas de la sala se bajan al celular apenas aparecen en la lista (RQ-27) y suenan desde el archivo local. **Medido en un celular real (Redmi, Android 15, de toque a audio):** 0,9 s la primera pista, 0,23 s la segunda y 0,2 s una pista **con wifi y datos apagados**. Se conservan hasta 12 pistas (las de la sala actual nunca se borran) y las descargas a medias de más de un día se limpian. Limitación: una pista nueva se escucha por red hasta que termina de bajar.

### DF-12 · Corregido (25-oct-2026)
En "Mis salas", borrar una entrada no pedía confirmación. Ahora aparece el aviso "Sala quitada del historial" con **Deshacer** (5 idiomas).

### DF-13 · Corregido (25-oct-2026)
Con pantalla angosta o letra grande del sistema (probado con 320 dp de ancho y letra al 130 %), los nombres de las pestañas de la sala ("PEDIDOS", "SECUENCIAS") quedaban cortados. Ahora la barra de pestañas se desliza cuando los nombres no entran (función `pestanasApretadas`).

### DF-14 · Corregido (25-oct-2026)
Con el celular en horizontal, en la pestaña Pedidos las frases rápidas quedaban reducidas a una tira de unos 50 px, casi inutilizable. Ahora, con poca altura, las frases van a la izquierda y el campo de texto y el historial a la derecha.

### DF-15 · Corregido (25-oct-2026)
En una tablet (800 × 1280 dp) las pantallas de ingreso y los formularios estiraban botones y campos de borde a borde. Ahora los formularios se centran con ancho máximo de 480 dp y el resto del contenido con 840 dp (`kAnchoMaximoFormulario`, `kAnchoMaximoContenido`).

### DF-16 · Corregido (25-oct-2026)
En "Mis salas" (y también en "Mi repertorio" y "Mis secuencias") aparecía "Necesitás iniciar sesión…" aunque ya hubiera una sesión iniciada, y el texto no estaba centrado. Causa: la pantalla leía la sesión una sola vez al abrirse y, justo después de abrir la app, Firebase todavía no la había restaurado. Ahora la pantalla espera y se actualiza cuando la sesión está lista (con un círculo de carga mientras tanto), y el mensaje va centrado. Verificado con análisis y pruebas y **confirmado en el celular por el dueño (25-oct-2026)**.

### DF-17 · Corregido (27-oct-2026)
Al subir "Enganchado coritos" (cifrado real en Re menor) la app sugirió la tonalidad **Bb**: una línea que era solo "(Bb)" (un acorde opcional) se tomó como la tonalidad declarada. Ahora un "(X)" solo cuenta como tonalidad si está en la **primera línea** y tiene texto delante ("Título (Dm)"), y los acordes entre paréntesis y con superíndice (D⁷) se cuentan como acordes. El resultado para esa canción es Dm. **La tonalidad ya guardada en tu canción sigue siendo Bb: hay que corregirla a mano (lápiz).**

### DF-18 · Corregido (27-oct-2026)
Los acordes opcionales entre paréntesis ("(Bb)") **no se transponían** en el visor de cifrados: al subir el tono quedaban en el valor original. Ahora se transponen como los demás ("(Bb)" +2 pasa a "(C)"). Verificado en el celular.

### DF-19 · Corregido (27-oct-2026)
Al subir "Padre nuestro, mi mayor necesidad, yo adoro al Rey" la app no sugería ninguna tonalidad. El cifrado usa los acordes E, F#, A, B, C#m, F#m y G#m, que son los **mismos para Mi mayor y su relativa Do# menor**, y el detector prefería no arriesgar. Ahora, cuando esas dos tonalidades destacan claramente sobre las demás, elige la que tiene como tónica el **primer acorde** de la canción (aquí **E**, la que ya usabas). Con una progresión corta y ambigua sigue sin sugerir nada. Límite conocido: si una canción empieza en el acorde menor relativo pero se siente en la mayor (o al revés), la sugerencia será la relativa; en pruebas con 180 progresiones esto pasó en 12, y ninguna sugerencia fue ajena a la tonalidad ni a su relativa. Siempre se puede corregir a mano.

### DF-20 · Corregido (31-oct-2026)
El cifrado transponible de "Grande y fuerte" salía con las letras de los acordes **mezcladas con las de la letra** y con partes desordenadas o faltantes, a diferencia del PDF común. Causa: ese PDF (exportado de un editor en línea, con cada acorde y cada espacio como un trozo de texto suelto) hace que el extractor de la biblioteca de PDF junte renglones distintos y **pierda cerca de un tercio de los caracteres**. Ahora se compara la extracción con posiciones contra el texto plano del PDF; si no coinciden, el cifrado se arma a partir de los trozos de texto del PDF, que conservan los espacios exactos entre acordes. Las otras 5 canciones de la biblioteca siguen por el camino de antes (sin cambios). Se subió la versión del cifrado a 3: **las canciones ya guardadas se vuelven a extraer solas la primera vez que se abre su cifrado**. Verificado en la web con "Grande y fuerte".

### DF-21 · Corregido (31-oct-2026)
En el visor de cifrados, un grupo de acordes entre paréntesis que se repite, como `(Am F E)x2`, no se transponía (solo cambiaban los acordes sueltos). Ahora se transponen el `(Am` y el `E)x2`, igual que `(Bb)`.

### DF-22 · Corregido (31-oct-2026)
En una sala, al tocar "Agregar canción" y elegir "Desde mi biblioteca" o "Buscar en bibliotecas de la sala", el teclado se abría solo porque el campo Título tenía `autofocus: true`. Se quitó en las dos hojas y en el diálogo de canción de Mi repertorio, y se suelta cualquier foco que hubiera antes y después de las hojas. Verificado en el celular y en la web (con tamaño de celular: ningún campo de texto queda enfocado). Los otros `autofocus` (nombre de sala, frases, renombrar secuencia) se dejaron: son diálogos de un solo campo.

### DF-23 · Corregido (31-oct-2026)
En "Desde mi biblioteca", lo escrito en el buscador desaparecía al cerrarse el teclado y los resultados quedaban tapados por él. Causa: los controladores de texto se creaban dentro del `builder` de la hoja inferior, que se vuelve a ejecutar cuando cambia el espacio del teclado. Ahora se crean antes de abrir la hoja, la hoja se acolcha con `viewInsets.bottom` y es más alta. Verificado en el celular.

### DF-26 · Corregido (11-nov-2026)
En la web (servidor de desarrollo, con las comprobaciones activas), después de subir un PDF con el diálogo "Nueva canción", tocar el buscador de Mi repertorio y escribir mostraba una pantalla roja: `Assertion failed: framework.dart:6268 _dependents.isEmpty is not true`. Se reprodujo dos veces seguidas. Causa: `_confirmarPdf` llamaba a `dispose()` de sus dos `TextEditingController` apenas `showDialog` devolvía, con el diálogo todavía en su animación de salida. Ahora se sueltan 600 ms después. Verificado en la web: subir, buscar y escribir sin error. En el celular (versión de publicación, sin esas comprobaciones) nunca se vio.

### DF-25 · Corregido (6-nov-2026)
En Android, la primera secuencia de la sala tardaba en sonar. Causa: la bajada al celular (`precargar`) arrancaba solo al abrir la pestaña Secuencias y de a una pista; tocando play antes de que terminara, la pista se reproducía por red (`UrlSource`) y además competía con su propia bajada. Con la pista guardada, `play` igual tardaba 70 a 400 ms en abrir y decodificar el archivo. Ahora: la bajada empieza al entrar a la sala (`SecuenciasService.precargarDeSala`), de a 3 a la vez; `subirSecuencia` guarda la pista en el celular de quien la sube; y cada pista guardada queda en un `AudioPlayer` ya preparado (`_listos`, hasta 8), así que play solo hace `resume()`. Medido en el celular: 39 a 79 ms por pista (tres pistas, también alternando entre ellas). Sin verificar: una pista recién subida aún sin bajar sigue dependiendo de la red.

### DF-24 · Corregido (2-nov-2026)
En la sala del músico, tocar "Escribir pedido personalizado" no abría el teclado. Causa: la pestaña Pedidos elegía entre columna y fila con `caja.maxHeight < 360`; al abrirse el teclado la caja bajaba de 360, el diseño pasaba a fila, el campo se recreaba y perdía el foco (Android pedía ocultar el teclado al instante). Ahora se usa el alto de la pantalla (`MediaQuery.sizeOf(context).height < 500`), que no cambia con el teclado. Verificado en el celular: el teclado abre y el texto se escribe.

### DF-27 · Corregido (12-nov-2026)
El diálogo "Compartir sala" (QR) fallaba en modo debug y en las pruebas con "LayoutBuilder does not support returning intrinsic dimensions": `QrImageView` usa un `LayoutBuilder` y el `AlertDialog` calcula el ancho con dimensiones intrínsecas. En la versión de publicación (sin comprobaciones) se veía bien, por eso no apareció al probarlo en el celular. Ahora el QR va dentro de un `SizedBox` de tamaño fijo. Lo encontró la prueba de widgets `pantallas_test.dart`.

### DF-28 · Abierto (12-nov-2026)
En el celular de pruebas (MIUI), el selector de archivos de Android muestra en gris los `.cho` aunque la app pida cualquier tipo, porque su tipo MIME llega como `application/octet-stream`; los `.txt` y `.json` sí se pueden elegir. La app no lo puede arreglar (lo decide el selector del sistema); se filtra la extensión después de elegir. Quien tenga un `.cho` puede renombrarlo a `.txt` (el contenido ChordPro se reconoce igual).
