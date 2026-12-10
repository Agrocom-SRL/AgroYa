# Licencias de los sonidos de aviso

> **ADVERTENCIA: reemplazar `agroya_nueva_solicitud` antes de publicar en las tiendas.** El audio de la alarma (pájaros al amanecer, canal «eterteca») es **provisional y no tiene una licencia verificada**: no se halló licencia libre ni de uso comercial. Hasta tener el permiso escrito del autor o un reemplazo CC0 o de Mixkit, **no es apto para una app comercial**. El reemplazo es cambiar `android/app/src/operador/res/raw/agroya_nueva_solicitud.wav` e `ios/Runner/Sonidos/agroya_nueva_solicitud.caf` por archivos con el mismo nombre (mono, 44,1 kHz, 16 bits, hasta 30 s).

| Archivo | Dónde está | Fuente | Autor | Licencia |
|---|---|---|---|---|
| `agroya_oferta` | `android/app/src/main/res/raw/`, `ios/Runner/Sonidos/` | Mixkit, «Cowbell sharp hit» (id 1743), https://mixkit.co/free-sound-effects/cow/ | Mixkit | Mixkit Sound Effects Free License, https://mixkit.co/license/#sfxFree (uso comercial sin atribución) |
| `agroya_rescision` | ídem | Mixkit, «Cow single moo» (id 1747), https://mixkit.co/free-sound-effects/cow/ | Mixkit | Mixkit Sound Effects Free License |
| `agroya_mensaje` | ídem y `assets/sonidos/agroya_mensaje.wav` (sonido con la app abierta) | Mixkit, «Little bird calling chirp» (id 23), https://mixkit.co/free-sound-effects/animals/ | Mixkit | Mixkit Sound Effects Free License |
| `agroya_nueva_solicitud` | `android/app/src/operador/res/raw/`, `ios/Runner/Sonidos/` | YouTube, canal «eterteca», «Sonidos de pájaros al amanecer» (URL no verificada) | eterteca | **SIN VERIFICAR: provisional, reemplazar antes de publicar** |
| `alerta_solicitud.wav` | `assets/sonidos/` | Sintetizado por el proyecto (ver `FUENTES.md`) | AgroYa | Propia |

Notas:

- Mixkit publica que sus efectos se pueden usar en proyectos comerciales y personales sin atribución; su licencia no permite redistribuir el archivo suelto como tal (solo incrustado en la app). Confirmar el texto en el enlace de licencia antes de publicar.
- Fecha de descarga de todos los archivos: 2026-12-10. Los originales y su preparación (mono, 44,1 kHz, 16 bits) están en la carpeta de trabajo del dueño, fuera de este repositorio.
