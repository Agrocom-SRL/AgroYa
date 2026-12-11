// Al aceptar la oferta del cliente, quien la acepta pasa solo al trabajo:
// no espera el aviso en vivo (que llega a la otra parte).

import 'package:agroya/l10n/app_localizations_es.dart';
import 'package:agroya/nucleo/marketplace/dominio/dominio.dart';
import 'package:agroya/operador/contratos/data/contratos_demo.dart';
import 'package:agroya/operador/contratos/domain/contrato.dart';
import 'package:agroya/operador/negociacion/data/negociacion_demo.dart';
import 'package:agroya/operador/negociacion/domain/negociacion.dart';
import 'package:agroya/operador/negociacion/presentation/negociacion_cubit.dart';
import 'package:flutter_test/flutter_test.dart';

class _ContratosConTrabajo extends ContratosDemo {
  @override
  Future<Contrato?> trabajoPorSolicitud(int solicitudId) async =>
      (await listar()).first;
}

class _NegociacionRechaza extends NegociacionDemo {
  _NegociacionRechaza(super.almacen);

  @override
  Future<OfertaNegociada> aceptar(int ofertaId) async =>
      throw const OperacionRechazada(
        'La oferta ya no está vigente',
        codigo: 409,
        motivo: 'oferta_no_vigente',
      );
}

Future<NegociacionCubit> _cubit({bool rechaza = false}) async {
  final almacen = AlmacenNegociacionDemo(latencia: Duration.zero);
  final cubit = NegociacionCubit(
    MercadoDemo(almacen),
    rechaza ? _NegociacionRechaza(almacen) : NegociacionDemo(almacen),
    AppLocalizationsEs(),
    solicitudId: 4,
    contratos: _ContratosConTrabajo(),
  );
  await cubit.cargar();
  return cubit;
}

void main() {
  test('aceptar con éxito pasa a la fase trabajo una sola vez', () async {
    final cubit = await _cubit();
    expect(cubit.state.pendiente, isNotNull);
    final fases = <FaseNegociacion>[];
    final sub = cubit.stream.listen((e) => fases.add(e.fase));
    await cubit.aceptar();
    expect(cubit.state.fase, FaseNegociacion.trabajo);
    expect(cubit.state.trabajo, isNotNull);
    expect(cubit.state.enviado, 'adjudicada');
    // Llega además el aviso en vivo: no recarga ni cambia de fase otra vez.
    await cubit.refrescar();
    await Future<void>.delayed(Duration.zero);
    expect(fases.where((f) => f == FaseNegociacion.trabajo), hasLength(1));
    expect(cubit.state.fase, FaseNegociacion.trabajo);
    await sub.cancel();
    await cubit.close();
  });

  test('si el servidor rechaza, se queda y muestra el mensaje', () async {
    final cubit = await _cubit(rechaza: true);
    await cubit.aceptar();
    expect(cubit.state.fase, FaseNegociacion.lista);
    expect(cubit.state.trabajo, isNull);
    expect(cubit.state.enviando, isFalse);
    expect(cubit.state.mensaje, isNotEmpty);
    await cubit.close();
  });
}
