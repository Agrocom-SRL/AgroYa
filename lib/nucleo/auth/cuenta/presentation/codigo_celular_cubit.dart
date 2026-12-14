import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';

import '../domain/autocompletado_codigo.dart';
import '../domain/verificacion_codigo.dart';

/// En qué punto está la verificación del celular.
enum FaseCodigoCelular {
  /// Aún no se pidió el código (o se cambió el número).
  inicial,

  /// Se pidió el código al servidor.
  enviando,

  /// El código fue enviado; se espera que llegue o se escriba.
  esperandoCodigo,

  /// Se envió el código escrito y se espera la respuesta.
  verificando,

  /// El celular quedó verificado; ver [CodigoCelularEstado.token].
  verificado,

  /// El servidor pidió esperar ([CodigoCelularEstado.espera]).
  esperaPorIntentos,

  /// El canal (WhatsApp) no está disponible; salida «reintentar».
  canalNoDisponible,

  /// Sin red; salida «reintentar».
  sinConexion,

  /// Error inesperado; salida «reintentar».
  errorGenerico,
}

/// Falla que la vista muestra bajo el campo del código.
enum FallaCampoCodigo { codigoInvalido }

/// Estado inmutable. No lleva textos: la vista los pone. El código y el token
/// no aparecen en [toString].
class CodigoCelularEstado {
  const CodigoCelularEstado({
    this.fase = FaseCodigoCelular.inicial,
    this.codigo = '',
    this.fallaCampo,
    this.verificacionId,
    this.expiraEn,
    this.reenviarEn,
    this.puedeReenviar = false,
    this.espera,
    this.token,
  });

  final FaseCodigoCelular fase;

  /// Solo dígitos, máximo 6.
  final String codigo;

  /// Error «bajo el campo»; se conserva [codigo] para corregirlo.
  final FallaCampoCodigo? fallaCampo;

  final String? verificacionId;
  final DateTime? expiraEn;
  final DateTime? reenviarEn;

  /// `true` cuando ya pasó `reenviarEn` del servidor.
  final bool puedeReenviar;

  /// Duración que dio el servidor en [FaseCodigoCelular.esperaPorIntentos].
  final Duration? espera;

  /// Solo en [FaseCodigoCelular.verificado].
  final TokenDeVerificacion? token;

  CodigoCelularEstado copiarCon({
    FaseCodigoCelular? fase,
    String? codigo,
    FallaCampoCodigo? fallaCampo,
    bool quitarFallaCampo = false,
    String? verificacionId,
    DateTime? expiraEn,
    DateTime? reenviarEn,
    bool? puedeReenviar,
    Duration? espera,
    TokenDeVerificacion? token,
  }) {
    return CodigoCelularEstado(
      fase: fase ?? this.fase,
      codigo: codigo ?? this.codigo,
      fallaCampo: quitarFallaCampo ? null : (fallaCampo ?? this.fallaCampo),
      verificacionId: verificacionId ?? this.verificacionId,
      expiraEn: expiraEn ?? this.expiraEn,
      reenviarEn: reenviarEn ?? this.reenviarEn,
      puedeReenviar: puedeReenviar ?? this.puedeReenviar,
      espera: espera ?? this.espera,
      token: token ?? this.token,
    );
  }

  @override
  String toString() =>
      'CodigoCelularEstado(fase: $fase, longitud: ${codigo.length}, '
      'fallaCampo: $fallaCampo)';
}

/// Cubit de «Escribe el código» (ADR 0045). El servidor decide vigencia,
/// espera e intentos; el cubit solo compara la hora con `reenviarEn` para
/// habilitar «Reenviar». Nada se guarda en disco ni se registra en logs.
class CodigoCelularCubit extends Cubit<CodigoCelularEstado> {
  CodigoCelularCubit({
    required VerificacionCodigoRepositorio repositorio,
    required AutocompletadoCodigo autocompletado,
    DateTime Function()? ahora,
  }) : _repositorio = repositorio,
       _autocompletado = autocompletado,
       _ahora = ahora ?? DateTime.now,
       super(const CodigoCelularEstado());

  static const longitudCodigo = 6;

  final VerificacionCodigoRepositorio _repositorio;
  final AutocompletadoCodigo _autocompletado;
  final DateTime Function() _ahora;

  StreamSubscription<String>? _suscripcion;
  Timer? _temporizador;
  String? _telefono;
  AppCuenta? _app;
  bool _confirmando = false;
  int _generacion = 0;

  /// Pide el código. Prepara el autocompletado ANTES de llamar al servidor.
  Future<void> iniciar(String telefono, AppCuenta app) async {
    _telefono = telefono;
    _app = app;
    final gen = ++_generacion;
    _temporizador?.cancel();
    emit(const CodigoCelularEstado(fase: FaseCodigoCelular.enviando));
    try {
      await _autocompletado.iniciar();
    } catch (_) {
      // El campo manual siempre queda de respaldo.
    }
    if (isClosed || gen != _generacion) return;
    await _suscripcion?.cancel();
    _suscripcion = _autocompletado.codigos.listen(_alLlegarCodigo);
    try {
      final r = await _repositorio.iniciar(telefono: telefono, app: app);
      if (isClosed || gen != _generacion) return;
      _esperar(r);
    } on VerificacionCodigoFalla catch (f) {
      if (isClosed || gen != _generacion) return;
      _falla(f);
    } catch (_) {
      if (isClosed || gen != _generacion) return;
      emit(state.copiarCon(fase: FaseCodigoCelular.errorGenerico));
    }
  }

  /// Guarda solo dígitos (máximo 6) y confirma solo al completar el código.
  void escribir(String texto) {
    if (state.fase != FaseCodigoCelular.esperandoCodigo || _confirmando) {
      return;
    }
    var digitos = texto.replaceAll(RegExp(r'\D'), '');
    if (digitos.length > longitudCodigo) {
      digitos = digitos.substring(0, longitudCodigo);
    }
    emit(state.copiarCon(codigo: digitos, quitarFallaCampo: true));
    if (digitos.length == longitudCodigo) unawaited(confirmar());
  }

  /// Envía el código completo; una sola vez por código.
  Future<void> confirmar() async {
    final id = state.verificacionId;
    if (_confirmando ||
        id == null ||
        state.fase != FaseCodigoCelular.esperandoCodigo ||
        state.codigo.length != longitudCodigo) {
      return;
    }
    _confirmando = true;
    final gen = _generacion;
    emit(state.copiarCon(fase: FaseCodigoCelular.verificando));
    try {
      final token = await _repositorio.confirmar(
        verificacionId: id,
        codigo: state.codigo,
      );
      if (isClosed || gen != _generacion) return;
      _temporizador?.cancel();
      emit(state.copiarCon(fase: FaseCodigoCelular.verificado, token: token));
    } on VerificacionCodigoInvalido {
      if (isClosed || gen != _generacion) return;
      emit(
        state.copiarCon(
          fase: FaseCodigoCelular.esperandoCodigo,
          fallaCampo: FallaCampoCodigo.codigoInvalido,
        ),
      );
    } on VerificacionCodigoFalla catch (f) {
      if (isClosed || gen != _generacion) return;
      _falla(f);
    } catch (_) {
      if (isClosed || gen != _generacion) return;
      emit(state.copiarCon(fase: FaseCodigoCelular.errorGenerico));
    } finally {
      _confirmando = false;
    }
  }

  /// Pide otro código. Solo si ya pasó `reenviarEn` del servidor.
  Future<void> reenviar() async {
    final id = state.verificacionId;
    final telefono = _telefono;
    final app = _app;
    if (id == null || telefono == null || app == null) return;
    if (state.fase != FaseCodigoCelular.esperandoCodigo ||
        !_yaSePuedeReenviar(state.reenviarEn)) {
      return;
    }
    final gen = _generacion;
    emit(
      CodigoCelularEstado(fase: FaseCodigoCelular.enviando, verificacionId: id),
    );
    try {
      final r = await _repositorio.reenviar(
        verificacionId: id,
        telefono: telefono,
        app: app,
      );
      if (isClosed || gen != _generacion) return;
      _esperar(r);
    } on VerificacionCodigoFalla catch (f) {
      if (isClosed || gen != _generacion) return;
      _falla(f);
    } catch (_) {
      if (isClosed || gen != _generacion) return;
      emit(state.copiarCon(fase: FaseCodigoCelular.errorGenerico));
    }
  }

  /// Salida «reintentar» de las fallas de red, canal, espera o desconocida.
  Future<void> reintentar() async {
    final telefono = _telefono;
    final app = _app;
    if (telefono == null || app == null) return;
    const reintentables = {
      FaseCodigoCelular.esperaPorIntentos,
      FaseCodigoCelular.canalNoDisponible,
      FaseCodigoCelular.sinConexion,
      FaseCodigoCelular.errorGenerico,
    };
    if (!reintentables.contains(state.fase)) return;
    final id = state.verificacionId;
    if (id != null && state.expiraEn != null) {
      // Falla al confirmar o reenviar: vuelve al campo con lo escrito.
      emit(state.copiarCon(fase: FaseCodigoCelular.esperandoCodigo));
      _programarReenvio(state.reenviarEn);
      if (state.codigo.length == longitudCodigo) await confirmar();
      return;
    }
    await iniciar(telefono, app);
  }

  /// Vuelve al estado inicial y descarta la verificación en curso.
  void cambiarNumero() {
    _generacion++;
    _confirmando = false;
    _temporizador?.cancel();
    _telefono = null;
    _app = null;
    emit(const CodigoCelularEstado());
  }

  void _alLlegarCodigo(String codigo) => escribir(codigo);

  void _esperar(VerificacionIniciada r) {
    final puede = _yaSePuedeReenviar(r.reenviarEn);
    emit(
      CodigoCelularEstado(
        fase: FaseCodigoCelular.esperandoCodigo,
        verificacionId: r.verificacionId,
        expiraEn: r.expiraEn,
        reenviarEn: r.reenviarEn,
        puedeReenviar: puede,
      ),
    );
    _programarReenvio(r.reenviarEn);
  }

  bool _yaSePuedeReenviar(DateTime? reenviarEn) =>
      reenviarEn != null && !_ahora().isBefore(reenviarEn);

  void _programarReenvio(DateTime? reenviarEn) {
    _temporizador?.cancel();
    if (reenviarEn == null || _yaSePuedeReenviar(reenviarEn)) return;
    _temporizador = Timer(reenviarEn.difference(_ahora()), () {
      if (!isClosed && state.fase == FaseCodigoCelular.esperandoCodigo) {
        emit(state.copiarCon(puedeReenviar: true));
      }
    });
  }

  void _falla(VerificacionCodigoFalla f) {
    _temporizador?.cancel();
    switch (f) {
      case VerificacionSinConexion():
        emit(state.copiarCon(fase: FaseCodigoCelular.sinConexion));
      case VerificacionCodigoInvalido():
        emit(
          state.copiarCon(
            fase: FaseCodigoCelular.esperandoCodigo,
            fallaCampo: FallaCampoCodigo.codigoInvalido,
          ),
        );
      case VerificacionDemasiadosIntentos(:final espera):
        emit(
          state.copiarCon(
            fase: FaseCodigoCelular.esperaPorIntentos,
            espera: espera,
          ),
        );
      case VerificacionCanalNoDisponible():
        emit(state.copiarCon(fase: FaseCodigoCelular.canalNoDisponible));
      case VerificacionErrorDesconocido():
        emit(state.copiarCon(fase: FaseCodigoCelular.errorGenerico));
    }
  }

  @override
  Future<void> close() async {
    _temporizador?.cancel();
    await _suscripcion?.cancel();
    await _autocompletado.detener();
    return super.close();
  }
}
