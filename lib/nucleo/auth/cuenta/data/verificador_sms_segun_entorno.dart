import '../../../entorno/config_firebase.dart';
import '../../../entorno/firebase_auth_falso.dart';
import '../domain/verificador_sms.dart';
import 'verificador_sms_falso.dart';
import 'verificador_sms_firebase.dart';

/// El SMS del código de este build (ADR 0050): Firebase Phone Auth con
/// [config], o el modo falso de desarrollo si [falso] (por defecto, el de
/// `FIREBASE_AUTH_FALSO`, que producción ignora).
VerificadorSms verificadorSms(ConfigFirebase config, {bool? falso}) =>
    (falso ?? firebaseAuthFalso)
    ? const VerificadorSmsFalso()
    : VerificadorSmsFirebase(config);
