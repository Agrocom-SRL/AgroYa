import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../l10n/app_localizations.dart';
import '../../ui/componentes/esqueleto_formas_campo.dart';
import '../../ui/componentes/icono_burbuja_campo.dart';
import '../../ui/componentes/pagina_perfil_campo.dart';
import '../../ui/tokens_campo.dart';
import '../data/almacenes_locales.dart';
import '../domain/canal_aviso.dart';
import '../domain/preferencias_canales.dart';
import '../domain/textos_canal.dart';

class CanalesEstado {
  const CanalesEstado({
    this.cargando = true,
    this.preferencias = const PreferenciasCanales(),
  });

  final bool cargando;
  final PreferenciasCanales preferencias;
}

/// Las preferencias de cada canal en este teléfono: activar o silenciar y el
/// Se guardan al momento y no necesitan red.
class CanalesCubit extends Cubit<CanalesEstado> {
  CanalesCubit(this._store) : super(const CanalesEstado());

  final PreferenciasCanalesStore _store;

  Future<void> cargar() async {
    final p = await _store.leer();
    if (!isClosed) emit(CanalesEstado(cargando: false, preferencias: p));
  }

  Future<void> cambiar(CanalAviso canal, PreferenciaCanal valor) async {
    if (canal.obligatorio) return;
    final nuevas = state.preferencias.con(canal, valor);
    emit(CanalesEstado(cargando: false, preferencias: nuevas));
    await _store.guardar(nuevas);
  }
}

/// Ajustes → Notificaciones: un canal por tarjeta, con su casilla green-100,
/// el interruptor. Usa la plantilla de las páginas
/// del perfil ([PaginaPerfilCampo]); no tiene acción principal.
class CanalesPantalla extends StatelessWidget {
  const CanalesPantalla({this.store, super.key});

  /// Dónde se guardan; por defecto, el almacén local del teléfono.
  final PreferenciasCanalesStore? store;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return BlocProvider(
      create: (_) =>
          CanalesCubit(store ?? PreferenciasCanalesLocal())..cargar(),
      child: PaginaPerfilCampo(
        titulo: l10n.avisosCanalesTitulo,
        etiquetaVolver: l10n.componentesVolver,
        cuerpo: BlocBuilder<CanalesCubit, CanalesEstado>(
          builder: (context, estado) {
            if (estado.cargando) {
              return const Padding(
                padding: PaginaPerfilCampo.relleno,
                child: EsqueletoGrupoFilasCampo(filas: 4, conTitulo: false),
              );
            }
            return ListView(
              padding: PaginaPerfilCampo.relleno,
              children: [
                Text(
                  l10n.avisosCanalesIntro,
                  style: EscalaPaginaCampo.cuerpo(context),
                ),
                const SizedBox(height: PaginaPerfilCampo.separacion),
                // Los canales obligatorios no se muestran: un interruptor
                // apagado que nadie puede mover es un control muerto.
                for (final c in CanalAviso.values.where(
                  (c) => !c.obligatorio,
                )) ...[
                  _TarjetaCanal(
                    canal: c,
                    preferencia: estado.preferencias.de(c),
                  ),
                  const SizedBox(height: EspaciadoCampo.m),
                ],
                Text(
                  l10n.avisosCanalSeguridadSiempre,
                  key: const Key('canales-seguridad-siempre'),
                  style: EscalaPaginaCampo.secundario(context),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _TarjetaCanal extends StatelessWidget {
  const _TarjetaCanal({required this.canal, required this.preferencia});

  final CanalAviso canal;
  final PreferenciaCanal preferencia;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final cubit = context.read<CanalesCubit>();
    return TarjetaPaginaCampo(
      padding: const EdgeInsets.fromLTRB(
        EspaciadoCampo.l,
        EspaciadoCampo.m,
        EspaciadoCampo.m,
        EspaciadoCampo.m,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              IconoBurbujaCampo(canal.icono),
              const SizedBox(width: EspaciadoCampo.m),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      canal.nombre(l10n),
                      style: EscalaPaginaCampo.tituloFila(context),
                    ),
                    Text(
                      canal.descripcion(l10n),
                      style: EscalaPaginaCampo.secundario(context),
                    ),
                  ],
                ),
              ),
              Semantics(
                label:
                    '${canal.nombre(l10n)}: '
                    '${preferencia.activo ? l10n.avisosCanalActivo : l10n.avisosCanalSilenciado}',
                child: Switch(
                  key: ValueKey('canal-${canal.codigo}'),
                  value: preferencia.activo,
                  onChanged: (v) =>
                      cubit.cambiar(canal, preferencia.copiarCon(activo: v)),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
