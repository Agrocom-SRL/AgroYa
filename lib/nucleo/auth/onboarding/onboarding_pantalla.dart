import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:agroya/l10n/app_localizations.dart';
import 'package:agroya/nucleo/auth/onboarding/contenido_onboarding.dart';
import 'package:agroya/nucleo/auth/onboarding/onboarding_cubit.dart';
import 'package:agroya/nucleo/marketplace/ui/boton_principal_marketplace.dart';
import 'package:agroya/nucleo/ui/componentes/barras_sistema_campo.dart';
import 'package:agroya/nucleo/ui/componentes/encabezado_de_marca.dart';
import 'package:agroya/nucleo/ui/componentes/hoja_inferior_campo.dart';
import 'package:agroya/nucleo/ui/componentes/lista_de_capacidades.dart';
import 'package:agroya/nucleo/ui/componentes/logo_agroya.dart';
import 'package:agroya/nucleo/ui/paleta_campo.dart';
import 'package:agroya/nucleo/ui/sobre_foto_campo.dart';
import 'package:agroya/nucleo/ui/tokens_campo.dart';

/// Tiempo que se queda cada portada antes de avanzar sola.
const Duration _intervaloAutoavance = Duration(milliseconds: 3500);

/// Ancho máximo del bloque de texto y controles en pantallas amplias (iPad):
/// la foto ocupa todo el ancho, el texto queda en una columna legible.
const double _anchoMaximoTexto = 560;

/// En pantallas bajas el texto de la portada no crece más de este factor,
/// por grande que sea la letra del sistema: así deja ver la foto y no se
/// come media pantalla. Los controles (botones) sí siguen el ajuste completo.
const double _alturaPantallaBaja = 700;
const double _escalaMaximaTextoPantallaBaja = 1.3;

const Color _textoSobreFoto = SobreFotoCampo.texto;
const Color _textoSecundarioSobreFoto = SobreFotoCampo.textoSecundario;

/// Presentación del primer uso, la misma en las dos apps (ADR 0060,
/// fase 1b): carrusel de las páginas de [contenido] que avanza solo cada
/// 3,5 s. Se pausa mientras la persona toca o arrastra, se puede deslizar o
/// tocar un punto, y con «reducir movimiento» no avanza solo.
///
/// «Comenzar» lleva al registro ([alComenzar]; si es nulo, a [alTerminar]);
/// «Ya tengo cuenta» y «Saltar» llevan al ingreso ([alTerminar]). Al
/// terminar, [marcarVisto] anota que ya se vio.
class OnboardingPantalla extends StatefulWidget {
  const OnboardingPantalla({
    required this.contenido,
    required this.marcarVisto,
    required this.alTerminar,
    this.alComenzar,
    super.key,
  });

  /// Las páginas y el distintivo de la app.
  final ContenidoOnboarding contenido;
  final Future<void> Function() marcarVisto;
  final VoidCallback alTerminar;
  final VoidCallback? alComenzar;

  @override
  State<OnboardingPantalla> createState() => _OnboardingPantallaState();
}

class _OnboardingPantallaState extends State<OnboardingPantalla> {
  bool _haciaRegistro = false;

  void _terminar(OnboardingCubit cubit, {required bool registro}) {
    _haciaRegistro = registro;
    cubit.terminar();
  }

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => OnboardingCubit(
        pasos: widget.contenido.paginas.length,
        marcarVisto: widget.marcarVisto,
      ),
      child: BlocListener<OnboardingCubit, OnboardingEstado>(
        listenWhen: (antes, ahora) => !antes.terminado && ahora.terminado,
        listener: (context, estado) {
          final comenzar = widget.alComenzar;
          if (_haciaRegistro && comenzar != null) {
            comenzar();
          } else {
            widget.alTerminar();
          }
        },
        child: Builder(
          builder: (context) => _Vista(
            contenido: widget.contenido,
            alComenzar: () =>
                _terminar(context.read<OnboardingCubit>(), registro: true),
            alTenerCuenta: () =>
                _terminar(context.read<OnboardingCubit>(), registro: false),
          ),
        ),
      ),
    );
  }
}

class _Vista extends StatefulWidget {
  const _Vista({
    required this.contenido,
    required this.alComenzar,
    required this.alTenerCuenta,
  });

  final ContenidoOnboarding contenido;
  final VoidCallback alComenzar;
  final VoidCallback alTenerCuenta;

  @override
  State<_Vista> createState() => _VistaState();
}

class _VistaState extends State<_Vista> {
  final _controlador = PageController();
  Timer? _reloj;
  bool _pausado = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // Con «reducir movimiento» el carrusel solo cambia por la persona.
    if (MovimientoCampo.reducido(context)) {
      _reloj?.cancel();
      _reloj = null;
    } else {
      _reloj ??= Timer.periodic(_intervaloAutoavance, (_) => _avanzar());
    }
  }

  @override
  void dispose() {
    _reloj?.cancel();
    _controlador.dispose();
    super.dispose();
  }

  void _avanzar() {
    if (!mounted || _pausado || !_controlador.hasClients) return;
    final cubit = context.read<OnboardingCubit>();
    final siguiente = (cubit.state.paso + 1) % cubit.pasos;
    _ir(siguiente);
  }

  void _ir(int indice) {
    if (!_controlador.hasClients) return;
    final duracion = MovimientoCampo.duracion(
      context,
      MovimientoCampo.lenta * 2,
    );
    if (duracion == Duration.zero) {
      _controlador.jumpToPage(indice);
    } else {
      _controlador.animateToPage(
        indice,
        duration: duracion,
        curve: MovimientoCampo.entrada,
      );
    }
  }

  /// Tocar un punto salta a esa portada y reinicia la cuenta de 3,5 s.
  void _irPorPunto(int indice) {
    _reiniciarReloj();
    _ir(indice);
  }

  void _reiniciarReloj() {
    if (_reloj == null) return;
    _reloj!.cancel();
    _reloj = Timer.periodic(_intervaloAutoavance, (_) => _avanzar());
  }

  void _pausar(bool valor) {
    _pausado = valor;
    if (!valor) _reiniciarReloj();
  }

  final _clave = GlobalKey();
  double _altoControles = 0;

  /// «Qué puedes hacer como cliente / operador», en una hoja: la portada
  /// sigue siendo de fotos y la lista se abre a pedido. Pausa el autoavance mientras
  /// está abierta.
  Future<void> _verCapacidades(BuildContext context) async {
    _pausar(true);
    await mostrarHojaInferiorCampo<void>(
      context: context,
      builder: (_) => ListaDeCapacidades(rol: widget.contenido.rol),
    );
    _pausar(false);
  }

  /// Mide los controles para que el texto de cada portada quede justo encima,
  /// también con letra grande.
  void _medirControles() {
    final caja = _clave.currentContext?.findRenderObject() as RenderBox?;
    if (caja == null || !caja.hasSize) return;
    if ((caja.size.height - _altoControles).abs() > 0.5) {
      setState(() => _altoControles = caja.size.height);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final cubit = context.read<OnboardingCubit>();
    final paginas = widget.contenido.paginas;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _medirControles();
    });
    return AnnotatedRegion<SystemUiOverlayStyle>(
      // Íconos claros de la barra de estado: la foto es oscura arriba.
      value: BarrasSistemaCampo.estilo(Brightness.dark),
      child: Scaffold(
        // Fondo oscuro neutro bajo la foto, en claro y en oscuro.
        backgroundColor: context.paleta.grafito,
        body: LayoutBuilder(
          builder: (context, c) {
            final ancho = ClasePantallaCampo.deAncho(c.maxWidth);
            final amplia = ancho != ClasePantallaCampo.compacto;
            final margen = EspaciadoCampo.margenLateral(c.maxWidth);
            final lateral = amplia
                ? ((c.maxWidth - _anchoMaximoTexto) / 2).clamp(
                    margen,
                    c.maxWidth,
                  )
                : margen;
            final carrusel = Listener(
              onPointerDown: (_) => _pausar(true),
              onPointerUp: (_) => _pausar(false),
              onPointerCancel: (_) => _pausar(false),
              child: PageView.builder(
                controller: _controlador,
                itemCount: paginas.length,
                onPageChanged: cubit.irA,
                itemBuilder: (context, i) => _Pagina(
                  portada: paginas[i],
                  ancha: c.maxWidth > c.maxHeight,
                  lateral: lateral,
                  reservaInferior: _altoControles,
                ),
              ),
            );
            final controles = Padding(
              key: _clave,
              padding: EdgeInsets.fromLTRB(
                lateral,
                EspaciadoCampo.s,
                lateral,
                EspaciadoCampo.s,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Wrap(
                    alignment: WrapAlignment.spaceBetween,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    runSpacing: EspaciadoCampo.xs,
                    children: [
                      BlocBuilder<OnboardingCubit, OnboardingEstado>(
                        buildWhen: (a, b) => a.paso != b.paso,
                        builder: (context, estado) => _Puntos(
                          paso: estado.paso,
                          total: paginas.length,
                          alElegir: _irPorPunto,
                        ),
                      ),
                      TextButton.icon(
                        key: const Key('onboarding-capacidades'),
                        onPressed: () => _verCapacidades(context),
                        icon: const Icon(Icons.info_outline_rounded),
                        label: Text(l10n.capacidadesVerCliente),
                        style: TextButton.styleFrom(
                          minimumSize: const Size(
                            0,
                            ObjetivoTactilCampo.minimo,
                          ),
                          foregroundColor: _textoSobreFoto,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: EspaciadoCampo.s),
                  BotonPrincipalMarketplace(
                    key: const Key('onboarding-continuar'),
                    texto: l10n.accesoComenzar,
                    onPressed: widget.alComenzar,
                  ),
                  const SizedBox(height: EspaciadoCampo.xs),
                  TextButton(
                    key: const Key('onboarding-tengo-cuenta'),
                    onPressed: widget.alTenerCuenta,
                    style: TextButton.styleFrom(
                      minimumSize: const Size.fromHeight(
                        ObjetivoTactilCampo.minimo,
                      ),
                      foregroundColor: _textoSobreFoto,
                      textStyle: Theme.of(context).textTheme.titleMedium,
                    ),
                    child: Text(l10n.accesoTengoCuenta),
                  ),
                ],
              ),
            );
            return Stack(
              children: [
                Positioned.fill(child: carrusel),
                Positioned(
                  left: 0,
                  right: 0,
                  bottom: 0,
                  child: SafeArea(top: false, child: controles),
                ),
                Positioned(
                  top: 0,
                  left: 0,
                  child: SafeArea(
                    child: Padding(
                      padding: EdgeInsets.fromLTRB(
                        lateral,
                        margen,
                        margen,
                        margen,
                      ),
                      child: _SelloAgrocom(rol: widget.contenido.rol),
                    ),
                  ),
                ),
                Positioned(
                  top: 0,
                  right: 0,
                  child: SafeArea(
                    child: Padding(
                      padding: EdgeInsets.fromLTRB(
                        margen,
                        margen,
                        lateral,
                        margen,
                      ),
                      child: _PastillaSaltar(
                        alTocar: () =>
                            context.read<OnboardingCubit>().terminar(),
                      ),
                    ),
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

/// Una portada: la foto completa a sangre y, encima, título y texto sobre un
/// degradado que solo oscurece la parte baja. Si el texto no cabe (letra
/// grande), esa parte se desplaza.
class _Pagina extends StatelessWidget {
  const _Pagina({
    required this.portada,
    required this.ancha,
    required this.lateral,
    required this.reservaInferior,
  });

  final PaginaOnboarding portada;
  final bool ancha;
  final double lateral;

  /// Alto de los controles fijos que quedan debajo del texto.
  final double reservaInferior;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final texto = Theme.of(context).textTheme;
    final inferior = MediaQuery.paddingOf(context).bottom;
    final superior = MediaQuery.paddingOf(context).top;
    final escalaSistema = MediaQuery.textScalerOf(context);
    final escala = MediaQuery.sizeOf(context).height < _alturaPantallaBaja
        ? escalaSistema.clamp(maxScaleFactor: _escalaMaximaTextoPantallaBaja)
        : escalaSistema;
    return Stack(
      fit: StackFit.expand,
      children: [
        Image.asset(
          ancha ? portada.fotoAncha : portada.foto,
          fit: BoxFit.cover,
          alignment: Alignment.topCenter,
          excludeFromSemantics: true,
        ),
        // Velo oscuro arriba: la hora y los íconos claros de la barra de
        // estado se leen también sobre un cielo claro.
        Positioned(
          top: 0,
          left: 0,
          right: 0,
          height: superior + ObjetivoTactilCampo.minimo * 2,
          child: const DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                stops: [0.0, 0.55, 1.0],
                colors: SobreFotoCampo.veloSuperior,
              ),
            ),
          ),
        ),
        const DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              stops: [0.0, 0.42, 0.78, 1.0],
              colors: SobreFotoCampo.veloPortada,
            ),
          ),
        ),
        Padding(
          // El texto nunca sube debajo del sello ni de «Saltar».
          padding: EdgeInsets.only(
            top: superior + ObjetivoTactilCampo.minimo + EspaciadoCampo.l * 2,
          ),
          child: Align(
            alignment: Alignment.bottomLeft,
            child: SingleChildScrollView(
              reverse: true,
              child: DecoratedBox(
                // Degradado propio del texto: crece con él (letra grande).
                decoration: const BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    stops: [0.0, 0.3, 1.0],
                    colors: SobreFotoCampo.veloTexto,
                  ),
                ),
                child: Padding(
                  padding: EdgeInsets.fromLTRB(
                    lateral,
                    ObjetivoTactilCampo.minimo,
                    lateral,
                    0,
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        portada.titulo(l10n),
                        textScaler: escala,
                        style: texto.headlineMedium?.copyWith(
                          color: _textoSobreFoto,
                        ),
                      ),
                      const SizedBox(height: EspaciadoCampo.m),
                      Text(
                        portada.detalle(l10n),
                        textScaler: escala,
                        style: texto.bodyLarge?.copyWith(
                          color: _textoSecundarioSobreFoto,
                        ),
                      ),
                      // Espacio de los controles: el degradado llega hasta
                      // el borde inferior sin cortes.
                      SizedBox(
                        height: reservaInferior + inferior + EspaciadoCampo.l,
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

/// El logo de Agrocom (PNG transparente) directo sobre la foto, sin caja y
/// con la sombra del componente, que cae solo hacia abajo y sigue la silueta.
class _SelloAgrocom extends StatelessWidget {
  const _SelloAgrocom({required this.rol});

  final RolApp rol;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    mainAxisSize: MainAxisSize.min,
    children: [
      const LogoAgroYa(ancho: 112, sobreOscuro: true),
      const SizedBox(height: EspaciadoCampo.xs),
      DistintivoRol(rol: rol, sobreFoto: true),
    ],
  );
}

class _PastillaSaltar extends StatelessWidget {
  const _PastillaSaltar({required this.alTocar});

  final VoidCallback alTocar;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final paleta = context.paleta;
    return Material(
      color: paleta.superficie,
      shape: const StadiumBorder(),
      child: InkWell(
        key: const Key('onboarding-saltar'),
        customBorder: const StadiumBorder(),
        onTap: alTocar,
        child: ConstrainedBox(
          constraints: const BoxConstraints(
            minWidth: ObjetivoTactilCampo.minimo,
            minHeight: ObjetivoTactilCampo.minimo,
          ),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: EspaciadoCampo.l),
            child: Center(
              widthFactor: 1,
              child: Text(
                l10n.accesoSaltar,
                style: Theme.of(
                  context,
                ).textTheme.titleMedium?.copyWith(color: paleta.texto),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Puntos del carrusel: el activo es una píldora más ancha (no depende solo
/// del color) y cada uno se puede tocar con un objetivo de 48 dp.
class _Puntos extends StatelessWidget {
  const _Puntos({
    required this.paso,
    required this.total,
    required this.alElegir,
  });

  final int paso;
  final int total;
  final ValueChanged<int> alElegir;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (var i = 0; i < total; i++)
          Semantics(
            button: true,
            selected: i == paso,
            label: l10n.accesoPortada(i + 1, total),
            excludeSemantics: true,
            child: InkResponse(
              key: Key('onboarding-punto-$i'),
              onTap: () => alElegir(i),
              radius: ObjetivoTactilCampo.minimo / 2,
              child: SizedBox(
                width: ObjetivoTactilCampo.minimo / 1.5,
                height: ObjetivoTactilCampo.minimo,
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: AnimatedContainer(
                    duration: MovimientoCampo.duracion(
                      context,
                      MovimientoCampo.rapida,
                    ),
                    curve: MovimientoCampo.movimiento,
                    width: i == paso ? EspaciadoCampo.xl : EspaciadoCampo.s,
                    height: EspaciadoCampo.s,
                    decoration: BoxDecoration(
                      color: i == paso
                          ? _textoSobreFoto
                          : SobreFotoCampo.puntoInactivo,
                      borderRadius: BorderRadius.circular(EspaciadoCampo.s),
                    ),
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }
}
