Leé primero `CONTEXTO_PARA_IA.md` antes de analizar o modificar el proyecto.

Reglas clave del proyecto:
- Toda la UI vive en `frontend/lib/main.dart` (única excepción aprobada: `frontend/lib/puente_web.dart`). No dividir `main.dart` en múltiples archivos sin confirmación explícita.
- Respetar el estado vigente en `CONTEXTO_PARA_IA.md` (especialmente §5 ítems 51–54 y §7.3: Firebase, Cloudflare Worker/R2/D1, Android/Web, y modo lanzamiento).
- Nunca hacer `git commit` ni publicar/desplegar cambios a producción sin confirmación explícita.
- Al tocar código, correr las validaciones correspondientes (`flutter analyze --no-fatal-infos`, `flutter test`, `dart format`, `node --test` en `worker/`, o pruebas de `rules-tests/` según aplique).
