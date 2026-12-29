import 'package:agroya/nucleo/contactos/domain/contacto.dart';
import 'package:decimal/decimal.dart';

import 'package:agroya/nucleo/marketplace/dominio/dominio.dart';
import 'package:agroya/operador/contratos/domain/contrato.dart';

/// Contratos del proveedor en memoria para el modo demo (ADR 0010): dos en
/// curso y uno finalizado. Sin red.
class ContratosDemo implements ContratosRepositorio {
  ContratosDemo({
    DateTime Function()? reloj,
    bool vacia = false,
    this.latencia = Duration.zero,
  }) {
    final hoy = (reloj ?? DateTime.now)();
    _contratos = vacia
        ? []
        : [
            Contrato(
              id: 10,
              estado: EstadoContrato.enCurso,
              hectareas: Decimal.parse('80'),
              tipoAplicacion: 'herbicida',
              cultivo: 'Soya',
              producto: 'Glifosato 480 SL, 2 L/ha',
              aportaProducto: 'cliente',
              ventanaDesde: hoy.subtract(const Duration(days: 1)),
              ventanaHasta: hoy.add(const Duration(days: 2)),
              terreno: _terreno,
              observaciones:
                  'Hay colmenas en el borde sur: avísame un día antes.',
              limpieza: 'algunos_obstaculos',
              disposicionLotes: 'continuos',
              referenciasAcceso: 'Camino vecinal a 3 km de la ruta principal.',
              precioHaAcordado: Decimal.parse('115'),
              contactoNombre: 'Rosario Antelo Vaca',
              contactoTelefono: '+591 76543210',
              contactosDeReferencia: const [
                PersonaContacto(
                  nombre: 'Mario Suárez Rojas',
                  telefono: '+59171234567',
                ),
              ],
              detalleHectareas:
                  'Son 3 lotes: dos juntos de 20 ha y uno aparte de 10 ha '
                  'cruzando el camino.',
            ),
            Contrato(
              id: 9,
              estado: EstadoContrato.enCurso,
              hectareas: Decimal.parse('120'),
              tipoAplicacion: 'insecticida',
              cultivo: 'Maíz',
              producto: 'Cipermetrina 25 EC, 0,3 L/ha',
              aportaProducto: 'cliente',
              ventanaDesde: hoy.add(const Duration(days: 2)),
              ventanaHasta: hoy.add(const Duration(days: 6)),
              terreno: _terreno,
              precioHaAcordado: Decimal.parse('124'),
              contactoNombre: 'Luis Antelo',
              contactoTelefono: '+591 71234567',
            ),
            Contrato(
              id: 8,
              estado: EstadoContrato.finalizado,
              puedeCalificarCliente: true,
              hectareas: Decimal.parse('60'),
              tipoAplicacion: 'fungicida',
              cultivo: 'Trigo',
              ventanaDesde: hoy.subtract(const Duration(days: 12)),
              ventanaHasta: hoy.subtract(const Duration(days: 8)),
              terreno: _terreno,
              precioHaAcordado: Decimal.parse('110'),
              contactoNombre: 'Carmen Suárez',
              contactoTelefono: '+591 77001122',
            ),
          ];
  }

  static final _terreno = Lote(
    id: 'demo-terreno',
    nombre: 'Lote Norte',
    ubicacion: 'Warnes, Santa Cruz',
    cultivo: 'Soya',
    hectareas: Decimal.parse('80'),
    poligono: const [
      GeoPunto(-17.5391, -63.2018),
      GeoPunto(-17.5391, -63.1918),
      GeoPunto(-17.5291, -63.1918),
      GeoPunto(-17.5291, -63.2018),
    ],
  );

  final Duration latencia;
  late List<Contrato> _contratos;

  /// Simula que no hay señal: [listar] falla con [SinConexion].
  bool sinRed = false;

  /// Simula un error del servidor: [listar] falla con [OperacionRechazada].
  bool conError = false;

  /// Los contratos de la demo, sin pasar por la lectura (para las pruebas).
  List<Contrato> get todos => List.unmodifiable(_contratos);

  @override
  Future<List<Contrato>> listar() async {
    if (latencia > Duration.zero) await Future<void>.delayed(latencia);
    if (sinRed) throw const SinConexion();
    if (conError) {
      throw const OperacionRechazada('No pudimos leer tus trabajos.');
    }
    return List.unmodifiable(_contratos);
  }

  /// Un contrato rescindido pasa a «rescindido», como cuando el servidor lo
  /// deja `cancelada`.
  void marcarRescindido(int id) {
    _contratos = [
      for (final c in _contratos)
        if (c.id == id) c.copiarCon(estado: EstadoContrato.rescindido) else c,
    ];
  }

  @override
  Future<Contrato?> trabajoPorSolicitud(int solicitudId) async =>
      (await listar()).where((c) => c.id == solicitudId).firstOrNull;

  @override
  Future<void> finalizar(int solicitudId) async {
    if (latencia > Duration.zero) await Future<void>.delayed(latencia);
    if (sinRed) throw const SinConexion();
    final actual = _contratos.where((c) => c.id == solicitudId).firstOrNull;
    if (actual?.estado != EstadoContrato.enCurso) {
      throw const OperacionRechazada(
        'Este trabajo ya no se puede marcar como terminado.',
        codigo: 409,
        motivo: 'estado_no_permite_finalizar',
      );
    }
    _contratos = [
      for (final c in _contratos)
        if (c.id == solicitudId)
          c.copiarCon(
            estado: EstadoContrato.finalizado,
            puedeCalificarCliente: true,
          )
        else
          c,
    ];
  }
}
