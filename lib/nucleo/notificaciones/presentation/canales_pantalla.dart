import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../l10n/app_localizations.dart';
import '../../ui/componentes/esqueleto_formas_campo.dart';
import '../../ui/componentes/icono_burbuja_campo.dart';
import '../../ui/componentes/pagina_perfil_campo.dart';
import '../../ui/paleta_campo.dart';
import '../../ui/tipografia_campo.dart';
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
/// horario de silencio. Se guardan al momento y no necesitan red.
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
/// el interruptor y el horario de silencio. Usa la plantilla de las páginas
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

String _hora(int minutos) =>
    '${(minutos ~/ 60).toString().padLeft(2, '0')}:'
    '${(minutos % 60).toString().padLeft(2, '0')}';

class _TarjetaCanal extends StatelessWidget {
  const _TarjetaCanal({required this.canal, required this.preferencia});

  final CanalAviso canal;
  final PreferenciaCanal preferencia;

  Future<void> _elegirHora(BuildContext context, {required bool desde}) async {
    final cubit = context.read<CanalesCubit>();
    final actual =
        (desde ? preferencia.silencioDesde : preferencia.silencioHasta) ??
        (desde ? 22 * 60 : 6 * 60);
    final hora = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(hour: actual ~/ 60, minute: actual % 60),
    );
    if (hora == null) return;
    final minutos = hora.hour * 60 + hora.minute;
    final otro =
        (desde ? preferencia.silencioHasta : preferencia.silencioDesde) ??
        (desde ? 6 * 60 : 22 * 60);
    await cubit.cambiar(
      canal,
      preferencia.copiarCon(
        silencioDesde: () => desde ? minutos : otro,
        silencioHasta: () => desde ? otro : minutos,
      ),
    );
  }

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
          if (preferencia.activo) ...[
            const Divider(height: EspaciadoCampo.xl),
            Text(
              preferencia.tieneHorario
                  ? l10n.avisosHorarioSilencioDetalle(
                      _hora(preferencia.silencioDesde!),
                      _hora(preferencia.silencioHasta!),
                    )
                  : l10n.avisosSinHorario,
              style: EscalaPaginaCampo.secundario(context),
            ),
            const SizedBox(height: EspaciadoCampo.s),
            Wrap(
              spacing: EspaciadoCampo.s,
              runSpacing: EspaciadoCampo.s,
              children: [
                _CuadroHora(
                  key: ValueKey('desde-${canal.codigo}'),
                  onPressed: () => _elegirHora(context, desde: true),
                  etiqueta: l10n.avisosHorarioDesde,
                  hora: _hora(preferencia.silencioDesde ?? 22 * 60),
                ),
                _CuadroHora(
                  key: ValueKey('hasta-${canal.codigo}'),
                  onPressed: () => _elegirHora(context, desde: false),
                  etiqueta: l10n.avisosHorarioHasta,
                  hora: _hora(preferencia.silencioHasta ?? 6 * 60),
                ),
                if (preferencia.tieneHorario)
                  TextButton(
                    key: ValueKey('quitar-${canal.codigo}'),
                    onPressed: () => cubit.cambiar(
                      canal,
                      preferencia.copiarCon(
                        silencioDesde: () => null,
                        silencioHasta: () => null,
                      ),
                    ),
                    child: Text(l10n.avisosQuitarHorario),
                  ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

/// Cuadro de una hora del horario de silencio: casi cuadrado (radio
/// [RadioCampo.cuadro]), con fondo y borde ámbar suave y la hora en el ámbar
/// de texto de la paleta (`alerta`, ≥ 4,5:1 sobre su contenedor), igual en
/// las dos apps. Alto táctil de [ObjetivoTactilCampo.minimo].
class _CuadroHora extends StatelessWidget {
  const _CuadroHora({
    required this.etiqueta,
    required this.hora,
    required this.onPressed,
    super.key,
  });

  final String etiqueta;
  final String hora;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final paleta = context.paleta;
    final forma = BorderRadius.circular(RadioCampo.cuadro);
    return Semantics(
      button: true,
      label: '$etiqueta $hora',
      excludeSemantics: true,
      child: Material(
        color: paleta.ambarContenedor,
        shape: RoundedRectangleBorder(
          borderRadius: forma,
          side: BorderSide(color: paleta.focoAmbar),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onPressed,
          child: ConstrainedBox(
            constraints: const BoxConstraints(
              minHeight: ObjetivoTactilCampo.minimo,
            ),
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: EspaciadoCampo.l,
                vertical: EspaciadoCampo.s,
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    etiqueta,
                    style: EscalaPaginaCampo.secundario(
                      context,
                    ).copyWith(color: paleta.alerta),
                  ),
                  const SizedBox(width: EspaciadoCampo.s),
                  Text(
                    hora,
                    style: TipografiaCampo.cifraMedia.copyWith(
                      color: paleta.alerta,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
