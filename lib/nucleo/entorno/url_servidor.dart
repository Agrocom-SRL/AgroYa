import 'api_base_url.dart';

/// Completa con [base] la URL que el servidor entrega relativa a la API (las
/// firmadas de fotos: `/api/personas/7/foto?...`). Las absolutas y los
/// `assets/` quedan igual, así que aplicarla dos veces no cambia nada.
String resolverUrlServidor(String url, {String base = apiBaseUrl}) {
  if (!url.startsWith('/')) return url;
  final raiz = base.endsWith('/') ? base.substring(0, base.length - 1) : base;
  return '$raiz$url';
}
