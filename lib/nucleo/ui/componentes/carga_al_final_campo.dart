import 'package:flutter/material.dart';

import '../../../l10n/app_localizations.dart';
import '../paleta_campo.dart';
import '../tipografia_campo.dart';
import '../tokens_campo.dart';
import 'boton_secundario_campo.dart';

/// Envuelve una lista desplazable que se arma a mano (por ejemplo, agrupada
/// por día) y avisa cuándo pedir la página que sigue: al acercarse al final
/// o cuando el contenido no llena la pantalla y no habría desplazamiento que
/// lo dispare. No pide nada si ya hay un pedido en curso, si no hay más
/// páginas o si la última falló (ahí queda «Reintentar», ver
/// [PieDePaginaCampo]).
class CargaAlFinalCampo extends StatelessWidget {
  const CargaAlFinalCampo({
    required this.child,
    required this.hayMas,
    required this.alCargarMas,
    this.ocupado = false,
    this.conError = false,
    this.umbral = 240,
    this.alInicio = false,
    super.key,
  });

  final Widget child;
  final bool hayMas;

  /// Ya hay una página en camino.
  final bool ocupado;

  /// La última página pedida falló.
  final bool conError;

  /// Distancia al final, en píxeles, a partir de la cual se pide la página.
  final double umbral;
  final VoidCallback alCargarMas;

  /// Pide al acercarse al comienzo de la lista (un chat que se lee de abajo
  /// hacia arriba) en vez de al final.
  final bool alInicio;

  bool _revisar(ScrollMetrics m) {
    if (!hayMas || ocupado || conError) return false;
    final distancia = alInicio
        ? m.pixels - m.minScrollExtent
        : m.maxScrollExtent - m.pixels;
    if (distancia <= umbral) alCargarMas();
    return false;
  }

  @override
  Widget build(BuildContext context) {
    return NotificationListener<ScrollMetricsNotification>(
      onNotification: (n) => _revisar(n.metrics),
      child: NotificationListener<ScrollNotification>(
        onNotification: (n) => _revisar(n.metrics),
        child: child,
      ),
    );
  }
}

/// El pie de una lista paginada a mano: un indicador mientras llega la
/// página siguiente o, si falló, el mensaje con «Reintentar».
class PieDePaginaCampo extends StatelessWidget {
  const PieDePaginaCampo({
    required this.cargando,
    this.error,
    this.onReintentar,
    super.key,
  });

  final bool cargando;

  /// Mensaje si la página falló.
  final String? error;
  final VoidCallback? onReintentar;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final paleta = context.paleta;
    if (error != null) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: EspaciadoCampo.m),
        child: Column(
          children: [
            Text(
              error!,
              textAlign: TextAlign.center,
              style: TipografiaCampo.datoMono.copyWith(color: paleta.error),
            ),
            const SizedBox(height: EspaciadoCampo.s),
            BotonSecundarioCampo(
              texto: l10n.listaPaginadaReintentar,
              onPressed: onReintentar,
            ),
          ],
        ),
      );
    }
    if (!cargando) return const SizedBox.shrink();
    return Semantics(
      label: l10n.componentesCargando,
      child: const Padding(
        padding: EdgeInsets.symmetric(vertical: EspaciadoCampo.m),
        child: Center(
          child: SizedBox.square(
            dimension: 24,
            child: CircularProgressIndicator(strokeWidth: 2.5),
          ),
        ),
      ),
    );
  }
}
