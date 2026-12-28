import 'package:flutter/material.dart';

import '../../../l10n/app_localizations.dart';
import '../../../nucleo/marketplace/ui/marketplace_ui.dart';
import '../../../nucleo/ui/componentes/componentes_campo.dart';
import '../../../nucleo/ui/paleta_campo.dart';
import '../../../nucleo/ui/tipografia_campo.dart';
import '../../../nucleo/ui/tokens_campo.dart';
import '../../../nucleo/ui/transiciones_campo.dart';
import '../../solicitudes/domain/solicitud.dart';
import '../../solicitudes/presentation/solicitud_detalle_pantalla.dart';
import '../domain/grupo_cultivo.dart';

/// El detalle de un cultivo: las solicitudes en que se pidió, con su
/// propiedad, su fecha y sus hectáreas. Tocar una la abre.
class CultivoDetallePantalla extends StatelessWidget {
  const CultivoDetallePantalla({required this.grupo, super.key});

  final GrupoCultivo grupo;

  @override
  Widget build(BuildContext context) => PaginaPerfilCampo(
    titulo: grupo.nombre,
    cuerpo: _Solicitudes(grupo: grupo),
  );
}

class _Solicitudes extends StatelessWidget {
  const _Solicitudes({required this.grupo});

  final GrupoCultivo grupo;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final ha = t.perfilHectareasUnidad(
      FormatoMarketplace.hectareasNumero(grupo.hectareas),
    );
    return ListView(
      padding: PaginaPerfilCampo.relleno,
      children: [
        TituloSeccionPaginaCampo(
          titulo: t.cultivosDetalleSolicitudes,
          detalle: t.cultivosDetalleResumen(
            t.cultivosSolicitudes(grupo.cantidad),
            ha,
          ),
        ),
        const SizedBox(height: EspaciadoCampo.m),
        TarjetaPaginaCampo(
          padding: EdgeInsets.zero,
          child: Column(
            children: [
              for (var i = 0; i < grupo.solicitudes.length; i++) ...[
                if (i > 0)
                  Divider(
                    height: 1,
                    indent:
                        EspaciadoCampo.l +
                        _FilaSolicitud.lado +
                        EspaciadoCampo.m,
                    color: context.paleta.borde,
                  ),
                _FilaSolicitud(
                  solicitud: grupo.solicitudes[i],
                  onTap: () => Navigator.of(context).push(
                    TransicionesCampo.detalle<void>(
                      (_) => SolicitudDetallePantalla(
                        solicitudId: grupo.solicitudes[i].id,
                      ),
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }
}

class _FilaSolicitud extends StatelessWidget {
  const _FilaSolicitud({required this.solicitud, required this.onTap});

  final Solicitud solicitud;
  final VoidCallback onTap;

  static const double lado = 44;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final ha = FormatoMarketplace.hectareasNumero(solicitud.hectareas);
    final propiedad = solicitud.lote.nombre;
    final fecha = FormatoMarketplace.fechaCorta(solicitud.ventanaDesde);
    return Semantics(
      container: true,
      button: true,
      label: '$propiedad, $fecha, ${t.perfilHectareasUnidad(ha)}',
      excludeSemantics: true,
      child: PresionableCampo(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(EspaciadoCampo.l),
          child: Row(
            children: [
              MiniaturaCultivoCampo(cultivo: solicitud.cultivo, lado: lado),
              const SizedBox(width: EspaciadoCampo.m),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      propiedad,
                      style: EscalaPaginaCampo.tituloFila(context),
                    ),
                    Text(
                      fecha,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: EscalaPaginaCampo.secundario(context),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: EspaciadoCampo.m),
              CifraCampo(
                valor: ha,
                unidad: 'ha',
                estilo: TipografiaCampo.cifraDato,
              ),
              const SizedBox(width: EspaciadoCampo.xs),
              Icon(
                Icons.chevron_right_rounded,
                size: 20,
                color: context.paleta.textoSecundario,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
