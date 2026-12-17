import '../../../marketplace/dominio/falla.dart';
import '../domain/datos_personales.dart';
import '../domain/datos_personales_repositorio.dart';

/// En memoria, para el modo demo y las pruebas. Imita las respuestas del
/// servidor: una edición libre y, después, solicitudes de cambio (una
/// pendiente a la vez).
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
  bool _puedeEditar;
  SolicitudCambio? _solicitud;
  final Duration latencia;
  final DateTime Function() _reloj;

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
  Future<EstadoDatosPersonales> editarUnaVez(DatosEditables datos) async {
    await _esperar();
    if (!_puedeEditar) {
      throw const OperacionRechazada(
        'Ya usaste tu única edición de datos.',
        codigo: 409,
        motivo: 'edicion_agotada',
      );
    }
    _datos = _datos.aplicar(datos);
    _puedeEditar = false;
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
