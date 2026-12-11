import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:agroya/l10n/app_localizations.dart';
import 'package:agroya/nucleo/ui/componentes/boton_primario_campo.dart';
import 'package:agroya/nucleo/ui/paleta_campo.dart';
import 'package:agroya/nucleo/ui/tipografia_campo.dart';
import 'package:agroya/nucleo/ui/tokens_campo.dart';
import 'package:agroya/operador/alarma/domain/permisos_de_alarma.dart';
import 'package:agroya/operador/alarma/presentation/permisos_alarma_cubit.dart';

/// Pone sobre el Inicio del operador, mientras falte algún permiso de la
/// alarma, una tarjeta que explica por qué es crucial (no perder solicitudes
/// con la app cerrada o la pantalla apagada) y lleva a activar el siguiente
/// paso. Cuando todo está bien no ocupa nada. Vuelve a preguntar al sistema
/// al abrirse y cada vez que la app regresa a primer plano.
class ConAvisoDePermisosAlarma extends StatefulWidget {
  const ConAvisoDePermisosAlarma({
    required this.evaluador,
    required this.child,
    super.key,
  });

  final EvaluadorDePermisosDeAlarma evaluador;
  final Widget child;

  @override
  State<ConAvisoDePermisosAlarma> createState() =>
      _ConAvisoDePermisosAlarmaState();
}

class _ConAvisoDePermisosAlarmaState extends State<ConAvisoDePermisosAlarma>
    with WidgetsBindingObserver {
  late final PermisosAlarmaCubit _cubit;

  @override
  void initState() {
    super.initState();
    _cubit = PermisosAlarmaCubit(widget.evaluador);
    WidgetsBinding.instance.addObserver(this);
    unawaited(_cubit.evaluar());
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState estado) {
    if (estado == AppLifecycleState.resumed) unawaited(_cubit.evaluar());
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    unawaited(_cubit.close());
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<PermisosAlarmaCubit, List<PermisoDeAlarma>>(
      bloc: _cubit,
      builder: (context, faltan) {
        if (faltan.isEmpty) return widget.child;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _TarjetaPermisos(
              faltan: faltan,
              alActivar: () => unawaited(_cubit.activar(faltan.first)),
            ),
            // La tarjeta ya consumió la zona segura de arriba.
            Expanded(
              child: MediaQuery.removePadding(
                context: context,
                removeTop: true,
                child: widget.child,
              ),
            ),
          ],
        );
      },
    );
  }
}

class _TarjetaPermisos extends StatelessWidget {
  const _TarjetaPermisos({required this.faltan, required this.alActivar});

  final List<PermisoDeAlarma> faltan;
  final VoidCallback alActivar;

  static (String, String) _textos(AppLocalizations l10n, PermisoDeAlarma p) =>
      switch (p) {
        PermisoDeAlarma.notificaciones => (
          l10n.permisosAlarmaNotificaciones,
          l10n.permisosAlarmaNotificacionesDetalle,
        ),
        PermisoDeAlarma.pantallaCompleta => (
          l10n.permisosAlarmaPantallaCompleta,
          l10n.permisosAlarmaPantallaCompletaDetalle,
        ),
        PermisoDeAlarma.sobreOtrasApps => (
          l10n.permisosAlarmaSobreOtrasApps,
          l10n.permisosAlarmaSobreOtrasAppsDetalle,
        ),
        PermisoDeAlarma.bateria => (
          l10n.permisosAlarmaBateria,
          l10n.permisosAlarmaBateriaDetalle,
        ),
        PermisoDeAlarma.canalSilenciado => (
          l10n.permisosAlarmaCanalSilenciado,
          l10n.permisosAlarmaCanalSilenciadoDetalle,
        ),
      };

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final paleta = context.paleta;
    final (paso, detalle) = _textos(l10n, faltan.first);
    final restantes = faltan.length - 1;
    return Semantics(
      container: true,
      liveRegion: true,
      label: '${l10n.permisosAlarmaTitulo}. ${l10n.permisosAlarmaMotivo}',
      // Con texto grande la tarjeta puede ser alta: se limita a una parte de
      // la pantalla; los textos se desplazan y el botón queda siempre a la vista.
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.sizeOf(context).height * 0.6,
        ),
        child: ColoredBox(
          color: paleta.ambarContenedor,
          child: SafeArea(
            bottom: false,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Flexible(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.fromLTRB(
                      EspaciadoCampo.l,
                      EspaciadoCampo.l,
                      EspaciadoCampo.l,
                      EspaciadoCampo.m,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Icon(
                              Icons.notifications_active_rounded,
                              color: paleta.alerta,
                            ),
                            const SizedBox(width: EspaciadoCampo.s),
                            Expanded(
                              child: Text(
                                l10n.permisosAlarmaTitulo,
                                key: const Key('permisos-alarma-titulo'),
                                style: TipografiaCampo.tituloTarjeta.copyWith(
                                  color: paleta.texto,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: EspaciadoCampo.xs),
                        Text(
                          l10n.permisosAlarmaMotivo,
                          style: TipografiaCampo.cuerpoSecundario.copyWith(
                            color: paleta.textoSecundario,
                          ),
                        ),
                        const SizedBox(height: EspaciadoCampo.m),
                        Text(
                          paso,
                          key: const Key('permisos-alarma-paso'),
                          style: TipografiaCampo.tituloTarjeta.copyWith(
                            color: paleta.texto,
                          ),
                        ),
                        Text(
                          detalle,
                          style: TipografiaCampo.cuerpoSecundario.copyWith(
                            color: paleta.textoSecundario,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(
                    EspaciadoCampo.l,
                    0,
                    EspaciadoCampo.l,
                    EspaciadoCampo.l,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      BotonPrimarioCampo(
                        key: const Key('permisos-alarma-activar'),
                        texto: l10n.permisosAlarmaActivar,
                        onPressed: alActivar,
                        anchoCompleto: true,
                      ),
                      if (restantes > 0) ...[
                        const SizedBox(height: EspaciadoCampo.s),
                        Text(
                          l10n.permisosAlarmaPasos(restantes),
                          style: TipografiaCampo.etiqueta.copyWith(
                            color: paleta.textoSecundario,
                          ),
                        ),
                      ],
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
