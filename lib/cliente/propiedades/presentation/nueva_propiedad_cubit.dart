import 'dart:async';

import 'package:decimal/decimal.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:uuid/uuid.dart';

import '../../../nucleo/marketplace/dominio/dominio.dart';
import '../../../nucleo/ubicacion/domain/buscador_lugares.dart';
import '../../../nucleo/ubicacion/domain/catalogo_ubicaciones.dart';
import '../../../nucleo/ubicacion/domain/lugar.dart';
import '../../solicitar/domain/solicitud_repositorio.dart';
import '../domain/propiedad.dart';
import '../domain/reglas_propiedad.dart';
import '../domain/sugerencia_ubicacion.dart';

/// Por qué no se guardó la propiedad, para el aviso del pie.
sealed class AvisoNuevaPropiedad {
  const AvisoNuevaPropiedad();
}

final class SinRedNuevaPropiedad extends AvisoNuevaPropiedad {
  const SinRedNuevaPropiedad();
}

/// Rechazo del servidor con su mensaje, que se muestra tal cual; sin
/// mensaje, la pantalla usa uno general.
final class RechazoNuevaPropiedad extends AvisoNuevaPropiedad {
  const RechazoNuevaPropiedad([this.mensaje, this.motivo]);

  final String? motivo;

  final String? mensaje;
}

/// Cómo va la lectura del catálogo de departamentos y provincias.
enum CargaUbicaciones { cargando, lista, error }

/// Lo escrito en «Agregar propiedad» y el estado del envío.
class NuevaPropiedadEstado {
  const NuevaPropiedadEstado({
    required this.ubicacion,
    this.puntoMarcado = false,
    this.nombre = '',
    this.hectareas = '',
    this.accesos = '',
    this.departamentoCodigo,
    this.provinciaCodigo,
    this.municipio = '',
    this.catalogo = CatalogoUbicaciones.vacio,
    this.cargaUbicaciones = CargaUbicaciones.cargando,
    this.municipios = const [],
    this.ubicacionAMano = false,
    this.zonaDesconocida = false,
    this.enviando = false,
    this.errores = const {},
    this.aviso,
    this.resultado,
  });

  /// El punto que la persona marcó tocando el mapa. Mientras [puntoMarcado]
  /// sea falso, [ubicacion] es solo dónde abre el mapa, no una elección.
  final GeoPunto ubicacion;

  /// La persona ya marcó el punto (o la propiedad que se corrige ya lo tiene).
  final bool puntoMarcado;
  final String nombre;
  final String hectareas;
  final String accesos;

  /// Departamento y provincia elegidos del catálogo (códigos del INE).
  final String? departamentoCodigo;
  final String? provinciaCodigo;

  /// Municipio, opcional: viaja como texto (el servidor no tiene catálogo de
  /// municipios).
  final String municipio;

  /// Departamentos y provincias para elegir, y cómo va su lectura.
  final CatalogoUbicaciones catalogo;
  final CargaUbicaciones cargaUbicaciones;

  /// Todos los municipios del índice empaquetado, por orden alfabético.
  final List<Lugar> municipios;

  /// La persona eligió el departamento, la provincia o el municipio (o la
  /// propiedad que se corrige ya los traía). Vale para el punto en que lo
  /// eligió: al cambiar de punto manda otra vez la zona del mapa.
  final bool ubicacionAMano;

  /// El punto no cae en ninguna zona conocida (o no se pudo leer el índice):
  /// los tres campos quedan vacíos y la persona los elige.
  final bool zonaDesconocida;

  /// Los municipios que se ofrecen: los de la provincia elegida (o, sin ella,
  /// los del departamento). Los que el índice trae sin provincia se ofrecen
  /// en todo su departamento.
  List<Lugar> get municipiosParaElegir {
    final departamento = departamentoCodigo;
    if (departamento == null) return const [];
    return [
      for (final m in municipios)
        if (catalogo.codigoDepartamento(m.departamento) == departamento)
          if (provinciaCodigo == null ||
              m.provincia == null ||
              catalogo.codigoProvincia(departamento, m.provincia) ==
                  provinciaCodigo)
            m,
    ];
  }

  final bool enviando;

  /// Errores por campo que devolvió el servidor.
  final Map<CampoPropiedad, String> errores;
  final AvisoNuevaPropiedad? aviso;

  /// La propiedad lista para devolver a quien abrió la página.
  final PropiedadNueva? resultado;

  Decimal? get hectareasValidas => ReglasPropiedad.hectareas(hectareas);

  /// Hay algo escrito en hectáreas que no es un número mayor que cero.
  bool get hectareasInvalidas =>
      hectareas.trim().isNotEmpty && hectareasValidas == null;

  /// La ubicación se pide completa para guardar: departamento y provincia.
  bool get faltaDepartamento => departamentoCodigo == null;
  bool get faltaProvincia => provinciaCodigo == null;

  bool get completa =>
      nombre.trim().isNotEmpty &&
      !faltaDepartamento &&
      !faltaProvincia &&
      hectareasValidas != null;

  NuevaPropiedadEstado copiar({
    GeoPunto? ubicacion,
    bool? puntoMarcado,
    String? nombre,
    String? hectareas,
    String? accesos,
    String? Function()? departamentoCodigo,
    String? Function()? provinciaCodigo,
    String? municipio,
    CatalogoUbicaciones? catalogo,
    CargaUbicaciones? cargaUbicaciones,
    List<Lugar>? municipios,
    bool? ubicacionAMano,
    bool? zonaDesconocida,
    bool? enviando,
    Map<CampoPropiedad, String>? errores,
    AvisoNuevaPropiedad? Function()? aviso,
    PropiedadNueva? resultado,
  }) => NuevaPropiedadEstado(
    ubicacion: ubicacion ?? this.ubicacion,
    puntoMarcado: puntoMarcado ?? this.puntoMarcado,
    nombre: nombre ?? this.nombre,
    hectareas: hectareas ?? this.hectareas,
    accesos: accesos ?? this.accesos,
    departamentoCodigo: departamentoCodigo == null
        ? this.departamentoCodigo
        : departamentoCodigo(),
    provinciaCodigo: provinciaCodigo == null
        ? this.provinciaCodigo
        : provinciaCodigo(),
    municipio: municipio ?? this.municipio,
    catalogo: catalogo ?? this.catalogo,
    cargaUbicaciones: cargaUbicaciones ?? this.cargaUbicaciones,
    municipios: municipios ?? this.municipios,
    ubicacionAMano: ubicacionAMano ?? this.ubicacionAMano,
    zonaDesconocida: zonaDesconocida ?? this.zonaDesconocida,
    enviando: enviando ?? this.enviando,
    errores: errores ?? this.errores,
    aviso: aviso == null ? this.aviso : aviso(),
    resultado: resultado ?? this.resultado,
  );
}

/// El formulario «Agregar propiedad». Con [guardar] la registra en el
/// servidor antes de devolverla (pestaña Propiedades); sin él solo la arma y
/// la devuelve, y la crea quien la pidió (el flujo de publicar la registra
/// al publicar). La validación que manda es la del servidor: aquí solo se
/// lee el número y se pide lo mínimo para enviar.
///
/// Con [editar] el formulario arranca con los datos de esa propiedad y lo
/// que se guarda la corrige (`PUT`) en vez de crear otra: el lote devuelto
/// conserva su id.
class NuevaPropiedadCubit extends Cubit<NuevaPropiedadEstado> {
  NuevaPropiedadCubit({
    Future<CatalogoUbicaciones> Function()? ubicaciones,
    Future<IndiceLugares> Function()? lugares,
    required GeoPunto inicial,
    required this.ubicacionMarcada,
    this.guardar,
    this.editar,
    DateTime Function()? reloj,
    String? claveIdempotencia,
  }) : _lugares = lugares ?? (() async => IndiceLugares(const [])),
       _ubicaciones = ubicaciones ?? (() async => CatalogoUbicaciones.vacio),
       _reloj = reloj ?? DateTime.now,
       claveIdempotencia = claveIdempotencia ?? const Uuid().v4(),
       super(
         editar == null
             ? NuevaPropiedadEstado(ubicacion: inicial)
             : estadoDe(editar),
       ) {
    _puntoDeZona = state.ubicacion;
  }

  /// La propiedad que se corrige; `null` al agregar una nueva.
  final Propiedad? editar;

  /// El formulario con los datos de [p], tal como se escriben.
  static NuevaPropiedadEstado estadoDe(Propiedad p) => NuevaPropiedadEstado(
    ubicacion: p.ubicacion,
    puntoMarcado: true,
    nombre: p.nombre,
    hectareas: '${p.hectareas}',
    accesos: p.accesos ?? '',
    departamentoCodigo: p.lote.lugar.departamentoCodigo,
    provinciaCodigo: p.lote.lugar.provinciaCodigo,
    municipio: p.lote.lugar.municipio ?? '',
    ubicacionAMano: p.lote.lugar.tieneCodigos,
  );

  /// Nace al abrir el formulario y viaja en cada intento de guardar: un
  /// reintento tras perder la respuesta no crea otra propiedad.
  final String claveIdempotencia;

  /// Mover el punto menos que esto (reabrir el mapa, un roce) no es elegir
  /// otro lugar.
  static const double _toleranciaKm = 0.05;

  /// El punto al que corresponden el departamento, la provincia y el
  /// municipio del formulario. Se compara contra él, y no contra el último
  /// punto, para que varios movimientos chicos seguidos también cuenten.
  late GeoPunto _puntoDeZona;

  /// El índice de lugares que viaja con la app: de él sale la zona.
  final Future<IndiceLugares> Function() _lugares;
  IndiceLugares? _indice;

  /// Se terminó de leer el índice, haya salido bien o no.
  bool _indiceLeido = false;
  final Future<CatalogoUbicaciones> Function() _ubicaciones;
  final Future<Propiedad> Function(PropiedadNueva nueva)? guardar;
  final DateTime Function() _reloj;

  /// Texto de la ubicación de una propiedad marcada a mano («Ubicación
  /// marcada»), hasta que el servidor devuelva su departamento y provincia.
  final String ubicacionMarcada;

  /// Lee el índice de municipios (sin red). Si fallara, la ubicación se elige
  /// a mano y se vuelve a leer al marcar otro punto.
  Future<void> cargarLugares() async {
    _indiceLeido = false;
    try {
      _indice = await _lugares();
    } on Object {
      _indice = null;
    }
    if (isClosed) return;
    _indiceLeido = true;
    if (_indice case final indice?) {
      emit(state.copiar(municipios: indice.municipios));
    }
    _resolverZona();
  }

  /// Lee el catálogo de departamentos y provincias. Sin él (sin red o sin
  /// respuesta) el formulario lo avisa y [cargarUbicaciones] se puede
  /// repetir con «Reintentar»; sin ubicación no se puede guardar.
  Future<void> cargarUbicaciones() async {
    emit(state.copiar(cargaUbicaciones: CargaUbicaciones.cargando));
    CatalogoUbicaciones catalogo;
    try {
      catalogo = await _ubicaciones();
    } on Object {
      catalogo = CatalogoUbicaciones.vacio;
    }
    if (isClosed) return;
    const porDefecto = CatalogoUbicaciones.departamentoPorDefecto;
    emit(
      state.copiar(
        catalogo: catalogo,
        departamentoCodigo: () =>
            state.departamentoCodigo ??
            // Con un punto marcado manda su zona, no el valor por defecto.
            (!state.puntoMarcado &&
                    catalogo.departamentos.containsKey(porDefecto)
                ? porDefecto
                : null),
        cargaUbicaciones: catalogo.sinDatos
            ? CargaUbicaciones.error
            : CargaUbicaciones.lista,
      ),
    );
    _resolverZona();
  }

  Map<CampoPropiedad, String> _sin(CampoPropiedad campo) =>
      Map.of(state.errores)..remove(campo);

  /// La persona tocó el mapa (o marcó su centro con el lector de pantalla):
  /// ese punto es la ubicación de la propiedad. La ubicación del dispositivo
  /// nunca llega por aquí: solo centra el mapa.
  ///
  /// Si el punto cambió, su zona reemplaza a la anterior aunque se hubiera
  /// elegido a mano; si es el mismo, lo elegido se respeta.
  void marcarPunto(GeoPunto punto) {
    final mismo =
        state.puntoMarcado && distanciaKm(punto, _puntoDeZona) < _toleranciaKm;
    if (mismo) {
      emit(state.copiar(ubicacion: punto));
    } else {
      _puntoDeZona = punto;
      // La zona del punto anterior se va ya: si la nueva tarda o no se
      // conoce, no queda la vieja como si fuera la de este punto.
      emit(
        state.copiar(
          ubicacion: punto,
          puntoMarcado: true,
          departamentoCodigo: () => null,
          provinciaCodigo: () => null,
          municipio: '',
          ubicacionAMano: false,
          zonaDesconocida: false,
          errores: _sinUbicacion(),
        ),
      );
    }
    // Lo que no se pudo leer antes se vuelve a pedir; al llegar resuelve la
    // zona del punto que esté marcado en ese momento.
    if (_indiceLeido && _indice == null) unawaited(cargarLugares());
    if (state.cargaUbicaciones == CargaUbicaciones.error) {
      unawaited(cargarUbicaciones());
    }
    _resolverZona();
  }

  /// Rellena departamento, provincia y municipio con el municipio más cercano
  /// al punto marcado. Lee siempre el punto vigente, así que no importa en qué
  /// orden lleguen el índice y el catálogo. No toca lo elegido a mano para
  /// este punto ni lo que ya traía la propiedad que se corrige.
  void _resolverZona() {
    if (!state.puntoMarcado ||
        state.ubicacionAMano ||
        !_indiceLeido ||
        state.catalogo.sinDatos) {
      return;
    }
    final indice = _indice;
    final s = indice == null
        ? null
        : SugerenciaUbicacion.para(
            state.ubicacion,
            lugares: indice,
            catalogo: state.catalogo,
          );
    // Una propiedad antigua con municipio pero sin códigos: abrirla no
    // cambia el municipio que ya tenía.
    if (editar != null &&
        _puntoDeZona == editar?.ubicacion &&
        state.municipio.isNotEmpty &&
        (s == null ||
            normalizarTexto(s.municipio) != normalizarTexto(state.municipio))) {
      return;
    }
    if (s != null) {
      _aplicar(s);
      return;
    }
    emit(
      state.copiar(
        departamentoCodigo: () => null,
        provinciaCodigo: () => null,
        municipio: '',
        zonaDesconocida: true,
      ),
    );
  }

  void _aplicar(SugerenciaUbicacion s) => emit(
    state.copiar(
      departamentoCodigo: () => s.departamentoCodigo,
      provinciaCodigo: () => s.provinciaCodigo,
      municipio: s.municipio,
      zonaDesconocida: false,
      errores: _sinUbicacion(),
    ),
  );

  Map<CampoPropiedad, String> _sinUbicacion() => Map.of(state.errores)
    ..remove(CampoPropiedad.departamento)
    ..remove(CampoPropiedad.provincia)
    ..remove(CampoPropiedad.municipio);

  void cambiarNombre(String v) =>
      emit(state.copiar(nombre: v, errores: _sin(CampoPropiedad.nombre)));

  void cambiarHectareas(String v) =>
      emit(state.copiar(hectareas: v, errores: _sin(CampoPropiedad.hectareas)));

  /// Elegir otro departamento limpia la provincia y el municipio: son de
  /// otro departamento.
  void elegirDepartamento(String codigo) {
    if (codigo == state.departamentoCodigo) return;
    emit(
      state.copiar(
        departamentoCodigo: () => codigo,
        provinciaCodigo: () => null,
        municipio: '',
        ubicacionAMano: true,
        zonaDesconocida: false,
        errores: _sinUbicacion(),
      ),
    );
  }

  /// Elegir otra provincia limpia el municipio, que es de la anterior.
  void elegirProvincia(String codigo) {
    if (codigo == state.provinciaCodigo) return;
    emit(
      state.copiar(
        provinciaCodigo: () => codigo,
        municipio: '',
        ubicacionAMano: true,
        zonaDesconocida: false,
        errores: _sin(CampoPropiedad.provincia),
      ),
    );
  }

  /// Elige un municipio de la lista. Si todavía no hay provincia, toma la
  /// suya.
  void elegirMunicipio(Lugar municipio) {
    final departamento = state.departamentoCodigo;
    final provincia =
        state.provinciaCodigo ??
        (departamento == null
            ? null
            : state.catalogo.codigoProvincia(
                departamento,
                municipio.provincia,
              ));
    emit(
      state.copiar(
        provinciaCodigo: () => provincia,
        municipio: municipio.nombre,
        ubicacionAMano: true,
        zonaDesconocida: false,
        errores: _sin(CampoPropiedad.municipio),
      ),
    );
  }

  void cambiarAccesos(String v) =>
      emit(state.copiar(accesos: v, errores: _sin(CampoPropiedad.accesos)));

  PropiedadNueva? _armar() {
    final s = state;
    final ha = s.hectareasValidas;
    if (!s.completa || ha == null) return null;
    final accesos = s.accesos.trim();
    final lugar = UbicacionTerreno(
      departamentoCodigo: s.departamentoCodigo,
      provinciaCodigo: s.provinciaCodigo,
      municipio: s.municipio.trim().isEmpty ? null : s.municipio.trim(),
    );
    return PropiedadNueva(
      lote: Lote(
        id: editar?.id ?? 'lote-${_reloj().microsecondsSinceEpoch}',
        nombre: s.nombre.trim(),
        ubicacion:
            s.catalogo.etiqueta(
              departamentoCodigo: lugar.departamentoCodigo,
              provinciaCodigo: lugar.provinciaCodigo,
              municipio: lugar.municipio,
            ) ??
            editar?.lote.ubicacion ??
            ubicacionMarcada,
        lugar: lugar,
        // La propiedad ya no los pide; los que declaró una antigua siguen
        // como sugerencia para sus solicitudes.
        cultivo: editar?.lote.cultivo ?? '',
        limpieza: editar?.lote.limpieza,
        hectareas: ha,
        poligono: [s.ubicacion],
      ),
      accesos: accesos.isEmpty ? null : accesos,
      claveIdempotencia: claveIdempotencia,
    );
  }

  Future<void> enviar() async {
    if (state.enviando) return;
    final nueva = _armar();
    if (nueva == null) return;
    final guardar = this.guardar;
    if (guardar == null) {
      emit(state.copiar(resultado: nueva));
      return;
    }
    emit(state.copiar(enviando: true, errores: const {}, aviso: () => null));
    try {
      final guardada = await guardar(nueva);
      if (isClosed) return;
      emit(
        state.copiar(
          enviando: false,
          resultado: PropiedadNueva(
            lote: guardada.lote,
            accesos: nueva.accesos,
          ),
        ),
      );
    } on SinConexion {
      if (!isClosed) {
        emit(
          state.copiar(
            enviando: false,
            aviso: () => const SinRedNuevaPropiedad(),
          ),
        );
      }
    } on PropiedadRechazada catch (e) {
      if (isClosed) return;
      emit(
        state.copiar(
          enviando: false,
          errores: e.porCampo,
          aviso: () =>
              e.porCampo.isEmpty ? RechazoNuevaPropiedad(e.mensaje) : null,
        ),
      );
    } on OperacionRechazada catch (e) {
      if (!isClosed) {
        emit(
          state.copiar(
            enviando: false,
            aviso: () => RechazoNuevaPropiedad(e.mensaje, e.motivo),
          ),
        );
      }
    } on Object {
      if (!isClosed) {
        emit(
          state.copiar(
            enviando: false,
            aviso: () => const RechazoNuevaPropiedad(),
          ),
        );
      }
    }
  }
}
