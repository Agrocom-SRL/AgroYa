import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../l10n/app_localizations.dart';
import '../../../nucleo/marketplace/dominio/dominio.dart' show Lote;
import '../../../nucleo/marketplace/ui/marketplace_ui.dart';

import 'package:agroya/cliente/inicio/presentation/abrir_bandeja_avisos.dart';

import '../../../nucleo/ui/componentes/componentes_campo.dart';
import '../../../nucleo/ui/imagenes_campo.dart';
import '../../../nucleo/ui/paleta_campo.dart';
import '../../../nucleo/ui/tema_campo.dart';
import '../../../nucleo/ui/tipografia_campo.dart';
import '../../../nucleo/ui/tokens_campo.dart';
import '../../calificar/domain/calificacion_repositorio.dart';
import '../../calificar/presentation/calificar_pantalla.dart';
import '../../cuenta/domain/cuenta_repositorio.dart';
import '../../cultivos/presentation/cultivos_pantalla.dart';
import '../../propiedades/presentation/foto_propiedad.dart';
import '../../seguimiento/presentation/seguimiento_pantalla.dart';
import '../../solicitudes/domain/solicitud.dart';
import '../../solicitudes/presentation/solicitud_detalle_pantalla.dart';
import 'package:agroya/cliente/verificacion/presentation/boton_verificar_identidad.dart';
import 'package:agroya/nucleo/verificacion/presentation/verificacion_pantalla.dart';
import '../../../nucleo/cuenta/estado/domain/estado_cuenta.dart';
import '../../../nucleo/cuenta/estado/presentation/aviso_cuenta_en_espera.dart';
import '../../../nucleo/cuenta/estado/presentation/estado_cuenta_cubit.dart';
import '../domain/inicio_cliente_repositorio.dart';
import '../domain/reglas_inicio_cliente.dart';
import 'inicio_cliente_cubit.dart';

/// Inicio del cliente (diseño 1b, fotográfico): saludo con la campana y el
/// avatar, la tarjeta con foto de la solicitud destacada (la que está en
/// ejecución o, si no hay, la activa más relevante), el carrusel «Mis
/// campos» con las propiedades, cuatro accesos con su contador, «Recientes»
/// con las últimas solicitudes terminadas y, anclada al pie, la acción
/// principal «Publicar solicitud». Lee el `InicioClienteCubit` que provee la
/// navegación principal. Pinta su propia franja bajo la barra de estado.
///
/// Los accesos llevan a destinos que ya existen (pestañas y páginas): no los
/// duplican. La acción principal sigue a la vista mientras carga o si falla
/// la carga; con la cuenta sin aprobar queda bloqueada con un aviso (lo
/// decide el servidor, que responde `403 cuenta_no_aprobada`).
class InicioClientePantalla extends StatelessWidget {
  const InicioClientePantalla({
    required this.alSolicitar,
    this.alVerServicios,
    this.alVerLotes,
    this.alVerCampo,
    this.alVerPerfil,
    this.estadoCuenta,
    super.key,
  });

  final VoidCallback alSolicitar;

  /// Lo que el servidor dice de la cuenta (en espera, documentos); nulo en
  /// pruebas mínimas.
  final EstadoCuentaCubit? estadoCuenta;

  /// Abre la pestaña de perfil (toque en el avatar).
  final VoidCallback? alVerPerfil;

  /// Abre la pestaña de solicitudes.
  final VoidCallback? alVerServicios;

  /// Abre la pestaña de propiedades.
  final VoidCallback? alVerLotes;

  /// Abre la vista de una propiedad de «Mis campos».
  final ValueChanged<Lote>? alVerCampo;

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<InicioClienteCubit>();
    return BlocBuilder<InicioClienteCubit, InicioClienteEstado>(
      builder: (context, estado) {
        final cuerpo = switch (estado) {
          InicioClienteCargando() => const _Cargando(key: ValueKey('carga')),
          InicioClienteFallido(:final sinConexion) => _Fallo(
            key: const ValueKey('fallo'),
            sinConexion: sinConexion,
            alReintentar: cubit.cargar,
          ),
          InicioClienteListo(:final resumen) => RefreshIndicator(
            key: const ValueKey('listo'),
            color: context.paleta.acentoTexto,
            backgroundColor: context.paleta.superficieElevada,
            onRefresh: cubit.actualizar,
            child: _Contenido(
              resumen: resumen,
              alVerServicios: alVerServicios,
              alVerLotes: alVerLotes,
              alVerCampo: alVerCampo,
              alVerPerfil: alVerPerfil,
            ),
          ),
        };
        final cuenta = switch (estado) {
          InicioClienteListo(:final resumen) => resumen.estadoCuenta,
          _ => EstadoCuentaCliente.aprobado,
        };
        return Column(
          children: [
            const _FranjaBarraEstado(),
            Expanded(
              // El esqueleto se funde con el contenido: el cambio no es un
              // salto. La franja ya ocupó la zona de la barra de estado.
              child: MediaQuery.removePadding(
                context: context,
                removeTop: true,
                child: AnimatedSwitcher(
                  duration: MovimientoCampo.duracion(
                    context,
                    MovimientoCampo.media,
                  ),
                  switchInCurve: MovimientoCampo.entrada,
                  switchOutCurve: MovimientoCampo.salida,
                  layoutBuilder: (actual, anteriores) => Stack(
                    fit: StackFit.expand,
                    children: [...anteriores, ?actual],
                  ),
                  child: cuerpo,
                ),
              ),
            ),
            if (estadoCuenta == null)
              _Pie(
                cuenta: cuenta,
                alSolicitar: alSolicitar,
                alVerPerfil: alVerPerfil,
              )
            else
              BlocBuilder<EstadoCuentaCubit, EstadoCuenta>(
                bloc: estadoCuenta,
                builder: (context, servidor) => _Pie(
                  cuenta: cuenta,
                  servidor: servidor,
                  alVolver: estadoCuenta!.cargar,
                  alSolicitar: alSolicitar,
                  alVerPerfil: alVerPerfil,
                ),
              ),
          ],
        );
      },
    );
  }
}

/// La zona de la barra de estado (hora, batería), con el fondo de la
/// pantalla: al desplazar, el contenido pasa por debajo sin mezclarse con
/// la hora. Fija los íconos del sistema en el tono que contrasta con el
/// fondo (oscuros en el tema claro), sin heredar los claros que deja una
/// cabecera verde de otra pestaña. En tableta la zona segura ya la resolvió
/// la navegación y la franja mide 0.
class _FranjaBarraEstado extends StatelessWidget {
  const _FranjaBarraEstado();

  @override
  Widget build(BuildContext context) {
    final paleta = context.paleta;
    // La franja ya pinta el fondo: la barra queda transparente. Un color
    // opaco aquí lo heredaban las páginas siguientes en Android < 15 y
    // tapaba su cabecera verde.
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: BarrasSistemaCampo.estilo(paleta.brillo),
      child: ColoredBox(
        color: paleta.fondo,
        child: SizedBox(
          width: double.infinity,
          height: MediaQuery.paddingOf(context).top,
        ),
      ),
    );
  }
}

/// Margen del contenido: 20 a los lados en teléfono, 24 en tableta.
EdgeInsets _margen(double ancho) {
  final lado = ancho >= 600 ? EspaciadoCampo.xl : EspaciadoCampo.margenCliente;
  return EdgeInsets.fromLTRB(lado, EspaciadoCampo.l, lado, EspaciadoCampo.l);
}

/// La acción principal, anclada al final del contenido. Con la cuenta sin
/// aprobar, un aviso dice por qué no se puede publicar y el botón queda
/// bloqueado. Con la cuenta rechazada el aviso lleva una salida al perfil:
/// el cliente todavía no tiene una pantalla de verificación propia y el
/// perfil es lo más cercano a su cuenta.
class _Pie extends StatelessWidget {
  const _Pie({
    required this.cuenta,
    required this.alSolicitar,
    this.alVerPerfil,
    this.servidor = EstadoCuenta.sinDato,
    this.alVolver,
  });

  /// Lo que dicta el servidor en `permisos` (cuenta en espera, ADR 0041).
  final EstadoCuenta servidor;
  final VoidCallback? alVolver;

  final EstadoCuentaCliente cuenta;
  final VoidCallback alSolicitar;
  final VoidCallback? alVerPerfil;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final aviso = switch (cuenta) {
      EstadoCuentaCliente.aprobado => null,
      EstadoCuentaCliente.pendiente => l10n.inicioCuentaPendiente,
      EstadoCuentaCliente.rechazado => l10n.inicioCuentaRechazada,
      EstadoCuentaCliente.suspendido => l10n.inicioCuentaSuspendida,
    };
    // La cuenta aprobada pero en espera o con documentos por subir: el aviso
    // lleva el acceso directo a subirlos. La cuenta sin aprobar ya tiene el
    // suyo (arriba) y no se repite.
    final avisoEspera = aviso == null && servidor.conAviso;
    final bloqueada = !cuenta.aprobada || !servidor.puedePublicar;
    return LayoutBuilder(
      builder: (context, c) {
        final margen = _margen(c.maxWidth);
        return Padding(
          padding: EdgeInsets.fromLTRB(
            margen.left,
            EspaciadoCampo.s,
            margen.right,
            EspaciadoCampo.m,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (avisoEspera) ...[
                AvisoCuentaEnEspera(
                  estado: servidor,
                  paraOperador: false,
                  accion: servidor.faltanDocumentos
                      ? _AccesoSubirDocumentos(alVolver: alVolver)
                      : null,
                ),
                if (servidor.enEspera)
                  Padding(
                    padding: const EdgeInsets.only(top: EspaciadoCampo.s),
                    child: Text(
                      l10n.cuentaEsperaPublicarMotivo,
                      key: const Key('inicio-publicar-bloqueado-motivo'),
                      style: TipografiaCampo.etiquetaCampo,
                    ),
                  ),
                const SizedBox(height: EspaciadoCampo.s),
              ],
              if (aviso != null) ...[
                AvisoMarketplace(
                  key: const ValueKey('inicio-aviso-cuenta'),
                  mensaje: aviso,
                  tono: TonoAviso.alerta,
                  icono: Icons.verified_user_outlined,
                ),
                // La verificación de identidad es la salida de una cuenta sin
                // aprobar; sin ella (pruebas, demos mínimas) queda el perfil.
                if (cuenta.puedeVerificar &&
                    BotonVerificarIdentidad.disponible(context))
                  const BotonVerificarIdentidad()
                else if (cuenta == EstadoCuentaCliente.rechazado &&
                    alVerPerfil != null)
                  Align(
                    alignment: AlignmentDirectional.centerStart,
                    child: TextButton(
                      key: const Key('inicio-aviso-cuenta-perfil'),
                      onPressed: alVerPerfil,
                      style: TextButton.styleFrom(
                        foregroundColor: context.paleta.acentoTexto,
                        minimumSize: const Size(
                          ObjetivoTactilCampo.minimo,
                          ObjetivoTactilCampo.minimo,
                        ),
                        textStyle: TipografiaCampo.etiquetaCampo,
                      ),
                      child: Text(l10n.inicioCuentaIrAPerfil),
                    ),
                  ),
                const SizedBox(height: EspaciadoCampo.s),
              ],
              BotonPrimarioCampo(
                key: const Key('inicio-solicitar'),
                texto: l10n.inicioPublicarSolicitud,
                icono: Icons.add_rounded,
                anchoCompleto: true,
                onPressed: bloqueada ? null : alSolicitar,
              ),
            ],
          ),
        );
      },
    );
  }
}

class _Contenido extends StatelessWidget {
  const _Contenido({
    required this.resumen,
    required this.alVerServicios,
    required this.alVerLotes,
    required this.alVerCampo,
    required this.alVerPerfil,
  });

  final ResumenInicio resumen;
  final VoidCallback? alVerPerfil;
  final VoidCallback? alVerServicios;
  final VoidCallback? alVerLotes;
  final ValueChanged<Lote>? alVerCampo;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return LayoutBuilder(
      builder: (context, c) {
        final margen = _margen(c.maxWidth);
        // Cada sección lleva el margen lateral; el carrusel de «Mis campos»
        // no, para que sus tarjetas lleguen al borde al desplazarlo.
        Widget conMargen(Widget hijo) => Padding(
          padding: EdgeInsets.only(left: margen.left, right: margen.right),
          child: hijo,
        );
        return SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: EdgeInsets.only(top: margen.top, bottom: margen.bottom),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              conMargen(_Saludo(resumen: resumen, alVerPerfil: alVerPerfil)),
              const SizedBox(height: EspaciadoCampo.l),
              conMargen(_TarjetaDestacada(solicitud: resumen.destacada)),
              if (resumen.misCampos.isNotEmpty) ...[
                const SizedBox(height: EspaciadoCampo.bloque),
                _MisCampos(
                  resumen: resumen,
                  margen: margen.left,
                  alVerLotes: alVerLotes,
                  alVerCampo: alVerCampo,
                ),
              ],
              const SizedBox(height: EspaciadoCampo.bloque),
              conMargen(
                _Accesos(
                  accesos: [
                    AccesoRapidoCampo(
                      key: const Key('inicio-acceso-propiedades'),
                      icono: Icons.location_on_outlined,
                      etiqueta: l10n.menuMisPropiedades,
                      onTap: alVerLotes,
                    ),
                    AccesoRapidoCampo(
                      key: const Key('inicio-acceso-servicios'),
                      icono: Icons.list_alt_outlined,
                      etiqueta: l10n.menuMisServicios,
                      contador: resumen.activas,
                      onTap: alVerServicios,
                    ),
                    AccesoRapidoCampo(
                      key: const Key('inicio-acceso-calificaciones'),
                      icono: Icons.star_outline_rounded,
                      etiqueta: l10n.menuMisCalificaciones,
                      contador: resumen.porCalificar.length,
                      // Calificar pide una respuesta: el contador en ámbar.
                      tonoContador: TonoContador.aviso,
                      onTap: () => _abrirCalificaciones(context),
                    ),
                    AccesoRapidoCampo(
                      key: const Key('inicio-acceso-cultivos'),
                      icono: Icons.eco_outlined,
                      etiqueta: l10n.menuMisCultivos,
                      onTap: () => Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          builder: (_) => const CultivosPantalla(),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              if (resumen.recientes.isNotEmpty) ...[
                const SizedBox(height: EspaciadoCampo.bloque),
                conMargen(
                  _Recientes(
                    solicitudes: resumen.recientes,
                    alVerServicios: alVerServicios,
                  ),
                ),
              ],
            ],
          ),
        );
      },
    );
  }

  /// «Mis calificaciones»: las que recibió el cliente.
  static Future<void> _abrirCalificaciones(BuildContext context) async {
    final navegador = Navigator.of(context);
    final CalificacionRepositorio repo;
    try {
      repo = context.read<CalificacionRepositorio>();
    } on ProviderNotFoundException {
      return;
    }
    final resumen = await repo.recibidas();
    unawaited(
      navegador.push(
        MaterialPageRoute<void>(
          builder: (_) => CalificacionesPantalla(
            resumen: resumen,
            cargarPagina: (pagina) => repo.recibidas(pagina: pagina),
          ),
        ),
      ),
    );
  }
}

/// El avatar a la izquierda (lleva al perfil), «Buenos días» y «Hola, Hugo»
/// (el nombre en el verde de marca) a continuación y, a la derecha, la
/// campana con el contador ámbar de no leídas. Es el mismo componente que
/// el mapa del operador.
class _Saludo extends StatelessWidget {
  const _Saludo({required this.resumen, this.alVerPerfil});

  final ResumenInicio resumen;
  final VoidCallback? alVerPerfil;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final nombre = resumen.nombre;
    return SaludoConAvatarCampo(
      key: const Key('inicio-saludo'),
      franja: resumen.franja,
      nombre: nombre,
      colapsaConTextoGrande: false,
      avatar: AvatarCuenta(
        key: const Key('inicio-avatar'),
        cuentaId: resumen.cuentaId,
        iniciales: nombre.isEmpty ? '?' : nombre[0].toUpperCase(),
        etiqueta: l10n.inicioPerfil,
        alTocar: alVerPerfil,
      ),
      accion: BotonIconoContadorCampo(
        key: const Key('inicio-notificaciones'),
        icono: Icons.notifications_none_rounded,
        etiqueta: l10n.inicioNotificacionesAcceso,
        contador: resumen.notificacionesSinLeer,
        onPressed: () => unawaited(abrirBandejaDeAvisos(context)),
      ),
    );
  }
}

/// La tarjeta con foto: el contrato en ejecución; si no hay,
/// la activa más relevante; si no hay ninguna, orienta hacia la primera.
class _TarjetaDestacada extends StatelessWidget {
  const _TarjetaDestacada({required this.solicitud});

  final Solicitud? solicitud;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final s = solicitud;
    if (s == null) {
      return TarjetaFotoProgresoCampo(
        key: const Key('inicio-destacada'),
        foto: ImagenesCampo.dronMontana,
        titulo: l10n.inicioTienesSolicitudesCurso,
        descripcion: l10n.inicioTocaPublicarLoteMarca,
      );
    }
    final titulo = '${s.cultivo} · ${s.lote.nombre}';
    final contrato = s.estado == EstadoSolicitud.enEjecucion;
    final pastilla = ChipEstadoMarketplace(
      etiqueta: s.estado.etiqueta,
      tono: TonoEstado.sobreFoto,
      icono: _iconoDe(s.estado),
    );
    return TarjetaFotoProgresoCampo(
      key: const Key('inicio-destacada'),
      foto: ImagenesCampo.dronMontana,
      pastilla: pastilla,
      titulo: titulo,
      detalle: l10n.inicioDetalleSolicitud(
        FormatoMarketplace.hectareas(s.hectareas),
        FormatoMarketplace.bs(s.precioHaVigente),
      ),
      accion: contrato ? l10n.inicioVerContrato : l10n.inicioVerSolicitud,
      onAccion: () => Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => contrato
              ? SeguimientoPantalla(solicitudId: s.id)
              : SolicitudDetallePantalla(solicitudId: s.id),
        ),
      ),
    );
  }

  static IconData _iconoDe(EstadoSolicitud e) => switch (e) {
    EstadoSolicitud.enEjecucion => Icons.flight_rounded,
    EstadoSolicitud.conOfertas => Icons.local_offer_rounded,
    EstadoSolicitud.abierta => Icons.travel_explore_rounded,
    EstadoSolicitud.adjudicada => Icons.how_to_reg_rounded,
    EstadoSolicitud.finalizada => Icons.task_alt_rounded,
    EstadoSolicitud.enReclamo => Icons.gavel_rounded,
    _ => Icons.info_outline_rounded,
  };
}

/// «Mis campos»: título con el resumen de propiedades y hectáreas, y un
/// carrusel horizontal con las propiedades de actividad más reciente (hasta
/// `ReglasInicioCliente.maximoCampos`) y, al final, la casilla «Ver todas».
///
/// Las tarjetas tienen ancho fijo para que la siguiente asome cortada; el
/// carrusel lleva el margen de la pantalla por dentro, así la primera
/// tarjeta alinea con el contenido y al desplazar llegan al borde. Se
/// detiene tarjeta por tarjeta con la física de la plataforma. Cada tarjeta
/// y la casilla abren la pestaña Propiedades (el mismo destino que el
/// acceso «Mis propiedades»): el inicio no duplica la lista.
class _MisCampos extends StatelessWidget {
  const _MisCampos({
    required this.resumen,
    required this.margen,
    required this.alVerLotes,
    required this.alVerCampo,
  });

  final ResumenInicio resumen;

  /// Margen lateral de la pantalla.
  final double margen;
  final VoidCallback? alVerLotes;
  final ValueChanged<Lote>? alVerCampo;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final paleta = context.paleta;
    final total = resumen.hectareasTotales;
    const ancho = TarjetaMiniaturaFotoCampo.anchoEnCarrusel;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: EdgeInsets.symmetric(horizontal: margen),
          child: Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: EspaciadoCampo.s,
            children: [
              Semantics(
                header: true,
                child: Text(
                  l10n.inicioMisCampos,
                  style: TipografiaCampo.tituloSeccion.copyWith(
                    color: paleta.texto,
                  ),
                ),
              ),
              if (total != null)
                Text(
                  l10n.inicioResumenCampos(
                    resumen.propiedades,
                    FormatoMarketplace.hectareas(total),
                  ),
                  style: TipografiaCampo.metadato.copyWith(
                    color: paleta.textoSecundario,
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(height: EspaciadoCampo.rejilla),
        Semantics(
          container: true,
          explicitChildNodes: true,
          label: l10n.inicioMisCamposLista(resumen.propiedades),
          child: SingleChildScrollView(
            key: const Key('inicio-campos-carrusel'),
            scrollDirection: Axis.horizontal,
            padding: EdgeInsets.symmetric(horizontal: margen),
            physics: const _FisicaPorTarjeta(ancho + EspaciadoCampo.rejilla),
            child: IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  for (final lote in resumen.misCampos) ...[
                    SizedBox(
                      width: ancho,
                      child: TarjetaMiniaturaFotoCampo(
                        key: ValueKey('inicio-campo-${lote.id}'),
                        foto: fotoDePropiedad(lote),
                        fotoRespaldo: ImagenesCampo.cultivoGenerico,
                        titulo: lote.nombre,
                        dato: FormatoMarketplace.hectareas(lote.hectareas),
                        onTap: alVerCampo == null
                            ? alVerLotes
                            : () => alVerCampo!(lote),
                      ),
                    ),
                    const SizedBox(width: EspaciadoCampo.rejilla),
                  ],
                  SizedBox(
                    width: ancho,
                    child: _VerTodasCampos(alVerLotes: alVerLotes),
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}

/// Última casilla del carrusel, del alto de las tarjetas: «Ver todas»
/// abre la pestaña Propiedades.
class _VerTodasCampos extends StatelessWidget {
  const _VerTodasCampos({required this.alVerLotes});

  final VoidCallback? alVerLotes;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final paleta = context.paleta;
    return Semantics(
      button: true,
      label: l10n.inicioVerTodasPropiedades,
      excludeSemantics: true,
      child: PresionableCampo(
        key: const Key('inicio-campos-ver-todas'),
        onTap: alVerLotes,
        borde: context.bordeTarjetaCompacta,
        child: Padding(
          padding: const EdgeInsets.all(EspaciadoCampo.m),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                width: AccesoRapidoCampo.ladoIcono,
                height: AccesoRapidoCampo.ladoIcono,
                decoration: BoxDecoration(
                  color: paleta.acentoContenedor,
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  Icons.arrow_forward_rounded,
                  size: 20,
                  color: paleta.sobreAcentoContenedor,
                ),
              ),
              const SizedBox(height: EspaciadoCampo.s),
              Text(
                l10n.inicioVerTodas,
                textAlign: TextAlign.center,
                style: TipografiaCampo.etiquetaCampo.copyWith(
                  color: paleta.acentoTexto,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Se detiene en el borde de una tarjeta: al soltar, el carrusel va a la
/// tarjeta más cercana (o a la siguiente, según la velocidad del gesto),
/// como `PageScrollPhysics` pero con el paso de una tarjeta y su
/// separación. El rebote y la fricción son los de la plataforma
/// (`Scrollable` le aplica la física del sistema como padre).
class _FisicaPorTarjeta extends ScrollPhysics {
  const _FisicaPorTarjeta(this.paso, {super.parent});

  final double paso;

  @override
  _FisicaPorTarjeta applyTo(ScrollPhysics? ancestor) =>
      _FisicaPorTarjeta(paso, parent: buildParent(ancestor));

  double _destino(ScrollMetrics posicion, double velocidad) {
    var indice = posicion.pixels / paso;
    if (velocidad < -toleranceFor(posicion).velocity) {
      indice -= 0.5;
    } else if (velocidad > toleranceFor(posicion).velocity) {
      indice += 0.5;
    }
    return (indice.roundToDouble() * paso).clamp(
      posicion.minScrollExtent,
      posicion.maxScrollExtent,
    );
  }

  @override
  Simulation? createBallisticSimulation(
    ScrollMetrics position,
    double velocity,
  ) {
    if ((velocity <= 0 && position.pixels <= position.minScrollExtent) ||
        (velocity >= 0 && position.pixels >= position.maxScrollExtent)) {
      return super.createBallisticSimulation(position, velocity);
    }
    final destino = _destino(position, velocity);
    final tolerancia = toleranceFor(position);
    if ((destino - position.pixels).abs() < tolerancia.distance) return null;
    return ScrollSpringSimulation(
      spring,
      position.pixels,
      destino,
      velocity,
      tolerance: tolerancia,
    );
  }

  @override
  bool get allowImplicitScrolling => false;
}

/// «Recientes»: las últimas solicitudes terminadas (hasta tres), con la
/// fecha, las hectáreas y la calificación si la hay. Cada fila abre el
/// detalle de la solicitud; «Ver todas» lleva a la pestaña Solicitudes. Sin
/// solicitudes terminadas la sección no aparece.
class _Recientes extends StatelessWidget {
  const _Recientes({required this.solicitudes, required this.alVerServicios});

  final List<Solicitud> solicitudes;
  final VoidCallback? alVerServicios;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final paleta = context.paleta;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: Semantics(
                header: true,
                child: Text(
                  l10n.inicioRecientes,
                  style: TipografiaCampo.tituloSeccion.copyWith(
                    color: paleta.texto,
                  ),
                ),
              ),
            ),
            if (alVerServicios != null)
              Semantics(
                button: true,
                label: l10n.inicioVerTodasSolicitudes,
                excludeSemantics: true,
                child: TextButton(
                  key: const Key('inicio-recientes-ver-todas'),
                  onPressed: alVerServicios,
                  style: TextButton.styleFrom(
                    foregroundColor: paleta.acentoTexto,
                    minimumSize: const Size(
                      ObjetivoTactilCampo.minimo,
                      ObjetivoTactilCampo.minimo,
                    ),
                    textStyle: TipografiaCampo.etiquetaCampo,
                  ),
                  child: Text(l10n.inicioVerTodas),
                ),
              ),
          ],
        ),
        const SizedBox(height: EspaciadoCampo.s),
        for (final (i, s) in solicitudes.indexed) ...[
          if (i > 0) const SizedBox(height: EspaciadoCampo.rejilla),
          _FilaReciente(solicitud: s),
        ],
      ],
    );
  }
}

/// Fila de una solicitud terminada: nombre de la propiedad 14/700, «9 nov ·
/// 210 ha» mono 13 en el tono secundario, la estrella con la calificación
/// si la hay y el chevron. Las hectáreas son las ejecutadas si el servidor
/// las informa; si no, las solicitadas.
class _FilaReciente extends StatelessWidget {
  const _FilaReciente({required this.solicitud});

  final Solicitud solicitud;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final paleta = context.paleta;
    final s = solicitud;
    final nombre = s.lote.nombre;
    final detalle = l10n.inicioRecienteDetalle(
      FormatoMarketplace.fechaCorta(ReglasInicioCliente.fechaReciente(s)),
      FormatoMarketplace.hectareas(s.hectareas),
    );
    final puntaje = s.puntajeDelCliente;
    return Semantics(
      button: true,
      label: puntaje == null
          ? l10n.inicioRecienteSemantica(nombre, detalle)
          : l10n.inicioRecienteCalificada(nombre, detalle, puntaje),
      excludeSemantics: true,
      child: PresionableCampo(
        key: ValueKey('inicio-reciente-${s.id}'),
        // Tocar la fila abre el trabajo terminado sin saltar a calificar.
        onTap: () => Navigator.of(context).push(
          MaterialPageRoute<void>(
            builder: (_) => s.calificacion.puedeCalificar
                ? SeguimientoPantalla(
                    solicitudId: s.id,
                    calificacionOfrecida: true,
                  )
                : SolicitudDetallePantalla(solicitudId: s.id),
          ),
        ),
        borde: context.bordeTarjetaCompacta,
        child: ConstrainedBox(
          constraints: const BoxConstraints(
            minHeight: ObjetivoTactilCampo.minimo,
          ),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(
              EspaciadoCampo.l,
              EspaciadoCampo.m,
              EspaciadoCampo.m,
              EspaciadoCampo.m,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            nombre,
                            style: TipografiaCampo.tituloTarjeta.copyWith(
                              color: paleta.texto,
                            ),
                          ),
                          Text(
                            detalle,
                            style: TipografiaCampo.cifraSecundaria.copyWith(
                              color: paleta.textoSecundario,
                            ),
                          ),
                        ],
                      ),
                    ),
                    if (puntaje != null) ...[
                      const SizedBox(width: EspaciadoCampo.s),
                      const EstrellaCampo(tamano: 18),
                      const SizedBox(width: EspaciadoCampo.xs),
                      Text(
                        '$puntaje',
                        style: TipografiaCampo.cifraSecundaria.copyWith(
                          fontWeight: FontWeight.w700,
                          color: paleta.texto,
                        ),
                      ),
                    ],
                    const SizedBox(width: EspaciadoCampo.xs),
                    Icon(
                      Icons.chevron_right_rounded,
                      color: paleta.textoSecundario,
                    ),
                  ],
                ),
                if (s.calificacion.puedeCalificar &&
                    !s.calificacion.yaCalifico) ...[
                  const SizedBox(height: EspaciadoCampo.m),
                  BotonPrimarioCampo(
                    key: const ValueKey('tarjeta-calificar'),
                    texto: l10n.inicioCalificar,
                    anchoCompleto: true,
                    onPressed: () => _calificar(context),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }

  /// Abre la página de calificar y, al volver, relee el inicio.
  Future<void> _calificar(BuildContext context) async {
    final cubit = context.read<InicioClienteCubit>();
    await abrirCalificar(context, solicitud);
    if (!cubit.isClosed) unawaited(cubit.actualizar());
  }
}

/// Rejilla de 2 × 2 con separación de 10; cada fila iguala el alto de sus
/// dos accesos. Ícono y etiqueta van en fila mientras cada palabra quepa
/// junto al ícono; si no (texto muy grande), la etiqueta se apila.
class _Accesos extends StatelessWidget {
  const _Accesos({required this.accesos});

  final List<AccesoRapidoCampo> accesos;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, c) {
        final apilado = !AccesoRapidoCampo.cabenEnFila(
          context,
          (c.maxWidth - EspaciadoCampo.rejilla) / 2,
          [for (final a in accesos) a.etiqueta],
        );
        return _rejilla([
          for (final a in accesos)
            AccesoRapidoCampo(
              key: a.key,
              icono: a.icono,
              etiqueta: a.etiqueta,
              contador: a.contador,
              tonoContador: a.tonoContador,
              onTap: a.onTap,
              apilado: apilado,
            ),
        ]);
      },
    );
  }

  Widget _rejilla(List<Widget> accesos) {
    return Column(
      children: [
        for (var i = 0; i < accesos.length; i += 2) ...[
          if (i > 0) const SizedBox(height: EspaciadoCampo.rejilla),
          IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(child: accesos[i]),
                const SizedBox(width: EspaciadoCampo.rejilla),
                Expanded(
                  child: i + 1 < accesos.length
                      ? accesos[i + 1]
                      : const SizedBox.shrink(),
                ),
              ],
            ),
          ),
        ],
      ],
    );
  }
}

/// Esqueleto con la forma del inicio (saludo, tarjeta con foto, «Mis
/// campos» y accesos) y el texto «Cargando tus solicitudes…». Sin brillo con
/// «reducir movimiento» (`EsqueletoCampo`).
class _Cargando extends StatelessWidget {
  const _Cargando({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final paleta = context.paleta;
    // Las tarjetas de «Mis campos» con su ancho de carrusel: la tercera
    // asoma cortada, como en el contenido.
    Widget fila() => SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      physics: const NeverScrollableScrollPhysics(),
      child: Row(
        children: [
          for (var i = 0; i < 3; i++) ...[
            if (i > 0) const SizedBox(width: EspaciadoCampo.rejilla),
            const EsqueletoCampo(
              ancho: TarjetaMiniaturaFotoCampo.anchoEnCarrusel,
              alto: EsqueletoMedidasCampo.altoMiniaturaFoto,
              radio: RadioCampo.cuadro,
            ),
          ],
        ],
      ),
    );
    Widget par() => Row(
      children: [
        const Expanded(
          child: EsqueletoCampo(
            alto: EsqueletoMedidasCampo.altoAccesoRapido,
            radio: RadioCampo.cuadro,
          ),
        ),
        const SizedBox(width: EspaciadoCampo.rejilla),
        const Expanded(
          child: EsqueletoCampo(
            alto: EsqueletoMedidasCampo.altoAccesoRapido,
            radio: RadioCampo.cuadro,
          ),
        ),
      ],
    );
    return LayoutBuilder(
      builder: (context, c) => SingleChildScrollView(
        physics: const NeverScrollableScrollPhysics(),
        padding: _margen(c.maxWidth),
        child: Semantics(
          label: l10n.inicioCargandoSolicitudes,
          liveRegion: true,
          excludeSemantics: true,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        EsqueletoCampo(
                          ancho: EsqueletoMedidasCampo.anchoLineaChica,
                          alto: EsqueletoMedidasCampo.altoLineaChica,
                        ),
                        SizedBox(height: EspaciadoCampo.s),
                        EsqueletoCampo(
                          ancho: EsqueletoMedidasCampo.anchoLineaTitulo,
                          alto: EsqueletoMedidasCampo.altoLineaTitulo,
                        ),
                      ],
                    ),
                  ),
                  EsqueletoCampo(
                    ancho: ObjetivoTactilCampo.minimo,
                    alto: ObjetivoTactilCampo.minimo,
                    radio: RadioCampo.capsula,
                  ),
                  SizedBox(width: EspaciadoCampo.rejilla),
                  EsqueletoCampo(
                    ancho: ObjetivoTactilCampo.minimo,
                    alto: ObjetivoTactilCampo.minimo,
                    radio: RadioCampo.capsula,
                  ),
                ],
              ),
              const SizedBox(height: EspaciadoCampo.l),
              const EsqueletoCampo(
                alto: TarjetaFotoProgresoCampo.altoPredeterminado,
                radio: RadioCampo.cuadro,
              ),
              const SizedBox(height: EspaciadoCampo.s),
              Text(
                l10n.inicioCargandoSolicitudes,
                style: TipografiaCampo.ayuda.copyWith(
                  color: paleta.textoSecundario,
                ),
              ),
              const SizedBox(height: EspaciadoCampo.l),
              fila(),
              const SizedBox(height: EspaciadoCampo.bloque),
              par(),
              const SizedBox(height: EspaciadoCampo.rejilla),
              par(),
            ],
          ),
        ),
      ),
    );
  }
}

/// Error al cargar el inicio, con salida: reintentar. Sin red lo dice y
/// recuerda que publicar también la necesita.
class _Fallo extends StatelessWidget {
  const _Fallo({
    required this.sinConexion,
    required this.alReintentar,
    super.key,
  });

  final bool sinConexion;
  final VoidCallback alReintentar;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return LayoutBuilder(
      builder: (context, c) => SingleChildScrollView(
        padding: _margen(c.maxWidth),
        child: ConstrainedBox(
          constraints: BoxConstraints(
            minHeight: c.maxHeight - _margen(c.maxWidth).vertical,
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              EstadoVacioMarketplace(
                icono: sinConexion
                    ? Icons.wifi_off_rounded
                    : Icons.error_outline_rounded,
                ilustracion: sinConexion
                    ? IlustracionCampo.sinRed
                    : IlustracionCampo.error,
                titulo: sinConexion
                    ? l10n.inicioSinConexion
                    : l10n.inicioPudimosCargarInicio,
                detalle: sinConexion
                    ? l10n.inicioRevisaSenalIntentaNuevo
                    : l10n.inicioIntentaNuevoMomento,
              ),
              BotonSecundarioCampo(
                key: const Key('inicio-reintentar'),
                texto: l10n.inicioReintentar,
                icono: Icons.refresh_rounded,
                onPressed: alReintentar,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// «Subir documentos»: abre la verificación de identidad del cliente y, al
/// volver, relee el estado de la cuenta.
class _AccesoSubirDocumentos extends StatelessWidget {
  const _AccesoSubirDocumentos({this.alVolver});

  final VoidCallback? alVolver;

  @override
  Widget build(BuildContext context) {
    if (!BotonVerificarIdentidad.disponible(context)) {
      return const SizedBox.shrink();
    }
    final l10n = AppLocalizations.of(context);
    return Align(
      alignment: AlignmentDirectional.centerStart,
      child: TextButton(
        key: const Key('inicio-subir-documentos'),
        onPressed: () => abrirVerificacion(context, alVolver: alVolver),
        style: TextButton.styleFrom(
          foregroundColor: context.paleta.acentoTexto,
          minimumSize: const Size(
            ObjetivoTactilCampo.minimo,
            ObjetivoTactilCampo.minimo,
          ),
          textStyle: TipografiaCampo.etiquetaCampo,
        ),
        child: Text(l10n.cuentaDocumentosSubir),
      ),
    );
  }
}
