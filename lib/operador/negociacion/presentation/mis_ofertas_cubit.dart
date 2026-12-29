import 'package:agroya/nucleo/cuenta/presentation/salida_cuenta_bloqueada.dart';
import 'package:decimal/decimal.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:uuid/uuid.dart';

import 'package:agroya/l10n/app_localizations.dart';
import 'package:agroya/nucleo/paginacion/fallo_pagina.dart';
import 'package:agroya/nucleo/marketplace/dominio/dominio.dart';
import 'package:agroya/operador/negociacion/domain/negociacion.dart';
import 'package:agroya/operador/negociacion/domain/negociacion_repositorios.dart';

enum EstadoMisOfertas { cargando, listo, sinRed, error }

/// Todas las rondas de una solicitud, de la más vieja a la más nueva. La
/// pantalla muestra una tarjeta por negociación, no una por oferta.
class ResumenNegociacion {
  const ResumenNegociacion(this.filas);

  final List<OfertaNegociada> filas;

  int get solicitudId => filas.last.solicitudId;
  OfertaNegociada get ultima => filas.last;
  String? get lugar => filas.map((o) => o.lugar).whereType<String>().lastOrNull;

  /// Lo último que pidió el cliente y lo último que ofreció el operador.
  OfertaNegociada? get ultimaDelCliente =>
      filas.where((o) => o.autor == AutorOferta.cliente).lastOrNull;
  OfertaNegociada? get ultimaMia =>
      filas.where((o) => o.autor == AutorOferta.proveedor).lastOrNull;

  bool get esMiTurno => ultima.esperaMiRespuesta;
  bool get esperaAlCliente => ultima.esperaAlCliente;
  bool get activa => ultima.estado == EstadoOferta.vigente;
  bool get ganada => ultima.estado == EstadoOferta.aceptada;

  /// La ronda que sigue, como la ve la persona: la R1 es la solicitud
  /// publicada, así que la ronda del servidor `n` es la `n + 1` y sigue la
  /// `n + 2` (máximo 5).
  int get rondaQueSigue => (ultima.numero + 2).clamp(1, 5);
}

class MisOfertasEstado {
  const MisOfertasEstado({
    this.estado = EstadoMisOfertas.cargando,
    this.ofertas = const [],
    this.enCurso,
    this.aviso,
    this.bloqueo,
    this.avisoEsError = false,
    this.hayMas = false,
    this.cargandoMas = false,
    this.errorPagina,
  });

  final EstadoMisOfertas estado;

  /// Quedan páginas por pedir.
  final bool hayMas;
  final bool cargandoMas;

  /// Mensaje si falló la página que seguía (lo cargado se conserva).
  final FalloPagina? errorPagina;
  final List<OfertaNegociada> ofertas;

  /// La oferta sobre la que hay una acción en vuelo.
  final int? enCurso;
  final String? aviso;

  /// `403` de cuenta recién recibido: la pantalla ofrece la salida.
  final String? bloqueo;
  final bool avisoEsError;

  /// Las que piden una respuesta, luego las vigentes mías, luego el resto.
  List<OfertaNegociada> get ordenadas {
    int peso(OfertaNegociada o) => o.esperaMiRespuesta
        ? 0
        : o.esperaAlCliente
        ? 1
        : o.estado == EstadoOferta.aceptada
        ? 2
        : 3;
    final indices = {for (var i = 0; i < ofertas.length; i++) ofertas[i].id: i};
    return [...ofertas]..sort((a, b) {
      final p = peso(a).compareTo(peso(b));
      return p != 0 ? p : indices[a.id]!.compareTo(indices[b.id]!);
    });
  }

  /// Una entrada por solicitud: primero las que piden tu respuesta, luego
  /// las que esperan al cliente, luego el resto, de lo nuevo a lo viejo.
  List<ResumenNegociacion> get negociaciones {
    final porSolicitud = <int, List<OfertaNegociada>>{};
    for (final o in ofertas) {
      porSolicitud.putIfAbsent(o.solicitudId, () => []).add(o);
    }
    final lista = [
      for (final filas in porSolicitud.values)
        ResumenNegociacion(
          [...filas]..sort((a, b) => a.numero.compareTo(b.numero)),
        ),
    ];
    int peso(ResumenNegociacion r) => r.esMiTurno
        ? 0
        : r.esperaAlCliente
        ? 1
        : r.ganada
        ? 2
        : 3;
    final orden = {for (var i = 0; i < lista.length; i++) lista[i]: i};
    return lista..sort((a, b) {
      final p = peso(a).compareTo(peso(b));
      return p != 0 ? p : orden[a]!.compareTo(orden[b]!);
    });
  }

  List<ResumenNegociacion> get activas => [
    for (final n in negociaciones)
      if (n.activa) n,
  ];
  List<ResumenNegociacion> get ganadas => [
    for (final n in negociaciones)
      if (n.ganada) n,
  ];
  List<ResumenNegociacion> get cerradas => [
    for (final n in negociaciones)
      if (!n.activa && !n.ganada) n,
  ];

  MisOfertasEstado copiarCon({
    EstadoMisOfertas? estado,
    List<OfertaNegociada>? ofertas,
    int? Function()? enCurso,
    String? Function()? aviso,
    String? bloqueo,
    bool? avisoEsError,
    bool? hayMas,
    bool? cargandoMas,
    FalloPagina? Function()? errorPagina,
  }) => MisOfertasEstado(
    bloqueo: bloqueo,
    estado: estado ?? this.estado,
    ofertas: ofertas ?? this.ofertas,
    enCurso: enCurso != null ? enCurso() : this.enCurso,
    aviso: aviso != null ? aviso() : this.aviso,
    avisoEsError: avisoEsError ?? this.avisoEsError,
    hayMas: hayMas ?? this.hayMas,
    cargandoMas: cargandoMas ?? this.cargandoMas,
    errorPagina: errorPagina != null ? errorPagina() : this.errorPagina,
  );
}

/// Mis ofertas y su negociación. Aceptar, contraofertar, rechazar y retirar
/// son llamadas directas, sin outbox (ADR 0016). El servidor decide quién
/// tiene el turno; la app solo habilita lo que cada oferta permite.
class MisOfertasCubit extends Cubit<MisOfertasEstado> {
  MisOfertasCubit(this._repositorio, this._l10n, {Uuid? uuid})
    : _uuid = uuid ?? const Uuid(),
      super(const MisOfertasEstado());

  final AppLocalizations _l10n;
  final NegociacionRepositorio _repositorio;
  final Uuid _uuid;

  /// Una clave por oferta respondida, conservada entre reintentos.
  final _claves = <int, String>{};

  Object? _siguiente;
  int _generacion = 0;

  /// Primera página de las ofertas. Las cifras de los filtros (Activas,
  /// Ganadas, Cerradas) se cuentan sobre lo cargado: la API aún no entrega
  /// conteos de todas las negociaciones.
  Future<void> cargar() async {
    final generacion = ++_generacion;
    try {
      final pagina = await _repositorio.misOfertasPagina();
      if (isClosed || generacion != _generacion) return;
      _siguiente = pagina.siguiente;
      emit(
        state.copiarCon(
          estado: EstadoMisOfertas.listo,
          ofertas: pagina.items,
          enCurso: () => null,
          hayMas: pagina.hayMas,
          cargandoMas: false,
          errorPagina: () => null,
        ),
      );
    } on SinConexion {
      if (isClosed) return;
      // Con ofertas ya en pantalla se conservan y solo se avisa.
      emit(
        state.ofertas.isEmpty
            ? state.copiarCon(estado: EstadoMisOfertas.sinRed)
            : state.copiarCon(
                aviso: () => _l10n.proveedorNegociacionSinConexionPuedeQue,
                avisoEsError: true,
              ),
      );
    } on OperacionRechazada catch (e) {
      if (isClosed) return;
      emit(
        state.copiarCon(
          estado: EstadoMisOfertas.error,
          aviso: () => e.mensaje,
          avisoEsError: true,
        ),
      );
    }
  }

  /// Pide la página que sigue y la suma; sirve también de «Reintentar» tras
  /// un error de página.
  Future<void> cargarMas() async {
    if (state.estado != EstadoMisOfertas.listo ||
        !state.hayMas ||
        state.cargandoMas) {
      return;
    }
    final generacion = _generacion;
    emit(state.copiarCon(cargandoMas: true, errorPagina: () => null));
    try {
      final pagina = await _repositorio.misOfertasPagina(desde: _siguiente);
      if (isClosed || generacion != _generacion) return;
      _siguiente = pagina.siguiente;
      final conocidas = {for (final o in state.ofertas) o.id};
      emit(
        state.copiarCon(
          ofertas: [
            ...state.ofertas,
            for (final o in pagina.items)
              if (!conocidas.contains(o.id)) o,
          ],
          hayMas: pagina.hayMas,
          cargandoMas: false,
        ),
      );
    } on Object catch (e) {
      if (isClosed || generacion != _generacion) return;
      emit(
        state.copiarCon(
          cargandoMas: false,
          errorPagina: () =>
              e is SinConexion ? FalloPagina.sinConexion : FalloPagina.general,
        ),
      );
    }
  }

  Future<void> aceptar(OfertaNegociada o) => _ejecutar(
    o,
    () => _repositorio.aceptar(o.id),
    exito: _l10n.proveedorNegociacionListoClienteEligioPuedes,
  );

  Future<void> rechazar(OfertaNegociada o) => _ejecutar(
    o,
    () => _repositorio.rechazar(o.id),
    exito: _l10n.proveedorNegociacionRechazasteOfertaDelCliente,
  );

  Future<void> retirar(OfertaNegociada o) => _ejecutar(
    o,
    () => _repositorio.retirar(o.id),
    exito: _l10n.proveedorNegociacionRetirasteOferta,
  );

  Future<void> contraofertar(
    OfertaNegociada o, {
    required Decimal precioHa,
    String? nota,
    String? justificacionPrecio,
  }) {
    final clave = _claves.putIfAbsent(o.id, _uuid.v4);
    return _ejecutar(
      o,
      () => _repositorio.contraofertar(
        o.id,
        precioHa: precioHa,
        uuidCliente: clave,
        nota: nota,
        justificacionPrecio: justificacionPrecio,
      ),
      exito: _l10n.proveedorNegociacionEnviasteContraoferta,
      alTerminar: () => _claves.remove(o.id),
    );
  }

  Future<void> _ejecutar(
    OfertaNegociada o,
    Future<OfertaNegociada> Function() accion, {
    required String exito,
    void Function()? alTerminar,
  }) async {
    if (state.enCurso != null) return;
    emit(state.copiarCon(enCurso: () => o.id, aviso: () => null));
    try {
      await accion();
      alTerminar?.call();
      if (isClosed) return;
      emit(
        state.copiarCon(
          aviso: () => exito,
          avisoEsError: false,
          enCurso: () => null,
        ),
      );
      await cargar();
    } on SinConexion {
      if (isClosed) return;
      // La clave de la contraoferta se conserva: reenviar es idempotente.
      emit(
        state.copiarCon(
          enCurso: () => null,
          aviso: () => _l10n.proveedorNegociacionHayConexionEnvioNada,
          avisoEsError: true,
        ),
      );
    } on OperacionRechazada catch (e) {
      alTerminar?.call();
      if (isClosed) return;
      emit(
        state.copiarCon(
          enCurso: () => null,
          aviso: () => _explicar(e),
          avisoEsError: true,
          bloqueo: esBloqueoDeCuenta(e.motivo) ? e.mensaje : null,
        ),
      );
      // Lo que falló casi siempre cambió en el servidor: se recarga.
      await cargar();
    }
  }

  String _explicar(OperacionRechazada e) => switch (e.motivo) {
    'otra_parte_no_disponible' => _l10n.tratoNoDisponible,
    'operador_con_trabajo' => _l10n.operadorTrabajoEnMarchaAviso,
    'oferta_no_vigente' => _l10n.proveedorNegociacionEsaOfertaEstaVigente,
    'solicitud_ya_adjudicada' =>
      _l10n.proveedorNegociacionClienteEligioOtroOperador,
    'equipo_no_disponible' =>
      _l10n.proveedorNegociacionEquipoEstaDisponiblePara,
    _ => e.mensaje,
  };
}
