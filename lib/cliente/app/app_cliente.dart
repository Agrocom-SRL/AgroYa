import 'dart:async';

import 'package:agroya/nucleo/notificaciones/data/almacenes_locales.dart';
import 'package:agroya/nucleo/notificaciones/domain/canales_del_aviso.dart';
import 'package:flutter/material.dart';
import 'package:agroya/nucleo/preferencias/preferencias_de_app.dart';
import 'package:agroya/nucleo/cuenta/estado/domain/estado_cuenta.dart';
import 'package:agroya/nucleo/cuenta/estado/presentation/estado_cuenta_cubit.dart';
import 'package:agroya/nucleo/cuenta/estado/presentation/estado_cuenta_pantalla.dart';
import 'package:agroya/nucleo/cuenta/estado/presentation/hoja_cuenta_en_revision.dart';
import 'package:agroya/nucleo/envivo/domain/puente_socket.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:agroya/l10n/app_localizations.dart';
import 'package:agroya/nucleo/conectividad/data/conectividad_falsa.dart';
import 'package:agroya/nucleo/conectividad/domain/conectividad_servicio.dart';
import 'package:agroya/nucleo/conectividad/presentation/con_banner_de_red.dart';
import 'package:agroya/nucleo/flavor.dart';
import 'package:agroya/cliente/en_vivo/presentation/alertas_cliente_cubit.dart';
import 'package:agroya/cliente/en_vivo/presentation/alertas_cliente_host.dart';
import 'package:agroya/cliente/ofertas/domain/ofertas_repositorio.dart';
import 'package:agroya/cliente/calificar/presentation/calificar_pantalla.dart';
import 'package:agroya/cliente/solicitudes/domain/solicitudes_repositorio.dart';
import 'package:agroya/nucleo/notificaciones/data/sonido_de_aviso_audio.dart';
import 'package:agroya/nucleo/notificaciones/domain/aviso.dart';
import 'package:agroya/nucleo/notificaciones/domain/avisos_de_la_cuenta.dart';
import 'package:agroya/nucleo/notificaciones/domain/bus_de_cambios.dart';
import 'package:agroya/nucleo/notificaciones/domain/por_calificar.dart';
import 'package:agroya/nucleo/notificaciones/domain/revisor_avisos.dart';
import 'package:agroya/nucleo/notificaciones/presentation/proveedor_bus_de_cambios.dart';
import 'package:agroya/nucleo/notificaciones/presentation/escucha_toques_notificacion.dart';
import 'package:agroya/nucleo/notificaciones/push/registro_push.dart';
import 'package:agroya/nucleo/ui/paleta_campo.dart';
import 'package:agroya/nucleo/version/presentation/compuerta_version.dart';
import 'package:agroya/nucleo/version/presentation/version_cubit.dart';
import 'package:agroya/nucleo/ui/componentes/componentes_campo.dart';
import 'package:agroya/nucleo/ui/tema_visual/tema_visual_app.dart';
import 'package:agroya/nucleo/ui/tema_visual/tema_visual_cubit.dart';
import 'package:agroya/cliente/acceso/domain/acceso_repositorio.dart';
import 'package:agroya/nucleo/auth/acceso/presentation/arranque_cubit.dart';
import 'package:agroya/nucleo/auth/acceso/presentation/puerta_acceso.dart';
import 'package:agroya/cliente/di/dependencias_cliente.dart';
import 'package:agroya/cliente/inicio/domain/inicio_cliente_repositorio.dart';
import 'package:agroya/cliente/inicio/presentation/inicio_cliente_cubit.dart';
import 'package:agroya/cliente/inicio/presentation/abrir_bandeja_avisos.dart';
import 'package:agroya/cliente/inicio/presentation/inicio_cliente_pantalla.dart';
import 'package:agroya/cliente/solicitar/presentation/solicitar_pantalla.dart';
import 'package:agroya/cliente/solicitudes/domain/solicitud.dart';
import 'package:agroya/cliente/solicitudes/presentation/abrir_solicitud.dart';
import 'package:agroya/cliente/solicitudes/presentation/historial_pantalla.dart';
import 'package:agroya/cliente/solicitudes/presentation/solicitud_detalle_pantalla.dart';
import 'package:agroya/cliente/cuenta/domain/cuenta_repositorio.dart'
    show EstadoCuentaCliente;
import 'package:agroya/cliente/cuenta/presentation/cuenta_pantalla.dart';
import 'package:agroya/nucleo/marketplace/dominio/dominio.dart' show Lote;
import 'package:agroya/cliente/propiedades/presentation/propiedad_detalle_pantalla.dart';
import 'package:agroya/cliente/propiedades/presentation/propiedades_pantalla.dart';

/// App del flavor cliente. Arranca en claro mientras la
/// persona no elija otro tema en su perfil (sistema visual, §2); la elección
/// se guarda en [almacenTema].
class AppCliente extends StatelessWidget {
  const AppCliente({
    required this.dependencias,
    this.almacenTema,
    this.version,
    super.key,
  });

  /// Versión mínima y recomendada (ADR 0099); nulo en demo y pruebas.
  final VersionCubit? version;

  final DependenciasCliente dependencias;

  /// Dónde se guarda el tema elegido; por defecto `shared_preferences`.
  final AlmacenTemaVisual? almacenTema;

  @override
  Widget build(BuildContext context) {
    return TemaVisualApp(
      predeterminado: ModoVisualCampo.claro,
      flavor: Flavor.cliente,
      almacen: almacenTema,
      construir: (context, tema) => MaterialApp(
        title: 'AgroYa',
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
          child: CompuertaVersion(
            cubit: version,
            rol: RolApp.cliente,
            child: ProveedorBusDeCambios(
              crearPuente: dependencias.crearPuenteSocket,
              child: dependencias.proveer(child: child!),
            ),
          ),
        ),
        // La puerta común decide entre splash, presentación, acceso,
        // registro y navegación (ADR 0060, fases 1b y 1c).
        home: PuertaAcceso<SesionCliente>(
          acceso: dependencias.acceso,
          nota: dependencias.notaAcceso,
          sesionExpirada: dependencias.sesionExpirada,
          dentro: (context, sesion) => ShellCliente(
            conectividad: dependencias.conectividad,
            alCerrarSesion: context
                .read<ArranqueCubit<SesionCliente>>()
                .cerrarSesion,
          ),
        ),
      ),
    );
  }
}

/// Navegación raíz del cliente: Inicio, Propiedades, Solicitudes y Perfil. Barra
/// inferior en teléfono y riel lateral en iPad (`NavegacionAdaptativaCampo`).
/// «Publicar lote» no es un destino: es la acción principal del inicio y abre
/// el flujo sobre la navegación.
class ShellCliente extends StatefulWidget {
  const ShellCliente({this.conectividad, this.alCerrarSesion, super.key});

  /// Estado de la red para el banner «Sin señal»; sin él, siempre hay red.
  final ConectividadServicio? conectividad;

  /// Cierra la sesión desde el perfil. Sin él, el perfil no ofrece la
  /// acción.
  final VoidCallback? alCerrarSesion;

  @override
  State<ShellCliente> createState() => _ShellClienteState();
}

class _ShellClienteState extends State<ShellCliente> {
  int _indice = 0;
  late final ConectividadServicio _conectividad =
      widget.conectividad ?? ConectividadFalsa();

  // El cubit del inicio vive con la navegación: volver a la pestaña Inicio
  // no repite la carga.
  late final InicioClienteCubit _inicio = InicioClienteCubit(
    context.read<InicioClienteRepositorio>(),
  )..cargar();

  /// Solo la app real (con presentador de avisos y el puente de la sesión)
  /// revisa avisos al frente; la demo y las pruebas no.
  AlertasClienteCubit? _alertas;
  StreamSubscription<void>? _bandejaCambio;
  PuenteSocket? _socket;

  /// El estado de la cuenta que dicta el servidor; se relee solo cuando la
  /// cuenta cambia (ADR 0041). Sin repositorio (pruebas mínimas) no existe.
  EstadoCuentaCubit? _estadoCuenta;

  @override
  void initState() {
    super.initState();
    // Esta navegación solo existe con sesión: acá se registra el token de
    // push. No bloquea ni falla la entrada.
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
    // Canal en vivo (si hay configuración): avisa cambios por el bus.
    _socket = context.read<PuenteSocket?>();
    final repoCuenta = context.read<EstadoCuentaRepositorio?>();
    if (repoCuenta != null) {
      _estadoCuenta = EstadoCuentaCubit.deLaSesion(
        repoCuenta,
        context.read<BusDeCambios?>(),
      )..cargar();
    }
    unawaited(_socket?.iniciar());
    final avisos = context.read<AvisosDeLaCuenta?>();
    final presentador = avisos?.presentador;
    final puente = context.read<BusDeCambios?>();
    if (avisos == null || presentador == null || puente == null) return;
    // Llegaron avisos nuevos: la campana del inicio relee su insignia.
    _bandejaCambio = puente.bandejaCambio.listen(
      (_) => unawaited(_inicio.actualizar()),
    );
    _alertas = AlertasClienteCubit(
      revisor: RevisorAvisos(
        bandeja: avisos.bandeja,
        presentador: presentador,
        bus: puente,
      ),
      ofertas: context.read<OfertasRepositorio>(),
      solicitudes: context.read<SolicitudesRepositorio>(),
      bus: puente,
    );
  }

  @override
  void dispose() {
    unawaited(_estadoCuenta?.close());
    unawaited(_socket?.detener());
    unawaited(_bandejaCambio?.cancel());
    unawaited(_alertas?.close());
    _inicio.close();
    super.dispose();
  }

  /// Abre el flujo de publicación sobre la navegación. Tras la confirmación,
  /// «Ver mi solicitud» lo cierra y abre el detalle (desde donde se ven las
  /// ofertas) y «Volver al inicio» lo cierra sobre la pestaña Inicio.
  Future<void> _publicarLote({Lote? lote}) async {
    // La cuenta que el servidor todavía no aprobó no publica (ADR 0058):
    // la hoja lo explica y lleva al Estado de cuenta, sin llenar el
    // formulario en vano. El servidor decide (`puede_publicar`); sin dato,
    // deja seguir y el servidor responde `403 cuenta_no_aprobada`.
    final servidor = _estadoCuenta?.state;
    if (servidor != null &&
        servidor.aprobacion != null &&
        !servidor.aprobada &&
        !servidor.puedePublicar) {
      await mostrarHojaCuentaEnRevision(
        context,
        estado: servidor,
        paraOperador: false,
      );
      return;
    }
    final navegador = Navigator.of(context);
    final estado = _inicio.state;
    // Manda lo último que dijo `mis-datos`; el resumen del inicio pudo leerse
    // antes de la aprobación.
    final cuenta = servidor?.aprobada ?? false
        ? EstadoCuentaCliente.aprobado
        : estado is InicioClienteListo
        ? estado.resumen.estadoCuenta
        : EstadoCuentaCliente.aprobado;
    final resultado = await navegador.push<_Publicada>(
      MaterialPageRoute<_Publicada>(
        fullscreenDialog: true,
        builder: (_) =>
            _PublicarLoteRuta(estadoCuenta: cuenta, loteInicial: lote),
      ),
    );
    if (resultado == null || !mounted) return;
    setState(() => _indice = 0);
    unawaited(_inicio.actualizar());
    if (!resultado.verDetalle) return;
    unawaited(
      navegador.push(
        MaterialPageRoute<void>(
          builder: (_) =>
              SolicitudDetallePantalla(solicitudId: resultado.solicitud.id),
        ),
      ),
    );
  }

  /// La vista de una propiedad sobre la navegación. «Publicar solicitud aquí»
  /// abre el flujo de publicar con esa propiedad ya elegida.
  /// Si allí se corrige o cambian sus fotos, el inicio se vuelve a leer.
  Future<void> _verPropiedad(Lote lote) async {
    var cambio = false;
    await Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        builder: (_) => PropiedadDetallePantalla(
          propiedadId: lote.id,
          alPublicar: (p) => _publicarLote(lote: p.lote),
          alActualizada: (_) => cambio = true,
        ),
      ),
    );
    if (cambio && mounted) unawaited(_inicio.actualizar());
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final navegacion = NavegacionAdaptativaCampo(
      destinos: [
        DestinoCampo(
          icono: Icons.home_outlined,
          iconoActivo: Icons.home_rounded,
          etiqueta: t.navInicio,
          // El inicio pinta su propia franja bajo la barra de estado.
          bajoBarraEstado: true,
        ),
        DestinoCampo(
          icono: Icons.location_on_outlined,
          iconoActivo: Icons.location_on_rounded,
          etiqueta: t.navLotes,
          bajoBarraEstado: true,
        ),
        DestinoCampo(
          icono: Icons.list_alt_outlined,
          iconoActivo: Icons.list_alt_rounded,
          etiqueta: t.navSolicitudes,
          // La cabecera verde llega por detrás de la barra de estado.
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
          // Mientras le falte algo para operar, la raíz es el estado de la
          // cuenta (ADR 0060, fase 2).
          0 => PuertaAprobacion(
            cubit: _estadoCuenta,
            child: BlocProvider.value(
              value: _inicio,
              child: InicioClientePantalla(
                alSolicitar: _publicarLote,
                alVerServicios: () => setState(() => _indice = 2),
                alVerLotes: () => setState(() => _indice = 1),
                alVerCampo: _verPropiedad,
                alVerPerfil: () => setState(() => _indice = 3),
                estadoCuenta: _estadoCuenta,
              ),
            ),
          ),
          1 => PropiedadesPantalla(
            alPublicar: (p) => _publicarLote(lote: p.lote),
          ),
          2 => HistorialPantalla(alPublicar: _publicarLote),
          _ => CuentaPantalla(alCerrarSesion: widget.alCerrarSesion),
        },
      ),
    );
    final alertas = _alertas;
    final avisosCuenta = context.read<AvisosDeLaCuenta?>();
    return EscuchaToquesNotificacion(
      control: avisosCuenta?.control,
      fuentePush: avisosCuenta?.fuentePush,
      bus: context.read<BusDeCambios?>(),
      sonido: avisosCuenta == null
          ? null
          : SonidoDeAvisoSegunCanales(
              SonidoDeAvisoAudio(),
              CanalesDelAvisoLocal(),
            ),
      alTocar: (destino) => abrirDestinoDeNotificacion(context, destino),
      child: alertas == null
          ? navegacion
          : AlertasClienteHost(
              cubit: alertas,
              alVerAviso: _abrirAviso,
              alCalificar: _calificarTrabajo,
              child: navegacion,
            ),
    );
  }

  /// «Calificar» del aviso: la página de calificar de ese trabajo.
  void _calificarTrabajo(PorCalificar aviso) {
    unawaited(abrirCalificarPorId(context, '${aviso.solicitudId}'));
  }

  /// Abre lo que dice el estado de la solicitud del aviso en vivo (no su
  /// tipo): negociación, trabajo o detalle; un mensaje nuevo, el chat.
  void _abrirAviso(Aviso aviso) {
    unawaited(
      abrirSolicitudPorEstado(
        context,
        aviso.recursoId,
        estado: aviso.estado,
        mensaje: aviso.tipo == 'mensaje_nuevo',
      ),
    );
  }
}

/// Lo que devuelve el flujo de publicar: la solicitud y si la persona pidió
/// verla («Ver mi solicitud») o volver al inicio.
typedef _Publicada = ({Solicitud solicitud, bool verDetalle});

/// El flujo de publicar como pantalla propia. La cabecera (con la flecha que
/// cierra el flujo) y la confirmación a pantalla completa las pone el flujo.
class _PublicarLoteRuta extends StatelessWidget {
  const _PublicarLoteRuta({required this.estadoCuenta, this.loteInicial});

  final EstadoCuentaCliente estadoCuenta;

  /// La propiedad con la que se abre el flujo, si se viene de su vista.
  final Lote? loteInicial;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SolicitarPantalla(
        estadoCuenta: estadoCuenta,
        loteInicial: loteInicial,
        alSolicitado: (solicitud) => Navigator.of(
          context,
        ).pop<_Publicada>((solicitud: solicitud, verDetalle: true)),
        alVolverAlInicio: (solicitud) => Navigator.of(
          context,
        ).pop<_Publicada>((solicitud: solicitud, verDetalle: false)),
      ),
    );
  }
}
