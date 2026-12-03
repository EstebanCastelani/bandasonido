# Solicitud de acceso a producción: borrador

Preparado el 2-dic-2026. Preguntas según la [ayuda de Google](https://support.google.com/googleplay/android-developer/answer/14151465?hl=es-419#production). **Cada respuesta es una declaración tuya:** corregí lo que no sea cierto y completá lo marcado con `[COMPLETAR]`. No envíes la solicitud con corchetes.

## 0. Arreglar ANTES de pedir producción

La versión en Play (1.3.3) **ya no permite entrar como invitado**, pero Play Console todavía dice que sí. Con esos datos el revisor no puede entrar y la app puede ser rechazada.

### 0.1 Contenido de la aplicación → Datos de inicio de sesión
Hoy hay una entrada "Guest access (no account needed)". Reemplazarla:

1. Crear vos una **cuenta de prueba con correo y contraseña** (no una personal), verificar su correo y dejarle una sala y un grupo del Cronograma con datos de ejemplo.
2. Cargar esa cuenta en el formulario:
   - **Nombre:** `Test account`
   - **Usuario / contraseña:** los de la cuenta de prueba (solo en Play Console, no en el repositorio).
   - **Instrucciones:**

> An account is required. On the welcome screen, sign in with the email and password provided (do not use "Continue with Google"). On the home screen tap "CREATE NEW ROOM", enter a name, choose a role and create the room. You can then send requests, use the setlist, charts and tracks. All features are free during the launch; there are no purchases.

Antes de guardar, probá esas instrucciones en el celular con la app en inglés y corregí los nombres de los botones si difieren.

### 0.2 Ficha de Play Store (última actualización: 17-nov)
En español, reemplazar:

> Creá una sala y compartí el código o el QR. Cualquiera entra como invitado, sin registrarse. También podés escanear el QR desde la app.

por:

> Creá una sala y compartí el código o el QR. Cada integrante entra con su cuenta de Google o de correo. También podés escanear el QR desde la app.

Si hay ficha en inglés, reemplazar "Anyone can join as a guest, no sign-up needed." por "Each band member signs in with a Google or email account."

Opcional, para sumar el Cronograma (ya está en la versión publicada):

> CRONOGRAMA DEL GRUPO
> Armá las fechas del mes, asigná quién participa y en qué canal, y cada integrante ve el cronograma al entrar con su correo.

### 0.3 Revisar "Seguridad de los datos" (última actualización: 19-nov)
La 1.3.3 sumó estadísticas opcionales de uso (apagadas por defecto). Hay que declarar "Actividad en la aplicación" como opcional; la fila está en `PLAY_STORE.md`.

## 1. Acerca de la prueba cerrada

**¿Qué tan fácil fue reclutar verificadores?** (opción) `[COMPLETAR: elegí la que sea cierta]`

**Participación: ¿usaron todas las funciones? ¿se parece al uso esperado en producción?**

> Los testers son músicos, cantantes y sonidistas, el público de la app. Usaron salas, pedidos al sonidista, setlist y cronograma de grupos [COMPLETAR: dejá solo lo que realmente usaron]. No todos usaron funciones como secuencias de audio o cifrados. El uso fue similar al esperado: ensayos y reuniones de bandas.

**Comentarios recibidos y cómo se recopilaron**

> Recibimos comentarios directamente de los testers [COMPLETAR: WhatsApp / en persona / correo]. Principales: integrantes que no veían su cronograma, la sesión que parecía cerrarse en un celular lento y [COMPLETAR]. Play Console no registró comentarios privados.

## 2. Acerca de la app

**Público objetivo**

> Bandas, grupos de música de iglesias y equipos de sonido en Argentina y otros países de habla hispana: músicos, cantantes y sonidistas mayores de 13 años que ensayan o tocan en vivo.

**Propuesta de valor**

> Los músicos le piden cambios al sonidista desde el celular, sin señas ni gritos, y ven cuándo se atendieron. Además comparten setlist, cifrados, pistas y el cronograma del grupo en una sola app.

**Instalaciones estimadas el primer año:** elegir el rango más bajo que incluya algunos miles `[COMPLETAR según tu expectativa]`. Referencia: 34 usuarios con la app instalada al 30-nov, todos en Argentina.

## 3. Preparación para producción

**Cambios hechos a partir de la prueba**

> Cronograma: aviso con la cuenta usada y de verificar el correo, y sugerencia ante correos mal escritos. Arreglo de la sesión que parecía cerrarse. Nombres únicos por sala, mensajes del sonidista, aviso de sin conexión, ayudas en pantalla y arreglos en celulares chicos.

**¿Cómo determinaste que está lista?**

> Pruebas automáticas de la app, el servidor y las reglas de seguridad, pruebas en celular real y web, y uso por los testers durante 14 días. Se corrigieron los problemas detectados y la política de privacidad y las declaraciones de datos están publicadas.

Antes de afirmarlo:
- Según `CHANGELOG.md`, parte de las novedades de la 1.3.3 no se había probado en celular (estadísticas opcionales, sala de ejemplo, Acerca de, mensajes como tarjeta, aviso de sin conexión, ortografía de acordes). Probalas.
- "No aparece el cronograma" volvió a pasar con tres cuentas: una por el correo mal cargado en el grupo y dos con cuenta de correo, probablemente sin verificar.
- Comprobá en Play Console los fallos y ANR (Android vitals); no los revisé.
- Abrí la política de privacidad publicada y confirmá que incluya las estadísticas opcionales (2-dic-2026); no lo comprobé.

## Orden sugerido
1. Hacer 0.1, 0.2 y 0.3.
2. Esperar a que el panel marque 14 de 14 días (el 2-dic marcaba 13). No pausar el canal ni quitar testers.
3. Completar los `[COMPLETAR]` y tocar **Solicitar acceso a producción**. La revisión suele tardar 7 días o menos.
