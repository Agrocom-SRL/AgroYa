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

/// Las preferencias de avisos de la cuenta: el interruptor general y una por
/// categoría, en el orden en que el servidor las manda. Solo callan el push;
/// el aviso sigue en la campana.
@immutable
class PreferenciasDeAvisos {
  const PreferenciasDeAvisos({required this.general, required this.categorias});

  final bool general;
  final List<PreferenciaDeCategoria> categorias;

  PreferenciasDeAvisos conGeneral(bool valor) =>
      PreferenciasDeAvisos(general: valor, categorias: categorias);

  PreferenciasDeAvisos conCategoria(String id, {required bool activo}) =>
      PreferenciasDeAvisos(
        general: general,
        categorias: [
          for (final c in categorias) c.id == id ? c.conActivo(activo) : c,
        ],
      );

  static PreferenciasDeAvisos deJson(Map<String, dynamic> json) {
    final lista = json['categorias'];
    return PreferenciasDeAvisos(
      general: json['general'] != false,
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
      listEquals(other.categorias, categorias);

  @override
  int get hashCode => Object.hash(general, Object.hashAll(categorias));
}

/// `GET` y `PUT /api/preferencias/avisos`.
abstract interface class PreferenciasDeAvisosRepositorio {
  Future<PreferenciasDeAvisos> leer();

  /// Guarda lo que se envía (lo demás conserva su valor) y devuelve el
  /// catálogo completo ya actualizado.
  Future<PreferenciasDeAvisos> guardar({
    bool? general,
    Map<String, bool>? categorias,
  });
}
