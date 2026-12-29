import 'dart:async';

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../l10n/app_localizations.dart';
import '../../../entorno/url_servidor.dart';
import '../../ui/avatar_aleatorio.dart';
import '../foto_perfil_repositorio.dart';

/// El avatar de la persona que usa la app, en el saludo de las dos: su foto de
/// perfil si subió una y, si no, el dibujo de su cuenta ([AvatarCuenta]).
///
/// Lee la foto al mostrarse, así refleja la que se acaba de cambiar o quitar
/// en Perfil. La nueva aparece recién cuando terminó de bajar (sin parpadeo) y
/// sin red queda la última que se vio. Nunca falla ni bloquea el saludo.
///
/// Cuando el servidor confirma que no hay foto lleva la insignia de cámara y
/// lo anuncia; mientras carga o si falla, no: no se sabe que falte.
class AvatarCuentaPropia extends StatefulWidget {
  const AvatarCuentaPropia({
    required this.cuentaId,
    required this.iniciales,
    required this.etiqueta,
    this.alTocar,
    this.ladoTocable = 48,
    super.key,
  });

  final String? cuentaId;
  final String iniciales;
  final String etiqueta;
  final VoidCallback? alTocar;
  final double ladoTocable;

  @override
  State<AvatarCuentaPropia> createState() => _AvatarCuentaPropiaState();
}

class _AvatarCuentaPropiaState extends State<AvatarCuentaPropia> {
  /// La última foto vista en esta ejecución, con su cuenta: al volver de otra
  /// pestaña se muestra de inmediato, y nunca la de otra persona.
  static final _vistas = Expando<(String, ImageProvider)>();

  FotoPerfilRepositorio? _repo;
  ImageProvider? _foto;

  /// El servidor ya respondió: lo recordado deja de valer.
  bool _leida = false;

  @override
  void initState() {
    super.initState();
    _repo = context.read<FotoPerfilRepositorio?>();
    WidgetsBinding.instance.addPostFrameCallback((_) => unawaited(_leer()));
  }

  Future<void> _leer() async {
    final repo = _repo;
    if (repo == null || !mounted) return;
    try {
      final url = await repo.actual();
      if (!mounted) return;
      if (url == null || url.isEmpty) {
        _vistas[repo] = null;
        setState(() {
          _leida = true;
          _foto = null;
        });
        return;
      }
      final ImageProvider foto = url.startsWith('assets/')
          ? AssetImage(url)
          : CachedNetworkImageProvider(resolverUrlServidor(url));
      var fallo = false;
      await precacheImage(foto, context, onError: (_, _) => fallo = true);
      if (!mounted || fallo) return;
      setState(() {
        _leida = true;
        _foto = foto;
      });
    } on Object {
      // Sin red queda la última foto vista o el dibujo.
    }
  }

  @override
  Widget build(BuildContext context) {
    final repo = _repo;
    final id = widget.cuentaId;
    var foto = _foto;
    if (repo != null && id != null) {
      if (foto != null) {
        _vistas[repo] = (id, foto);
      } else if (!_leida) {
        final vista = _vistas[repo];
        if (vista != null && vista.$1 == id) foto = vista.$2;
      }
    }
    final sinFoto = _leida && foto == null;
    return AvatarCuenta(
      cuentaId: id,
      iniciales: widget.iniciales,
      etiqueta: sinFoto
          ? AppLocalizations.of(context).inicioPerfilSinFoto
          : widget.etiqueta,
      conInsigniaCamara: sinFoto,
      foto: foto,
      alTocar: widget.alTocar,
      ladoTocable: widget.ladoTocable,
    );
  }
}
