# Pruebas de las reglas de Firestore

Prueban `../firestore.rules` (incluye la validación de la forma y el tamaño de los pedidos) contra el emulador de Firestore. No tocan la base real ni necesitan cuenta de Firebase: el proyecto es `demo-soundcheck`.

## Cómo correrlas

Hace falta Node, Java y `firebase-tools` (`npm i -g firebase-tools`). La primera vez el comando baja el emulador (≈ 60 MB).

```bash
cd rules-tests
npm install
npm test
```

Son 72 pruebas (~5 s): acceso a sala, presencia y mensajes, perfil, repertorio, tono, cronograma de grupos, colecciones cerradas y la validación de pedidos (campos permitidos, tipos, largos, "Deshacer", no cambiar el texto ni el autor).

## Qué hace la propuesta

Solo cambia el bloque `salas/{salaId}/pedidos/{pedidoId}`:

- **Crear**: solo los campos que escribe la app (`sala_id`, `nombre`, `rol`, `pedido`, `atendido`, `urgente`, `respuesta`, `createdAt` y `visto`, que entra porque "Deshacer" vuelve a crear el pedido completo); `nombre`, `rol` y `pedido` obligatorios y de tipo texto; `pedido` de 1 a 300 caracteres; `nombre` y `rol` de hasta 100; `respuesta` de hasta 1000.
- **Actualizar**: solo `atendido`, `respuesta` y `visto`; no se puede cambiar el texto ni el autor del pedido.
- Leer y borrar quedan igual (hace falta sesión).

> La propuesta que estaba en `OPERACION.md` §6 tenía la lista de campos sin `visto` y habría roto "Deshacer" en un pedido ya visto por el sonidista. Estas pruebas lo atraparon antes de publicar nada.

## Publicar
1. Las reglas `firestore.rules` solo rigen cuando se publican: `firebase deploy --only firestore:rules` desde la raíz (ver `OPERACION.md` §6). Para volver atrás, restaurar `firestore.rules` desde Git y publicar de nuevo.
2. Los topes que exigen las reglas tienen que estar también en la app: pedido a mano 200 (`kMaxCaracteresPedido`), respuesta del sonidista 300, nombre 60 (`kMaxCaracteresNombre`, desde la 1.3.3). Las reglas aceptan hasta 300, 1000 y 100.
3. Las reglas de `storage.rules` no se prueban acá.
