import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../l10n/app_localizations.dart';
import '../../../marketplace/ui/aviso_marketplace.dart';
import '../../../marketplace/ui/boton_principal_marketplace.dart';
import '../../../marketplace/ui/campo_formulario_marketplace.dart';
import '../../../ui/componentes/pagina_perfil_campo.dart';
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
    return switch (e.fase) {
      FaseCodigoCelular.esperandoCodigo =>
        (e.expiraEn?.isAfter(ahora) ?? false) ||
            (e.reenviarEn?.isAfter(ahora) ?? false),
      FaseCodigoCelular.esperaPorIntentos =>
        e.esperaHasta?.isAfter(ahora) ?? false,
      _ => false,
    };
  }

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
        final editable = estado.fase == FaseCodigoCelular.esperandoCodigo;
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
              child: CampoFormularioMarketplace(
                key: const Key('campo-codigo-celular'),
                icono: Icons.pin_outlined,
                etiqueta: l10n.codigoCelularCampoSemantica,
                controller: _controlador,
                enabled: editable,
                cifra: true,
                sugerencias: false,
                keyboardType: TextInputType.number,
                textInputAction: TextInputAction.done,
                autofillHints: const [AutofillHints.oneTimeCode],
                inputFormatters: [
                  const FormatoCodigoPegado(),
                  LengthLimitingTextInputFormatter(
                    CodigoCelularCubit.longitudCodigo,
                  ),
                ],
                errorServidor: switch (estado.fallaCampo) {
                  FallaCampoCodigo.codigoInvalido =>
                    l10n.cuentaFallaCodigoInvalido,
                  null => null,
                },
                onChanged: cubit.escribir,
              ),
            ),
            if (editable && _vence(estado) != null) ...[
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
          // Al celular, el SMS aún no sale (modo Firebase, ADR 0049): se
          // ofrece recibir el código por correo.
          esCorreoDestino(widget.telefono)
              ? l10n.codigoCelularCanalNoDisponible
              : l10n.codigoCelularSmsNoDisponible,
          TonoAviso.alerta,
          icono: Icons.chat_outlined,
        );
      case FaseCodigoCelular.sinConexion:
        return _conReintento(
          context,
          cubit,
          l10n.cuentaFallaSinConexion,
          TonoAviso.alerta,
          icono: Icons.wifi_off_rounded,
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
    final cuenta = !estado.puedeReenviar && falta > Duration.zero;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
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
          onPressed: estado.puedeReenviar ? cubit.reenviar : null,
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

/// Deja solo los dígitos del código. Si se pega un texto completo (el SMS o el
/// correo: «Tu código de AgroYa es 123 456»), toma el primer grupo de 6
/// dígitos, aunque venga separado por un espacio o un guion (ADR 0049).
class FormatoCodigoPegado extends TextInputFormatter {
  const FormatoCodigoPegado();

  static final _grupo = RegExp(r'(?<!\d)\d{3}[\s\-]?\d{3}(?!\d)');

  /// El código que contiene [texto], o sus dígitos si no hay un grupo de 6.
  static String extraer(String texto) {
    final m = _grupo.firstMatch(texto);
    if (m != null) return m.group(0)!.replaceAll(RegExp(r'\D'), '');
    return texto.replaceAll(RegExp(r'\D'), '');
  }

  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    final digitos = extraer(newValue.text);
    if (digitos == newValue.text) return newValue;
    return TextEditingValue(
      text: digitos,
      selection: TextSelection.collapsed(offset: digitos.length),
    );
  }
}
