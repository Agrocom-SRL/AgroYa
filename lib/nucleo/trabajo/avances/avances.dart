import 'dart:typed_data';

/// Largo máximo del comentario de una foto; el servidor lo valida también.
const int largoMaximoComentarioAvance = 280;

/// Una foto que el operador subió para mostrar cómo va el trabajo (ADR 0066).
class Avance {
  const Avance({
    required this.id,
    required this.url,
    required this.creadoEn,
    this.comentario,
    this.urlMiniatura,
    this.puedeQuitar = false,
  });

  final int id;

  /// La foto a su tamaño. Las URL son relativas, firmadas y vencen a los 15
  /// minutos: volver a leer las renueva.
  final String url;

  /// Los derivados chicos pueden faltar: entonces se usa [url].
  final String? urlMiniatura;
  final DateTime creadoEn;
  final String? comentario;

  /// El servidor deja quitarla: es propia y el trabajo sigue en curso.
  final bool puedeQuitar;

  String get miniatura => urlMiniatura ?? url;
}

/// Las fotos del avance de un trabajo, la más reciente primero, y lo que el
/// servidor deja hacer.
class AvancesDelTrabajo {
  const AvancesDelTrabajo({
    this.fotos = const [],
    this.puedeSubir = false,
    this.maximo = 20,
  });

  final List<Avance> fotos;
  final bool puedeSubir;
  final int maximo;

  bool get lleno => fotos.length >= maximo;
}

/// Las fotos del avance (`/api/solicitudes/{id}/avances`, ADR 0104 de
/// `agroya-web`). Todo en línea: sin red lanza `SinConexion`.
abstract interface class AvancesRepositorio {
  Future<AvancesDelTrabajo> listar(int solicitudId);

  /// Sube una foto. [uuid] la identifica: reintentar con el mismo no la
  /// duplica. [alAvanzar] recibe cuánto se envió, de 0 a 1.
  Future<Avance> subir(
    int solicitudId, {
    required String uuid,
    required Uint8List bytes,
    String? comentario,
    void Function(double avance)? alAvanzar,
  });

  Future<void> quitar(int solicitudId, int avanceId);
}
