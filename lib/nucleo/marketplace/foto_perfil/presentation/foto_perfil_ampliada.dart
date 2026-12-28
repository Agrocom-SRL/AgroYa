import 'package:flutter/material.dart';

import '../../../../l10n/app_localizations.dart';
import '../../../ui/componentes/galeria_fotos_campo.dart';
import '../../../ui/componentes/imagen_red_campo.dart';
import '../../../ui/componentes/visor_fotos_campo.dart';
import '../../../ui/paleta_campo.dart';
import '../../../ui/tipografia_campo.dart';
import '../../../ui/tokens_campo.dart';
import '../../dominio/falla.dart';
import 'foto_perfil_cubit.dart';

/// Abre la foto de perfil de la cuenta a pantalla completa, en el visor común
/// de fotos (acercar, doble toque y cerrar).
void abrirFotoPerfilAmpliada(BuildContext context, FotoPerfilCubit cubit) {
  if (!cubit.state.tieneFoto) return;
  abrirVisorFotosCampo(
    context,
    fotos: [
      FotoGaleriaCampo(
        descripcion: AppLocalizations.of(context).fotoPerfilVerDescripcion,
        conAcciones: true,
        imagen: (ajuste) => _FotoPerfilAmpliada(cubit: cubit, ajuste: ajuste),
      ),
    ],
  );
}

enum _Fase { mostrando, renovando, error, sinRed }

/// La foto entera: la recién subida si está en memoria y, si no, la del
/// servidor. Si no carga pide una dirección nueva (la firmada vence a los 15
/// minutos) y solo si tampoco sirve lo dice, con «Reintentar».
class _FotoPerfilAmpliada extends StatefulWidget {
  const _FotoPerfilAmpliada({required this.cubit, required this.ajuste});

  final FotoPerfilCubit cubit;
  final BoxFit ajuste;

  @override
  State<_FotoPerfilAmpliada> createState() => _FotoPerfilAmpliadaState();
}

class _FotoPerfilAmpliadaState extends State<_FotoPerfilAmpliada> {
  late String _url = widget.cubit.state.url ?? '';
  _Fase _fase = _Fase.mostrando;
  bool _renovada = false;
  int _intento = 0;

  void _alFallar() {
    if (!mounted) return;
    if (_renovada) {
      setState(() => _fase = _Fase.error);
    } else {
      _renovar();
    }
  }

  Future<void> _renovar() async {
    _renovada = true;
    setState(() => _fase = _Fase.renovando);
    _Fase fase;
    try {
      final url = await widget.cubit.renovarUrl();
      if (url != null && url.isNotEmpty) {
        _url = url;
        _intento++;
        fase = _Fase.mostrando;
      } else {
        fase = _Fase.error;
      }
    } on SinConexion {
      fase = _Fase.sinRed;
    } on Object {
      fase = _Fase.error;
    }
    if (mounted) setState(() => _fase = fase);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final bytes = widget.cubit.state.bytes;
    if (bytes != null) return Image.memory(bytes, fit: widget.ajuste);
    return switch (_fase) {
      _Fase.renovando => const _Cargando(),
      _Fase.mostrando => ImagenRedCampo(
        key: ValueKey(_intento),
        referencia: _url,
        fit: widget.ajuste,
        cargando: const _Cargando(),
        error: _AlMontar(alMontar: _alFallar, child: const _Cargando()),
      ),
      _Fase.error => _Fallo(
        mensaje: l10n.fotoPerfilVerError,
        icono: Icons.broken_image_outlined,
        alReintentar: _renovar,
      ),
      _Fase.sinRed => _Fallo(
        mensaje: l10n.fotoPerfilVerSinRed,
        icono: Icons.wifi_off_rounded,
        alReintentar: _renovar,
      ),
    };
  }
}

/// Avisa una vez, después de pintarse, que la imagen falló.
class _AlMontar extends StatefulWidget {
  const _AlMontar({required this.alMontar, required this.child});

  final VoidCallback alMontar;
  final Widget child;

  @override
  State<_AlMontar> createState() => _AlMontarState();
}

class _AlMontarState extends State<_AlMontar> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => widget.alMontar());
  }

  @override
  Widget build(BuildContext context) => widget.child;
}

class _Cargando extends StatelessWidget {
  const _Cargando();

  @override
  Widget build(BuildContext context) => Center(
    child: CircularProgressIndicator(
      key: const Key('foto-perfil-ampliada-cargando'),
      color: context.paleta.sobreGrafito,
      semanticsLabel: AppLocalizations.of(context).fotoPerfilVerCargando,
    ),
  );
}

class _Fallo extends StatelessWidget {
  const _Fallo({
    required this.mensaje,
    required this.icono,
    required this.alReintentar,
  });

  final String mensaje;
  final IconData icono;
  final VoidCallback alReintentar;

  @override
  Widget build(BuildContext context) {
    final color = context.paleta.sobreGrafito;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(EspaciadoCampo.xl),
        child: Column(
          key: const Key('foto-perfil-ampliada-fallo'),
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icono, size: 40, color: color),
            const SizedBox(height: EspaciadoCampo.m),
            Semantics(
              liveRegion: true,
              child: Text(
                mensaje,
                textAlign: TextAlign.center,
                style: TipografiaCampo.cuerpo.copyWith(color: color),
              ),
            ),
            const SizedBox(height: EspaciadoCampo.m),
            OutlinedButton.icon(
              key: const Key('foto-perfil-ampliada-reintentar'),
              style: OutlinedButton.styleFrom(
                foregroundColor: color,
                side: BorderSide(color: color),
                minimumSize: const Size(0, ObjetivoTactilCampo.guantes),
              ),
              onPressed: alReintentar,
              icon: const Icon(Icons.refresh_rounded),
              label: Text(AppLocalizations.of(context).fotoPerfilReintentar),
            ),
          ],
        ),
      ),
    );
  }
}
