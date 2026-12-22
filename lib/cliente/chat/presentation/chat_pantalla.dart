import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:agroya/l10n/app_localizations.dart';
import 'package:agroya/nucleo/chat/domain/chat.dart';
import 'package:agroya/nucleo/chat/presentation/chat_pantalla.dart';

import '../../solicitudes/domain/solicitudes_repositorio.dart';

/// El chat del cliente con el operador: el de `nucleo` (ADR 0060, fase 7)
/// con la cabecera y el proveedor adjudicado leídos de la solicitud.
class ChatConOperadorPantalla extends StatelessWidget {
  const ChatConOperadorPantalla({
    required this.solicitudId,
    this.titulo,
    this.textoInicial,
    super.key,
  });

  final String solicitudId;

  /// Título fijo. Antes de adjudicar es el alias del operador («Operador
  /// A»): su nombre no se muestra hasta que el cliente elige.
  final String? titulo;

  /// Texto ya escrito en el campo al abrir (la oferta citada).
  final String? textoInicial;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return ChatPantalla(
      solicitudId: solicitudId,
      lado: LadoChat.cliente,
      titulo: titulo,
      textoInicial: textoInicial,
      datos: () async {
        final s = await context.read<SolicitudesRepositorio>().porId(
          solicitudId,
        );
        if (s == null) return null;
        return DatosChat(
          titulo: s.nombreProveedor,
          detalle: l10n.chatCabecera(
            s.lote.nombre,
            s.estado.etiqueta.toLowerCase(),
          ),
          proveedorId: int.tryParse(s.proveedorId ?? ''),
        );
      },
    );
  }
}
