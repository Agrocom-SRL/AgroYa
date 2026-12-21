import 'package:decimal/decimal.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:agroya/l10n/app_localizations.dart';
import 'package:agroya/nucleo/notificaciones/notificador_local.dart';
import 'package:agroya/nucleo/notificaciones/preferencias/preferencias_avisos_pantalla.dart';
import 'package:agroya/nucleo/permisos/domain/permiso.dart';
import 'package:agroya/nucleo/permisos/presentation/hoja_permiso.dart';
import 'package:agroya/nucleo/ui/componentes/componentes_campo.dart';
import 'package:agroya/nucleo/ui/tokens_campo.dart';
import 'package:agroya/nucleo/marketplace/dominio/falla.dart';
import 'package:agroya/nucleo/ubicacion/domain/catalogo_ubicaciones.dart';
import 'package:agroya/nucleo/marketplace/ui/marketplace_ui.dart';
import 'package:agroya/operador/negociacion/di/dependencias_negociacion.dart';
import 'package:agroya/operador/negociacion/domain/negociacion.dart';
import 'package:agroya/operador/negociacion/domain/negociacion_repositorios.dart';
import 'package:agroya/operador/negociacion/presentation/pedir_precio_hoja.dart'
    show leerPrecio;

// ------------------------------------------------------------------- cubit

class SolicitudesQueQuieroRecibirEstado {
  const SolicitudesQueQuieroRecibirEstado({
    this.cargando = true,
    this.preferencias = const PreferenciasAviso(),
    this.guardando = false,
    this.aviso,
    this.error = false,
  });

  final bool cargando;
  final PreferenciasAviso preferencias;
  final bool guardando;
  final String? aviso;
  final bool error;

  SolicitudesQueQuieroRecibirEstado copiarCon({
    bool? cargando,
    PreferenciasAviso? preferencias,
    bool? guardando,
    String? Function()? aviso,
    bool? error,
  }) => SolicitudesQueQuieroRecibirEstado(
    cargando: cargando ?? this.cargando,
    preferencias: preferencias ?? this.preferencias,
    guardando: guardando ?? this.guardando,
    aviso: aviso != null ? aviso() : this.aviso,
    error: error ?? this.error,
  );
}

/// «Solicitudes que quieres recibir» del operador. Activar las nuevas solicitudes pide el
/// permiso de notificaciones del sistema, con el motivo a la vista; cada
/// cambio se guarda al momento y, si falla, se revierte y se dice por qué.
class SolicitudesQueQuieroRecibirCubit
    extends Cubit<SolicitudesQueQuieroRecibirEstado> {
  SolicitudesQueQuieroRecibirCubit(
    this._repositorio,
    this._l10n, {
    NotificadorLocal? notificador,
  }) : _notificador = notificador,
       super(const SolicitudesQueQuieroRecibirEstado());

  final AvisosRepositorio _repositorio;
  final AppLocalizations _l10n;
  final NotificadorLocal? _notificador;

  Future<void> cargar() async {
    emit(state.copiarCon(cargando: true, error: false));
    try {
      final p = await _repositorio.leer();
      if (!isClosed) {
        emit(
          state.copiarCon(cargando: false, preferencias: p, aviso: () => null),
        );
      }
    } on FallaMarketplace catch (e) {
      if (!isClosed) {
        emit(
          state.copiarCon(
            cargando: false,
            error: true,
            aviso: () => e is OperacionRechazada
                ? e.mensaje
                : _l10n.proveedorNegociacionAvisosSinConexion,
          ),
        );
      }
    }
  }

  /// Marca o desmarca un departamento donde trabaja. El servidor exige al
  /// menos uno: quitar el último no se envía y se explica.
  Future<void> alternarDepartamento(String codigo) async {
    final actuales = state.preferencias.departamentosTrabajo;
    if (actuales.contains(codigo)) {
      if (actuales.length == 1) {
        emit(state.copiarCon(aviso: () => _l10n.avisosDepartamentoMinimo));
        return;
      }
      return cambiar(
        state.preferencias.copiarCon(
          departamentosTrabajo: [
            for (final d in actuales)
              if (d != codigo) d,
          ],
        ),
      );
    }
    return cambiar(
      state.preferencias.copiarCon(
        departamentosTrabajo: [...actuales, codigo]..sort(),
      ),
    );
  }

  Future<void> cambiar(PreferenciasAviso nuevas) async {
    final antes = state.preferencias;
    emit(
      state.copiarCon(
        preferencias: nuevas,
        guardando: true,
        aviso: () => null,
        error: false,
      ),
    );
    try {
      if (!antes.nuevasSolicitudes && nuevas.nuevasSolicitudes) {
        // El permiso se pide recién al activar los avisos.
        await _notificador?.pedirPermiso();
      }
      final guardadas = await _repositorio.guardar(nuevas);
      if (!isClosed) {
        emit(state.copiarCon(preferencias: guardadas, guardando: false));
      }
    } on FallaMarketplace catch (e) {
      if (!isClosed) {
        emit(
          state.copiarCon(
            preferencias: antes,
            guardando: false,
            error: true,
            aviso: () => e is OperacionRechazada
                ? e.mensaje
                : _l10n.proveedorNegociacionAvisosNoGuardado,
          ),
        );
      }
    }
  }
}

// ----------------------------------------------------------------- sección

/// Lo propio del operador en Notificaciones (ADR 0060 fase 5): la sección
/// «Solicitudes que quieres recibir» que la pantalla única de `nucleo`
/// (`PreferenciasAvisosPantalla`) pone sobre las categorías de la cuenta.
/// La provee [DependenciasNegociacion] para que la abra cualquier entrada.
const seccionPreferenciasOperador = SeccionPreferenciasDelRol(
  _construirSeccion,
);

Widget _construirSeccion(BuildContext context) =>
    const SolicitudesQueQuieroRecibir();

/// Si le llegan las solicitudes nuevas y con qué filtros
/// (`/api/notificaciones/preferencias`). Cada cambio se guarda al momento.
class SolicitudesQueQuieroRecibir extends StatelessWidget {
  const SolicitudesQueQuieroRecibir({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final dependencias = context.read<DependenciasNegociacion>();
    return BlocProvider(
      create: (context) => SolicitudesQueQuieroRecibirCubit(
        context.read<AvisosRepositorio>(),
        l10n,
        // Con el gestor de permisos, la explicación y el aviso del sistema
        // salen de la pantalla (ADR 0026) y el cubit no vuelve a pedirlo.
        notificador: dependencias.permisos == null
            ? dependencias.notificador
            : null,
      )..cargar(),
      child: const _SeccionSolicitudes(),
    );
  }
}

class _SeccionSolicitudes extends StatelessWidget {
  const _SeccionSolicitudes();

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return BlocBuilder<
      SolicitudesQueQuieroRecibirCubit,
      SolicitudesQueQuieroRecibirEstado
    >(
      builder: (context, estado) {
        final cubit = context.read<SolicitudesQueQuieroRecibirCubit>();
        final p = estado.preferencias;
        if (estado.cargando) {
          return const EsqueletoGrupoFilasCampo(filas: 1);
        }
        if (estado.error &&
            estado.aviso != null &&
            p == const PreferenciasAviso()) {
          return EstadoErrorMarketplace(
            titulo: l10n.proveedorNegociacionPudimosCargarTusAvisos,
            detalle: estado.aviso,
            compacto: true,
            onReintentar: cubit.cargar,
          );
        }
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (estado.aviso != null) ...[
              Semantics(
                liveRegion: true,
                child: AvisoMarketplace(
                  mensaje: estado.aviso!,
                  tono: TonoAviso.alerta,
                ),
              ),
              const SizedBox(height: EspaciadoCampo.m),
            ],
            GrupoFilasCampo(
              titulo: l10n.trabajoNotificacionesFiltros,
              filas: [
                _InterruptorSolicitudes(
                  icono: Icons.campaign_outlined,
                  titulo: l10n.proveedorNegociacionNuevasSolicitudes,
                  detalle:
                      l10n.proveedorNegociacionAvisamosCuandoClientePublica,
                  valor: p.nuevasSolicitudes,
                  alCambiar: (v) async {
                    final permisos = context
                        .read<DependenciasNegociacion>()
                        .permisos;
                    if (v && permisos != null) {
                      // Las notificaciones dentro de la app funcionan igual
                      // si dice «Ahora no»: el permiso solo afecta a las del
                      // sistema.
                      await pedirPermisoConExplicacion(
                        context,
                        permisos,
                        PermisoApp.notificaciones,
                      );
                    }
                    if (context.mounted) {
                      await cubit.cambiar(p.copiarCon(nuevasSolicitudes: v));
                    }
                  },
                ),
              ],
            ),
            if (p.nuevasSolicitudes) ...[
              const SizedBox(height: EspaciadoCampo.m),
              _Filtros(preferencias: p),
            ],
            if (estado.guardando)
              Padding(
                padding: const EdgeInsets.only(top: EspaciadoCampo.m),
                child: Semantics(
                  liveRegion: true,
                  label: l10n.trabajoNotificacionesGuardando,
                  child: const ExcludeSemantics(
                    child: LinearProgressIndicator(),
                  ),
                ),
              ),
          ],
        );
      },
    );
  }
}

/// Regiones y hectáreas mínimas de las solicitudes nuevas que le llegan.
class _Filtros extends StatelessWidget {
  const _Filtros({required this.preferencias});

  final PreferenciasAviso preferencias;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final cubit = context.read<SolicitudesQueQuieroRecibirCubit>();
    final p = preferencias;
    return TarjetaPaginaCampo(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            l10n.proveedorNegociacionRegiones,
            style: EscalaPaginaCampo.tituloFila(context),
          ),
          Text(
            p.macrorregiones.isEmpty
                ? l10n.proveedorNegociacionTodasLasRegiones
                : p.macrorregiones.map((m) => m.etiqueta).join(', '),
            style: EscalaPaginaCampo.secundario(context),
          ),
          const SizedBox(height: EspaciadoCampo.s),
          // Chips compactos: lo visible chico y el área táctil de 56 (72 en
          // el oscuro de campo), para elegir con guantes.
          Wrap(
            spacing: EspaciadoCampo.s,
            children: [
              for (final m in Macrorregion.values)
                ChipCompactoCampo(
                  key: ValueKey('avisos-region-${m.name}'),
                  etiqueta: m.etiqueta,
                  seleccionado: p.macrorregiones.contains(m),
                  alTocar: () {
                    final activa = !p.macrorregiones.contains(m);
                    cubit.cambiar(
                      p.copiarCon(
                        macrorregiones: activa
                            ? [...p.macrorregiones, m]
                            : [
                                for (final x in p.macrorregiones)
                                  if (x != m) x,
                              ],
                      ),
                    );
                  },
                ),
            ],
          ),
          const SizedBox(height: EspaciadoCampo.l),
          Text(
            l10n.avisosDepartamentosTrabajo,
            style: EscalaPaginaCampo.tituloFila(context),
          ),
          Text(
            l10n.avisosDepartamentosTrabajoAyuda,
            style: EscalaPaginaCampo.secundario(context),
          ),
          const SizedBox(height: EspaciadoCampo.s),
          Wrap(
            spacing: EspaciadoCampo.s,
            children: [
              for (final d
                  in CatalogoUbicaciones.departamentosOficiales.entries)
                ChipCompactoCampo(
                  key: ValueKey('avisos-departamento-${d.key}'),
                  etiqueta: d.value,
                  seleccionado: p.departamentosTrabajo.contains(d.key),
                  alTocar: () => cubit.alternarDepartamento(d.key),
                ),
            ],
          ),
          const SizedBox(height: EspaciadoCampo.l),
          Text(
            l10n.proveedorNegociacionHectareasMinimas,
            style: EscalaPaginaCampo.tituloFila(context),
          ),
          const SizedBox(height: EspaciadoCampo.s),
          Wrap(
            spacing: EspaciadoCampo.s,
            children: [
              for (final ha in [null, '20', '50', '100'])
                ChipCompactoCampo(
                  key: ValueKey('avisos-hectareas-${ha ?? 'todas'}'),
                  etiqueta: ha == null
                      ? l10n.proveedorNegociacionCualquiera
                      : l10n.proveedorNegociacionHa2(ha),
                  seleccionado:
                      p.hectareasMinimas ==
                      (ha == null ? null : leerPrecio(ha)),
                  alTocar: () => cubit.cambiar(
                    p.copiarCon(
                      hectareasMinimas: () =>
                          ha == null ? null : Decimal.parse(ha),
                    ),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

/// Una fila del catálogo con su interruptor. Se anuncia como interruptor
/// encendido o apagado; tocar la fila o el interruptor lo cambia.
class _InterruptorSolicitudes extends StatelessWidget {
  const _InterruptorSolicitudes({
    required this.icono,
    required this.titulo,
    required this.detalle,
    required this.valor,
    required this.alCambiar,
  });

  final IconData icono;
  final String titulo;
  final String detalle;
  final bool valor;
  final ValueChanged<bool> alCambiar;

  @override
  Widget build(BuildContext context) {
    return MergeSemantics(
      child: Semantics(
        toggled: valor,
        child: FilaAjusteCampo(
          icono: icono,
          titulo: titulo,
          detalle: detalle,
          alToque: () => alCambiar(!valor),
          trailing: Padding(
            padding: const EdgeInsets.only(left: EspaciadoCampo.s),
            child: Switch(value: valor, onChanged: alCambiar),
          ),
        ),
      ),
    );
  }
}
