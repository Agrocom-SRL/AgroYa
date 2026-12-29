import '../../../marketplace/dominio/falla.dart';
import '../domain/datos_personales.dart';
import '../domain/datos_personales_repositorio.dart';

/// En memoria, para el modo demo y las pruebas. Imita las respuestas del
/// servidor: edición libre sin aprobar y, aprobada, solicitudes de cambio
/// (una pendiente a la vez); el celular siempre directo.
class DatosPersonalesDemo implements DatosPersonalesRepositorio {
  DatosPersonalesDemo(
    this._datos, {
    bool puedeEditar = true,
    SolicitudCambio? solicitud,
    this.latencia = const Duration(milliseconds: 500),
    DateTime Function() reloj = DateTime.now,
  }) : _puedeEditar = puedeEditar,
       _solicitud = solicitud,
       _reloj = reloj;

  DatosPersonales _datos;
  final bool _puedeEditar;
  SolicitudCambio? _solicitud;
  final Duration latencia;
  final DateTime Function() _reloj;

  /// Lo que hay guardado ahora, sin latencia (para «Mis datos» de la demo).
  DatosPersonales get actual => _datos;

  bool get _pendiente => _solicitud?.estado == EstadoSolicitudCambio.pendiente;

  EstadoDatosPersonales get _estado => EstadoDatosPersonales(
    datos: _datos,
    puedeEditar: _puedeEditar,
    puedeSolicitar: !_puedeEditar && !_pendiente,
    solicitud: _solicitud,
  );

  Future<void> _esperar() => Future<void>.delayed(latencia);

  @override
  bool get disponible => true;

  @override
  Future<EstadoDatosPersonales> cargar() async {
    await _esperar();
    return _estado;
  }

  @override
  Future<EstadoDatosPersonales> guardar(DatosEditables datos) async {
    await _esperar();
    final identidad =
        datos.nombres != null ||
        datos.apellidos != null ||
        datos.documento != null;
    if (!_puedeEditar && identidad) {
      throw const OperacionRechazada(
        'Tu cuenta ya está aprobada: pide el cambio a la oficina.',
        codigo: 409,
        motivo: 'requiere_solicitud',
      );
    }
    _datos = _datos.aplicar(datos);
    return _estado;
  }

  @override
  Future<SolicitudCambio> solicitarCambio({
    required String motivo,
    required DatosEditables datos,
  }) async {
    await _esperar();
    if (_puedeEditar) {
      throw const OperacionRechazada(
        'Todavía puedes editar tus datos.',
        codigo: 409,
        motivo: 'edicion_disponible',
      );
    }
    if (_pendiente) {
      throw const OperacionRechazada(
        'Ya tienes una solicitud pendiente.',
        codigo: 409,
        motivo: 'solicitud_abierta',
      );
    }
    if (datos.vacio) {
      throw const OperacionRechazada(
        'No hay cambios.',
        codigo: 422,
        motivo: 'sin_cambios',
      );
    }
    final antes = _datos.editables;
    return _solicitud = SolicitudCambio(
      id: '${_reloj().millisecondsSinceEpoch}',
      estado: EstadoSolicitudCambio.pendiente,
      motivo: motivo,
      datosAnteriores: DatosEditables(
        nombres: datos.nombres == null ? null : antes.nombres,
        apellidos: datos.apellidos == null ? null : antes.apellidos,
        documento: datos.documento == null ? null : antes.documento,
      ),
      datosPropuestos: datos,
      creada: _reloj(),
    );
  }
}
