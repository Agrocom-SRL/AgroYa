// Cuenta en espera del operador (ADR 0041): el `403 cuenta_en_espera` al
// ofertar muestra el motivo con el texto de la app, y el demo tiene su usuario
// en espera sin cambiar al resto.

import 'package:agroya/l10n/app_localizations_es.dart';
import 'package:agroya/nucleo/cuenta/estado/domain/estado_cuenta.dart';
import 'package:agroya/nucleo/marketplace/dominio/dominio.dart';
import 'package:agroya/operador/demo/almacen_demo_proveedor.dart';
import 'package:agroya/operador/di/dependencias_proveedor.dart';
import 'package:agroya/operador/negociacion/data/negociacion_demo.dart';
import 'package:agroya/operador/negociacion/domain/negociacion.dart';
import 'package:agroya/operador/negociacion/presentation/ofertar_cubit.dart';
import 'package:decimal/decimal.dart';
import 'package:flutter_test/flutter_test.dart';

class _EnEspera extends MercadoDemo {
  _EnEspera(super.almacen, this.cuerpo);
  final Map<String, dynamic> cuerpo;

  @override
  Future<OfertaNegociada> ofertar({
    required int solicitudId,
    required String uuidCliente,
    required TipoOferta tipo,
    Decimal? precioHa,
    String? nota,
    String? justificacionPrecio,
    String? dronId,
  }) => throw OperacionRechazada(
    'Tu cuenta está en espera: no puedes ofertar.',
    codigo: 403,
    motivo: 'cuenta_en_espera',
    detalle: cuerpo,
  );
}

void main() {
  AlmacenNegociacionDemo almacen() =>
      AlmacenNegociacionDemo(latencia: Duration.zero);

  test('403 cuenta_en_espera al ofertar muestra el motivo', () async {
    final cubit = OfertarCubit(
      _EnEspera(almacen(), {'motivo': 'Falta tu selfie'}),
      AppLocalizationsEs(),
    );
    await cubit.ofertar(solicitudId: 1, tipo: TipoOferta.aceptaPropuesta);
    expect(cubit.state.estado, FaseOferta.fallo);
    expect(cubit.state.mensaje, contains('Tu cuenta está en espera'));
    expect(cubit.state.mensaje, contains('Motivo: Falta tu selfie'));
    await cubit.close();
  });

  test('403 cuenta_en_espera sin motivo no inventa uno', () async {
    final cubit = OfertarCubit(
      _EnEspera(almacen(), {'motivo': null}),
      AppLocalizationsEs(),
    );
    await cubit.ofertar(solicitudId: 1, tipo: TipoOferta.aceptaPropuesta);
    expect(cubit.state.mensaje, 'Tu cuenta está en espera.');
    await cubit.close();
  });

  test('demo.espera entra en espera y el resto del demo no', () async {
    final almacenDemo = AlmacenDemoProveedor();
    final espera = DependenciasProveedor.demo(
      almacenDemo,
      usuarioDemo: 'demo.espera',
    );
    final e = await espera.estadoCuenta!.cargar();
    expect(e.enEspera, isTrue);
    expect(e.recibeSolicitudes, isFalse);
    expect(e.faltanDocumentos, isTrue);

    final normal = DependenciasProveedor.demo(almacenDemo);
    expect(await normal.estadoCuenta!.cargar(), EstadoCuenta.sinDato);
  });
}
