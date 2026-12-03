# Etapa 11: estabilización y plan de lanzamiento (Escenario y shows)

Fecha: 2-dic-2026. Rama `desarrollo`. **Nada está publicado.** Aprobar este
documento no autoriza ningún despliegue: reglas, Worker, web y Android necesitan
cada uno una orden explícita.

## 1. Informe de pruebas

### Hecho (automático, en la PC)
| Comprobación | Resultado |
|---|---|
| `dart format` | Sin cambios |
| `flutter analyze --no-fatal-infos` | 12 avisos informativos anteriores (`cronograma_test.dart`) |
| `flutter test` | 883 pasan |
| `node --test` en `worker/` | 75 pasan |
| `npm test` en `rules-tests/` (emulador) | 114 pasan, incluidas 7 de contrato app–reglas |
| `flutter build web --release` | Compila |
| `flutter build apk --debug` | Compila |

Las pruebas de pantalla cubren 5 idiomas, 320 px con letra al doble, y contraste y
áreas táctiles en las 7 paletas para las pantallas nuevas.

### Defectos encontrados y corregidos en esta etapa
1. Al eliminar la cuenta se borraba el escenario pero **no sus eventos ni las
   notas**; los eventos quedaban sin que nadie pudiera borrarlos.
2. Tampoco se borraban las preferencias de monitoreo de la cuenta.
3. El historial de salas podía descartar como caducada una sala que solo tenía
   escenario.

Antes (Etapa 6) se había corregido que la Input List no se guardaba. De ahí salió
la prueba de contrato.

Los puntos 1 a 3 **no tienen prueba automática propia**: son llamadas directas a
Firestore. Se verifican con los casos M-11 y M-12.

### No hecho
- **No se probó en ningún dispositivo real ni en un navegador con datos reales.**
- No se probó con dos cuentas, sin conexión, ni el visor y el compartir del PDF.

## 2. Pruebas manuales antes de publicar

Preparación: las reglas nuevas tienen que estar publicadas (o usar un proyecto de
prueba): con las reglas actuales de producción las pantallas nuevas no pueden
leer ni escribir. Usar una sala nueva, dos cuentas (A dueña, B) y un invitado.

| # | Prueba | Esperado | Web | Android |
|---|---|---|---|---|
| M-01 | A crea el escenario, agrega y arrastra elementos | Se guarda solo; B lo ve en vivo | ☐ | ☐ |
| M-02 | A edita en dos dispositivos a la vez | Aviso de conflicto y Recargar | ☐ | ☐ |
| M-03 | A genera la Input List, cierra la app y vuelve a entrar | **Los canales siguen** | ☐ | ☐ |
| M-04 | El invitado deja una nota en un canal | A la ve | ☐ | ☐ |
| M-05 | Rider PDF: ver y compartir (A y B) | Se ve legible; se comparte o descarga | ☐ | ☐ |
| M-06 | B y el invitado guardan monitoreo | Aparecen en el resumen | ☐ | ☐ |
| M-07 | A crea un evento, fija la versión y cambia el escenario | El evento no cambia | ☐ | ☐ |
| M-08 | A vincula un grupo del Cronograma con reunión ese día | "Hay reunión ese día" | ☐ | ☐ |
| M-09 | Cronómetro en dos dispositivos: iniciar, pausar, finalizar | Mismo tiempo (diferencia de 1–2 s); B no controla; aviso y vibración al cambiar de bloque | ☐ | ☐ |
| M-10 | Sin conexión: A edita, vuelve la conexión | Aviso "sin conexión" y después se guarda | ☐ | ☐ |
| M-11 | A elimina su cuenta (cuenta de prueba) | En la consola no quedan escenario, notas, eventos ni su monitoreo | ☐ | ☐ |
| M-12 | Historial con una sala vieja que solo tiene escenario | No se quita del historial | ☐ | ☐ |
| M-13 | Sala distinta con la misma cuenta B | No ve nada de la otra sala | ☐ | ☐ |
| M-14 | Celular chico con letra grande, y TalkBack en Escenario | Todo alcanzable y con etiquetas | — | ☐ |
| M-15 | Pedidos, setlist, secuencias y Cronograma | Funcionan como antes | ☐ | ☐ |

### Resultados en celular (3-dic-2026)
Redmi con Android 15, app de pruebas aparte contra emuladores locales (no
Firebase real). La columna Web de la tabla sigue sin pasar; "segundo músico"
fue un programa que escribe con su propia sesión, no otra pantalla.

| # | Resultado en Android |
|---|---|
| M-01 | Pasa tras corregir: **arrastrar no funcionaba** (cambiaba de pestaña o desplazaba la lista) |
| M-03 | Pasa: los 8 canales siguen al reabrir |
| M-04 | Pasa en el celular de la dueña: la nota del segundo músico aparece en vivo |
| M-05 | Pasa: vista previa y compartir con el nombre `rider-….pdf` |
| M-06 | Pasa en el celular de la dueña: su monitoreo aparece en el resumen |
| M-07 | Pasa: con la versión fijada, un elemento nuevo no entra en el evento |
| M-09 | Parcial: iniciar, pausar y finalizar se guardan; no se comparó con otra pantalla |
| M-10 | Pasa: "Sin conexión: se guarda al volver" y se guarda al reconectar |
| M-11 | Pasa: se borran su escenario, notas y eventos; queda el monitoreo del otro músico |

Además: el segundo músico no pudo editar el escenario ni crear eventos (403).
**Sin pasar:** M-02, M-08, M-12, M-13, M-14, M-15 y toda la columna Web.

### Segunda tanda: celular y web a la vez (3-dic-2026)
Celular (dueña) y web `--release` (segundo músico) contra emuladores locales.

| # | Resultado |
|---|---|
| M-01 | Pasa: la web ve en vivo lo que agrega el celular |
| M-02 | Pasa tras corregir: avisa y no pisa lo del otro dispositivo (el "otro" fue un programa) |
| M-04 | Pasa: la nota escrita en la web aparece en el celular |
| M-05 | Web: la vista previa se ve legible (no se probó descargar) |
| M-06 | Pasa: el monitoreo guardado en la web aparece en el celular |
| M-08 | Pasa: "hay reunión ese día" (grupo y reunión cargados en el emulador) |
| M-09 | Pasa: mismo tiempo en las dos pantallas y la web no controla; sin probar el aviso de cambio de bloque |
| M-12 | Pasa: la sala vieja con escenario queda; la vieja vacía se quita |
| M-13 | Pasa: en otra sala no se ve nada del escenario anterior |
| M-15 | Parcial: pedido web → celular → atendido, y setlist en el celular. Sin probar secuencias |

Defectos corregidos en M-02: al recargar (o al llegar un cambio de otro
dispositivo) los campos de texto seguían mostrando lo anterior, y ante un
conflicto se ofrecía además "Reintentar", que no servía.

**Sin pasar:** M-14 (letra grande y TalkBack), secuencias de M-15, aviso de
cambio de bloque, y crear/editar como dueña desde la web.

### Letra grande (3-dic-2026)
Redmi con la letra del sistema en 1,5 (restaurada a 1,0 al terminar).

| # | Resultado |
|---|---|
| M-14 | Letra grande: pasan el plano, la Input List, Monitoreo y la ficha del evento; todo se alcanza deslizando. Detalle menor: en el selector "Monitor" se recorta apenas la parte baja de las letras |

**M-14 sin pasar:** TalkBack.

Desde esta versión la pestaña **Escenario viene desactivada** y se activa en
"Elegir qué ver en la sala"; para las pruebas de arriba hay que activarla
primero en cada dispositivo.

## 3. Antes de publicar
- ☐ Subir la versión (hoy el CHANGELOG la llama 1.3.4, en preparación; el último
  código publicado es 8).
- ☐ Revisar el texto nuevo de la política de privacidad (`frontend/web/privacidad.html`).
- ☐ Revisar la ficha de **Seguridad de los datos** en Play: hay contenido nuevo
  escrito por la persona (nombres de integrantes, lugar y notas de eventos, todo
  texto libre; no se usa la ubicación del dispositivo). Confirmar que las
  categorías declaradas lo cubren. Sigue pendiente además "Interacciones con la
  aplicación" de la versión 1.3.3.
- ☐ Decidir el correo de contacto de la política (BACKLOG B-50).
- ☐ Pasar la matriz del punto 2.

## 4. Orden de publicación (cada paso con su orden explícita)
1. **Reglas de Firestore.** Los cambios solo agregan rutas y campos nuevos; la app
   publicada sigue funcionando igual.
2. **Worker** (limpieza de las colecciones nuevas).
3. **Web** (incluye la política de privacidad).
4. **Android** (AAB firmado; lo sube el dueño a Play).

## 5. Vuelta atrás
| Pieza | Cómo | Efecto sobre los datos |
|---|---|---|
| Reglas | Restaurar `firestore.rules` del tag `v1.3.3` y publicar reglas | Lo guardado en las rutas nuevas queda sin acceso, no se borra |
| Worker | Volver a publicar el Worker desde `v1.3.3` | Las colecciones nuevas dejarían de limpiarse |
| Web | GitHub Actions → *Run workflow* con ref `v1.3.3` (ver `OPERACION.md` §2) | La versión anterior ignora los datos nuevos |
| Android | Play no permite bajar de versión: detener el lanzamiento o publicar un código mayor | — |

Orden para volver atrás: web y Android primero, reglas al final.

## 6. Riesgos abiertos
- Sin pruebas en dispositivos reales (el mayor).
- El cronómetro depende de la hora de cada dispositivo.
- Eventos, monitoreo y notas se guardan con "gana la última escritura".
- Cualquiera con el código de la sala ve el escenario, el monitoreo y los eventos
  (mismo modelo que los pedidos).
- BACKLOG B-46 a B-50.
