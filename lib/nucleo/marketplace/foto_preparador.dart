import 'dart:typed_data';

import '../camara/selector_imagen.dart';
import '../evidencias/compresor_adaptativo.dart' show FotoDemasiadoPesada;
import '../../l10n/app_localizations.dart';
import '../evidencias/compresor_evidencia.dart';
import 'dominio/falla.dart';

/// De dónde sale la foto que la persona va a subir. [selfie] es solo cámara
/// frontal, sin galería.
enum OrigenFoto { camara, galeria, selfie }

/// Elige una foto (cámara o galería) y la deja comprimida a menos de 300 KB,
/// lista para subir (invariante 7). Una sola puerta para las fotos de perfil
/// y de terreno, en los tres flavors.
class PreparadorFoto {
  const PreparadorFoto(this._selector, this._compresor);

  final SelectorImagen _selector;
  final CompresorEvidencia _compresor;

  /// Los bytes comprimidos, o `null` si la persona canceló. Lanza
  /// [OperacionRechazada] si la foto no se puede dejar bajo el tope.
  Future<Uint8List?> preparar(OrigenFoto origen) async {
    final original = switch (origen) {
      OrigenFoto.camara => await _selector.tomarFoto(),
      OrigenFoto.galeria => await _selector.elegirDeGaleria(),
      OrigenFoto.selfie => await _selector.tomarSelfie(),
    };
    if (original == null) return null;
    try {
      return await _compresor.comprimir(original);
    } on FotoDemasiadoPesada {
      throw const FotoMuyPesada();
    }
  }
}

/// La foto no baja del tope de 300 KB ni con la compresión más fuerte.
class FotoMuyPesada implements Exception {
  const FotoMuyPesada();
}

/// El texto para la persona y si el fallo fue falta de red, para cualquier
/// error de una operación en línea.
({String mensaje, bool sinRed}) describirFalla(
  Object error, {
  required AppLocalizations l10n,
  required String porDefecto,
}) {
  if (error is SinConexion) {
    return (mensaje: l10n.fotoSinConexionReintentar, sinRed: true);
  }
  if (error is FotoMuyPesada) {
    return (mensaje: l10n.fotoMuyPesada, sinRed: false);
  }
  if (error is PermisoCamaraDenegado) {
    return (mensaje: l10n.permisosDenegadoCamara, sinRed: false);
  }
  if (error is CamaraNoDisponible) {
    return (mensaje: l10n.documentosCamaraNoDisponible, sinRed: false);
  }
  if (error is PermisoGaleriaDenegado) {
    return (mensaje: l10n.permisosDenegadoGaleria, sinRed: false);
  }
  if (error is FotoNoProcesable) {
    return (mensaje: l10n.fotoNoProcesable, sinRed: false);
  }
  if (error is OperacionRechazada) {
    return (mensaje: error.mensaje, sinRed: false);
  }
  return (mensaje: porDefecto, sinRed: false);
}
