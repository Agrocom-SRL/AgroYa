import '../../../paginacion/pagina_de.dart';
import 'notificacion.dart';

/// Los avisos y mensajes recibidos por la cuenta. Online-first: se lee del
/// servidor al abrir la bandeja. Lanza `FallaMarketplace` (`SinConexion` u
/// `OperacionRechazada`).
abstract interface class BandejaRepositorio {
  /// Una página de los avisos, los más recientes primero; [desde] es `null`
  /// para la primera y el `siguiente` de la anterior después.
  Future<PaginaDe<Notificacion>> listar({Object? desde});

  /// Marca un aviso como leído; es idempotente.
  Future<void> marcarLeida(int id);

  /// Marca como leídos todos los avisos pendientes.
  Future<void> marcarTodasLeidas();
}
