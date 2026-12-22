import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:agroya/l10n/app_localizations.dart';
import 'package:agroya/nucleo/auth/acceso/domain/acceso_repositorio.dart';
import 'package:agroya/nucleo/auth/acceso/presentation/arranque_cubit.dart';
import 'package:agroya/nucleo/auth/acceso/presentation/splash_pantalla.dart';
import 'package:agroya/nucleo/auth/cuenta/domain/cuenta_seguridad.dart';
import 'package:agroya/nucleo/auth/cuenta/presentation/cuenta_en_eliminacion_pantalla.dart';
import 'package:agroya/nucleo/auth/onboarding/onboarding_pantalla.dart';
import 'package:agroya/nucleo/auth/prerregistro_store.dart';
import 'package:agroya/nucleo/auth/presentation/portada_acceso_pantalla.dart';
import 'package:agroya/nucleo/auth/registro/presentation/registro_pantalla.dart';
import 'package:agroya/nucleo/auth/registro/presentation/retomar_registro_pantalla.dart';
import 'package:agroya/nucleo/configuracion_de_app.dart';
import 'package:agroya/nucleo/legal/presentation/compuerta_legal.dart';
import 'package:agroya/nucleo/marketplace/ui/boton_principal_marketplace.dart';
import 'package:agroya/nucleo/ui/componentes/pagina_perfil_campo.dart';
import 'package:agroya/nucleo/ui/tokens_campo.dart';

/// Raíz de las dos apps (ADR 0060, fases 1b y 1c): decide entre la splash,
/// la presentación del primer uso, la portada, el aviso de registro a medias,
/// el ingreso, el registro, la cuenta en eliminación, «Sin señal» y la
/// navegación principal según [ArranqueCubit], y funde una etapa con la
/// siguiente. Con sesión, la app queda detrás de la compuerta legal (y, por
/// encima de toda la app, de la compuerta de versión que pone cada
/// `MaterialApp`).
///
/// Lo que cambia de una app a otra lo lee de [ConfiguracionDeApp] (portada,
/// presentación, registro y distintivo). Al iniciar sesión no queda ninguna
/// pantalla de acceso debajo de [dentro].
class PuertaAcceso<S extends SesionDeAcceso> extends StatefulWidget {
  const PuertaAcceso({
    required this.acceso,
    required this.dentro,
    this.prerregistro = const PrerregistroStore(),
    this.nota,
    this.sesionExpirada,
    this.ahora,
    super.key,
  });

  final AccesoRepositorio<S, Object?> acceso;

  /// Lo que ve una persona con sesión.
  final Widget Function(BuildContext context, S sesion) dentro;

  /// Registro a medias guardado en el teléfono: si hay uno, el acceso
  /// pregunta si se continúa antes de mostrar la portada o la entrada.
  final PrerregistroStore prerregistro;

  final String? nota;

  /// Avisa cuando el servidor rechaza el token: la puerta vuelve al ingreso
  /// con un mensaje que lo explica.
  final Stream<void>? sesionExpirada;

  /// Reloj de las cuentas regresivas del código (pruebas y goldens lo fijan).
  final DateTime Function()? ahora;

  @override
  State<PuertaAcceso<S>> createState() => _PuertaAccesoState<S>();
}

class _PuertaAccesoState<S extends SesionDeAcceso>
    extends State<PuertaAcceso<S>> {
  late final ArranqueCubit<S> _arranque = ArranqueCubit<S>(
    widget.acceso,
    renovarSesion: _renovador(context),
    sesionExpirada: widget.sesionExpirada,
  );

  /// La renovación de la sesión existe solo si la app provee la seguridad de
  /// la cuenta (la demo y algunas pruebas no).
  static RenovadorSesion? _renovador(BuildContext context) {
    try {
      return context.read<CuentaSeguridadRepositorio>().renovarSiCorresponde;
    } on ProviderNotFoundException {
      return null;
    }
  }

  bool _splashLista = false;

  /// El registro está en pantalla.
  bool _registro = false;

  /// La portada («Ingresar» y el alta) se ve una vez por arranque, mientras
  /// no hay sesión (ADR 0047).
  bool _verPortada = true;

  /// Ya se leyó el registro a medias (o falló la lectura).
  bool _prerregistroLeido = false;

  /// Registro a medias por retomar; nulo si no hay o ya se eligió qué hacer.
  Prerregistro? _pendiente;

  bool _editarNombre = false;

  @override
  void initState() {
    super.initState();
    _arranque.resolver();
    _leerPrerregistro();
  }

  @override
  void dispose() {
    _arranque.close();
    super.dispose();
  }

  Future<void> _leerPrerregistro() async {
    Prerregistro? guardado;
    try {
      guardado = await widget.prerregistro.leer();
    } on Object {
      guardado = null; // se trata como «sin registro a medias»
    }
    if (!mounted) return;
    setState(() {
      _prerregistroLeido = true;
      _pendiente = guardado != null && guardado.hayNombre ? guardado : null;
    });
  }

  /// Abre el registro; con [editar], por el nombre guardado.
  void _crearCuenta({bool editar = false}) {
    setState(() {
      _pendiente = null;
      _verPortada = false;
      _editarNombre = editar;
      _registro = true;
    });
  }

  void _volver() => setState(() {
    if (_registro) {
      _registro = false;
      _editarNombre = false;
    } else {
      _verPortada = true;
    }
  });

  Future<void> _noSoyYo() async {
    try {
      await widget.prerregistro.borrar();
    } on Object {
      // Igual se muestra la entrada; el registro nuevo lo sobrescribe.
    }
    if (mounted) setState(() => _pendiente = null);
  }

  void _entrar(S sesion) {
    setState(() {
      _pendiente = null;
      _registro = false;
    });
    _arranque.sesionIniciada(sesion);
  }

  @override
  Widget build(BuildContext context) {
    final configuracion = context.read<ConfiguracionDeApp>();
    return BlocProvider<ArranqueCubit<S>>.value(
      value: _arranque,
      child: BlocConsumer<ArranqueCubit<S>, ArranqueEstado<S>>(
        listenWhen: (antes, ahora) =>
            ahora.sesionVencida && !antes.sesionVencida,
        // Token rechazado en pleno uso: directo a la entrada con el aviso.
        listener: (context, _) => setState(() {
          _registro = false;
          _verPortada = false;
        }),
        builder: (context, estado) {
          // Solo la entrada espera la lectura del registro a medias; con
          // sesión (u onboarding) la app sigue sin esperarla.
          final esperaPrerregistro =
              estado.etapa == EtapaArranque.acceso && !_prerregistroLeido;
          final etapa = _splashLista && !esperaPrerregistro
              ? estado.etapa
              : EtapaArranque.resolviendo;
          // Tras una sesión, cerrarla vuelve a la entrada, no a la portada.
          if (etapa == EtapaArranque.dentro) _verPortada = false;
          final pendiente = _pendiente;
          final (clave, pantalla) = switch (etapa) {
            EtapaArranque.resolviendo => (
              'splash',
              SplashPantalla(
                rol: configuracion.rol,
                alTerminar: () => setState(() => _splashLista = true),
              ),
            ),
            EtapaArranque.sinSenal => (
              'sin-senal',
              _FallaArranque(
                sinSenal: true,
                reintentando: estado.reintentando,
                alReintentar: _arranque.reintentar,
              ),
            ),
            EtapaArranque.error => (
              'error',
              _FallaArranque(
                sinSenal: false,
                reintentando: estado.reintentando,
                alReintentar: _arranque.reintentar,
              ),
            ),
            EtapaArranque.onboarding => (
              'onboarding',
              OnboardingPantalla(
                contenido: configuracion.onboarding,
                marcarVisto: widget.acceso.marcarOnboardingVisto,
                // «Ya tengo cuenta» va directo a la entrada.
                alTerminar: () {
                  setState(() => _verPortada = false);
                  _arranque.onboardingTerminado();
                },
                // «Comenzar» abre el registro.
                alComenzar: () {
                  _arranque.onboardingTerminado();
                  _crearCuenta();
                },
              ),
            ),
            // El alta se cierra sobre la entrada.
            EtapaArranque.acceso when _registro => (
              'registro',
              RegistroPantalla<S>(
                acceso: widget.acceso,
                alEntrar: _entrar,
                alVolver: _volver,
                editarNombre: _editarNombre,
                prerregistro: widget.prerregistro,
                ahora: widget.ahora,
              ),
            ),
            // Registro a medias: se pregunta antes de la portada y la entrada.
            EtapaArranque.acceso when pendiente != null => (
              'retomar',
              RetomarRegistroPantalla(
                nombre: pendiente.nombreCompleto,
                alContinuar: () => _crearCuenta(),
                alEditar: () => _crearCuenta(editar: true),
                alNoSoyYo: _noSoyYo,
              ),
            ),
            // Portada compartida (ADR 0047).
            EtapaArranque.acceso when _verPortada => (
              'portada',
              PortadaAccesoPantalla(
                contenido: configuracion.portada,
                alEntrar: () => setState(() => _verPortada = false),
                alRegistrarse: () => _crearCuenta(),
              ),
            ),
            // Entrada solo con el contacto verificado (ADR 0045, etapa 3).
            // Si el contacto no tiene cuenta, sigue al registro con la misma
            // verificación; vuelve a la portada.
            EtapaArranque.acceso => (
              'entrada',
              RegistroPantalla<S>.entrada(
                acceso: widget.acceso,
                alEntrar: _entrar,
                alCrearCuenta: () => _crearCuenta(),
                alVolver: _volver,
                nota: estado.sesionVencida
                    ? AppLocalizations.of(context).accesoSesionVencioEntraNuevo
                    : widget.nota,
                prerregistro: widget.prerregistro,
                ahora: widget.ahora,
              ),
            ),
            EtapaArranque.enEliminacion => (
              'en-eliminacion',
              CuentaEnEliminacionPantalla(
                alConservada: _arranque.cuentaConservada,
                alCerrarSesion: _arranque.cerrarSesion,
              ),
            ),
            EtapaArranque.dentro => (
              'dentro',
              CompuertaLegal(
                alCerrarSesion: _arranque.cerrarSesion,
                child: widget.dentro(context, estado.sesion as S),
              ),
            ),
          };
          return AnimatedSwitcher(
            duration: MovimientoCampo.duracion(context, MovimientoCampo.lenta),
            switchInCurve: MovimientoCampo.entrada,
            switchOutCurve: MovimientoCampo.salida,
            layoutBuilder: (actual, anteriores) =>
                Stack(fit: StackFit.expand, children: [...anteriores, ?actual]),
            child: KeyedSubtree(key: ValueKey(clave), child: pantalla),
          );
        },
      ),
    );
  }
}

/// Se abrió la app y no se pudo leer la sesión guardada. Sin red
/// ([sinSenal]), la sesión sigue abierta y solo falta la señal (ADR 0049);
/// por otro motivo, se explica y se ofrece reintentar.
class _FallaArranque extends StatelessWidget {
  const _FallaArranque({
    required this.sinSenal,
    required this.reintentando,
    required this.alReintentar,
  });

  final bool sinSenal;
  final bool reintentando;
  final VoidCallback alReintentar;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(EspaciadoCampo.xl),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                EstadoFinalPaginaCampo(
                  icono: sinSenal
                      ? Icons.wifi_off_rounded
                      : Icons.error_outline_rounded,
                  titulo: sinSenal
                      ? l10n.redSinSenalTitulo
                      : l10n.accesoPudimosAbrirSesion,
                  detalle: sinSenal
                      ? l10n.accesoSinSenalSesionAbierta
                      : l10n.accesoIntentaNuevoMomento,
                ),
                const SizedBox(height: EspaciadoCampo.xl),
                BotonPrincipalMarketplace(
                  key: const Key('reintentar-sesion'),
                  texto: l10n.accesoReintentar,
                  alto: ObjetivoTactilCampo.guantes,
                  enviando: reintentando,
                  onPressed: reintentando ? null : alReintentar,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
