import 'package:agroya/l10n/app_localizations.dart';
import 'package:agroya/nucleo/marketplace/dominio/falla.dart';

/// Los textos de la calificación al cliente, en un solo lugar.
abstract final class TextosCalificarCliente {
  /// La palabra de 0 («Toca una estrella») a 5 («Excelente»).
  static String palabra(AppLocalizations t, int estrellas) =>
      switch (estrellas) {
        1 => t.calificarMalo,
        2 => t.calificarRegular,
        3 => t.calificarBueno,
        4 => t.calificarMuyBueno,
        5 => t.calificarExcelente,
        _ => t.calificarTocaEstrella,
      };

  /// El texto de una etiqueta del catálogo del servidor. Una etiqueta nueva
  /// que esta versión no conoce se muestra legible, sin perderla.
  static String etiqueta(AppLocalizations t, String codigo) => switch (codigo) {
    'puntualidad' => t.calificarEtiquetaPuntualidad,
    'cobertura_pareja' => t.calificarEtiquetaCoberturaPareja,
    'comunicacion' => t.calificarEtiquetaComunicacion,
    'cuidado_entorno' => t.calificarEtiquetaCuidadoEntorno,
    'orden_lote' => t.calificarEtiquetaOrdenLote,
    'acceso_lote' => t.calificarEtiquetaAccesoLote,
    'claridad_pedido' => t.calificarEtiquetaClaridadPedido,
    _ => _legible(codigo),
  };

  static String _legible(String codigo) {
    final texto = codigo.replaceAll('_', ' ').trim();
    if (texto.isEmpty) return codigo;
    return texto[0].toUpperCase() + texto.substring(1);
  }

  /// Qué decirle al proveedor cuando enviar la calificación falla.
  static String falla(AppLocalizations t, FallaMarketplace falla) =>
      switch (falla) {
        SinConexion() => t.calificarClienteSinRed,
        OperacionRechazada(:final mensaje) when mensaje.trim().isNotEmpty =>
          mensaje,
        _ => t.contratoErrorGenerico,
      };
}
