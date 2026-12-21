import 'package:flutter/material.dart';

import '../../flavor.dart';
import '../paleta_campo.dart';
import '../tema_campo.dart';
import '../tokens_campo.dart';
import 'pagina_perfil_campo.dart';
import 'presionable_campo.dart';

/// Fila de un grupo de opciones ([GrupoFilasCampo]): casilla con el ícono de
/// línea sobre el contenedor del acento (green-100 en el cliente), título,
/// detalle y chevron. Va dentro de un grupo con divisores finos, nunca como
/// tarjeta propia. Se encoge al presionarla ([PresionableCampo]).
///
/// Sin [alToque] es informativa: sin chevron y sin anunciarse como botón.
/// [destructiva] pinta ícono y título en el color de error (eliminar la
/// cuenta). [accionRequerida] marca lo que la persona todavía tiene que hacer
/// (un requisito de «Qué falta»): la casilla del ícono pasa al acento ámbar,
/// `ambarContenedor` con el ícono en `sobreAmbarContenedor` (ADR 0060), y el
/// título y el detalle dicen qué falta. El alto mínimo sigue al flavor: 48 en
/// el cliente, 56 en el operador.
class FilaAjusteCampo extends StatelessWidget {
  const FilaAjusteCampo({
    required this.icono,
    required this.titulo,
    this.alToque,
    this.detalle,
    this.trailing,
    this.destructiva = false,
    this.accionRequerida = false,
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

  /// Lo que la persona todavía tiene que hacer: casilla en ámbar.
  final bool accionRequerida;

  /// Llave de la parte tocable (para pruebas).
  final Key? clave;

  /// Lado de la casilla del ícono.
  static const double ladoIcono = 36;

  @override
  Widget build(BuildContext context) {
    final paleta = context.paleta;
    final cliente = context.temaCampo.flavor == Flavor.cliente;
    final colorTitulo = destructiva ? paleta.error : paleta.texto;
    return Semantics(
      button: alToque != null,
      onTap: alToque,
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
                        : accionRequerida
                        ? paleta.ambarContenedor
                        : paleta.acentoContenedor,
                    borderRadius: BorderRadius.circular(RadioCampo.chip),
                  ),
                  child: Icon(
                    icono,
                    size: 20,
                    color: destructiva
                        ? paleta.sobreErrorContenedor
                        : accionRequerida
                        ? paleta.sobreAmbarContenedor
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
                        style: EscalaPaginaCampo.tituloFila(
                          context,
                        ).copyWith(color: colorTitulo),
                      ),
                      if (detalle != null)
                        Text(
                          detalle!,
                          style: EscalaPaginaCampo.secundario(context),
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
/// en el cliente; con el borde tenue de la tarjeta compacta en el operador.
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
                style: EscalaPaginaCampo.rotuloGrupo(context),
              ),
            ),
          ),
        Material(
          color: paleta.superficie,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(RadioCampo.cuadro),
            side: context.bordePerfil,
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
