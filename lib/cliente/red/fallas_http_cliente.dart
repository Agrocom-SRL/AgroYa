import '../../nucleo/api/api_client.dart';
import '../../nucleo/api/api_excepcion.dart';
import '../../nucleo/api/marketplace_http.dart';
import '../../nucleo/marketplace/dominio/dominio.dart';
import '../ofertas/domain/oferta_recibida.dart';
import 'package:agroya/nucleo/chat/domain/chat.dart';

/// La puerta HTTP del flavor cliente: la común de `nucleo/api`
/// ([MarketplaceHttp]) con la traducción de fallos del cliente
/// ([FallasHttpCliente.proteger]).
MarketplaceHttp httpCliente(ApiClient api) =>
    MarketplaceHttp(api, proteger: FallasHttpCliente.proteger);

/// Cómo el flavor cliente traduce los fallos de red a [FallaMarketplace]
/// (`SinConexion`, `ChatCerrado`, `OfertaCambio` u `OperacionRechazada` con
/// un mensaje en español que la pantalla puede mostrar tal cual). No envuelve
/// [ApiClient]: la única puerta HTTP es [MarketplaceHttp] (ADR 0060, fase 4).
abstract final class FallasHttpCliente {
  /// Ejecuta [llamada] y convierte cualquier [ApiExcepcion] en la falla de
  /// dominio equivalente. Las fallas de dominio ya traducidas pasan intactas.
  static Future<T> proteger<T>(Future<T> Function() llamada) async {
    try {
      return await llamada();
    } on ApiExcepcionRed {
      throw const SinConexion();
    } on ApiExcepcionServidor catch (e) {
      if (e.codigo == 409) {
        final codigo = codigoDeError(e.cuerpo);
        if (codigo == 'chat_cerrado') throw const ChatCerrado();
        if (_codigosDeCambio.contains(codigo)) {
          throw OfertaCambio(
            mensajeDeValidacion(e.cuerpo) ??
                'La oferta cambió. Revisa las ofertas actuales.',
          );
        }
      }
      throw OperacionRechazada(
        // La suspensión la explica el servidor; el resto de los `403`, no.
        e.codigo == 403 && codigoDeError(e.cuerpo) == 'cuenta_restringida'
            ? mensajeDeValidacion(e.cuerpo) ??
                  mensajeDeServidor(e.codigo, e.cuerpo)
            : mensajeDeServidor(e.codigo, e.cuerpo),
        codigo: e.codigo,
        motivo: codigoDeError(e.cuerpo),
        errores: e.codigo == 422 ? erroresPorCampo(e.cuerpo) : const {},
      );
    } on ApiExcepcionDesconocida {
      throw const OperacionRechazada(_mensajeGenerico);
    }
  }

  /// Respuestas `409` de la negociación: la oferta o la solicitud cambiaron
  /// mientras el cliente decidía (ADR 0016).
  static const _codigosDeCambio = {
    'oferta_no_vigente',
    'solicitud_ya_adjudicada',
    'equipo_no_disponible',
  };

  /// El `codigo` de máquina que el servidor agrega a un error, si viene.
  static String? codigoDeError(Object? cuerpo) =>
      cuerpo is Map && cuerpo['codigo'] is String
      ? cuerpo['codigo'] as String
      : null;

  static const _mensajeGenerico =
      'No pudimos completar la operación. Vuelve a intentarlo en un momento.';

  /// Mensaje en español para una respuesta de error del servidor. Un `422`
  /// trae el motivo escrito por el servidor; el resto, un texto fijo según
  /// el código, para no mostrar jerga técnica.
  static String mensajeDeServidor(int codigo, Object? cuerpo) {
    return switch (codigo) {
      401 => 'Tu sesión venció. Ingresa de nuevo.',
      403 => 'Esta cuenta no tiene permiso para hacer esto.',
      404 => 'No encontramos lo que buscas. Puede haber cambiado.',
      409 =>
        mensajeDeValidacion(cuerpo) ?? 'Esta operación ya se había registrado.',
      422 =>
        mensajeDeValidacion(cuerpo) ??
            'Revisa los datos y vuelve a intentarlo.',
      429 => 'Demasiados intentos. Espera un momento y vuelve a intentarlo.',
      >= 500 => 'Tuvimos un problema. Vuelve a intentarlo en un momento.',
      _ => _mensajeGenerico,
    };
  }

  /// El `message` de un `422` de Laravel, si viene.
  static String? mensajeDeValidacion(Object? cuerpo) {
    if (cuerpo is Map && cuerpo['message'] is String) {
      final m = (cuerpo['message'] as String).trim();
      if (m.isNotEmpty) return m;
    }
    return null;
  }

  /// Errores por campo de un `422`: `{campo: primer mensaje}`.
  static Map<String, String> erroresPorCampo(Object? cuerpo) {
    final salida = <String, String>{};
    if (cuerpo is Map && cuerpo['errors'] is Map) {
      (cuerpo['errors'] as Map).forEach((campo, mensajes) {
        if (mensajes is List && mensajes.isNotEmpty) {
          salida['$campo'] = '${mensajes.first}';
        }
      });
    }
    return salida;
  }
}
