import '../domain/verificador_sms.dart';

/// Modo de desarrollo para simuladores sin Firebase (ADR 0050): no envía SMS.
/// La persona escribe cualquier código de 6 dígitos y la app canjea el token
/// `prueba:<telefono>`, que solo acepta una API local con
/// `FIREBASE_VERIFICADOR_FALSO=true`. Lo elige [usarFirebaseAuthFalso]; un
/// build de producción nunca lo usa.
class VerificadorSmsFalso implements VerificadorSms {
  const VerificadorSmsFalso();

  static const _prefijo = 'prueba:';

  @override
  Future<EnvioSms> enviar(String telefono) async =>
      EnvioSms(id: '$_prefijo$telefono');

  @override
  Future<String> idToken({required String id, required String codigo}) async =>
      id;
}
