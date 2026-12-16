import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../l10n/app_localizations.dart';
import '../../../l10n/app_localizations_es.dart';
import '../../../nucleo/auth/bloqueo_biometrico.dart';
import '../../../nucleo/auth/cuenta/presentation/recordatorio_verificar_celular.dart';
import '../../../nucleo/auth/cuenta/domain/cuenta_seguridad.dart';
import '../../../nucleo/auth/cuenta/presentation/cuenta_en_eliminacion_pantalla.dart';
import '../../../nucleo/auth/presentation/bloqueo_biometrico_widgets.dart';
import '../../../nucleo/auth/presentation/portada_acceso_pantalla.dart';
import '../../../nucleo/auth/prerregistro_store.dart';
import '../../../nucleo/legal/presentation/compuerta_legal.dart';
import '../../../nucleo/marketplace/ui/estado_vacio_marketplace.dart';
import '../../../nucleo/ui/componentes/ilustracion_campo.dart';
import '../../../nucleo/ui/tokens_campo.dart';
import '../domain/acceso_repositorio.dart';
import 'arranque_cubit.dart';
import 'onboarding_pantalla.dart';
import 'portada_cliente.dart';
import 'registro_celular_pantalla.dart';
import 'retomar_registro_pantalla.dart';
import 'splash_pantalla.dart';

/// Raíz del flavor cliente: decide entre splash, presentación, acceso y la
/// navegación principal según `ArranqueCubit`, y funde una etapa con la
/// siguiente. [dentro] construye lo que ve una persona con sesión.
///
/// Ingreso y registro se alternan aquí, no con rutas apiladas: al iniciar
/// sesión no queda ninguna pantalla de acceso debajo de la navegación.
class PuertaAccesoCliente extends StatefulWidget {
  const PuertaAccesoCliente({
    required this.dentro,
    this.notaAcceso,
    this.sesionExpirada,
    this.bloqueo,
    this.prerregistro = const PrerregistroStore(),
    super.key,
  });

  /// Registro a medias guardado en el teléfono: si hay uno, el acceso
  /// pregunta si se continúa antes de mostrar la entrada (ADR 0045, nota
  /// 2026-12-15).
  final PrerregistroStore prerregistro;

  /// Desbloqueo con huella o rostro al abrir con sesión guardada (opcional).
  final BloqueoBiometrico? bloqueo;

  final WidgetBuilder dentro;
  final String? notaAcceso;

  /// Avisa cuando el servidor rechaza el token: la puerta vuelve al ingreso
  /// con un mensaje que lo explica.
  final Stream<void>? sesionExpirada;

  @override
  State<PuertaAccesoCliente> createState() => _PuertaAccesoClienteState();
}

class _PuertaAccesoClienteState extends State<PuertaAccesoCliente> {
  late final ArranqueCubit _arranque = ArranqueCubit(
    context.read<AccesoRepositorio>(),
    bloqueo: widget.bloqueo,
    renovarSesion: _renovador(context),
    // Este estado vive antes de que haya localizaciones en el árbol; la app
    // va fija en español.
    l10n: AppLocalizationsEs(),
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
  bool _registro = false;

  /// La portada («Ingresar» y el alta) se ve una vez por arranque, mientras
  /// no hay sesión, igual que en el operador (ADR 0047).
  bool _verPortada = true;

  /// Ya se leyó el registro a medias (o falló la lectura).
  bool _prerregistroLeido = false;

  /// Registro a medias por retomar; nulo si no hay o ya se eligió qué hacer.
  Prerregistro? _pendiente;

  /// «Editar»: el registro empieza por el nombre guardado.
  bool _editarNombre = false;
  bool _vencida = false;
  StreamSubscription<void>? _expiracion;

  @override
  void initState() {
    super.initState();
    _arranque.resolver();
    _leerPrerregistro();
    _expiracion = widget.sesionExpirada?.listen((_) {
      if (!mounted) return;
      setState(() {
        _vencida = true;
        _registro = false;
        _verPortada = false;
      });
      _arranque.sesionVencida();
    });
  }

  @override
  void dispose() {
    _expiracion?.cancel();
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

  void _retomar({required bool editar}) => setState(() {
    _pendiente = null;
    _verPortada = false;
    _editarNombre = editar;
    _registro = true;
  });

  Future<void> _noSoyYo() async {
    try {
      await widget.prerregistro.borrar();
    } on Object {
      // Igual se muestra la entrada; el registro nuevo lo sobrescribe.
    }
    if (mounted) setState(() => _pendiente = null);
  }

  void _entrar(SesionCliente sesion) {
    setState(() {
      _pendiente = null;
      _registro = false;
      _vencida = false;
    });
    _arranque.sesionIniciada(sesion);
  }

  @override
  Widget build(BuildContext context) {
    return BlocProvider.value(
      value: _arranque,
      child: BlocBuilder<ArranqueCubit, ArranqueEstado>(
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
          final (clave, pantalla) = switch (etapa) {
            EtapaArranque.resolviendo => (
              'splash',
              SplashPantalla(
                alTerminar: () => setState(() => _splashLista = true),
              ),
            ),
            EtapaArranque.error => (
              'error',
              _ErrorArranque(alReintentar: _arranque.resolver),
            ),
            EtapaArranque.onboarding => (
              'onboarding',
              OnboardingPantalla(
                // «Ya tengo cuenta» va directo a la entrada por celular.
                alTerminar: () {
                  setState(() => _verPortada = false);
                  _arranque.onboardingTerminado();
                },
                // «Comenzar» abre el registro; «Ya tengo cuenta», la entrada por
                // celular.
                alComenzar: () {
                  setState(() {
                    _registro = true;
                    _verPortada = false;
                  });
                  _arranque.onboardingTerminado();
                },
              ),
            ),
            EtapaArranque.acceso when _registro => (
              'registro',
              RegistroCelularPantalla(
                alEntrar: _entrar,
                editarNombre: _editarNombre,
                // Como en el operador, el alta se cierra sobre la entrada.
                alVolver: () => setState(() {
                  _registro = false;
                  _editarNombre = false;
                }),
              ),
            ),
            // Registro a medias: se pregunta antes de la entrada.
            EtapaArranque.acceso when _pendiente != null => (
              'retomar',
              RetomarRegistroPantalla(
                nombre: _pendiente!.nombreCompleto,
                alContinuar: () => _retomar(editar: false),
                alEditar: () => _retomar(editar: true),
                alNoSoyYo: _noSoyYo,
              ),
            ),
            // Portada compartida con el operador (ADR 0047).
            EtapaArranque.acceso when _verPortada => (
              'portada',
              PortadaAccesoPantalla(
                contenido: contenidoPortadaCliente,
                alEntrar: () => setState(() => _verPortada = false),
                alRegistrarse: () => setState(() {
                  _verPortada = false;
                  _registro = true;
                }),
              ),
            ),
            // Entrada solo con el celular (ADR 0045, etapa 3).
            EtapaArranque.acceso => (
              'entrada',
              RegistroCelularPantalla.entrada(
                alEntrar: _entrar,
                alCrearCuenta: () => setState(() => _registro = true),
                // Como en el operador, la entrada vuelve a la portada.
                alVolver: () => setState(() {
                  _verPortada = true;
                  _vencida = false;
                }),
                nota: _vencida
                    ? AppLocalizations.of(context).accesoSesionVencioEntraNuevo
                    : widget.notaAcceso,
              ),
            ),
            EtapaArranque.bloqueada => (
              'bloqueada',
              PantallaBloqueoBiometrico(
                desbloqueando: estado.desbloqueando,
                alDesbloquear: _arranque.desbloquear,
                alEntrarConCelular: _arranque.entrarConCelularTrasBloqueo,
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
                child: RecordatorioVerificarCelular(
                  child: widget.dentro(context),
                ),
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

class _ErrorArranque extends StatelessWidget {
  const _ErrorArranque({required this.alReintentar});

  final VoidCallback alReintentar;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                EstadoVacioMarketplace(
                  icono: Icons.error_outline_rounded,
                  ilustracion: IlustracionCampo.error,
                  titulo: l10n.accesoPudimosAbrirSesion,
                  detalle: l10n.accesoIntentaNuevoMomento,
                ),
                OutlinedButton.icon(
                  onPressed: alReintentar,
                  icon: const Icon(Icons.refresh_rounded),
                  label: Text(l10n.accesoReintentar),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
