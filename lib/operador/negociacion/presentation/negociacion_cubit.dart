import 'package:agroya/nucleo/cuenta/presentation/salida_cuenta_bloqueada.dart';
import 'package:decimal/decimal.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:uuid/uuid.dart';

import 'package:agroya/l10n/app_localizations.dart';
import 'package:agroya/nucleo/marketplace/dominio/dominio.dart';
import 'package:agroya/nucleo/marketplace/precio/justificacion_precio.dart';
import 'package:agroya/operador/contratos/domain/contrato.dart';
import 'package:agroya/operador/negociacion/domain/negociacion.dart';
import 'package:agroya/operador/negociacion/domain/negociacion_repositorios.dart';

/// Quién dijo qué en una ronda, ya con el número que ve la persona.
class RondaVista {
  const RondaVista({
    required this.numero,
    required this.delOperador,
    required this.precioHa,
    required this.total,
    this.nota,
    this.justificacion,
    this.publicado = false,
  });

  /// Número de ronda visible: la solicitud publicada es la R1 y la primera
  /// oferta del operador es la R2 (el servidor numera desde la oferta).
  final int numero;
  final bool delOperador;
  final Decimal precioHa;
  final Decimal total;
  final String? nota;

  /// Por qué su autor propone ese precio; la contraparte lo lee.
  final String? justificacion;

  /// La R1: el precio con el que el cliente publicó el lote.
  final bool publicado;
}

/// `trabajo`: la solicitud ya se adjudicó y es un trabajo del proveedor (la
/// pantalla navega a él). `yaNoDisponible`: ya no está en el mercado ni entre
/// sus trabajos.
enum FaseNegociacion { cargando, lista, sinRed, error, trabajo, yaNoDisponible }

class NegociacionEstado {
  const NegociacionEstado({
    this.fase = FaseNegociacion.cargando,
    this.solicitud,
    this.rondas = const [],
    this.pendiente,
    this.ofertaMia,
    this.precio = 0,
    this.justificacion = '',
    this.enviando = false,
    this.enviado,
    this.mensaje,
    this.bloqueo,
    this.sinRed = false,
    this.trabajo,
    this.retiradaPorOtroTrato = false,
  });

  /// La última oferta mía se retiró sola al cerrar otro trato.
  final bool retiradaPorOtroTrato;

  /// Toca ofertar, pero el trabajo en marcha no deja tomar esta solicitud.
  bool get bloqueadaPorTrabajo =>
      esMiTurno &&
      pendiente == null &&
      !(solicitud?.permitidaPorTrabajo ?? true);

  final FaseNegociacion fase;
  final SolicitudAbierta? solicitud;
  final List<RondaVista> rondas;

  /// La oferta vigente del cliente a la que le toca responder al operador.
  final OfertaNegociada? pendiente;

  /// Mi oferta vigente, que espera al cliente.
  final OfertaNegociada? ofertaMia;

  /// El precio por hectárea del stepper, en bolivianos enteros.
  final int precio;

  /// La justificación opcional que el operador escribe para su oferta.
  final String justificacion;
  final bool enviando;

  /// Lo que acaba de pasar con éxito: `contraoferta`, `oferta` (aceptó el
  /// precio del cliente como primera oferta), `adjudicada`, `rechazada` o `retirada`.
  final String? enviado;
  final String? mensaje;

  /// `403` de cuenta recién recibido: la pantalla ofrece la salida.
  final String? bloqueo;

  /// El último intento falló por falta de red: el precio se conserva.
  final bool sinRed;

  /// El trabajo al que pasó la solicitud, cuando [fase] es `trabajo`.
  final Contrato? trabajo;

  /// Lo último que dijo el cliente: el precio que se acepta.
  Decimal? get precioDelCliente {
    for (final r in rondas.reversed) {
      if (!r.delOperador) return r.precioHa;
    }
    return null;
  }

  Decimal? get hectareas => solicitud?.hectareas;

  /// Total del stepper: hectáreas por precio, recalculado en vivo.
  Decimal? get total =>
      hectareas == null ? null : hectareas! * Decimal.fromInt(precio);

  /// El servidor marcó la oferta del cliente como la última.
  bool get esDefinitiva => pendiente?.esDefinitiva ?? false;

  /// Le toca al operador: no hay oferta suya vigente ni la negociación cerró.
  bool get esMiTurno {
    if (solicitud == null || enviado != null) return false;
    if (pendiente != null) return true;
    return solicitud!.puedeOfertar &&
        !rondas.any((r) => r.delOperador) &&
        solicitud!.miNegociacion != MiNegociacion.vigente;
  }

  /// La oferta del operador está en manos del cliente.
  bool get esperaAlCliente =>
      enviado == 'contraoferta' ||
      enviado == 'oferta' ||
      (enviado == null &&
          solicitud?.miNegociacion == MiNegociacion.vigente &&
          pendiente == null);

  bool get cerrada =>
      solicitud != null && solicitud!.miNegociacion == MiNegociacion.cerrada;

  /// La ronda que sigue, tal como la ve la persona: la del turno de quien
  /// debe responder (máximo 5; la quinta es definitiva).
  int get rondaActual =>
      ((rondas.isEmpty ? 0 : rondas.last.numero) + 1).clamp(1, rondasMaximas);

  static const rondasMaximas = 5;

  NegociacionEstado copiarCon({
    FaseNegociacion? fase,
    SolicitudAbierta? solicitud,
    List<RondaVista>? rondas,
    OfertaNegociada? Function()? pendiente,
    OfertaNegociada? Function()? ofertaMia,
    int? precio,
    String? justificacion,
    bool? enviando,
    String? Function()? enviado,
    String? Function()? mensaje,
    bool? sinRed,
    Contrato? trabajo,
    String? bloqueo,
    bool? retiradaPorOtroTrato,
  }) => NegociacionEstado(
    bloqueo: bloqueo,
    fase: fase ?? this.fase,
    solicitud: solicitud ?? this.solicitud,
    rondas: rondas ?? this.rondas,
    pendiente: pendiente != null ? pendiente() : this.pendiente,
    ofertaMia: ofertaMia != null ? ofertaMia() : this.ofertaMia,
    precio: precio ?? this.precio,
    justificacion: justificacion ?? this.justificacion,
    enviando: enviando ?? this.enviando,
    enviado: enviado != null ? enviado() : this.enviado,
    mensaje: mensaje != null ? mensaje() : this.mensaje,
    sinRed: sinRed ?? this.sinRed,
    trabajo: trabajo ?? this.trabajo,
    retiradaPorOtroTrato: retiradaPorOtroTrato ?? this.retiradaPorOtroTrato,
  );
}

/// La negociación de una solicitud vista como conversación. Aceptar y
/// contraofertar son llamadas directas, sin outbox (ADR 0016): la clave de
/// idempotencia nace al primer intento y se conserva si no hay red, así
/// reenviar devuelve la misma oferta. El servidor decide el turno y si la
/// oferta del cliente es la última; aquí solo se lee.
class NegociacionCubit extends Cubit<NegociacionEstado> {
  NegociacionCubit(
    this._mercado,
    this._negociacion,
    this._l10n, {
    required this.solicitudId,
    ContratosRepositorio? contratos,
    SolicitudAbierta? solicitud,
    Uuid? uuid,
  }) : _contratos = contratos,
       _uuid = uuid ?? const Uuid(),
       super(NegociacionEstado(solicitud: solicitud));

  final AppLocalizations _l10n;
  final MercadoRepositorio _mercado;
  final NegociacionRepositorio _negociacion;
  final int solicitudId;
  final ContratosRepositorio? _contratos;
  final Uuid _uuid;
  String? _clave;

  /// El operador movió el selector: ya no se sigue el precio del cliente.
  bool _editado = false;

  /// Vuelve a leer la negociación sin parpadeo cuando llega un aviso de esta
  /// solicitud (el cliente cambió el precio, contraofertó o abrió la
  /// conversación): relee la solicitud y las ofertas, conserva el precio que
  /// el operador está escribiendo y, si falla, deja la pantalla como estaba.
  Future<void> refrescar() async {
    if (isClosed || state.enviando || state.fase != FaseNegociacion.lista) {
      return;
    }
    await cargar(enSilencio: true);
  }

  Future<void> cargar({bool enSilencio = false}) async {
    if (!enSilencio) {
      emit(
        state.copiarCon(fase: FaseNegociacion.cargando, mensaje: () => null),
      );
    }
    try {
      final resultados = await Future.wait([
        state.solicitud != null && !enSilencio
            ? Future.value(state.solicitud!)
            : _mercado.detalle(solicitudId),
        _negociacion.misOfertas(),
      ]);
      if (isClosed) return;
      final solicitud = await _conTerreno(resultados[0] as SolicitudAbierta);
      if (isClosed) return;
      final mias = [
        for (final o in resultados[1] as List<OfertaNegociada>)
          if (o.solicitudId == solicitudId) o,
      ]..sort((a, b) => a.numero.compareTo(b.numero));
      final pendiente = mias.where((o) => o.esperaMiRespuesta).lastOrNull;
      final rondas = [
        RondaVista(
          numero: 1,
          delOperador: false,
          precioHa: solicitud.precioHaPropuesto,
          total: solicitud.montoPropuesto,
          justificacion: solicitud.justificacionPrecio,
          publicado: true,
        ),
        for (final o in mias)
          RondaVista(
            numero: o.numero + 1,
            delOperador: o.autor == AutorOferta.proveedor,
            precioHa: o.precioHa,
            total: o.monto,
            nota: o.nota,
            justificacion: o.justificacionPrecio,
          ),
      ];
      final referencia = pendiente?.precioHa ?? solicitud.precioHaPropuesto;
      emit(
        state.copiarCon(
          fase: FaseNegociacion.lista,
          solicitud: solicitud,
          rondas: rondas,
          pendiente: () => pendiente,
          ofertaMia: () => mias.where((o) => o.esperaAlCliente).lastOrNull,
          retiradaPorOtroTrato: mias.lastOrNull?.noDisponible ?? false,
          // El stepper arranca en el precio del cliente, redondeado al
          // boliviano: de ahí se sube o se baja de a uno.
          // Si el operador ya lo movió se respeta; si no, sigue el precio
          // vigente del cliente, que puede haber cambiado mientras tanto.
          precio: state.precio > 0 && _editado
              ? state.precio
              : referencia.round().toBigInt().toInt(),
        ),
      );
    } on SinConexion {
      if (!isClosed && !enSilencio) {
        emit(state.copiarCon(fase: FaseNegociacion.sinRed));
      }
    } on OperacionRechazada catch (e) {
      if (isClosed) return;
      if (e.codigo == 404) {
        await _resolverAusente();
        return;
      }
      if (!enSilencio) {
        emit(
          state.copiarCon(
            fase: FaseNegociacion.error,
            mensaje: () => e.mensaje,
          ),
        );
      }
    }
  }

  /// El mercado ya no tiene la solicitud (404): si se adjudicó, es un trabajo
  /// del proveedor y la pantalla navega a él; si no, ya no está disponible.
  /// Nunca se traga: siempre termina en uno de los dos estados.
  Future<void> _resolverAusente() async {
    Contrato? trabajo;
    try {
      trabajo = await _contratos?.trabajoPorSolicitud(solicitudId);
    } on FallaMarketplace {
      trabajo = null;
    }
    if (isClosed) return;
    emit(
      trabajo != null
          ? state.copiarCon(fase: FaseNegociacion.trabajo, trabajo: trabajo)
          : state.copiarCon(fase: FaseNegociacion.yaNoDisponible),
    );
  }

  /// La fila del mapa no trae el terreno: se pide el detalle para tener las
  /// fotos del terreno, que ayudan a decidir el precio. Si no llega, se sigue
  /// sin ellas: negociar no depende de las fotos.
  Future<SolicitudAbierta> _conTerreno(SolicitudAbierta solicitud) async {
    if (solicitud.terreno != null) return solicitud;
    try {
      return await _mercado.detalle(solicitudId);
    } on Object {
      return solicitud;
    }
  }

  void cambiarPrecio(int precio) {
    if (precio < 1 || state.enviando) return;
    _editado = true;
    emit(state.copiarCon(precio: precio, mensaje: () => null, sinRed: false));
  }

  void cambiarJustificacion(String texto) {
    if (state.enviando) return;
    emit(state.copiarCon(justificacion: texto));
  }

  /// Acepta lo último que dijo el cliente.
  Future<void> aceptar({String? dronId}) => _enviar(() async {
    final pendiente = state.pendiente;
    if (pendiente != null) {
      await _negociacion.aceptar(pendiente.id);
      return 'adjudicada';
    } else {
      await _mercado.ofertar(
        solicitudId: solicitudId,
        uuidCliente: _clave ??= _uuid.v4(),
        tipo: TipoOferta.aceptaPropuesta,
        dronId: dronId,
      );
      return 'oferta';
    }
  });

  /// Retira la oferta propia mientras el cliente no responde.
  Future<void> retirar() async {
    final mia = state.ofertaMia;
    if (mia == null || state.enviando) return;
    emit(state.copiarCon(enviando: true, mensaje: () => null, sinRed: false));
    try {
      await _negociacion.retirar(mia.id);
      if (isClosed) return;
      emit(state.copiarCon(enviando: false, enviado: () => 'retirada'));
      await _recargarRondas();
    } on SinConexion {
      if (isClosed) return;
      emit(
        state.copiarCon(
          enviando: false,
          sinRed: true,
          mensaje: () => _l10n.proveedorNegociacionRetiroReintentaCuandoTengas,
        ),
      );
    } on OperacionRechazada catch (e) {
      if (isClosed) return;
      emit(
        state.copiarCon(
          enviando: false,
          mensaje: () => _explicar(e),
          bloqueo: esBloqueoDeCuenta(e.motivo) ? e.mensaje : null,
        ),
      );
      if (e.motivo == 'otra_parte_no_disponible') {
        await cargar();
        if (!isClosed) {
          emit(state.copiarCon(mensaje: () => _l10n.tratoNoDisponible));
        }
      }
    }
  }

  /// Rechaza la última oferta del cliente: cierra la negociación.
  Future<void> rechazar() => _enviar(() async {
    await _negociacion.rechazar(state.pendiente!.id);
    return 'rechazada';
  });

  /// Envía el precio del stepper como contraoferta.
  Future<void> enviar({String? nota, String? dronId}) => _enviar(() async {
    final precio = Decimal.fromInt(state.precio);
    // Solo viajan el precio por hectárea y la justificación: el total lo
    // calcula el servidor.
    final justificacion = JustificacionPrecio.normalizar(state.justificacion);
    final pendiente = state.pendiente;
    final clave = _clave ??= _uuid.v4();
    if (pendiente != null) {
      await _negociacion.contraofertar(
        pendiente.id,
        precioHa: precio,
        uuidCliente: clave,
        nota: nota,
        justificacionPrecio: justificacion,
      );
    } else {
      await _mercado.ofertar(
        solicitudId: solicitudId,
        uuidCliente: clave,
        tipo: TipoOferta.contraoferta,
        precioHa: precio,
        nota: nota,
        justificacionPrecio: justificacion,
        dronId: dronId,
      );
    }
    return 'contraoferta';
  });

  Future<void> _enviar(Future<String> Function() accion) async {
    if (state.enviando || !state.esMiTurno) return;
    emit(state.copiarCon(enviando: true, mensaje: () => null, sinRed: false));
    try {
      final resultado = await accion();
      _clave = null;
      if (isClosed) return;
      emit(state.copiarCon(enviando: false, enviado: () => resultado));
      // Aceptar la oferta del cliente adjudica: la pantalla pasa al trabajo
      // sin esperar al aviso en vivo (que llega a la otra parte).
      if (resultado == 'adjudicada' && await _irAlTrabajo()) return;
      // Con lo que respondió el servidor se redibuja la conversación.
      await _recargarRondas();
    } on SinConexion {
      if (isClosed) return;
      // La clave se conserva: reintentar no crea una segunda oferta.
      emit(
        state.copiarCon(
          enviando: false,
          sinRed: true,
          mensaje: () => _l10n.proveedorNegociacionEnvioPrecioSigueAqui,
        ),
      );
    } on OperacionRechazada catch (e) {
      // Una respuesta del servidor cierra el intento: el próximo es nuevo.
      _clave = null;
      if (isClosed) return;
      emit(
        state.copiarCon(
          enviando: false,
          mensaje: () => _explicar(e),
          bloqueo: esBloqueoDeCuenta(e.motivo) ? e.mensaje : null,
        ),
      );
      if (e.motivo == 'otra_parte_no_disponible') {
        await cargar();
        if (!isClosed) {
          emit(state.copiarCon(mensaje: () => _l10n.tratoNoDisponible));
        }
      }
      // Se relee la solicitud: el servidor ya dice que no se puede tomar.
      if (e.motivo == 'operador_con_trabajo') await cargar(enSilencio: true);
    }
  }

  /// Busca el trabajo recién adjudicado y, si ya existe, deja la fase en
  /// `trabajo` (la pantalla navega una sola vez; los avisos en vivo
  /// posteriores no recargan porque la fase ya no es `lista`). Devuelve
  /// `false` si no lo encontró: se recarga la negociación como siempre.
  Future<bool> _irAlTrabajo() async {
    Contrato? trabajo;
    try {
      trabajo = await _contratos?.trabajoPorSolicitud(solicitudId);
    } on FallaMarketplace {
      trabajo = null;
    }
    if (isClosed) return true;
    if (trabajo == null) return false;
    emit(state.copiarCon(fase: FaseNegociacion.trabajo, trabajo: trabajo));
    return true;
  }

  Future<void> _recargarRondas() async {
    final enviado = state.enviado;
    final precio = state.precio;
    await cargar();
    if (isClosed) return;
    emit(state.copiarCon(enviado: () => enviado, precio: precio));
  }

  String _explicar(OperacionRechazada e) => switch (e.motivo) {
    'otra_parte_no_disponible' => _l10n.tratoNoDisponible,
    'operador_con_trabajo' => _l10n.operadorTrabajoEnMarchaAviso,
    'oferta_no_vigente' => _l10n.proveedorNegociacionEsaOfertaEstaVigente2,
    'solicitud_ya_adjudicada' =>
      _l10n.proveedorNegociacionClienteEligioOtroOperador,
    'equipo_no_disponible' =>
      _l10n.proveedorNegociacionEquipoEstaDisponiblePara,
    _ => e.mensaje,
  };
}
