import '../../../nucleo/marketplace/dominio/dominio.dart';
import '../../demo/almacen_demo_cliente.dart';
import '../../solicitar/domain/solicitud_repositorio.dart';
import '../domain/propiedad.dart';

/// Propiedades en memoria (`MODO_DEMO` y pruebas). Lee los lotes de [_lotes]
/// (los de la demo) y les agrega lo que el contrato todavía no tiene: el
/// estado del terreno, la distancia y cómo se llega
/// (`docs/gestion/brechas-api.md`). Lo que se guarda vive mientras la app
/// está abierta; con [almacen] entra además a los lotes de la demo, así la
/// propiedad nueva aparece al publicar una solicitud.
class PropiedadesDemo implements PropiedadesRepositorio {
  PropiedadesDemo(
    this._lotes, {
    this.almacen,
    this.latencia = const Duration(milliseconds: 500),
  });

  final SolicitudRepositorio _lotes;

  /// Estado compartido de la demo: su `sinRed` simula la falta de red.
  final AlmacenDemoCliente? almacen;
  final Duration latencia;

  /// Estado del terreno de los lotes de `DatosDemo`.
  static const _terrenosDemo = {
    'lote-trigo': TipoTerreno.muchosObstaculos,
    'lote-soya-norte': TipoTerreno.algunosObstaculos,
  };

  final _nuevas = <Lote>[];
  final _declarado = <String, PropiedadNueva>{};
  var _siguiente = 1;

  Future<void> _esperar() async {
    if (latencia > Duration.zero) await Future<void>.delayed(latencia);
    almacen?.exigirRed();
  }

  @override
  Future<List<Propiedad>> propiedades() async {
    await _esperar();
    final lotes = [...await _lotes.lotesDelCliente()];
    for (final l in _nuevas) {
      if (!lotes.any((o) => o.id == l.id)) lotes.add(l);
    }
    lotes.sort((a, b) => a.nombre.compareTo(b.nombre));
    return [for (final l in lotes) _propiedad(l)];
  }

  Propiedad _propiedad(Lote lote) {
    final declarado = _declarado[lote.id];
    return Propiedad(
      lote: lote,
      terreno:
          declarado?.tipoTerreno ??
          _terrenosDemo[lote.id] ??
          TipoTerreno.limpio,
      distanciaKm: declarado?.distanciaKm,
      accesos: declarado?.accesos,
    );
  }

  @override
  Future<Propiedad> guardar(PropiedadNueva nueva) async {
    await _esperar();
    final lote = Lote(
      id: 'propiedad-demo-${_siguiente++}',
      nombre: nueva.lote.nombre,
      zona: nueva.lote.zona,
      cultivo: nueva.lote.cultivo,
      hectareas: nueva.lote.hectareas,
      poligono: [nueva.lote.centro],
    );
    _declarado[lote.id] = nueva;
    final enLaDemo = almacen?.datos.lotes;
    if (enLaDemo != null) {
      enLaDemo.add(lote);
    } else {
      _nuevas.add(lote);
    }
    return _propiedad(lote);
  }
}
