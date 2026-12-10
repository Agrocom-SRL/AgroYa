import 'dart:typed_data';

/// Estado de aprobación de la cuenta en la verificación de identidad
/// (`GET /api/verificacion`). Lo decide el servidor; la app solo lo muestra.
enum EstadoVerificacion { pendiente, aprobado, suspendido, rechazado, baja }

/// Qué sigue según el servidor (`siguiente_paso`). La app no lo deduce.
enum SiguientePasoVerificacion {
  listo,

  /// Terminal (ADR 0066, punto 8): ya no queda nada por subir y la app sigue
  /// al Inicio sin esperar la revisión. Solo lo responde la subida de una foto.
  inicio,
  subirDocumentos,
  enRevision,
  corregir,
  suspendido,
  baja,
}

/// Las dos fotos de la verificación del cliente.
enum TipoFotoVerificacion {
  selfie,
  documentoIdentidad;

  /// El valor del contrato (`documentos_faltantes`, `documentos[].tipo`).
  String get codigo => switch (this) {
    selfie => 'selfie',
    documentoIdentidad => 'documento_identidad',
  };

  static TipoFotoVerificacion? desdeCodigo(Object? valor) => switch (valor) {
    'selfie' => selfie,
    'documento_identidad' => documentoIdentidad,
    _ => null,
  };
}

/// La revisión de una foto subida (`documentos[].estado`).
enum EstadoFotoVerificacion { enRevision, aprobado, rechazado, vencido }

/// Una foto subida: solo su estado, nunca su contenido (el servidor no la
/// devuelve y la app no la conserva).
class FotoVerificacion {
  const FotoVerificacion({
    required this.id,
    required this.tipo,
    required this.estado,
    this.motivoRechazo,
    this.subidoEn,
  });

  final int id;
  final TipoFotoVerificacion tipo;
  final EstadoFotoVerificacion estado;

  /// Por qué la rechazó un administrador, escrito por el servidor.
  final String? motivoRechazo;
  final DateTime? subidoEn;
}

/// La verificación de identidad de la cuenta de cliente, tal como la informa
/// el servidor. La app no replica reglas: muestra y envía lo que se pide.
class VerificacionIdentidad {
  const VerificacionIdentidad({
    required this.estado,
    required this.siguientePaso,
    this.motivoRechazo,
    this.documentosFaltantes = const [],
    this.verificadaPorOficina = false,
    this.fotos = const [],
  });

  final EstadoVerificacion estado;
  final SiguientePasoVerificacion siguientePaso;

  /// Motivo con que se rechazó la cuenta (solo con `estado` rechazado).
  final String? motivoRechazo;
  final List<TipoFotoVerificacion> documentosFaltantes;

  /// La oficina comprobó la identidad en persona: la app pide completar la
  /// selfie y el documento al entrar, sin bloquear la cuenta.
  final bool verificadaPorOficina;

  /// La más reciente primero.
  final List<FotoVerificacion> fotos;

  /// La foto más reciente de [tipo], si hay.
  FotoVerificacion? ultima(TipoFotoVerificacion tipo) {
    for (final f in fotos) {
      if (f.tipo == tipo) return f;
    }
    return null;
  }

  /// El servidor no admite fotos nuevas en una cuenta suspendida o dada de
  /// baja.
  bool get admiteFotos =>
      siguientePaso != SiguientePasoVerificacion.suspendido &&
      siguientePaso != SiguientePasoVerificacion.baja;
}

/// Una foto recién tomada, solo en memoria hasta que se sube. [borrar] suelta
/// los bytes: se llama siempre al terminar el envío, haya salido bien o mal.
class CapturaVerificacion {
  CapturaVerificacion({
    required this.tipo,
    required Uint8List bytes,
    required this.capturadaEn,
  }) : _bytes = bytes;

  final TipoFotoVerificacion tipo;

  /// El instante en que se tomó con la cámara (`capturada_en` de la selfie).
  final DateTime capturadaEn;

  Uint8List _bytes;
  bool _borrada = false;

  Uint8List get bytes => _bytes;
  bool get borrada => _borrada;

  void borrar() {
    _borrada = true;
    _bytes = Uint8List(0);
  }
}
