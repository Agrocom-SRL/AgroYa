// Alta del operador independiente con el celular verificado, la mayoría de
// edad y las versiones legales: el cubit del registro crea la cuenta con
// `registrarConCelular` (el cuerpo y los códigos de la API se prueban en
// `registro_con_celular_test.dart`), retoma tras un
// `422 version_legal_desactualizada` y pide verificar el celular otra vez si
// el token ya no sirve.

import 'dart:typed_data';

import 'package:agroya/nucleo/auth/cuenta/domain/entrada_con_celular.dart';
import 'package:agroya/nucleo/auth/cuenta/domain/verificacion_codigo.dart';
import 'package:agroya/l10n/app_localizations_es.dart';
import 'package:agroya/nucleo/auth/registro/domain/registro_con_celular.dart';
import 'package:agroya/nucleo/camara/selector_imagen.dart';
import 'package:agroya/nucleo/legal/data/legal_demo.dart';
import 'package:agroya/nucleo/legal/domain/legal.dart';
import 'package:agroya/operador/acceso/domain/acceso_proveedor.dart';
import 'package:agroya/operador/acceso/presentation/registro_cubit.dart';
import 'package:flutter_test/flutter_test.dart';

DatosRegistroConCelular _datos({String terminos = '2026-3'}) =>
    DatosRegistroConCelular(
      token: const TokenDeVerificacion('tok-wa'),
      nombre: 'Carlos',
      apellido: 'Mamani',
      aceptacion: AceptacionLegal(
        terminosVersion: terminos,
        privacidadVersion: '2026-3',
      ),
    );

class _AccesoQueRechaza implements AccesoOperador {
  @override
  Future<bool> onboardingVisto() async => true;

  @override
  Future<void> marcarOnboardingVisto() async {}

  _AccesoQueRechaza(this.falla);

  Object? falla;
  final enviados = <DatosRegistroConCelular>[];

  @override
  Future<SesionProveedor?> sesionActual() async => null;

  @override
  Future<RegistroProveedorResultado> registrarConCelular(
    DatosRegistroConCelular datos,
  ) async {
    enviados.add(datos);
    final f = falla;
    if (f != null) {
      falla = null;
      throw f;
    }
    return const RegistroProveedorResultado(
      sesion: SesionProveedor(
        nombre: 'Carlos Mamani',
        usuario: '',
        rol: 'operador',
      ),
      siguiente: null,
    );
  }

  @override
  Future<EntradaConCelularResultado<SesionProveedor>> entrarConCelular(
    TokenDeVerificacion token,
  ) => throw UnimplementedError();

  @override
  Future<void> cerrarSesion() async {}
}

class _Drones implements RegistroDronesRepositorio {
  @override
  Future<int> registrarDron(DatosDron datos) async => 1;

  @override
  Future<void> subirFoto(int dronId, FotoDronLista foto) async {}
}

class _Imagenes implements SelectorImagen {
  @override
  Future<Uint8List?> tomarFoto() async => null;

  @override
  Future<Uint8List?> elegirDeGaleria() async => null;

  @override
  Future<Uint8List?> tomarSelfie() async => null;
}

RegistroCubit _cubit(AccesoOperador acceso) => RegistroCubit(
  l10n: AppLocalizationsEs(),
  acceso: acceso,
  drones: _Drones(),
  selector: _Imagenes(),
);

void main() {
  group('RegistroCubit', () {
    test('crea la cuenta con el celular verificado y pasa al dron', () async {
      final acceso = _AccesoQueRechaza(null);
      final cubit = _cubit(acceso);
      addTearDown(cubit.close);
      await cubit.crearCuenta(_datos());
      expect(cubit.state.paso, PasoRegistro.dron);
      expect(cubit.state.enviando, isFalse);
      expect(acceso.enviados.single.token.valor, 'tok-wa');
      // La cuenta ya existe: volver a pedirla no la crea dos veces.
      await cubit.crearCuenta(_datos());
      expect(acceso.enviados, hasLength(1));
    });

    test('versión desactualizada: no avanza, deja las vigentes nuevas y '
        'reintentar con las nuevas crea la cuenta', () async {
      final acceso = _AccesoQueRechaza(
        const RegistroVersionLegalDesactualizada(LegalDemo.vigentesNuevasDemo),
      );
      final cubit = _cubit(acceso);
      addTearDown(cubit.close);
      await cubit.crearCuenta(_datos());
      expect(cubit.state.paso, PasoRegistro.cuenta);
      expect(cubit.state.enviando, isFalse);
      expect(cubit.state.mensaje, isNull);
      expect(cubit.state.vigentesNuevas, LegalDemo.vigentesNuevasDemo);

      await cubit.crearCuenta(_datos(terminos: '2026-4'));
      expect(cubit.state.vigentesNuevas, isNull);
      expect(cubit.state.paso, PasoRegistro.dron);
      expect(acceso.enviados.last.aceptacion.terminosVersion, '2026-4');
    });

    test('409 cuenta ya registrada: avisa sin mensaje de error', () async {
      final cubit = _cubit(
        _AccesoQueRechaza(const RegistroCuentaYaRegistrada()),
      );
      addTearDown(cubit.close);
      await cubit.crearCuenta(_datos());
      expect(cubit.state.cuentaExistente, isTrue);
      expect(cubit.state.mensaje, isNull);
      expect(cubit.state.paso, PasoRegistro.cuenta);
    });

    for (final (falla, mensaje) in [
      (
        const RegistroSinConexion(),
        AppLocalizationsEs().proveedorAccesoSinConexionQueEscribiste,
      ),
      (
        const RegistroDemasiadosIntentos(),
        AppLocalizationsEs().cuentaDemasiadosIntentosEspera,
      ),
      (
        const RegistroNoDisponible(),
        AppLocalizationsEs().proveedorEntradaNoDisponible,
      ),
      (
        const RegistroDesconocido(),
        AppLocalizationsEs().proveedorAccesoPudimosCompletarRegistroIntenta,
      ),
    ]) {
      test('${falla.runtimeType} muestra su aviso', () async {
        final cubit = _cubit(_AccesoQueRechaza(falla));
        addTearDown(cubit.close);
        await cubit.crearCuenta(_datos());
        expect(cubit.state.mensaje, mensaje);
        expect(cubit.state.enviando, isFalse);
        expect(cubit.state.paso, PasoRegistro.cuenta);
      });
    }
  });

  test('un token de verificación inválido pide verificar el celular otra vez '
      '(ADR 0071)', () async {
    final acceso = _AccesoQueRechaza(const RegistroTokenInvalido());
    final cubit = _cubit(acceso);
    addTearDown(cubit.close);
    await cubit.crearCuenta(_datos());
    expect(cubit.state.paso, PasoRegistro.cuenta);
    expect(cubit.state.verificarTelefono, isTrue);
    expect(cubit.state.mensaje, isNull);
    // Al reintentar, el aviso se limpia.
    await cubit.crearCuenta(_datos());
    expect(cubit.state.verificarTelefono, isFalse);
    expect(cubit.state.paso, PasoRegistro.dron);
  });
}
