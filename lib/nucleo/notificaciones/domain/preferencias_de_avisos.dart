import 'package:flutter/foundation.dart';

/// Una categoría de aviso tal como la entrega `GET /api/preferencias/avisos`:
/// la app pinta lo que el servidor manda (id, título, descripción, estado) y
/// no decide qué categorías hay (ADR 0072 de `agroya-web`).
@immutable
class PreferenciaDeCategoria {
  const PreferenciaDeCategoria({
    required this.id,
    required this.titulo,
    required this.descripcion,
    required this.activo,
    this.ignoraGeneral = false,
  });

  /// Id estable; es también `data.categoria` del push y la categoría de iOS.
  final String id;
  final String titulo;
  final String descripcion;
  final bool activo;

  /// El interruptor general apagado no la calla (solo su propio interruptor).
  final bool ignoraGeneral;

  PreferenciaDeCategoria conActivo(bool valor) => PreferenciaDeCategoria(
    id: id,
    titulo: titulo,
    descripcion: descripcion,
    activo: valor,
    ignoraGeneral: ignoraGeneral,
  );

  static PreferenciaDeCategoria? deJson(Object? json) {
    if (json is! Map) return null;
    final id = json['id']?.toString();
    if (id == null || id.isEmpty) return null;
    return PreferenciaDeCategoria(
      id: id,
      titulo: json['titulo']?.toString() ?? id,
      descripcion: json['descripcion']?.toString() ?? '',
      activo: json['activo'] != false,
      ignoraGeneral: json['ignora_general'] == true,
    );
  }

  @override
  bool operator ==(Object other) =>
      other is PreferenciaDeCategoria &&
      other.id == id &&
      other.titulo == titulo &&
      other.descripcion == descripcion &&
      other.activo == activo &&
      other.ignoraGeneral == ignoraGeneral;

  @override
  int get hashCode =>
      Object.hash(id, titulo, descripcion, activo, ignoraGeneral);
}

/// El horario de silencio de la cuenta. Lo guarda y lo aplica el servidor: la
/// app solo lo muestra y lo edita. Apagado por defecto (22:00 a 06:00).
@immutable
class SilencioDeAvisos {
  const SilencioDeAvisos({
    this.activo = false,
    this.desde = '22:00',
    this.hasta = '06:00',
    this.zona,
  });

  final bool activo;

  /// Hora de inicio `HH:MM`.
  final String desde;

  /// Hora de fin `HH:MM`.
  final String hasta;

  /// Zona horaria que informa el servidor; solo se lee.
  final String? zona;

  SilencioDeAvisos copiarCon({bool? activo, String? desde, String? hasta}) =>
      SilencioDeAvisos(
        activo: activo ?? this.activo,
        desde: desde ?? this.desde,
        hasta: hasta ?? this.hasta,
        zona: zona,
      );

  /// Lo que se envía en el `PUT`: la zona no viaja.
  Map<String, Object> aJson() => {
    'activo': activo,
    'desde': desde,
    'hasta': hasta,
  };

  static SilencioDeAvisos deJson(Object? json) {
    if (json is! Map) return const SilencioDeAvisos();
    return SilencioDeAvisos(
      activo: json['activo'] == true,
      desde: json['desde']?.toString() ?? '22:00',
      hasta: json['hasta']?.toString() ?? '06:00',
      zona: json['zona']?.toString(),
    );
  }

  @override
  bool operator ==(Object other) =>
      other is SilencioDeAvisos &&
      other.activo == activo &&
      other.desde == desde &&
      other.hasta == hasta &&
      other.zona == zona;

  @override
  int get hashCode => Object.hash(activo, desde, hasta, zona);
}

/// Las preferencias de avisos de la cuenta: el interruptor general, el
/// horario de silencio y una por categoría, en el orden en que el servidor las manda. Solo callan el push;
/// el aviso sigue en la campana.
@immutable
class PreferenciasDeAvisos {
  const PreferenciasDeAvisos({
    required this.general,
    required this.categorias,
    this.silencio = const SilencioDeAvisos(),
  });

  final bool general;
  final SilencioDeAvisos silencio;
  final List<PreferenciaDeCategoria> categorias;

  PreferenciasDeAvisos conGeneral(bool valor) => PreferenciasDeAvisos(
    general: valor,
    categorias: categorias,
    silencio: silencio,
  );

  PreferenciasDeAvisos conSilencio(SilencioDeAvisos valor) =>
      PreferenciasDeAvisos(
        general: general,
        categorias: categorias,
        silencio: valor,
      );

  PreferenciasDeAvisos conCategoria(String id, {required bool activo}) =>
      PreferenciasDeAvisos(
        general: general,
        silencio: silencio,
        categorias: [
          for (final c in categorias) c.id == id ? c.conActivo(activo) : c,
        ],
      );

  static PreferenciasDeAvisos deJson(Map<String, dynamic> json) {
    final lista = json['categorias'];
    return PreferenciasDeAvisos(
      general: json['general'] != false,
      silencio: SilencioDeAvisos.deJson(json['silencio']),
      categorias: [
        if (lista is List)
          for (final c in lista) ?PreferenciaDeCategoria.deJson(c),
      ],
    );
  }

  @override
  bool operator ==(Object other) =>
      other is PreferenciasDeAvisos &&
      other.general == general &&
      other.silencio == silencio &&
      listEquals(other.categorias, categorias);

  @override
  int get hashCode =>
      Object.hash(general, silencio, Object.hashAll(categorias));
}

/// `GET` y `PUT /api/preferencias/avisos`.
abstract interface class PreferenciasDeAvisosRepositorio {
  Future<PreferenciasDeAvisos> leer();

  /// Guarda lo que se envía (lo demás conserva su valor) y devuelve el
  /// catálogo completo ya actualizado.
  Future<PreferenciasDeAvisos> guardar({
    bool? general,
    SilencioDeAvisos? silencio,
    Map<String, bool>? categorias,
  });
}
