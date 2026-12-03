import 'package:flutter/material.dart';

import '../paleta_campo.dart';
import '../tipografia_campo.dart';
import '../tokens_campo.dart';
import 'icono_agrocom.dart';
import 'imagen_red_campo.dart';
import 'presionable_campo.dart';

/// Un dato con ícono bajo el título de [TarjetaFotoEstadoCampo] («📍 Cuatro
/// Cañadas», «🌱 Soya»): un ícono de Material ([icono]) o uno del dominio
/// ([iconoAgrocom]), a 16, y el texto en 13/500 secundario.
class DetalleIconoCampo {
  const DetalleIconoCampo({required this.texto, this.icono, this.iconoAgrocom})
    // Lleva un ícono de Material o uno del dominio.
    : assert(icono != null || iconoAgrocom != null);

  final String texto;
  final IconData? icono;
  final IconoAgrocomId? iconoAgrocom;
}

/// Molécula «tarjeta con foto y estado»: la fila con foto del catálogo
/// (`TarjetaFotoFilaCampo`) con lugar para una pastilla de [estado] bajo el
/// título y un [pie] separado por un divisor (cifras, un vencimiento). Sirve
/// a una lista de trabajo en curso: las negociaciones del operador en «Mis
/// ofertas».
///
/// Superficie de radio 18 con la foto de 72 (radio 14) a la izquierda, el
/// [titulo] 17/800, el [dato] en mono 13 secundario y los [detalles] con
/// ícono (lugar, cultivo, superficie, operador) en un `Wrap`, que con el texto
/// ampliado baja de línea. Con [resaltada] lleva
/// un borde de 2 en ámbar (le toca responder a quien la mira); el [estado]
/// debe decirlo también con texto e ícono: el color nunca va solo.
///
/// Con [onTap] lleva el chevron, se encoge al presionarla
/// (`PresionableCampo`, sin escala con «reducir movimiento») y se anuncia
/// como botón con [etiquetaSemantica] (o, sin ella, «título, dato»). No
/// calcula nada: lo que muestra llega armado.
class TarjetaFotoEstadoCampo extends StatelessWidget {
  const TarjetaFotoEstadoCampo({
    required this.foto,
    required this.titulo,
    this.dato,
    this.detalles = const [],
    this.estado,
    this.pie,
    this.resaltada = false,
    this.onTap,
    this.etiquetaSemantica,
    super.key,
  });

  /// `assets/…` o URL (decorativa).
  final String foto;
  final String titulo;

  /// Línea mono bajo el título («80 ha · Santa Cruz»).
  final String? dato;

  /// Datos con ícono bajo el título.
  final List<DetalleIconoCampo> detalles;

  /// Normalmente un `ChipEstadoMarketplace`.
  final Widget? estado;

  /// Contenido bajo un divisor (cifras, vencimiento).
  final Widget? pie;

  /// Borde de 2 en ámbar: pide la atención de quien la mira.
  final bool resaltada;
  final VoidCallback? onTap;

  /// Lo que anuncia el lector de pantalla en lugar del contenido.
  final String? etiquetaSemantica;

  /// Lado de la foto.
  static const double ladoFoto = 72;

  /// Grosor del borde resaltado.
  static const double bordeResaltado = 2;

  @override
  Widget build(BuildContext context) {
    final paleta = context.paleta;
    final forma = BorderRadius.circular(RadioCampo.cuadro);
    final contenido = Padding(
      padding: const EdgeInsets.all(EspaciadoCampo.m),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(RadioCampo.media),
                child: SizedBox.square(
                  dimension: ladoFoto,
                  child: ExcludeSemantics(
                    child: ImagenRedCampo(
                      referencia: foto,
                      ancho: ladoFoto,
                      alto: ladoFoto,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: EspaciadoCampo.m),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      titulo,
                      style: TipografiaCampo.tituloSeccion.copyWith(
                        color: paleta.texto,
                      ),
                    ),
                    if (dato != null) ...[
                      const SizedBox(height: EspaciadoCampo.xs),
                      Text(
                        dato!,
                        style: TipografiaCampo.cifraSecundaria.copyWith(
                          color: paleta.textoSecundario,
                        ),
                      ),
                    ],
                    if (detalles.isNotEmpty) ...[
                      const SizedBox(height: EspaciadoCampo.xs),
                      Wrap(
                        spacing: EspaciadoCampo.m,
                        runSpacing: EspaciadoCampo.xs,
                        children: [
                          for (final d in detalles) _Detalle(detalle: d),
                        ],
                      ),
                    ],
                    if (estado != null) ...[
                      const SizedBox(height: EspaciadoCampo.s),
                      estado!,
                    ],
                  ],
                ),
              ),
              if (onTap != null)
                Padding(
                  padding: const EdgeInsets.only(left: EspaciadoCampo.xs),
                  child: Icon(
                    Icons.chevron_right_rounded,
                    color: paleta.textoSecundario,
                  ),
                ),
            ],
          ),
          if (pie != null) ...[
            const SizedBox(height: EspaciadoCampo.m),
            Divider(height: 1, thickness: 1, color: paleta.borde),
            const SizedBox(height: EspaciadoCampo.m),
            pie!,
          ],
        ],
      ),
    );
    return Semantics(
      container: true,
      button: onTap != null,
      onTap: onTap,
      label:
          etiquetaSemantica ??
          [titulo, ?dato, for (final d in detalles) d.texto].join(', '),
      excludeSemantics: true,
      child: PresionableCampo(
        onTap: onTap,
        forma: forma,
        borde: resaltada
            ? BorderSide(color: paleta.ambar, width: bordeResaltado)
            : BorderSide(color: paleta.bordeTarjeta),
        child: contenido,
      ),
    );
  }
}

class _Detalle extends StatelessWidget {
  const _Detalle({required this.detalle});

  final DetalleIconoCampo detalle;

  /// Lado del ícono: el de las pastillas de estado.
  static const double lado = 16;

  @override
  Widget build(BuildContext context) {
    final color = context.paleta.textoSecundario;
    final estilo = TipografiaCampo.ayuda.copyWith(color: color);
    return Text.rich(
      TextSpan(
        children: [
          WidgetSpan(
            alignment: PlaceholderAlignment.middle,
            child: Padding(
              padding: const EdgeInsets.only(right: EspaciadoCampo.xs),
              child: detalle.icono != null
                  ? Icon(detalle.icono, size: lado, color: color)
                  : IconoAgrocom(
                      detalle.iconoAgrocom!,
                      tamano: lado,
                      color: color,
                      excluirSemantica: true,
                    ),
            ),
          ),
          TextSpan(text: detalle.texto, style: estilo),
        ],
      ),
    );
  }
}
