import 'package:shared_preferences/shared_preferences.dart';

/// Si la persona ya vio la presentación inicial. Es una preferencia de la
/// interfaz, no un dato de la cuenta: vive en el dispositivo.
abstract interface class OnboardingStore {
  Future<bool> visto();
  Future<void> marcar();
}

/// [OnboardingStore] en `shared_preferences`, con la [clave] de cada app.
/// Las preferencias se abren recién al primer uso.
class OnboardingStoreLocal implements OnboardingStore {
  OnboardingStoreLocal({
    required this.clave,
    Future<SharedPreferences> Function()? preferencias,
  }) : _preferencias = preferencias ?? SharedPreferences.getInstance;

  final Future<SharedPreferences> Function() _preferencias;
  final String clave;

  @override
  Future<bool> visto() async => (await _preferencias()).getBool(clave) ?? false;

  @override
  Future<void> marcar() async => (await _preferencias()).setBool(clave, true);
}
