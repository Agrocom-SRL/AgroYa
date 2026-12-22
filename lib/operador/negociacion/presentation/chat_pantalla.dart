import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:agroya/nucleo/chat/domain/chat.dart';
import 'package:agroya/nucleo/chat/presentation/chat_pantalla.dart';
import 'package:agroya/operador/cuenta/domain/cuenta_proveedor.dart';

/// El chat del proveedor con el cliente: el de `nucleo` (ADR 0060, fase 7),
/// con el proveedor de la cuenta para seguir la conversación en vivo.
class ChatConClientePantalla extends StatelessWidget {
  const ChatConClientePantalla({
    required this.solicitudId,
    this.titulo,
    this.subtitulo,
    this.textoInicial,
    super.key,
  });

  final int solicitudId;

  /// Título de la barra; por omisión, «Chat con el cliente».
  final String? titulo;

  /// Línea bajo el título (el lote del servicio), si se conoce.
  final String? subtitulo;

  /// Texto ya escrito en el campo al abrir (la oferta citada).
  final String? textoInicial;

  @override
  Widget build(BuildContext context) {
    final cuenta = context.read<CuentaProveedorRepositorio?>();
    return ChatPantalla(
      solicitudId: '$solicitudId',
      lado: LadoChat.proveedor,
      titulo: titulo,
      detalle: subtitulo,
      textoInicial: textoInicial,
      datos: cuenta == null
          ? null
          : () async =>
                DatosChat(proveedorId: (await cuenta.estado()).proveedorId),
    );
  }
}
