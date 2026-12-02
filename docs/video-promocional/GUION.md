# Video promocional — cómo se graba y se monta

Tres celulares (MÚSICO, SONIDISTA, CANTANTE) conectados a la PC por USB, grabados a la vez con scrcpy,
y montados con `montar.mjs` en un video de ~92 s (1920x1080) en dos copias: con y sin subtítulos.

## Antes de grabar
- App instalada en los tres celulares, en modo invitado, con nombres de ejemplo (nada personal en pantalla).
- Brillo alto, modo "No molestar", notificaciones ocultas, batería > 50 %.
- Depuración USB activada y los tres en "Transferencia de archivos". Verificar: `adb devices` (tres seriales).
- Carpeta de tomas: `docs/video-promocional/tomas/` (no se versiona).

## Grabar una escena (los tres a la vez)
Cambiar `SERIE_*` por los seriales de `adb devices`, `NN` e `ID` por la escena (ver tabla):

```powershell
$scrcpy = "C:\Users\Esteban\AppData\Local\Microsoft\WinGet\Packages\Genymobile.scrcpy_Microsoft.Winget.Source_8wekyb3d8bbwe\scrcpy-win64-v5.0.1\scrcpy.exe"
foreach ($p in @(@("SERIE_MUSICO","musico"),@("SERIE_SONIDISTA","sonidista"),@("SERIE_CANTANTE","cantante"))) {
  Start-Process $scrcpy -ArgumentList "-s",$p[0],"--no-audio","--no-playback","--record=tomas\NN-ID-$($p[1]).mp4"
}
```
Cortar con Ctrl+C en cada ventana (o cerrando los procesos de scrcpy). Dejar 1–2 s de margen al principio.

## Escenas (cada toma debe durar un poco más que la escena)
| NN | id | seg | Qué hace cada celular |
|----|----|-----|-----------------------|
| 01 | sala | 12 | Sonidista: crea sala y muestra código/QR. Músico: escanea el QR. Cantante: escribe el código. |
| 02 | pedidos | 14 | Cantante: Más → Voz, luego "No me escucho". Músico: Menos → Retorno. Sonidista: ve llegar los pedidos. |
| 03 | atendido | 10 | Sonidista marca atendidos; músico y cantante ven "Atendido". |
| 04 | urgente | 8 | Músico: "Hay acople". Sonidista: aviso. Cantante quieto. |
| 05 | setlist | 12 | Músico agrega 2 temas y una nota. Sonidista: tema actual + siguiente, tacha uno. Cantante mira. |
| 06 | repertorio | 10 | Músico: abre PDF y desplazamiento automático. Cantante: abre letra. Sonidista: setlist. |
| 07 | secuencias | 8 | Músico: reproduce pista y abre tono/tempo/volumen. Cantante: misma pista. Sonidista: secuencias. |
| 08 | cronograma | 8 | Sonidista: mes completo compacto. Músico y cantante: "Solo lo mío". (cuentas registradas) |

El detalle completo está en `escenas.json` (campo `queHacer`). `inicio`, `velocidad` y `duracion` de cada
escena se pueden ajustar ahí sin volver a grabar.

## Montar
```powershell
cd C:\Users\Esteban\IdeaProjects\AppSonido\docs\video-promocional
node montar.mjs --tomas tomas --salida salida
```
Genera en `salida/`: `SoundCheckPro-promo-con-subtitulos.mp4`, `SoundCheckPro-promo-sin-subtitulos.mp4`,
`subtitulos.srt` y `guion-para-tu-voz.txt` (qué decir y en qué segundo, para grabar tu voz).

## Probar sin celulares
`node probar.mjs "C:\ruta\carpeta"` arma el video con tomas falsas para comprobar el diseño.

## Notas
- El cierre dice "Próximamente en Google Play": cambiarlo en `escenas.json` cuando la app esté publicada.
- Música: no incluida. Si querés, usá una pista libre de derechos y mezclala al final con tu voz.
