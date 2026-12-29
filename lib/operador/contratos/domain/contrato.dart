import 'package:decimal/decimal.dart';

import 'package:agroya/nucleo/contactos/domain/contacto.dart';
import 'package:agroya/nucleo/marketplace/dominio/dominio.dart';
import 'package:agroya/nucleo/trabajo/domain/etapa_trabajo.dart';

/// Cómo está un contrato del proveedor. Agrocom no acompaña la ejecución en
/// el lote: para el proveedor un contrato está en curso hasta que termina o
/// una de las partes lo rescinde.
enum EstadoContrato {
  enCurso(EtapaTrabajo.enMarcha, 'Acordado con el cliente'),
  enReclamo('Trabajo en reclamo', 'Soporte de AgroYa lo está revisando'),
  finalizado(EtapaTrabajo.terminado, 'Ya puedes calificar al cliente'),
  rescindido(EtapaTrabajo.rescindido, 'El trabajo terminó antes de tiempo');

  const EstadoContrato(this.etiqueta, this.apoyo);
  final String etiqueta;
  final String apoyo;

  /// A partir de `estado` y de quién lo rescindió, tal como los entrega
  /// `GET /api/proveedores/mi/servicios`.
  static EstadoContrato deServidor(String? estado, {String? rescindidaPor}) {
    if (rescindidaPor != null || estado == 'cancelada') return rescindido;
    if (EtapaTrabajo.estaTerminado(estado)) return finalizado;
    return estado == 'en_reclamo' ? enReclamo : enCurso;
  }

  /// Sigue vivo: se puede chatear y, mientras corre, rescindir.
  bool get activo => this == enCurso || this == enReclamo;
}

/// Un servicio adjudicado al equipo del proveedor: lo acordado, el terreno y
/// el contacto del cliente. Se lee en línea; nada se guarda en el teléfono.
class Contrato {
  const Contrato({
    required this.id,
    required this.estado,
    required this.hectareas,
    this.tipoAplicacion,
    this.cultivo,
    this.producto,
    this.aportaProducto,
    this.ventanaDesde,
    this.ventanaHasta,
    this.urgente = false,
    this.observaciones,
    this.terreno,
    this.limpieza,
    this.disposicionLotes,
    this.referenciasAcceso,
    this.colindantesSensibles,
    this.precioHaAcordado,
    this.montoFinal,
    this.contactoNombre,
    this.contactoTelefono,
    this.contactosDeReferencia = const [],
    this.detalleHectareas,
    this.rescindidaPor,
    this.motivoRescision,
    this.rescindidaEn,
    this.puedeCalificarCliente = false,
  });

  final int id;
  final EstadoContrato estado;
  final Decimal hectareas;
  final String? tipoAplicacion;
  final String? cultivo;
  final String? producto;
  final String? aportaProducto;
  final DateTime? ventanaDesde;
  final DateTime? ventanaHasta;
  final bool urgente;
  final String? observaciones;

  /// El terreno con su polígono, si el servidor lo cargó.
  final Lote? terreno;

  /// Los obstáculos del terreno que declaró el cliente (`limpieza`).
  final String? limpieza;
  final String? disposicionLotes;
  final String? referenciasAcceso;
  final String? colindantesSensibles;

  /// El precio de la oferta adjudicada.
  final Decimal? precioHaAcordado;

  /// Lo que acordaron las partes, si el servidor lo calculó.
  final Decimal? montoFinal;
  final String? contactoNombre;
  final String? contactoTelefono;

  /// Los otros números que registró el cliente (ADR 0067).
  final List<PersonaContacto> contactosDeReferencia;

  /// Lo que el cliente contó de sus hectáreas.
  final String? detalleHectareas;

  /// Quién rescindió (`cliente` o `proveedor`), con su motivo y cuándo.
  final String? rescindidaPor;
  final String? motivoRescision;
  final DateTime? rescindidaEn;

  /// Lo decide el servidor (incluido el plazo): la app no lo calcula.
  final bool puedeCalificarCliente;

  /// El monto acordado: el precio por hectárea de la oferta adjudicada por
  /// las hectáreas del servicio. Es lo que las partes acordaron; la app no
  /// cobra.
  Decimal? get montoAcordado =>
      precioHaAcordado == null ? null : precioHaAcordado! * hectareas;

  Contrato copiarCon({EstadoContrato? estado, bool? puedeCalificarCliente}) =>
      Contrato(
        id: id,
        estado: estado ?? this.estado,
        hectareas: hectareas,
        tipoAplicacion: tipoAplicacion,
        cultivo: cultivo,
        producto: producto,
        aportaProducto: aportaProducto,
        ventanaDesde: ventanaDesde,
        ventanaHasta: ventanaHasta,
        urgente: urgente,
        observaciones: observaciones,
        terreno: terreno,
        limpieza: limpieza,
        disposicionLotes: disposicionLotes,
        referenciasAcceso: referenciasAcceso,
        colindantesSensibles: colindantesSensibles,
        precioHaAcordado: precioHaAcordado,
        montoFinal: montoFinal,
        contactoNombre: contactoNombre,
        contactoTelefono: contactoTelefono,
        contactosDeReferencia: contactosDeReferencia,
        detalleHectareas: detalleHectareas,
        rescindidaPor: rescindidaPor,
        motivoRescision: motivoRescision,
        rescindidaEn: rescindidaEn,
        puedeCalificarCliente:
            puedeCalificarCliente ?? this.puedeCalificarCliente,
      );
}

/// Los contratos del proveedor, leídos en línea
/// (`GET /api/proveedores/mi/servicios`). Sin red lanza `SinConexion`; no hay
/// copia local ni outbox.
abstract interface class ContratosRepositorio {
  /// Del más reciente al más antiguo, tal como los ordena el servidor.
  Future<List<Contrato>> listar();

  /// El trabajo de la solicitud [solicitudId], o `null` si no es del
  /// proveedor. Hoy se resuelve sobre la lista; cuando la API publique
  /// `GET /api/proveedores/mi/servicios/{id}` se cambia solo la
  /// implementación de red.
  Future<Contrato?> trabajoPorSolicitud(int solicitudId);

  /// Marca «Trabajo terminado» (`POST /api/solicitudes/{id}/finalizar`): la
  /// solicitud pasa a `finalizada`, el chat se cierra y se abre la
  /// calificación (ADR 0061). Falla con [OperacionRechazada] y motivo
  /// `estado_no_permite_finalizar` si ya no está en marcha.
  Future<void> finalizar(int solicitudId);
}
