import '../../../nucleo/marketplace/dominio/geo.dart';
import '../../../nucleo/ubicacion/domain/buscador_lugares.dart';
import '../../../nucleo/ubicacion/domain/catalogo_ubicaciones.dart';
import '../../../nucleo/ubicacion/domain/lugar.dart';

/// Dónde queda un punto del mapa según el centro de municipio más cercano,
/// ya traducido a los códigos del catálogo del servidor. Es una sugerencia:
/// cerca de un límite el centro más cercano puede ser el del municipio
/// vecino, por eso la persona siempre puede cambiarla.
class SugerenciaUbicacion {
  const SugerenciaUbicacion({
    required this.departamentoCodigo,
    required this.municipio,
    this.provinciaCodigo,
  });

  final String departamentoCodigo;

  /// Nula si el índice no conoce la provincia del municipio o el catálogo no
  /// la trae: la persona la elige.
  final String? provinciaCodigo;
  final String municipio;

  /// La sugerencia para [punto], o `null` si está lejos de todo municipio o
  /// el [catalogo] no conoce su departamento.
  static SugerenciaUbicacion? para(
    GeoPunto punto, {
    required IndiceLugares lugares,
    required CatalogoUbicaciones catalogo,
  }) {
    final cercano = lugares.municipioMasCercano(
      punto,
      departamentoPreferido: catalogo.nombreDepartamento(
        CatalogoUbicaciones.departamentoPorDefecto,
      ),
    );
    return cercano == null ? null : deMunicipio(cercano, catalogo);
  }

  static SugerenciaUbicacion? deMunicipio(
    Lugar municipio,
    CatalogoUbicaciones catalogo,
  ) {
    final departamento = catalogo.codigoDepartamento(municipio.departamento);
    if (departamento == null) return null;
    return SugerenciaUbicacion(
      departamentoCodigo: departamento,
      provinciaCodigo: catalogo.codigoProvincia(
        departamento,
        municipio.provincia,
      ),
      municipio: municipio.nombre,
    );
  }
}
