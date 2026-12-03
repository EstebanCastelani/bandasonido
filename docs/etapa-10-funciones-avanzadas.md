# Etapa 10: funciones avanzadas — evaluación

Estado: **solo evaluación; no se programó ninguna función.** El plan marca esta
etapa como exploratoria y fija condiciones antes de empezar cualquier línea: caso
de uso validado con usuarios, viabilidad documentada, costos estimados,
dependencias identificadas, compatibilidad y seguridad evaluadas, y aprobación
explícita. Hoy **ninguna línea tiene un caso de uso validado con usuarios**.

Las estimaciones de esfuerzo son orientativas (una persona, incluyendo pruebas,
5 idiomas y accesibilidad) y no están medidas. Lo que dice sobre equipos y
navegadores debe verificarse con el modelo concreto antes de comprometerlo.

## Punto de partida en la app

- Firestore ya tiene **persistencia local** activada: sin Internet se puede leer
  lo ya visto y las escrituras quedan en cola; se sincronizan al volver. Los
  dispositivos **no se ven entre sí** mientras no hay Internet.
- **Secuencias** ya reproduce pistas (incluidas pistas de click) con tempo y, en
  web y Android, tono; **una sola pista a la vez** y sin sincronizar el play entre
  dispositivos.
- Ya hay importación y exportación **ChordPro** y copia de respaldo del
  repertorio.
- El módulo Escenario ya cubre plano 2D, Input List, Rider PDF, monitoreo, eventos
  y cronómetro.

## Resumen

| Línea | Viabilidad | Esfuerzo | Costo de operación | Recomendación |
|---|---|---|---|---|
| Colaboración local por Wi-Fi/LAN | Baja en web, media en Android | Muy alto (semanas) | 0 | No por ahora |
| Sincronización posterior con la nube | Ya cubierta en gran parte por Firestore | Bajo (revisar y probar) | 0 | **Sí, como pruebas** (Etapa 11) |
| Click Track (metrónomo) | Alta, con límites de precisión | Medio (3–6 días) | 0 | Candidata si se valida |
| Reproductor multipista | Media/baja | Muy alto | Almacenamiento R2 y datos | No por ahora |
| Herramientas de stage management | Alta, según cuáles | Medio por función | 0 | Definir cuáles primero |
| Integración con consolas digitales | Depende del modelo; en web casi nula | Muy alto | 0, pero requiere equipo para probar | No por ahora |
| Control remoto de consola | Solo con integración segura y documentada | Muy alto, riesgo alto | — | **No** |
| Importar/exportar formatos de terceros | Alta para formatos abiertos | Bajo por formato | 0 | Candidata: CSV de Input List |
| Vista 3D del escenario | Media | Alto | 0 | No (poco valor frente al plano 2D) |
| Cable plan y documentación avanzada | Alta como extensión del Rider | Medio (4–8 días) | 0 | Candidata si se valida |

## Detalle

### Colaboración local por Wi-Fi/LAN
- **Qué exigiría:** que un dispositivo actúe de servidor, descubrirse en la red,
  autenticar quién entra y resolver conflictos al volver a la nube. Es un segundo
  sistema de sincronización paralelo a Firestore.
- **Límites:** un navegador no puede abrir un servidor en la red local; solo
  serviría en Android (y con permisos de red local según la versión).
- **Seguridad:** sin las reglas de Firestore, habría que reimplementar permisos.
- **Dependencias:** paquetes de red/descubrimiento; pruebas con varios equipos.

### Sincronización posterior con la nube
- Ya la da Firestore. Lo pendiente es **comprobarlo** en el módulo Escenario:
  editar sin conexión, volver, y ver el aviso de conflicto cuando dos
  dispositivos del dueño tocaron el mismo escenario. Los eventos y el cronómetro
  usan "gana la última escritura": conviene probarlo y decidir si alcanza.

### Click Track (metrónomo independiente)
- **Valor posible:** practicar o marcar el tempo sin subir una pista.
- **Viabilidad:** reproducir un clic corto con buena regularidad; en web usando
  Web Audio y en Android con un motor de baja latencia. Un temporizador de Dart
  solo no alcanza para precisión musical.
- **Límites a decir con claridad:** no sincroniza entre dispositivos y no
  reemplaza un click enviado desde la consola a los in-ears.
- **Dependencias:** posiblemente un paquete de audio de baja latencia en Android.

### Reproductor multipista avanzado
- Varias pistas sincronizadas con volumen y envíos por pista exigen un motor de
  audio propio, más memoria y archivos más pesados (el límite actual por archivo
  ya obliga a MP3 en Android). La salida separada (click a un lado, pistas a otro)
  depende del hardware. Hay aplicaciones especializadas que ya lo hacen.

### Stage management
- Es un paraguas. Ideas que se apoyan en lo existente: lista de tareas de montaje
  por evento, "estamos listos" por músico, orden de salida. Elegir una concreta
  con usuarios antes de diseñar.

### Consolas digitales
- Algunas familias publican protocolos de red (por ejemplo, OSC sobre UDP en
  ciertas consolas de gama media); otras son cerradas. Un navegador **no puede**
  hablar UDP, así que quedaría limitado a Android en la misma red.
- Haría falta el equipo físico para desarrollar y probar, y una versión por
  familia.

### Control remoto de consola
- Un error puede producir un acople o un golpe de volumen con riesgo para oídos y
  equipos. La app hoy afirma explícitamente que **no controla** el volumen; no se
  recomienda cambiarlo.

### Formatos de terceros
- Lo más útil y barato: **exportar la Input List a CSV** (la abren planillas y
  algunos técnicos la prefieren al PDF) y, después, importarla. Cuidado con las
  celdas que empiezan con `=`, `+`, `-` o `@` (hay que neutralizarlas para que la
  planilla no las ejecute como fórmula).
- Archivos de escena de consolas: formatos propietarios, mismo problema que las
  consolas.

### Vista 3D
- Suma peso y complejidad, y complica la accesibilidad. El plano 2D con la lista
  cubre la necesidad de ubicar a cada músico.

### Cable plan y documentación avanzada
- Extensión natural de Input List y Rider: cajas de escenario (stagebox), número
  de entrada física, largo y tipo de cable, tomas de corriente, y una hoja más en
  el PDF. Todo local, sin costos. Antes de diseñar, ver qué anota hoy un
  sonidista real.

## Orden sugerido si se decide avanzar

1. **Primero la Etapa 11** (probar en dispositivos reales y publicar lo hecho en
   las etapas 3 a 9). Sin uso real no hay cómo validar nada de esta lista.
2. Candidata chica: **exportar Input List a CSV**.
3. Según lo que pidan los usuarios: **cable plan** o **click track**.

## Preguntas para validar con usuarios

- Músicos: ¿usan metrónomo en el show? ¿Desde qué aparato y hacia dónde sale?
- Sonidistas: ¿qué les falta en el Rider? ¿Lo quieren en planilla? ¿Anotan
  cableado y stagebox?
- ¿Se quedan sin Internet en los lugares donde tocan? ¿Qué necesitarían hacer ahí?
- ¿Qué consola usan? (solo para saber si alguna integración tendría usuarios)
