import 'package:decimal/decimal.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:agroya/l10n/app_localizations.dart';
import 'package:agroya/nucleo/notificaciones/notificador_local.dart';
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

class AvisosEstado {
  const AvisosEstado({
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

  AvisosEstado copiarCon({
    bool? cargando,
    PreferenciasAviso? preferencias,
    bool? guardando,
    String? Function()? aviso,
    bool? error,
  }) => AvisosEstado(
    cargando: cargando ?? this.cargando,
    preferencias: preferencias ?? this.preferencias,
    guardando: guardando ?? this.guardando,
    aviso: aviso != null ? aviso() : this.aviso,
    error: error ?? this.error,
  );
}

/// Preferencias de aviso del operador. Activar las nuevas solicitudes pide el
/// permiso de notificaciones del sistema, con el motivo a la vista; cada
/// cambio se guarda al momento y, si falla, se revierte y se dice por qué.
class AvisosCubit extends Cubit<AvisosEstado> {
  AvisosCubit(this._repositorio, this._l10n, {NotificadorLocal? notificador})
    : _notificador = notificador,
      super(const AvisosEstado());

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

// ---------------------------------------------------------------- pantalla

/// «Notificaciones» del operador: de qué quiere enterarse. Página del perfil
/// (`PaginaPerfilCampo`) con grupos de filas del catálogo: cada fila con su
/// casilla, título, detalle y el interruptor; los filtros de las solicitudes
/// nuevas (regiones y hectáreas mínimas) en una tarjeta bajo su fila. Cada
/// cambio se guarda al momento.
class AvisosPantalla extends StatelessWidget {
  const AvisosPantalla({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return BlocProvider(
      create: (context) => AvisosCubit(
        context.read<AvisosRepositorio>(),
        l10n,
        // Con el gestor de permisos, la explicación y el aviso del sistema
        // salen de la pantalla (ADR 0026) y el cubit no vuelve a pedirlo.
        notificador: context.read<DependenciasNegociacion>().permisos == null
            ? context.read<DependenciasNegociacion>().notificador
            : null,
      )..cargar(),
      child: PaginaPerfilCampo(
        titulo: l10n.proveedorNegociacionAvisos,
        cuerpo: const AvisosVista(),
      ),
    );
  }
}

class AvisosVista extends StatelessWidget {
  const AvisosVista({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return BlocBuilder<AvisosCubit, AvisosEstado>(
      builder: (context, estado) {
        final cubit = context.read<AvisosCubit>();
        final p = estado.preferencias;
        if (estado.cargando) return const _Cargando();
        if (estado.error &&
            estado.aviso != null &&
            p == const PreferenciasAviso()) {
          return EstadoErrorMarketplace(
            titulo: l10n.proveedorNegociacionPudimosCargarTusAvisos,
            detalle: estado.aviso,
            onReintentar: cubit.cargar,
          );
        }
        return ListView(
          padding: PaginaPerfilCampo.relleno,
          children: [
            Text(
              l10n.proveedorNegociacionEligeQueQuieresEnterarte,
              style: EscalaPaginaCampo.cuerpo(context),
            ),
            const SizedBox(height: PaginaPerfilCampo.separacion),
            if (estado.aviso != null) ...[
              Semantics(
                liveRegion: true,
                child: AvisoMarketplace(
                  mensaje: estado.aviso!,
                  tono: TonoAviso.alerta,
                ),
              ),
              const SizedBox(height: PaginaPerfilCampo.separacion),
            ],
            GrupoFilasCampo(
              filas: [
                _Interruptor(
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
            const SizedBox(height: PaginaPerfilCampo.separacion),
            GrupoFilasCampo(
              titulo: l10n.trabajoNotificacionesTuTrabajo,
              filas: [
                _Interruptor(
                  icono: Icons.handshake_outlined,
                  titulo: l10n.proveedorNegociacionOfertasContraofertas,
                  detalle: l10n.proveedorNegociacionCuandoClienteRespondeOferta,
                  valor: p.ofertas,
                  alCambiar: (v) => cubit.cambiar(p.copiarCon(ofertas: v)),
                ),
                _Interruptor(
                  icono: Icons.chat_bubble_outline_rounded,
                  titulo: l10n.proveedorNegociacionMensajes,
                  detalle: l10n.proveedorNegociacionCuandoClienteEscribeChat,
                  valor: p.mensajes,
                  alCambiar: (v) => cubit.cambiar(p.copiarCon(mensajes: v)),
                ),
                _Interruptor(
                  icono: Icons.star_outline_rounded,
                  titulo: l10n.proveedorNegociacionCalificaciones,
                  detalle: l10n.proveedorNegociacionCuandoClienteCalifica,
                  valor: p.calificaciones,
                  alCambiar: (v) =>
                      cubit.cambiar(p.copiarCon(calificaciones: v)),
                ),
              ],
            ),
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

class _Cargando extends StatelessWidget {
  const _Cargando();

  @override
  Widget build(BuildContext context) => const SingleChildScrollView(
    // No se desplaza: solo evita el desborde cuando el texto crece y el
    // esqueleto, de la forma real de la página, ya no cabe en la pantalla.
    physics: NeverScrollableScrollPhysics(),
    padding: PaginaPerfilCampo.relleno,
    child: EsqueletoColumnaCampo(
      separacion: PaginaPerfilCampo.separacion,
      hijos: [
        EsqueletoGrupoFilasCampo(filas: 1, conTitulo: false),
        EsqueletoGrupoFilasCampo(filas: 2),
        EsqueletoGrupoFilasCampo(filas: 3),
      ],
    ),
  );
}

/// Regiones y hectáreas mínimas de las solicitudes nuevas que le llegan.
class _Filtros extends StatelessWidget {
  const _Filtros({required this.preferencias});

  final PreferenciasAviso preferencias;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final cubit = context.read<AvisosCubit>();
    final p = preferencias;
    return TarjetaPaginaCampo(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Semantics(
            header: true,
            child: Text(
              l10n.trabajoNotificacionesFiltros,
              style: EscalaPaginaCampo.rotuloGrupo(context),
            ),
          ),
          const SizedBox(height: EspaciadoCampo.m),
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
class _Interruptor extends StatelessWidget {
  const _Interruptor({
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
