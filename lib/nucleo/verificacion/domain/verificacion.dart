import 'dart:typed_data';

import 'package:agroya/nucleo/documentos/versiones_archivo.dart';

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

/// Las fotos de la verificación del cliente: la selfie y la cédula por los dos
/// lados, siempre con la cámara. [documentoIdentidad] es el documento anterior
/// de un cliente ya aprobado (ADR 0098 de la API): solo se muestra, no se pide.
enum TipoFotoVerificacion {
  selfie,
  cedulaAnverso,
  cedulaReverso,
  documentoIdentidad;

  /// Lo que se le pide a un cliente nuevo, en este orden.
  static const pedidas = [selfie, cedulaAnverso, cedulaReverso];

  /// La persona puede enviarla: el servidor rechaza con `422` el documento
  /// anterior (ADR 0098 de la API), que solo se muestra; ya aprobado, cubre
  /// las dos caras de la cédula.
  bool get seEnvia => this != documentoIdentidad;

  /// El valor del contrato (`documentos_faltantes`, `documentos[].tipo`).
  String get codigo => switch (this) {
    selfie => 'selfie',
    cedulaAnverso => 'cedula_anverso',
    cedulaReverso => 'cedula_reverso',
    documentoIdentidad => 'documento_identidad',
  };

  static TipoFotoVerificacion? desdeCodigo(Object? valor) => switch (valor) {
    'selfie' => selfie,
    'cedula_anverso' => cedulaAnverso,
    'cedula_reverso' => cedulaReverso,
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

/// La selfie o el documento con sus versiones (`requisitos` de
/// `GET /api/verificacion`, ADR 0073 de la API y 0043 de la app): la vigente,
/// el reemplazo pendiente de verificación y las acciones que permite el
/// servidor. La app solo las muestra.
class RequisitoVerificacion {
  const RequisitoVerificacion({
    required this.tipo,
    required this.puedeSubir,
    this.vigente,
    this.reemplazoPendiente,
    this.reemplazoRechazado,
    this.versionActual,
  });

  final TipoFotoVerificacion tipo;
  final bool puedeSubir;
  final VersionDocumento? vigente;
  final VersionDocumento? reemplazoPendiente;
  final VersionDocumento? reemplazoRechazado;

  /// Lo que se muestra: la vigente o, sin vigente, la sin revisar o rechazada.
  final VersionDocumento? versionActual;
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
    this.requisitos = const [],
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

  /// La selfie y el documento con sus versiones; vacío si el servidor no los
  /// informa.
  final List<RequisitoVerificacion> requisitos;

  /// Qué filas mostrar: lo que informa el servidor y, sin requisitos, lo que
  /// se pide a un cliente nuevo. Un cliente aprobado con su documento anterior
  /// ve «Documento de identidad» en lugar de las dos caras.
  List<TipoFotoVerificacion> get tiposAMostrar => requisitos.isEmpty
      ? TipoFotoVerificacion.pedidas
      : [for (final r in requisitos) r.tipo];

  RequisitoVerificacion? requisito(TipoFotoVerificacion tipo) {
    for (final r in requisitos) {
      if (r.tipo == tipo) return r;
    }
    return null;
  }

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
    this.nombreArchivo = 'foto.jpg',
  }) : _bytes = bytes;

  final TipoFotoVerificacion tipo;

  /// El instante en que se tomó con la cámara (`capturada_en` de la selfie).
  final DateTime capturadaEn;

  /// Con su extensión: un PDF elegido del dispositivo viaja como `.pdf`.
  final String nombreArchivo;

  Uint8List _bytes;
  bool _borrada = false;

  Uint8List get bytes => _bytes;
  bool get borrada => _borrada;

  void borrar() {
    _borrada = true;
    _bytes = Uint8List(0);
  }
}
