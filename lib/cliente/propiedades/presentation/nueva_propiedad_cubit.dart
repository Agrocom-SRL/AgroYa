import 'package:decimal/decimal.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:uuid/uuid.dart';

import '../../../nucleo/marketplace/dominio/dominio.dart';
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

/// Lo escrito en «Agregar propiedad» y el estado del envío.
class NuevaPropiedadEstado {
  const NuevaPropiedadEstado({
    required this.ubicacion,
    this.nombre = '',
    this.hectareas = '',
    this.cultivo,
    this.terreno = TipoTerreno.limpio,
    this.distancia = '',
    this.accesos = '',
    this.cultivos = const [],
    this.enviando = false,
    this.errores = const {},
    this.aviso,
    this.resultado,
  });

  /// El punto bajo el pin central del mapa.
  final GeoPunto ubicacion;
  final String nombre;
  final String hectareas;
  final String? cultivo;
  final TipoTerreno terreno;
  final String distancia;
  final String accesos;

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

  bool get completa =>
      nombre.trim().isNotEmpty &&
      hectareasValidas != null &&
      !faltaCultivo &&
      !distanciaInvalida;

  NuevaPropiedadEstado copiar({
    GeoPunto? ubicacion,
    String? nombre,
    String? hectareas,
    String? cultivo,
    TipoTerreno? terreno,
    String? distancia,
    String? accesos,
    List<String>? cultivos,
    bool? enviando,
    Map<CampoPropiedad, String>? errores,
    AvisoNuevaPropiedad? Function()? aviso,
    PropiedadNueva? resultado,
  }) => NuevaPropiedadEstado(
    ubicacion: ubicacion ?? this.ubicacion,
    nombre: nombre ?? this.nombre,
    hectareas: hectareas ?? this.hectareas,
    cultivo: cultivo ?? this.cultivo,
    terreno: terreno ?? this.terreno,
    distancia: distancia ?? this.distancia,
    accesos: accesos ?? this.accesos,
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
    required GeoPunto inicial,
    required this.ubicacionMarcada,
    this.guardar,
    this.editar,
    DateTime Function()? reloj,
    String? claveIdempotencia,
  }) : _cultivos = cultivos,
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
    nombre: p.nombre,
    hectareas: '${p.hectareas}',
    cultivo: p.cultivo.isEmpty ? null : p.cultivo,
    terreno: p.terreno ?? TipoTerreno.limpio,
    distancia: p.distanciaKm == null ? '' : '${p.distanciaKm}',
    accesos: p.accesos ?? '',
  );

  /// Nace al abrir el formulario y viaja en cada intento de guardar: un
  /// reintento tras perder la respuesta no crea otra propiedad.
  final String claveIdempotencia;

  final Future<List<String>> Function() _cultivos;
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

  Map<CampoPropiedad, String> _sin(CampoPropiedad campo) =>
      Map.of(state.errores)..remove(campo);

  void moverMapa(GeoPunto punto) => emit(state.copiar(ubicacion: punto));

  void cambiarNombre(String v) =>
      emit(state.copiar(nombre: v, errores: _sin(CampoPropiedad.nombre)));

  void cambiarHectareas(String v) =>
      emit(state.copiar(hectareas: v, errores: _sin(CampoPropiedad.hectareas)));

  void elegirCultivo(String v) =>
      emit(state.copiar(cultivo: v, errores: _sin(CampoPropiedad.cultivo)));

  void elegirTerreno(TipoTerreno v) => emit(state.copiar(terreno: v));

  void cambiarDistancia(String v) => emit(state.copiar(distancia: v));

  void cambiarAccesos(String v) =>
      emit(state.copiar(accesos: v, errores: _sin(CampoPropiedad.accesos)));

  PropiedadNueva? _armar() {
    final s = state;
    final ha = s.hectareasValidas;
    if (!s.completa || ha == null) return null;
    final accesos = s.accesos.trim();
    return PropiedadNueva(
      lote: Lote(
        id: editar?.id ?? 'lote-${_reloj().microsecondsSinceEpoch}',
        nombre: s.nombre.trim(),
        ubicacion: editar?.lote.ubicacion ?? ubicacionMarcada,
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
