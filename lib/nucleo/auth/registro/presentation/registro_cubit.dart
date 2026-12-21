import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:agroya/nucleo/auth/acceso/domain/acceso_repositorio.dart';
import 'package:agroya/nucleo/auth/cuenta/domain/entrada_con_celular.dart';
import 'package:agroya/nucleo/auth/cuenta/domain/verificacion_codigo.dart'
    show TokenDeVerificacion, esCorreoDestino;
import 'package:agroya/nucleo/auth/prerregistro_store.dart';
import 'package:agroya/nucleo/auth/registro/domain/registro_con_celular.dart';
import 'package:agroya/nucleo/auth/registro/presentation/registro_estado.dart';
import 'package:agroya/nucleo/legal/domain/legal.dart';

export 'package:agroya/nucleo/auth/registro/presentation/registro_estado.dart';

/// Registro con el contacto verificado, sin usuario ni contraseña
/// (ADR 0045), común a las dos apps (ADR 0060, fase 1c). Solo orquesta: el
/// código lo pide y verifica el `CodigoCelularCubit` de la pantalla, que
/// entrega el token a [codigoVerificado]. El servidor decide todo lo demás.
///
/// El uuid y el nombre del dispositivo los resuelve el [AccesoRepositorio]
/// de la app; las versiones legales salen de [LegalRepositorio]. El token
/// vive solo en la memoria de este cubit: no va al estado, a logs ni a
/// preferencias.
///
/// Con [entrar] es la entrada (ADR 0045, etapa 3): empieza por el contacto
/// y, con el código confirmado, abre la sesión con `entrarConCelular`. Si
/// no tiene cuenta, sigue al nombre y crea la cuenta con el mismo token.
class RegistroCubit<S extends SesionDeAcceso> extends Cubit<RegistroEstado<S>> {
  RegistroCubit({
    required AccesoRepositorio<S, Object?> acceso,
    required LegalRepositorio legal,
    required PrerregistroStore prerregistro,
    this.entrar = false,
    this.editarNombre = false,
  }) : _acceso = acceso,
       _legal = legal,
       _prerregistro = prerregistro,
       super(RegistroEstado<S>());

  final AccesoRepositorio<S, Object?> _acceso;
  final LegalRepositorio _legal;
  final PrerregistroStore _prerregistro;

  /// Entrada por celular en lugar del registro.
  final bool entrar;

  /// Retomar un registro a medias con «Editar»: empieza en el nombre con lo
  /// guardado, aunque ya haya nombre (ADR 0045, nota 2026-12-15).
  final bool editarNombre;

  /// Hay un token de verificación en memoria (el celular ya se verificó).
  bool get conToken => _token != null;

  TokenDeVerificacion? _token;
  bool _enVuelo = false;

  void _emitir(RegistroEstado<S> nuevo) {
    if (!isClosed) emit(nuevo);
  }

  /// Lee lo guardado y las versiones vigentes; retoma en `celular` (con el
  /// celular guardado ya cargado) si ya había nombre, y en `nombre` si no o
  /// con [editarNombre].
  Future<void> cargar() async {
    if (_enVuelo) return;
    _enVuelo = true;
    try {
      Prerregistro? guardado;
      try {
        guardado = await _prerregistro.leer();
      } on Object {
        guardado = null; // se trata como «sin prerregistro»
      }
      VersionesLegales? vigentes;
      FallaRegistro? falla;
      try {
        vigentes = await _legal.vigentes();
      } on LegalExcepcion catch (e) {
        falla = e.motivo == MotivoFalloLegal.sinConexion
            ? FallaRegistro.sinConexion
            : FallaRegistro.versionesNoDisponibles;
      } on Object {
        falla = FallaRegistro.versionesNoDisponibles;
      }
      final hayNombre = guardado != null && guardado.nombre.isNotEmpty;
      _emitir(
        state.copiarCon(
          paso: entrar || (hayNombre && !editarNombre)
              ? PasoRegistro.celular
              : PasoRegistro.nombre,
          nombre: guardado?.nombre,
          apellido: guardado?.apellido,
          // La entrada pide el número de quien ingresa: no lo precarga.
          telefono: entrar ? null : guardado?.telefono,
          vigentes: vigentes,
          falla: falla,
          quitarFalla: falla == null,
        ),
      );
    } finally {
      _enVuelo = false;
    }
  }

  Future<void> confirmarNombre(String nombre, String apellido) async {
    await _prerregistro.guardar(nombre: nombre, apellido: apellido);
    if (state.sinCuenta && _token != null) {
      // El celular ya está verificado: se crea la cuenta sin pedirlo otra vez.
      _emitir(
        state.copiarCon(
          nombre: nombre.trim(),
          apellido: apellido.trim(),
          quitarFalla: true,
        ),
      );
      return _registrar();
    }
    _emitir(
      state.copiarCon(
        paso: PasoRegistro.celular,
        nombre: nombre.trim(),
        apellido: apellido.trim(),
        quitarFalla: true,
        yaTieneCuenta: false,
      ),
    );
  }

  /// El otro contacto opcional del registro, ya normalizado (`null` si quedó
  /// vacío). No se verifica acá: va sin verificar al crear la cuenta.
  void otroContacto(String? valor) {
    _emitir(state.copiarCon(otroContacto: valor ?? ''));
  }

  /// La cédula de identidad del registro, ya recortada.
  void cedula(String valor) {
    _emitir(state.copiarCon(cedula: valor.trim()));
  }

  /// La empresa o razón social opcional, ya recortada.
  void empresa(String valor) {
    _emitir(state.copiarCon(empresa: valor.trim()));
  }

  /// [telefono] llega normalizado. El envío del código lo hace el
  /// `CodigoCelularCubit` de la pantalla.
  void confirmarCelular(String telefono) {
    _token = null;
    // En el registro el celular se guarda para retomarlo si la persona cierra
    // la app antes de escribir el código.
    if (!entrar) unawaited(_guardarTelefono(telefono));
    _emitir(
      state.copiarCon(
        paso: PasoRegistro.codigo,
        telefono: telefono,
        quitarFalla: true,
        yaTieneCuenta: false,
      ),
    );
  }

  Future<void> _guardarTelefono(String telefono) async {
    try {
      await _prerregistro.guardarTelefono(telefono);
    } on Object {
      // Sin efecto: solo se pierde la opción de retomar con el número.
    }
  }

  Future<void> _borrarPrerregistro() async {
    try {
      await _prerregistro.borrar();
    } on Object {
      // Sin efecto sobre el estado; cerrar sesión también lo descarta.
    }
  }

  void aceptar({bool? mayorDeEdad, bool? terminos, bool? privacidad}) {
    _emitir(
      state.copiarCon(
        mayorDeEdad: mayorDeEdad,
        aceptaTerminos: terminos,
        aceptaPrivacidad: privacidad,
      ),
    );
  }

  /// Crea la cuenta con el token de la verificación del celular.
  /// En la entrada, primero intenta abrir la sesión.
  Future<void> codigoVerificado(TokenDeVerificacion token) {
    _token = token;
    if (entrar && !state.sinCuenta) return _entrar();
    return _registrar();
  }

  Future<void> _entrar() async {
    if (_enVuelo) return;
    final token = _token;
    if (token == null) return;
    _enVuelo = true;
    _emitir(
      state.copiarCon(
        paso: PasoRegistro.creando,
        enviando: true,
        quitarFalla: true,
      ),
    );
    try {
      final r = await _acceso.entrarConCelular(token);
      switch (r) {
        case EntradaConCelularAbierta(:final sesion):
          _token = null;
          // Ingresó a una cuenta que ya existe: no queda registro a medias.
          await _borrarPrerregistro();
          _emitir(
            state.copiarCon(
              paso: PasoRegistro.listo,
              enviando: false,
              sesion: sesion,
            ),
          );
        case EntradaConCelularSinCuenta():
          // El token no se gastó: sirve para crear la cuenta.
          _emitir(
            state.copiarCon(
              paso: PasoRegistro.nombre,
              enviando: false,
              sinCuenta: true,
            ),
          );
        case EntradaConCelularFallida(:final motivo, :final esperaSegundos):
          _emitir(_conFallaDeEntrada(motivo, esperaSegundos));
      }
    } on Object {
      _emitir(_fallo(FallaRegistro.desconocida, PasoRegistro.codigo));
    } finally {
      _enVuelo = false;
    }
  }

  RegistroEstado<S> _conFallaDeEntrada(
    MotivoFallaEntradaConCelular motivo,
    int? espera,
  ) {
    if (motivo == MotivoFallaEntradaConCelular.tokenInvalido) {
      _token = null;
      return _fallo(FallaRegistro.tokenInvalido, PasoRegistro.celular);
    }
    final falla = switch (motivo) {
      MotivoFallaEntradaConCelular.cuentaDeshabilitada =>
        FallaRegistro.cuentaDeshabilitada,
      MotivoFallaEntradaConCelular.telefonoEnConflicto =>
        FallaRegistro.telefonoEnConflicto,
      MotivoFallaEntradaConCelular.cuentaAjena => FallaRegistro.cuentaAjena,
      MotivoFallaEntradaConCelular.demasiadosIntentos =>
        FallaRegistro.demasiadosIntentos,
      MotivoFallaEntradaConCelular.noDisponible => FallaRegistro.noDisponible,
      MotivoFallaEntradaConCelular.sinConexion => FallaRegistro.sinConexion,
      MotivoFallaEntradaConCelular.tokenInvalido ||
      MotivoFallaEntradaConCelular.desconocido => FallaRegistro.desconocida,
    };
    return _fallo(falla, PasoRegistro.codigo, espera: espera);
  }

  /// Vuelve a intentar lo último que falló. Con un token en memoria repite el
  /// registro (p. ej. tras aceptar las versiones nuevas); sin él, recarga.
  Future<void> reintentar() {
    if (_token != null) {
      return entrar && !state.sinCuenta ? _entrar() : _registrar();
    }
    if (state.paso == PasoRegistro.nombre || state.vigentes == null) {
      return cargar();
    }
    _emitir(state.copiarCon(quitarFalla: true));
    return Future<void>.value();
  }

  Future<void> _registrar() async {
    if (_enVuelo) return;
    final token = _token;
    final vigentes = state.vigentes;
    if (token == null) return;
    if (vigentes == null || !state.aceptado) {
      _emitir(
        state.copiarCon(
          paso: PasoRegistro.codigo,
          falla: vigentes == null
              ? FallaRegistro.versionesNoDisponibles
              : FallaRegistro.aceptacionIncompleta,
        ),
      );
      return;
    }
    _enVuelo = true;
    _emitir(
      state.copiarCon(
        paso: PasoRegistro.creando,
        enviando: true,
        quitarFalla: true,
      ),
    );
    try {
      final r = await _acceso.registrarConCelular(
        DatosRegistroConCelular(
          token: token,
          nombre: state.nombre,
          apellido: state.apellido,
          aceptacion: AceptacionLegal.de(vigentes),
          telefono: _otroDeTipo(correo: false),
          correo: _otroDeTipo(correo: true),
          cedula: state.cedula.isEmpty ? null : state.cedula,
          empresa: state.empresa.isEmpty ? null : state.empresa,
        ),
      );
      _token = null;
      _emitir(
        state.copiarCon(
          paso: PasoRegistro.listo,
          enviando: false,
          sesion: r.sesion,
          cuentaCreada: true,
        ),
      );
      // La cuenta ya existe: si el borrado falla se ignora.
      await _borrarPrerregistro();
    } on RegistroConCelularFalla catch (f) {
      _emitir(_conFalla(f));
    } on Object {
      _emitir(_fallo(FallaRegistro.desconocida, PasoRegistro.codigo));
    } finally {
      _enVuelo = false;
    }
  }

  /// El otro contacto si es del tipo pedido y distinto del verificado.
  String? _otroDeTipo({required bool correo}) {
    final otro = state.otroContacto;
    if (otro.isEmpty || esCorreoDestino(otro) != correo) return null;
    if (esCorreoDestino(state.telefono) == correo) return null;
    return otro;
  }

  RegistroEstado<S> _fallo(
    FallaRegistro falla,
    PasoRegistro paso, {
    int? espera,
  }) => state.copiarCon(
    paso: paso,
    enviando: false,
    falla: falla,
    esperaSegundos: espera,
  );

  RegistroEstado<S> _conFalla(RegistroConCelularFalla f) {
    switch (f) {
      case RegistroCuentaYaRegistrada():
        // El prerregistro se conserva: la persona solo inicia sesión.
        _token = null;
        return state.copiarCon(
          paso: PasoRegistro.celular,
          enviando: false,
          yaTieneCuenta: true,
          quitarFalla: true,
        );
      case RegistroTokenInvalido():
        // También cubre el token vencido (30 min): hay que verificar otra vez.
        _token = null;
        return _fallo(FallaRegistro.tokenInvalido, PasoRegistro.celular);
      case RegistroVersionLegalDesactualizada(:final vigentes):
        // Se conserva el token: si ya venció, el servidor responderá token
        // inválido y se verifica el celular de nuevo.
        return state.copiarCon(
          paso: PasoRegistro.codigo,
          enviando: false,
          vigentes: vigentes,
          mayorDeEdad: false,
          aceptaTerminos: false,
          aceptaPrivacidad: false,
          falla: FallaRegistro.versionLegalDesactualizada,
        );
      case RegistroDemasiadosIntentos(:final esperaSegundos):
        return _fallo(
          FallaRegistro.demasiadosIntentos,
          PasoRegistro.codigo,
          espera: esperaSegundos,
        );
      case RegistroNoDisponible():
        return _fallo(FallaRegistro.noDisponible, PasoRegistro.codigo);
      case RegistroSinConexion():
        return _fallo(FallaRegistro.sinConexion, PasoRegistro.codigo);
      case RegistroDesconocido():
        return _fallo(FallaRegistro.desconocida, PasoRegistro.codigo);
    }
  }

  /// Un paso atrás sin perder lo escrito.
  void volver() {
    final anterior = switch (state.paso) {
      PasoRegistro.codigo || PasoRegistro.creando => PasoRegistro.celular,
      // La entrada empieza en el celular: no hay paso anterior.
      PasoRegistro.celular => entrar ? state.paso : PasoRegistro.nombre,
      _ => state.paso,
    };
    if (anterior == state.paso || state.enviando) return;
    _token = null;
    _emitir(
      state.copiarCon(
        paso: anterior,
        quitarFalla: true,
        yaTieneCuenta: false,
        sinCuenta: false,
      ),
    );
  }

  /// Vuelve a pedir el celular para corregirlo; descarta la verificación.
  void cambiarNumero() {
    if (state.enviando) return;
    _token = null;
    _emitir(
      state.copiarCon(
        paso: PasoRegistro.celular,
        quitarFalla: true,
        yaTieneCuenta: false,
        sinCuenta: false,
      ),
    );
  }
}
