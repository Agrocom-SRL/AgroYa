import 'package:flutter/material.dart';

import '../../../l10n/app_localizations.dart';
import '../paleta_campo.dart';
import '../tema_campo.dart';
import '../tipografia_campo.dart';
import '../tokens_campo.dart';
import 'burbuja_negociacion_campo.dart';
import 'cifra_campo.dart';
import 'icono_burbuja_campo.dart';

/// Una ronda del historial: quién la propuso, su número y sus cifras ya
/// formateadas (sin moneda: «121», «4.840»).
class RondaHistorialCampo {
  const RondaHistorialCampo({
    required this.numero,
    required this.autor,
    required this.quien,
    required this.precioHa,
    this.total,
    this.detalle,
    this.nota,
    this.vigente = false,
  });

  /// Número visible de la ronda, desde 1.
  final int numero;

  /// Decide el ícono: persona para el cliente, dron para el piloto.
  final AutorRonda autor;

  /// Cómo se nombra a quien la propuso en esta app («Cliente», «Tú»,
  /// «Piloto B»).
  final String quien;

  /// Precio por hectárea, sin moneda ni unidad.
  final String precioHa;

  /// Total de la ronda, sin moneda.
  final String? total;

  /// Rótulo corto junto al número («Publicado»).
  final String? detalle;

  /// Lo que escribió su autor para explicar el precio.
  final String? nota;

  /// La oferta de la contraparte que espera respuesta: lleva la pastilla
  /// ámbar «Vigente» (texto además de color).
  final bool vigente;
}

/// Molécula «historial de rondas»: la negociación como una lista compacta
/// a ancho completo dentro de una tarjeta blanca (radio 18, el borde de la
/// tarjeta compacta). Cada fila: casilla green-100 con el ícono de quién
/// propuso ([IconoBurbujaCampo]), su nombre en 14/700 y «Ronda N» en el
/// tono secundario; a la derecha, el precio por hectárea en mono 17/700 con
/// «Bs» en Manrope delante y el total debajo en mono 13. La justificación
/// va bajo el nombre. Con el texto muy ampliado las cifras bajan bajo el
/// nombre. La usan la negociación del piloto y el detalle de una oferta del
/// cliente; no calcula ni ordena: recibe las rondas armadas.
class HistorialRondasCampo extends StatelessWidget {
  const HistorialRondasCampo({required this.rondas, super.key});

  final List<RondaHistorialCampo> rondas;

  /// Desde esta escala de texto las cifras bajan bajo el nombre.
  static const double escalaApilada = 1.3;

  @override
  Widget build(BuildContext context) {
    final paleta = context.paleta;
    return Material(
      color: paleta.superficie,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(RadioCampo.tarjetaCompacta),
        side: context.bordeTarjetaCompacta,
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (var i = 0; i < rondas.length; i++) ...[
            if (i > 0)
              Divider(
                height: 1,
                thickness: 1,
                indent: EspaciadoCampo.l,
                endIndent: EspaciadoCampo.l,
                color: paleta.borde,
              ),
            _FilaRonda(
              key: ValueKey('historial-ronda-${rondas[i].numero}'),
              ronda: rondas[i],
            ),
          ],
        ],
      ),
    );
  }
}

class _FilaRonda extends StatelessWidget {
  const _FilaRonda({required this.ronda, super.key});

  final RondaHistorialCampo ronda;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final paleta = context.paleta;
    final r = ronda;
    final apilado =
        MediaQuery.textScalerOf(context).scale(10) / 10 >=
        HistorialRondasCampo.escalaApilada;
    final cifras = Column(
      crossAxisAlignment: apilado
          ? CrossAxisAlignment.start
          : CrossAxisAlignment.end,
      mainAxisSize: MainAxisSize.min,
      children: [
        CifraCampo(
          valor: r.precioHa,
          prefijo: 'Bs',
          unidad: '/ha',
          estilo: TipografiaCampo.cifraDato,
        ),
        if (r.total != null)
          CifraCampo(
            valor: r.total!,
            prefijo: l10n.componentesHistorialTotal,
            estilo: TipografiaCampo.cifraSecundaria,
            color: paleta.textoSecundario,
          ),
      ],
    );
    final rotulo = [
      l10n.componentesHistorialRonda(r.numero),
      ?r.detalle,
    ].join(' · ');
    return Semantics(
      container: true,
      label: l10n.componentesHistorialSemantica(
        r.numero,
        r.quien,
        r.precioHa,
        r.total == null ? '' : l10n.componentesHistorialTotalSufijo(r.total!),
        r.vigente ? l10n.componentesHistorialVigenteSufijo : '',
        r.nota == null ? '' : l10n.componentesNotaSufijo(r.nota!),
      ),
      excludeSemantics: true,
      child: Padding(
        padding: const EdgeInsets.all(EspaciadoCampo.l),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            IconoBurbujaCampo(
              r.autor == AutorRonda.cliente
                  ? Icons.person_outline_rounded
                  : Icons.flight_rounded,
            ),
            const SizedBox(width: EspaciadoCampo.m),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Wrap(
                    spacing: EspaciadoCampo.s,
                    runSpacing: EspaciadoCampo.xs,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      Text(
                        r.quien,
                        style: TipografiaCampo.tituloTarjeta.copyWith(
                          color: paleta.texto,
                        ),
                      ),
                      if (r.vigente) const _PastillaVigente(),
                    ],
                  ),
                  Text(
                    rotulo,
                    style: TipografiaCampo.ayuda.copyWith(
                      color: paleta.textoSecundario,
                    ),
                  ),
                  if (apilado) ...[
                    const SizedBox(height: EspaciadoCampo.xs),
                    cifras,
                  ],
                  if (r.nota != null) ...[
                    const SizedBox(height: EspaciadoCampo.s),
                    Text(
                      r.nota!,
                      style: TipografiaCampo.cuerpoSecundario.copyWith(
                        color: paleta.texto,
                      ),
                    ),
                  ],
                ],
              ),
            ),
            if (!apilado) ...[const SizedBox(width: EspaciadoCampo.m), cifras],
          ],
        ),
      ),
    );
  }
}

/// «Vigente» en ámbar tenue: la oferta de la contraparte que espera
/// respuesta.
class _PastillaVigente extends StatelessWidget {
  const _PastillaVigente();

  @override
  Widget build(BuildContext context) {
    final paleta = context.paleta;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: paleta.ambarContenedor,
        borderRadius: BorderRadius.circular(RadioCampo.capsula),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: EspaciadoCampo.s,
          vertical: EspaciadoCampo.xs / 2,
        ),
        child: Text(
          AppLocalizations.of(context).componentesHistorialVigente,
          style: TipografiaCampo.minimo.copyWith(
            color: paleta.sobreAmbarContenedor,
          ),
        ),
      ),
    );
  }
}
