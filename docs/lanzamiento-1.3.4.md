# Lanzamiento de la 1.3.4 (código 9): lista para publicar

Estado al 3-dic-2026: **armada, sin publicar**. Nada de la sección "Publicar" se hizo.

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
