import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../l10n/app_localizations.dart';
import '../../ui/componentes/boton_primario_campo.dart';
import '../../ui/componentes/boton_secundario_campo.dart';
import '../../ui/componentes/encabezado_de_marca.dart';
import '../../ui/paleta_campo.dart';
import '../../ui/tokens_campo.dart';
import 'actualiza_pantalla.dart';
import 'version_cubit.dart';

/// Cómo se abre la tienda; las pruebas lo sustituyen.
typedef AbridorDeTienda = Future<bool> Function(Uri url);

Future<bool> _abrirTienda(Uri url) async {
  try {
    return await launchUrl(url, mode: LaunchMode.externalApplication);
  } on Object {
    return false;
  }
}

/// Va por encima del navegador: consulta la versión al arrancar y al volver
/// a primer plano. Bajo la mínima (o con `426`) muestra [ActualizaPantalla]
/// en lugar de la app; bajo la recomendada, un aviso no bloqueante al pie.
/// Sin [cubit] (demo y pruebas) solo muestra [child].
class CompuertaVersion extends StatefulWidget {
  const CompuertaVersion({
    required this.cubit,
    required this.rol,
    required this.child,
    this.abridor = _abrirTienda,
    super.key,
  });

  final VersionCubit? cubit;
  final RolApp rol;
  final Widget child;
  final AbridorDeTienda abridor;

  @override
  State<CompuertaVersion> createState() => _CompuertaVersionState();
}

class _CompuertaVersionState extends State<CompuertaVersion>
    with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    unawaited(widget.cubit?.consultar());
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState estado) {
    if (estado == AppLifecycleState.resumed) {
      unawaited(widget.cubit?.consultar());
    }
  }

  void _actualizar(String? url) {
    final uri = url == null ? null : Uri.tryParse(url);
    if (uri != null) unawaited(widget.abridor(uri));
  }

  @override
  Widget build(BuildContext context) {
    final cubit = widget.cubit;
    if (cubit == null) return widget.child;
    return BlocBuilder<VersionCubit, EstadoVersion>(
      bloc: cubit,
      builder: (context, estado) => switch (estado.fase) {
        FaseVersion.bloqueada => ActualizaPantalla(
          rol: widget.rol,
          alActualizar: () => _actualizar(estado.urlTienda),
        ),
        FaseVersion.recomendada => Stack(
          children: [
            widget.child,
            Align(
              alignment: Alignment.bottomCenter,
              child: _AvisoVersionNueva(
                alActualizar: () => _actualizar(estado.urlTienda),
                alDescartar: cubit.ahoraNo,
              ),
            ),
          ],
        ),
        FaseVersion.libre => widget.child,
      },
    );
  }
}

class _AvisoVersionNueva extends StatelessWidget {
  const _AvisoVersionNueva({
    required this.alActualizar,
    required this.alDescartar,
  });

  final VoidCallback alActualizar;
  final VoidCallback alDescartar;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final paleta = context.paleta;
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.all(EspaciadoCampo.l),
        child: Material(
          key: const Key('version-aviso'),
          color: paleta.superficie,
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(RadioCampo.tarjeta),
            side: BorderSide(color: paleta.bordeTarjeta),
          ),
          child: Padding(
            padding: const EdgeInsets.all(EspaciadoCampo.l),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Semantics(
                  liveRegion: true,
                  child: Text(
                    l10n.versionNuevaTitulo,
                    style: Theme.of(
                      context,
                    ).textTheme.titleMedium?.copyWith(color: paleta.texto),
                  ),
                ),
                const SizedBox(height: EspaciadoCampo.m),
                BotonPrimarioCampo(
                  key: const Key('version-aviso-actualizar'),
                  texto: l10n.versionActualizaAccion,
                  onPressed: alActualizar,
                  anchoCompleto: true,
                ),
                const SizedBox(height: EspaciadoCampo.s),
                BotonSecundarioCampo(
                  key: const Key('version-aviso-ahora-no'),
                  texto: l10n.versionNuevaAhoraNo,
                  onPressed: alDescartar,
                  anchoCompleto: true,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
