import 'package:decimal/decimal.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:uuid/uuid.dart';

import '../../../nucleo/marketplace/dominio/dominio.dart';
import '../../../nucleo/ubicacion/domain/catalogo_ubicaciones.dart';
import '../../solicitar/domain/solicitud_repositorio.dart';
import '../domain/propiedad.dart';
import '../domain/reglas_propiedad.dart';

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
  const RechazoNuevaPropiedad([this.mensaje]);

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
    this.cultivo,
    this.terreno = TipoTerreno.limpio,
    this.distancia = '',
    this.accesos = '',
    this.departamentoCodigo,
    this.provinciaCodigo,
    this.municipio = '',
    this.comunidad = '',
    this.catalogo = CatalogoUbicaciones.vacio,
    this.cargaUbicaciones = CargaUbicaciones.cargando,
    this.cultivos = const [],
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
  final String? cultivo;
  final TipoTerreno terreno;
  final String distancia;
  final String accesos;

  /// Departamento y provincia elegidos del catálogo (códigos del INE).
  final String? departamentoCodigo;
  final String? provinciaCodigo;

  /// Municipio y comunidad, texto libre opcional.
  final String municipio;
  final String comunidad;

  /// Departamentos y provincias para elegir, y cómo va su lectura.
  final CatalogoUbicaciones catalogo;
  final CargaUbicaciones cargaUbicaciones;

  /// Cultivos para elegir sin teclear.
  final List<String> cultivos;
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

  bool get distanciaInvalida => !ReglasPropiedad.distancia(distancia).valida;

  /// El cultivo se pide cuando hay de dónde elegirlo.
  bool get faltaCultivo => cultivos.isNotEmpty && cultivo == null;

  /// La ubicación se pide completa para guardar: departamento y provincia.
  bool get faltaDepartamento => departamentoCodigo == null;
  bool get faltaProvincia => provinciaCodigo == null;

  bool get completa =>
      nombre.trim().isNotEmpty &&
      !faltaDepartamento &&
      !faltaProvincia &&
      hectareasValidas != null &&
      !faltaCultivo &&
      !distanciaInvalida;

  NuevaPropiedadEstado copiar({
    GeoPunto? ubicacion,
    bool? puntoMarcado,
    String? nombre,
    String? hectareas,
    String? cultivo,
    TipoTerreno? terreno,
    String? distancia,
    String? accesos,
    String? Function()? departamentoCodigo,
    String? Function()? provinciaCodigo,
    String? municipio,
    String? comunidad,
    CatalogoUbicaciones? catalogo,
    CargaUbicaciones? cargaUbicaciones,
    List<String>? cultivos,
    bool? enviando,
    Map<CampoPropiedad, String>? errores,
    AvisoNuevaPropiedad? Function()? aviso,
    PropiedadNueva? resultado,
  }) => NuevaPropiedadEstado(
    ubicacion: ubicacion ?? this.ubicacion,
    puntoMarcado: puntoMarcado ?? this.puntoMarcado,
    nombre: nombre ?? this.nombre,
    hectareas: hectareas ?? this.hectareas,
    cultivo: cultivo ?? this.cultivo,
    terreno: terreno ?? this.terreno,
    distancia: distancia ?? this.distancia,
    accesos: accesos ?? this.accesos,
    departamentoCodigo: departamentoCodigo == null
        ? this.departamentoCodigo
        : departamentoCodigo(),
    provinciaCodigo: provinciaCodigo == null
        ? this.provinciaCodigo
        : provinciaCodigo(),
    municipio: municipio ?? this.municipio,
    comunidad: comunidad ?? this.comunidad,
    catalogo: catalogo ?? this.catalogo,
    cargaUbicaciones: cargaUbicaciones ?? this.cargaUbicaciones,
    cultivos: cultivos ?? this.cultivos,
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
    required Future<List<String>> Function() cultivos,
    Future<CatalogoUbicaciones> Function()? ubicaciones,
    required GeoPunto inicial,
    required this.ubicacionMarcada,
    this.guardar,
    this.editar,
    DateTime Function()? reloj,
    String? claveIdempotencia,
  }) : _cultivos = cultivos,
       _ubicaciones = ubicaciones ?? (() async => CatalogoUbicaciones.vacio),
       _reloj = reloj ?? DateTime.now,
       claveIdempotencia = claveIdempotencia ?? const Uuid().v4(),
       super(
         editar == null
             ? NuevaPropiedadEstado(ubicacion: inicial)
             : estadoDe(editar),
       );

  /// La propiedad que se corrige; `null` al agregar una nueva.
  final Propiedad? editar;

  /// El formulario con los datos de [p], tal como se escriben.
  static NuevaPropiedadEstado estadoDe(Propiedad p) => NuevaPropiedadEstado(
    ubicacion: p.ubicacion,
    puntoMarcado: true,
    nombre: p.nombre,
    hectareas: '${p.hectareas}',
    cultivo: p.cultivo.isEmpty ? null : p.cultivo,
    terreno: p.terreno ?? TipoTerreno.limpio,
    distancia: p.distanciaKm == null ? '' : '${p.distanciaKm}',
    accesos: p.accesos ?? '',
    departamentoCodigo: p.lote.lugar.departamentoCodigo,
    provinciaCodigo: p.lote.lugar.provinciaCodigo,
    municipio: p.lote.lugar.municipio ?? '',
    comunidad: p.lote.lugar.comunidad ?? '',
  );

  /// Nace al abrir el formulario y viaja en cada intento de guardar: un
  /// reintento tras perder la respuesta no crea otra propiedad.
  final String claveIdempotencia;

  final Future<List<String>> Function() _cultivos;
  final Future<CatalogoUbicaciones> Function() _ubicaciones;
  final Future<Propiedad> Function(PropiedadNueva nueva)? guardar;
  final DateTime Function() _reloj;

  /// Texto de la ubicación de una propiedad marcada a mano («Ubicación
  /// marcada»), hasta que el servidor devuelva su departamento y provincia.
  final String ubicacionMarcada;

  Future<void> cargarCultivos() async {
    try {
      final lista = await _cultivos();
      if (!isClosed) emit(state.copiar(cultivos: lista));
    } on Object {
      // Sin la lista el cultivo deja de pedirse; el resto sigue igual.
    }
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
    emit(
      state.copiar(
        catalogo: catalogo,
        cargaUbicaciones: catalogo.sinDatos
            ? CargaUbicaciones.error
            : CargaUbicaciones.lista,
      ),
    );
  }

  Map<CampoPropiedad, String> _sin(CampoPropiedad campo) =>
      Map.of(state.errores)..remove(campo);

  /// La persona tocó el mapa (o marcó su centro con el lector de pantalla):
  /// ese punto es la ubicación de la propiedad. La ubicación del dispositivo
  /// nunca llega por aquí: solo centra el mapa.
  void marcarPunto(GeoPunto punto) =>
      emit(state.copiar(ubicacion: punto, puntoMarcado: true));

  void cambiarNombre(String v) =>
      emit(state.copiar(nombre: v, errores: _sin(CampoPropiedad.nombre)));

  void cambiarHectareas(String v) =>
      emit(state.copiar(hectareas: v, errores: _sin(CampoPropiedad.hectareas)));

  void elegirCultivo(String v) =>
      emit(state.copiar(cultivo: v, errores: _sin(CampoPropiedad.cultivo)));

  /// Elegir otro departamento limpia la provincia: es de otro departamento.
  void elegirDepartamento(String codigo) {
    if (codigo == state.departamentoCodigo) return;
    emit(
      state.copiar(
        departamentoCodigo: () => codigo,
        provinciaCodigo: () => null,
        errores: Map.of(state.errores)
          ..remove(CampoPropiedad.departamento)
          ..remove(CampoPropiedad.provincia),
      ),
    );
  }

  void elegirProvincia(String codigo) => emit(
    state.copiar(
      provinciaCodigo: () => codigo,
      errores: _sin(CampoPropiedad.provincia),
    ),
  );

  void cambiarMunicipio(String v) =>
      emit(state.copiar(municipio: v, errores: _sin(CampoPropiedad.municipio)));

  void cambiarComunidad(String v) =>
      emit(state.copiar(comunidad: v, errores: _sin(CampoPropiedad.comunidad)));

  void elegirTerreno(TipoTerreno v) => emit(state.copiar(terreno: v));

  void cambiarDistancia(String v) => emit(state.copiar(distancia: v));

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
      comunidad: s.comunidad.trim().isEmpty ? null : s.comunidad.trim(),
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
        cultivo: s.cultivo ?? '',
        hectareas: ha,
        poligono: [s.ubicacion],
      ),
      tipoTerreno: s.terreno,
      distanciaKm: ReglasPropiedad.distancia(s.distancia).km,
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
            tipoTerreno: nueva.tipoTerreno,
            distanciaKm: nueva.distanciaKm,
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
            aviso: () => RechazoNuevaPropiedad(e.mensaje),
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
