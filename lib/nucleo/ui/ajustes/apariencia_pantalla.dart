import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../l10n/app_localizations.dart';
import '../componentes/pagina_perfil_campo.dart';
import '../componentes/presionable_campo.dart';
import '../paleta_campo.dart';
import '../tema_campo.dart';
import '../tema_visual/tema_visual_cubit.dart';
import '../tokens_campo.dart';

/// Ajustes → Apariencia: dos vistas previas (Claro y Oscuro) con un radio
/// debajo de cada una. Al elegir, la app cambia en el acto y la elección se
/// guarda. Sin elección previa, se marca Claro (el predeterminado de las dos
/// apps). Usa la plantilla de las páginas del perfil ([PaginaPerfilCampo]):
/// la opción elegida va en green-100 con borde del acento y un check.
///
/// Cada vista previa enseña el 60/30/10 de la paleta: neutros en el fondo y
/// las tarjetas, verde en la cabecera, la casilla y el enlace, y ámbar en el
/// contador de avisos y en la acción principal. Debajo, una barra en esa
/// proporción con su leyenda lo dice en palabras.
class AparienciaPantalla extends StatelessWidget {
  const AparienciaPantalla({super.key});

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final elegido = context.select<TemaVisualCubit, ModoVisualCampo?>(
      (c) => c.state,
    );
    final actual = elegido ?? ModoVisualCampo.claro;
    return PaginaPerfilCampo(
      titulo: t.aparienciaTitulo,
      etiquetaVolver: t.componentesVolver,
      cuerpo: ListView(
        padding: PaginaPerfilCampo.relleno,
        children: [
          TarjetaPaginaCampo(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Semantics(
                  header: true,
                  child: Text(
                    t.aparienciaTema,
                    style: EscalaPaginaCampo.tituloSeccion(context),
                  ),
                ),
                const SizedBox(height: EspaciadoCampo.l),
                Row(
                  children: [
                    Expanded(
                      child: _OpcionTema(
                        modo: ModoVisualCampo.claro,
                        etiqueta: t.aparienciaTemaClaro,
                        activa: actual == ModoVisualCampo.claro,
                      ),
                    ),
                    const SizedBox(width: EspaciadoCampo.m),
                    Expanded(
                      child: _OpcionTema(
                        modo: ModoVisualCampo.oscuro,
                        etiqueta: t.aparienciaTemaOscuro,
                        activa: actual == ModoVisualCampo.oscuro,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: EspaciadoCampo.xl),
                const _Proporcion(),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _OpcionTema extends StatelessWidget {
  const _OpcionTema({
    required this.modo,
    required this.etiqueta,
    required this.activa,
  });

  final ModoVisualCampo modo;
  final String etiqueta;
  final bool activa;

  @override
  Widget build(BuildContext context) {
    final paleta = context.paleta;
    return Semantics(
      button: true,
      inMutuallyExclusiveGroup: true,
      selected: activa,
      label: etiqueta,
      excludeSemantics: true,
      child: PresionableCampo(
        key: Key('apariencia-${modo.name}'),
        onTap: () => context.read<TemaVisualCubit>().elegir(modo),
        color: activa ? paleta.acentoContenedor : paleta.superficie,
        forma: BorderRadius.circular(RadioCampo.cuadro),
        borde: BorderSide(
          color: activa ? paleta.acento : paleta.bordeTarjeta,
          width: activa ? 1.5 : 1,
        ),
        child: Padding(
          padding: const EdgeInsets.all(EspaciadoCampo.s),
          child: Column(
            children: [
              _VistaPrevia(modo: modo),
              const SizedBox(height: EspaciadoCampo.m),
              Text(
                etiqueta,
                style: EscalaPaginaCampo.tituloFila(
                  context,
                ).copyWith(color: activa ? paleta.sobreAcentoContenedor : null),
              ),
              const SizedBox(height: EspaciadoCampo.s),
              AnimatedSwitcher(
                duration: MovimientoCampo.duracion(
                  context,
                  MovimientoCampo.rapida,
                ),
                child: Icon(
                  activa
                      ? Icons.check_circle_rounded
                      : Icons.radio_button_unchecked_rounded,
                  key: ValueKey(activa),
                  color: activa ? paleta.acento : paleta.bordeFuerte,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Mini teléfono dibujado con los colores del tema que representa, en la
/// proporción 60/30/10: fondo y tarjeta neutros, cabecera, casilla y enlace
/// en verde, y el contador de avisos y la acción principal del mercado
/// (`BotonPrimarioCampo` tono `accion`) en ámbar.
class _VistaPrevia extends StatelessWidget {
  const _VistaPrevia({required this.modo});

  final ModoVisualCampo modo;

  @override
  Widget build(BuildContext context) {
    final p = PaletaCampo.deModo(modo, flavor: context.temaCampo.flavor);
    return Container(
      key: Key('apariencia-vista-previa-${modo.name}'),
      height: 160,
      padding: const EdgeInsets.all(EspaciadoCampo.s),
      decoration: BoxDecoration(
        color: p.fondo,
        borderRadius: BorderRadius.circular(RadioCampo.cuadro),
        border: Border.all(color: p.borde),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Cabecera verde con el contador de avisos en ámbar.
          Container(
            height: 28,
            padding: const EdgeInsets.symmetric(horizontal: EspaciadoCampo.s),
            alignment: Alignment.centerRight,
            decoration: BoxDecoration(
              color: p.cabecera,
              borderRadius: BorderRadius.circular(RadioCampo.xs),
            ),
            child: Container(
              key: Key('apariencia-contador-${modo.name}'),
              width: EspaciadoCampo.rejilla,
              height: EspaciadoCampo.rejilla,
              decoration: BoxDecoration(color: p.ambar, shape: BoxShape.circle),
            ),
          ),
          const SizedBox(height: EspaciadoCampo.s),
          _Barra(color: p.texto, ancho: 48, alto: 6),
          const SizedBox(height: EspaciadoCampo.xs),
          _Barra(color: p.textoSecundario, ancho: 32, alto: 6),
          const SizedBox(height: EspaciadoCampo.s),
          Expanded(
            child: Container(
              padding: const EdgeInsets.all(EspaciadoCampo.s),
              decoration: BoxDecoration(
                color: p.superficie,
                borderRadius: BorderRadius.circular(RadioCampo.cuadro),
                border: Border.all(color: p.borde),
              ),
              // Una fila de tarjeta: casilla green-100 con su ícono verde,
              // el título y un enlace en el acento.
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: EspaciadoCampo.l,
                    height: EspaciadoCampo.l,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: p.acentoContenedor,
                      borderRadius: BorderRadius.circular(RadioCampo.xs),
                    ),
                    child: _Barra(
                      color: p.acentoTexto,
                      ancho: EspaciadoCampo.s,
                      alto: EspaciadoCampo.s,
                    ),
                  ),
                  const SizedBox(width: EspaciadoCampo.s),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _Barra(color: p.texto, ancho: 40, alto: 6),
                        const SizedBox(height: EspaciadoCampo.xs),
                        _Barra(color: p.acentoTexto, ancho: 28, alto: 6),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: EspaciadoCampo.s),
          // La acción principal del mercado: el naranja del botón (ADR 0057).
          _Barra(
            key: Key('apariencia-accion-${modo.name}'),
            color: p.botonPrincipal,
            ancho: double.infinity,
            alto: 16,
          ),
        ],
      ),
    );
  }
}

/// El 60/30/10 en palabras: una barra con esa proporción (neutros, verde y
/// ámbar de la paleta actual) y su leyenda. El lector de pantalla lee una
/// sola frase.
class _Proporcion extends StatelessWidget {
  const _Proporcion();

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final paleta = context.paleta;
    final partes = [
      (6, paleta.superficie2, t.aparienciaProporcionNeutros),
      (3, paleta.acento, t.aparienciaProporcionVerde),
      (1, paleta.ambar, t.aparienciaProporcionAmbar),
    ];
    return Semantics(
      key: const Key('apariencia-proporcion'),
      container: true,
      label: t.aparienciaProporcionAccesible,
      excludeSemantics: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(RadioCampo.capsula),
            child: SizedBox(
              height: EspaciadoCampo.s,
              child: Row(
                // Sin estirar, las franjas (sin hijo) medirían 0 de alto.
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  for (final (flex, color, _) in partes)
                    Expanded(
                      flex: flex,
                      child: ColoredBox(color: color),
                    ),
                ],
              ),
            ),
          ),
          const SizedBox(height: EspaciadoCampo.m),
          Wrap(
            spacing: EspaciadoCampo.l,
            runSpacing: EspaciadoCampo.s,
            children: [
              for (final (_, color, texto) in partes)
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: EspaciadoCampo.m,
                      height: EspaciadoCampo.m,
                      decoration: BoxDecoration(
                        color: color,
                        shape: BoxShape.circle,
                        border: Border.all(color: paleta.bordeFuerte),
                      ),
                    ),
                    const SizedBox(width: EspaciadoCampo.s),
                    Flexible(
                      child: Text(
                        texto,
                        style: EscalaPaginaCampo.rotuloGrupo(context),
                      ),
                    ),
                  ],
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class _Barra extends StatelessWidget {
  const _Barra({
    required this.color,
    required this.ancho,
    required this.alto,
    super.key,
  });

  final Color color;
  final double ancho;
  final double alto;

  @override
  Widget build(BuildContext context) => Container(
    width: ancho,
    height: alto,
    decoration: BoxDecoration(
      color: color,
      borderRadius: BorderRadius.circular(RadioCampo.xs),
    ),
  );
}
