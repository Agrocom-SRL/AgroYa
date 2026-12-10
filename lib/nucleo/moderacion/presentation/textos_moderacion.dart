import '../../../l10n/app_localizations.dart';
import '../domain/moderacion.dart';
import 'moderacion_cubit.dart';

/// El texto visible de cada motivo de reporte.
String textoMotivoReporte(AppLocalizations t, MotivoReporte motivo) =>
    switch (motivo) {
      MotivoReporte.acosoOInsultos => t.moderacionMotivoAcoso,
      MotivoReporte.amenazas => t.moderacionMotivoAmenazas,
      MotivoReporte.contenidoSexualOViolento =>
        t.moderacionMotivoContenidoSexualOViolento,
      MotivoReporte.datosDeTerceros => t.moderacionMotivoDatosDeTerceros,
      MotivoReporte.estafaOPagoFuera => t.moderacionMotivoEstafa,
      MotivoReporte.suplantacion => t.moderacionMotivoSuplantacion,
      MotivoReporte.otro => t.moderacionMotivoOtro,
    };

/// Qué se le dice a la persona cuando una operación de moderación no salió.
String textoErrorModeracion(AppLocalizations t, ResultadoModeracion r) =>
    switch (r) {
      ResultadoModeracion.ok => '',
      ResultadoModeracion.sinConexion => t.moderacionErrorSinConexion,
      ResultadoModeracion.chatCerrado => t.moderacionErrorChatCerrado,
      ResultadoModeracion.mensajeNoReportable =>
        t.moderacionErrorMensajeNoReportable,
      ResultadoModeracion.consentimientoRequerido =>
        t.moderacionErrorConsentimiento,
      ResultadoModeracion.motivoInvalido => t.moderacionErrorMotivo,
      ResultadoModeracion.limite => t.moderacionErrorLimite,
      ResultadoModeracion.noEncontrado => t.moderacionErrorNoEncontrado,
      ResultadoModeracion.otro => t.moderacionErrorOtro,
    };
