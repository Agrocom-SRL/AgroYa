import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../l10n/app_localizations.dart';
import '../../soporte/domain/soporte.dart';
import '../../soporte/presentation/ayuda_soporte_pantalla.dart';
import '../../ui/componentes/componentes_campo.dart';
import '../../ui/tokens_campo.dart';
import '../estado/domain/estado_cuenta.dart';
import '../estado/presentation/estado_cuenta_pantalla.dart';

/// `403` que no se resuelven reintentando: la salida es el Estado de cuenta o
/// Soporte.
bool esBloqueoDeCuenta(String? motivo) =>
    motivo == 'cuenta_restringida' || motivo == 'proveedor_no_habilitado';

/// La hoja con lo que respondió el servidor ([mensaje]) y adónde ir.
Future<void> mostrarCuentaBloqueada(
  BuildContext context,
  String mensaje,
) async {
  final conEstado = context.read<EstadoCuentaRepositorio?>() != null;
  final conSoporte = context.read<SoporteRepositorio?>() != null;
  final destino = await showModalBottomSheet<_Salida>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    showDragHandle: true,
    builder: (hoja) {
      final t = AppLocalizations.of(hoja);
      return SingleChildScrollView(
        padding: EdgeInsets.fromLTRB(
          EspaciadoCampo.l,
          0,
          EspaciadoCampo.l,
          hoja.insetInferior + EspaciadoCampo.l,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Semantics(
              liveRegion: true,
              child: Text(
                mensaje,
                key: const ValueKey('bloqueo-mensaje'),
                style: EscalaPaginaCampo.cuerpo(hoja),
              ),
            ),
            const SizedBox(height: EspaciadoCampo.l),
            if (conEstado) ...[
              BotonSecundarioCampo(
                key: const ValueKey('bloqueo-estado'),
                texto: t.estadoCuentaVer,
                icono: Icons.verified_user_outlined,
                enAcento: true,
                anchoCompleto: true,
                onPressed: () => Navigator.of(hoja).pop(_Salida.estado),
              ),
              const SizedBox(height: EspaciadoCampo.s),
            ],
            if (conSoporte)
              BotonSecundarioCampo(
                key: const ValueKey('bloqueo-soporte'),
                texto: t.soporteTitulo,
                icono: Icons.support_agent_rounded,
                enAcento: true,
                anchoCompleto: true,
                onPressed: () => Navigator.of(hoja).pop(_Salida.soporte),
              ),
          ],
        ),
      );
    },
  );
  if (!context.mounted) return;
  switch (destino) {
    case _Salida.estado:
      unawaited(EstadoCuentaPantalla.abrir(context));
    case _Salida.soporte:
      unawaited(
        Navigator.of(context).push(
          MaterialPageRoute<void>(builder: (_) => const AyudaSoportePantalla()),
        ),
      );
    case null:
  }
}

enum _Salida { estado, soporte }
