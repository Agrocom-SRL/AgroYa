import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:agroya/l10n/app_localizations.dart';
import 'package:agroya/nucleo/auth/bloqueo_biometrico.dart';
import 'package:agroya/nucleo/conectividad/data/conectividad_falsa.dart';
import 'package:agroya/nucleo/conectividad/domain/conectividad_servicio.dart';
import 'package:agroya/nucleo/conectividad/presentation/con_banner_de_red.dart';
import 'package:agroya/operador/acceso/presentation/acceso_cubit.dart';
import 'package:agroya/operador/cuenta/presentation/estado_cuenta_pantalla.dart';
import 'package:agroya/operador/dron/presentation/drones_pantalla.dart';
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
        builder: (context, child) => dependencias.proveer(child: child!),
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
    this.bloqueo,
    this.conCuenta = false,
    super.key,
  });

  /// App real: el mapa solo se abre a un proveedor aprobado, y el perfil
  /// ofrece documentos y disponibilidad (ADR 0024). La demo no lo usa.
  final bool conCuenta;

  /// Si está, el perfil ofrece activar el desbloqueo con huella o rostro.
  final BloqueoBiometrico? bloqueo;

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
      final acceso = context.read<AccesoCubit>().state;
      return acceso is AccesoDentro && acceso.sesion.rol == 'operador';
    } on ProviderNotFoundException {
      // Sin puerta de acceso (la demo), el titular de la demo gestiona.
      return false;
    }
  }

  /// El mapa; el avatar del saludo abre la pestaña del perfil.
  Widget _mapa() =>
      MapaSolicitudesPantalla(alVerPerfil: () => setState(() => _indice = 3));

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    return NavegacionAdaptativaCampo(
      destinos: [
        DestinoCampo(
          icono: Icons.map_outlined,
          iconoActivo: Icons.map_rounded,
          etiqueta: t.navMapa,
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
          0 => widget.conCuenta ? PuertaAprobacion(child: _mapa()) : _mapa(),
          1 => MisOfertasPantalla(
            alIrAlMapa: () => setState(() => _indice = 0),
          ),
          2 => ContratosPantalla(alIrAlMapa: () => setState(() => _indice = 0)),
          _ => PerfilPantalla(
            onVerDrones: _verDrones,
            alSalir: widget.alSalir,
            bloqueo: widget.bloqueo,
            conCuenta: widget.conCuenta,
          ),
        },
      ),
    );
  }
}
