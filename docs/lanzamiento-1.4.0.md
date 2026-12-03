# Lanzamiento de la 1.4.0 (código 10)

Estado al 3-dic-2026: **enviada a revisión de Google** (7 cambios: versión 10 en la prueba cerrada Alpha, ficha en 5 idiomas y Seguridad de los datos; instrucciones para revisores actualizadas). Reemplazó al borrador 1.3.4 (código 9). Publicación gestionada desactivada: al aprobarse llega sola a los testers.

## Qué trae respecto de la 1.3.4
- Invitación al cronograma por enlace o QR, con aprobación. En Android el enlace abre la app.
- Salas automáticas por fecha (interruptor por cronograma, apagado de entrada) y "Mis próximas fechas".
- Android: lo compartido por otras apps se lee solo de su proveedor y con tope; sin copias de seguridad del sistema.

## Armado y probado
- Paquete firmado con la clave de subida (SHA-1 `54:41:5C:BC:…:AD:15`): `C:\Users\Esteban\Downloads\SoundCheckPro-1.4.0-codigo10.aab`.
- Símbolos: `Documents\simbolos-sound-check-pro\1.4.0+10`.
- 981 pruebas de la app, 93 del Worker y 119 de reglas: todas pasan.
- En el celular (build firmado con la clave de depuración): abre, el enlace de invitación abre la app (forzado con adb) y compartir texto ofrece subirlo. Compartir un **archivo** (PDF) desde otra app lo probó el dueño: funciona.

## Ya publicado
- Reglas de Firestore (con invitaciones y salas) y Worker.
- Web de Cloudflare **1.4.0** con la política de privacidad nueva (3-dic, versión `aaab5c6e-11cb-463a-b080-bf87b18dc609`; comprobados `version.json`, `/privacidad` y `assetlinks.json`). Vuelta atrás: `npx wrangler rollback 09356ae8-9190-4a3f-b3b0-958b89fe3ceb` en `web-hosting/`.

## Falta
1. **GitHub**: commit, subir `desarrollo`, unir a `main` y etiquetar `v1.4.0` (unir ya no publica la web).
2. **Google**: esperar el resultado de la revisión. Con la 1.4.0 aprobada y probada, pedir el acceso a producción (`docs/play-store/borrador-acceso-produccion.md`; el 3-dic los tres requisitos figuraban cumplidos).

## Después de instalar desde Play, probar
- Tocar un enlace de invitación: tiene que abrir la app sin configurar nada.
- "Compartir → Sound Check Pro" con un PDF desde otra app.
- Una invitación real entre dos cuentas, y entrar a la sala de una fecha.

## Notas de la versión para Play

```
<es-419>
Novedades de la 1.4.0:
• Cronograma: invitá integrantes con un enlace o QR y aprobalos, sin escribir correos.
• Salas automáticas para cada fecha, si las activás en el cronograma.
• «Mis próximas fechas» en Mis salas.
• Escenario de la sala y verificación de correo en las cuentas con contraseña.
• Mejoras de seguridad y correcciones.
</es-419>
<en-US>
What's new in 1.4.0:
• Schedule: invite members with a link or QR code and approve them, no typing of emails.
• Automatic rooms for each date, if you turn them on in the schedule.
• “My upcoming dates” in My rooms.
• Room stage, and email verification for password accounts.
• Security improvements and fixes.
</en-US>
<fr-FR>
Nouveautés de la 1.4.0 :
• Planning : invitez des membres par lien ou QR et approuvez-les, sans saisir d’e-mails.
• Salles automatiques pour chaque date, si vous les activez.
• « Mes prochaines dates » dans Mes salles.
• Scène de la salle et vérification de l’e-mail pour les comptes avec mot de passe.
• Sécurité et corrections.
</fr-FR>
<it-IT>
Novità della 1.4.0:
• Calendario: invita i membri con un link o QR e approvali, senza scrivere email.
• Stanze automatiche per ogni data, se le attivi nel calendario.
• «Le mie prossime date» in Le mie stanze.
• Palco della sala e verifica dell’email per gli account con password.
• Sicurezza e correzioni.
</it-IT>
<pt-BR>
Novidades da 1.4.0:
• Cronograma: convide integrantes por link ou QR e aprove, sem digitar e-mails.
• Salas automáticas para cada data, se você ativar no cronograma.
• “Minhas próximas datas” em Minhas salas.
• Palco da sala e verificação de e-mail nas contas com senha.
• Segurança e correções.
</pt-BR>
```
