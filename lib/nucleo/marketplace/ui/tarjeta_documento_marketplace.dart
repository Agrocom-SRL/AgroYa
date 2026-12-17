import 'package:flutter/material.dart';

import '../../ui/componentes/componentes_campo.dart';
import '../../ui/paleta_campo.dart';
import '../../ui/tokens_campo.dart';
import 'chip_estado_marketplace.dart';

/// Lado táctil de las acciones de las páginas de documentos del operador: 56
/// (guantes) y 72 en el oscuro de campo, el que se usa a pleno sol.
double ladoTactilDocumentos(BuildContext context) => context.paleta.esCampo
    ? ObjetivoTactilCampo.campo
    : ObjetivoTactilCampo.guantes;

/// Molécula «tarjeta de documento» de las páginas del perfil del operador
/// (Mis documentos, Documentos): una [TarjetaPaginaCampo] con la casilla
/// green-100 del tipo de documento ([icono], nunca una foto del documento),
/// el [nombre] con la pastilla del estado arriba a la derecha
/// ([ChipEstadoMarketplace]: ícono y texto, no solo color), la descripción y
/// debajo la vigencia ([vigencia]) y el [motivo] de un rechazo o de un envío
/// fallido, en el tono de error con su ícono. [accion] (el
/// [BotonPrimarioCampo] ámbar que toma la foto) va a lo ancho al pie. Con [enCurso] la casilla muestra el avance del envío.
///
/// Sin estado de negocio: todo llega armado. Se anuncia «nombre, estado»
/// como un bloque; la vigencia y el motivo se leen después.
class TarjetaDocumentoMarketplace extends StatelessWidget {
  const TarjetaDocumentoMarketplace({
    required this.icono,
    required this.nombre,
    required this.etiquetaEstado,
    required this.iconoEstado,
    required this.tonoEstado,
    required this.etiquetaSemantica,
    this.descripcion,
    this.vigencia,
    this.motivo,
    this.vistaPrevia,
    this.nota,
    this.enCurso = false,
    this.accion,
    super.key,
  });

  /// Ícono del tipo de documento (selfie, cédula…).
  final IconData icono;
  final String nombre;
  final String etiquetaEstado;
  final IconData iconoEstado;
  final TonoEstado tonoEstado;

  /// Lo que anuncia el lector de pantalla para el nombre y el estado.
  final String etiquetaSemantica;

  /// Qué subir, bajo el nombre («Foto de frente y de dorso…»).
  final String? descripcion;

  /// «Vence el 30 ago 2027», ya armado.
  final String? vigencia;

  /// Motivo del rechazo o del fallo de envío, ya armado.
  final String? motivo;

  /// El documento se está enviando.
  final bool enCurso;

  /// La miniatura de lo enviado, bajo el encabezado.
  final Widget? vistaPrevia;

  /// Una aclaración del estado (la aprobada sigue valiendo mientras se
  /// verifica el reemplazo).
  final String? nota;

  /// La acción del documento (tomar la foto, reintentar).
  final Widget? accion;

  @override
  Widget build(BuildContext context) {
    final paleta = context.paleta;
    final descripcion = this.descripcion;
    final vigencia = this.vigencia;
    final motivo = this.motivo;
    final ampliado = MediaQuery.textScalerOf(context).scale(10) > 13;
    final titulo = Text(nombre, style: EscalaPaginaCampo.tituloFila(context));
    final estado = ChipEstadoMarketplace(
      etiqueta: etiquetaEstado,
      tono: tonoEstado,
      icono: iconoEstado,
    );
    return TarjetaPaginaCampo(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Semantics(
            container: true,
            label: etiquetaSemantica,
            excludeSemantics: true,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                AnimatedSwitcher(
                  duration: MovimientoCampo.duracion(
                    context,
                    MovimientoCampo.rapida,
                  ),
                  switchInCurve: MovimientoCampo.entrada,
                  child: enCurso
                      ? Container(
                          key: const ValueKey('en-curso'),
                          width: FilaAjusteCampo.ladoIcono,
                          height: FilaAjusteCampo.ladoIcono,
                          decoration: BoxDecoration(
                            color: paleta.acentoContenedor,
                            borderRadius: BorderRadius.circular(
                              RadioCampo.chip,
                            ),
                          ),
                          alignment: Alignment.center,
                          child: SizedBox.square(
                            dimension: 20,
                            child: CircularProgressIndicator(
                              strokeWidth: 2.5,
                              color: paleta.sobreAcentoContenedor,
                            ),
                          ),
                        )
                      : IconoBurbujaCampo(
                          icono,
                          key: const ValueKey('tipo'),
                          tamano: FilaAjusteCampo.ladoIcono,
                        ),
                ),
                const SizedBox(width: EspaciadoCampo.m),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // El estado va arriba a la derecha, alineado con el
                      // título; un nombre largo se ajusta en varias líneas
                      // sin empujar la pastilla. Con el texto muy ampliado
                      // no cabe al lado y baja bajo el título.
                      if (ampliado) ...[
                        titulo,
                        const SizedBox(height: EspaciadoCampo.xs),
                        estado,
                      ] else
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(child: titulo),
                            const SizedBox(width: EspaciadoCampo.s),
                            estado,
                          ],
                        ),
                      if (descripcion != null) ...[
                        const SizedBox(height: EspaciadoCampo.xs),
                        Text(
                          descripcion,
                          style: EscalaPaginaCampo.secundario(
                            context,
                          ).copyWith(color: paleta.textoSecundario),
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            ),
          ),
          if (vistaPrevia != null) ...[
            const SizedBox(height: EspaciadoCampo.m),
            vistaPrevia!,
          ],
          if (vigencia != null) ...[
            const SizedBox(height: EspaciadoCampo.m),
            _Linea(
              icono: Icons.event_outlined,
              texto: vigencia,
              color: paleta.textoSecundario,
            ),
          ],
          if (motivo != null) ...[
            const SizedBox(height: EspaciadoCampo.s),
            _Linea(
              icono: Icons.info_outline_rounded,
              texto: motivo,
              color: paleta.error,
            ),
          ],
          if (nota != null) ...[
            const SizedBox(height: EspaciadoCampo.s),
            _Linea(
              icono: Icons.verified_outlined,
              texto: nota!,
              color: paleta.textoSecundario,
            ),
          ],
          if (accion != null) ...[
            const SizedBox(height: EspaciadoCampo.m),
            ConstrainedBox(
              constraints: BoxConstraints(
                minHeight: ladoTactilDocumentos(context),
              ),
              child: accion,
            ),
          ],
        ],
      ),
    );
  }
}

/// Una línea de detalle con su ícono (vigencia o motivo), alineada con el
/// texto de la tarjeta.
class _Linea extends StatelessWidget {
  const _Linea({required this.icono, required this.texto, required this.color});

  final IconData icono;
  final String texto;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: FilaAjusteCampo.ladoIcono,
          child: ExcludeSemantics(child: Icon(icono, size: 20, color: color)),
        ),
        const SizedBox(width: EspaciadoCampo.m),
        Expanded(
          child: Text(
            texto,
            style: EscalaPaginaCampo.secundario(context).copyWith(color: color),
          ),
        ),
      ],
    );
  }
}
