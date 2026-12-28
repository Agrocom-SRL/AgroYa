import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:agroya/l10n/app_localizations.dart';
import 'package:agroya/nucleo/ui/componentes/boton_secundario_campo.dart';
import 'package:agroya/nucleo/ui/paleta_campo.dart';
import 'package:agroya/nucleo/ui/tipografia_campo.dart';
import 'package:agroya/nucleo/ui/tokens_campo.dart';
import 'package:agroya/operador/alarma/domain/permisos_de_alarma.dart';
import 'package:agroya/operador/alarma/presentation/permisos_alarma_cubit.dart';

/// Mientras falte algún permiso de la alarma, un aviso corto en la hoja bajo el
/// mapa del operador que pide el siguiente, uno a la vez. Cuando todo está
/// bien no ocupa nada; si se ve, deja su espacio debajo. Vuelve a preguntar al
/// sistema al abrirse y cada vez que la app regresa a primer plano.
class AvisoPermisosAlarma extends StatefulWidget {
  const AvisoPermisosAlarma({required this.evaluador, super.key});

  final EvaluadorDePermisosDeAlarma evaluador;

  @override
  State<AvisoPermisosAlarma> createState() => _AvisoPermisosAlarmaState();
}

class _AvisoPermisosAlarmaState extends State<AvisoPermisosAlarma>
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
        if (faltan.isEmpty) return const SizedBox.shrink();
        return Padding(
          padding: const EdgeInsets.only(bottom: EspaciadoCampo.l),
          child: _TarjetaPermisos(
            falta: faltan.first,
            alActivar: () => unawaited(_cubit.activar(faltan.first)),
          ),
        );
      },
    );
  }
}

class _TarjetaPermisos extends StatelessWidget {
  const _TarjetaPermisos({required this.falta, required this.alActivar});

  final PermisoDeAlarma falta;
  final VoidCallback alActivar;

  static String _detalle(
    AppLocalizations l10n,
    PermisoDeAlarma p,
  ) => switch (p) {
    PermisoDeAlarma.notificaciones => l10n.permisosAlarmaNotificacionesDetalle,
    PermisoDeAlarma.pantallaCompleta =>
      l10n.permisosAlarmaPantallaCompletaDetalle,
    PermisoDeAlarma.sobreOtrasApps => l10n.permisosAlarmaSobreOtrasAppsDetalle,
    PermisoDeAlarma.bateria => l10n.permisosAlarmaBateriaDetalle,
    PermisoDeAlarma.canalSilenciado =>
      l10n.permisosAlarmaCanalSilenciadoDetalle,
  };

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final paleta = context.paleta;
    final (:fondo, texto: colorTexto) = paleta.contenedorDe(paleta.alerta);
    final textos = Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(Icons.notifications_active_rounded, color: colorTexto, size: 22),
        const SizedBox(width: EspaciadoCampo.m),
        Expanded(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                l10n.permisosAlarmaTitulo,
                key: const Key('permisos-alarma-titulo'),
                style: TipografiaCampo.etiquetaCampo.copyWith(
                  color: colorTexto,
                ),
              ),
              const SizedBox(height: EspaciadoCampo.xs),
              Text(
                _detalle(l10n, falta),
                key: const Key('permisos-alarma-paso'),
                style: Theme.of(
                  context,
                ).textTheme.bodyMedium?.copyWith(color: colorTexto),
              ),
            ],
          ),
        ),
      ],
    );
    final boton = BotonSecundarioCampo(
      key: const Key('permisos-alarma-activar'),
      texto: l10n.permisosAlarmaActivar,
      enAcento: true,
      compacto: true,
      onPressed: alActivar,
    );
    // Con el texto grande el botón baja: al costado aplastaría las palabras.
    final grande = MediaQuery.textScalerOf(context).scale(1) > 1.3;
    return Semantics(
      container: true,
      child: Container(
        padding: const EdgeInsets.all(EspaciadoCampo.l),
        decoration: BoxDecoration(
          color: fondo,
          borderRadius: BorderRadius.circular(RadioCampo.media),
        ),
        child: grande
            ? Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  textos,
                  const SizedBox(height: EspaciadoCampo.m),
                  boton,
                ],
              )
            : Row(
                children: [
                  Expanded(child: textos),
                  const SizedBox(width: EspaciadoCampo.m),
                  boton,
                ],
              ),
      ),
    );
  }
}
