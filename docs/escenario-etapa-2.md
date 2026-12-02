# Módulo Escenario: diseño técnico (Etapa 2)

Estado: **diseño aprobado por el dueño el 2-dic-2026**; D-T2, D-T3 y D-T4 quedan como se propusieron; **D-T1 resuelta: el módulo vive en un archivo nuevo, `frontend/lib/escenario.dart`** (excepción puntual aprobada el 2-dic-2026, como `puente_web.dart`; `main.dart` solo importa la pestaña). **Etapa 2 cerrada.** **No hay cambios en el código ni en las reglas del repositorio.** Parte de `docs/escenario-etapa-1.md` (aprobada). Las reglas propuestas se probaron en una copia temporal con el emulador de Firestore (14 pruebas, todas pasan).

## 1. Resumen del diseño

- **Un documento por sala:** `salas/{codigo}/escenario/principal`. Entra en el modelo actual (subcolección de la sala, como `setlist` o `secuencias`) y no cambia cómo se accede a las salas.
- **Dueño del escenario** = el `uid` de la cuenta registrada que lo creó, guardado en el documento. Las reglas de Firestore lo hacen cumplir.
- **Concurrencia por versión:** cada guardado sube `version` de a uno; las reglas rechazan una escritura que no sea `version + 1`.
- **Sin Worker, R2 ni Firebase Storage:** son datos estructurados chicos (≈ 10 KB). Sin infraestructura nueva.
- **Sin índices nuevos:** solo se lee y se escucha un documento por su ruta.

## 2. Esquema de datos

`salas/{codigo}/escenario/principal`

| Campo | Tipo | Regla |
|---|---|---|
| `nombre` | texto | hasta 80 caracteres |
| `duenoUid` | texto | igual al `uid` de quien escribe; no cambia nunca |
| `version` | entero | nace en 1; cada guardado = anterior + 1 |
| `elementos` | lista | hasta 40 elementos |
| `actualizadoEn` | fecha | la pone el servidor (`serverTimestamp`) |

Cada elemento (un mapa dentro de `elementos`):

| Campo | Tipo | Límite |
|---|---|---|
| `id` | texto | 8 caracteres al azar, único en el escenario; estable para siempre |
| `tipo` | texto | `voz`, `coro`, `guitarra`, `bajo`, `teclado`, `bateria`, `percusion`, `monitor`, `otro` |
| `x`, `y` | entero | 0 a 1000: proporción del ancho y del alto del plano (centro del elemento) |
| `nombre` | texto | 40 |
| `integrante` | texto | 40 |
| `canal` | entero o vacío | 1 a 99 |
| `conexion` | texto | 40 (micrófono, DI, línea…) |
| `notas` | texto | 200 |

Decisiones del esquema:
- **Lista dentro de un documento y no subcolección de elementos.** Un guardado es atómico (todo o nada) y cada persona que mira el plano cuesta **1 lectura por cambio**, no 41. Con subcolección habría que sumar lecturas por cada integrante de la sala.
- **Posición en proporciones (0–1000):** el plano se ve igual en cualquier pantalla y no hay unidades que convertir cuando más adelante se agreguen medidas.
- **Identificadores propios (`id`):** permiten que la Input List (Etapa 5) y el Rider (Etapa 6) se vinculen a un elemento aunque se mueva o se cambie su nombre.
- **Versión del esquema:** el campo `version` es del documento, no del formato. Si cambia el formato de los elementos se agrega `formato` (por ahora no hace falta). Los campos desconocidos de un elemento se ignoran al leer, para tolerar versiones futuras.

### Límite que hay que conocer
Las reglas de Firestore **no pueden recorrer una lista**: validan el tamaño de la lista (≤ 40) y el documento, pero **no el contenido de cada elemento** (largos de texto, rango de `x` e `y`, tipos válidos). Eso se valida en la app (al escribir y al leer, recortando y descartando lo inválido). Como solo el dueño puede escribir, el daño posible es contra su propio escenario; el techo físico lo pone el límite de 1 MB por documento de Firestore. Si más adelante se necesita un tope duro de bytes, la alternativa es guardar los elementos como un único texto JSON con límite de largo en las reglas (se pierde legibilidad en la consola). No lo recomiendo para el MVP.

## 3. Reglas propuestas (bloque nuevo de `firestore.rules`)

```
// Escenario de la sala. Un solo documento por sala.
match /salas/{salaId}/escenario/{docId} {
  function escenarioValido(d) {
    return d.keys().hasOnly(['nombre', 'duenoUid', 'version', 'elementos', 'actualizadoEn'])
        && d.keys().hasAll(['nombre', 'duenoUid', 'version', 'elementos', 'actualizadoEn'])
        && d.nombre is string && d.nombre.size() <= 80
        && d.duenoUid == request.auth.uid
        && d.version is int
        && d.elementos is list && d.elementos.size() <= 40
        && d.actualizadoEn == request.time;
  }
  allow read: if request.auth != null && salaId != null && salaId.size() > 0;
  allow create: if cuentaReal() && docId == 'principal'
                && escenarioValido(request.resource.data)
                && request.resource.data.version == 1;
  allow update: if cuentaReal() && resource.data.duenoUid == request.auth.uid
                && escenarioValido(request.resource.data)
                && request.resource.data.version == resource.data.version + 1;
  allow delete: if cuentaReal() && resource.data.duenoUid == request.auth.uid;
}
```

Usa `cuentaReal()`, que ya existe en las reglas (sesión que no es anónima). Va antes del bloqueo general de colecciones no listadas.

**Probado** (copia temporal, 14 pruebas): crea una cuenta registrada; rechaza anónimo y sin sesión; rechaza crear a nombre de otro, otro documento que no sea `principal`, versión distinta de 1, campos de más, tipos mal puestos y más de 40 elementos; lectura con cualquier sesión; una segunda persona no pisa el escenario existente; solo el dueño edita y siempre con `version + 1` (versión vieja, repetida o saltada se rechazan); no se puede cambiar de dueño ni poner la fecha a mano; solo el dueño borra y entonces otra persona puede crear uno nuevo; dos salas son independientes.

## 4. Matriz de permisos y su refuerzo

| Acción | Quién | Dónde se hace cumplir |
|---|---|---|
| Ver | cualquier sesión con el código de la sala | reglas (igual que el setlist) |
| Crear | cuenta registrada, si no existe | reglas: `cuentaReal`, `docId == 'principal'`, `version == 1`, `duenoUid == uid` |
| Editar | el dueño | reglas: `resource.duenoUid == uid` y `version + 1` |
| Eliminar | el dueño | reglas |
| Persona de otra sala | no ve ni escribe | la ruta contiene el código: no hay forma de cruzar salas |

## 5. Lectura y escritura (flujo)

```
Dueño (editor)                              Firestore                       Sonidista / resto (consulta)
  │ abre pestaña ──── snapshots(principal) ────►│◄──── snapshots(principal) ──── abre pestaña
  │ arrastra / edita (cambia solo en memoria)   │
  │ espera 1,5 s sin cambios (debounce)         │
  │ guarda: set(doc, version = v+1) ──────────► │ reglas: dueño + v+1 + válido
  │◄── confirmación / PERMISSION_DENIED ────────│ ── notifica el cambio ───────► redibuja el plano
```

- **Autoguardado:** a los 1,5 s sin más cambios; al salir de la pantalla se fuerza el guardado pendiente.
- **Conflicto:** si el guardado falla con "permiso denegado", la app lee el documento: si su `version` es mayor a la propia, muestra "El escenario cambió en otro dispositivo" con **Recargar** (se pierde lo no guardado); si no, es un problema de permisos real.
- **Sin conexión:** Firestore ya guarda en el dispositivo (está activado). La consulta muestra lo último descargado. Una edición queda en cola y se envía al volver la red; si mientras tanto otro dispositivo del dueño guardó, el servidor la rechaza y se avisa al volver a la app. No se promete edición colaborativa sin internet.
- **Costos:** una lectura por persona al abrir y una por cada cambio guardado; una escritura por autoguardado. Con 10 personas en la sala y 20 guardados en una sesión son unas 200 lecturas: despreciable frente al uso actual de pedidos.

## 6. Cambios que implica sobre lo existente

| Dónde | Qué | Riesgo |
|---|---|---|
| `firestore.rules` | bloque nuevo de la sección 3 | bajo: solo agrega una ruta nueva; las demás no cambian |
| `rules-tests/reglas.test.mjs` | ≈ 14 pruebas nuevas (72 → ≈ 86) | ninguno |
| `frontend/lib/main.dart` | `PestanaSala.escenario` y modelo, servicio y pantallas (≈ 1.200 a 1.800 líneas) | medio: el archivo ya tiene 22.000 líneas (ver decisión D-T1) |
| Pestañas de sala guardadas | quien personalizó qué pestañas ver **no verá la pestaña nueva** hasta activarla en "Elegir qué ver" (la lógica solo muestra las guardadas); quien nunca la personalizó la ve | bajo; se avisa en el CHANGELOG |
| `worker/src/limpieza_salas.js` | agregar `{ id: 'escenario', campo: 'actualizadoEn' }` a `SUBCOLECCIONES` para que cuente como actividad y se borre con la sala; ajustar su prueba | bajo |
| Textos | claves nuevas en los 5 idiomas (la prueba de traducciones ya avisa si falta alguna) | bajo |
| Versiones viejas de la app | no conocen la ruta; no la usan y no se rompen | ninguno |
| Datos existentes | no hay migración: el escenario es nuevo | ninguno |
| Privacidad y Play | los nombres de integrantes ya entran en "contenido del usuario"; conviene sumar una línea en la política | bajo |

**Hallazgo colateral (ya existía):** la limpieza de salas del Worker borra `pedidos`, `setlist`, `secuencias` y `miembros`, pero **no `presentes` ni `mensajes`**, así que esos documentos quedan huérfanos cuando se borra una sala. No es parte del escenario; se anota para el BACKLOG.

## 7. Cómo se dibuja y se arrastra (para la Etapa 3)

- **Un `Stack` con `Positioned` y `GestureDetector`** dentro de un `LayoutBuilder`: cada elemento se ubica por su proporción del tamaño disponible. Cada uno lleva `Semantics` con su nombre, tipo y canal, y un área táctil de 48 px.
- **No** `CustomPaint` (accesibilidad y pruebas más difíciles) ni `InteractiveViewer` (el zoom compite con el arrastre; se puede agregar después).
- El arrastre actualiza la posición en memoria y recién al soltar arranca el temporizador de autoguardado. Las posiciones se limitan al plano (0 a 1000).
- "Ver como lista": alternativa de lectura ordenada para lectores de pantalla y pantallas muy chicas.

## 8. Plan de pruebas

| Capa | Qué se prueba |
|---|---|
| Reglas (emulador) | las 14 de arriba, más la suite actual completa sin cambios |
| Lógica pura (`flutter test`) | convertir documento ↔ modelo; recortar textos y descartar elementos inválidos; límite de 40; proporciones y recorte al plano; resumen ("N elementos, M sin canal"); detección de conflicto de versión |
| Pantallas | vacío, cargando, error, solo consulta, tope de 40, indicador de guardado; el dueño ve la barra de edición y los demás no |
| Desborde y accesibilidad | sumar las pantallas nuevas a `desbordes_test.dart` y `accesibilidad_test.dart` (320 px, letra al doble, 5 idiomas, 48 px, etiquetas) |
| Worker | `escenario` cuenta como actividad y se borra con la sala |
| A mano, en celular | arrastrar con el dedo, dos dispositivos, avión, rotación, Web y Android |

## 9. Estimación relativa y riesgos

| Parte | Tamaño | Riesgo principal |
|---|---|---|
| Reglas y sus pruebas | S | bajo (ya probado en copia) |
| Editor (Etapa 3) | L | el gesto de arrastrar en celular y la lógica de autoguardado y conflicto |
| Vista de consulta y permisos (Etapa 4) | M | que la pantalla muestre bien los estados sin permiso |
| Worker y textos | S | bajo |

Riesgos de diseño:
1. **El primero que crea es el dueño**, y la sala sigue siendo "el código es la llave". Se mitiga con cuenta registrada obligatoria y con que el dueño puede eliminar el escenario.
2. **Contenido de los elementos sin validar en las reglas** (sección 2). Se mitiga validando en la app y con el tope de 1 MB.
3. **El dueño pierde su cuenta** (por ejemplo, la elimina): el escenario queda sin dueño que lo edite; se puede eliminar solo borrando la sala. Hay que decidir si, al eliminar una cuenta, se borra también sus escenarios (propuesta: sí, en la eliminación de cuenta que ya existe).
4. **Un archivo de 22.000 líneas** que crece entre un 5 y un 8 %.

## 10. Decisiones pendientes para el dueño

| # | Pregunta | Mi propuesta |
|---|---|---|
| D-T1 | ¿El módulo vive en `main.dart` o en un archivo nuevo (excepción como `puente_web.dart`)? | Archivo nuevo `frontend/lib/escenario.dart` solo para este módulo: la regla del proyecto exige tu permiso y el módulo es autocontenido. Si preferís no tocar la regla, va en `main.dart`. |
| D-T2 | Al eliminar una cuenta, ¿se borran los escenarios que creó? | Sí, dentro de la eliminación de cuenta existente. Para encontrarlos sin recorrer todas las salas se anota en el documento `usuarios/{uid}/mis_salas/{codigo}` del usuario un campo `escenarioDueno: true` al crear el escenario (esa ruta ya la escribe solo el dueño con cuenta real). Una consulta de grupo por `duenoUid` exigiría reglas e índice nuevos: no la recomiendo. |
| D-T3 | ¿Guardar elementos en lista dentro del documento (con la limitación de validación) o como texto JSON con tope duro de largo? | Lista (más legible y testeable); tope duro solo si aparece abuso. |
| D-T4 | Autoguardado a 1,5 s: ¿te parece bien? | Sí; se puede ajustar. |

## 11. Criterios de aceptación de la Etapa 2

- [x] El dueño aprueba el esquema, las reglas y los cambios sobre lo existente.
- [x] Resuelve D-T1 a D-T4 (D-T1: archivo nuevo `escenario.dart`; D-T2 a D-T4 aprobadas como propuestas).
- [x] Se demostró que el diseño encaja en la arquitectura actual (14 pruebas de reglas en el emulador, sin tocar el repositorio).
- [x] Se identificaron las implicancias de seguridad y los límites.
- [x] No hay cambios de infraestructura: ni Worker, ni R2, ni Storage, ni índices.
