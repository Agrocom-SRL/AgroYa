import 'canal_aviso.dart';

/// Cómo presenta este teléfono los avisos de un canal: encendido o
/// silenciado. Es una preferencia del aparato (qué suena); lo que el
/// servidor avisa o no, y el horario de silencio, lo deciden las preferencias
/// que guarda el servidor.
class PreferenciaCanal {
  const PreferenciaCanal({this.activo = true});

  final bool activo;

  PreferenciaCanal copiarCon({bool? activo}) =>
      PreferenciaCanal(activo: activo ?? this.activo);

  Map<String, Object?> aJson() => {'activo': activo};

  static PreferenciaCanal deJson(Object? json) {
    if (json is! Map) return const PreferenciaCanal();
    return PreferenciaCanal(activo: json['activo'] != false);
  }

  @override
  bool operator ==(Object other) =>
      other is PreferenciaCanal && other.activo == activo;

  @override
  int get hashCode => activo.hashCode;
}

/// Las preferencias de todos los canales de este teléfono.
class PreferenciasCanales {
  const PreferenciasCanales([this._porCanal = const {}]);

  final Map<CanalAviso, PreferenciaCanal> _porCanal;

  PreferenciaCanal de(CanalAviso canal) => canal.obligatorio
      ? const PreferenciaCanal()
      : _porCanal[canal] ?? const PreferenciaCanal();

  /// ¿Se presenta un aviso de [canal] en este teléfono? Un canal obligatorio
  /// siempre se presenta.
  bool permite(CanalAviso canal) {
    if (canal.obligatorio) return true;
    return de(canal).activo;
  }

  PreferenciasCanales con(CanalAviso canal, PreferenciaCanal preferencia) =>
      PreferenciasCanales({..._porCanal, canal: preferencia});

  Map<String, Object?> aJson() => {
    for (final e in _porCanal.entries) e.key.codigo: e.value.aJson(),
  };

  static PreferenciasCanales deJson(Object? json) {
    if (json is! Map) return const PreferenciasCanales();
    return PreferenciasCanales({
      for (final e in json.entries)
        ?CanalAviso.deCodigo('${e.key}'): PreferenciaCanal.deJson(e.value),
    });
  }
}

/// Dónde se guardan las preferencias de canal del aparato.
abstract interface class PreferenciasCanalesStore {
  Future<PreferenciasCanales> leer();

  Future<void> guardar(PreferenciasCanales preferencias);
}

class PreferenciasCanalesMemoria implements PreferenciasCanalesStore {
  PreferenciasCanales _valor = const PreferenciasCanales();

  @override
  Future<PreferenciasCanales> leer() async => _valor;

  @override
  Future<void> guardar(PreferenciasCanales preferencias) async =>
      _valor = preferencias;
}
