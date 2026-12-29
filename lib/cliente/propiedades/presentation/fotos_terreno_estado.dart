import 'dart:typed_data';

import 'package:agroya/cliente/propiedades/domain/fotos_terreno_repositorio.dart';
import 'package:agroya/nucleo/marketplace/dominio/dominio.dart';

/// Dónde está una foto del terreno.
enum SituacionFoto {
  /// Ya está en el servidor.
  guardada,

  /// Subiendo ahora.
  subiendo,

  /// Elegida para un terreno que todavía no existe: sale al publicar.
  pendiente,

  /// La subida falló; se puede reintentar o quitar.
  fallida,

  /// Borrándose del servidor ahora.
  quitando,
}

class FotoDeTerreno {
  const FotoDeTerreno({
    required this.clave,
    required this.situacion,
    this.servidor,
    this.bytes,
  });

  /// Una foto que ya estaba en el servidor.
  FotoDeTerreno.guardada(FotoTerreno foto)
    : this(
        clave: 'servidor-${foto.id}',
        situacion: SituacionFoto.guardada,
        servidor: foto,
      );

  /// Identifica la foto en la pantalla (la del servidor no la tiene hasta
  /// subir).
  final String clave;
  final SituacionFoto situacion;

  /// La foto tal como la entregó el servidor, si ya subió.
  final FotoTerreno? servidor;

  /// Id en el servidor, si ya subió.
  int? get id => servidor?.id;

  /// URL firmada de corta vida de una foto del servidor.
  String? get url => servidor?.url;

  /// La foto comprimida que se eligió en este celular.
  final Uint8List? bytes;

  FotoDeTerreno copiarCon({SituacionFoto? situacion, FotoTerreno? servidor}) =>
      FotoDeTerreno(
        clave: clave,
        situacion: situacion ?? this.situacion,
        servidor: servidor ?? this.servidor,
        bytes: bytes,
      );
}

class FotosTerrenoEstado {
  const FotosTerrenoEstado({
    this.fotos = const [],
    this.terrenoId,
    this.mensaje,
    this.esError = false,
    this.sinRed = false,
    this.cambios = 0,
    this.bloqueo,
  });

  final List<FotoDeTerreno> fotos;

  /// El terreno al que se suben; `null` mientras es un contorno nuevo.
  final int? terrenoId;
  final String? mensaje;
  final bool esError;
  final bool sinRed;

  /// Cuántas veces la persona subió o quitó una foto del servidor. Al crecer,
  /// quien muestra la propiedad en otra parte la pone al día con [guardadas].
  final int cambios;

  /// `403` de cuenta recién recibido: la pantalla ofrece la salida.
  final String? bloqueo;

  /// Las fotos que el servidor ya tiene.
  List<FotoTerreno> get guardadas => [for (final f in fotos) ?f.servidor];

  bool get lleno => fotos.length >= FotosTerrenoRepositorio.maximo;
  bool get ocupado => fotos.any((f) => f.situacion == SituacionFoto.subiendo);
  bool get hayFallidas =>
      fotos.any((f) => f.situacion == SituacionFoto.fallida);

  FotosTerrenoEstado copiarCon({
    List<FotoDeTerreno>? fotos,
    Object? terrenoId = _igual,
    Object? mensaje = _igual,
    bool? esError,
    bool? sinRed,
    int? cambios,
    String? bloqueo,
  }) => FotosTerrenoEstado(
    bloqueo: bloqueo,
    fotos: fotos ?? this.fotos,
    terrenoId: identical(terrenoId, _igual)
        ? this.terrenoId
        : terrenoId as int?,
    mensaje: identical(mensaje, _igual) ? this.mensaje : mensaje as String?,
    esError: esError ?? this.esError,
    sinRed: sinRed ?? this.sinRed,
    cambios: cambios ?? this.cambios,
  );
}

const _igual = Object();
