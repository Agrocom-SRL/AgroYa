import 'package:flutter/material.dart';

import '../../../../l10n/app_localizations.dart';
import '../../../../nucleo/marketplace/ui/aviso_marketplace.dart';
import '../domain/estado_cuenta.dart';

/// El aviso del Inicio de una cuenta en espera o con documentos por subir:
/// qué pasa, qué sigue funcionando y, en [accion], el acceso directo para
/// subir lo que falta (cada app pone el suyo). La regla es del servidor; acá
/// solo se muestra. [paraOperador] cambia lo que no puede hacer.
class AvisoCuentaEnEspera extends StatelessWidget {
  const AvisoCuentaEnEspera({
    required this.estado,
    required this.paraOperador,
    this.accion,
    super.key,
  });

  final EstadoCuenta estado;
  final bool paraOperador;
  final Widget? accion;

  static String _documento(AppLocalizations l10n, String clave) =>
      switch (clave) {
        'selfie' => l10n.cuentaDocumentosSelfie,
        'cedula_anverso' => l10n.cuentaDocumentosCedulaAnverso,
        'cedula_reverso' => l10n.cuentaDocumentosCedulaReverso,
        'documento_identidad' => l10n.cuentaDocumentosIdentidad,
        _ => clave.replaceAll('_', ' '),
      };

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final partes = <String>[
      if (estado.enEspera)
        '${l10n.cuentaEsperaTitulo}. ${paraOperador ? l10n.cuentaEsperaOperador : l10n.cuentaEsperaCliente}',
      if (estado.enEspera && estado.motivoEspera != null)
        l10n.cuentaEsperaMotivo(estado.motivoEspera!),
      if (estado.faltanDocumentos)
        l10n.cuentaDocumentosFaltan(
          estado.documentosFaltantes.map((d) => _documento(l10n, d)).join(', '),
        ),
    ];
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AvisoMarketplace(
          key: const ValueKey('aviso-cuenta-en-espera'),
          mensaje: partes.join('\n'),
          tono: TonoAviso.alerta,
          icono: Icons.hourglass_top_rounded,
        ),
        ?accion,
      ],
    );
  }
}
