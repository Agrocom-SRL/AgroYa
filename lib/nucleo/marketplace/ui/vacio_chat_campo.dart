import 'package:flutter/material.dart';

import '../../ui/componentes/ilustracion_campo.dart';
import 'estado_vacio_marketplace.dart';

/// El estado vacío del chat, igual en las dos apps: la ilustración, el título
/// y la guía para escribir. Se desplaza si con texto grande no cabe, así el
/// título se ve completo, en las líneas que necesite, sin recorte.
class VacioChatCampo extends StatelessWidget {
  const VacioChatCampo({required this.titulo, this.detalle, super.key});

  final String titulo;
  final String? detalle;

  @override
  Widget build(BuildContext context) => EstadoVacioMarketplace(
    key: const ValueKey('chat-vacio'),
    icono: Icons.chat_bubble_outline_rounded,
    ilustracion: IlustracionCampo.vacioChat,
    titulo: titulo,
    detalle: detalle,
  );
}
