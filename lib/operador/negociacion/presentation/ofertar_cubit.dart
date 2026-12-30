import 'package:decimal/decimal.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:uuid/uuid.dart';

import 'package:agroya/l10n/app_localizations.dart';
import 'package:agroya/nucleo/marketplace/dominio/dominio.dart';
import 'package:agroya/operador/negociacion/domain/negociacion.dart';
import 'package:agroya/operador/negociacion/domain/negociacion_repositorios.dart';

enum FaseOferta { libre, enviando, enviada, fallo }

class OfertarEstado {
  const OfertarEstado({
    this.estado = FaseOferta.libre,
    this.oferta,
    this.mensaje,
    this.sinRed = false,
    this.motivo,
  });

  final FaseOferta estado;
  final OfertaNegociada? oferta;
  final String? mensaje;
  final bool sinRed;

  /// El `codigo` del rechazo, si vino.
  final String? motivo;

  bool get enviando => estado == FaseOferta.enviando;
}

/// Envía la primera oferta del operador sobre una solicitud. La clave de
/// idempotencia (`uuid_cliente`) nace aquí y se conserva entre reintentos
/// hasta que el servidor responde: si la respuesta se pierde, reenviar no
/// crea una segunda oferta (ADR 0016).
class OfertarCubit extends Cubit<OfertarEstado> {
  OfertarCubit(this._mercado, this._l10n, {Uuid? uuid})
    : _uuid = uuid ?? const Uuid(),
      super(const OfertarEstado());

  final AppLocalizations _l10n;
  final MercadoRepositorio _mercado;
  final Uuid _uuid;
  String? _clave;

  Future<void> ofertar({
    required int solicitudId,
    required TipoOferta tipo,
    Decimal? precioHa,
    String? nota,
    String? justificacionPrecio,
    String? dronId,
  }) async {
    if (state.enviando) return;
    final clave = _clave ??= _uuid.v4();
    emit(const OfertarEstado(estado: FaseOferta.enviando));
    try {
      final oferta = await _mercado.ofertar(
        solicitudId: solicitudId,
        uuidCliente: clave,
        tipo: tipo,
        precioHa: precioHa,
        nota: nota,
        justificacionPrecio: justificacionPrecio,
        dronId: dronId,
      );
      _clave = null;
      emit(OfertarEstado(estado: FaseOferta.enviada, oferta: oferta));
    } on SinConexion {
      // La clave se conserva: el reintento devuelve la misma oferta.
      emit(
        OfertarEstado(
          estado: FaseOferta.fallo,
          sinRed: true,
          mensaje: _l10n.proveedorNegociacionHayConexionQueEscribiste,
        ),
      );
    } on OperacionRechazada catch (e) {
      // Una respuesta del servidor cierra el intento: el próximo es nuevo.
      _clave = null;
      emit(
        OfertarEstado(
          estado: FaseOferta.fallo,
          mensaje: _mensajeDe(e),
          motivo: e.motivo,
        ),
      );
    }
  }

  /// `403 cuenta_en_espera`: el motivo del administrador con el texto de la
  /// app, no un error genérico.
  String _mensajeDe(OperacionRechazada e) {
    // La cuenta en revisión ve las solicitudes pero no oferta (ADR 0058).
    if (e.motivo == 'cuenta_no_aprobada') {
      return '${_l10n.cuentaEnRevisionTitulo}. ${_l10n.cuentaEnRevisionOfertar}';
    }
    if (e.motivo == 'otra_parte_no_disponible') return _l10n.tratoNoDisponible;
    if (e.motivo == 'operador_con_trabajo') {
      return _l10n.operadorTrabajoEnMarchaAviso;
    }
    if (e.motivo != 'cuenta_en_espera') return e.mensaje;
    final motivo = e.detalle?['motivo'];
    final texto = motivo is String ? motivo.trim() : '';
    return [
      '${_l10n.cuentaEsperaTitulo}.',
      if (texto.isNotEmpty) _l10n.cuentaEsperaMotivo(texto),
    ].join(' ');
  }
}
