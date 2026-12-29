# AgroYa (cliente)

Una carpeta por función; cada una con `presentation/`, `domain/` y `data/` (ADR 0009 y 0033). Lo que usan las dos apps vive en `lib/nucleo/`; esta carpeta no importa de `operador/`.

- `app/`: raíz de la app (`AppCliente`) y su navegación.
- `di/`: composición de dependencias del cliente.
- `demo/`: datos de demostración (`MODO_DEMO`).
- `acceso/`: portada, ingreso, registro y puerta de entrada según el estado de la cuenta; el código de verificación usa `CampoCodigoSeisCasillas` (`nucleo/ui/componentes/`).
- `inicio/`: inicio del cliente (la bandeja de avisos es la plantilla compartida de `nucleo/notificaciones/bandeja`).
- `propiedades/`: propiedades del cliente, cada una un marcador en el mapa (sin contornos), y sus fotos (la galería que también usa `solicitar/`).
- `cultivos/`: «Mis cultivos», armado desde las solicitudes (ADR 0062).
- `solicitar/`: publicar una solicitud con precio por hectárea, fotos de la propiedad y mapa.
- `solicitudes/`: lista y estado de las solicitudes; `destino_cliente.dart` mapea el estado del servidor a la pantalla (comparador o detalle) y `abrir_solicitud.dart` abre la que corresponde. El detalle es también el del trabajo: operador, mensajes, lo acordado, fotos del avance (ADR 0066), rescindir y reclamo (ADR 0061). Las pantallas de una solicitud se recargan con el bus de cambios (sin sondeo).
- `ofertas/`: comparador de ofertas, contraoferta, perfil del proveedor (las fotos del dron van en `TiraFotosCampo`, miniaturas con visor) y «Preguntar por este precio» (abre el chat con la oferta citada si el servidor dice «En conversación»).
- `en_vivo/`: con la app al frente revisa los avisos cada 30 s (`RevisorEnPrimerPlano` y `RevisorAvisos` de `nucleo/`): alarma de pantalla completa si un operador acepta, banner con «Ver» para una oferta o contraoferta, y refresco del comparador abierto por `BusDeCambios` y `MarcaPantallaAbierta`.
- `calificar/`: calificar al proveedor tras terminar o rescindir; al pasar el trabajo a terminado (por aviso o con la pantalla abierta) y si el servidor deja calificar, el detalle la abre solo una vez.
- Reclamos (abrir, estado, conversación y retirar): viven en `lib/nucleo/reclamos/` porque los usan las dos apps; `di/dependencias_cliente.dart` registra `ReclamosRepositorio`. No es el ticket de soporte (`lib/nucleo/soporte/`), que ya no tiene la categoría «reclamo»; el aviso `reclamo_respondido` abre el reclamo (`abrir_bandeja_avisos.dart`) y `reporte_revisado` se ve solo en la campana.
- `chat/`: conversación con el operador; los mensajes nuevos llegan en vivo por el socket (`mensaje.nuevo`, `PuenteSocket.seguirConversacion`) y, sin socket, por el bus de cambios.
- Contactos de referencia: viven en `lib/nucleo/contactos/` (ADR 0067); el perfil los ofrece en «Mi cuenta».
- `problema/`: reportar un problema o a la otra parte.
- `cuenta/`: perfil y datos de la cuenta; «Mis datos» (`mis_datos_pantalla.dart`) muestra en solo lectura lo que el servidor entrega (`/api/auth/sesion` y `/api/clientes/mi`), siempre abre aunque la cuenta no esté aprobada y ofrece «Editar perfil» solo si el servidor lo permite.
- `verificacion/`: verificación de identidad (selfie y cédula por el anverso y el reverso, siempre con la cámara, nunca de la galería; estado y siguiente paso del servidor); reutiliza la captura, los permisos y la vista previa de `nucleo/`. `presentation/tarjeta_estado_cuenta.dart` es la tarjeta «Estado de la cuenta» con lo que falta.
- `comun/`: piezas de interfaz compartidas entre funciones del cliente.
- `red/`: cliente HTTP del cliente y mapeos del contrato de API.
- Canal en vivo: `PuenteSocket` (`nucleo/envivo/`) se inicia al entrar al shell con sesión y se detiene al salir; cada `solicitud.cambio` llega al `BusDeCambios`; `avisos.retirados` hace releer la bandeja y descarta las alertas en cola de esa solicitud. Se configura con `REVERB_APP_KEY`, `REVERB_HOST`, `REVERB_PORT` y `REVERB_SCHEME`; sin clave queda apagado y sigue la consulta de avisos (de 30 s, espaciada a 120 s con el socket conectado). `RevisorEnPrimerPlano` reconecta al volver a primer plano.

- **Versión mínima** (`nucleo/version/`): cada petición lleva `X-App`, `X-App-Plataforma` y `X-App-Version`; al arrancar y al volver a primer plano la app lee `GET /api/apps/version` y, bajo la mínima o con un `426`, muestra «Actualiza AgroYa» sin salida salvo «Actualizar»; bajo la recomendada, un aviso «Ahora no» una vez por arranque. Sin red no bloquea y la demo nunca bloquea.
- Las cuentas son solo de personas (ADR 0068): sin razón social, NIT ni tipo persona o empresa.
