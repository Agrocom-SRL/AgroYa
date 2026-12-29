import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../l10n/app_localizations.dart';
import '../../../marketplace/ui/aviso_marketplace.dart';
import '../../../marketplace/ui/boton_principal_marketplace.dart';
import '../../../ui/componentes/campo_codigo_seis_casillas.dart';
import '../../../ui/componentes/pagina_perfil_campo.dart';
import '../../../ui/paleta_campo.dart';
import '../../../ui/tokens_campo.dart';
import '../domain/verificacion_codigo.dart';
import 'codigo_celular_cubit.dart';

/// Vista «Escribe el código» de la verificación del celular (ADR 0045),
/// compartida por las dos apps. Lee el [CodigoCelularCubit] del contexto (no
/// lo crea). El servidor decide vigencia, espera e intentos; la vista solo
/// muestra el estado del cubit.
///
/// [alVerificar] se llama una sola vez, al pasar a `verificado`; el flujo
/// que aloja la vista lo continúa. El código vive solo en el campo y en el
/// cubit: sin portapapeles, historial ni logs.
class CodigoCelularVista extends StatefulWidget {
  const CodigoCelularVista({
    required this.telefono,
    required this.alVerificar,
    required this.alCambiarNumero,
    this.ahora,
    super.key,
  });

  /// Número que se muestra en el texto de apoyo.
  final String telefono;

  /// Se llama una sola vez cuando el celular queda verificado.
  final ValueChanged<TokenDeVerificacion> alVerificar;

  /// El usuario quiere volver al paso del celular (el cubit ya se reinició).
  final VoidCallback alCambiarNumero;

  /// Reloj para las cuentas regresivas (pruebas y goldens lo fijan).
  final DateTime Function()? ahora;

  @override
  State<CodigoCelularVista> createState() => _CodigoCelularVistaState();
}

class _CodigoCelularVistaState extends State<CodigoCelularVista> {
  final _controlador = TextEditingController();
  Timer? _reloj;
  bool _avisado = false;
  bool _huboCuenta = false;
  bool _esperaAnunciada = false;

  DateTime _ahora() => (widget.ahora ?? DateTime.now)();

  @override
  void initState() {
    super.initState();
    _reloj = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted) return;
      final hay = _hayCuenta(context.read<CodigoCelularCubit>().state);
      // Un cuadro más al llegar a cero, para que el texto y el botón cambien.
      if (hay || _huboCuenta) setState(() {});
      if (!hay) _huboCuenta = false;
    });
    final estado = context.read<CodigoCelularCubit>().state;
    _sincronizar(estado.codigo);
    if (estado.fase == FaseCodigoCelular.verificado && estado.token != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _alCambiar(context, estado);
      });
    }
  }

  @override
  void dispose() {
    _reloj?.cancel();
    _controlador.dispose();
    super.dispose();
  }

  /// Hay una cuenta regresiva visible (reenvío o vencimiento pendiente).
  bool _hayCuenta(CodigoCelularEstado e) {
    final ahora = _ahora();
    final enCurso =
        e.hayVerificacion &&
        ((e.expiraEn?.isAfter(ahora) ?? false) ||
            (e.reenviarEn?.isAfter(ahora) ?? false));
    return switch (e.fase) {
      FaseCodigoCelular.esperandoCodigo ||
      FaseCodigoCelular.sinConexion ||
      FaseCodigoCelular.errorGenerico ||
      FaseCodigoCelular.canalNoDisponible => enCurso,
      FaseCodigoCelular.esperaPorIntentos =>
        (e.esperaHasta?.isAfter(ahora) ?? false) || enCurso,
      _ => false,
    };
  }

  bool _vencido(CodigoCelularEstado e) =>
      e.hayVerificacion &&
      e.fase != FaseCodigoCelular.enviando &&
      e.fase != FaseCodigoCelular.verificando &&
      e.fase != FaseCodigoCelular.verificado &&
      e.expiraEn != null &&
      !e.expiraEn!.isAfter(_ahora());

  void _sincronizar(String codigo) {
    if (_controlador.text == codigo) return;
    _controlador.value = TextEditingValue(
      text: codigo,
      selection: TextSelection.collapsed(offset: codigo.length),
    );
  }

  void _alCambiar(BuildContext context, CodigoCelularEstado estado) {
    _sincronizar(estado.codigo);
    if (estado.fase == FaseCodigoCelular.verificado &&
        estado.token != null &&
        !_avisado) {
      _avisado = true;
      widget.alVerificar(estado.token!);
    }
  }

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<CodigoCelularCubit>();
    return BlocConsumer<CodigoCelularCubit, CodigoCelularEstado>(
      listenWhen: (a, b) => a.codigo != b.codigo || a.fase != b.fase,
      listener: _alCambiar,
      builder: (context, estado) {
        final l10n = AppLocalizations.of(context);
        _huboCuenta = _hayCuenta(estado);
        if (estado.fase != FaseCodigoCelular.esperaPorIntentos) {
          _esperaAnunciada = false;
        }
        final editable = estado.editableEn(_ahora());
        final esperando = estado.fase == FaseCodigoCelular.esperandoCodigo;
        final vencido = _vencido(estado);
        return Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            TituloSeccionPaginaCampo(
              titulo: l10n.cuentaCodigoEscribe,
              detalle: l10n.codigoCelularApoyo(widget.telefono),
            ),
            const SizedBox(height: EspaciadoCampo.l),
            Semantics(
              liveRegion: estado.fallaCampo != null,
              child: CampoCodigoSeisCasillas(
                key: const Key('campo-codigo-celular'),
                etiqueta: l10n.codigoCelularCampoSemantica,
                controller: _controlador,
                enabled: editable,
                errorTexto: switch (estado.fallaCampo) {
                  FallaCampoCodigo.codigoInvalido =>
                    l10n.cuentaFallaCodigoInvalido,
                  null => null,
                },
                onChanged: cubit.escribir,
                onPegado: (_) => cubit.confirmar(),
                onListo: cubit.confirmar,
              ),
            ),
            if (vencido) ...[
              const SizedBox(height: EspaciadoCampo.s),
              Semantics(
                liveRegion: true,
                child: Text(
                  l10n.codigoCelularVencido,
                  key: const Key('codigo-vencido'),
                  style: EscalaPaginaCampo.secundario(
                    context,
                  ).copyWith(color: context.paleta.error),
                ),
              ),
            ] else if (esperando && _vence(estado) != null) ...[
              const SizedBox(height: EspaciadoCampo.s),
              Text(
                l10n.codigoCelularVence(_vence(estado)!),
                style: EscalaPaginaCampo.secundario(context),
              ),
            ],
            const SizedBox(height: EspaciadoCampo.l),
            // Con «reducir movimiento» no hay animación de tamaño: un
            // `AnimatedSize` de duración cero re-ensucia su propio layout.
            _conTamanoAnimado(
              context,
              AnimatedSwitcher(
                duration: MovimientoCampo.duracion(
                  context,
                  MovimientoCampo.media,
                ),
                child: KeyedSubtree(
                  key: ValueKey(estado.fase),
                  child: _estado(context, cubit, estado),
                ),
              ),
            ),
            // Con el código vencido y una falla a la vista, la salida para
            // pedir otro sigue a mano.
            if (vencido &&
                !esperando &&
                editable &&
                !_verificaAMano(estado)) ...[
              const SizedBox(height: EspaciadoCampo.s),
              _reenvio(context, cubit, estado),
            ],
            const SizedBox(height: EspaciadoCampo.s),
            TextButton(
              key: const Key('cambiar-numero'),
              style: TextButton.styleFrom(
                minimumSize: const Size.fromHeight(ObjetivoTactilCampo.guantes),
              ),
              onPressed: () {
                cubit.cambiarNumero();
                widget.alCambiarNumero();
              },
              child: Text(l10n.codigoCelularCambiarNumero),
            ),
          ],
        );
      },
    );
  }

  /// El botón principal es «Verificar código» (y no «Reintentar»): tras un
  /// código rechazado o una falla de red al confirmarlo.
  bool _verificaAMano(CodigoCelularEstado e) =>
      e.confirmacionManual &&
      !e.reenvioFallido &&
      (e.fase == FaseCodigoCelular.esperandoCodigo ||
          e.fase == FaseCodigoCelular.sinConexion);

  Widget _botonVerificar(BuildContext context, CodigoCelularCubit cubit) =>
      BotonPrincipalMarketplace(
        key: const Key('verificar-codigo'),
        texto: AppLocalizations.of(context).codigoCelularVerificar,
        alto: ObjetivoTactilCampo.guantes,
        onPressed: cubit.puedeVerificar ? cubit.confirmar : null,
      );

  /// Tiempo que falta para el vencimiento, como «m:ss»; `null` sin dato.
  String? _vence(CodigoCelularEstado estado) {
    final expira = estado.expiraEn;
    if (expira == null) return null;
    final falta = expira.difference(_ahora());
    if (falta <= Duration.zero) return null;
    final minutos = falta.inMinutes;
    final segundos = (falta.inSeconds % 60).toString().padLeft(2, '0');
    return '$minutos:$segundos';
  }

  Widget _estado(
    BuildContext context,
    CodigoCelularCubit cubit,
    CodigoCelularEstado estado,
  ) {
    final l10n = AppLocalizations.of(context);
    switch (estado.fase) {
      case FaseCodigoCelular.inicial:
        return const SizedBox.shrink();
      case FaseCodigoCelular.enviando:
        return _Progreso(texto: l10n.codigoCelularEnviando);
      case FaseCodigoCelular.verificando:
      case FaseCodigoCelular.verificado:
        return _Progreso(texto: l10n.codigoCelularVerificando);
      case FaseCodigoCelular.esperandoCodigo:
        return _reenvio(context, cubit, estado);
      case FaseCodigoCelular.esperaPorIntentos:
        final falta = estado.esperaHasta?.difference(_ahora()) ?? Duration.zero;
        final enEspera = falta > Duration.zero;
        // La cuenta regresiva no se anuncia cada segundo: solo al entrar en
        // la espera y al terminar.
        final anunciar = !enEspera || !_esperaAnunciada;
        _esperaAnunciada = enEspera;
        final segundos = (falta.inMilliseconds / 1000).ceil();
        final texto = !enEspera
            ? l10n.cuentaDemasiadosIntentosEspera
            : segundos >= 60
            ? l10n.codigoCelularDemasiadosMinutos((segundos / 60).ceil())
            : l10n.codigoCelularDemasiadosSegundos(segundos);
        return _conReintento(
          context,
          cubit,
          texto,
          TonoAviso.alerta,
          habilitado: !enEspera,
          anunciar: anunciar,
        );
      case FaseCodigoCelular.canalNoDisponible:
        return _conReintento(
          context,
          cubit,
          l10n.codigoCelularCanalNoDisponible,
          TonoAviso.alerta,
          icono: Icons.chat_outlined,
        );
      case FaseCodigoCelular.sinConexion:
        if (!_verificaAMano(estado)) {
          return _conReintento(
            context,
            cubit,
            l10n.cuentaFallaSinConexion,
            TonoAviso.alerta,
            icono: Icons.wifi_off_rounded,
          );
        }
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Semantics(
              liveRegion: true,
              child: AvisoMarketplace(
                mensaje: l10n.cuentaFallaSinConexion,
                tono: TonoAviso.alerta,
                icono: Icons.wifi_off_rounded,
              ),
            ),
            const SizedBox(height: EspaciadoCampo.l),
            _reenvio(context, cubit, estado),
          ],
        );
      case FaseCodigoCelular.errorGenerico:
        return _conReintento(
          context,
          cubit,
          l10n.cuentaFallaDesconocida,
          TonoAviso.error,
        );
    }
  }

  Widget _conTamanoAnimado(BuildContext context, Widget hijo) {
    final duracion = MovimientoCampo.duracion(context, MovimientoCampo.rapida);
    if (duracion == Duration.zero) return hijo;
    return AnimatedSize(
      duration: duracion,
      alignment: Alignment.topCenter,
      child: hijo,
    );
  }

  Widget _conReintento(
    BuildContext context,
    CodigoCelularCubit cubit,
    String mensaje,
    TonoAviso tono, {
    IconData? icono,
    bool habilitado = true,
    bool anunciar = true,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Semantics(
          liveRegion: anunciar,
          child: AvisoMarketplace(mensaje: mensaje, tono: tono, icono: icono),
        ),
        const SizedBox(height: EspaciadoCampo.l),
        BotonPrincipalMarketplace(
          key: const Key('reintentar-codigo'),
          texto: AppLocalizations.of(context).accesoReintentar,
          alto: ObjetivoTactilCampo.guantes,
          onPressed: habilitado ? cubit.reintentar : null,
        ),
      ],
    );
  }

  Widget _reenvio(
    BuildContext context,
    CodigoCelularCubit cubit,
    CodigoCelularEstado estado,
  ) {
    final l10n = AppLocalizations.of(context);
    final reenviarEn = estado.reenviarEn;
    final falta = reenviarEn?.difference(_ahora()) ?? Duration.zero;
    final puede =
        estado.puedeReenviar || (reenviarEn != null && falta <= Duration.zero);
    final cuenta = !puede && falta > Duration.zero;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (_verificaAMano(estado)) ...[
          _botonVerificar(context, cubit),
          const SizedBox(height: EspaciadoCampo.s),
        ],
        if (cuenta)
          Padding(
            padding: const EdgeInsets.only(bottom: EspaciadoCampo.xs),
            child: Text(
              l10n.codigoCelularReenvioEn((falta.inMilliseconds / 1000).ceil()),
              key: const Key('cuenta-reenvio'),
              textAlign: TextAlign.center,
              style: EscalaPaginaCampo.secundario(context),
            ),
          ),
        OutlinedButton(
          key: const Key('enviar-otro-codigo'),
          style: OutlinedButton.styleFrom(
            minimumSize: const Size.fromHeight(ObjetivoTactilCampo.guantes),
          ),
          onPressed: puede ? cubit.reenviar : null,
          child: Text(l10n.codigoCelularEnviarOtro),
        ),
      ],
    );
  }
}

class _Progreso extends StatelessWidget {
  const _Progreso({required this.texto});

  final String texto;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      liveRegion: true,
      label: texto,
      child: ExcludeSemantics(
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const SizedBox.square(
              dimension: 20,
              child: CircularProgressIndicator(strokeWidth: 2.5),
            ),
            const SizedBox(width: EspaciadoCampo.m),
            Flexible(
              child: Text(texto, style: EscalaPaginaCampo.cuerpo(context)),
            ),
          ],
        ),
      ),
    );
  }
}
