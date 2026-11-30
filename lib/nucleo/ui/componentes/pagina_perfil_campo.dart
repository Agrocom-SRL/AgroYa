import 'package:flutter/material.dart';

import '../../flavor.dart';
import '../paleta_campo.dart';
import '../tema_campo.dart';
import '../tipografia_campo.dart';
import '../tokens_campo.dart';
import 'boton_primario_campo.dart';
import 'cabecera_verde_campo.dart';

/// Escala tipográfica de las páginas del Perfil, la Cuenta y la
/// Configuración: cada rol de texto sale de un solo token de
/// [TipografiaCampo], con el color de la paleta. Todas esas páginas (y las
/// filas del catálogo que usan, [FilaAjusteCampo] y [GrupoFilasCampo]) leen
/// de aquí, así un título de sección o el texto de una fila miden lo mismo
/// en todas.
///
/// | Rol | Token | Medida |
/// |---|---|---|
/// | Título de la cabecera | `tituloPagina` (en [CabeceraVerdeCampo]) | 20/800 |
/// | Título de un estado final («Contraseña cambiada») | [tituloEstado] | 20/800 |
/// | Título de sección del cuerpo | [tituloSeccion] | 17/800 |
/// | Rótulo de grupo sobre una tarjeta | [rotuloGrupo] | 12/700, secundario |
/// | Título de fila o de tarjeta | [tituloFila] | 14/700 |
/// | Texto secundario (detalle de fila, ayuda) | [secundario] | 14/500, secundario |
/// | Cuerpo (intro, explicación, comentario) | [cuerpo] | 15/500, secundario |
abstract final class EscalaPaginaCampo {
  /// Título de un estado final o de confirmación, centrado.
  static TextStyle tituloEstado(BuildContext context) =>
      TipografiaCampo.tituloPagina.copyWith(color: context.paleta.texto);

  /// Título de sección dentro del cuerpo («¿Dónde quieres recibir el
  /// código?», «Antes de eliminar tu cuenta»).
  static TextStyle tituloSeccion(BuildContext context) =>
      TipografiaCampo.tituloSeccion.copyWith(color: context.paleta.texto);

  /// Rótulo discreto sobre un grupo de filas («Mi cuenta»).
  static TextStyle rotuloGrupo(BuildContext context) =>
      TipografiaCampo.etiqueta.copyWith(color: context.paleta.textoSecundario);

  /// Título de una fila o de una tarjeta.
  static TextStyle tituloFila(BuildContext context) =>
      TipografiaCampo.tituloTarjeta.copyWith(color: context.paleta.texto);

  /// Detalle de una fila, ayuda o texto de apoyo.
  static TextStyle secundario(BuildContext context) => TipografiaCampo
      .cuerpoSecundario
      .copyWith(color: context.paleta.textoSecundario);

  /// Párrafo de lectura: la introducción de la página, una explicación o el
  /// comentario de una reseña. Va en el tono suave de la paleta (gris del
  /// handoff en el cliente, AA sobre blanco y sobre el fondo).
  static TextStyle cuerpo(BuildContext context) =>
      TipografiaCampo.cuerpo.copyWith(color: context.paleta.textoSecundario);
}

/// Organismo «página del perfil»: la plantilla de toda página que se abre
/// desde el Perfil o desde su menú ⋮ (datos personales, contraseña,
/// contactos, calificaciones, privacidad, apariencia, notificaciones).
///
/// - En el `cliente`: cabecera verde ([CabeceraVerdeCampo]) con flecha de
///   volver y [titulo], cuerpo sobre el fondo de la paleta con tarjetas
///   blancas sin borde ([TarjetaPaginaCampo], [GrupoFilasCampo]).
/// - En el `piloto`: la barra de su tema (modo campo, ADR 0008), con el
///   mismo cuerpo y pie.
///
/// [pie] es la acción principal, anclada abajo en la zona del pulgar
/// (un [BotonPrimarioCampo] con [tonoPrincipal]); sin acción principal,
/// no hay pie. El cuerpo se centra con un ancho máximo de lectura en
/// tableta. Sin [conVolver] no hay flecha (una pantalla que es puerta de
/// la app, como la cuenta en eliminación).
class PaginaPerfilCampo extends StatelessWidget {
  const PaginaPerfilCampo({
    required this.titulo,
    required this.cuerpo,
    this.pie,
    this.conVolver = true,
    this.etiquetaVolver,
    super.key,
  });

  final String titulo;

  /// Contenido de la página; normalmente un `ListView` con [relleno].
  final Widget cuerpo;

  /// Acción principal anclada al pie.
  final Widget? pie;

  /// Muestra la flecha de volver (si hay a dónde volver).
  final bool conVolver;

  /// Lo que anuncia el lector de pantalla en «volver».
  final String? etiquetaVolver;

  /// Margen del cuerpo: el mismo de Calificaciones y del Perfil.
  static const EdgeInsets relleno = EdgeInsets.all(EspaciadoCampo.l);

  /// Separación entre bloques del cuerpo (grupos, tarjetas).
  static const double separacion = EspaciadoCampo.l;

  /// Ancho máximo del cuerpo en tableta.
  static const double anchoMaximo = 560;

  /// Tono del botón principal de estas páginas: verde de marca en el
  /// `cliente` (el ámbar queda para el CTA del marketplace, regla 60/30/10);
  /// el `piloto` conserva su ámbar de modo campo.
  static TonoBotonCampo tonoPrincipal(BuildContext context) =>
      context.temaCampo.flavor == Flavor.cliente
      ? TonoBotonCampo.marca
      : TonoBotonCampo.accion;

  @override
  Widget build(BuildContext context) {
    final paleta = context.paleta;
    final cliente = context.temaCampo.flavor == Flavor.cliente;
    final puedeVolver = conVolver && Navigator.of(context).canPop();
    final contenido = CuerpoConPieCampo(cuerpo: cuerpo, pie: pie);
    if (!cliente) {
      return Scaffold(
        appBar: AppBar(
          title: Text(titulo),
          automaticallyImplyLeading: conVolver,
        ),
        body: contenido,
      );
    }
    return Scaffold(
      backgroundColor: paleta.fondo,
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          CabeceraVerdeCampo(
            titulo: titulo,
            alVolver: puedeVolver
                ? () => Navigator.of(context).maybePop()
                : null,
            etiquetaVolver: etiquetaVolver,
          ),
          Expanded(child: contenido),
        ],
      ),
    );
  }
}

/// El cuerpo de una [PaginaPerfilCampo] con su acción al pie: el [cuerpo]
/// ocupa el alto disponible y el [pie] queda anclado abajo, sobre el área
/// segura, con el margen de la página. Ambos se centran con
/// [PaginaPerfilCampo.anchoMaximo]. Lo usa la plantilla y una página que
/// cambia de paso (y de acción) dentro de su cuerpo.
class CuerpoConPieCampo extends StatelessWidget {
  const CuerpoConPieCampo({required this.cuerpo, this.pie, super.key});

  final Widget cuerpo;
  final Widget? pie;

  @override
  Widget build(BuildContext context) {
    Widget acotado(Widget hijo) => Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(
          maxWidth: PaginaPerfilCampo.anchoMaximo,
        ),
        child: hijo,
      ),
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Expanded(
          child: SafeArea(
            top: false,
            bottom: pie == null,
            child: acotado(cuerpo),
          ),
        ),
        if (pie != null)
          SafeArea(
            top: false,
            child: Padding(
              padding: PaginaPerfilCampo.relleno,
              child: acotado(SizedBox(width: double.infinity, child: pie)),
            ),
          ),
      ],
    );
  }
}

/// Tarjeta del cuerpo de una página del perfil: superficie blanca de radio
/// 18, sin borde en el `cliente` y con el borde tenue en el `piloto` (el
/// mismo criterio que [GrupoFilasCampo]). Con [onTap] se encoge al tocarla.
class TarjetaPaginaCampo extends StatelessWidget {
  const TarjetaPaginaCampo({
    required this.child,
    this.padding = const EdgeInsets.all(EspaciadoCampo.l),
    super.key,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: context.paleta.superficie,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(RadioCampo.tarjetaCompacta),
        side: context.bordeTarjetaCompacta,
      ),
      clipBehavior: Clip.antiAlias,
      child: Padding(padding: padding, child: child),
    );
  }
}

/// Encabezado de una sección del cuerpo: [titulo] ([EscalaPaginaCampo
/// .tituloSeccion]) y, debajo, un [detalle] opcional en el tono de cuerpo.
class TituloSeccionPaginaCampo extends StatelessWidget {
  const TituloSeccionPaginaCampo({
    required this.titulo,
    this.detalle,
    super.key,
  });

  final String titulo;
  final String? detalle;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Semantics(
          header: true,
          child: Text(titulo, style: EscalaPaginaCampo.tituloSeccion(context)),
        ),
        if (detalle != null) ...[
          const SizedBox(height: EspaciadoCampo.xs),
          Text(detalle!, style: EscalaPaginaCampo.cuerpo(context)),
        ],
      ],
    );
  }
}

/// Estado final de una página del perfil (contraseña cambiada, solicitud
/// enviada, cuenta conservada): círculo green-100 con el [icono] en el
/// acento, [titulo] ([EscalaPaginaCampo.tituloEstado]) y [detalle], todo
/// centrado. El título es región viva para el lector de pantalla.
class EstadoFinalPaginaCampo extends StatelessWidget {
  const EstadoFinalPaginaCampo({
    required this.icono,
    required this.titulo,
    this.detalle,
    this.claveDetalle,
    super.key,
  });

  final IconData icono;
  final String titulo;
  final String? detalle;

  /// Llave del texto de detalle (para pruebas).
  final Key? claveDetalle;

  /// Lado del círculo del ícono.
  static const double lado = 96;

  @override
  Widget build(BuildContext context) {
    final paleta = context.paleta;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Center(
          child: ExcludeSemantics(
            child: Container(
              width: lado,
              height: lado,
              decoration: BoxDecoration(
                color: paleta.acentoContenedor,
                shape: BoxShape.circle,
              ),
              child: Icon(
                icono,
                size: lado / 2,
                color: paleta.sobreAcentoContenedor,
              ),
            ),
          ),
        ),
        const SizedBox(height: EspaciadoCampo.xl),
        Semantics(
          header: true,
          liveRegion: true,
          child: Text(
            titulo,
            textAlign: TextAlign.center,
            style: EscalaPaginaCampo.tituloEstado(context),
          ),
        ),
        if (detalle != null) ...[
          const SizedBox(height: EspaciadoCampo.s),
          Text(
            detalle!,
            key: claveDetalle,
            textAlign: TextAlign.center,
            style: EscalaPaginaCampo.cuerpo(context),
          ),
        ],
      ],
    );
  }
}
