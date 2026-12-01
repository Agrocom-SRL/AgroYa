import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../l10n/app_localizations.dart';
import '../../../nucleo/marketplace/ui/marketplace_ui.dart';
import '../../../nucleo/ui/componentes/componentes_campo.dart';
import '../../../nucleo/ui/paleta_campo.dart';
import '../../../nucleo/ui/tipografia_campo.dart';
import '../../../nucleo/ui/tokens_campo.dart';
import '../../../nucleo/ui/transiciones_campo.dart';
import '../domain/cultivos_repositorio.dart';
import '../domain/grupo_cultivo.dart';
import 'cultivo_detalle_pantalla.dart';
import 'cultivo_formulario_pantalla.dart';
import 'cultivos_cubit.dart';

/// «Mis cultivos»: lo que el cliente siembra, agrupado desde sus propiedades.
/// Cada cultivo muestra a qué propiedades pertenece y sus hectáreas; tocarlo
/// abre su detalle y el botón ámbar «+» de la cabecera agrega un cultivo a una
/// propiedad. En la API el cultivo es un texto de cada propiedad: no hay un
/// registro de cultivos aparte.
class CultivosPantalla extends StatelessWidget {
  const CultivosPantalla({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (context) =>
          CultivosCubit(context.read<CultivosRepositorio>())..cargar(),
      child: const _Pagina(),
    );
  }
}

class _Pagina extends StatelessWidget {
  const _Pagina();

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final cubit = context.read<CultivosCubit>();
    // Se abre desde el Perfil: la plantilla de sus páginas (cabecera de
    // pasto, tarjetas blancas sobre el fondo y la escala única).
    return BlocBuilder<CultivosCubit, CultivosEstado>(
      builder: (context, estado) => PaginaPerfilCampo(
        titulo: t.cultivosTitulo,
        acciones: [
          BotonIconoAmbarCampo(
            key: const ValueKey('cultivos-agregar'),
            icono: Icons.add_rounded,
            etiqueta: t.cultivosAgregar,
            onPressed: estado is CultivosListos
                ? () => abrirFormularioCultivo(context)
                : null,
          ),
        ],
        cuerpo: switch (estado) {
          CultivosCargando() => const Padding(
            padding: PaginaPerfilCampo.relleno,
            child: EsqueletoGrupoFilasCampo(filas: 4, conTitulo: false),
          ),
          CultivosFallidos(:final sinConexion) => EstadoErrorMarketplace(
            titulo: t.cultivosErrorTitulo,
            detalle: t.perfilErrorCargaDetalle,
            sinConexion: sinConexion,
            onReintentar: cubit.cargar,
          ),
          CultivosListos() when estado.grupos.isEmpty => EstadoVacioMarketplace(
            icono: Icons.eco_outlined,
            ilustracion: IlustracionCampo.vacioCultivos,
            titulo: t.cultivosVacioTitulo,
            detalle: t.cultivosVacioDetalle,
          ),
          CultivosListos(:final grupos) => ListView(
            padding: PaginaPerfilCampo.relleno,
            children: [
              TarjetaPaginaCampo(
                padding: EdgeInsets.zero,
                child: Column(
                  children: [
                    for (var i = 0; i < grupos.length; i++) ...[
                      if (i > 0)
                        Divider(
                          height: 1,
                          indent:
                              EspaciadoCampo.l +
                              FilaCultivo.lado +
                              EspaciadoCampo.m,
                          color: context.paleta.borde,
                        ),
                      FilaCultivo(
                        grupo: grupos[i],
                        onTap: () => Navigator.of(context).push(
                          TransicionesCampo.detalle<void>(
                            (_) => BlocProvider.value(
                              value: cubit,
                              child: CultivoDetallePantalla(
                                clave: grupos[i].clave,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
        },
      ),
    );
  }
}

/// Un cultivo: su foto (o el ícono sobre green-100), el nombre, las
/// propiedades que lo tienen (por nombre) y las hectáreas en mono a la
/// derecha. Con [onTap] se encoge al tocarla y abre el detalle.
class FilaCultivo extends StatelessWidget {
  const FilaCultivo({required this.grupo, this.onTap, super.key});

  final GrupoCultivo grupo;
  final VoidCallback? onTap;

  /// Lado de la miniatura del cultivo.
  static const double lado = 44;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final ha = t.perfilHectareasUnidad(
      FormatoMarketplace.hectareasNumero(grupo.hectareas),
    );
    final propiedades = grupo.nombres.join(', ');
    return Semantics(
      container: true,
      button: onTap != null,
      label: '${grupo.nombre}, $propiedades, $ha',
      excludeSemantics: true,
      child: PresionableCampo(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(EspaciadoCampo.l),
          child: Row(
            children: [
              MiniaturaCultivoCampo(cultivo: grupo.nombre, lado: lado),
              const SizedBox(width: EspaciadoCampo.m),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      grupo.nombre,
                      style: EscalaPaginaCampo.tituloFila(context),
                    ),
                    Text(
                      propiedades,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: EscalaPaginaCampo.secundario(context),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: EspaciadoCampo.m),
              CifraCampo(
                valor: FormatoMarketplace.hectareasNumero(grupo.hectareas),
                unidad: 'ha',
                estilo: TipografiaCampo.cifraDato,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
