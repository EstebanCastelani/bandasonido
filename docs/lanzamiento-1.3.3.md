# Lanzamiento de la 1.3.3 (código 8): lista para publicar

Estado al 2-dic-2026: **armada y probada con pruebas automáticas, sin publicar y sin probar en un celular.** Nada de lo de abajo se hizo todavía.

## Lo que ya está listo

| Qué | Dónde |
|---|---|
| Código y versión 1.3.3+8 (`pubspec.yaml` y `kVersionApp`) | rama `desarrollo` |
| Web de producción compilada | `frontend/build/web` (versión 1.3.3, build 8) |
| Paquete para Play, firmado con la clave de subida (SHA-1 `54:41:5C:BC:…:AD:15`) | `C:\Users\Esteban\Downloads\SoundCheckPro-1.3.3-codigo8.aab` |
| Símbolos para leer errores de esta versión | `Documents\simbolos-sound-check-pro\1.3.3+8` |
| Pruebas | 590 de la app, 70 del Worker, 72 de reglas: todas pasan |

## Antes de publicar: probar en el celular (30 min)

Con una compilación de depuración (`flutter build apk --debug`) o la de prueba cerrada:

1. **Estadísticas:** aparece el aviso "¿Nos ayudás a mejorar?" una sola vez; "No, gracias" lo cierra y queda apagado; el interruptor en Configuración funciona.
2. **Cambio de tono** con 2 o 3 canciones tuyas: `C G Am F` +3 debe dar `Eb Bb Cm Ab`; una canción con sostenidos escritos los conserva.
3. **Sala de ejemplo** (menú ☰): los 3 pasos y el botón "Unirme a una sala real".
4. **Acerca de:** versión 1.3.3, "Reportar un problema" abre el correo con los datos técnicos.
5. **Mensaje del sonidista:** aparece como tarjeta arriba y no tapa los acordes.
6. **Sin conexión del sonidista:** poner el celular en modo avioneta con la consola abierta; debe salir el cartel.
7. **Pendientes de la 1.3.2:** subir varios PDF a "Mi repertorio", cuenta sin Pro y aviso de correo sin verificar.

## Publicar, en este orden

1. **Reglas de Firestore** (desde la raíz del repo): `firebase deploy --only firestore:rules`. Ya traen la validación de pedidos. Si algo falla, restaurar `firestore.rules` desde Git y publicar de nuevo.
2. **Web en Cloudflare** (incluye la política de privacidad nueva): `cd frontend && flutter build web --release --dart-define=R2_WORKER_URL=https://sound-check-pro-archivos.sound-check-pro-archivos.workers.dev` y `cd ../web-hosting && npx wrangler deploy`. Verificar `…/version.json` y `…/privacidad`.
3. **GitHub:** unir `desarrollo` a `main` (la CI corre formato, análisis y pruebas) y etiquetar `v1.3.3`.
4. **Google Play:** subir el `.aab` en Pruebas → Prueba cerrada → Alpha → Crear nueva versión (el archivo pesa más de 10 MB: hay que elegirlo a mano). Pegar las notas de abajo y enviar a revisión.
5. **Play Console → Contenido de la aplicación → Seguridad de los datos:** agregar "Actividad en la aplicación" (opcional, Análisis, no se comparte, sin identificador de publicidad). Detalle en `PLAY_STORE.md` §5.

## Notas de la versión para Play (≤ 500 caracteres por idioma)

```
<es-419>
Novedades de la 1.3.3:
• Cambio de tono con la ortografía correcta (Eb en vez de D#).
• Sala de ejemplo para practicar sin sala real.
• Pantalla Acerca de con soporte y reporte de problemas.
• Mensajes del sonidista como tarjeta que no tapa los acordes.
• Aviso de sin conexión en el panel del sonidista.
• Estadísticas anónimas opcionales (apagadas por defecto).
</es-419>
<en-US>
What's new in 1.3.3:
• Key changes with correct spelling (Eb instead of D#).
• Example room to practice without a real room.
• About screen with support and problem reports.
• Sound engineer messages as a card that doesn't cover chords.
• No-connection notice on the sound engineer panel.
• Optional anonymous usage statistics (off by default).
</en-US>
<fr-FR>
Nouveautés de la 1.3.3 :
• Changement de tonalité avec la bonne orthographe (Eb au lieu de D#).
• Salle d'exemple pour s'entraîner sans vraie salle.
• Écran À propos avec support et signalement de problèmes.
• Messages de l'ingénieur du son en carte qui ne cache pas les accords.
• Avis d'absence de connexion sur le panneau de l'ingénieur du son.
• Statistiques anonymes facultatives (désactivées par défaut).
</fr-FR>
<it-IT>
Novità della 1.3.3:
• Cambio di tonalità con l'ortografia corretta (Eb invece di D#).
• Sala di esempio per esercitarsi senza una sala vera.
• Schermata Informazioni con assistenza e segnalazione di problemi.
• Messaggi del fonico come scheda che non copre gli accordi.
• Avviso di assenza di connessione nel pannello del fonico.
• Statistiche anonime facoltative (disattivate per impostazione predefinita).
</it-IT>
<pt-BR>
Novidades da 1.3.3:
• Troca de tom com a grafia correta (Eb em vez de D#).
• Sala de exemplo para praticar sem uma sala real.
• Tela Sobre com suporte e relato de problemas.
• Mensagens do técnico de som como cartão que não cobre os acordes.
• Aviso de sem conexão no painel do técnico de som.
• Estatísticas anônimas opcionais (desativadas por padrão).
</pt-BR>
```

## Después de publicar

- Si algo sale mal con las reglas: restaurar `firestore.rules` desde Git y publicar de nuevo.
- Si algo sale mal con la web: rollback con el tag anterior (`OPERACION.md` §2).
- Mirar Crashlytics a los 2 o 3 días.
- Borrar la rama local `respaldo-pre-1.3.2` y `docs/respaldo-frases-esteban-2026-11-15.txt` si ya no los necesitás.
