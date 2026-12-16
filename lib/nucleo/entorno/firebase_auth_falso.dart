import 'package:flutter/foundation.dart' show kReleaseMode;

import 'api_base_url.dart';

/// `FIREBASE_AUTH_FALSO=true` en `config/env.local*.json` salta Firebase en
/// los simuladores (ADR 0050). Es solo de desarrollo: se ignora en un build
/// de release y contra cualquier API que no sea local en texto plano
/// (`staging` y `produccion` van por HTTPS).
const bool _pedido = bool.fromEnvironment('FIREBASE_AUTH_FALSO');

/// El modo falso de este build.
final bool firebaseAuthFalso = usarFirebaseAuthFalso(
  pedido: _pedido,
  release: kReleaseMode,
  apiBase: apiBaseUrl,
);

/// Regla del modo falso, separada para probarla.
bool usarFirebaseAuthFalso({
  required bool pedido,
  required bool release,
  required String apiBase,
}) => pedido && !release && apiBase.startsWith('http://');
