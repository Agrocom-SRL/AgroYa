# AgroYa Operador

Una carpeta por función; cada una con `presentation/`, `domain/` y `data/` (ADR 0009 y 0033). Lo que usan las dos apps vive en `lib/nucleo/`; esta carpeta no importa de `cliente/`.

- `app/`: raíz de la app (`ShellOperador` y su navegación).
- `di/`: composición de dependencias del operador (`composicion_proveedor.dart`).
- `demo/`: datos de demostración (`MODO_DEMO`).
- `acceso/`: portada, ingreso y registro del proveedor.
- `negociacion/`: mapa de solicitudes abiertas (solo el marcador de la propiedad), ofertar y contraofertar, chat, avisos y detalle de la solicitud; «Ver las N fotos» del detalle abre `FotosSolicitudPantalla` (`PaginaFotosCampo` con las miniaturas del terreno y el visor).
- `contratos/`: trabajos adjudicados, contacto del cliente y rescindir.
- `cuenta/`: estado de la cuenta, disponibilidad y documentos.
- `dron/`: alta y gestión de los drones.
- `perfil/`: perfil del proveedor, calificaciones y actividad.
- Ayuda y soporte (tickets y canales de contacto): vive en `lib/nucleo/soporte/` porque lo usan las dos apps; el perfil muestra el grupo «Ayuda» y `di/dependencias_proveedor.dart` registra `SoporteRepositorio`.
