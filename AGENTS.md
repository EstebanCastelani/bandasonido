Leé primero `CONTEXTO_PARA_IA.md` antes de analizar o modificar el proyecto.

Reglas clave del proyecto:
- La app es una sola biblioteca Dart: `frontend/lib/main.dart` (imports, configuración, `main()`) y sus archivos `part` en `frontend/lib/partes/` (divididos el 14-dic-2026 a pedido del dueño). Aparte: `puente_web.dart` y `escenario.dart`. El código nuevo va en la parte que corresponda; los `import` solo en `main.dart`.
- Respetar el estado vigente en `CONTEXTO_PARA_IA.md` (especialmente §5 ítems 51–54 y §7.3: Firebase, Cloudflare Worker/R2/D1, Android/Web, y modo lanzamiento).
- Nunca hacer `git commit` ni publicar/desplegar cambios a producción sin confirmación explícita.
- Al tocar código, correr las validaciones correspondientes (`flutter analyze --no-fatal-infos`, `flutter test`, `dart format`, `node --test` en `worker/`, o pruebas de `rules-tests/` según aplique).
