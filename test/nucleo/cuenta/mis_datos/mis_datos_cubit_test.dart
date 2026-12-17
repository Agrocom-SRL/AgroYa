import 'package:agroya/nucleo/cuenta/mis_datos/domain/mis_datos.dart';
import 'package:agroya/nucleo/cuenta/mis_datos/presentation/mis_datos_cubit.dart';
import 'package:agroya/nucleo/marketplace/dominio/falla.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const datos = MisDatos(grupos: []);

  test('carga los datos: cargando y luego listo', () async {
    final cubit = MisDatosCubit(() async => datos);
    expect(cubit.state.fase, FaseMisDatos.cargando);
    await cubit.cargar();
    expect(cubit.state.fase, FaseMisDatos.listo);
    expect(cubit.state.datos, datos);
  });

  test('un error del servidor queda como error con conexión', () async {
    final cubit = MisDatosCubit(
      () => Future.error(const OperacionRechazada('Falló')),
    );
    await cubit.cargar();
    expect(cubit.state.fase, FaseMisDatos.error);
    expect(cubit.state.sinConexion, isFalse);
  });

  test('sin red queda como error sin conexión y reintenta', () async {
    var intentos = 0;
    final cubit = MisDatosCubit(() async {
      intentos++;
      if (intentos == 1) throw const SinConexion();
      return datos;
    });
    await cubit.cargar();
    expect(cubit.state.sinConexion, isTrue);
    await cubit.cargar();
    expect(cubit.state.fase, FaseMisDatos.listo);
  });

  test('un dato vacío se considera sin registrar', () {
    expect(
      const DatoCuenta(etiqueta: 'a', clase: ClaseDato.nombre).sinRegistrar,
      isTrue,
    );
    expect(
      const DatoCuenta(
        etiqueta: 'a',
        clase: ClaseDato.nombre,
        valor: ' ',
      ).sinRegistrar,
      isTrue,
    );
    expect(
      const DatoCuenta(
        etiqueta: 'a',
        clase: ClaseDato.nombre,
        valor: 'x',
      ).sinRegistrar,
      isFalse,
    );
  });
}
