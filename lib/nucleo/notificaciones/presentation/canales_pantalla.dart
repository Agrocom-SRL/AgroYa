import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../l10n/app_localizations.dart';
import '../../ui/componentes/esqueleto_formas_campo.dart';
import '../../ui/componentes/icono_burbuja_campo.dart';
import '../../ui/componentes/pagina_perfil_campo.dart';
import '../../ui/tokens_campo.dart';
import 'package:agroya/nucleo/notificaciones/domain/canales_del_aviso.dart';
import 'package:agroya/nucleo/preferencias/preferencias_de_app.dart';
import '../data/almacenes_locales.dart';
import '../domain/canal_aviso.dart';
import '../domain/preferencias_canales.dart';
import '../domain/textos_canal.dart';

class CanalesEstado {
  const CanalesEstado({
    this.cargando = true,
    this.preferencias = const PreferenciasCanales(),
    this.canalesDelAviso = const CanalesDelAviso(),
  });

  final bool cargando;
  final PreferenciasCanales preferencias;

  /// Sonido y vibración de la cuenta (servidor, ADR 0099 punto 5).
  final CanalesDelAviso canalesDelAviso;

  CanalesEstado con({
    PreferenciasCanales? preferencias,
    CanalesDelAviso? canalesDelAviso,
  }) => CanalesEstado(
    cargando: false,
    preferencias: preferencias ?? this.preferencias,
    canalesDelAviso: canalesDelAviso ?? this.canalesDelAviso,
  );
}

/// El sonido y la vibración de la cuenta (se guardan en el servidor, con una
/// copia en el teléfono) y qué familias de avisos se presentan en este
/// teléfono (solo locales). Se guardan al momento.
class CanalesCubit extends Cubit<CanalesEstado> {
  CanalesCubit(this._store, this._canalesDelAviso)
    : super(const CanalesEstado());

  final PreferenciasCanalesStore _store;
  final CanalesDelAvisoDeCuenta _canalesDelAviso;

  Future<void> cargar() async {
    final p = await _store.leer();
    CanalesDelAviso copia;
    try {
      copia = await _canalesDelAviso.local.leer();
    } on Object {
      copia = const CanalesDelAviso();
    }
    if (isClosed) return;
    emit(state.con(preferencias: p, canalesDelAviso: copia));
    final remotos = await _canalesDelAviso.sincronizar();
    if (!isClosed) emit(state.con(canalesDelAviso: remotos));
  }

  Future<void> cambiar(CanalAviso canal, PreferenciaCanal valor) async {
    if (canal.obligatorio) return;
    final nuevas = state.preferencias.con(canal, valor);
    emit(state.con(preferencias: nuevas));
    await _store.guardar(nuevas);
  }

  Future<void> cambiarCanalesDelAviso(CanalesDelAviso valor) async {
    emit(state.con(canalesDelAviso: valor));
    await _canalesDelAviso.elegir(valor);
  }
}

/// Ajustes → Notificaciones: un canal por tarjeta, con su casilla green-100,
/// el interruptor. Usa la plantilla de las páginas
/// del perfil ([PaginaPerfilCampo]); no tiene acción principal.
class CanalesPantalla extends StatelessWidget {
  const CanalesPantalla({this.store, this.copiaCanalesDelAviso, super.key});

  /// Dónde se guardan; por defecto, el almacén local del teléfono.
  final PreferenciasCanalesStore? store;

  /// La copia local del sonido y la vibración de la cuenta; por defecto, la
  /// del teléfono. El servidor sale del `PreferenciasDeAppRepositorio` del
  /// contexto (sin sesión no hay).
  final CanalesDelAvisoStore? copiaCanalesDelAviso;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return BlocProvider(
      create: (context) => CanalesCubit(
        store ?? PreferenciasCanalesLocal(),
        CanalesDelAvisoDeCuenta(
          local: copiaCanalesDelAviso ?? CanalesDelAvisoLocal(),
          servidor: context.read<PreferenciasDeAppRepositorio?>(),
        ),
      )..cargar(),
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
                _TarjetaCanalesDelAviso(canales: estado.canalesDelAviso),
                const SizedBox(height: EspaciadoCampo.m),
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

/// Sonido y vibración de la cuenta: valen en todos sus teléfonos.
class _TarjetaCanalesDelAviso extends StatelessWidget {
  const _TarjetaCanalesDelAviso({required this.canales});

  final CanalesDelAviso canales;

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
          _FilaInterruptor(
            claveInterruptor: const Key('canal-cuenta-sonido'),
            icono: Icons.volume_up_outlined,
            titulo: l10n.avisosSonidoTitulo,
            detalle: l10n.avisosSonidoDetalle,
            valor: canales.sonido,
            alCambiar: (v) =>
                cubit.cambiarCanalesDelAviso(canales.copiarCon(sonido: v)),
          ),
          const SizedBox(height: EspaciadoCampo.m),
          _FilaInterruptor(
            claveInterruptor: const Key('canal-cuenta-vibracion'),
            icono: Icons.vibration,
            titulo: l10n.avisosVibracionTitulo,
            detalle: l10n.avisosVibracionDetalle,
            valor: canales.vibracion,
            alCambiar: (v) =>
                cubit.cambiarCanalesDelAviso(canales.copiarCon(vibracion: v)),
          ),
        ],
      ),
    );
  }
}

class _FilaInterruptor extends StatelessWidget {
  const _FilaInterruptor({
    required this.claveInterruptor,
    required this.icono,
    required this.titulo,
    required this.detalle,
    required this.valor,
    required this.alCambiar,
  });

  final Key claveInterruptor;
  final IconData icono;
  final String titulo;
  final String detalle;
  final bool valor;
  final ValueChanged<bool> alCambiar;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Row(
      children: [
        IconoBurbujaCampo(icono),
        const SizedBox(width: EspaciadoCampo.m),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(titulo, style: EscalaPaginaCampo.tituloFila(context)),
              Text(detalle, style: EscalaPaginaCampo.secundario(context)),
            ],
          ),
        ),
        Semantics(
          label:
              '$titulo: '
              '${valor ? l10n.avisosCanalActivo : l10n.avisosCanalSilenciado}',
          child: Switch(
            key: claveInterruptor,
            value: valor,
            onChanged: alCambiar,
          ),
        ),
      ],
    );
  }
}
