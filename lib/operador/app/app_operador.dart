import 'dart:async';

import 'package:agroya/nucleo/notificaciones/data/almacenes_locales.dart';
import 'package:agroya/nucleo/notificaciones/domain/canales_del_aviso.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:agroya/nucleo/preferencias/preferencias_de_app.dart';
import 'package:agroya/nucleo/ui/tema_visual/tema_visual_cubit.dart';
import 'package:agroya/l10n/app_localizations.dart';
import 'package:agroya/nucleo/conectividad/data/conectividad_falsa.dart';
import 'package:agroya/nucleo/conectividad/domain/conectividad_servicio.dart';
import 'package:agroya/nucleo/conectividad/presentation/con_banner_de_red.dart';
import 'package:agroya/nucleo/notificaciones/data/sonido_de_aviso_audio.dart';
import 'package:agroya/operador/alarma/data/plataforma_de_alarma_real.dart';
import 'package:agroya/operador/alarma/domain/permisos_de_alarma.dart';
import 'package:agroya/operador/alarma/presentation/aviso_permisos_alarma.dart';
import 'package:agroya/nucleo/notificaciones/domain/aviso.dart';
import 'package:agroya/nucleo/notificaciones/notificador_local.dart';
import 'package:agroya/nucleo/notificaciones/presentation/escucha_toques_notificacion.dart';
import 'package:agroya/nucleo/notificaciones/presentation/proveedor_bus_de_cambios.dart';
import 'package:agroya/nucleo/notificaciones/push/registro_push.dart';
import 'package:agroya/nucleo/cuenta/estado/domain/estado_cuenta.dart';
import 'package:agroya/nucleo/cuenta/estado/presentation/estado_cuenta_cubit.dart';
import 'package:agroya/nucleo/cuenta/estado/presentation/estado_cuenta_pantalla.dart';
import 'package:agroya/operador/negociacion/data/sonido_alerta_audio.dart';
import 'package:agroya/operador/cuenta/domain/cuenta_proveedor.dart';
import 'package:agroya/operador/negociacion/di/dependencias_negociacion.dart';
import 'package:agroya/operador/negociacion/domain/avisador_solicitudes.dart';
import 'package:agroya/operador/negociacion/domain/negociacion_repositorios.dart';
import 'package:agroya/nucleo/envivo/domain/puente_socket.dart';
import 'package:agroya/nucleo/notificaciones/domain/bus_de_cambios.dart';
import 'package:agroya/operador/negociacion/presentation/alertas_en_vivo_cubit.dart';
import 'package:agroya/operador/negociacion/presentation/alertas_en_vivo_host.dart';
import 'package:agroya/operador/negociacion/presentation/enrutador_operador.dart';
import 'package:agroya/nucleo/auth/acceso/presentation/arranque_cubit.dart';
import 'package:agroya/operador/acceso/domain/acceso_proveedor.dart';
import 'package:agroya/operador/dron/presentation/drones_pantalla.dart';
import 'package:agroya/nucleo/notificaciones/domain/por_calificar.dart';
import 'package:agroya/operador/calificar_cliente/presentation/calificar_cliente_pantalla.dart';
import 'package:agroya/operador/contratos/domain/contrato.dart';
import 'package:agroya/operador/contratos/presentation/contratos_pantalla.dart';
import 'package:agroya/operador/negociacion/presentation/mapa_solicitudes_pantalla.dart';
import 'package:agroya/operador/negociacion/presentation/mis_ofertas_pantalla.dart';
import 'package:agroya/operador/perfil/presentation/perfil_pantalla.dart';
import 'package:agroya/nucleo/ui/componentes/componentes_campo.dart';
import 'package:agroya/nucleo/ui/paleta_campo.dart';
import 'package:agroya/nucleo/ui/tema_visual/tema_visual_app.dart';
import 'package:agroya/operador/di/dependencias_operador.dart';

/// Superficie del marketplace del flavor operador con datos ficticios
/// (`MODO_DEMO`, ADR 0010). Tema modo campo (alto contraste, objetivos de
/// 56 px). La misma [ShellOperador] la monta la app real (`AppOperador`) con los
/// repositorios de red.
class AppOperadorDemo extends StatefulWidget {
  const AppOperadorDemo({required this.dependencias, super.key});

  final DependenciasOperador dependencias;

  @override
  State<AppOperadorDemo> createState() => _AppOperadorDemoState();
}

class _AppOperadorDemoState extends State<AppOperadorDemo> {
  final _navegador = GlobalKey<NavigatorState>();

  DependenciasOperador get dependencias => widget.dependencias;

  /// La demo no tiene sesión: «Cerrar sesión» vuelve al inicio con un shell
  /// nuevo, para poder ver el flujo.
  void _reiniciar() {
    _navegador.currentState?.pushAndRemoveUntil(
      MaterialPageRoute<void>(builder: (_) => _shell()),
      (_) => false,
    );
  }

  Widget _shell() => ShellOperador(
    conectividad: dependencias.conectividad,
    alSalir: _reiniciar,
  );

  @override
  Widget build(BuildContext context) {
    return TemaVisualApp(
      predeterminado: ModoVisualCampo.claro,
      construir: (context, tema) => MaterialApp(
        navigatorKey: _navegador,
        title: 'AgroYa Operador',
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        locale: const Locale('es'),
        debugShowCheckedModeBanner: false,
        theme: tema.claro,
        darkTheme: tema.oscuro,
        themeMode: tema.modo,
        // Los repositorios van por encima del `Navigator`: las rutas que se
        // apilan (detalle, seguimiento) los heredan.
        builder: (context, child) => BarrasSistemaCampo(
          child: ProveedorBusDeCambios(
            child: dependencias.proveer(child: child!),
          ),
        ),
        home: _shell(),
      ),
    );
  }
}

/// Navegación del operador: el mapa de solicitudes abiertas, sus ofertas, sus
/// servicios adjudicados y el perfil (que lleva el dron y los documentos).
class ShellOperador extends StatefulWidget {
  const ShellOperador({
    this.conectividad,
    this.alSalir,
    this.conCuenta = false,
    super.key,
  });

  /// App real: el mapa solo se abre a un proveedor aprobado, y el perfil
  /// ofrece documentos y disponibilidad (ADR 0024). La demo no lo usa.
  final bool conCuenta;

  /// Estado de la red para el banner «Sin señal»; sin él, siempre hay red.
  final ConectividadServicio? conectividad;

  /// Cierra la sesión. En la demo reinicia el recorrido.
  final VoidCallback? alSalir;

  @override
  State<ShellOperador> createState() => _ShellOperadorState();
}

class _ShellOperadorState extends State<ShellOperador> {
  int _indice = 0;
  late final ConectividadServicio _conectividad =
      widget.conectividad ?? ConectividadFalsa();

  /// Lo que une las pantallas abiertas con el revisor en primer plano. Lo
  /// provee la app por encima del `Navigator` (las pantallas apiladas lo
  /// necesitan); sin él (pruebas), el shell lleva uno propio.
  BusDeCambios? _propio;
  late final BusDeCambios _puente;
  late final EnrutadorOperador _enrutador = EnrutadorOperador(
    contexto: () => context,
    irAPestana: (i) {
      if (mounted) setState(() => _indice = i);
    },
    abrirDrones: _verDrones,
  );

  /// Solo la app real con cuenta revisa solicitudes y avisos al frente.
  AlertasEnVivoCubit? _alertas;
  ControlNotificaciones? _control;
  PuenteSocket? _socket;

  /// El estado de la cuenta que dicta el servidor; se relee solo
  /// cuando la cuenta cambia y al volver a primer plano (ADR 0041).
  EstadoCuentaCubit? _estadoCuenta;

  @override
  void initState() {
    super.initState();
    _puente = context.read<BusDeCambios?>() ?? (_propio = BusDeCambios());
    final negociacion = context.read<DependenciasNegociacion?>();
    final notificador = negociacion?.notificador;
    _control = notificador is ControlNotificaciones
        ? notificador as ControlNotificaciones
        : null;
    // Canal en vivo (si hay configuración): avisa cambios por el bus.
    _socket = context.read<PuenteSocket?>();
    unawaited(_socket?.iniciar());
    final repoCuenta = context.read<EstadoCuentaRepositorio?>();
    if (repoCuenta != null) {
      _estadoCuenta = EstadoCuentaCubit.deLaSesion(repoCuenta, _puente)
        ..cargar();
    }
    if (!widget.conCuenta) return;
    // Con sesión se registra el token de push. No bloquea ni falla la
    // entrada.
    unawaited(context.read<RegistroPush?>()?.alIniciarSesion());
    // El tema de la cuenta en el servidor manda sobre el del teléfono.
    final preferenciasApp = context.read<PreferenciasDeAppRepositorio?>();
    if (preferenciasApp != null) {
      unawaited(
        context.read<TemaVisualCubit?>()?.sincronizarCon(preferenciasApp),
      );
      // Igual los canales del aviso (sonido y vibración): el servidor manda y
      // el teléfono guarda la copia con la que presenta los avisos.
      unawaited(
        CanalesDelAvisoDeCuenta(
          local: CanalesDelAvisoLocal(),
          servidor: preferenciasApp,
        ).sincronizar(),
      );
    }
    final bandeja = context.read<BandejaRepositorio>();
    _alertas = AlertasEnVivoCubit(
      cuenta: context.read<CuentaProveedorRepositorio>(),
      preferencias: context.read<AvisosRepositorio>(),
      mercado: context.read<MercadoRepositorio>(),
      bandeja: bandeja,
      vistas: SolicitudesVistasLocal(
        null,
        'operador_alarma_solicitudes_vistas',
      ),
      puente: _puente,
      contratos: context.read<ContratosRepositorio?>(),
      presentador: negociacion?.presentador,
      notificador: notificador,
      control: _control,
      sonido: SonidoAlertaAudio(),
    );
  }

  @override
  void dispose() {
    unawaited(_estadoCuenta?.close());
    unawaited(_socket?.detener());
    unawaited(_alertas?.close());
    _propio?.cerrar();
    super.dispose();
  }

  /// «Calificar» del aviso: la página de calificar al cliente de ese trabajo.
  void _calificarTrabajo(PorCalificar aviso) {
    unawaited(
      Navigator.of(context).push<void>(
        MaterialPageRoute<void>(
          builder: (_) =>
              CalificarClientePantalla(solicitudId: aviso.solicitudId),
        ),
      ),
    );
  }

  void _verDrones() {
    // «Mis drones» es una página del perfil: trae su propia cabecera.
    // El operador de un proveedor ve los drones de su equipo en solo lectura:
    // quien gestiona es el titular (`rol` `proveedor`).
    final soloLectura = _esOperadorDeProveedor();
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => DronesPantalla(soloLectura: soloLectura),
      ),
    );
  }

  bool _esOperadorDeProveedor() {
    try {
      final arranque = context.read<ArranqueCubit<SesionProveedor>>().state;
      return arranque.etapa == EtapaArranque.dentro &&
          arranque.sesion?.rol == 'operador';
    } on ProviderNotFoundException {
      // Sin puerta de acceso (la demo), el titular de la demo gestiona.
      return false;
    }
  }

  /// Solicitudes, la página de inicio: el mapa es solo el medio; el avatar
  /// del saludo abre la pestaña del perfil.
  Widget _mapa({Widget? avisoAlarma}) => MapaSolicitudesPantalla(
    avisoAlarma: avisoAlarma,
    alVerPerfil: () => setState(() => _indice = 3),
    estadoCuenta: _estadoCuenta,
  );

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final navegacion = NavegacionAdaptativaCampo(
      destinos: [
        DestinoCampo(
          icono: Icons.map_outlined,
          iconoActivo: Icons.map_rounded,
          etiqueta: t.navSolicitudes,
          // El mapa llega a sangre por detrás de la barra de estado.
          bajoBarraEstado: true,
        ),
        DestinoCampo(
          icono: Icons.handshake_outlined,
          iconoActivo: Icons.handshake_rounded,
          etiqueta: t.navOfertas,
          bajoBarraEstado: true,
        ),
        DestinoCampo(
          icono: Icons.flight_takeoff_outlined,
          iconoActivo: Icons.flight_takeoff_rounded,
          etiqueta: t.navServicios,
          bajoBarraEstado: true,
        ),
        DestinoCampo(
          icono: Icons.person_outline_rounded,
          iconoActivo: Icons.person_rounded,
          etiqueta: t.navPerfil,
          bajoBarraEstado: true,
        ),
      ],
      indice: _indice,
      onSeleccionar: (i) => setState(() => _indice = i),
      cuerpo: ConBannerDeRed(
        servicio: _conectividad,
        child: switch (_indice) {
          // La cuenta en revisión sin pendientes ya ve el mapa (ADR 0058); el
          // aviso de permisos solo lo ve la aprobada, que recibe solicitudes.
          0 =>
            widget.conCuenta
                ? PuertaAprobacion(
                    cubit: _estadoCuenta,
                    siAprobada: (_) => _mapa(
                      avisoAlarma: AvisoPermisosAlarma(
                        evaluador: EvaluadorDePermisosDeAlarma(
                          PlataformaDeAlarmaReal(),
                        ),
                      ),
                    ),
                    child: _mapa(),
                  )
                : _mapa(),
          1 => MisOfertasPantalla(
            alIrAlMapa: () => setState(() => _indice = 0),
            estadoCuenta: _estadoCuenta,
          ),
          2 => ContratosPantalla(alIrAlMapa: () => setState(() => _indice = 0)),
          _ => PerfilPantalla(
            onVerDrones: _verDrones,
            alVerSolicitudes: () => setState(() => _indice = 0),
            alSalir: widget.alSalir,
            conCuenta: widget.conCuenta,
          ),
        },
      ),
    );
    final alertas = _alertas;
    return RepositoryProvider<BusDeCambios>.value(
      value: _puente,
      child: RepositoryProvider<EnrutadorOperador>.value(
        value: _enrutador,
        child: EscuchaToquesNotificacion(
          control: _control,
          fuentePush: context.read<DependenciasNegociacion?>()?.fuentePush,
          bus: _puente,
          sonido: widget.conCuenta
              ? SonidoDeAvisoSegunCanales(
                  SonidoDeAvisoAudio(),
                  CanalesDelAvisoLocal(),
                )
              : null,
          alTocar: (d) => unawaited(_enrutador.abrir(d)),
          child: alertas == null
              ? navegacion
              : AlertasEnVivoHost(
                  cubit: alertas,
                  alVerSolicitud: (s) =>
                      unawaited(_enrutador.abrirSolicitud(s)),
                  alVerLista: () => setState(() => _indice = 0),
                  alVerAviso: (Aviso a) => unawaited(_enrutador.abrirAviso(a)),
                  alCalificar: _calificarTrabajo,
                  child: navegacion,
                ),
        ),
      ),
    );
  }
}
