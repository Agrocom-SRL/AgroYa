import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';

import '../../../entorno/config_firebase.dart';
import '../../../notificaciones/push/inicio_firebase.dart';
import '../domain/verificacion_codigo.dart';
import '../domain/verificador_sms.dart';

/// El SMS del código con Firebase Phone Auth (ADR 0050). Firebase solo
/// verifica el celular: tras obtener el ID token se cierra su sesión, y la
/// sesión de AgroYa la abre la API.
///
/// Sin la configuración de Firebase en el entorno (simuladores iOS, builds sin
/// claves) no hay SMS: lanza [VerificacionCanalNoDisponible] y la pantalla
/// ofrece el correo. Nada de esto escribe el código ni el token en logs.
class VerificadorSmsFirebase implements VerificadorSms {
  VerificadorSmsFirebase(this._config, {FirebaseAuth? auth}) : _auth = auth;

  final ConfigFirebase _config;
  FirebaseAuth? _auth;

  /// `forceResendingToken` del último envío por número (solo en memoria).
  final _reenvio = <String, int?>{};

  Future<FirebaseAuth> _instancia() async {
    final ya = _auth;
    if (ya != null) return ya;
    if (!_config.configurado) throw const VerificacionCanalNoDisponible();
    try {
      final app = await InicioFirebase.de(_config).asegurar();
      return _auth = FirebaseAuth.instanceFor(app: app);
    } on Object {
      throw const VerificacionCanalNoDisponible();
    }
  }

  @override
  Future<EnvioSms> enviar(String telefono) async {
    final auth = await _instancia();
    final enviado = Completer<EnvioSms>();
    final automatico = StreamController<String>.broadcast();
    try {
      await auth.verifyPhoneNumber(
        phoneNumber: telefono,
        forceResendingToken: _reenvio[telefono],
        timeout: const Duration(seconds: 60),
        codeSent: (id, reenvio) {
          _reenvio[telefono] = reenvio;
          if (!enviado.isCompleted) {
            enviado.complete(
              EnvioSms(id: id, codigoAutomatico: automatico.stream),
            );
          }
        },
        // Android: Play Services leyó el SMS (sin permisos de lectura). Se
        // completa la casilla y el flujo sigue solo.
        verificationCompleted: (credencial) {
          final codigo = credencial.smsCode;
          if (codigo != null && !automatico.isClosed) {
            automatico.add(codigo);
            unawaited(automatico.close());
          }
        },
        verificationFailed: (e) {
          if (!enviado.isCompleted) enviado.completeError(fallaDeFirebase(e));
        },
        codeAutoRetrievalTimeout: (_) {
          if (!automatico.isClosed) unawaited(automatico.close());
        },
      );
    } on FirebaseAuthException catch (e) {
      throw fallaDeFirebase(e);
    } on VerificacionCodigoFalla {
      rethrow;
    } on Object {
      throw const VerificacionCanalNoDisponible();
    }
    return enviado.future;
  }

  @override
  Future<String> idToken({required String id, required String codigo}) async {
    final auth = await _instancia();
    try {
      final credencial = PhoneAuthProvider.credential(
        verificationId: id,
        smsCode: codigo,
      );
      final r = await auth.signInWithCredential(credencial);
      final token = await r.user?.getIdToken();
      if (token == null || token.isEmpty) {
        throw const VerificacionErrorDesconocido();
      }
      return token;
    } on FirebaseAuthException catch (e) {
      throw fallaDeFirebase(e);
    } finally {
      // Firebase solo sirve para verificar: su sesión no se conserva.
      try {
        await auth.signOut();
      } on Object {
        // Sin sesión que cerrar.
      }
    }
  }
}

/// La falla de la pantalla del código que corresponde a un error de Firebase.
VerificacionCodigoFalla fallaDeFirebase(FirebaseAuthException e) =>
    switch (e.code) {
      'invalid-verification-code' ||
      'session-expired' ||
      'invalid-verification-id' => const VerificacionCodigoInvalido(),
      'too-many-requests' || 'quota-exceeded' =>
        const VerificacionDemasiadosIntentos(Duration(minutes: 5)),
      'network-request-failed' => const VerificacionSinConexion(),
      'invalid-phone-number' ||
      'missing-phone-number' ||
      'app-not-authorized' ||
      'operation-not-allowed' ||
      'missing-client-identifier' ||
      'captcha-check-failed' ||
      'web-context-cancelled' => const VerificacionCanalNoDisponible(),
      _ => const VerificacionErrorDesconocido(),
    };
