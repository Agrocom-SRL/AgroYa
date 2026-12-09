import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../l10n/app_localizations.dart';
import '../../permisos/permiso_app.dart';
import '../../permisos/presentation/asegurar_permiso.dart';
import '../foto_preparador.dart';

/// El flujo de adjuntar una foto al chat, igual en las dos apps: hoja con
/// cámara o galería, el permiso de cámara con su motivo antes, y la foto
/// comprimida a menos de 300 KB. Devuelve `null` si la persona cancela o no
/// da el permiso; lanza `OperacionRechazada` si la foto no baja del tope.
/// Los bytes quedan en memoria: no se guardan en el dispositivo.
Future<Uint8List?> elegirFotoParaChat(BuildContext context) async {
  final t = AppLocalizations.of(context);
  final origen = await showModalBottomSheet<OrigenFoto>(
    context: context,
    showDragHandle: true,
    builder: (ctx) => SafeArea(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          ListTile(
            key: const ValueKey('chat-foto-camara'),
            leading: const Icon(Icons.photo_camera_outlined),
            title: Text(t.chatFotoCamara),
            onTap: () => Navigator.of(ctx).pop(OrigenFoto.camara),
          ),
          ListTile(
            key: const ValueKey('chat-foto-galeria'),
            leading: const Icon(Icons.photo_library_outlined),
            title: Text(t.chatFotoGaleria),
            onTap: () => Navigator.of(ctx).pop(OrigenFoto.galeria),
          ),
        ],
      ),
    ),
  );
  if (origen == null || !context.mounted) return null;
  if (origen == OrigenFoto.camara &&
      !await asegurarPermiso(context, PermisoApp.camara)) {
    return null;
  }
  if (!context.mounted) return null;
  return context.read<PreparadorFoto>().preparar(origen);
}
