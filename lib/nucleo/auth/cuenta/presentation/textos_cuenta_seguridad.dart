import '../../../../l10n/app_localizations.dart';
import '../domain/cuenta_seguridad.dart';

/// Textos de las pantallas de seguridad de la cuenta, en español y sin jerga,
/// leídos de `AppLocalizations` (ADR 0022). Los errores dicen qué hacer; un
/// canal caído nunca se atribuye a la persona.
abstract final class TextosCuentaSeguridad {
  static String canal(AppLocalizations l10n, CanalCodigo c) => switch (c) {
    CanalCodigo.correo => l10n.cuentaCanalCorreo,
  };

  static String detalleCanal(AppLocalizations l10n, CanalCodigo c) =>
      switch (c) {
        CanalCodigo.correo => l10n.cuentaCanalCorreoDetalle,
      };

  /// «02:05»: cuenta regresiva de reenvío.
  static String espera(int segundos) {
    final m = (segundos ~/ 60).toString().padLeft(2, '0');
    final s = (segundos % 60).toString().padLeft(2, '0');
    return '$m:$s';
  }

  /// Texto de la falla; [alternativas] son los canales que aún se pueden
  /// elegir (para sugerir uno cuando el elegido no está disponible).
  static String falla(
    AppLocalizations l10n,
    CuentaFalla falla, {
    List<CanalCodigo> alternativas = const [],
  }) => switch (falla) {
    CuentaSinConexion() => l10n.cuentaFallaSinConexion,
    CuentaCodigoInvalido() => l10n.cuentaFallaCodigoInvalido,
    CuentaSinDestino() => l10n.cuentaFallaSinCorreo,
    CuentaCanalNoDisponible(:final canal) => l10n.cuentaFallaCanalNoDisponible(
      canal == null ? l10n.cuentaFallaEseMedio : _canal(l10n, canal),
      alternativas.isEmpty
          ? l10n.cuentaFallaReintentarEnUnMomento
          : l10n.cuentaFallaRecibirPor(_lista(l10n, alternativas)),
    ),
    CuentaLimiteExcedido() => l10n.cuentaFallaLimiteExcedido,
    CuentaContactoEnUso() => l10n.cuentaFallaCorreoEnUso,
    CuentaCorreoYaVerificado() => l10n.cuentaFallaCorreoYaVerificado,
    CuentaEliminacionBloqueada() => l10n.cuentaFallaEliminacionBloqueada,
    CuentaDatosInvalidos(:final mensaje) =>
      mensaje ?? l10n.cuentaFallaDatosInvalidos,
    CuentaSesionVencida() => l10n.cuentaFallaSesionVencida,
    CuentaEnEliminacion() => l10n.cuentaFallaEnEliminacion,
    CuentaErrorDesconocido() ||
    CuentaVerificacionInexistente() => l10n.cuentaFallaDesconocida,
  };

  static String _canal(AppLocalizations l10n, CanalCodigo c) => canal(l10n, c);

  static String _lista(AppLocalizations l10n, List<CanalCodigo> canales) {
    final nombres = [for (final c in canales) canal(l10n, c)];
    if (nombres.length == 1) return nombres.first;
    return l10n.cuentaListaMediosO(
      nombres.sublist(0, nombres.length - 1).join(', '),
      nombres.last,
    );
  }

  /// Título de un pendiente (por su motivo) y qué hacer (por su acción).
  static ({String titulo, String salida}) pendiente(
    AppLocalizations l10n,
    PendienteEliminacion p,
  ) => (
    titulo: switch (p.motivo) {
      MotivoPendiente.servicioEnCurso => l10n.cuentaPendienteServicioTitulo,
      MotivoPendiente.reclamoPropioAbierto =>
        l10n.cuentaPendienteReclamoPropioTitulo,
      MotivoPendiente.reclamoDeContraparteAbierto =>
        l10n.cuentaPendienteReclamoContraparteTitulo,
      MotivoPendiente.operadoresVinculados =>
        l10n.cuentaPendienteOperadoresTitulo,
    },
    salida: switch (p.accion) {
      AccionPendiente.darDeBajaTrabajos => l10n.cuentaPendienteDarDeBaja,
      AccionPendiente.finalizarORescindirServicio =>
        l10n.cuentaPendienteFinalizar,
      AccionPendiente.retirarReclamo => l10n.cuentaPendienteRetirarReclamo,
      AccionPendiente.esperarReclamo => l10n.cuentaPendienteEsperarReclamo,
      AccionPendiente.pedirCambioDeEncargado =>
        l10n.cuentaPendienteCambioEncargado,
      null => l10n.cuentaPendienteSinAccion,
    },
  );

  /// Lo que se borra al eliminar la cuenta (ADR 0047, punto 6).
  static List<String> seBorra(AppLocalizations l10n) => [
    l10n.cuentaSeBorra1,
    l10n.cuentaSeBorra2,
    l10n.cuentaSeBorra3,
    l10n.cuentaSeBorra4,
    l10n.cuentaSeBorra5,
  ];

  /// Lo que se conserva, sin identificarte.
  static List<String> seConserva(AppLocalizations l10n) => [
    l10n.cuentaSeConserva1,
    l10n.cuentaSeConserva2,
    l10n.cuentaSeConserva3,
  ];

  static String efectosInmediatos(AppLocalizations l10n) =>
      l10n.cuentaEfectosInmediatos;

  static String graciaDias(AppLocalizations l10n) => l10n.cuentaGraciaDias;
}
