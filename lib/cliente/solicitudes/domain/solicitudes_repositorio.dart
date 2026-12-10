import 'package:decimal/decimal.dart';

import 'resumen_solicitudes.dart';
import 'solicitud.dart';

/// Lo que el cliente cambió al editar; `null` es «no tocar». Las fechas son
/// las de la ventana de trabajo. Solo se arma con campos que el servidor dejó
/// editar (`acciones.campos_editables`).
class CambiosSolicitud {
  const CambiosSolicitud({
    this.hectareas,
    this.cultivo,
    this.productoIndicado,
    this.ventanaDesde,
    this.ventanaHasta,
    this.observaciones,
    this.precioHa,
    this.justificacionPrecio,
  });

  final Decimal? hectareas;
  final String? cultivo;
  final String? productoIndicado;
  final DateTime? ventanaDesde;
  final DateTime? ventanaHasta;
  final String? observaciones;
  final Decimal? precioHa;
  final String? justificacionPrecio;

  bool get vacio =>
      hectareas == null &&
      cultivo == null &&
      productoIndicado == null &&
      ventanaDesde == null &&
      ventanaHasta == null &&
      observaciones == null &&
      precioHa == null &&
      justificacionPrecio == null;
}

/// Solicitudes del cliente: las que negocia, las que se ejecutan y el
/// historial. Online-first: el repositorio de red lee de la API y, sin
/// conexión, muestra lo último que conoció (ADR 0009).
abstract interface class SolicitudesRepositorio {
  /// Todas las solicitudes (menos los borradores), de la más reciente a la
  /// más antigua. Vuelve a emitir cuando algo cambia o tras [refrescar].
  Stream<List<Solicitud>> observar();

  /// Una página de «Mis solicitudes» (menos los borradores) con el resumen
  /// del servidor; [desde] es `null` para la primera y el `siguiente` de la
  /// anterior después.
  Future<PaginaSolicitudes> pagina({Object? desde});

  /// Avisa que algo cambió (una solicitud nueva, cancelada, calificada…):
  /// quien pagina vuelve a pedir su primera página.
  Stream<void> get alCambiar;

  Future<Solicitud?> porId(String id);

  /// Vuelve a leer del servidor y avisa a quienes observan.
  Future<void> refrescar();

  /// Cambia el precio por hectárea mientras se negocia; [justificacion] es la
  /// nota opcional «¿Por qué este precio?» que ven los operadores.
  Future<void> cambiarPrecio(
    String id,
    Decimal precioHa, {
    String? justificacion,
  });

  /// Cancela con motivo; es gratuito y sin penalidad.
  Future<void> cancelar(String id, String motivo);

  /// Vuelve a abrir una solicitud expirada.
  Future<void> renovar(String id);

  /// Marca «Trabajo terminado» (`POST /api/solicitudes/{id}/finalizar`). En
  /// línea: la solicitud pasa a `finalizada` con el monto acordado. Falla con
  /// [OperacionRechazada] si el servidor no lo permite (`409`).
  Future<void> finalizar(String id);

  /// Rescinde el contrato adjudicado con [motivo] (de 10 a 500 caracteres).
  /// En línea: la solicitud pasa a `cancelada` con `rescindida_por`.
  Future<void> rescindir(String id, String motivo);

  /// Vuelve a publicar una solicitud cancelada o rescindida
  /// (`POST /api/solicitudes/{id}/republicar`): el servidor crea una solicitud
  /// NUEVA con los mismos datos y la devuelve. Con [publicar] en `false` queda
  /// en borrador. Es idempotente: repetirla devuelve la misma copia. Falla con
  /// [OperacionRechazada] (`409 estado_no_permite_republicar`, `404`, `422`,
  /// `403 cuenta_no_aprobada`).
  Future<Solicitud> republicar(String id, {bool publicar = true});

  /// Edita la solicitud (`PATCH /api/solicitudes/{id}`, ADR 0065 de la API):
  /// solo viajan los campos de [cambios]. Devuelve la solicitud como quedó;
  /// si el cambio cerró las ofertas, el servidor la deja en `abierta` y avisa
  /// a los operadores. Falla con [OperacionRechazada] (`409
  /// estado_no_permite_edicion`, `404`, `422`, `403`).
  Future<Solicitud> editar(String id, CambiosSolicitud cambios);
}
