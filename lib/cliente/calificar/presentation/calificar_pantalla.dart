import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../l10n/app_localizations.dart';
import '../../../nucleo/marketplace/dominio/dominio.dart';
import '../../../nucleo/marketplace/ui/marketplace_ui.dart';
import '../../../nucleo/ui/componentes/componentes_campo.dart';
import '../../../nucleo/ui/paleta_campo.dart';
import '../../../nucleo/ui/tipografia_campo.dart';
import '../../../nucleo/ui/tokens_campo.dart';
import '../../solicitudes/domain/solicitud.dart';
import '../../comun/presentation/cabecera_pagina_cliente.dart';
import '../domain/calificacion_repositorio.dart';
import 'calificar_cubit.dart';

/// Abre la pantalla para calificar al proveedor de [servicio]. Devuelve
/// `true` si la calificación quedó registrada.
Future<bool> abrirCalificar(BuildContext context, Solicitud servicio) async {
  final l10n = AppLocalizations.of(context);
  final mensajero = ScaffoldMessenger.of(context);
  final enviada = await Navigator.of(context).push<bool>(
    MaterialPageRoute<bool>(
      builder: (_) => BlocProvider(
        create: (c) =>
            CalificarCubit(c.read<CalificacionRepositorio>(), servicio.id),
        child: CalificarPantalla(servicio: servicio),
      ),
    ),
  );
  if (enviada ?? false) {
    mensajero.showSnackBar(
      SnackBar(content: Text(l10n.calificarGraciasPorCalificarServicio)),
    );
  }
  return enviada ?? false;
}

/// Calificación en dos toques: una estrella y «Enviar». Las etiquetas y el
/// comentario aparecen después de elegir la estrella y son opcionales;
/// «Omitir» cierra sin calificar.
class CalificarPantalla extends StatelessWidget {
  const CalificarPantalla({required this.servicio, super.key});

  final Solicitud servicio;

  static List<String> _palabras(AppLocalizations l10n) => [
    l10n.calificarTocaEstrella,
    l10n.calificarMalo,
    l10n.calificarRegular,
    l10n.calificarBueno,
    l10n.calificarMuyBueno,
    l10n.calificarExcelente,
  ];

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final paleta = context.paleta;
    final nombre = servicio.nombreProveedor;
    final primerNombre = nombre?.split(' ').first;
    final proveedor = nombre == null
        ? null
        : Proveedor(
            id: servicio.proveedorId ?? '0',
            nombre: nombre,
            tipo: TipoProveedor.independiente,
            calificacion: 0,
            serviciosCompletados: 0,
            zonas: const [],
          );
    final duracion = MovimientoCampo.duracion(context, MovimientoCampo.media);
    final margen = EspaciadoCampo.margenLateral(
      MediaQuery.sizeOf(context).width,
    );
    return BlocConsumer<CalificarCubit, CalificarEstado>(
      listenWhen: (a, b) => a.fase != b.fase,
      listener: (context, estado) {
        if (estado.fase == FaseCalificar.enviada) {
          HapticaCampo.confirmacion();
          Navigator.of(context).pop(true);
        }
      },
      builder: (context, estado) {
        final cubit = context.read<CalificarCubit>();
        final enviando = estado.fase == FaseCalificar.enviando;
        final omitir = enviando ? null : () => Navigator.of(context).pop(false);
        return Scaffold(
          // La pantalla sube con el teclado: el comentario queda a la vista.
          resizeToAvoidBottomInset: true,
          body: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // La banda de pasto con el título; la flecha cierra sin
              // calificar, igual que «Omitir» al pie.
              CabeceraPaginaCliente(
                titulo: l10n.seguimientoCalificarOperador,
                alVolver: omitir ?? () {},
              ),
              Expanded(
                child: SafeArea(
                  top: false,
                  child: Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 720),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          const SizedBox(height: EspaciadoCampo.xl),
                          Expanded(
                            child: SingleChildScrollView(
                              padding: EdgeInsets.symmetric(horizontal: margen),
                              keyboardDismissBehavior:
                                  ScrollViewKeyboardDismissBehavior.onDrag,
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  if (proveedor != null) ...[
                                    Center(
                                      child: AvatarProveedor(
                                        proveedor,
                                        tamano: ObjetivoTactilCampo.campo + 8,
                                      ),
                                    ),
                                    const SizedBox(height: EspaciadoCampo.l),
                                  ],
                                  Semantics(
                                    header: true,
                                    child: Text(
                                      primerNombre == null
                                          ? l10n.calificarComoFueServicio
                                          : l10n.calificarComoFueServicio2(
                                              primerNombre,
                                            ),
                                      style: TipografiaCampo.tituloBloque
                                          .copyWith(color: paleta.texto),
                                      textAlign: TextAlign.center,
                                    ),
                                  ),
                                  const SizedBox(height: EspaciadoCampo.s),
                                  Text(
                                    _resumen(servicio),
                                    style: TipografiaCampo.datoMono.copyWith(
                                      color: paleta.textoSecundario,
                                    ),
                                    textAlign: TextAlign.center,
                                  ),
                                  const SizedBox(height: EspaciadoCampo.xl),
                                  Center(
                                    child: FittedBox(
                                      fit: BoxFit.scaleDown,
                                      child: CalificacionCampo(
                                        valor: estado.puntaje,
                                        tamano: 48,
                                        onCambio: enviando
                                            ? null
                                            : cubit.elegirPuntaje,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(height: EspaciadoCampo.s),
                                  AnimatedSwitcher(
                                    duration: MovimientoCampo.duracion(
                                      context,
                                      MovimientoCampo.rapida,
                                    ),
                                    child: Text(
                                      _palabras(l10n)[estado.puntaje],
                                      key: ValueKey(estado.puntaje),
                                      style: TipografiaCampo.tituloSeccion
                                          .copyWith(
                                            color: estado.puntaje == 0
                                                ? paleta.textoSecundario
                                                : paleta.texto,
                                          ),
                                      textAlign: TextAlign.center,
                                    ),
                                  ),
                                  AnimatedSize(
                                    duration: duracion,
                                    curve: MovimientoCampo.movimiento,
                                    alignment: Alignment.topCenter,
                                    child: estado.puntaje == 0
                                        ? const SizedBox(width: double.infinity)
                                        : _Opcionales(
                                            estado: estado,
                                            bloqueado: enviando,
                                          ),
                                  ),
                                  if (estado.fase == FaseCalificar.error) ...[
                                    const SizedBox(height: EspaciadoCampo.l),
                                    Semantics(
                                      liveRegion: true,
                                      child: AvisoMarketplace(
                                        key: const ValueKey(
                                          'aviso-calificacion',
                                        ),
                                        tono: TonoAviso.error,
                                        icono: estado.sinConexion
                                            ? Icons.wifi_off_rounded
                                            : null,
                                        mensaje: estado.sinConexion
                                            ? l10n.calificarSinConexionCalificacionEnvio
                                            : l10n.calificarPudimosEnviarCalificacionPrueba,
                                      ),
                                    ),
                                  ],
                                  const SizedBox(height: EspaciadoCampo.l),
                                ],
                              ),
                            ),
                          ),
                          Padding(
                            padding: EdgeInsets.fromLTRB(
                              margen,
                              EspaciadoCampo.s,
                              margen,
                              EspaciadoCampo.l,
                            ),
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                BotonPrimarioCampo(
                                  anchoCompleto: true,
                                  key: const ValueKey('enviar-calificacion'),
                                  texto: estado.fase == FaseCalificar.error
                                      ? l10n.calificarReintentar
                                      : l10n.calificarEnviarCalificacion,
                                  enviando: enviando,
                                  textoEnviando: l10n.envioCalificando,
                                  onPressed: estado.puedeEnviar
                                      ? cubit.enviar
                                      : null,
                                ),
                                const SizedBox(height: EspaciadoCampo.xs),
                                // Secundaria en texto verde, bajo la principal:
                                // nada queda apretado en la esquina de arriba.
                                TextButton(
                                  key: const ValueKey('omitir-calificacion'),
                                  onPressed: omitir,
                                  style: TextButton.styleFrom(
                                    foregroundColor: paleta.acentoTexto,
                                    minimumSize: const Size.fromHeight(
                                      ObjetivoTactilCampo.minimo,
                                    ),
                                    textStyle: TipografiaCampo.etiquetaCampo,
                                  ),
                                  child: Text(l10n.calificarOmitir),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  /// «El Tajibo Norte · 118 ha · Bs 7.552», con las hectáreas y el monto
  /// acordados.
  static String _resumen(Solicitud s) {
    return '${s.lote.nombre} · ${FormatoMarketplace.hectareas(s.hectareas)}'
        ' · ${FormatoMarketplace.bs(s.montoAcordado ?? s.totalEstimado)}';
  }
}

class _Opcionales extends StatefulWidget {
  const _Opcionales({required this.estado, required this.bloqueado});

  final CalificarEstado estado;
  final bool bloqueado;

  @override
  State<_Opcionales> createState() => _OpcionalesState();
}

class _OpcionalesState extends State<_Opcionales> {
  late final _comentario = TextEditingController(
    text: widget.estado.comentario,
  );

  @override
  void dispose() {
    _comentario.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final paleta = context.paleta;
    final cubit = context.read<CalificarCubit>();
    final estado = widget.estado;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SizedBox(height: EspaciadoCampo.xl),
        Text(
          estado.puntaje >= 4
              ? l10n.calificarQueDestacas
              : l10n.calificarQuePuedeMejorar,
          style: TipografiaCampo.etiqueta.copyWith(
            color: paleta.textoSecundario,
          ),
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: EspaciadoCampo.s),
        Wrap(
          alignment: WrapAlignment.center,
          spacing: EspaciadoCampo.s,
          // El área táctil de 48 ya separa las filas.
          runSpacing: 0,
          children: [
            for (final e in EtiquetaCalificacion.values)
              _EtiquetaElegible(
                key: ValueKey('etiqueta-${e.name}'),
                texto: e.etiqueta,
                elegida: estado.etiquetas.contains(e),
                alElegir: widget.bloqueado
                    ? null
                    : () {
                        HapticaCampo.seleccion();
                        cubit.alternarEtiqueta(e);
                      },
              ),
          ],
        ),
        const SizedBox(height: EspaciadoCampo.l),
        TextField(
          key: const ValueKey('comentario-calificacion'),
          controller: _comentario,
          enabled: !widget.bloqueado,
          minLines: 3,
          maxLines: 4,
          maxLength: CalificarCubit.largoMaximoComentario,
          textCapitalization: TextCapitalization.sentences,
          onChanged: cubit.cambiarComentario,
          decoration: InputDecoration(
            hintText: l10n.calificarComentarioOpcional,
            alignLabelWithHint: true,
            filled: true,
            fillColor: paleta.superficie,
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(RadioCampo.campo),
              borderSide: BorderSide(color: paleta.bordeFuerte),
            ),
          ),
        ),
      ],
    );
  }
}

/// Etiqueta de la calificación: píldora compacta (36 visibles, texto
/// 13/700) con tilde cuando está elegida (el estado no depende solo del
/// color), dentro de un área táctil de 48.
class _EtiquetaElegible extends StatelessWidget {
  const _EtiquetaElegible({
    required this.texto,
    required this.elegida,
    required this.alElegir,
    super.key,
  });

  final String texto;
  final bool elegida;
  final VoidCallback? alElegir;

  /// Alto visible de la píldora; el toque llega a 48.
  static const double altoVisible = 36;

  @override
  Widget build(BuildContext context) {
    final paleta = context.paleta;
    final forma = BorderRadius.circular(RadioCampo.capsula);
    final color = elegida ? paleta.sobreAcentoContenedor : paleta.texto;
    return Semantics(
      button: true,
      selected: elegida,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: alElegir,
        child: ConstrainedBox(
          constraints: const BoxConstraints(
            minHeight: ObjetivoTactilCampo.minimo,
          ),
          child: Center(
            widthFactor: 1,
            heightFactor: 1,
            child: AnimatedContainer(
              duration: MovimientoCampo.duracion(
                context,
                MovimientoCampo.rapida,
              ),
              constraints: const BoxConstraints(minHeight: altoVisible),
              decoration: BoxDecoration(
                color: elegida ? paleta.acentoContenedor : paleta.superficie,
                borderRadius: forma,
                border: Border.all(
                  color: elegida ? paleta.acento : paleta.bordeTarjeta,
                  width: elegida ? 1.5 : 1,
                ),
              ),
              child: Material(
                type: MaterialType.transparency,
                child: InkWell(
                  borderRadius: forma,
                  onTap: alElegir,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: EspaciadoCampo.m,
                      vertical: EspaciadoCampo.xs + 2,
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        if (elegida) ...[
                          Icon(Icons.check_rounded, size: 16, color: color),
                          const SizedBox(width: EspaciadoCampo.xs),
                        ],
                        Flexible(
                          child: Text(
                            texto,
                            style: TipografiaCampo.ayuda.copyWith(
                              color: color,
                              fontWeight: FontWeight.w700,
                            ),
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
      ),
    );
  }
}
