import '../../propiedades/domain/propiedad.dart';
import '../../solicitar/domain/solicitud_repositorio.dart';
import '../domain/cultivos_repositorio.dart';

/// Cultivos en memoria (`MODO_DEMO` y pruebas): las propiedades son las de
/// [_propiedades] y cambiar un cultivo las edita ahí, así el cambio se ve
/// también en Propiedades y al publicar una solicitud.
class CultivosDemo implements CultivosRepositorio {
  CultivosDemo(this._propiedades, {this.latencia = Duration.zero});

  final PropiedadesRepositorio _propiedades;
  final Duration latencia;

  static const _sugeridos = [
    'Soya',
    'Maíz',
    'Girasol',
    'Trigo',
    'Sorgo',
    'Arroz',
    'Caña de azúcar',
  ];

  Future<void> _esperar() async {
    if (latencia > Duration.zero) await Future<void>.delayed(latencia);
  }

  @override
  Future<List<Propiedad>> propiedades() async {
    final todas = <Propiedad>[];
    Object? desde;
    do {
      final pagina = await _propiedades.propiedades(desde: desde);
      todas.addAll(pagina.items);
      desde = pagina.siguiente;
    } while (desde != null);
    return todas;
  }

  @override
  Future<List<String>> sugerencias() async {
    await _esperar();
    return _sugeridos;
  }

  @override
  Future<Propiedad> asignar(Propiedad propiedad, String? cultivo) async {
    await _esperar();
    final nuevo = propiedad.conCultivo(cultivoLimpio(cultivo));
    return _propiedades.actualizar(
      propiedad.id,
      PropiedadNueva(
        lote: nuevo.lote,
        tipoTerreno: propiedad.terreno ?? TipoTerreno.limpio,
        distanciaKm: propiedad.distanciaKm,
        accesos: propiedad.accesos,
      ),
    );
  }
}
