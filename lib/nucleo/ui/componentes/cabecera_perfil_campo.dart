import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../flavor.dart';
import '../colores_campo.dart';
import 'fondo_pasto_campo.dart';
import '../paleta_campo.dart';
import '../tema_campo.dart';
import '../tokens_campo.dart';
import 'barras_sistema_campo.dart';

/// Cabecera de perfil: banda verde con esquinas inferiores redondeadas, el
/// avatar, el nombre y las líneas de apoyo, todos centrados en el eje de la
/// pantalla. Arriba van, en una misma fila, la [insignia] (izquierda) y la
/// [accion] (derecha). Es lo único que lleva el verde a todo el ancho; el
/// resto del perfil va sobre el fondo neutro.
///
/// En claro, cliente y operador comparten la misma cabecera: green-900 con
/// la textura de pasto y la foto bajo un velo suave (decisión del dueño,
/// 2026-11-30). En el oscuro de las dos apps el velo es
/// [ColoresCampo.veloPastoOscuro], un verde casi negro que oscurece el pasto
/// sin aplanarlo (las briznas se ven como en el claro): la foto se funde del
/// todo antes de [paradaVeloOscuro] y desde ahí el velo queda en
/// [opacidadVeloOscuro], así el nombre, el detalle y las estrellas, que van
/// en la mitad de abajo, quedan en 7:1 o más con el blanco aun sobre el
/// verde más vivo del pasto, y el detalle va en blanco pleno.
class CabeceraPerfilCampo extends StatelessWidget {
  const CabeceraPerfilCampo({
    required this.avatar,
    required this.nombre,
    this.detalle,
    this.extra,
    this.accion,
    this.insignia,
    this.imagen,
    this.alineacionImagen = Alignment.center,
    super.key,
  });

  final Widget avatar;
  final String nombre;

  /// Rol, empresa o calificación; una sola línea de apoyo.
  final String? detalle;

  /// Línea opcional bajo el detalle (calificación).
  final Widget? extra;

  /// Acción de la esquina superior derecha, normalmente el menú ⋮ de
  /// configuración (`MenuConfiguracionCampo`).
  final Widget? accion;

  /// Insignia de la esquina superior izquierda (p. ej. «Aprobado»).
  final Widget? insignia;

  /// Foto de fondo (ruta del asset). Se pinta bajo un velo verde que es
  /// traslúcido arriba y se vuelve el verde sólido de la cabecera abajo, donde
  /// están el nombre y las estrellas, para que el texto conserve su contraste.
  final String? imagen;

  /// Qué parte de la foto queda visible al recortarla para llenar la banda.
  final AlignmentGeometry alineacionImagen;

  /// Opacidad del velo oscuro bajo el texto en el oscuro.
  static const double opacidadVeloOscuro = 0.50;

  /// Opacidad del velo oscuro abajo de todo.
  static const double opacidadVeloOscuroAbajo = 0.55;

  /// Fracción del alto donde la foto ya se fundió del todo y el velo oscuro
  /// llega a [opacidadVeloOscuro]: por debajo solo queda el pasto.
  static const double paradaVeloOscuro = 0.50;

  @override
  Widget build(BuildContext context) {
    final paleta = context.paleta;
    final forma = const BorderRadius.vertical(
      bottom: Radius.circular(RadioCampo.tarjeta),
    );
    final contenido = Padding(
      // El alto de la barra de estado se suma arriba: la foto pasa por debajo
      // de la hora y la batería en vez de dejar una franja.
      padding: EdgeInsets.fromLTRB(
        EspaciadoCampo.l,
        EspaciadoCampo.s + MediaQuery.paddingOf(context).top,
        EspaciadoCampo.l,
        EspaciadoCampo.xl,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Fila superior: la insignia a la izquierda, el menú a la derecha.
          // Alto fijo para que el centrado de abajo no dependa de ninguno.
          SizedBox(
            height: ObjetivoTactilCampo.minimo,
            child: Stack(
              children: [
                // Cada extremo se ancla a su lado con el mismo margen: la
                // insignia al borde izquierdo y el ícono del menú al derecho.
                if (insignia case final i?)
                  Align(alignment: AlignmentDirectional.centerStart, child: i),
                if (accion case final a?)
                  Align(
                    alignment: AlignmentDirectional.centerEnd,
                    // El botón mide 48 y su ícono 28: se corre la mitad de lo
                    // que sobra (10) para que el ícono quede al ras del margen.
                    child: Transform.translate(
                      offset: const Offset(10, 0),
                      child: a,
                    ),
                  ),
              ],
            ),
          ),
          ContenidoPerfilCampo(
            avatar: avatar,
            nombre: nombre,
            detalle: detalle,
            extra: extra,
          ),
        ],
      ),
    );
    // Íconos claros de la barra de estado sobre la banda verde.
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: BarrasSistemaCampo.sobreBanda(paleta.brillo),
      child: Container(
        width: double.infinity,
        decoration: BoxDecoration(color: paleta.cabecera, borderRadius: forma),
        child: ClipRRect(
          borderRadius: forma,
          child: Stack(
            children: [
              Positioned.fill(
                child: FondoPerfilCampo(
                  imagen: imagen,
                  alineacionImagen: alineacionImagen,
                ),
              ),
              contenido,
            ],
          ),
        ),
      ),
    );
  }
}

/// El fondo de la cabecera de perfil: pasto, la foto que se funde hacia abajo
/// y el velo que mantiene el contraste del texto. Lo comparten la cabecera
/// estática y la colapsable; se pinta llenando el espacio que le da quien lo
/// usa (un `Stack`).
class FondoPerfilCampo extends StatelessWidget {
  const FondoPerfilCampo({
    this.imagen,
    this.alineacionImagen = Alignment.center,
    this.conVelo = true,
    this.conFoto = true,
    this.conPasto = true,
    super.key,
  });

  final String? imagen;
  final AlignmentGeometry alineacionImagen;

  /// Pinta el velo del perfil (el de la cabecera expandida).
  final bool conVelo;

  /// Pinta la foto sobre el pasto.
  final bool conFoto;

  /// Pinta la base de pasto; la cabecera colapsable la pone aparte.
  final bool conPasto;

  @override
  Widget build(BuildContext context) {
    final paleta = context.paleta;
    final oscuro = paleta.brillo == Brightness.dark;
    return Stack(
      fit: StackFit.expand,
      children: [
        if (conPasto) const FondoPastoCampo(),
        if (imagen != null && conFoto)
          ShaderMask(
            blendMode: BlendMode.dstIn,
            shaderCallback: (r) => LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: const [Color(0xFFFFFFFF), Color(0x00FFFFFF)],
              stops: oscuro
                  ? const [0.2, CabeceraPerfilCampo.paradaVeloOscuro]
                  : const [0.2, 0.55],
            ).createShader(r),
            child: ExcludeSemantics(
              child: Image.asset(
                imagen!,
                fit: BoxFit.cover,
                alignment: alineacionImagen,
                cacheWidth: 1000,
              ),
            ),
          ),
        if (conVelo)
          DecoratedBox(
            decoration: BoxDecoration(
              gradient: oscuro
                  ? LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [
                        ColoresCampo.veloPastoOscuro.withValues(alpha: 0.15),
                        ColoresCampo.veloPastoOscuro.withValues(
                          alpha: CabeceraPerfilCampo.opacidadVeloOscuro,
                        ),
                        ColoresCampo.veloPastoOscuro.withValues(
                          alpha: CabeceraPerfilCampo.opacidadVeloOscuroAbajo,
                        ),
                      ],
                      stops: const [0, CabeceraPerfilCampo.paradaVeloOscuro, 1],
                    )
                  : LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [
                        paleta.cabecera.withValues(alpha: 0.10),
                        paleta.cabecera.withValues(alpha: 0.45),
                      ],
                    ),
            ),
          ),
      ],
    );
  }
}

/// Avatar, nombre, detalle y línea extra de la cabecera de perfil, centrados.
/// Lo comparten la cabecera estática y la colapsable.
class ContenidoPerfilCampo extends StatelessWidget {
  const ContenidoPerfilCampo({
    required this.avatar,
    required this.nombre,
    this.detalle,
    this.extra,
    super.key,
  });

  final Widget avatar;
  final String nombre;
  final String? detalle;
  final Widget? extra;

  @override
  Widget build(BuildContext context) {
    final paleta = context.paleta;
    final texto = Theme.of(context).textTheme;
    final oscuro = paleta.brillo == Brightness.dark;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Center(child: avatar),
        const SizedBox(height: EspaciadoCampo.m),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Flexible(
              child: Semantics(
                header: true,
                child: Text(
                  nombre,
                  textAlign: TextAlign.center,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: texto.headlineSmall?.copyWith(
                    color: paleta.sobreCabecera,
                  ),
                ),
              ),
            ),
          ],
        ),
        if (detalle != null) ...[
          const SizedBox(height: EspaciadoCampo.xs),
          Text(
            detalle!,
            textAlign: TextAlign.center,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: texto.bodyMedium?.copyWith(
              color: oscuro
                  ? paleta.sobreCabecera
                  : paleta.sobreCabecera.withValues(alpha: 0.85),
            ),
          ),
        ],
        if (extra != null) ...[
          const SizedBox(height: EspaciadoCampo.s),
          Center(child: extra!),
        ],
      ],
    );
  }
}

/// Píldora compacta de la cabecera: ícono y texto sobre un fondo claro
/// translúcido oscuro, que conserva el contraste sobre la foto (p. ej.
/// «Aprobado»). En el oscuro de campo del operador el fondo no intenso es la
/// cabecera sólida.
class InsigniaCabeceraCampo extends StatelessWidget {
  const InsigniaCabeceraCampo({
    required this.icono,
    required this.etiqueta,
    this.etiquetaSemantica,
    this.intensa = false,
    super.key,
  });

  /// Relleno sólido contrastado para «Aprobado»: verde petróleo con letras
  /// blancas en el claro, verde suave cielo con letras negras en el oscuro.
  final bool intensa;

  final IconData icono;
  final String etiqueta;

  /// Lo que anuncia el lector de pantalla; por defecto, [etiqueta].
  final String? etiquetaSemantica;

  @override
  Widget build(BuildContext context) {
    final paleta = context.paleta;
    final fondo = intensa
        ? (paleta.brillo == Brightness.dark
              ? ColoresCampo.insigniaAprobadoOscuro
              : ColoresCampo.insigniaAprobadoClaro)
        // En el oscuro de campo del operador, sólida: el blanco sobre la cabecera es AAA aunque
        // debajo haya cielo claro en la foto.
        : context.temaCampo.flavor == Flavor.operador &&
              paleta.brillo == Brightness.dark
        ? paleta.cabecera
        : paleta.cabecera.withValues(alpha: 0.7);
    final texto = intensa
        ? (paleta.brillo == Brightness.dark
              ? ColoresCampo.sobreInsigniaAprobadoOscuro
              : ColoresCampo.sobreInsigniaAprobadoClaro)
        : paleta.sobreCabecera;
    return Semantics(
      container: true,
      label: etiquetaSemantica ?? etiqueta,
      excludeSemantics: true,
      child: Container(
        padding: const EdgeInsets.symmetric(
          horizontal: EspaciadoCampo.m,
          vertical: EspaciadoCampo.xs + 2,
        ),
        decoration: BoxDecoration(
          color: fondo,
          borderRadius: BorderRadius.circular(RadioCampo.capsula),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Icon(icono, size: 18, color: texto),
            const SizedBox(width: EspaciadoCampo.xs),
            Flexible(
              child: Text(
                etiqueta,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                // Interlineado repartido por igual arriba y abajo: sin esto
                // la fuente deja el texto más bajo que el centro del ícono.
                textHeightBehavior: const TextHeightBehavior(
                  leadingDistribution: TextLeadingDistribution.even,
                  applyHeightToFirstAscent: false,
                  applyHeightToLastDescent: false,
                ),
                style: Theme.of(context).textTheme.labelLarge?.copyWith(
                  color: texto,
                  fontWeight: FontWeight.w700,
                  height: 1,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
