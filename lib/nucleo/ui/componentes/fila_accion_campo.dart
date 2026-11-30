import 'package:flutter/material.dart';

import '../../marketplace/ui/superficie_marketplace.dart';
import '../../flavor.dart';
import '../paleta_campo.dart';
import '../tema_campo.dart';
import '../tokens_campo.dart';
import 'icono_burbuja_campo.dart';
import 'presionable_campo.dart';

/// Fila de acción del perfil: burbuja ámbar con el ícono, título, detalle y
/// al final un [trailing] (p. ej. [PildoraContadorCampo]) o el chevron. Es
/// una tarjeta propia; en las pantallas de ajustes se usa [FilaAjusteCampo].
class FilaAccionCampo extends StatelessWidget {
  const FilaAccionCampo({
    required this.icono,
    required this.titulo,
    required this.alToque,
    this.detalle,
    this.trailing,
    this.clave,
    super.key,
  });

  final IconData icono;
  final String titulo;
  final String? detalle;
  final VoidCallback alToque;
  final Widget? trailing;

  /// Llave de la tarjeta (para pruebas).
  final Key? clave;

  @override
  Widget build(BuildContext context) {
    final texto = Theme.of(context).textTheme;
    final paleta = context.paleta;
    return Semantics(
      button: true,
      onTap: alToque,
      label: detalle == null ? titulo : '$titulo. $detalle',
      excludeSemantics: true,
      child: SuperficieMarketplace(
        key: clave,
        onTap: alToque,
        child: ConstrainedBox(
          constraints: const BoxConstraints(
            minHeight: ObjetivoTactilCampo.guantes - EspaciadoCampo.xxl,
          ),
          child: Row(
            children: [
              IconoBurbujaCampo(icono),
              const SizedBox(width: EspaciadoCampo.m),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(titulo, style: texto.titleMedium),
                    if (detalle != null)
                      Text(
                        detalle!,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: texto.bodyMedium?.copyWith(
                          color: paleta.textoSecundario,
                        ),
                      ),
                  ],
                ),
              ),
              if (trailing != null) ...[
                trailing!,
                const SizedBox(width: EspaciadoCampo.s),
              ],
              Icon(Icons.chevron_right_rounded, color: paleta.textoSecundario),
            ],
          ),
        ),
      ),
    );
  }
}

/// Fila de un grupo de opciones ([GrupoFilasCampo]): casilla con el ícono de
/// línea sobre el contenedor del acento (green-100 en el cliente), título,
/// detalle y chevron. Va dentro de un grupo con divisores finos, nunca como
/// tarjeta propia. Se encoge al presionarla ([PresionableCampo]).
///
/// Sin [alToque] es informativa: sin chevron y sin anunciarse como botón.
/// [destructiva] pinta ícono y título en el color de error (eliminar la
/// cuenta). El alto mínimo sigue al flavor: 48 en el cliente, 56 en el piloto.
class FilaAjusteCampo extends StatelessWidget {
  const FilaAjusteCampo({
    required this.icono,
    required this.titulo,
    this.alToque,
    this.detalle,
    this.trailing,
    this.destructiva = false,
    this.clave,
    super.key,
  });

  final IconData icono;
  final String titulo;
  final String? detalle;
  final VoidCallback? alToque;

  /// Reemplaza al chevron (p. ej. un interruptor).
  final Widget? trailing;
  final bool destructiva;

  /// Llave de la parte tocable (para pruebas).
  final Key? clave;

  /// Lado de la casilla del ícono.
  static const double ladoIcono = 36;

  @override
  Widget build(BuildContext context) {
    final texto = Theme.of(context).textTheme;
    final paleta = context.paleta;
    final cliente = context.temaCampo.flavor == Flavor.cliente;
    final colorTitulo = destructiva ? paleta.error : paleta.texto;
    return Semantics(
      button: alToque != null,
      label: detalle == null ? titulo : '$titulo. $detalle',
      excludeSemantics: true,
      child: PresionableCampo(
        key: clave,
        onTap: alToque,
        forma: BorderRadius.zero,
        child: ConstrainedBox(
          constraints: BoxConstraints(
            minHeight: cliente
                ? ObjetivoTactilCampo.minimo
                : ObjetivoTactilCampo.guantes,
          ),
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: EspaciadoCampo.l,
              vertical: EspaciadoCampo.m,
            ),
            child: Row(
              children: [
                Container(
                  width: ladoIcono,
                  height: ladoIcono,
                  decoration: BoxDecoration(
                    color: destructiva
                        ? paleta.errorContenedor
                        : paleta.acentoContenedor,
                    borderRadius: BorderRadius.circular(RadioCampo.chip),
                  ),
                  child: Icon(
                    icono,
                    size: 20,
                    color: destructiva
                        ? paleta.sobreErrorContenedor
                        : paleta.sobreAcentoContenedor,
                  ),
                ),
                const SizedBox(width: EspaciadoCampo.m),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        titulo,
                        style: texto.titleMedium?.copyWith(color: colorTitulo),
                      ),
                      if (detalle != null)
                        Text(
                          detalle!,
                          style: texto.bodyMedium?.copyWith(
                            color: paleta.textoSecundario,
                          ),
                        ),
                    ],
                  ),
                ),
                if (trailing != null)
                  trailing!
                else if (alToque != null)
                  Icon(
                    Icons.chevron_right_rounded,
                    color: paleta.textoSecundario,
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Grupo de filas del perfil: un [titulo] discreto (encabezado para el lector
/// de pantalla) y una sola superficie de radio 18 con las [filas] separadas
/// por un divisor fino que arranca después de la casilla del ícono. Sin borde
/// en el cliente; con el borde tenue de la tarjeta compacta en el piloto.
/// Las filas suelen ser [FilaAjusteCampo]; las nulas no se muestran.
class GrupoFilasCampo extends StatelessWidget {
  const GrupoFilasCampo({required this.filas, this.titulo, super.key});

  final String? titulo;
  final List<Widget> filas;

  @override
  Widget build(BuildContext context) {
    final paleta = context.paleta;
    const sangria =
        EspaciadoCampo.l + FilaAjusteCampo.ladoIcono + EspaciadoCampo.m;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (titulo != null)
          Padding(
            padding: const EdgeInsets.only(
              left: EspaciadoCampo.xs,
              bottom: EspaciadoCampo.s,
            ),
            child: Semantics(
              header: true,
              child: Text(
                titulo!,
                style: Theme.of(
                  context,
                ).textTheme.titleSmall?.copyWith(color: paleta.textoSecundario),
              ),
            ),
          ),
        Material(
          color: paleta.superficie,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(RadioCampo.tarjetaCompacta),
            side: context.bordeTarjetaCompacta,
          ),
          clipBehavior: Clip.antiAlias,
          child: Column(
            children: [
              for (var i = 0; i < filas.length; i++) ...[
                if (i > 0)
                  Divider(
                    height: 1,
                    thickness: 1,
                    indent: sangria,
                    color: paleta.borde,
                  ),
                filas[i],
              ],
            ],
          ),
        ),
      ],
    );
  }
}

/// Pastilla roja con un número (p. ej. cuántos drones). Fondo [PaletaCampo.error]
/// y texto del color del fondo de pantalla: cumple AA en claro y en oscuro.
class PildoraContadorCampo extends StatelessWidget {
  const PildoraContadorCampo(this.cantidad, {super.key});

  final int cantidad;

  @override
  Widget build(BuildContext context) {
    final paleta = context.paleta;
    return Container(
      constraints: const BoxConstraints(minWidth: 24, minHeight: 24),
      padding: const EdgeInsets.symmetric(horizontal: EspaciadoCampo.s),
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: paleta.error,
        borderRadius: BorderRadius.circular(RadioCampo.capsula),
      ),
      child: Text(
        '$cantidad',
        style: Theme.of(context).textTheme.labelMedium?.copyWith(
          color: paleta.fondo,
          fontWeight: FontWeight.w800,
        ),
      ),
    );
  }
}
