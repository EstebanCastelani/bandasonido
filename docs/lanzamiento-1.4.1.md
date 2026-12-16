# Lanzamiento de la 1.4.1 (código 11)

## Qué trae respecto de la 1.4.0
- Avisos del Cronograma en Android (ver `docs/avisos.md`).
- *Mis salas*: las próximas fechas cargan más rápido.
- Espacio por cuenta: 100 MB (ya regía en el servidor). El cobro Pro va apagado.

## Notas de la versión para Play

```
<es-419>
Novedades de la 1.4.1:
• Cronograma: avisos en el celular cuando está listo o cambia una fecha.
• El cambio se resalta para quienes están en esa fecha.
• «Mis salas» carga más rápido.
</es-419>
<en-US>
What's new in 1.4.1:
• Schedule: phone notifications when it is ready or a date changes.
• The change is highlighted for the people on that date.
• “My rooms” loads faster.
</en-US>
<fr-FR>
Nouveautés de la 1.4.1 :
• Planning : notifications quand il est prêt ou qu’une date change.
• Le changement est mis en évidence pour les personnes de cette date.
• « Mes salles » se charge plus vite.
</fr-FR>
<it-IT>
Novità della 1.4.1:
• Calendario: notifiche sul telefono quando è pronto o cambia una data.
• La modifica è evidenziata per chi è in quella data.
• «Le mie stanze» si carica più in fretta.
</it-IT>
<pt-BR>
Novidades da 1.4.1:
• Cronograma: avisos no celular quando está pronto ou uma data muda.
• A mudança aparece destacada para quem está nessa data.
• “Minhas salas” carrega mais rápido.
</pt-BR>
```

## Estado (16-dic-2026)

- 997 pruebas de la app y 115 del Worker pasan (reglas sin cambios).
- **Web publicada** (Cloudflare `0c5beaa0-0f7a-4188-b576-fceb2e1f2f00`; vuelta atrás: `npx wrangler rollback aaab5c6e-11cb-463a-b080-bf87b18dc609` en `web-hosting/`). Comprobados `version.json`, `/privacidad` y `assetlinks.json`.
- Worker ya publicado (`065c8a44`).
- Paquete: `C:\Users\Esteban\Downloads\SoundCheckPro-1.4.1-codigo11.aab`. Símbolos: `Documents\simbolos-sound-check-pro\1.4.1+11`.

## Play (16-dic-2026)

- Hecho: *Seguridad de los datos* con *ID de dispositivo* (recopilado, opcional, funciones de la app), guardado sin enviar. Versión de producción **11 (1.4.1) en borrador**, con las notas en 5 idiomas.
- Paquete 11 subido por el dueño; reemplazó a la 10 en *Producción*. **Enviados a revisión el 16-dic los 14 cambios** (publicación gestionada desactivada: al aprobarse se publica solo).
