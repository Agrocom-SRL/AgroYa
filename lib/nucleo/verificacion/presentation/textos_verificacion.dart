import 'package:flutter/material.dart';

import '../../../l10n/app_localizations.dart';
import '../../../nucleo/marketplace/ui/chip_estado_marketplace.dart';
import '../../../nucleo/ui/componentes/ilustracion_campo.dart';
import '../domain/verificacion.dart';

/// En qué punto está cada foto de la tarjeta.
enum EtapaFoto {
  faltante,
  subiendo,
  enRevision,
  aprobada,
  rechazada,
  vencida,

  /// No se pudo enviar; la foto ya se borró de la memoria.
  errorEnvio,
}

/// Textos y símbolos de cada tipo de foto, con `switch` exhaustivo.
extension TextosTipoFotoVerificacion on TipoFotoVerificacion {
  String etiqueta(AppLocalizations l10n) => switch (this) {
    TipoFotoVerificacion.selfie => l10n.verificacionTipoSelfie,
    TipoFotoVerificacion.cedulaAnverso => l10n.verificacionTipoCedulaAnverso,
    TipoFotoVerificacion.cedulaReverso => l10n.verificacionTipoCedulaReverso,
    TipoFotoVerificacion.documentoIdentidad => l10n.verificacionTipoDocumento,
  };

  String descripcion(AppLocalizations l10n) => switch (this) {
    TipoFotoVerificacion.selfie => l10n.verificacionDescripcionSelfie,
    TipoFotoVerificacion.cedulaAnverso =>
      l10n.verificacionDescripcionCedulaAnverso,
    TipoFotoVerificacion.cedulaReverso =>
      l10n.verificacionDescripcionCedulaReverso,
    TipoFotoVerificacion.documentoIdentidad =>
      l10n.verificacionDescripcionDocumento,
  };

  /// Ícono de la casilla del tipo (nunca la foto misma).
  IconData get icono => switch (this) {
    TipoFotoVerificacion.selfie => Icons.face_retouching_natural_outlined,
    TipoFotoVerificacion.cedulaAnverso ||
    TipoFotoVerificacion.cedulaReverso ||
    TipoFotoVerificacion.documentoIdentidad => Icons.badge_outlined,
  };

  /// Ilustración de la pantalla de la foto mientras no hay nada enviado.
  IlustracionCampo get ilustracion => switch (this) {
    TipoFotoVerificacion.selfie => IlustracionCampo.documentoSelfie,
    TipoFotoVerificacion.cedulaAnverso ||
    TipoFotoVerificacion.cedulaReverso ||
    TipoFotoVerificacion.documentoIdentidad => IlustracionCampo.documentoCedula,
  };

  String accion(AppLocalizations l10n, {required bool repetir}) => switch ((
    this,
    repetir,
  )) {
    (TipoFotoVerificacion.selfie, false) => l10n.verificacionAccionSelfie,
    (TipoFotoVerificacion.selfie, true) => l10n.verificacionAccionSelfieRepetir,
    (TipoFotoVerificacion.cedulaAnverso, false) =>
      l10n.verificacionAccionCedulaAnverso,
    (TipoFotoVerificacion.cedulaReverso, false) =>
      l10n.verificacionAccionCedulaReverso,
    (TipoFotoVerificacion.documentoIdentidad, false) =>
      l10n.verificacionAccionDocumento,
    (TipoFotoVerificacion.cedulaAnverso, true) ||
    (TipoFotoVerificacion.cedulaReverso, true) ||
    (
      TipoFotoVerificacion.documentoIdentidad,
      true,
    ) => l10n.verificacionAccionDocumentoRepetir,
  };

  IconData get iconoAccion => switch (this) {
    TipoFotoVerificacion.selfie => Icons.photo_camera_front_outlined,
    TipoFotoVerificacion.cedulaAnverso ||
    TipoFotoVerificacion.cedulaReverso ||
    TipoFotoVerificacion.documentoIdentidad => Icons.add_a_photo_outlined,
  };
}

extension TextosEtapaFoto on EtapaFoto {
  String etiqueta(AppLocalizations l10n) => switch (this) {
    EtapaFoto.faltante => l10n.documentosEtapaFaltante,
    EtapaFoto.subiendo => l10n.documentosEtapaSubiendo,
    EtapaFoto.enRevision => l10n.documentosEtapaEnRevision,
    EtapaFoto.aprobada => l10n.documentosEtapaAprobado,
    EtapaFoto.rechazada => l10n.documentosEtapaRechazado,
    EtapaFoto.vencida => l10n.documentosEtapaVencido,
    EtapaFoto.errorEnvio => l10n.documentosEtapaError,
  };

  TonoEstado get tono => switch (this) {
    EtapaFoto.faltante || EtapaFoto.subiendo => TonoEstado.neutro,
    EtapaFoto.enRevision => TonoEstado.info,
    EtapaFoto.aprobada => TonoEstado.exito,
    EtapaFoto.rechazada ||
    EtapaFoto.vencida ||
    EtapaFoto.errorEnvio => TonoEstado.error,
  };

  /// Cada estado lleva ícono además de texto: no depende solo del color.
  IconData get icono => switch (this) {
    EtapaFoto.faltante => Icons.radio_button_unchecked_rounded,
    EtapaFoto.subiendo => Icons.cloud_upload_outlined,
    EtapaFoto.enRevision => Icons.hourglass_top_rounded,
    EtapaFoto.aprobada => Icons.check_circle_outline_rounded,
    EtapaFoto.rechazada => Icons.cancel_outlined,
    EtapaFoto.vencida => Icons.event_busy_outlined,
    EtapaFoto.errorEnvio => Icons.cloud_off_rounded,
  };
}

/// El resumen de arriba según lo que dice el servidor (`siguiente_paso`).
extension TextosPasoVerificacion on SiguientePasoVerificacion {
  String titulo(AppLocalizations l10n) => switch (this) {
    SiguientePasoVerificacion.subirDocumentos =>
      l10n.verificacionPasoSubirTitulo,
    SiguientePasoVerificacion.enRevision ||
    SiguientePasoVerificacion.inicio => l10n.verificacionPasoRevisionTitulo,
    SiguientePasoVerificacion.corregir => l10n.verificacionPasoCorregirTitulo,
    SiguientePasoVerificacion.listo => l10n.verificacionPasoListoTitulo,
    SiguientePasoVerificacion.suspendido =>
      l10n.verificacionPasoSuspendidoTitulo,
    SiguientePasoVerificacion.baja => l10n.verificacionPasoBajaTitulo,
  };

  String detalle(AppLocalizations l10n) => switch (this) {
    SiguientePasoVerificacion.subirDocumentos => l10n.verificacionIntro,
    SiguientePasoVerificacion.enRevision ||
    SiguientePasoVerificacion.inicio => l10n.verificacionPasoRevisionDetalle,
    SiguientePasoVerificacion.corregir => l10n.verificacionPasoCorregirDetalle,
    SiguientePasoVerificacion.listo => l10n.verificacionPasoListoDetalle,
    SiguientePasoVerificacion.suspendido =>
      l10n.verificacionPasoSuspendidoDetalle,
    SiguientePasoVerificacion.baja => l10n.verificacionPasoBajaDetalle,
  };

  IconData get icono => switch (this) {
    SiguientePasoVerificacion.subirDocumentos => Icons.upload_file_rounded,
    SiguientePasoVerificacion.enRevision ||
    SiguientePasoVerificacion.inicio => Icons.hourglass_top_rounded,
    SiguientePasoVerificacion.corregir => Icons.edit_note_rounded,
    SiguientePasoVerificacion.listo => Icons.verified_rounded,
    SiguientePasoVerificacion.suspendido => Icons.pause_circle_outline_rounded,
    SiguientePasoVerificacion.baja => Icons.block_rounded,
  };
}
