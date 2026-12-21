import 'package:agroya/nucleo/auth/acceso/domain/acceso_repositorio.dart';
import 'package:agroya/nucleo/auth/cuenta/domain/entrada_con_celular.dart';
import 'package:agroya/nucleo/auth/cuenta/domain/verificacion_codigo.dart'
    show TokenDeVerificacion;
import 'package:agroya/nucleo/auth/registro/domain/registro_con_celular.dart';

/// Acceso en memoria del modo demo (ADR 0010), común a las dos apps
/// (ADR 0060, fase 1b). No hay cuentas reales: se entra y se registra con el
/// contacto verificado, y unos tokens fijos ([tokenInvalidoDemo],
/// [tokenCuentaExistenteDemo], [tokenSinCuentaDemo]) permiten ver los
/// estados de error. Cada app pone su persona ficticia ([sesionBase]), cómo
/// queda la sesión de un registro y dónde la guarda su almacén demo.
class AccesoDemo<S extends SesionDeAcceso, P>
    implements AccesoRepositorio<S, P> {
  AccesoDemo({
    required this.sesionBase,
    required S Function(DatosRegistroConCelular datos) sesionRegistrada,
    required this.siguienteTrasRegistro,
    required S? Function() leerSesion,
    required void Function(S? sesion) guardarSesion,
    this.latencia = const Duration(milliseconds: 700),
    bool onboardingVisto = false,
    bool sesionIniciada = false,
  }) : _sesionRegistrada = sesionRegistrada,
       _leer = leerSesion,
       _guardar = guardarSesion,
       _onboardingVisto = onboardingVisto {
    if (sesionIniciada) _guardar(sesionBase);
  }

  /// Token de verificación que el demo rechaza como
  /// `token_de_verificacion_invalido`.
  static const tokenInvalidoDemo = 'token-invalido';

  /// Token de verificación que el demo trata como un contacto que ya tiene
  /// cuenta (`409 cuenta_ya_registrada`). Cualquier otro token crea la cuenta.
  static const tokenCuentaExistenteDemo = 'token-ya-registrado';

  /// Token de verificación de un contacto sin cuenta: entrar con él devuelve
  /// `404 sin_cuenta`. [tokenInvalidoDemo] devuelve token inválido y
  /// cualquier otro entra a la cuenta de [sesionBase].
  static const tokenSinCuentaDemo = 'token-sin-cuenta';

  /// La persona ficticia de los datos demo.
  final S sesionBase;

  /// Lo que sigue tras el registro demo.
  final P siguienteTrasRegistro;

  final S Function(DatosRegistroConCelular datos) _sesionRegistrada;
  final S? Function() _leer;
  final void Function(S? sesion) _guardar;
  final Duration latencia;
  bool _onboardingVisto;

  @override
  Future<S?> sesionActual() async => _leer();

  @override
  Future<bool> onboardingVisto() async => _onboardingVisto;

  @override
  Future<void> marcarOnboardingVisto() async => _onboardingVisto = true;

  @override
  Future<RegistroConCelularResultado<S, P>> registrarConCelular(
    DatosRegistroConCelular datos,
  ) async {
    await Future<void>.delayed(latencia);
    switch (datos.token.valor) {
      case tokenInvalidoDemo:
        throw const RegistroTokenInvalido();
      case tokenCuentaExistenteDemo:
        throw const RegistroCuentaYaRegistrada();
    }
    final sesion = _sesionRegistrada(datos);
    _guardar(sesion);
    return RegistroConCelularResultado(
      sesion: sesion,
      siguiente: siguienteTrasRegistro,
    );
  }

  @override
  Future<EntradaConCelularResultado<S>> entrarConCelular(
    TokenDeVerificacion token,
  ) async {
    await Future<void>.delayed(latencia);
    switch (token.valor) {
      case tokenSinCuentaDemo:
        return const EntradaConCelularSinCuenta();
      case tokenInvalidoDemo:
        return const EntradaConCelularFallida(
          MotivoFallaEntradaConCelular.tokenInvalido,
        );
    }
    _guardar(sesionBase);
    return EntradaConCelularAbierta(sesion: sesionBase, falta: const []);
  }

  @override
  Future<void> cerrarSesion() async => _guardar(null);
}
