import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';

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

  /// El canal de envío no está disponible; salida «reintentar».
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
    this.esperaHasta,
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

  /// Instante en que termina la espera (reloj del cubit + [espera]).
  final DateTime? esperaHasta;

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
    DateTime? esperaHasta,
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
      esperaHasta: esperaHasta ?? this.esperaHasta,
      token: token ?? this.token,
    );
  }

  // Sin toString propio: el texto por defecto nunca incluye el código.
}

/// Cubit de «Escribe el código» (ADR 0045). El servidor decide vigencia,
/// espera e intentos; el cubit solo compara la hora con `reenviarEn` para
/// habilitar «Reenviar». Nada se guarda en disco ni se registra en logs.
class CodigoCelularCubit extends Cubit<CodigoCelularEstado> {
  CodigoCelularCubit({
    required VerificacionCodigoRepositorio repositorio,
    DateTime Function()? ahora,
  }) : _repositorio = repositorio,
       _ahora = ahora ?? DateTime.now,
       super(const CodigoCelularEstado());

  static const longitudCodigo = 6;

  final VerificacionCodigoRepositorio _repositorio;
  final DateTime Function() _ahora;

  Timer? _temporizador;
  StreamSubscription<String>? _automatico;
  StreamSubscription<TokenDeVerificacion>? _instantaneo;
  String? _telefono;
  AppCuenta? _app;
  bool _confirmando = false;
  int _generacion = 0;

  /// Último código que el servidor rechazó; no se vuelve a enviar idéntico.
  /// Solo en memoria.
  String? _ultimoRechazado;

  /// Código escrito antes de que el servidor respondiera.
  /// Solo en memoria; nunca en disco ni en [toString].
  String? _codigoPendiente;

  /// Pide el código al servidor.
  Future<void> iniciar(String telefono, AppCuenta app) async {
    if (isClosed) return;
    _telefono = telefono;
    _app = app;
    final gen = ++_generacion;
    _confirmando = false;
    _ultimoRechazado = null;
    _codigoPendiente = null;
    _temporizador?.cancel();
    unawaited(_automatico?.cancel());
    unawaited(_instantaneo?.cancel());
    emit(const CodigoCelularEstado(fase: FaseCodigoCelular.enviando));
    try {
      final r = await _repositorio.iniciar(telefono: telefono, app: app);
      if (isClosed || gen != _generacion) return;
      _esperar(r);
    } on VerificacionCodigoFalla catch (f) {
      if (isClosed || gen != _generacion) return;
      _codigoPendiente = null;
      _falla(f);
    } catch (_) {
      if (isClosed || gen != _generacion) return;
      _codigoPendiente = null;
      emit(state.copiarCon(fase: FaseCodigoCelular.errorGenerico));
    }
  }

  /// Guarda solo dígitos (máximo 6) y confirma solo al completar el código.
  void escribir(String texto) {
    if (isClosed) return;
    var digitos = texto.replaceAll(RegExp(r'\D'), '');
    if (digitos.length > longitudCodigo) {
      digitos = digitos.substring(0, longitudCodigo);
    }
    if (state.fase == FaseCodigoCelular.enviando) {
      // El servidor aún no respondió: se aplica al pasar a esperandoCodigo.
      if (digitos.isNotEmpty) _codigoPendiente = digitos;
      return;
    }
    if (state.fase != FaseCodigoCelular.esperandoCodigo || _confirmando) {
      return;
    }
    if (digitos.isNotEmpty && digitos == _ultimoRechazado) return;
    _ultimoRechazado = null;
    emit(state.copiarCon(codigo: digitos, quitarFallaCampo: true));
    if (digitos.length == longitudCodigo) unawaited(confirmar());
  }

  /// Envía el código completo; una sola vez por código.
  Future<void> confirmar() async {
    final id = state.verificacionId;
    if (isClosed ||
        _confirmando ||
        id == null ||
        state.fase != FaseCodigoCelular.esperandoCodigo ||
        state.codigo.length != longitudCodigo ||
        state.codigo == _ultimoRechazado) {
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
      _alCampoConCodigoInvalido();
    } on VerificacionCodigoFalla catch (f) {
      if (isClosed || gen != _generacion) return;
      _falla(f);
    } catch (_) {
      if (isClosed || gen != _generacion) return;
      emit(state.copiarCon(fase: FaseCodigoCelular.errorGenerico));
    } finally {
      if (gen == _generacion) _confirmando = false;
    }
  }

  /// Pide otro código. Solo si ya pasó `reenviarEn` del servidor.
  Future<void> reenviar() async {
    if (isClosed) return;
    final id = state.verificacionId;
    final telefono = _telefono;
    final app = _app;
    if (id == null || telefono == null || app == null) return;
    if (state.fase != FaseCodigoCelular.esperandoCodigo ||
        !_yaSePuedeReenviar(state.reenviarEn)) {
      return;
    }
    final gen = _generacion;
    _codigoPendiente = null;
    _ultimoRechazado = null;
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
      _codigoPendiente = null;
      _falla(f);
    } catch (_) {
      if (isClosed || gen != _generacion) return;
      _codigoPendiente = null;
      emit(state.copiarCon(fase: FaseCodigoCelular.errorGenerico));
    }
  }

  /// Salida «reintentar» de las fallas de red, canal, espera o desconocida.
  Future<void> reintentar() async {
    final telefono = _telefono;
    final app = _app;
    if (isClosed || telefono == null || app == null) return;
    const reintentables = {
      FaseCodigoCelular.esperaPorIntentos,
      FaseCodigoCelular.canalNoDisponible,
      FaseCodigoCelular.sinConexion,
      FaseCodigoCelular.errorGenerico,
    };
    if (!reintentables.contains(state.fase)) return;
    final id = state.verificacionId;
    // `reenviarEn` llega con todo envío hecho (Firebase no informa el
    // vencimiento): la falla fue al confirmar, no al pedir el código.
    if (id != null && state.reenviarEn != null) {
      // Falla al confirmar o reenviar: vuelve al campo con lo escrito.
      _volverAlCampo();
      if (state.codigo.length == longitudCodigo) await confirmar();
      return;
    }
    await iniciar(telefono, app);
  }

  /// Vuelve al estado inicial y descarta la verificación en curso.
  void cambiarNumero() {
    _generacion++;
    _confirmando = false;
    _ultimoRechazado = null;
    _codigoPendiente = null;
    _temporizador?.cancel();
    unawaited(_automatico?.cancel());
    unawaited(_instantaneo?.cancel());
    _telefono = null;
    _app = null;
    if (!isClosed) emit(const CodigoCelularEstado());
  }

  /// Vuelve al campo del código: recalcula «Reenviar» con el reloj y
  /// reprograma el temporizador si falta tiempo.
  void _volverAlCampo({FallaCampoCodigo? falla}) {
    emit(
      state.copiarCon(
        fase: FaseCodigoCelular.esperandoCodigo,
        fallaCampo: falla,
        puedeReenviar: _yaSePuedeReenviar(state.reenviarEn),
      ),
    );
    _programarReenvio(state.reenviarEn);
  }

  void _alCampoConCodigoInvalido() {
    _ultimoRechazado = state.codigo;
    _volverAlCampo(falla: FallaCampoCodigo.codigoInvalido);
  }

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
    unawaited(_automatico?.cancel());
    final gen = _generacion;
    // Android con Firebase: el código leído del SMS llena la casilla y, con
    // los 6 dígitos, se confirma solo (ADR 0050).
    _automatico = r.codigoAutomatico?.listen((codigo) {
      if (isClosed || gen != _generacion) return;
      escribir(codigo);
    });
    unawaited(_instantaneo?.cancel());
    // Android con Firebase, verificación instantánea: sin código que
    // escribir, el celular ya quedó verificado (ADR 0050).
    _instantaneo = r.verificadoAutomatico?.listen(
      (token) {
        if (isClosed || gen != _generacion || _confirmando) return;
        if (state.fase != FaseCodigoCelular.esperandoCodigo) return;
        _temporizador?.cancel();
        emit(state.copiarCon(fase: FaseCodigoCelular.verificado, token: token));
      },
      onError: (Object e) {
        if (isClosed || gen != _generacion || _confirmando) return;
        if (state.fase != FaseCodigoCelular.esperandoCodigo) return;
        // Sin verificación instantánea queda el código del SMS: solo se
        // avisa lo que impide seguir.
        if (e is VerificacionCodigoFalla && e is! VerificacionCodigoInvalido) {
          _falla(e);
        }
      },
    );
    final pendiente = _codigoPendiente;
    _codigoPendiente = null;
    if (pendiente != null) escribir(pendiente);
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
        _alCampoConCodigoInvalido();
      case VerificacionDemasiadosIntentos(:final espera):
        emit(
          state.copiarCon(
            fase: FaseCodigoCelular.esperaPorIntentos,
            espera: espera,
            esperaHasta: _ahora().add(espera),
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
    _generacion++;
    _codigoPendiente = null;
    _ultimoRechazado = null;
    _temporizador?.cancel();
    await _automatico?.cancel();
    await _instantaneo?.cancel();
    await super.close();
  }
}
