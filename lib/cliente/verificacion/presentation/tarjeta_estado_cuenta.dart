import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../l10n/app_localizations.dart';
import '../../../nucleo/marketplace/ui/marketplace_ui.dart';
import '../../../nucleo/ui/componentes/componentes_campo.dart';
import '../../../nucleo/ui/paleta_campo.dart';
import '../../../nucleo/ui/tipografia_campo.dart';
import '../../../nucleo/ui/tokens_campo.dart';
import '../domain/verificacion.dart';
import '../domain/verificacion_repositorio.dart';
import 'textos_verificacion.dart';
import 'verificacion_pantalla.dart';

/// «Estado de la cuenta» del cliente: qué sigue según el servidor, lo que
/// todavía falta enviar y la salida a la verificación. Solo se pinta
/// mientras falte algo, esté en revisión o la rechacen; con todo listo no
/// ocupa lugar. La regla es del servidor: aquí solo se muestra.
class TarjetaEstadoCuenta extends StatelessWidget {
  const TarjetaEstadoCuenta({
    required this.verificacion,
    required this.alAbrir,
    super.key,
  });

  final VerificacionIdentidad verificacion;
  final VoidCallback alAbrir;

  /// Hay algo que decirle a la persona.
  static bool seMuestra(VerificacionIdentidad v) =>
      v.siguientePaso != SiguientePasoVerificacion.listo &&
          v.siguientePaso != SiguientePasoVerificacion.inicio ||
      v.documentosFaltantes.isNotEmpty;

  @override
  Widget build(BuildContext context) {
    if (!seMuestra(verificacion)) return const SizedBox.shrink();
    final l10n = AppLocalizations.of(context);
    final paso = verificacion.siguientePaso;
    final motivo = verificacion.estado == EstadoVerificacion.rechazado
        ? verificacion.motivoRechazo
        : null;
    final faltantes = verificacion.documentosFaltantes;
    return TarjetaPaginaCampo(
      key: const Key('estado-cuenta-cliente'),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              IconoBurbujaCampo(paso.icono),
              const SizedBox(width: EspaciadoCampo.m),
              Expanded(
                child: Semantics(
                  liveRegion: true,
                  child: TituloSeccionPaginaCampo(
                    titulo: l10n.estadoCuentaClienteTitulo,
                    detalle: paso.titulo(l10n),
                  ),
                ),
              ),
            ],
          ),
          if (faltantes.isNotEmpty) ...[
            const SizedBox(height: EspaciadoCampo.m),
            Text(
              l10n.estadoCuentaClienteFalta,
              style: TipografiaCampo.etiquetaCampo,
            ),
            const SizedBox(height: EspaciadoCampo.xs),
            for (final tipo in faltantes)
              Padding(
                padding: const EdgeInsets.only(top: EspaciadoCampo.xs),
                child: Row(
                  children: [
                    Icon(tipo.icono, color: context.paleta.textoSecundario),
                    const SizedBox(width: EspaciadoCampo.s),
                    Expanded(
                      child: Text(
                        tipo.etiqueta(l10n),
                        style: TipografiaCampo.metadato,
                      ),
                    ),
                  ],
                ),
              ),
          ],
          if (motivo != null) ...[
            const SizedBox(height: EspaciadoCampo.s),
            Text(
              l10n.cuentaMotivo(motivo),
              key: const Key('estado-cuenta-motivo'),
              style: TipografiaCampo.metadato.copyWith(
                color: context.paleta.error,
              ),
            ),
          ],
          const SizedBox(height: EspaciadoCampo.m),
          BotonSecundarioCampo(
            key: const Key('estado-cuenta-abrir'),
            onPressed: alAbrir,
            texto: l10n.estadoCuentaClienteAbrir,
          ),
        ],
      ),
    );
  }
}

/// La tarjeta con sus datos: lee la verificación al armarse y la relee al
/// volver de la pantalla de verificación. Sin repositorio o con la cuenta
/// al día no ocupa lugar; con error o sin red dice qué hacer.
class EstadoCuentaClientePerfil extends StatefulWidget {
  const EstadoCuentaClientePerfil({super.key});

  @override
  State<EstadoCuentaClientePerfil> createState() =>
      _EstadoCuentaClientePerfilState();
}

class _EstadoCuentaClientePerfilState extends State<EstadoCuentaClientePerfil> {
  late Future<VerificacionIdentidad> _futuro;

  @override
  void initState() {
    super.initState();
    _futuro = _leer();
  }

  Future<VerificacionIdentidad> _leer() =>
      context.read<VerificacionRepositorio>().ver();

  Future<void> _abrir() async {
    await abrirVerificacion(context);
    if (mounted) setState(() => _futuro = _leer());
  }

  @override
  Widget build(BuildContext context) {
    if (context.read<VerificacionRepositorio?>() == null) {
      return const SizedBox.shrink();
    }
    final l10n = AppLocalizations.of(context);
    return FutureBuilder<VerificacionIdentidad>(
      future: _futuro,
      builder: (context, snap) {
        if (snap.hasError) {
          return AvisoMarketplace(
            key: const Key('estado-cuenta-error'),
            mensaje: l10n.estadoCuentaClienteSinRed,
            tono: TonoAviso.error,
          );
        }
        final v = snap.data;
        if (v == null) {
          return const EsqueletoTarjetaDocumento();
        }
        return TarjetaEstadoCuenta(verificacion: v, alAbrir: _abrir);
      },
    );
  }
}
