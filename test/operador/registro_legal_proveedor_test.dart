// Alta del operador independiente en el registro común (ADR 0060, fase 1c):
// el `RegistroCubit` de `nucleo` crea la cuenta con el contacto verificado y
// la aceptación legal del primer paso, y deja la sesión para los pasos
// propios del operador (el dron y sus fotos, `AltaDronCubit`), que no crean
// el dron dos veces y se pueden dejar para después. El cuerpo y los códigos
// de la API se prueban en `registro_con_celular_test.dart`; las fallas del
// registro, en `test/nucleo/auth/registro/registro_cubit_test.dart`.

import 'package:agroya/l10n/app_localizations_es.dart';
import 'package:agroya/nucleo/auth/cuenta/domain/entrada_con_celular.dart';
import 'package:agroya/nucleo/auth/cuenta/domain/verificacion_codigo.dart';
import 'package:agroya/nucleo/auth/prerregistro_store.dart';
import 'package:agroya/nucleo/auth/registro/domain/registro_con_celular.dart';
import 'package:agroya/nucleo/auth/registro/presentation/registro_cubit.dart';
import 'package:agroya/nucleo/legal/data/legal_demo.dart';
import 'package:agroya/nucleo/legal/domain/legal.dart';
import 'package:agroya/operador/acceso/domain/acceso_proveedor.dart';
import 'package:agroya/operador/acceso/presentation/alta_dron_cubit.dart';
import 'package:decimal/decimal.dart';
import 'package:flutter_test/flutter_test.dart';

import 'dron/dobles_drones.dart';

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

class _Legal implements LegalRepositorio {
  @override
  Future<VersionesLegales> vigentes() async => LegalDemo.vigentesDemo;
}

class _SinPrerregistro implements PrerregistroStore {
  @override
  Future<void> guardar({
    required String nombre,
    required String apellido,
  }) async {}
  @override
  Future<Prerregistro?> leer() async => null;
  @override
  Future<void> borrar() async {}
  @override
  Future<void> guardarTelefono(String telefono) async {}
}

final _dron = DatosDron(
  marca: 'DJI',
  modelo: 'Agras T40',
  capacidadTanqueL: Decimal.fromInt(40),
);

AltaDronCubit _alta(DronesFalso drones) =>
    AltaDronCubit(l10n: AppLocalizationsEs(), drones: drones);

void main() {
  test(
    'el registro común crea la cuenta del operador con la empresa',
    () async {
      final acceso = _AccesoQueRechaza(null);
      final cubit = RegistroCubit<SesionProveedor>(
        acceso: acceso,
        legal: _Legal(),
        prerregistro: _SinPrerregistro(),
      );
      addTearDown(cubit.close);
      await cubit.cargar();
      cubit.aceptar(mayorDeEdad: true, terminos: true, privacidad: true);
      cubit.empresa('Agroservicios del Sur');
      await cubit.confirmarNombre('Carlos', 'Mamani');
      cubit.confirmarCelular('carlos@example.com');
      await cubit.codigoVerificado(const TokenDeVerificacion('tok'));
      expect(cubit.state.paso, PasoRegistro.listo);
      expect(cubit.state.cuentaCreada, isTrue);
      expect(cubit.state.sesion?.nombre, 'Carlos Mamani');
      expect(acceso.enviados.single.empresa, 'Agroservicios del Sur');
      expect(acceso.enviados.single.aceptacion.terminosVersion, '2026-3');
    },
  );

  group('AltaDronCubit', () {
    test('crea el dron una sola vez y termina sin pedir fotos', () async {
      final drones = DronesFalso();
      final cubit = _alta(drones);
      addTearDown(cubit.close);
      await cubit.guardarDron(_dron);
      expect(cubit.state.paso, PasoAltaDron.fotos);
      expect(cubit.state.dronId, 'n50');
      // Ya existe: volver a pedirlo no lo crea dos veces.
      await cubit.guardarDron(_dron);
      expect(drones.llamadas, ['registrar']);
      cubit.terminar();
      expect(cubit.state.terminado, isTrue);
    });

    test('«Agregar después» termina sin llamar al servidor', () async {
      final drones = DronesFalso();
      final cubit = _alta(drones);
      addTearDown(cubit.close);
      cubit.terminar();
      expect(cubit.state.terminado, isTrue);
      expect(drones.llamadas, isEmpty);
    });
  });
}
