import 'package:decimal/decimal.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../l10n/app_localizations.dart';
import '../../../nucleo/marketplace/dominio/dominio.dart';
import '../../../nucleo/marketplace/ui/marketplace_ui.dart';
import '../../../nucleo/ui/colores_campo.dart';
import '../../../nucleo/ui/componentes/componentes_campo.dart';
import '../../../nucleo/ui/paleta_campo.dart';
import '../../../nucleo/ui/tokens_campo.dart';
import '../../solicitar/domain/solicitud_repositorio.dart';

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
    return Scaffold(
      appBar: AppBar(title: Text(t.cultivosTitulo)),
      body: FuturoEstable<List<Lote>>(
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
              padding: EdgeInsets.all(EspaciadoCampo.l),
              child: EsqueletoCampo(alto: 160),
            );
          }
          final grupos = agruparCultivos(lotes);
          if (grupos.isEmpty) {
            return EstadoVacioMarketplace(
              icono: Icons.eco_outlined,
              titulo: t.cultivosVacioTitulo,
              detalle: t.cultivosVacioDetalle,
            );
          }
          return ListView(
            padding: const EdgeInsets.all(EspaciadoCampo.l),
            children: [
              SuperficieMarketplace(
                padding: EdgeInsets.zero,
                child: Column(
                  children: [
                    for (var i = 0; i < grupos.length; i++) ...[
                      if (i > 0)
                        Divider(height: 1, color: context.paleta.borde),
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

/// Un cultivo con sus propiedades y su superficie total.
class GrupoCultivo {
  const GrupoCultivo(this.nombre, this.propiedades, this.hectareas);

  final String nombre;
  final int propiedades;
  final Decimal hectareas;
}

/// Agrupa las propiedades por cultivo; las que no tienen cultivo no cuentan.
/// Orden: más hectáreas primero.
List<GrupoCultivo> agruparCultivos(List<Lote> lotes) {
  final mapa = <String, (int, Decimal)>{};
  for (final l in lotes) {
    final c = l.cultivo.trim();
    if (c.isEmpty) continue;
    final (n, ha) = mapa[c] ?? (0, Decimal.zero);
    mapa[c] = (n + 1, ha + l.hectareas);
  }
  return [
    for (final e in mapa.entries) GrupoCultivo(e.key, e.value.$1, e.value.$2),
  ]..sort((a, b) => b.hectareas.compareTo(a.hectareas));
}

class _FilaCultivo extends StatelessWidget {
  const _FilaCultivo({required this.grupo});

  final GrupoCultivo grupo;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final paleta = context.paleta;
    final texto = Theme.of(context).textTheme;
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
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: paleta.acentoContenedor,
                shape: BoxShape.circle,
              ),
              child: Icon(
                Icons.eco_outlined,
                size: 22,
                color: paleta.brillo == Brightness.light
                    ? ColoresCampo.verdeHierba
                    : paleta.acentoTexto,
              ),
            ),
            const SizedBox(width: EspaciadoCampo.m),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(grupo.nombre, style: texto.titleMedium),
                  Text(
                    t.cultivosPropiedades(grupo.propiedades),
                    style: texto.bodyMedium?.copyWith(
                      color: paleta.textoSecundario,
                    ),
                  ),
                ],
              ),
            ),
            Text(ha, style: texto.titleSmall),
          ],
        ),
      ),
    );
  }
}
