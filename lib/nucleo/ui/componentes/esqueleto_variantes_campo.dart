import 'package:flutter/material.dart';

import '../paleta_campo.dart';
import '../tokens_campo.dart';
import 'esqueleto_campo.dart';
import 'tarjeta_campo.dart';

/// Formas de [EsqueletoCampo] recortadas a la silueta de un componente real
/// — así la lista no "salta" cuando llegan los datos: el esqueleto ya ocupa
/// el espacio y la posición exacta del contenido final: fila de lista,
/// perfil y mapa. La oferta y las siluetas de cada tarjeta y pantalla viven
/// en `esqueleto_formas_campo.dart`. Respetan "reducir movimiento" porque
/// delegan el barrido en [EsqueletoCampo].

/// Fila de lista en espera — misma geometría que `ItemListaCampo`.
class EsqueletoFilaListaCampo extends StatelessWidget {
  const EsqueletoFilaListaCampo({super.key});

  @override
  Widget build(BuildContext context) {
    return TarjetaCampo(
      padding: const EdgeInsets.all(16),
      child: Row(
        children: [
          const EsqueletoCampo(ancho: 38, alto: 38, radio: 12),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                const EsqueletoCampo(ancho: 140, alto: 15),
                const SizedBox(height: 6),
                const EsqueletoCampo(ancho: 90, alto: 12),
              ],
            ),
          ),
          const SizedBox(width: 12),
          const EsqueletoCampo(ancho: 48, alto: 16),
        ],
      ),
    );
  }
}

/// Encabezado de perfil en espera: avatar circular, nombre y una fila de
/// métricas. Para el perfil del proveedor y el detalle de un operador elegido.
class EsqueletoPerfilCampo extends StatelessWidget {
  const EsqueletoPerfilCampo({super.key});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            const EsqueletoCampo(ancho: 72, alto: 72, radio: 36),
            const SizedBox(width: EspaciadoCampo.l),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  const EsqueletoCampo(ancho: 150, alto: 20),
                  const SizedBox(height: EspaciadoCampo.s),
                  const EsqueletoCampo(ancho: 100, alto: 14),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: EspaciadoCampo.xl),
        Row(
          children: [
            for (var i = 0; i < 3; i++) ...[
              if (i > 0) const SizedBox(width: EspaciadoCampo.l),
              Expanded(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const EsqueletoCampo(alto: 22),
                    const SizedBox(height: EspaciadoCampo.xs),
                    const EsqueletoCampo(alto: 10),
                  ],
                ),
              ),
            ],
          ],
        ),
      ],
    );
  }
}

/// Rectángulo a sangre con un marcador fijo — lo que ocupa `MapaLote` o
/// `MapaExpandibleCampo` mientras no hay posición ni lotes para dibujar.
class EsqueletoMapaCampo extends StatelessWidget {
  const EsqueletoMapaCampo({this.alto = 180, super.key});

  final double alto;

  @override
  Widget build(BuildContext context) {
    final paleta = context.paleta;
    return ClipRRect(
      borderRadius: BorderRadius.circular(RadioCampo.media),
      child: SizedBox(
        height: alto,
        width: double.infinity,
        child: Stack(
          alignment: Alignment.center,
          children: [
            Positioned.fill(child: EsqueletoCampo(radio: 0, alto: alto)),
            Icon(
              Icons.location_on_rounded,
              size: 28,
              color: paleta.texto.withValues(alpha: 0.22),
            ),
          ],
        ),
      ),
    );
  }
}
