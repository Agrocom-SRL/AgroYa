import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:agroya/l10n/app_localizations.dart';
import 'package:agroya/nucleo/ui/componentes/componentes_campo.dart';
import 'package:agroya/nucleo/ui/tokens_campo.dart';
import 'package:agroya/nucleo/marketplace/ui/marketplace_ui.dart';
import 'package:agroya/operador/negociacion/domain/negociacion_repositorios.dart';
import 'package:agroya/nucleo/notificaciones/preferencias/preferencias_avisos_pantalla.dart';
import 'package:agroya/operador/cuenta/domain/cuenta_proveedor.dart';
import 'package:agroya/operador/cuenta/presentation/disponibilidad_cubit.dart';
import 'package:agroya/operador/cuenta/presentation/textos_cuenta.dart';

/// Disponibilidad del operador: «Disponible», «Ocupado» o «En trabajo» como
/// tres opciones grandes ([OpcionGrandeCampo]) y, debajo, el resumen de sus
/// notificaciones de solicitudes con el acceso a ajustarlas. Página del
/// perfil ([PaginaPerfilCampo]). Cambiarla es una llamada en línea: sin red
/// no cambia y lo dice.
class DisponibilidadPantalla extends StatelessWidget {
  const DisponibilidadPantalla({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return BlocProvider(
      create: (context) => DisponibilidadCubit(
        context.read<CuentaProveedorRepositorio>(),
        context.read<AvisosRepositorio>(),
        l10n,
      )..cargar(),
      child: PaginaPerfilCampo(
        titulo: l10n.disponibilidadTitulo,
        cuerpo: const _Cuerpo(),
      ),
    );
  }
}

class _Cuerpo extends StatelessWidget {
  const _Cuerpo();

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return BlocBuilder<DisponibilidadCubit, DisponibilidadEstado>(
      builder: (context, estado) {
        if (estado.cargando) return const _Cargando();
        final propia = estado.propia;
        if (estado.error || propia == null) {
          return EstadoErrorMarketplace(
            titulo: l10n.disponibilidadErrorCarga,
            detalle: estado.sinRed
                ? l10n.cuentaSinRed
                : l10n.disponibilidadErrorDetalle,
            sinConexion: estado.sinRed,
            onReintentar: context.read<DisponibilidadCubit>().cargar,
          );
        }
        final p = estado.preferencias;
        return ListView(
          padding: PaginaPerfilCampo.relleno,
          children: [
            Text(
              l10n.disponibilidadIntro,
              style: EscalaPaginaCampo.cuerpo(context),
            ),
            const SizedBox(height: PaginaPerfilCampo.separacion),
            if (propia.laCambioOtraCuenta) ...[
              AvisoMarketplace(
                key: const Key('disponibilidad-proveedor-te-marco'),
                mensaje: l10n.disponibilidadTeMarcaron(
                  propia.valor.etiqueta(l10n).toLowerCase(),
                ),
              ),
              const SizedBox(height: EspaciadoCampo.m),
            ],
            if (estado.proveedorOcupado) ...[
              AvisoMarketplace(
                key: const Key('disponibilidad-proveedor-ocupada'),
                tono: TonoAviso.alerta,
                mensaje: l10n.disponibilidadEquipoOcupado(
                  estado.proveedor!.valor.etiqueta(l10n).toLowerCase(),
                ),
              ),
              const SizedBox(height: EspaciadoCampo.m),
            ],
            if (estado.aviso != null) ...[
              Semantics(
                liveRegion: true,
                child: AvisoMarketplace(
                  mensaje: estado.aviso!,
                  tono: TonoAviso.error,
                ),
              ),
              const SizedBox(height: EspaciadoCampo.m),
            ],
            Padding(
              padding: const EdgeInsets.only(
                left: EspaciadoCampo.xs,
                bottom: EspaciadoCampo.s,
              ),
              child: Semantics(
                liveRegion: true,
                header: true,
                child: Text(
                  l10n.disponibilidadEstadoActual(propia.valor.etiqueta(l10n)),
                  style: EscalaPaginaCampo.rotuloGrupo(context),
                ),
              ),
            ),
            for (final v in Disponibilidad.values) ...[
              OpcionGrandeCampo(
                key: Key('disponibilidad-${v.codigo}'),
                icono: v.icono,
                titulo: v.etiqueta(l10n),
                detalle: v.detalle(l10n),
                seleccionada: v == propia.valor,
                onTap: estado.cambiando
                    ? null
                    : () {
                        HapticaCampo.seleccion();
                        context.read<DisponibilidadCubit>().cambiar(v);
                      },
              ),
              const SizedBox(height: EspaciadoCampo.s),
            ],
            const SizedBox(height: PaginaPerfilCampo.separacion),
            GrupoFilasCampo(
              titulo: l10n.disponibilidadTusAvisos,
              filas: [
                FilaAjusteCampo(
                  icono: p.nuevasSolicitudes
                      ? Icons.notifications_active_outlined
                      : Icons.notifications_off_outlined,
                  titulo: p.nuevasSolicitudes
                      ? l10n.disponibilidadAvisosActivos
                      : l10n.disponibilidadAvisosApagados,
                ),
                FilaAjusteCampo(
                  icono: Icons.straighten_rounded,
                  titulo: l10n.disponibilidadHectareasMinimas(
                    p.hectareasMinimas?.toString() ??
                        l10n.disponibilidadCualquiera,
                  ),
                ),
                FilaAjusteCampo(
                  icono: Icons.map_outlined,
                  titulo: l10n.disponibilidadDepartamentosTrabajo(
                    p.departamentosTrabajo.length,
                  ),
                ),
                FilaAjusteCampo(
                  icono: Icons.water_drop_outlined,
                  titulo: l10n.disponibilidadTiposExcluidos(
                    p.tiposAplicacionExcluidos.length,
                  ),
                ),
                FilaAjusteCampo(
                  clave: const Key('disponibilidad-ajustar-avisos'),
                  icono: Icons.tune_rounded,
                  titulo: l10n.disponibilidadAjustarAvisos,
                  alToque: () async {
                    await Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) => const PreferenciasAvisosPantalla(),
                      ),
                    );
                    if (context.mounted) {
                      context.read<DisponibilidadCubit>().cargar();
                    }
                  },
                ),
              ],
            ),
          ],
        );
      },
    );
  }
}

/// Esqueleto con la forma de la página: la intro, las tres opciones y el
/// grupo de notificaciones.
class _Cargando extends StatelessWidget {
  const _Cargando();

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: PaginaPerfilCampo.relleno,
      physics: const NeverScrollableScrollPhysics(),
      children: [
        const EsqueletoCampo(alto: 40),
        const SizedBox(height: PaginaPerfilCampo.separacion),
        for (var i = 0; i < Disponibilidad.values.length; i++) ...[
          const EsqueletoCampo(
            alto: OpcionGrandeCampo.altoMinimo,
            radio: RadioCampo.cuadro,
          ),
          const SizedBox(height: EspaciadoCampo.s),
        ],
        const SizedBox(height: PaginaPerfilCampo.separacion),
        const EsqueletoCampo(alto: 200, radio: RadioCampo.cuadro),
      ],
    );
  }
}
