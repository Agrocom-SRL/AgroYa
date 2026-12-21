import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../l10n/app_localizations.dart';
import '../../../marketplace/ui/aviso_marketplace.dart';
import '../../../ui/componentes/pagina_perfil_campo.dart';
import '../../../ui/tokens_campo.dart';
import '../domain/cuenta_seguridad.dart';
import 'baja_trabajos_cubit.dart';
import 'eliminar_cuenta_pantalla.dart' show BotonDestructivoCuenta;
import 'textos_cuenta_seguridad.dart';

/// Hoja de «Dar de baja todos mis trabajos»: muestra cuántos trabajos y la
/// penalización provisional sumada (`GET`), pide un motivo común y confirma
/// (`POST`). Se cierra con `true` cuando el servidor dio de baja los trabajos.
class HojaBajaTrabajos extends StatefulWidget {
  const HojaBajaTrabajos({required this.repositorio, super.key});

  final CuentaSeguridadRepositorio repositorio;

  @override
  State<HojaBajaTrabajos> createState() => _HojaBajaTrabajosState();
}

class _HojaBajaTrabajosState extends State<HojaBajaTrabajos> {
  late final BajaTrabajosCubit _cubit = BajaTrabajosCubit(widget.repositorio)
    ..cargar();
  final _motivo = TextEditingController();

  @override
  void dispose() {
    _cubit.close();
    _motivo.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return BlocConsumer<BajaTrabajosCubit, BajaTrabajosEstado>(
      bloc: _cubit,
      listenWhen: (a, b) => a.etapa != b.etapa,
      listener: (context, e) {
        if (e.etapa == EtapaBaja.hecha) {
          ScaffoldMessenger.maybeOf(
            context,
          )?.showSnackBar(SnackBar(content: Text(l10n.cuentaBajaHecha)));
          Navigator.of(context).pop(true);
        }
      },
      builder: (context, e) {
        final vista = e.vista;
        return Padding(
          padding: EdgeInsets.fromLTRB(
            EspaciadoCampo.l,
            EspaciadoCampo.l,
            EspaciadoCampo.l,
            EspaciadoCampo.l + MediaQuery.viewInsetsOf(context).bottom,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              TituloSeccionPaginaCampo(titulo: l10n.cuentaBajaTitulo),
              const SizedBox(height: EspaciadoCampo.m),
              if (e.etapa == EtapaBaja.cargando)
                const Center(child: CircularProgressIndicator())
              else if (e.etapa == EtapaBaja.error)
                AvisoMarketplace(
                  key: const Key('baja-error'),
                  mensaje:
                      '${l10n.cuentaBajaErrorTitulo}. '
                      '${TextosCuentaSeguridad.falla(l10n, e.falla ?? const CuentaErrorDesconocido())}',
                  tono: TonoAviso.alerta,
                )
              else if (vista != null && vista.trabajos == 0)
                Text(
                  l10n.cuentaBajaSinTrabajos,
                  key: const Key('baja-sin-trabajos'),
                  style: EscalaPaginaCampo.secundario(context),
                )
              else if (vista != null) ...[
                Text(
                  l10n.cuentaBajaResumen(vista.trabajos),
                  key: const Key('baja-resumen'),
                  style: EscalaPaginaCampo.tituloFila(context),
                ),
                const SizedBox(height: EspaciadoCampo.s),
                AvisoMarketplace(
                  key: const Key('baja-penalizacion'),
                  mensaje: l10n.cuentaBajaPenalizacion(
                    vista.puntos,
                    vista.peso,
                  ),
                  tono: TonoAviso.alerta,
                ),
                const SizedBox(height: EspaciadoCampo.s),
                Text(
                  l10n.cuentaBajaContraparte,
                  style: EscalaPaginaCampo.secundario(context),
                ),
                const SizedBox(height: EspaciadoCampo.m),
                TextField(
                  key: const Key('baja-motivo'),
                  controller: _motivo,
                  enabled: e.etapa == EtapaBaja.listo,
                  maxLength: BajaTrabajosCubit.motivoMaximo,
                  minLines: 2,
                  maxLines: 4,
                  onChanged: (_) => setState(() {}),
                  decoration: InputDecoration(
                    labelText: l10n.cuentaBajaMotivo,
                    helperText: l10n.cuentaBajaMotivoAyuda,
                  ),
                ),
                if (e.falla != null) ...[
                  const SizedBox(height: EspaciadoCampo.s),
                  AvisoMarketplace(
                    key: const Key('baja-falla'),
                    mensaje: TextosCuentaSeguridad.falla(l10n, e.falla!),
                    tono: TonoAviso.alerta,
                  ),
                ],
                const SizedBox(height: EspaciadoCampo.l),
                BotonDestructivoCuenta(
                  key: const Key('baja-confirmar'),
                  texto: l10n.cuentaBajaConfirmar,
                  enviando: e.etapa == EtapaBaja.enviando,
                  textoEnviando: l10n.cuentaBajaEnviando,
                  onPressed: BajaTrabajosCubit.motivoValido(_motivo.text)
                      ? () => _cubit.confirmar(_motivo.text)
                      : null,
                ),
              ],
            ],
          ),
        );
      },
    );
  }
}
