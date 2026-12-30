import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:agroya/l10n/app_localizations.dart';
import 'package:agroya/nucleo/marketplace/ui/marketplace_ui.dart';
import 'package:agroya/nucleo/ui/componentes/componentes_campo.dart';
import 'package:agroya/nucleo/ui/tokens_campo.dart';
import 'package:agroya/operador/contratos/domain/contrato.dart';
import 'package:agroya/operador/contratos/presentation/contrato_pantalla.dart';
import 'package:agroya/operador/negociacion/domain/negociacion.dart';
import 'package:agroya/operador/negociacion/domain/negociacion_repositorios.dart';

/// Ocupa el lugar de ofertar cuando el trabajo en marcha no deja tomar esta
/// solicitud: lo dice, hasta qué fecha de fin sí se puede (si el servidor la
/// da) y lleva al trabajo.
class AvisoTrabajoEnMarcha extends StatefulWidget {
  const AvisoTrabajoEnMarcha({super.key});

  @override
  State<AvisoTrabajoEnMarcha> createState() => _AvisoTrabajoEnMarchaState();
}

class _AvisoTrabajoEnMarchaState extends State<AvisoTrabajoEnMarcha> {
  late final Future<TrabajoEnMarcha?> _trabajo = _leer();
  bool _abriendo = false;

  Future<TrabajoEnMarcha?> _leer() async {
    try {
      return await context.read<TrabajoEnMarchaRepositorio?>()?.leer();
    } on Object {
      return null;
    }
  }

  Future<void> _ver() async {
    final l10n = AppLocalizations.of(context);
    final contratos = context.read<ContratosRepositorio?>();
    final navegador = Navigator.of(context);
    final mensajes = ScaffoldMessenger.of(context);
    setState(() => _abriendo = true);
    Contrato? contrato;
    try {
      final trabajo = await _trabajo;
      contrato = trabajo != null
          ? await contratos?.trabajoPorSolicitud(trabajo.solicitudId)
          : (await contratos?.listar())
                ?.where((c) => c.estado.activo)
                .firstOrNull;
    } on Object {
      contrato = null;
    }
    if (!mounted) return;
    setState(() => _abriendo = false);
    final destino = contrato;
    if (destino == null) {
      mensajes.showSnackBar(
        SnackBar(content: Text(l10n.operadorTrabajoEnMarchaNoAbre)),
      );
      return;
    }
    unawaited(
      navegador.push(
        MaterialPageRoute<void>(
          builder: (_) => ContratoPantalla(contrato: destino),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    // Con letra muy grande se desplaza el texto y la acción queda a la vista.
    return ConstrainedBox(
      key: const ValueKey('aviso-trabajo-en-marcha'),
      constraints: BoxConstraints(
        maxHeight: MediaQuery.sizeOf(context).height * 0.55,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          Flexible(child: SingleChildScrollView(child: _mensaje(l10n))),
          const SizedBox(height: EspaciadoCampo.s),
          BotonSecundarioCampo(
            key: const ValueKey('ver-mi-trabajo'),
            enAcento: true,
            anchoCompleto: true,
            texto: l10n.operadorTrabajoEnMarchaVer,
            onPressed: _abriendo ? null : () => unawaited(_ver()),
          ),
        ],
      ),
    );
  }

  Widget _mensaje(AppLocalizations l10n) => FutureBuilder<TrabajoEnMarcha?>(
    future: _trabajo,
    builder: (context, snapshot) {
      final hasta = snapshot.data?.puedeOfertarHasta;
      return Semantics(
        liveRegion: true,
        child: AvisoMarketplace(
          mensaje: [
            l10n.operadorTrabajoEnMarchaAviso,
            if (hasta != null)
              l10n.operadorTrabajoEnMarchaHasta(
                FormatoMarketplace.fechaLarga(hasta),
              ),
          ].join(' '),
        ),
      );
    },
  );
}
