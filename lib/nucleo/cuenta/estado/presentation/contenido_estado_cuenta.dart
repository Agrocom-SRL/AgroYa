import 'package:flutter/widgets.dart';

import 'package:agroya/nucleo/marketplace/dominio/dominio.dart' show Dron;

/// Lo que cada app aporta a la página del estado de la cuenta (ADR 0060,
/// punto 2 y fase 2): los requisitos los entrega el servidor y la app solo
/// dice a qué pantalla lleva cada uno y cómo se vuelve a enviar a revisión.
class ContenidoEstadoCuenta {
  const ContenidoEstadoCuenta({
    required this.abrirRequisito,
    this.abrirDron,
    this.reenviarARevision,
  });

  /// Abre la pantalla donde se completa [requisito] (un tipo de documento,
  /// `registrar_dron` o `subir_fotos_dron`) y termina al volver de ella.
  final Future<void> Function(BuildContext context, String requisito)
  abrirRequisito;

  /// Abre un dron de la cuenta (para corregirlo o ver y subir sus fotos) y
  /// termina al volver. `null` en la app sin drones (el cliente).
  final Future<void> Function(BuildContext context, Dron dron)? abrirDron;

  /// «Volver a enviar a revisión» tras un rechazo. `null` si la cuenta de la
  /// app vuelve sola a revisión al subir lo observado (el cliente).
  final Future<void> Function(BuildContext context)? reenviarARevision;
}
