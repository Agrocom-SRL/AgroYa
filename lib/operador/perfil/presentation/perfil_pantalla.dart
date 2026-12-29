import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:agroya/l10n/app_localizations.dart';
import 'package:agroya/nucleo/contactos/presentation/fila_contactos_perfil.dart';
import 'package:agroya/nucleo/cuenta/mis_datos/domain/mis_datos_repositorio.dart';
import 'package:agroya/nucleo/cuenta/mis_datos/presentation/mis_datos_pantalla.dart';
import 'package:agroya/nucleo/cuenta/presentation/secciones_cuenta_perfil.dart';
import 'package:agroya/nucleo/ui/ajustes/menu_configuracion_campo.dart';
import 'package:agroya/nucleo/ui/componentes/componentes_campo.dart';
import 'package:agroya/nucleo/ui/imagenes_campo.dart';
import 'package:agroya/nucleo/ui/tokens_campo.dart';
import 'package:agroya/nucleo/marketplace/dominio/dominio.dart';
import 'package:agroya/nucleo/marketplace/foto_perfil/presentation/foto_perfil_widgets.dart';
import 'package:agroya/nucleo/marketplace/ui/marketplace_ui.dart';
import 'package:agroya/operador/cuenta/presentation/disponibilidad_pantalla.dart';
import 'package:agroya/nucleo/verificacion/presentation/verificacion_pantalla.dart';
import 'package:agroya/nucleo/notificaciones/preferencias/preferencias_avisos_pantalla.dart';
import 'package:agroya/nucleo/notificaciones/presentation/refresco_por_cuenta.dart';
import 'package:agroya/operador/perfil/domain/perfil_repositorio.dart';
import 'package:agroya/operador/perfil/presentation/actividad_pantalla.dart';
import 'package:agroya/operador/perfil/presentation/perfil_cubit.dart';
import 'package:agroya/operador/perfil/presentation/perfil_estado.dart';

/// Perfil del proveedor (pestaña Perfil): lo propio de la persona, de su
/// cuenta y de su trabajo, cada opción en un solo sitio. Tiene la forma del
/// perfil del cliente (ADR 0029), en los tokens AAA del operador.
///
/// - Cabecera: foto, nombre, tipo, insignia de aprobación (ícono y texto),
///   estrellas (solo lectura) y el menú ⋮ con la configuración de la app
///   ([MenuConfiguracionCampo]); debajo, cambiar la foto.
/// - Aprobación (si no está aprobado) y cifras.
/// - «Estado de tu cuenta»: lo que falta, los documentos y los drones.
/// - «Mi cuenta»: datos personales, teléfono, contraseña y «Verificación y
///   documentos».
/// - «Mi trabajo»: Mis drones, Disponibilidad, Hectáreas y
///   Notificaciones de solicitudes.
/// - «Actividad»: Calificaciones.
/// - «Privacidad y datos» (eliminar la cuenta) y «Cerrar sesión».
///
/// La bandeja de notificaciones vive en la campana del mapa y no se repite
/// aquí.
class PerfilPantalla extends StatelessWidget {
  const PerfilPantalla({
    this.reloj = DateTime.now,
    this.onVerDrones,
    this.alVerSolicitudes,
    this.conAvisos = true,
    this.alSalir,
    this.conCuenta = false,
    super.key,
  });

  final DateTime Function() reloj;

  /// Abre «Mis drones». Sin él la fila no se muestra (el flavor ya los
  /// tiene como destino de la navegación).
  final VoidCallback? onVerDrones;

  /// Lleva a la pestaña Solicitudes desde «Hectáreas» sin trabajos.
  final VoidCallback? alVerSolicitudes;

  /// Muestra la fila «Notificaciones de solicitudes» (solo con negociación).
  final bool conAvisos;

  /// Cierra la sesión. Sin él no se ofrecen ni salir ni eliminar la cuenta.
  final VoidCallback? alSalir;

  /// Con cuenta real, «Verificación y documentos» abre la página que sube
  /// lo que falta; sin ella, la de solo lectura con su vigencia.
  final bool conCuenta;

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (context) =>
          PerfilCubit(context.read<PerfilRepositorio>())..cargar(),
      child: Builder(
        builder: (context) => RefrescoPorCuenta(
          alRefrescar: context.read<PerfilCubit>().refrescar,
          child: PerfilVista(
            reloj: reloj,
            onVerDrones: onVerDrones,
            alVerSolicitudes: alVerSolicitudes,
            conAvisos: conAvisos,
            alSalir: alSalir,
            conCuenta: conCuenta,
          ),
        ),
      ),
    );
  }
}

/// El perfil sobre un [PerfilCubit] ya provisto.
class PerfilVista extends StatelessWidget {
  const PerfilVista({
    this.reloj = DateTime.now,
    this.onVerDrones,
    this.alVerSolicitudes,
    this.conAvisos = true,
    this.alSalir,
    this.conCuenta = false,
    super.key,
  });

  final DateTime Function() reloj;
  final VoidCallback? onVerDrones;
  final VoidCallback? alVerSolicitudes;
  final bool conAvisos;
  final VoidCallback? alSalir;
  final bool conCuenta;

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<PerfilCubit, PerfilEstado>(
      builder: (context, estado) {
        return AnimatedSwitcher(
          duration: MovimientoCampo.duracion(context, MovimientoCampo.media),
          switchInCurve: MovimientoCampo.entrada,
          switchOutCurve: MovimientoCampo.salida,
          child: switch (estado) {
            PerfilCargando() => const _Cargando(key: ValueKey('cargando')),
            PerfilError() => EstadoErrorMarketplace(
              key: const ValueKey('error'),
              titulo: AppLocalizations.of(context).perfilProveedorErrorTitulo,
              detalle: AppLocalizations.of(context).perfilProveedorErrorDetalle,
              onReintentar: context.read<PerfilCubit>().cargar,
            ),
            PerfilListo() => _Contenido(
              key: const ValueKey('listo'),
              datos: estado,
              ahora: reloj(),
              onVerDrones: onVerDrones,
              alVerSolicitudes: alVerSolicitudes,
              conAvisos: conAvisos,
              alSalir: alSalir,
              conCuenta: conCuenta,
            ),
          },
        );
      },
    );
  }
}

class _Cargando extends StatelessWidget {
  const _Cargando({super.key});

  @override
  Widget build(BuildContext context) {
    // La forma del perfil: cabecera, cifras y dos grupos de filas.
    return const SingleChildScrollView(
      physics: NeverScrollableScrollPhysics(),
      child: EsqueletoPerfilCuenta(),
    );
  }
}

class _Contenido extends StatelessWidget {
  const _Contenido({
    required this.datos,
    required this.ahora,
    required this.onVerDrones,
    required this.alVerSolicitudes,
    required this.conAvisos,
    required this.alSalir,
    required this.conCuenta,
    super.key,
  });

  final PerfilListo datos;
  final DateTime ahora;
  final VoidCallback? onVerDrones;
  final VoidCallback? alVerSolicitudes;
  final bool conAvisos;
  final VoidCallback? alSalir;
  final bool conCuenta;

  void _abrir(BuildContext context, Widget pantalla) {
    Navigator.of(
      context,
    ).push(MaterialPageRoute<void>(builder: (_) => pantalla));
  }

  /// Cierra «Hectáreas» y muestra la pestaña Solicitudes.
  void _verSolicitudes(BuildContext context) {
    Navigator.of(context).popUntil((r) => r.isFirst);
    alVerSolicitudes?.call();
  }

  /// Sale de la app: antes cierra lo apilado sobre la navegación.
  void _salir(BuildContext context) {
    Navigator.of(context).popUntil((r) => r.isFirst);
    alSalir?.call();
  }

  @override
  Widget build(BuildContext context) {
    final p = datos.proveedor;
    final t = AppLocalizations.of(context);
    final sinCalificaciones = datos.calificaciones.total == 0;
    final promedio = datos.calificaciones.promedio
        .toStringAsFixed(1)
        .replaceAll('.', ',');
    final miCuenta = [
      if (context.read<MisDatosRepositorio?>() != null)
        FilaMisDatosPerfil(
          // Al volver se relee: el nombre pudo cambiar.
          alToque: () async {
            final perfil = context.read<PerfilCubit>();
            await Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) =>
                    MisDatosPantalla(alCerrarSesion: () => _salir(context)),
              ),
            );
            if (!perfil.isClosed) await perfil.refrescar();
          },
        ),
      // Con cuenta real, la página que sube lo que falta para la
      // aprobación (en la demo, con el repositorio de demostración).
      FilaVerificacionPerfil(
        titulo: t.perfilVerificacionDocumentos,
        detalle: t.perfilR3DocumentosDetalle,
        alToque: () => abrirVerificacion(context),
      ),
      ...SeccionesCuentaPerfil.filasMiCuenta(context),
      if (FilaContactosPerfil.disponible(context)) const FilaContactosPerfil(),
    ];
    return FotoPerfilProveedor(
      urlInicial: p.fotoUrl,
      child: CustomScrollView(
        slivers: [
          SliverCabeceraPerfilCampo(
            imagen: ImagenesCampo.perfilOperador,
            alineacionImagen: const Alignment(-0.2, -0.3),
            accion: const MenuConfiguracionCampo(),
            insignia: _InsigniaAprobacion(proveedor: p),
            avatar: AvatarFotoPerfil(
              iniciales: p.iniciales,
              nombre: p.nombre,
              tamano: 88,
            ),
            nombre: p.nombre,
            detalle: p.tipo == TipoProveedor.propioAgrocom
                ? t.perfilProveedorRolOperador
                : '${t.perfilProveedorRolOperador} · ${p.tipo.etiqueta}',
            // Sin calificaciones el operador empieza con 5 estrellas. Solo
            // lectura: las calificaciones se abren desde «Actividad».
            extra: EstrellasPerfilCampo(
              key: const Key('perfil-estrellas'),
              valor: sinCalificaciones ? 5 : p.calificacion,
              total: datos.calificaciones.total,
            ),
          ),
          const SliverToBoxAdapter(
            child: Padding(
              padding: EdgeInsets.symmetric(horizontal: EspaciadoCampo.l),
              child: AccionesFotoPerfil(compacta: true),
            ),
          ),
          SliverPadding(
            padding: EdgeInsets.all(
              EspaciadoCampo.l,
            ).copyWith(bottom: EspaciadoCampo.l + context.insetInferior),
            sliver: SliverList(
              delegate: SliverChildListDelegate(
                EntradaCampo.escalonar([
                  _Aprobacion(proveedor: p),
                  _Metricas(metricas: datos.metricas),
                  if (GrupoEstadoCuentaPerfil.disponible(context)) ...[
                    const SizedBox(height: EspaciadoCampo.xl),
                    const GrupoEstadoCuentaPerfil(),
                  ],
                  const SizedBox(height: EspaciadoCampo.xl),
                  GrupoFilasCampo(titulo: t.perfilR3MiCuenta, filas: miCuenta),
                  const SizedBox(height: EspaciadoCampo.xl),
                  GrupoFilasCampo(
                    titulo: t.perfilGrupoMiTrabajo,
                    filas: [
                      if (onVerDrones != null)
                        FilaAjusteCampo(
                          clave: const Key('perfil-ver-drones'),
                          icono: Icons.flight_rounded,
                          titulo: t.perfilPilMisDrones,
                          detalle: p.drones.length == 1
                              ? t.perfilProveedorDronesUno
                              : t.perfilProveedorDronesVarios(p.drones.length),
                          alToque: onVerDrones,
                        ),
                      FilaAjusteCampo(
                        clave: const Key('perfil-disponibilidad'),
                        icono: Icons.toggle_on_outlined,
                        titulo: t.perfilCuentaDisponibilidad,
                        detalle: t.perfilCuentaDisponibilidadDetalle,
                        alToque: () =>
                            _abrir(context, const DisponibilidadPantalla()),
                      ),
                      FilaAjusteCampo(
                        clave: const Key('perfil-actividad'),
                        icono: Icons.map_outlined,
                        titulo: t.perfilPilActividad,
                        detalle: t.perfilActividadDetalle,
                        alToque: () => _abrir(
                          context,
                          ActividadPantalla(
                            meses: datos.hectareasPorMes,
                            alVerSolicitudes: alVerSolicitudes == null
                                ? null
                                : () => _verSolicitudes(context),
                          ),
                        ),
                      ),
                      if (conAvisos)
                        FilaAjusteCampo(
                          clave: const Key('perfil-avisos-solicitudes'),
                          icono: Icons.notifications_active_outlined,
                          titulo: t.perfilAvisosSolicitudes,
                          detalle: t.perfilPil2AvisosConfigDetalle,
                          alToque: () => _abrir(
                            context,
                            const PreferenciasAvisosPantalla(),
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: EspaciadoCampo.xl),
                  GrupoFilasCampo(
                    titulo: t.perfilGrupoActividad,
                    filas: [
                      FilaCalificacionesPerfil(
                        detalle: sinCalificaciones
                            ? t.perfilProveedorSinCalificaciones
                            : t.perfilPilCalificacionesDetalle(
                                promedio,
                                datos.calificaciones.total,
                              ),
                        alToque: () => _abrir(
                          context,
                          CalificacionesPantalla(
                            resumen: datos.calificaciones,
                            cargarPagina: context
                                .read<PerfilCubit>()
                                .calificacionesDePagina,
                            reloj: () => ahora,
                          ),
                        ),
                      ),
                    ],
                  ),
                  if (alSalir != null) ...[
                    if (GrupoAyudaPerfil.disponible(context)) ...[
                      const SizedBox(height: EspaciadoCampo.xl),
                      const GrupoAyudaPerfil(),
                    ],
                    const SizedBox(height: EspaciadoCampo.xl),
                    const GrupoPrivacidadPerfil(),
                    const SizedBox(height: EspaciadoCampo.xl),
                    BotonCerrarSesionPerfil(alSalir: () => _salir(context)),
                  ],
                ]),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Estado de aprobación del proveedor, con lo que significa para operar.
class _Aprobacion extends StatelessWidget {
  const _Aprobacion({required this.proveedor});

  final Proveedor proveedor;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final (tono, icono, detalle) = switch (proveedor.aprobacion) {
      EstadoAprobacion.aprobado => (
        TonoEstado.exito,
        Icons.verified_rounded,
        l10n.proveedorPerfilEstasHabilitadoParaRecibir,
      ),
      EstadoAprobacion.pendiente => (
        TonoEstado.info,
        Icons.hourglass_top_rounded,
        l10n.proveedorPerfilAdministradorEstaRevisandoTus,
      ),
      EstadoAprobacion.suspendido => (
        TonoEstado.alerta,
        Icons.pause_circle_outline_rounded,
        l10n.proveedorPerfilRecibisOfertasMientrasDure,
      ),
      EstadoAprobacion.rechazado => (
        TonoEstado.error,
        Icons.cancel_outlined,
        l10n.proveedorPerfilSolicitudAproboPodesCorregir,
      ),
    };
    final motivo = proveedor.motivoAprobacion;
    // Aprobado no necesita explicación: su insignia vive en la cabecera.
    if (proveedor.aprobacion == EstadoAprobacion.aprobado) {
      return const SizedBox.shrink(key: Key('perfil-aprobacion'));
    }
    return Padding(
      key: const Key('perfil-aprobacion'),
      padding: const EdgeInsets.only(bottom: EspaciadoCampo.l),
      child: TarjetaPaginaCampo(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            ChipEstadoMarketplace(
              etiqueta: _etiquetaAprobacion(l10n, proveedor.aprobacion),
              tono: tono,
              icono: icono,
            ),
            const SizedBox(height: EspaciadoCampo.s),
            Text(detalle, style: EscalaPaginaCampo.cuerpo(context)),
            if (motivo != null && !proveedor.aprobacion.habilitado) ...[
              const SizedBox(height: EspaciadoCampo.xs),
              Text(
                l10n.proveedorPerfilMotivo(motivo),
                style: EscalaPaginaCampo.secundario(context),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// Insignia de aprobación de la cabecera, con el ícono del estado.
class _InsigniaAprobacion extends StatelessWidget {
  const _InsigniaAprobacion({required this.proveedor});

  final Proveedor proveedor;

  @override
  Widget build(BuildContext context) => InsigniaEstadoPerfil(
    estado: switch (proveedor.aprobacion) {
      EstadoAprobacion.aprobado => EstadoCuentaPerfil.aprobado,
      EstadoAprobacion.pendiente => EstadoCuentaPerfil.pendiente,
      EstadoAprobacion.suspendido => EstadoCuentaPerfil.suspendido,
      EstadoAprobacion.rechazado => EstadoCuentaPerfil.rechazado,
    },
  );
}

class _Metricas extends StatelessWidget {
  const _Metricas({required this.metricas});

  final MetricasProveedor metricas;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return CifrasPerfilCampo(
      cifras: [
        (
          valor: '${metricas.serviciosCompletados}',
          etiqueta: l10n.perfilR3Servicios,
        ),
        (
          valor: FormatoMarketplace.numero(
            metricas.hectareasAtendidas,
            decimales: 0,
          ),
          etiqueta: l10n.perfilR3Hectareas,
        ),
        (
          valor: '${metricas.tasaCancelacion}%',
          etiqueta: l10n.perfilR3Cancelacion,
        ),
      ],
    );
  }
}

/// La misma etiqueta del estado que muestra el perfil del cliente.
String _etiquetaAprobacion(AppLocalizations l10n, EstadoAprobacion e) =>
    switch (e) {
      EstadoAprobacion.aprobado => l10n.perfilEstadoAprobado,
      EstadoAprobacion.pendiente => l10n.perfilEstadoEnRevision,
      EstadoAprobacion.suspendido => l10n.perfilEstadoSuspendido,
      EstadoAprobacion.rechazado => l10n.perfilEstadoRechazado,
    };
