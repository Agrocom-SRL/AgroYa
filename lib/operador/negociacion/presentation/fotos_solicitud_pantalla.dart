import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:agroya/l10n/app_localizations.dart';
import 'package:agroya/nucleo/marketplace/terrenos/presentation/visor_fotos_terreno.dart';
import 'package:agroya/nucleo/ui/componentes/componentes_campo.dart';
import 'package:agroya/operador/negociacion/domain/negociacion_repositorios.dart';
import 'package:agroya/operador/negociacion/presentation/fotos_solicitud_cubit.dart';
import 'package:agroya/operador/negociacion/presentation/piezas_mercado.dart';

/// Todas las fotos del terreno de una solicitud abierta, en cuadrícula de
/// miniaturas, con el mismo visor a pantalla completa. Se abre desde el
/// detalle de la solicitud, antes de ofertar. Carga con esqueleto, vacío
/// que orienta, error y sin conexión con «Reintentar»; los toques son de 56
/// (72 en el modo de campo oscuro).
class FotosSolicitudPantalla extends StatelessWidget {
  const FotosSolicitudPantalla({required this.solicitudId, super.key});

  final int solicitudId;

  /// Abre la página sobre la ruta actual.
  static Future<void> abrir(BuildContext context, int solicitudId) =>
      Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => FotosSolicitudPantalla(solicitudId: solicitudId),
        ),
      );

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return BlocProvider(
      create: (context) =>
          FotosSolicitudCubit(context.read<MercadoRepositorio>(), solicitudId)
            ..cargar(),
      child: BlocBuilder<FotosSolicitudCubit, FotosSolicitudEstado>(
        builder: (context, estado) => PaginaFotosCampo(
          titulo: l10n.terrenosFotosDelTerreno,
          fotos: fotosDeTerreno(l10n, estado.fotos),
          estado: switch (estado.carga) {
            CargaFotosSolicitud.cargando => EstadoPaginaFotosCampo.cargando,
            CargaFotosSolicitud.listo => EstadoPaginaFotosCampo.listo,
            CargaFotosSolicitud.error => EstadoPaginaFotosCampo.error,
            CargaFotosSolicitud.sinRed => EstadoPaginaFotosCampo.sinRed,
          },
          onReintentar: context.read<FotosSolicitudCubit>().cargar,
          textoVacio: l10n.terrenosClienteSubioFotosDel,
          ladoTactil: ladoTactilOperador(context),
          claveBase: 'foto-solicitud',
        ),
      ),
    );
  }
}
