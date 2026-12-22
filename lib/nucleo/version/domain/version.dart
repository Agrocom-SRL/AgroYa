/// Versión `x.y.z` comparable. La app solo compara: qué versión es la
/// mínima y la recomendada lo decide el servidor (ADR 0099).
class VersionSemver implements Comparable<VersionSemver> {
  const VersionSemver(this.mayor, this.menor, this.parche);

  final int mayor;
  final int menor;
  final int parche;

  static final _formato = RegExp(r'^v?(\d+)(?:\.(\d+))?(?:\.(\d+))?');

  /// `null` si el texto no empieza con números de versión. Ignora un sufijo
  /// como `-beta.1` o `+12`.
  static VersionSemver? tryParse(String? texto) {
    final m = _formato.firstMatch((texto ?? '').trim());
    if (m == null) return null;
    return VersionSemver(
      int.parse(m.group(1)!),
      int.parse(m.group(2) ?? '0'),
      int.parse(m.group(3) ?? '0'),
    );
  }

  @override
  int compareTo(VersionSemver other) {
    if (mayor != other.mayor) return mayor.compareTo(other.mayor);
    if (menor != other.menor) return menor.compareTo(other.menor);
    return parche.compareTo(other.parche);
  }

  bool operator <(VersionSemver other) => compareTo(other) < 0;

  @override
  bool operator ==(Object other) =>
      other is VersionSemver && compareTo(other) == 0;

  @override
  int get hashCode => Object.hash(mayor, menor, parche);

  @override
  String toString() => '$mayor.$menor.$parche';
}

/// Lo que publica `GET /api/apps/version`.
class ExigenciaVersion {
  const ExigenciaVersion({
    required this.minima,
    required this.recomendada,
    required this.urlTienda,
  });

  final String minima;
  final String recomendada;
  final String urlTienda;

  @override
  bool operator ==(Object other) =>
      other is ExigenciaVersion &&
      other.minima == minima &&
      other.recomendada == recomendada &&
      other.urlTienda == urlTienda;

  @override
  int get hashCode => Object.hash(minima, recomendada, urlTienda);
}

/// No se pudo leer la versión exigida; la app sigue sin bloquear.
class VersionExcepcion implements Exception {
  const VersionExcepcion();

  @override
  String toString() => 'VersionExcepcion';
}

/// La versión mínima y la recomendada de esta app
/// (`GET /api/apps/version`, sin token).
abstract interface class VersionRepositorio {
  Future<ExigenciaVersion> consultar({
    required String app,
    required String plataforma,
  });
}
