import 'package:flutter/material.dart';

import '../../flavor.dart';
import '../paleta_campo.dart';
import '../tema_campo.dart';
import '../tipografia_campo.dart';
import '../tokens_campo.dart';
import 'contador_campo.dart';

/// Átomo «chip compacto»: una opción de filtro o de selección con lo visible
/// chico (una píldora de [altoVisible], texto 13/700) y el área táctil
/// grande alrededor ([ladoTactil]: 48 en el cliente, 56 en el operador y 72
/// en su oscuro de campo, ADR 0008). Así una fila de filtros no se ve
/// pesada y se elige igual con guantes.
///
/// Elegido: fondo `acentoContenedor` (green-100), borde de 1,5 en el acento,
/// texto `sobreAcentoContenedor` y un check: el estado nunca depende solo del
/// color. Sin elegir: superficie, borde `bordeFuerte` de 1 y texto
/// secundario; si trae [icono], va a la izquierda en el mismo tono. El
/// cambio de fondo dura 160 ms (inmediato con «reducir movimiento»).
///
/// [contador] (por ejemplo, las notificaciones sin leer de un grupo) va a la
/// derecha en un [ContadorCampo] ámbar: lo pendiente es el 10 %. Se anuncia
/// como botón seleccionable con [etiqueta] y, si hay, «N sin leer» según
/// [etiquetaContador]. Al tocarlo da la háptica de selección.
///
/// [ChipCompactoCampo.filtro] es la variante de la franja de filtros rápidos
/// del mercado del operador: una cápsula más chica ([altoVisibleFiltro], 32,
/// como los de Apple Maps) rellena en `superficie2` con el borde de 1 px del
/// tema y el texto en `texto`; elegida, igual que la de por defecto. No lleva
/// tinta de toque: toda el área táctil es un solo [GestureDetector].
class ChipCompactoCampo extends StatelessWidget {
  const ChipCompactoCampo({
    required this.etiqueta,
    required this.seleccionado,
    required this.alTocar,
    this.icono,
    this.contador = 0,
    this.etiquetaContador,
    super.key,
  }) : _filtro = false;

  /// Variante de filtro rápido: sin ícono propio ni contador.
  const ChipCompactoCampo.filtro({
    required this.etiqueta,
    required this.seleccionado,
    required this.alTocar,
    super.key,
  }) : icono = null,
       contador = 0,
       etiquetaContador = null,
       _filtro = true;

  final bool _filtro;

  final String etiqueta;
  final bool seleccionado;

  /// Nulo = deshabilitado.
  final VoidCallback? alTocar;

  /// Ícono propio de la opción (se reemplaza por el check al elegirla).
  final IconData? icono;

  /// Cifra ámbar a la derecha; 0 = nada.
  final int contador;

  /// Lo que suma el lector de pantalla por la cifra («3 sin leer»).
  final String? etiquetaContador;

  /// Alto de la píldora visible.
  static const double altoVisible = 36;

  /// Alto de la cápsula visible de [ChipCompactoCampo.filtro].
  static const double altoVisibleFiltro = EspaciadoCampo.xxl;

  /// Área táctil según el flavor y el modo.
  static double ladoTactil(BuildContext context) {
    if (context.temaCampo.flavor != Flavor.operador) {
      return ObjetivoTactilCampo.minimo;
    }
    return context.paleta.esCampo
        ? ObjetivoTactilCampo.campo
        : ObjetivoTactilCampo.guantes;
  }

  static const double _tamanoIcono = 16;

  @override
  Widget build(BuildContext context) {
    final paleta = context.paleta;
    final alTocar = this.alTocar;
    final toque = alTocar == null
        ? null
        : () {
            HapticaCampo.seleccion();
            alTocar();
          };
    if (_filtro) return _construirFiltro(context, paleta, toque);
    final color = seleccionado
        ? paleta.sobreAcentoContenedor
        : paleta.textoSecundario;
    final iconoVisible = seleccionado ? Icons.check_rounded : icono;
    final forma = BorderRadius.circular(RadioCampo.capsula);
    final etiquetaSemantica = contador > 0 && etiquetaContador != null
        ? '$etiqueta, $etiquetaContador'
        : etiqueta;
    final pildora = AnimatedContainer(
      duration: MovimientoCampo.duracion(context, MovimientoCampo.rapida),
      curve: MovimientoCampo.movimiento,
      constraints: const BoxConstraints(minHeight: altoVisible),
      padding: const EdgeInsets.symmetric(
        horizontal: EspaciadoCampo.m,
        vertical: EspaciadoCampo.xs,
      ),
      decoration: BoxDecoration(
        color: seleccionado ? paleta.acentoContenedor : paleta.superficie,
        borderRadius: forma,
        border: Border.all(
          color: seleccionado ? paleta.acento : paleta.bordeFuerte,
          width: seleccionado ? 1.5 : 1,
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (iconoVisible != null) ...[
            Icon(iconoVisible, size: _tamanoIcono, color: color),
            const SizedBox(width: EspaciadoCampo.xs + 2),
          ],
          Flexible(
            child: Text(
              etiqueta,
              style: TipografiaCampo.ayuda.copyWith(
                color: seleccionado ? color : paleta.texto,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          if (contador > 0) ...[
            const SizedBox(width: EspaciadoCampo.s - 2),
            // Sin límites, el contador queda en su círculo en vez de
            // estirarse al alto de la píldora.
            UnconstrainedBox(
              child: ContadorCampo(valor: contador, tono: TonoContador.aviso),
            ),
          ],
        ],
      ),
    );
    return Semantics(
      button: true,
      selected: seleccionado,
      enabled: toque != null,
      label: etiquetaSemantica,
      excludeSemantics: true,
      onTap: toque,
      // Toda el área táctil responde, no solo la píldora visible.
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: toque,
        child: ConstrainedBox(
          constraints: BoxConstraints(
            minHeight: ladoTactil(context),
            minWidth: ladoTactil(context),
          ),
          child: Center(
            widthFactor: 1,
            heightFactor: 1,
            child: Material(
              color: Colors.transparent,
              borderRadius: forma,
              child: InkWell(borderRadius: forma, onTap: toque, child: pildora),
            ),
          ),
        ),
      ),
    );
  }

  Widget _construirFiltro(
    BuildContext context,
    PaletaCampo paleta,
    VoidCallback? toque,
  ) {
    final tinta = seleccionado ? paleta.sobreAcentoContenedor : paleta.texto;
    return Semantics(
      button: true,
      selected: seleccionado,
      enabled: toque != null,
      label: etiqueta,
      excludeSemantics: true,
      onTap: toque,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: toque,
        child: ConstrainedBox(
          constraints: BoxConstraints(minHeight: ladoTactil(context)),
          child: Center(
            widthFactor: 1,
            child: DecoratedBox(
              decoration: ShapeDecoration(
                color: seleccionado
                    ? paleta.acentoContenedor
                    : paleta.superficie2,
                shape: StadiumBorder(
                  side: seleccionado
                      ? BorderSide(color: paleta.acento, width: 1.5)
                      : BorderSide(color: paleta.borde),
                ),
              ),
              child: ConstrainedBox(
                constraints: const BoxConstraints(minHeight: altoVisibleFiltro),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: EspaciadoCampo.m,
                    vertical: EspaciadoCampo.xs,
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (seleccionado) ...[
                        Icon(
                          Icons.check_rounded,
                          size: _tamanoIcono,
                          color: tinta,
                        ),
                        const SizedBox(width: EspaciadoCampo.xs),
                      ],
                      Text(
                        etiqueta,
                        style: TipografiaCampo.etiquetaCampo.copyWith(
                          color: tinta,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
