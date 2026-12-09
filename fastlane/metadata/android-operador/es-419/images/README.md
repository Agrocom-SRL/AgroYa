# Recursos gráficos de «AgroYa Operador» (`com.agrocom.agroya.operador`)

Las imágenes no se versionan todavía: se producen y se suben a mano en Play Console (o con `supply` cuando el
lane deje de saltarse las imágenes). Cómo producirlas: `docs/tiendas/google-play.md`, sección «Recursos gráficos».

Si se versionan, `supply` las lee con estos nombres:

| Archivo o carpeta | Qué es | Requisito de Play |
|---|---|---|
| `icon.png` | Ícono de la ficha | 512 × 512 px, PNG de 32 bits (con alfa), máximo 1024 KB |
| `featureGraphic.png` | Gráfico de funciones | 1024 × 500 px, JPEG o PNG de 24 bits sin alfa |
| `phoneScreenshots/` | Capturas de teléfono (`1_inicio.png`, `2_...`) | De 2 a 8; PNG o JPEG de hasta 8 MB; cada lado entre 320 y 3840 px; el lado largo no más de 2,3 veces el corto. Para que Play pueda promocionarlas: al menos 4 en 9:16 de 1080 × 1920 px o más |
| `sevenInchScreenshots/`, `tenInchScreenshots/` | Capturas de tableta (opcionales) | Al menos 4; cada lado entre 1080 y 7680 px; 9:16 o 16:9 |

Fuente: [Recursos gráficos de la ficha](https://support.google.com/googleplay/android-developer/answer/9866151),
consultada el 2026-12-09.
