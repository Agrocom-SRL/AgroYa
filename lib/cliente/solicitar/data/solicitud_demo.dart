import 'dart:async';

import '../../../nucleo/marketplace/dominio/dominio.dart';
import '../../cultivos/domain/cultivo_sugerido.dart';
import '../../demo/almacen_demo_cliente.dart';
import '../../solicitudes/domain/solicitud.dart';
import '../domain/solicitud_repositorio.dart';

class SolicitudDemo implements SolicitudRepositorio {
  SolicitudDemo(
    this._almacen, {
    this.latencia = const Duration(milliseconds: 700),
    this.sinConexion = false,
    this.cuentaNoAprobada = false,
  });

  final AlmacenDemoCliente _almacen;
  final Duration latencia;

  /// Simula un dispositivo sin red: [publicar] falla hasta que vuelve a
  /// `false`.
  bool sinConexion;

  /// Simula una cuenta sin aprobar: [publicar] responde como el `403
  /// cuenta_no_aprobada` del servidor.
  bool cuentaNoAprobada;

  /// Simula el `422` del servidor por un terreno sin departamento o provincia.
  bool terrenoSinUbicacion = false;

  @override
  Future<List<Lote>> lotesDelCliente() async => _almacen.datos.lotes;

  @override
  Future<Map<TipoProducto, List<String>>> productosSugeridos() async =>
      CatalogoProductos.porTipo;

  @override
  Future<List<CultivoSugerido>> cultivosSugeridos() async =>
      cultivosSugeridosDemo;

  @override
  Future<Solicitud> publicar(NuevaSolicitud s) async {
    await Future<void>.delayed(latencia);
    if (sinConexion || _almacen.sinRed) throw const SolicitudSinConexion();
    if (cuentaNoAprobada) {
      throw const SolicitudCuentaNoAprobada();
    }
    if (terrenoSinUbicacion) throw const SolicitudTerrenoSinUbicacion();
    final ahora = _almacen.ahora;
    final nueva = Solicitud(
      id: _almacen.nuevoId(),
      lote: s.lote,
      hectareas: s.hectareas,
      cultivo: s.cultivo,
      producto: s.producto,
      ventanaDesde: s.fechaDeseada,
      ventanaHasta: s.fechaDeseada.add(const Duration(days: 3)),
      observaciones: s.observaciones,
      detalleHectareas: s.detalleHectareas,
      accesos: s.accesos,
      precioHaPropuesto: s.precioHa,
      montoEstimado: s.total,
      estado: EstadoSolicitud.abierta,
      publicadaEn: ahora,
      venceEn: ahora.add(const Duration(days: 7)),
      historial: [
        CambioEstado(estado: EstadoSolicitud.abierta, momento: ahora),
      ],
      ofertasVigentes: 0,
      disposicionLotes: s.disposicionLotes?.name,
    );
    return _almacen.agregarSolicitud(s.claveIdempotencia, nueva);
  }
}
