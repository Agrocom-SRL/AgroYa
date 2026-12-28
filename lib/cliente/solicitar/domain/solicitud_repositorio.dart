import 'package:decimal/decimal.dart';

import '../../../nucleo/marketplace/dominio/dominio.dart';
import '../../cultivos/domain/cultivo_sugerido.dart';
import '../../solicitudes/domain/solicitud.dart';

/// Cuántos obstáculos tiene el terreno a fumigar (árboles, postes, líneas
/// eléctricas): el catálogo `limpieza` del lote (HU-73 de `agrocom-api`:
/// `limpio`, `algunos_obstaculos`, `muchos_obstaculos`). El operador lo lee
/// antes de ofertar.
enum TipoTerreno {
  limpio('limpio'),
  algunosObstaculos('algunos_obstaculos'),
  muchosObstaculos('muchos_obstaculos');

  const TipoTerreno(this.codigo);

  /// El código del contrato (`limpieza`).
  final String codigo;

  static TipoTerreno? deCodigo(Object? codigo) {
    for (final t in values) {
      if (t.codigo == codigo) return t;
    }
    return null;
  }
}

/// Cómo están dispuestos los lotes a fumigar (`disposicion_lotes`): todo
/// junto, en lotes separados pero cercanos o en lotes distantes entre sí. Es
/// opcional; el operador la lee para cotizar.
enum DisposicionLotes { continuos, separados, distantes }

/// Presentación del producto que se aplica (el `tipo_insumo` del servidor):
/// el cliente la elige primero y de ella dependen los productos a marcar.
enum TipoProducto { liquido, solido }

/// Los productos que se pueden marcar según su presentación (HU-79,
/// `tipo_insumo` de `agrocom-api`). Es el respaldo sin red de
/// `GET /api/catalogos/productos`; la capa de datos traduce cada nombre al
/// código que acepta `productos` en la solicitud.
abstract final class CatalogoProductos {
  static const insecticida = 'Insecticida';
  static const herbicida = 'Herbicida';
  static const fungicida = 'Fungicida';
  static const fertilizante = 'Fertilizante';
  static const coadyuvante = 'Coadyuvante';
  static const antiespumante = 'Antiespumante';
  static const semillaDePasto = 'Semilla de pasto';

  /// Por presentación, en el orden en que se ofrecen. «Fertilizante» está en
  /// las dos: es el mismo nombre, otro insumo.
  static const porTipo = <TipoProducto, List<String>>{
    TipoProducto.liquido: [
      insecticida,
      herbicida,
      fungicida,
      fertilizante,
      coadyuvante,
      antiespumante,
    ],
    TipoProducto.solido: [fertilizante, semillaDePasto],
  };
}

/// Por qué el cliente declara urgente su solicitud (opcional). El operador lo
/// ve junto a la insignia «Urgente» (ADR 0023).
enum MotivoUrgencia { plaga, siembra, cosecha, clima, otro }

/// Lo que el cliente declara al agregar una propiedad: la ubicación marcada
/// con un punto y sus hectáreas (dentro de [lote]) y cómo se llega. El cultivo
/// y los obstáculos no son de la propiedad: se piden en cada solicitud
/// (ADR 0062).
class PropiedadNueva {
  const PropiedadNueva({
    required this.lote,
    this.accesos,
    this.claveIdempotencia,
  });

  final Lote lote;
  final String? accesos;

  /// UUID que nace en el dispositivo al abrir «Agregar propiedad» y se
  /// reutiliza en cada reintento de ese alta: el servidor devuelve el mismo
  /// terreno en vez de crear otro (`uuid_cliente` de `POST /api/terrenos`).
  final String? claveIdempotencia;
}

/// La solicitud no pudo salir porque el dispositivo no tiene conexión. El
/// formulario conserva lo escrito y el reintento reutiliza la misma clave de
/// idempotencia.
class SolicitudSinConexion implements Exception {
  const SolicitudSinConexion();
}

/// El servidor no deja publicar porque el terreno no tiene departamento y
/// provincia (o no son coherentes): `422` sobre `departamento_codigo` o
/// `provincia_codigo`. La app no lo decide: lleva a completar la ubicación
/// de la propiedad. [mensaje] es el del servidor.
class SolicitudTerrenoSinUbicacion implements Exception {
  const SolicitudTerrenoSinUbicacion([this.mensaje]);

  final String? mensaje;
}

/// El servidor no deja publicar porque la cuenta todavía no está aprobada
/// (`403 cuenta_no_aprobada`, ADR 0046). La app no lo decide: lo muestra.
class SolicitudCuentaNoAprobada implements Exception {
  const SolicitudCuentaNoAprobada([this.mensaje, this.enEspera = false]);

  /// `403 cuenta_en_espera` (ADR 0066): la cuenta está en espera.
  final bool enEspera;

  /// Lo que dijo el servidor, si lo dijo.
  final String? mensaje;
}

/// Lo que el cliente declara para abrir su solicitud a los operadores.
/// `claveIdempotencia` nace en el dispositivo al abrir el formulario para que
/// un reintento no cree dos solicitudes (ADR 0009).
class NuevaSolicitud {
  const NuevaSolicitud({
    required this.lote,
    required this.hectareas,
    required this.cultivo,
    required this.producto,
    required this.fechaDeseada,
    required this.precioHa,
    required this.claveIdempotencia,
    required this.tipoTerreno,
    this.accesos,
    this.observaciones,
    this.contactoId,
    this.justificacionPrecio,
    this.tipoProducto = TipoProducto.liquido,
    this.aplicaciones = 1,
    this.urgente = false,
    this.fechaLimite,
    this.motivoUrgencia,
    this.disposicionLotes,
  });

  final Lote lote;
  final Decimal hectareas;
  final String cultivo;

  /// Productos elegidos, separados por coma.
  final String producto;
  final DateTime fechaDeseada;

  /// Precio por hectárea que propone el cliente.
  final Decimal precioHa;
  final String claveIdempotencia;

  /// Cómo se llega al lote; solo se guarda si el lote es nuevo.
  final String? accesos;
  final String? observaciones;

  /// Persona de contacto de un cliente empresa (`contacto_id` del contrato);
  /// `null` si el cliente es una persona o no eligió.
  final int? contactoId;

  /// Por qué el cliente propone ese precio (opcional, hasta 500
  /// caracteres); el operador lo lee antes de ofertar.
  final String? justificacionPrecio;

  /// Obstáculos del terreno, como los eligió el cliente.
  final TipoTerreno tipoTerreno;

  /// Si el producto que se aplica es líquido o sólido.
  final TipoProducto tipoProducto;

  /// Cuántas aplicaciones se ejecutarán en la fumigación (1 a 3).
  final int aplicaciones;

  /// La declara el cliente con el interruptor «Es urgente»; la app nunca la
  /// marca sola (ADR 0023).
  final bool urgente;

  /// Fecha límite de una solicitud urgente: obligatoria si [urgente].
  final DateTime? fechaLimite;

  /// Motivo opcional de la urgencia.
  final MotivoUrgencia? motivoUrgencia;

  /// Disposición de los lotes, opcional.
  final DisposicionLotes? disposicionLotes;

  /// Total estimado con el precio propuesto.
  Decimal get total => hectareas * precioHa;
}

/// Publicación de una solicitud. Requiere red: no hay outbox en el flavor
/// cliente.
abstract interface class SolicitudRepositorio {
  /// Lotes que el cliente tiene registrados.
  Future<List<Lote>> lotesDelCliente();

  /// Productos que se pueden marcar, por presentación (líquido o sólido),
  /// para elegir sin teclear.
  Future<Map<TipoProducto, List<String>>> productosSugeridos();

  /// Cultivos habituales, para elegir sin teclear.
  Future<List<CultivoSugerido>> cultivosSugeridos();

  /// Crea la solicitud y la abre a los operadores. Lanza [SolicitudSinConexion]
  /// si no hay red.
  Future<Solicitud> publicar(NuevaSolicitud solicitud);
}
