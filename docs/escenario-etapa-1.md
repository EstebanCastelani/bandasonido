# Módulo Escenario: especificación funcional (Etapa 1)

Estado: **aprobada por el dueño el 2-dic-2026** (decisiones 1 a 4 y propuestas D-E1 a D-E6, sin cambios). Etapa 1 cerrada; la Etapa 2 espera su visto bueno. No hay código. Parte del plan `PLAN_EVOLUCION_SOUND_CHECK_PRO.md` (fuera del repo) y del informe de la Etapa 0.

## 1. Decisiones ya tomadas por el dueño

| # | Decisión | Elegido |
|---|---|---|
| 1 | Quién edita | **Dueño del escenario**: edita quien lo creó; el resto consulta. Se hace cumplir en `firestore.rules` sin cambiar el acceso a las salas. |
| 2 | Vista | **Plano 2D desde arriba**, con íconos simples sobre un rectángulo de escenario. |
| 3 | Sonidista en el MVP | **Solo consulta.** Si algo está mal, avisa por los pedidos o mensajes que ya existen. |
| 4 | Posición | **Libre y sin medidas**: se arrastra a donde se quiere; se guarda como proporción del ancho y alto del escenario. |

## 2. Propuestas a aprobar (D-E1 a D-E6)

| # | Propuesta | Por qué |
|---|---|---|
| D-E1 | **Crear y editar exige cuenta registrada** (no anónima). Consultar basta con estar en la sala. | La identidad del dueño es su `uid`. Un uid anónimo se pierde al reinstalar o borrar datos y el dueño no podría volver a editar. Es el mismo criterio que repertorio y frases. |
| D-E2 | **Un escenario por sala** en el MVP (copias, plantillas y varios escenarios, para una etapa posterior). | Evita pantallas de lista y elecciones. Cubre el caso "ensayo de hoy". |
| D-E3 | **Autoguardado** con indicador de estado ("Guardando…", "Guardado", "Sin conexión: se guarda al volver") y aviso al salir si hay algo pendiente. | En el celular nadie quiere buscar un botón Guardar con el escenario a medio mover. |
| D-E4 | **Pestaña nueva "Escenario"** dentro de la sala, junto a Pedidos, Historial, Setlist y Secuencias. | Reutiliza el sistema de pestañas y el diseño de pantalla ancha ya probados. |
| D-E5 | **Catálogo inicial de 8 elementos**: Voz, Corista, Guitarra, Bajo, Teclado, Batería, Percusión, Monitor de piso, más un elemento genérico "Otro" con nombre libre (micrófono, ampli, DI, atril). | Chico, consistente y ampliable. |
| D-E6 | **Tope de 40 elementos por escenario.** | Mantiene el plano legible en un celular y el documento de Firestore muy por debajo del límite de 1 MB. |

## 3. Quién puede qué (matriz de permisos)

| Persona | Ver el escenario | Crear (primer escenario de la sala) | Editar o borrar |
|---|---|---|---|
| Dueño del escenario (cuenta registrada que lo creó) | Sí | Sí | Sí |
| Resto de la sala, con cuenta | Sí | Solo si todavía no existe | No |
| Invitado anónimo en la sala | Sí | No (D-E1) | No |
| Sonidista (cualquier sesión de la sala) | Sí | Según su sesión: igual que cualquiera | No |
| Persona de otra sala | No | No | No |
| Sin sesión | No | No | No |

Notas:
- **"Primero que crea es el dueño."** Quien crea el escenario de una sala queda como dueño; si el sonidista lo crea, es suyo. Conviene que la banda lo cree antes de compartir el código.
- **Riesgo conocido:** como las salas siguen siendo "el código es la llave", cualquier persona con cuenta registrada que entre a una sala sin escenario podría crearlo y quedar como dueña. Lo mitiga que el dueño puede **eliminar** el escenario para que otra persona lo cree de nuevo, y que la creación exige cuenta registrada. Un dueño real de sala (documento de sala con `duenoUid`) cambiaría el modelo de acceso; se deja fuera del MVP y se evalúa en la Etapa 2.
- La seguridad se valida en las reglas de Firestore, no solo en la pantalla.

## 4. Flujos de usuario

**A. Crear (dueño)**
1. En la sala, pestaña **Escenario**. Estado vacío: "Todavía no hay escenario" y botón "Crear escenario" (si no tiene cuenta registrada: "Para crearlo necesitás una cuenta").
2. Se abre el editor con el escenario vacío y el nombre editable.
3. Toca un elemento de la barra inferior, aparece en el centro; lo arrastra a su lugar.
4. Toca un elemento: se abre su ficha (nombre, integrante, canal, micrófono o conexión, notas) y el botón Eliminar.
5. Todo se guarda solo. Sale con "Atrás".

**B. Consultar (sonidista y resto)**
1. Pestaña **Escenario**: ve el plano de solo lectura con nombres.
2. Toca un elemento: ve su ficha (sin poder editar).
3. Ve un resumen: "8 elementos, 3 sin canal asignado".
4. "Ver como lista": mismo contenido en una lista, pensada también para lectores de pantalla.

**C. Editar con otro dispositivo o en dos pestañas**
Al guardar se verifica una versión. Si el escenario cambió en otro lado, aparece "El escenario cambió en otro dispositivo" con **Recargar** (se pierde lo no guardado). Como solo edita el dueño, es un caso raro.

**D. Sin conexión**
- Consultar: se ve lo último descargado (caché de Firestore).
- Editar: se permite; el indicador dice "Sin conexión: se guarda al volver". Al volver la red se envía solo. No se promete edición colaborativa sin internet.

**E. Eliminar escenario (dueño)**
Confirmación: "¿Eliminar el escenario de esta sala? No se puede deshacer." Libera la sala para crear otro.

## 5. Estados de pantalla a diseñar

| Estado | Qué se ve |
|---|---|
| Cargando | Indicador de progreso en el área del plano |
| Vacío (sin escenario) | Texto invitando a crearlo y el botón, o "Todavía no hay escenario" si no puede crearlo |
| Plano vacío (recién creado) | "Tocá un elemento de abajo para agregarlo" |
| Error de lectura | "No se pudo cargar el escenario" y Reintentar |
| Guardando / guardado / pendiente | Indicador pequeño arriba, junto al nombre |
| Sin permiso de edición | Modo consulta, sin barra de elementos ni arrastre; cartel "Solo el dueño puede editar" |
| Conflicto de versión | Aviso con Recargar |
| Tope de 40 | "Llegaste al máximo de 40 elementos" |

## 6. Catálogo y datos de cada elemento

| Tipo | Ícono propuesto | Nombre por defecto |
|---|---|---|
| Voz | micrófono | Voz |
| Corista | micrófono con "+" | Corista |
| Guitarra | guitarra | Guitarra |
| Bajo | bajo | Bajo |
| Teclado | teclado | Teclado |
| Batería | batería | Batería |
| Percusión | conga o pandero | Percusión |
| Monitor de piso | cuña | Monitor |
| Otro | forma genérica | (nombre libre) |

Datos por elemento (todos opcionales salvo el tipo y la posición):

| Campo | Límite | Nota |
|---|---|---|
| Nombre visible | 40 caracteres | por defecto, el del tipo |
| Integrante | 40 | texto libre |
| Canal | número 1 a 99 | "sin canal" se marca como información incompleta |
| Micrófono o conexión | 40 | texto libre (por ejemplo "SM58", "DI", "línea") |
| Notas | 200 | observaciones técnicas |
| Posición | proporción 0 a 1000 en cada eje | independiente del tamaño de pantalla |

**No depender del color:** cada tipo se distingue por **forma e ícono, y además por la etiqueta de texto**.

## 7. Navegación y pantallas

- **Celular:** pestaña Escenario con el plano arriba y una barra inferior de elementos; la ficha del elemento sube como panel inferior.
- **Pantalla ancha (≥ 1000 px):** el plano a la izquierda y la ficha a la derecha (se aprovecha el diseño de sala ancha existente).
- **Controles táctiles de al menos 48 px;** el elemento se selecciona sin precisión excesiva.
- Mantiene paletas, modo claro y oscuro, y los 5 idiomas (textos nuevos en las 5 traducciones, con las pruebas de traducción existentes).

## 8. Fuera del MVP

Varios escenarios, plantillas y copias por evento, medidas en metros, grilla, rotación de elementos, deshacer varios pasos, propuestas del sonidista, notas del sonidista, Input List, Rider PDF, monitoreo y eventos (etapas 5 en adelante).

## 9. Criterios de aceptación de la Etapa 1

- [x] El dueño aprueba las propuestas D-E1 a D-E6 (aprobadas todas, sin cambios).
- [x] Maquetas del editor y de la vista de consulta presentadas junto con las propuestas y aprobadas con ellas.
- [x] No quedan ambiguos propietario, permisos ni flujo principal.
- [x] Queda por escrito lo que se deja afuera del MVP.

## 10. Para la Etapa 2 (diseño técnico, sin decidir todavía)

- Documento único `salas/{codigo}/escenario/principal` con `duenoUid`, `version`, nombre y la lista de elementos (con tope de 40), para guardar y versionar de forma atómica.
- Reglas de Firestore: lectura con sesión y código, como el setlist; creación solo con cuenta registrada y con `duenoUid` igual al propio uid; actualización y borrado solo del dueño; validación de tipos, largos y cantidad.
- Pruebas de reglas: otra sala, anónimo, no dueño, tope de elementos, versión.
- El Worker, R2 y Firebase Storage **no** participan: son datos estructurados de Firestore.
