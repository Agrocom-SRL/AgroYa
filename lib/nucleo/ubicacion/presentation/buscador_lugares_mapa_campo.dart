import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../l10n/app_localizations.dart';
import '../../marketplace/ui/ambito_mapa_campo.dart';
import '../../ui/componentes/buscador_lugar_campo.dart';
import '../data/buscador_lugares_asset.dart';
import '../domain/buscador_lugares.dart';
import '../domain/lugar.dart';
import 'buscador_lugares_cubit.dart';

/// Buscador de lugares sobre un mapa: [BuscadorLugarCampo] con su
/// [BuscadorLugaresCubit]. Al elegir un lugar centra el mapa del
/// `AmbitoMapaCampo` más cercano ahí, con el zoom de su tipo
/// ([zoomDe]), y la persona termina de mover el mapa hasta su propiedad.
///
/// Sin red ni ubicación del dispositivo: busca en el índice empaquetado
/// ([BuscadorLugaresAsset.compartido] si no se le pasa otro).
class BuscadorLugaresMapaCampo extends StatelessWidget {
  const BuscadorLugaresMapaCampo({
    this.buscador,
    this.sobreMapa = true,
    this.alElegir,
    super.key,
  });

  final BuscadorLugares? buscador;

  /// Con la sombra de un control flotante (arriba del mapa a pantalla
  /// completa); sin ella, en la página, sobre el mapa chico.
  final bool sobreMapa;

  /// Además de centrar el mapa.
  final ValueChanged<Lugar>? alElegir;

  /// El índice de lugares empaquetado, el mismo que usa el buscador: para
  /// saber qué municipio queda cerca de un punto.
  static Future<IndiceLugares> indice() =>
      BuscadorLugaresAsset.compartido.indice();

  /// Zoom al que abre cada tipo: la provincia entera, el pueblo con sus
  /// alrededores, el municipio (un área más grande).
  static double zoomDe(TipoLugar tipo) => switch (tipo) {
    TipoLugar.provincia => 9,
    TipoLugar.municipio => 11,
    TipoLugar.localidad => 13,
  };

  @override
  Widget build(BuildContext context) => BlocProvider(
    create: (_) =>
        BuscadorLugaresCubit(buscador ?? BuscadorLugaresAsset.compartido),
    child: _Vista(sobreMapa: sobreMapa, alElegir: alElegir),
  );
}

class _Vista extends StatelessWidget {
  const _Vista({required this.sobreMapa, this.alElegir});

  final bool sobreMapa;
  final ValueChanged<Lugar>? alElegir;

  static String detalleDe(AppLocalizations l10n, Lugar l) => [
    switch (l.tipo) {
      TipoLugar.provincia => l10n.buscadorLugarProvincia,
      TipoLugar.municipio => l10n.buscadorLugarMunicipio,
      TipoLugar.localidad => l10n.buscadorLugarLocalidad,
    },
    if (l.tipo != TipoLugar.provincia && l.provincia != null) l.provincia!,
    l.departamento,
  ].join(' · ');

  static IconData iconoDe(TipoLugar tipo) => switch (tipo) {
    TipoLugar.provincia => Icons.map_outlined,
    TipoLugar.municipio => Icons.account_balance_outlined,
    TipoLugar.localidad => Icons.place_outlined,
  };

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final cubit = context.read<BuscadorLugaresCubit>();
    return BlocBuilder<BuscadorLugaresCubit, EstadoBuscadorLugares>(
      builder: (context, estado) {
        final resultados = estado.resultados;
        return BuscadorLugarCampo(
          key: const ValueKey('buscador-lugares'),
          texto: estado.texto,
          marcador: l10n.buscadorLugarMarcador,
          etiqueta: l10n.buscadorLugarEtiqueta,
          etiquetaLimpiar: l10n.buscadorLugarLimpiar,
          sobreMapa: sobreMapa,
          resultados: [
            for (final l in resultados)
              ResultadoBuscadorCampo(
                titulo: l.nombre,
                detalle: detalleDe(l10n, l),
                icono: iconoDe(l.tipo),
              ),
          ],
          aviso: estado.fallo
              ? l10n.buscadorLugarFallo
              : estado.sinResultados
              ? l10n.buscadorLugarSinResultados(estado.texto.trim())
              : null,
          ayudaAviso: estado.sinResultados
              ? l10n.buscadorLugarSinResultadosAyuda
              : null,
          etiquetaResultados: resultados.isEmpty
              ? null
              : l10n.buscadorLugarResultados(resultados.length),
          alCambiar: cubit.buscar,
          alLimpiar: cubit.limpiar,
          alElegir: (i) {
            final lugar = resultados[i];
            FocusManager.instance.primaryFocus?.unfocus();
            cubit.elegir(lugar);
            AmbitoMapaCampo.de(
              context,
            )?.irA(lugar.punto, BuscadorLugaresMapaCampo.zoomDe(lugar.tipo));
            alElegir?.call(lugar);
          },
        );
      },
    );
  }
}
