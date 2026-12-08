// La negociación cuando el mercado ya no tiene la solicitud (404 tras
// adjudicar, rescindir o cancelar): pasa al trabajo del proveedor o dice que
// ya no está disponible; nunca se traga el error.

import 'package:agroya/l10n/app_localizations_es.dart';
import 'package:agroya/nucleo/marketplace/dominio/dominio.dart';
import 'package:agroya/operador/contratos/data/contratos_demo.dart';
import 'package:agroya/operador/negociacion/data/negociacion_demo.dart';
import 'package:agroya/operador/negociacion/domain/negociacion.dart';
import 'package:agroya/operador/negociacion/presentation/negociacion_cubit.dart';
import 'package:flutter_test/flutter_test.dart';

class _MercadoSin404 extends MercadoDemo {
  _MercadoSin404(super.almacen);

  @override
  Future<SolicitudAbierta> detalle(int solicitudId) async =>
      throw const OperacionRechazada('No encontrada', codigo: 404);
}

NegociacionCubit _cubit(int solicitudId) {
  final almacen = AlmacenNegociacionDemo(latencia: Duration.zero);
  return NegociacionCubit(
    _MercadoSin404(almacen),
    NegociacionDemo(almacen),
    AppLocalizationsEs(),
    solicitudId: solicitudId,
    contratos: ContratosDemo(),
  );
}

void main() {
  test('404 y es un trabajo del proveedor: pasa al trabajo', () async {
    final cubit = _cubit(10);
    await cubit.cargar();
    expect(cubit.state.fase, FaseNegociacion.trabajo);
    expect(cubit.state.trabajo?.id, 10);
    await cubit.close();
  });

  test('404 y no está entre sus trabajos: ya no disponible', () async {
    final cubit = _cubit(99999);
    await cubit.cargar();
    expect(cubit.state.fase, FaseNegociacion.yaNoDisponible);
    await cubit.close();
  });

  test('404 en una recarga en silencio también se resuelve', () async {
    final cubit = _cubit(99999);
    await cubit.cargar(enSilencio: true);
    expect(cubit.state.fase, FaseNegociacion.yaNoDisponible);
    await cubit.close();
  });

  test('trabajoPorSolicitud filtra la lista por id de solicitud', () async {
    final repo = ContratosDemo();
    expect((await repo.trabajoPorSolicitud(10))?.id, 10);
    expect(await repo.trabajoPorSolicitud(99999), isNull);
  });
}
