import 'dart:async';

import 'package:flutter/foundation.dart';

import '../domain/fuente_token_push.dart';
import 'dispositivos_push_repositorio.dart';

/// Mantiene registrado en el servidor el token de push del aparato mientras
/// hay sesión: lo registra al entrar, lo vuelve a registrar cuando el
/// servicio lo renueva y lo retira al salir.
///
/// El push es un extra: ningún fallo de acá interrumpe el inicio de sesión,
/// y el token nunca va a un log ni a un mensaje de error.
class RegistroPush {
  RegistroPush({
    required FuenteTokenPush fuente,
    required DispositivosPushRepositorio dispositivos,
    PlataformaPush? plataforma,
  }) : _fuente = fuente,
       _dispositivos = dispositivos,
       _plataforma = plataforma;

  final FuenteTokenPush _fuente;
  final DispositivosPushRepositorio _dispositivos;
  final PlataformaPush? _plataforma;
  StreamSubscription<String>? _renovaciones;

  PlataformaPush get _plataformaActual =>
      _plataforma ??
      (defaultTargetPlatform == TargetPlatform.iOS
          ? PlataformaPush.ios
          : PlataformaPush.android);

  /// Tras iniciar sesión (o al abrir la app con la sesión guardada). Sin
  /// configuración de push no hace nada. Repetirlo no duplica nada.
  Future<void> alIniciarSesion() async {
    if (!_fuente.configurada) return;
    _renovaciones ??= _fuente.renovaciones.listen(
      (token) => unawaited(_registrar(token)),
      // Sin servicio de push no hay renovaciones; la app sigue sin push.
      onError: (Object _) {},
    );
    try {
      final token = await _fuente.obtenerToken();
      if (token != null) await _registrar(token);
    } on Object {
      // Sin token no hay push; los avisos se siguen viendo dentro de la app.
    }
  }

  /// Al cerrar sesión, **antes** de borrar el token de sesión (la baja va
  /// autenticada): deja de escuchar renovaciones y retira el token. Si el
  /// retiro falla lanza la falla del repositorio; quien cierra la sesión
  /// decide seguir.
  Future<void> alCerrarSesion() async {
    await _renovaciones?.cancel();
    _renovaciones = null;
    await _dispositivos.retirar();
  }

  Future<void> _registrar(String token) async {
    try {
      await _dispositivos.registrar(token, _plataformaActual);
    } on Object {
      // Sin red o rechazado: se reintenta en el próximo inicio o renovación.
    }
  }
}
