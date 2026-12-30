# AgroYa Operador

Una carpeta por función; cada una con `presentation/`, `domain/` y `data/` (ADR 0009 y 0033). Lo que usan las dos apps vive en `lib/nucleo/`; esta carpeta no importa de `cliente/`.

- `app/`: raíz de la app (`ShellOperador` y su navegación).
- `di/`: composición de dependencias del operador (`composicion_proveedor.dart`).
- `demo/`: datos de demostración (`MODO_DEMO`).
- `acceso/`: portada, ingreso y registro del proveedor; el código de verificación usa `CampoCodigoSeisCasillas` (`nucleo/ui/componentes/`).
- `alarma/`: los permisos que hacen que la alarma de nueva solicitud suene con la app cerrada o la pantalla apagada (notificaciones, pantalla completa, sobre otras apps, batería y canal silenciado): `EvaluadorDePermisosDeAlarma` decide cuáles faltan y `AvisoPermisosAlarma` lo dice en una tarjeta corta en la hoja de solicitudes, bajo el mapa, con el botón que lleva a activarlos (ADR 0036).
- `negociacion/`: mapa de solicitudes abiertas (solo el marcador de la propiedad), ofertar y contraofertar, chat, avisos y detalle de la solicitud; «Ver las N fotos» del detalle abre `FotosSolicitudPantalla` (`PaginaFotosCampo` con las miniaturas del terreno y el visor).
  - Alarma y avisos en vivo (`alertas_en_vivo_cubit.dart`, `alertas_en_vivo_host.dart`, `alarma_pantalla.dart`): con la app al frente revisa las solicitudes nuevas (si está «Disponible» y con los avisos activados) y los avisos de la negociación; `BusDeCambios` (`domain/`) sabe qué chat o negociación está abierta para no sonar y refrescar. `enrutador_operador.dart` decide qué pantalla abre cada notificación, aviso o alarma (`solicitud`, `oferta`, `ticket`, `solicitudes`); la escucha del toque es compartida en `nucleo/notificaciones/presentation/escucha_toques_notificacion.dart`. El `BusDeCambios` lo provee `ProveedorBusDeCambios` (`nucleo/notificaciones/presentation/`) por encima del `Navigator`, para que lo vean las pantallas apiladas; la negociación abierta se refresca sin parpadeo (`NegociacionCubit.refrescar`) y, si el servidor dice «En conversación», ofrece «Preguntar por este precio» (`BotonPreguntarPrecio` de `nucleo/marketplace/ui/`).
- `contratos/`: trabajos adjudicados, contacto del cliente, fotos del avance (ADR 0066), «Trabajo terminado» (ADR 0061) y rescindir; desde un trabajo terminado abre el reclamo y la calificación al cliente (que se abre sola una vez cuando el trabajo pasa a terminado y el servidor deja calificar).
- `calificar_cliente/`: calificar al cliente (estrellas, etiquetas del catálogo del servidor, comentario y el plazo del servidor) y «Ya calificaste».
- `cuenta/`: estado de la cuenta, disponibilidad y documentos; «Mis datos» (`mis_datos_pantalla.dart`) muestra en solo lectura lo que el servidor entrega (`/api/auth/sesion` y `/api/proveedores/mi`), siempre abre aunque la cuenta no esté aprobada y ofrece «Editar perfil» solo si el servidor lo permite.
- `dron/`: alta y gestión de los drones.
- `perfil/`: perfil del proveedor, calificaciones y actividad.
- Contactos de referencia (ADR 0067): viven en `lib/nucleo/contactos/`; el perfil los ofrece en «Mi cuenta».
- Ayuda y soporte (tickets y canales de contacto): vive en `lib/nucleo/soporte/` porque lo usan las dos apps; el perfil muestra el grupo «Ayuda» y `di/dependencias_proveedor.dart` registra `SoporteRepositorio`. Sin la categoría «reclamo»: `enrutador_operador.dart` abre `reclamo_respondido` en el reclamo y `reporte_revisado` no abre nada (solo se ve en la campana).
- Reclamos (abrir, estado, conversación y retirar): viven en `lib/nucleo/reclamos/` porque los usan las dos apps; `di/dependencias_proveedor.dart` registra `ReclamosRepositorio`. No es el ticket de soporte.

## Actualización por el bus de cambios

No hay sondeo en las pantallas: se refrescan por `BusDeCambios`.

- La negociación, el trabajo, el chat y el detalle para ofertar se suscriben a su solicitud con `SuscripcionASolicitud` (`nucleo/notificaciones/presentation/`) y recargan en silencio. Los mensajes del chat llegan además en vivo por el socket (`mensaje.nuevo`) cuando está conectado.
- Mis ofertas, Mis trabajos y las solicitudes abiertas recargan en silencio ante cualquier cambio del bus y al volver a primer plano, con un antirrebote corto (`RefrescoPorBus`, `negociacion/presentation/`).
- Si al recargar el mercado responde 404 (la solicitud ya no está abierta), la pantalla pasa al trabajo del proveedor o dice «Esta solicitud ya no está disponible» (`EstadoYaNoDisponible`); nunca se traga el error.
- El enrutador (`enrutador_operador.dart`) abre cada aviso por el estado que dice el servidor (`destino_por_estado`).
- Canal en vivo: `PuenteSocket` (`nucleo/envivo/`) se inicia al entrar al shell con sesión y se detiene al salir; cada `solicitud.cambio` llega al `BusDeCambios`; `avisos.retirados` hace releer la bandeja y descarta las alertas en cola de esa solicitud. Se configura con `REVERB_APP_KEY`, `REVERB_HOST`, `REVERB_PORT` y `REVERB_SCHEME`; sin clave queda apagado y sigue la consulta de avisos (de 30 s, espaciada a 120 s con el socket conectado). `RevisorEnPrimerPlano` reconecta al volver a primer plano.

- **Departamentos donde trabajo y silencio** (ADR 0099): el operador declara los departamentos del catálogo donde trabaja en Notificaciones (`nuevas_solicitudes.departamentos_trabajo`, al menos uno); la tarjeta marca «En otro departamento» lo que el cliente amplió (`en_otro_departamento`). El horario de silencio se guarda en el servidor (`silencio` de `/api/preferencias/avisos`); la app no lo aplica.
- **Versión mínima** (`nucleo/version/`): cada petición lleva `X-App`, `X-App-Plataforma` y `X-App-Version`; al arrancar y al volver a primer plano la app lee `GET /api/apps/version` y, bajo la mínima o con un `426`, muestra «Actualiza AgroYa» sin salida salvo «Actualizar»; bajo la recomendada, un aviso «Ahora no» una vez por arranque. Sin red no bloquea y la demo nunca bloquea.
- Las cuentas son solo de personas (ADR 0068): sin razón social, NIT ni tipo persona o empresa. Cada operador gestiona sus drones y su disponibilidad: no hay encargado, vínculos ni disponibilidad de otros (ADR 0069).
