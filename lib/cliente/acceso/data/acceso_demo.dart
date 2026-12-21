import 'package:agroya/nucleo/auth/registro/domain/registro_con_celular.dart';
import '../../../nucleo/auth/cuenta/domain/entrada_con_celular.dart';
import '../../../nucleo/auth/cuenta/domain/verificacion_codigo.dart'
    show TokenDeVerificacion;
import '../../../nucleo/marketplace/demo/datos_demo.dart';
import '../../demo/almacen_demo_cliente.dart';
import '../domain/acceso_repositorio.dart';

/// Acceso en memoria del modo demo (ADR 0010). No hay cuentas reales: se
/// entra y se registra con el celular verificado, y unos tokens fijos
/// ([tokenInvalidoDemo], [tokenCuentaExistenteDemo], [tokenSinCuentaDemo])
/// permiten ver los estados de error.
class AccesoDemo implements AccesoRepositorio {
  AccesoDemo(
    this._almacen, {
    this.latencia = const Duration(milliseconds: 700),
    bool onboardingVisto = false,
    bool sesionIniciada = false,
  }) : _onboardingVisto = onboardingVisto {
    if (sesionIniciada) _almacen.sesion = sesionBase;
  }

  /// Token de verificación que el demo rechaza como `token_de_verificacion_invalido`.
  static const tokenInvalidoDemo = 'token-invalido';

  /// Token de verificación que el demo trata como un celular que ya tiene
  /// cuenta (`409 cuenta_ya_registrada`). Cualquier otro token crea la cuenta.
  static const tokenCuentaExistenteDemo = 'token-ya-registrado';

  /// Token de verificación de un celular sin cuenta: entrar con él devuelve
  /// `404 sin_cuenta`. [tokenInvalidoDemo] devuelve token inválido y
  /// cualquier otro entra a la cuenta de [sesionBase].
  static const tokenSinCuentaDemo = 'token-sin-cuenta';

  /// El cliente ficticio de los datos demo.
  static const sesionBase = SesionCliente(
    nombre: DatosDemo.clienteNombre,
    empresa: DatosDemo.clienteEmpresa,
    usuario: 'hugo.antelo',
    telefono: '+591 7712 3456',
  );

  final AlmacenDemoCliente _almacen;
  final Duration latencia;
  bool _onboardingVisto;

  @override
  Future<SesionCliente?> sesionActual() async => _almacen.sesion;

  @override
  Future<bool> onboardingVisto() async => _onboardingVisto;

  @override
  Future<void> marcarOnboardingVisto() async => _onboardingVisto = true;

  @override
  Future<RegistroClienteResultado> registrarConCelular(
    DatosRegistroConCelular datos,
  ) async {
    await Future<void>.delayed(latencia);
    switch (datos.token.valor) {
      case tokenInvalidoDemo:
        throw const RegistroTokenInvalido();
      case tokenCuentaExistenteDemo:
        throw const RegistroCuentaYaRegistrada();
    }
    final sesion = SesionCliente(
      nombre: '${datos.nombre.trim()} ${datos.apellido.trim()}',
      usuario: '',
      telefono: sesionBase.telefono,
    );
    _almacen.sesion = sesion;
    return RegistroClienteResultado(
      sesion: sesion,
      siguiente: const [
        PasoPendienteRegistro.documento,
        PasoPendienteRegistro.correo,
      ],
    );
  }

  @override
  Future<EntradaConCelularResultado<SesionCliente>> entrarConCelular(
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
    _almacen.sesion = sesionBase;
    return const EntradaConCelularAbierta(sesion: sesionBase, falta: []);
  }

  @override
  Future<void> cerrarSesion() async => _almacen.sesion = null;
}
