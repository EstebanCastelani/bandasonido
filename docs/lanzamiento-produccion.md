# Lanzamiento al público: qué hacer cuando Google apruebe

Preparado el 14-dic-2026. Pedido de acceso a producción enviado ese día.

## Antes de abrir al público (mientras Google revisa)

| Tarea | Por qué | Quién |
|---|---|---|
| **Bajar el espacio por cuenta de 500 a 100 MB** (`CUOTA_GRATIS_MB` en `worker/wrangler.toml` y `kCuotaBytesPorUsuario`) | Con 500 MB, unas 16 cuentas que suban al máximo llenan el tope de 8 GB | Decidís vos |
| Primera copia de la base (`docs/emergencias.md`) | Si algo falla con usuarios reales, hoy no hay copia | Clave: vos · copia: Claude |
| Verificación en dos pasos (Google, Cloudflare, GitHub) | La cuenta controla todo | Vos |
| Renovar capturas y cargar la ficha nueva (`docs/ficha-play-store.md`) | La actual no muestra cronograma, invitación ni escenario | Claude prepara, vos aprobás |
| Probar la 1.4.0 en un ensayo | Es el mejor momento para encontrar fallas | Vos y la banda |

## Límites de los planes gratuitos (vigilar después del lanzamiento)
- Firestore: 50.000 lecturas y 20.000 escrituras por día. Al agotarse, la app deja de cargar hasta el día siguiente.
- Cloudflare Workers: 100.000 pedidos por día. R2: 10 GB.
Si la app crece, el primer paso es pasar Firebase al plan Blaze con una alerta de presupuesto.

## El día que llegue la aprobación
1. Play Console → **Producción** → Crear nueva versión → **Añadir de la biblioteca** → **10 (1.4.0)** (o la última probada).
2. Notas: las de `docs/lanzamiento-1.4.0.md`.
3. **Países:** recomiendo empezar con los mismos de la prueba cerrada. La app está en 5 idiomas y no depende del país.
4. **Lanzamiento por etapas:** al 100 % (con pocos usuarios, las etapas no aportan).
5. Enviar a revisión. Con la publicación gestionada desactivada, sale sola al aprobarse.
6. Cuando aparezca en la tienda: instalarla en un celular sin ser tester y probar registro, sala y un pedido.

## Mensajes para difundir

**A la banda (testers), ahora:**
> Ya pedí que Sound Check Pro salga al público. Mientras Google revisa, sigan usándola y avísenme cualquier cosa rara. No salgan de la prueba todavía.

**Cuando esté publicada (WhatsApp):**
> ¡Ya está Sound Check Pro en Play Store! Para músicos y sonidistas: pedidos al sonidista desde el celular, setlist, cifrados y cronograma del grupo. Gratis durante el lanzamiento, sin publicidad.
> https://play.google.com/store/apps/details?id=com.soundcheckpro.app
> Sin Android: https://sound-check-pro-web.sound-check-pro-archivos.workers.dev

**Guía para quien llega:**
1. Creá tu cuenta (con Google es lo más rápido).
2. Si sos sonidista, "Crear nueva sala" y compartí el QR. Si tocás o cantás, "Unirme a sala".
3. Para organizar fechas, entrá a "Cronograma" e invitá a tu grupo con el enlace.
