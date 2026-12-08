import 'package:flutter/material.dart';

import '../../../l10n/app_localizations.dart';
import '../../marketplace/dominio/falla.dart';
import '../../marketplace/ui/chip_estado_marketplace.dart';
import '../domain/reclamo.dart';

/// Los textos y los estilos del reclamo, en un solo lugar.
abstract final class TextosReclamo {
  static String motivo(AppLocalizations t, MotivoReclamo? motivo) =>
      switch (motivo) {
        MotivoReclamo.coberturaIncompleta => t.reclamoMotivoCoberturaIncompleta,
        MotivoReclamo.malaAplicacion => t.reclamoMotivoMalaAplicacion,
        MotivoReclamo.danoACultivosOTerceros =>
          t.reclamoMotivoDanoACultivosOTerceros,
        MotivoReclamo.productoDistinto => t.reclamoMotivoProductoDistinto,
        MotivoReclamo.equipoAusente => t.reclamoMotivoEquipoAusente,
        MotivoReclamo.evidenciaFaltante => t.reclamoMotivoEvidenciaFaltante,
        MotivoReclamo.cobroIndebido => t.reclamoMotivoCobroIndebido,
        MotivoReclamo.tratoInadecuado => t.reclamoMotivoTratoInadecuado,
        MotivoReclamo.cobroPendiente => t.reclamoMotivoCobroPendiente,
        MotivoReclamo.accesoNegado => t.reclamoMotivoAccesoNegado,
        MotivoReclamo.calificacionAbusiva => t.reclamoMotivoCalificacionAbusiva,
        null => t.reclamoMotivoDesconocido,
      };

  static String estado(AppLocalizations t, EstadoReclamo estado) =>
      switch (estado) {
        EstadoReclamo.abierta => t.reclamoEstadoAbierta,
        EstadoReclamo.enRevision => t.reclamoEstadoEnRevision,
        EstadoReclamo.resuelta => t.reclamoEstadoResuelta,
        EstadoReclamo.retirada => t.reclamoEstadoRetirada,
      };

  /// Ícono y tono del estado: el significado va en el texto y el ícono, no
  /// solo en el color.
  static (TonoEstado, IconData) estiloEstado(EstadoReclamo estado) =>
      switch (estado) {
        EstadoReclamo.abierta => (TonoEstado.alerta, Icons.flag_outlined),
        EstadoReclamo.enRevision => (
          TonoEstado.info,
          Icons.manage_search_rounded,
        ),
        EstadoReclamo.resuelta => (
          TonoEstado.exito,
          Icons.check_circle_outline_rounded,
        ),
        EstadoReclamo.retirada => (TonoEstado.neutro, Icons.undo_rounded),
      };

  static String resultado(AppLocalizations t, ResultadoReclamo? resultado) =>
      switch (resultado) {
        ResultadoReclamo.aFavorCliente => t.reclamoResultadoAFavorCliente,
        ResultadoReclamo.aFavorProveedor => t.reclamoResultadoAFavorProveedor,
        ResultadoReclamo.parcial => t.reclamoResultadoParcial,
        ResultadoReclamo.sinLugar => t.reclamoResultadoSinLugar,
        null => t.reclamoResolucionTitulo,
      };

  /// Qué decirle a la persona cuando una operación en línea falla. Si el
  /// servidor dio un motivo (plazo vencido, motivo que no corresponde), se
  /// muestra tal cual.
  static String falla(AppLocalizations t, FallaMarketplace falla) =>
      switch (falla) {
        SinConexion() => t.reclamoErrorSinRed,
        OperacionRechazada(:final mensaje) when mensaje.trim().isNotEmpty =>
          mensaje,
        _ => t.reclamoErrorGeneral,
      };
}
