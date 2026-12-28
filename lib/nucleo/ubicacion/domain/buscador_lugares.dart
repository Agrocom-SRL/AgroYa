import '../../marketplace/dominio/geo.dart';
import 'lugar.dart';

/// Busca lugares de Bolivia por nombre para ubicar el mapa. No usa la red
/// ni la ubicación del dispositivo: el índice viaja con la app.
abstract interface class BuscadorLugares {
  /// Hasta [limite] lugares cuyo nombre tiene una palabra que empieza con
  /// cada palabra de [texto], sin distinguir tildes ni mayúsculas. Con
  /// menos de [IndiceLugares.minimoCaracteres] letras devuelve una lista
  /// vacía.
  Future<List<Lugar>> buscar(String texto, {int limite = IndiceLugares.limite});
}

/// Índice en memoria de [Lugar] con la búsqueda por prefijo de palabra.
///
/// Orden de los resultados: primero los que empiezan con el texto completo,
/// después por tipo (provincia, localidad, municipio: la localidad es el
/// pueblo que la persona conoce; el punto del municipio es el centro de un
/// área que puede ser muy grande) y por población, de mayor a menor.
class IndiceLugares {
  IndiceLugares(List<Lugar> lugares)
    : _entradas = [
        for (final l in lugares)
          _Entrada(l, normalizarTexto(l.nombre).split(' ')),
      ];

  final List<_Entrada> _entradas;

  /// Cuántos resultados devuelve como máximo.
  static const int limite = 8;

  /// Letras mínimas para buscar: con una sola salen cientos de lugares.
  static const int minimoCaracteres = 2;

  int get cantidad => _entradas.length;

  /// Más lejos que esto de todo municipio, el punto no está en Bolivia.
  static const double _alcanceKm = 200;

  /// Cuánto más cerca tiene que estar otro departamento para ganarle al
  /// preferido.
  static const double _margenPreferido = 1.25;

  /// Los municipios del índice, por orden alfabético.
  late final List<Lugar> municipios = List.unmodifiable(
    [
      for (final e in _entradas)
        if (e.lugar.tipo == TipoLugar.municipio) e.lugar,
    ]..sort(
      (a, b) => normalizarTexto(a.nombre).compareTo(normalizarTexto(b.nombre)),
    ),
  );

  /// El municipio cuyo centro queda más cerca de [punto], sin red; `null` si
  /// todos quedan lejos. No es el municipio que lo contiene: el índice solo
  /// trae centros. Por eso, cerca de un límite, un municipio del
  /// [departamentoPreferido] gana aunque el de otro departamento esté apenas
  /// más cerca.
  Lugar? municipioMasCercano(GeoPunto punto, {String? departamentoPreferido}) {
    Lugar? cercano, preferido;
    var km = double.infinity, kmPreferido = double.infinity;
    for (final m in municipios) {
      final d = distanciaKm(punto, m.punto);
      if (d < km) (cercano, km) = (m, d);
      if (m.departamento == departamentoPreferido && d < kmPreferido) {
        (preferido, kmPreferido) = (m, d);
      }
    }
    if (km > _alcanceKm) return null;
    return kmPreferido <= km * _margenPreferido ? preferido : cercano;
  }

  static const _rangoTipo = {
    TipoLugar.provincia: 0,
    TipoLugar.localidad: 1,
    TipoLugar.municipio: 2,
  };

  List<Lugar> buscar(String texto, {int limite = IndiceLugares.limite}) {
    final consulta = normalizarTexto(texto);
    if (consulta.replaceAll(' ', '').length < minimoCaracteres) {
      return const [];
    }
    final partes = consulta.split(' ');
    final encontrados = <(_Entrada, bool)>[];
    for (final e in _entradas) {
      if (_coincide(e.palabras, partes)) {
        encontrados.add((e, e.palabras.join(' ').startsWith(consulta)));
      }
    }
    encontrados.sort((a, b) {
      if (a.$2 != b.$2) return a.$2 ? -1 : 1;
      final la = a.$1.lugar;
      final lb = b.$1.lugar;
      final tipo = _rangoTipo[la.tipo]!.compareTo(_rangoTipo[lb.tipo]!);
      if (tipo != 0) return tipo;
      final poblacion = lb.poblacion.compareTo(la.poblacion);
      if (poblacion != 0) return poblacion;
      return la.nombre.compareTo(lb.nombre);
    });
    return [for (final (e, _) in encontrados.take(limite)) e.lugar];
  }

  /// Cada parte de la consulta es el comienzo de una palabra distinta del
  /// nombre («san mat» → «San Matías»; «mat san» también).
  static bool _coincide(List<String> palabras, List<String> partes) {
    final usadas = List<bool>.filled(palabras.length, false);
    for (final parte in partes) {
      var hallada = false;
      for (var i = 0; i < palabras.length; i++) {
        if (!usadas[i] && palabras[i].startsWith(parte)) {
          usadas[i] = true;
          hallada = true;
          break;
        }
      }
      if (!hallada) return false;
    }
    return true;
  }
}

class _Entrada {
  const _Entrada(this.lugar, this.palabras);

  final Lugar lugar;
  final List<String> palabras;
}

const _sinTilde = {
  'á': 'a',
  'à': 'a',
  'ä': 'a',
  'â': 'a',
  'ã': 'a',
  'é': 'e',
  'è': 'e',
  'ë': 'e',
  'ê': 'e',
  'í': 'i',
  'ì': 'i',
  'ï': 'i',
  'î': 'i',
  'ó': 'o',
  'ò': 'o',
  'ö': 'o',
  'ô': 'o',
  'õ': 'o',
  'ú': 'u',
  'ù': 'u',
  'ü': 'u',
  'û': 'u',
  'ñ': 'n',
  'ç': 'c',
};

final _letraODigito = RegExp(r'^[a-z0-9]$');

/// Minúsculas, sin tildes ni signos, con un solo espacio entre palabras:
/// «San Matías» y «san matias» quedan iguales.
String normalizarTexto(String texto) {
  final salida = StringBuffer();
  var espacio = true;
  for (final r in texto.toLowerCase().runes) {
    var c = String.fromCharCode(r);
    c = _sinTilde[c] ?? c;
    if (_letraODigito.hasMatch(c)) {
      salida.write(c);
      espacio = false;
    } else if (!espacio) {
      salida.write(' ');
      espacio = true;
    }
  }
  return salida.toString().trimRight();
}
