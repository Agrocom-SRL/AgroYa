import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:uuid/uuid.dart';

import '../../../l10n/app_localizations.dart';
import '../../../nucleo/marketplace/dominio/dominio.dart';
import '../../../nucleo/marketplace/ui/marketplace_ui.dart';
import '../../../nucleo/ui/paleta_campo.dart';
import '../../../nucleo/ui/tipografia_campo.dart';
import '../../../nucleo/ui/tokens_campo.dart';
import '../../../nucleo/ui/componentes/componentes_campo.dart';
import '../../comun/presentation/cabecera_pagina_cliente.dart';
import '../../solicitudes/domain/solicitud.dart';
import '../domain/problema_repositorio.dart';
import 'reportar_problema_cubit.dart';
import 'textos_motivo.dart';

/// El cliente reporta un problema con un servicio: elige un motivo, cuenta
/// qué vio y envía. Devuelve `true` al cerrarse si el reporte quedó
/// registrado.
class ReportarProblemaPantalla extends StatelessWidget {
  const ReportarProblemaPantalla({required this.servicio, super.key});

  final Solicitud servicio;

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (context) => ReportarProblemaCubit(
        context.read<ProblemaRepositorio>(),
        servicioId: servicio.id,
        claveIdempotencia: const Uuid().v4(),
      ),
      child: _Vista(servicio: servicio),
    );
  }
}

class _Vista extends StatelessWidget {
  const _Vista({required this.servicio});

  final Solicitud servicio;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return BlocBuilder<ReportarProblemaCubit, ReportarProblemaEstado>(
      builder: (context, estado) {
        final enviado = estado.fase == FaseReporte.enviado;
        return PopScope(
          canPop: !enviado,
          onPopInvokedWithResult: (salio, _) {
            if (!salio) Navigator.of(context).pop(true);
          },
          child: Scaffold(
            body: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                CabeceraPaginaCliente(
                  titulo: l10n.problemaTitulo,
                  pastillas: [
                    PastillaCabecera(
                      '${servicio.lote.nombre} · '
                      '${FormatoMarketplace.fechaCorta(servicio.ventanaDesde)}',
                      icono: Icons.landscape_outlined,
                    ),
                  ],
                ),
                Expanded(
                  child: AnimatedSwitcher(
                    duration: MovimientoCampo.duracion(
                      context,
                      MovimientoCampo.media,
                    ),
                    switchInCurve: MovimientoCampo.entrada,
                    child: enviado
                        ? _Enviado(
                            key: const ValueKey('enviado'),
                            caso: estado.caso!,
                          )
                        : _Formulario(
                            key: const ValueKey('formulario'),
                            estado: estado,
                          ),
                  ),
                ),
              ],
            ),
            bottomNavigationBar: SafeArea(
              minimum: const EdgeInsets.all(EspaciadoCampo.l),
              child: enviado
                  ? BotonPrimarioCampo(
                      anchoCompleto: true,
                      texto: l10n.problemaBotonVolver,
                      onPressed: () => Navigator.of(context).pop(true),
                    )
                  : BotonPrimarioCampo(
                      anchoCompleto: true,
                      key: const ValueKey('enviar-reporte'),
                      texto: estado.fase == FaseReporte.error
                          ? l10n.problemaBotonReintentar
                          : l10n.problemaBotonEnviar,
                      enviando: estado.fase == FaseReporte.enviando,
                      textoEnviando: l10n.envioReportando,
                      onPressed: estado.puedeEnviar
                          ? context.read<ReportarProblemaCubit>().enviar
                          : null,
                    ),
            ),
          ),
        );
      },
    );
  }
}

class _Formulario extends StatelessWidget {
  const _Formulario({required this.estado, super.key});

  final ReportarProblemaEstado estado;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final paleta = context.paleta;
    final cubit = context.read<ReportarProblemaCubit>();
    final bloqueado = estado.fase == FaseReporte.enviando;
    final margen = EspaciadoCampo.margenLateral(
      MediaQuery.sizeOf(context).width,
    );
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 720),
        child: ListView(
          padding: EdgeInsets.fromLTRB(
            margen,
            EspaciadoCampo.l,
            margen,
            EspaciadoCampo.xl,
          ),
          children: [
            Semantics(
              header: true,
              child: Text(
                l10n.problemaPregunta,
                style: TipografiaCampo.tituloSeccion.copyWith(
                  color: paleta.texto,
                ),
              ),
            ),
            const SizedBox(height: EspaciadoCampo.m),
            Semantics(
              container: true,
              label: l10n.problemaMotivoSemantica,
              child: Column(
                children: [
                  for (final m in MotivoProblema.values) ...[
                    _OpcionMotivo(
                      motivo: m,
                      elegido: estado.motivo == m,
                      alElegir: bloqueado ? null : () => cubit.elegirMotivo(m),
                    ),
                    const SizedBox(height: EspaciadoCampo.s),
                  ],
                ],
              ),
            ),
            const SizedBox(height: EspaciadoCampo.l),
            TextField(
              key: const ValueKey('detalle-problema'),
              enabled: !bloqueado,
              minLines: 3,
              maxLines: 6,
              maxLength: ReportarProblemaCubit.largoMaximoDetalle,
              textCapitalization: TextCapitalization.sentences,
              onChanged: cubit.cambiarDetalle,
              decoration: InputDecoration(
                labelText: l10n.problemaDetalleEtiqueta,
                helperText: l10n.problemaDetalleAyuda,
                helperMaxLines: 3,
                alignLabelWithHint: true,
                // El campo del cliente: superficie blanca, borde de control
                // y foco en el acento (como el comentario de Calificar).
                filled: true,
                fillColor: paleta.superficie,
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(RadioCampo.campo),
                  borderSide: BorderSide(color: paleta.bordeFuerte),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(RadioCampo.campo),
                  borderSide: BorderSide(color: paleta.acento, width: 1.5),
                ),
                disabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(RadioCampo.campo),
                  borderSide: BorderSide(color: paleta.borde),
                ),
              ),
            ),
            const SizedBox(height: EspaciadoCampo.m),
            if (estado.fase == FaseReporte.error)
              Semantics(
                liveRegion: true,
                child: AvisoMarketplace(
                  tono: TonoAviso.error,
                  icono: estado.sinConexion ? Icons.wifi_off_rounded : null,
                  mensaje: estado.sinConexion
                      ? l10n.problemaSinConexion
                      : l10n.problemaErrorEnvio,
                ),
              )
            else
              AvisoMarketplace(mensaje: l10n.problemaAvisoSoporte),
          ],
        ),
      ),
    );
  }
}

class _OpcionMotivo extends StatelessWidget {
  const _OpcionMotivo({
    required this.motivo,
    required this.elegido,
    required this.alElegir,
  });

  final MotivoProblema motivo;
  final bool elegido;
  final VoidCallback? alElegir;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final paleta = context.paleta;
    final forma = BorderRadius.circular(RadioCampo.tarjetaCompacta);
    // Elegido: green-100 con borde de 1,5 en el acento y el check (el estado
    // no depende solo del color), como el resto de las selecciones.
    final colorTitulo = elegido ? paleta.sobreAcentoContenedor : paleta.texto;
    return Semantics(
      inMutuallyExclusiveGroup: true,
      checked: elegido,
      button: true,
      enabled: alElegir != null,
      label: '${motivo.etiquetaL10n(l10n)}. ${motivo.ayudaL10n(l10n)}',
      excludeSemantics: true,
      child: PresionableCampo(
        key: ValueKey('motivo-${motivo.name}'),
        color: elegido ? paleta.acentoContenedor : paleta.superficie,
        forma: forma,
        borde: BorderSide(
          color: elegido ? paleta.acento : paleta.borde,
          width: elegido ? 1.5 : 1,
        ),
        onTap: alElegir == null
            ? null
            : () {
                HapticaCampo.seleccion();
                alElegir!();
              },
        child: ConstrainedBox(
          constraints: const BoxConstraints(
            minHeight: ObjetivoTactilCampo.minimo,
          ),
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: EspaciadoCampo.m,
              vertical: EspaciadoCampo.s + 2,
            ),
            child: Row(
              children: [
                Icon(
                  elegido
                      ? Icons.check_circle_rounded
                      : Icons.radio_button_unchecked_rounded,
                  size: 20,
                  color: elegido ? paleta.acentoTexto : paleta.bordeFuerte,
                ),
                const SizedBox(width: EspaciadoCampo.m),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        motivo.etiquetaL10n(l10n),
                        style: TipografiaCampo.tituloTarjeta.copyWith(
                          color: colorTitulo,
                        ),
                      ),
                      Text(
                        motivo.ayudaL10n(l10n),
                        style: TipografiaCampo.ayuda.copyWith(
                          color: elegido
                              ? paleta.sobreAcentoContenedor
                              : paleta.textoSecundario,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _Enviado extends StatelessWidget {
  const _Enviado({required this.caso, super.key});

  final ProblemaReportado caso;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final paleta = context.paleta;
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(EspaciadoCampo.xl),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            EstadoFinalPaginaCampo(
              icono: Icons.mark_email_read_outlined,
              titulo: l10n.problemaEnviadoTitulo,
              detalle: l10n.problemaEnviadoMensaje,
            ),
            const SizedBox(height: EspaciadoCampo.l),
            // El número de caso es lo que la persona cita a soporte.
            Center(
              child: Text(
                l10n.problemaEnviadoCaso(
                  caso.numeroCaso,
                  caso.motivo.etiquetaL10n(l10n),
                ),
                textAlign: TextAlign.center,
                style: TipografiaCampo.tituloTarjeta.copyWith(
                  color: paleta.texto,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
