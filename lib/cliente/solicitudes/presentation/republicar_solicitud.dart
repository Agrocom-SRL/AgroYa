import 'package:agroya/nucleo/cuenta/presentation/salida_cuenta_bloqueada.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../l10n/app_localizations.dart';
import '../../../nucleo/marketplace/dominio/dominio.dart';
import '../domain/destino_cliente.dart';
import '../domain/solicitud.dart';
import '../domain/solicitudes_repositorio.dart';
import 'abrir_solicitud.dart';
import 'solicitud_detalle_cubit.dart';

/// Pregunta antes de volver a publicar: explica que se reutilizan los datos
/// y que la nueva se podrá revisar y editar. `true` si el cliente confirma.
Future<bool> confirmarRepublicar(BuildContext context) async {
  final l10n = AppLocalizations.of(context);
  final confirmado = await showDialog<bool>(
    context: context,
    builder: (_) => AlertDialog(
      title: Text(l10n.republicarTitulo),
      content: Text(l10n.republicarExplicacion),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(false),
          child: Text(l10n.solicitudesVolver),
        ),
        FilledButton(
          key: const ValueKey('confirmar-republicar'),
          onPressed: () => Navigator.of(context).pop(true),
          child: Text(l10n.republicarConfirmar),
        ),
      ],
    ),
  );
  return confirmado ?? false;
}

/// Por qué no salió «Volver a publicar», según lo que respondió el servidor.
/// La app no decide nada: solo traduce el código a una salida clara.
FalloAccion falloDeRepublicar(Object error) {
  if (error is SinConexion) return FalloAccion.sinConexion;
  if (error is! OperacionRechazada) return FalloAccion.rechazada;
  if (esBloqueoDeCuenta(error.motivo)) return FalloAccion.bloqueada;
  return switch ((error.codigo, error.motivo)) {
    (409, _) => FalloAccion.republicarNoPermitido,
    (404, _) => FalloAccion.republicarNoEncontrada,
    (403, 'cuenta_no_aprobada' || 'cuenta_en_espera') =>
      FalloAccion.cuentaNoAprobada,
    (422, _) => FalloAccion.republicarRegla,
    _ => FalloAccion.rechazada,
  };
}

/// El mensaje en español de un fallo de [FalloAccion]. [mensajeServidor] es
/// el que escribió el servidor, si lo hay.
String textoDeFalloAccion(
  AppLocalizations l10n,
  FalloAccion fallo,
  String? mensajeServidor,
) => switch (fallo) {
  FalloAccion.sinConexion => l10n.solicitudesSinConexionGuardoCambio,
  FalloAccion.bloqueada || FalloAccion.rechazada =>
    mensajeServidor ?? l10n.solicitudesPudimosCompletarOperacion,
  FalloAccion.republicarNoPermitido => l10n.republicarErrorNoPermitido,
  FalloAccion.republicarNoEncontrada => l10n.republicarErrorNoEncontrada,
  FalloAccion.cuentaNoAprobada => l10n.republicarErrorCuentaNoAprobada,
  FalloAccion.republicarRegla =>
    mensajeServidor == null || mensajeServidor.isEmpty
        ? l10n.solicitudesPudimosCompletarOperacion
        : l10n.republicarErrorRegla(mensajeServidor),
};

/// «Volver a publicar» desde la tarjeta del historial: confirma, llama al
/// servidor y abre la solicitud nueva. Un fallo se dice en un aviso breve;
/// [alTerminar] vuelve a leer la lista.
Future<void> republicarDesdeLista(
  BuildContext context,
  Solicitud solicitud,
  Future<void> Function() alTerminar,
) async {
  final l10n = AppLocalizations.of(context);
  final repositorio = context.read<SolicitudesRepositorio>();
  final mensajes = ScaffoldMessenger.of(context);
  final navegador = Navigator.of(context);
  if (!await confirmarRepublicar(context)) return;
  try {
    final nueva = await repositorio.republicar(solicitud.id);
    if (!navegador.mounted) return;
    await navegador.push(
      MaterialPageRoute<void>(
        builder: (_) =>
            pantallaDeSolicitudPorDestino(pantallaDeSolicitud(nueva), nueva.id),
      ),
    );
  } on FallaMarketplace catch (e) {
    if (e is OperacionRechazada && esBloqueoDeCuenta(e.motivo)) {
      if (context.mounted) await mostrarCuentaBloqueada(context, e.mensaje);
    } else {
      mensajes.showSnackBar(
        SnackBar(
          content: Text(
            textoDeFalloAccion(
              l10n,
              falloDeRepublicar(e),
              e is OperacionRechazada ? e.mensaje : null,
            ),
          ),
        ),
      );
    }
  }
  await alTerminar();
}
