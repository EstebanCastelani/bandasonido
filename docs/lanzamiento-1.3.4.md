# Lanzamiento de la 1.3.4 (código 9): lista para publicar

Estado al 3-dic-2026: **armada**. De la sección "Publicar" está hecho solo el paso 1: **las reglas de Firestore se publicaron el 3-dic** (se comprobó en la consola que las activas son idénticas a `firestore.rules` del commit `b0f994e`; las anteriores eran las de `v1.3.3`). **El Worker se publicó el 3-dic con los tres borrados en "false"** (versión `2bd9c208…`, pasados con `--var`; `wrangler.toml` no cambió). Vuelta atrás: `npx wrangler rollback 16e55167-e1c3-4cba-acde-94a6e58253db`. Primeras pasadas (3-dic, solo listar): Cronograma 0 fechas vencidas; invitados 65 cuentas, 0 para borrar; salas en curso (5 revisadas, 2 candidatas, 72 pendientes), sin errores. Falta y publicar de nuevo con `BORRAR_ANONIMOS` y `BORRAR_FECHAS` en "true". **La web 1.3.4 se publicó el 3-dic** (versión de Cloudflare `7709682c…`; se comprobó `version.json` y la política del 3-dic). Vuelta atrás: en `web-hosting/`, `npx wrangler rollback db8cf9c8-e2e6-4b8c-ae0c-3f2879f3bbe1`. En Play, el 9 (1.3.4) está **guardado como borrador** en Alpha, sin enviar. GitHub y el envío en Play: pendientes.

**Borrados reactivados el 3-dic** (Worker `b7bfeb8f…`): `BORRAR_ANONIMOS` y `BORRAR_FECHAS` en "true", `BORRAR_SALAS` en "false". No se limpió la tabla `tareas`: las pasadas de este período ya estaban hechas, así que la próxima de invitados es el 11-dic y la del Cronograma en enero.

## Lo que ya está listo

| Qué | Dónde |
|---|---|
| Código y versión 1.3.4+9 (`pubspec.yaml` y `kVersionApp`) | rama `desarrollo` |
| Web de producción compilada | `frontend/build/web` (versión 1.3.4, build 9) |
| Paquete para Play, firmado con la clave de subida (SHA-1 `54:41:5C:BC:…:AD:15`) | `C:\Users\Esteban\Downloads\SoundCheckPro-1.3.4-codigo9.aab` |
| Símbolos para leer errores de esta versión | `Documents\simbolos-sound-check-pro\1.3.4+9` |
| Pruebas | 954 de la app, 92 del Worker y 114 de reglas: todas pasan |

## Probado y sin probar

En un Redmi y en la web, **contra emuladores locales** (no contra Firebase real):
ver `docs/etapa-11-estabilizacion.md`.

Sin probar:
- El `.aab` de release instalado en un celular.
- "Continuar con Google" en la pantalla de verificación (hace falta una cuenta real).
- La actualización desde Google Play (solo se puede con esta versión instalada desde Play y otra posterior publicada).
- Secuencias de audio, TalkBack, aviso de cambio de bloque del cronómetro, aviso de sala con escenario en la web y en pantallas anchas.

## Antes de publicar

1. **Avisar a la banda:** quien tenga cuenta con correo y contraseña sin verificar no podrá entrar hasta verificar. No actualizar justo antes de un show.
2. **Cuenta de prueba para Google**, con correo verificado, cargada en "Datos de inicio de sesión" (ver `docs/play-store/borrador-acceso-produccion.md`).
3. **Ficha de Play:** quitar "Cualquiera entra como invitado, sin registrarse".
4. Revisar la política de privacidad (`frontend/web/privacidad.html`, 3-dic): suma Escenario, monitoreo y eventos, y deja el modo invitado solo para versiones viejas.

## Publicar, en este orden

1. **Reglas de Firestore** (raíz del repo): `firebase deploy --only firestore:rules`. Sin esto el Escenario no funciona.
2. **Worker** (`worker/`, `npx wrangler deploy`). **Cuidado:** en las primeras horas hace las pasadas del período y con `BORRAR_ANONIMOS` y `BORRAR_FECHAS` en "true" borra sin vuelta atrás. Recomendado: publicar primero con ambos en "false", revisar los registros, volver a "true", publicar de nuevo y ejecutar en D1 `DELETE FROM tareas WHERE nombre IN ('invitados', 'cronogramas')`.
3. **Web en Cloudflare** (incluye la política): `cd frontend && flutter build web --release --dart-define=R2_WORKER_URL=https://sound-check-pro-archivos.sound-check-pro-archivos.workers.dev` y `cd ../web-hosting && npx wrangler deploy`. Verificar `…/version.json` y `…/privacidad`. No usar `--profile`.
4. **GitHub:** unir `desarrollo` a `main` y etiquetar `v1.3.4`.
5. **Google Play:** Prueba cerrada → Alpha → Crear nueva versión, elegir el `.aab` a mano, pegar las notas y enviar a revisión. No pausar el canal ni quitar testers si todavía no se aprobó el acceso a producción.
6. **Seguridad de los datos:** confirmar que las categorías declaradas cubren el texto que escribe la persona (nombres de integrantes, lugar y notas de eventos). No se usa la ubicación del dispositivo. Si quedó pendiente de la 1.3.3, sumar "Actividad en la aplicación" (opcional).

## Notas de la versión para Play (≤ 500 caracteres por idioma)

```
<es-419>
Novedades de la 1.3.4:
• Escenario de la sala: plano, lista de canales, Rider PDF, monitoreo y eventos con cronómetro. Se activa en «Elegir qué ver en la sala».
• Las cuentas con correo y contraseña deben verificar el correo.
• La app te ofrece actualizar cuando hay versión nueva.
• Correcciones y mejoras.
</es-419>
<en-US>
What's new in 1.3.4:
• Room stage: stage plot, input list, rider PDF, monitoring and events with a stopwatch. Turn it on in “Choose what to see in the room”.
• Email and password accounts must verify their email.
• The app offers to update when a new version is out.
• Fixes and improvements.
</en-US>
<fr-FR>
Nouveautés de la 1.3.4 :
• Scène de la salle : plan, liste des canaux, Rider PDF, retours et évènements avec chronomètre. À activer dans « Choisir ce qu’on voit dans la salle ».
• Les comptes e-mail et mot de passe doivent vérifier l’e-mail.
• L’appli propose la mise à jour dès qu’elle existe.
• Corrections et améliorations.
</fr-FR>
<it-IT>
Novità della 1.3.4:
• Palco della sala: pianta, lista canali, Rider PDF, monitor ed eventi con cronometro. Si attiva in «Scegli cosa vedere nella sala».
• Gli account con email e password devono verificare l’email.
• L’app propone l’aggiornamento quando c’è una nuova versione.
• Correzioni e miglioramenti.
</it-IT>
<pt-BR>
Novidades da 1.3.4:
• Palco da sala: plano, lista de canais, Rider PDF, monitoramento e eventos com cronômetro. Ative em “Escolher o que ver na sala”.
• Contas com e-mail e senha precisam verificar o e-mail.
• O app oferece a atualização quando há versão nova.
• Correções e melhorias.
</pt-BR>
```

## Si algo sale mal
Ver `docs/etapa-11-estabilizacion.md` §5 (vuelta atrás con el tag `v1.3.3`). Orden: web y Android primero, reglas al final. Mirar Crashlytics a los 2 o 3 días.
