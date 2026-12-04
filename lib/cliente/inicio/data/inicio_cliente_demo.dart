import '../../../nucleo/marketplace/demo/datos_demo.dart';
import '../../demo/almacen_demo_cliente.dart';
import '../domain/inicio_cliente_repositorio.dart';
import '../domain/reglas_inicio_cliente.dart';

/// Inicio del cliente en modo demo: arma el resumen con los servicios y las
/// propiedades del almacén en memoria y dos avisos fijos. Cada suscripción
/// demora [latencia] antes del primer dato para que el esqueleto de carga se
/// pueda ver.
class InicioClienteDemo implements InicioClienteRepositorio {
  InicioClienteDemo(
    this._almacen, {
    this.latencia = const Duration(milliseconds: 600),
    this.fotoUrl,
  });

  final AlmacenDemoCliente _almacen;
  final Duration latencia;

  /// Foto del cliente demo (`avatarDemo`); las pruebas la dejan nula
  /// (iniciales, sin red).
  final String? fotoUrl;

  static const avisos = [
    AvisoInicio(
      id: 'clima-favorable',
      titulo: 'Buen clima para aplicar mañana',
      detalle:
          'Viento de 8 km/h y sin lluvia hasta el mediodía en Cuatro '
          'Cañadas.',
    ),
    AvisoInicio(
      id: 'precio-competitivo',
      titulo: 'Un buen precio atrae más ofertas',
      detalle:
          'Los operadores comparan el precio por hectárea: si tardan en '
          'ofertar, puedes subirlo.',
      tono: TonoAvisoInicio.alerta,
    ),
  ];

  @override
  Stream<ResumenInicio> observar() async* {
    if (latencia > Duration.zero) await Future<void>.delayed(latencia);
    await for (final solicitudes in _almacen.observar()) {
      final sesion = _almacen.sesion;
      yield ReglasInicioCliente.resumir(
        nombre:
            sesion?.primerNombre ?? DatosDemo.clienteNombre.split(' ').first,
        empresa: sesion == null ? DatosDemo.clienteEmpresa : sesion.empresa,
        fotoUrl: fotoUrl,
        cuentaId: DatosDemo.clienteId,
        solicitudes: solicitudes,
        avisos: avisos,
        notificacionesSinLeer: avisos.length,
        lotes: _almacen.datos.lotes,
        ahora: _almacen.datos.ahora,
      );
    }
  }
}
