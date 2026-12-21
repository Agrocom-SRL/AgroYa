import 'package:agroya/cliente/verificacion/presentation/verificacion_pantalla.dart';
import 'package:agroya/nucleo/cuenta/estado/presentation/contenido_estado_cuenta.dart';

/// Lo que el cliente aporta al estado de la cuenta (ADR 0060, fase 2): todo
/// requisito del cliente es una foto de su verificación (selfie y cédula por
/// los dos lados), que se completa en la pantalla de verificación. No hay
/// «Volver a enviar a revisión»: la cuenta rechazada vuelve sola a revisión
/// al subir lo observado.
final contenidoEstadoCuentaCliente = ContenidoEstadoCuenta(
  abrirRequisito: (context, _) => abrirVerificacion(context),
);
