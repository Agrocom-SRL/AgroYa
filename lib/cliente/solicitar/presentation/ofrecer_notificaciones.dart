import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../l10n/app_localizations.dart';
import '../../../nucleo/permisos/domain/permiso.dart';
import '../../../nucleo/permisos/presentation/hoja_permiso.dart';
import '../domain/pregunta_notificaciones.dart';

/// Tras publicar, ofrece activar las notificaciones del sistema (Android 13+
/// e iOS las piden en tiempo de ejecución), con la explicación previa del
/// ADR 0026. Sale una sola vez por teléfono y nunca si ya están activas. Qué
/// se notifica lo decide el servidor; esto solo pide el permiso.
///
/// Sin [PreguntaNotificacionesStore] o sin [GestorPermisos] en el árbol
/// (demo y pruebas que no lo proveen) no hace nada.
Future<void> ofrecerNotificacionesTrasPublicar(BuildContext context) async {
  final store = _leer<PreguntaNotificacionesStore>(context);
  final gestor = _leer<GestorPermisos>(context);
  if (store == null || gestor == null) return;
  if (await store.yaPreguntada()) return;
  if (await gestor.estado(PermisoApp.notificaciones) ==
      EstadoPermiso.concedido) {
    return;
  }
  await store.marcar();
  if (!context.mounted) return;
  await pedirPermisoConExplicacion(
    context,
    gestor,
    PermisoApp.notificaciones,
    motivo: AppLocalizations.of(context).permisosNotificacionesMotivoCliente,
  );
}

T? _leer<T>(BuildContext context) {
  try {
    return context.read<T>();
  } on ProviderNotFoundException {
    return null;
  }
}
