import 'package:flutter/material.dart';

import '../../../nucleo/marketplace/ui/chip_estado_marketplace.dart';
import '../../../nucleo/ui/componentes/cabecera_verde_campo.dart';
import '../../../nucleo/ui/componentes/pagina_perfil_campo.dart';
import '../../../nucleo/ui/tokens_campo.dart';

/// Una pastilla de la banda: un dato corto bajo el título (el lote, el
/// estado del servicio) o lo que pide atención (en ámbar).
class PastillaCabecera {
  const PastillaCabecera(
    this.etiqueta, {
    required this.icono,
    this.atencion = false,
    this.clave,
  });

  final String etiqueta;
  final IconData icono;

  /// Pide respuesta o es urgente: va en ámbar (el 10 % de la regla
  /// 60/30/10); si no, blanca con el texto de marca.
  final bool atencion;

  final Key? clave;
}

/// La cabecera de las páginas del cliente que se abren sobre la navegación
/// (detalle, seguimiento, chat, precio final, ofertas, reportar): la banda
/// verde con el pasto de Datos personales (`CabeceraVerdeCampo` con
/// `conPasto`), la flecha de volver si hay a dónde y solo el título blanco.
/// Lo que antes iba como subtítulo gris en la banda (sin contraste sobre el
/// pasto) va debajo del título en [pastillas]: blancas con el texto de marca
/// o ámbar cuando piden atención.
///
/// Con el texto muy ampliado baja la escala del título solo lo necesario
/// para que su palabra más larga no se parta (la misma regla de
/// `PaginaPerfilCampo`). No guarda estado.
class CabeceraPaginaCliente extends StatelessWidget {
  const CabeceraPaginaCliente({
    required this.titulo,
    this.pastillas = const [],
    this.alVolver,
    this.etiquetaVolver,
    this.acciones = const [],
    super.key,
  });

  final String titulo;
  final List<PastillaCabecera> pastillas;

  /// Por defecto vuelve a la página anterior (si la hay).
  final VoidCallback? alVolver;

  final String? etiquetaVolver;

  /// Botones a la derecha del título (ya con su color sobre la banda).
  final List<Widget> acciones;

  @override
  Widget build(BuildContext context) {
    final navegador = Navigator.of(context);
    final volver =
        alVolver ?? (navegador.canPop() ? () => navegador.maybePop() : null);
    return LayoutBuilder(
      builder: (context, restricciones) => MediaQuery(
        data: MediaQuery.of(context).copyWith(
          textScaler: PaginaPerfilCampo.escalaTitulo(
            context,
            titulo,
            restricciones.maxWidth,
            conVolver: volver != null,
          ),
        ),
        child: CabeceraVerdeCampo(
          titulo: titulo,
          alVolver: volver,
          etiquetaVolver: etiquetaVolver,
          acciones: acciones,
          conPasto: true,
          pie: pastillas.isEmpty
              ? null
              : Padding(
                  // Las pastillas alinean con el título, no con la flecha.
                  padding: EdgeInsetsDirectional.only(
                    start: volver == null
                        ? 0
                        : ObjetivoTactilCampo.minimo + EspaciadoCampo.xs,
                  ),
                  child: Align(
                    alignment: AlignmentDirectional.centerStart,
                    child: Wrap(
                      spacing: EspaciadoCampo.s,
                      runSpacing: EspaciadoCampo.s,
                      children: [
                        for (final p in pastillas)
                          ChipEstadoMarketplace(
                            key: p.clave,
                            etiqueta: p.etiqueta,
                            etiquetaSemantica: p.etiqueta,
                            icono: p.icono,
                            tono: p.atencion
                                ? TonoEstado.atencion
                                : TonoEstado.sobreFoto,
                          ),
                      ],
                    ),
                  ),
                ),
        ),
      ),
    );
  }
}
