import '../domain/version.dart';

/// Demo y pruebas: nunca exige actualizar.
class VersionDemo implements VersionRepositorio {
  @override
  Future<ExigenciaVersion> consultar({
    required String app,
    required String plataforma,
  }) async => const ExigenciaVersion(
    minima: '0.0.0',
    recomendada: '0.0.0',
    urlTienda: 'https://agroya.com.bo',
  );
}
