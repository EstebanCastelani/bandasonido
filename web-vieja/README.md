# Mudanza de la web vieja (`appbandasonido.web.app`)

Reemplaza la app 1.0.0 (publicada el 8-jun-2026) por un aviso que lleva a la web
de Cloudflare, conservando la ruta y los parámetros.

**No usar `firebase hosting:disable`:** el mismo sitio sirve
`appbandasonido.firebaseapp.com/__/auth/…`, que usan el acceso con Google en la
web y los enlaces de los correos (verificación y contraseña). Publicando este
contenido, Firebase sigue sirviendo esas rutas reservadas.

## Publicar (con confirmación del dueño)

Desde esta carpeta:

```
firebase deploy --only hosting --project appbandasonido
```

Comprobar: `/` muestra la mudanza y `/__/auth/handler` y `/__/auth/action`
siguen respondiendo 200 en `.web.app` y `.firebaseapp.com`. Probar un acceso con
Google en la web de Cloudflare.

## Vuelta atrás

Consola de Firebase → Hosting → historial de versiones → la del 8-jun-2026 →
"Revertir".
