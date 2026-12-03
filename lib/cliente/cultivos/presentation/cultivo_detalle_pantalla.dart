import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../l10n/app_localizations.dart';
import '../../../nucleo/marketplace/dominio/dominio.dart';
import '../../../nucleo/marketplace/ui/marketplace_ui.dart';
import '../../../nucleo/ui/componentes/componentes_campo.dart';
import '../../../nucleo/ui/paleta_campo.dart';
import '../../../nucleo/ui/tipografia_campo.dart';
import '../../../nucleo/ui/tokens_campo.dart';
import '../domain/grupo_cultivo.dart';
import 'cultivo_formulario_pantalla.dart';
import 'cultivos_cubit.dart';

/// El detalle de un cultivo: las propiedades que lo tienen, con sus
/// hectáreas. Tocar una abre «Cambiar cultivo» (cambiarlo o quitarlo) y el
/// «+» de la cabecera agrega otra propiedad a este mismo cultivo. Si la
/// última propiedad pierde el cultivo, la página se cierra sola.
class CultivoDetallePantalla extends StatelessWidget {
  const CultivoDetallePantalla({required this.clave, super.key});

  /// [GrupoCultivo.clave] del cultivo.
  final String clave;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    return BlocConsumer<CultivosCubit, CultivosEstado>(
      listenWhen: (_, ahora) => ahora is CultivosListos && !ahora.enviando,
      listener: (context, estado) {
        if (estado is CultivosListos && estado.grupo(clave) == null) {
          Navigator.of(context).maybePop();
        }
      },
      builder: (context, estado) {
        final grupo = estado is CultivosListos ? estado.grupo(clave) : null;
        return PaginaPerfilCampo(
          titulo: grupo?.nombre ?? t.cultivosTitulo,
          acciones: [
            BotonIconoAmbarCampo(
              key: const ValueKey('cultivo-detalle-agregar'),
              icono: Icons.add_rounded,
              etiqueta: t.cultivosAgregar,
              onPressed: grupo == null
                  ? null
                  : () => abrirFormularioCultivo(
                      context,
                      cultivoInicial: grupo.nombre,
                    ),
            ),
          ],
          cuerpo: grupo == null
              ? const SizedBox.shrink()
              : _Propiedades(grupo: grupo),
        );
      },
    );
  }
}

class _Propiedades extends StatelessWidget {
  const _Propiedades({required this.grupo});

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
          titulo: t.cultivosDetallePropiedades,
          detalle: t.cultivosDetalleResumen(
            t.cultivosPropiedades(grupo.cantidad),
            ha,
          ),
        ),
        const SizedBox(height: EspaciadoCampo.m),
        TarjetaPaginaCampo(
          padding: EdgeInsets.zero,
          child: Column(
            children: [
              for (var i = 0; i < grupo.propiedades.length; i++) ...[
                if (i > 0)
                  Divider(
                    height: 1,
                    indent:
                        EspaciadoCampo.l +
                        _FilaPropiedad.lado +
                        EspaciadoCampo.m,
                    color: context.paleta.borde,
                  ),
                _FilaPropiedad(
                  lote: grupo.propiedades[i],
                  onTap: () => abrirFormularioCultivo(
                    context,
                    propiedadId: grupo.propiedades[i].id,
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

class _FilaPropiedad extends StatelessWidget {
  const _FilaPropiedad({required this.lote, required this.onTap});

  final Lote lote;
  final VoidCallback onTap;

  static const double lado = 44;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final ha = FormatoMarketplace.hectareasNumero(lote.hectareas);
    return Semantics(
      container: true,
      button: true,
      label:
          '${lote.nombre}, ${lote.ubicacion}, ${t.perfilHectareasUnidad(ha)}. '
          '${t.cultivosCambiarDe(lote.nombre)}',
      excludeSemantics: true,
      child: PresionableCampo(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(EspaciadoCampo.l),
          child: Row(
            children: [
              MiniaturaCultivoCampo(cultivo: lote.cultivo, lado: lado),
              const SizedBox(width: EspaciadoCampo.m),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      lote.nombre,
                      style: EscalaPaginaCampo.tituloFila(context),
                    ),
                    Text(
                      lote.ubicacion,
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
                Icons.edit_outlined,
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
