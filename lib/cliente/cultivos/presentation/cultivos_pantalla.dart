import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../l10n/app_localizations.dart';
import '../../../nucleo/marketplace/dominio/dominio.dart';
import '../../../nucleo/marketplace/ui/marketplace_ui.dart';
import '../../../nucleo/ui/componentes/componentes_campo.dart';
import '../../../nucleo/ui/paleta_campo.dart';
import '../../../nucleo/ui/tipografia_campo.dart';
import '../../../nucleo/ui/tokens_campo.dart';
import '../../solicitar/domain/solicitud_repositorio.dart';
import '../domain/grupo_cultivo.dart';

/// «Mis cultivos»: lo que el cliente siembra, agrupado desde sus propiedades
/// (cada cultivo con cuántas propiedades y hectáreas lo tienen). No hay un
/// catálogo aparte: se arma con `lotesDelCliente`.
class CultivosPantalla extends StatefulWidget {
  const CultivosPantalla({super.key});

  @override
  State<CultivosPantalla> createState() => _CultivosPantallaState();
}

class _CultivosPantallaState extends State<CultivosPantalla> {
  int _intento = 0;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    // Se abre desde el Perfil: la plantilla de sus páginas (cabecera de
    // pasto, tarjetas blancas sobre el fondo y la escala única).
    return PaginaPerfilCampo(
      titulo: t.cultivosTitulo,
      cuerpo: FuturoEstable<List<Lote>>(
        key: ValueKey(_intento),
        crear: () => context.read<SolicitudRepositorio>().lotesDelCliente(),
        builder: (context, snap) {
          if (snap.hasError) {
            return EstadoErrorMarketplace(
              titulo: t.cultivosErrorTitulo,
              detalle: t.perfilErrorCargaDetalle,
              onReintentar: () => setState(() => _intento++),
            );
          }
          final lotes = snap.data;
          if (lotes == null) {
            return const Padding(
              padding: PaginaPerfilCampo.relleno,
              child: EsqueletoGrupoFilasCampo(filas: 4, conTitulo: false),
            );
          }
          final grupos = agruparCultivos(lotes);
          if (grupos.isEmpty) {
            return EstadoVacioMarketplace(
              icono: Icons.eco_outlined,
              ilustracion: IlustracionCampo.vacioCultivos,
              titulo: t.cultivosVacioTitulo,
              detalle: t.cultivosVacioDetalle,
            );
          }
          return ListView(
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
                              _FilaCultivo.lado +
                              EspaciadoCampo.m,
                          color: context.paleta.borde,
                        ),
                      _FilaCultivo(grupo: grupos[i]),
                    ],
                  ],
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

/// Un cultivo: su foto (o el ícono sobre green-100), el nombre, cuántas
/// propiedades lo tienen y las hectáreas en mono a la derecha.
class _FilaCultivo extends StatelessWidget {
  const _FilaCultivo({required this.grupo});

  final GrupoCultivo grupo;

  /// Lado de la miniatura del cultivo.
  static const double lado = 44;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final ha = t.perfilHectareasUnidad(
      FormatoMarketplace.hectareasNumero(grupo.hectareas),
    );
    return Semantics(
      container: true,
      label:
          '${grupo.nombre}, ${t.cultivosPropiedades(grupo.propiedades)}, $ha',
      excludeSemantics: true,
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
                    t.cultivosPropiedades(grupo.propiedades),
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
    );
  }
}
