import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:uuid/uuid.dart';

import '../../../l10n/app_localizations.dart';
import '../../camara/diagnostico_foto.dart';
import '../../marketplace/dominio/falla.dart';
import '../../marketplace/foto_preparador.dart';
import '../../marketplace/ui/marketplace_ui.dart';
import '../../permisos/permiso_app.dart';
import '../../permisos/presentation/asegurar_permiso.dart';
import '../../ui/componentes/componentes_campo.dart';
import '../../ui/paleta_campo.dart';
import '../../ui/tokens_campo.dart';
import '../domain/avances.dart';

/// Cámara o galería, con su permiso, y la foto comprimida lista para subir.
/// `null` si la persona cancela o no da el permiso; lanza si la foto no sirve.
Future<Uint8List?> elegirFotoAvance(BuildContext context) async {
  final preparador = context.read<PreparadorFoto>();
  final eleccion = await mostrarHojaOrigenFotoCampo(
    context,
    prefijoClave: 'avance-foto',
  );
  final origen = switch (eleccion) {
    EleccionHojaFoto.camara => OrigenFoto.camara,
    EleccionHojaFoto.galeria => OrigenFoto.galeria,
    _ => null,
  };
  if (origen == null || !context.mounted) return null;
  if (origen == OrigenFoto.camara &&
      !await asegurarPermiso(context, PermisoApp.camara)) {
    return null;
  }
  try {
    return await preparador.preparar(origen);
  } on Object catch (e, pila) {
    registrarFalloFoto('avance.elegirFoto', e, pila);
    rethrow;
  }
}

/// Abre la vista previa de [bytes] para comentarla y subirla.
Future<void> abrirNuevaFotoAvance(
  BuildContext context, {
  required int solicitudId,
  required Uint8List bytes,
}) => Navigator.of(context).push<void>(
  MaterialPageRoute<void>(
    builder: (_) =>
        NuevaFotoAvancePantalla(solicitudId: solicitudId, bytes: bytes),
  ),
);

/// La foto antes de subirla, con su comentario. Si falla o no hay señal, la
/// foto y el comentario siguen aquí y «Reintentar» usa el mismo identificador:
/// el servidor no la duplica. Salir sin subirla pide confirmación.
class NuevaFotoAvancePantalla extends StatefulWidget {
  const NuevaFotoAvancePantalla({
    required this.solicitudId,
    required this.bytes,
    super.key,
  });

  final int solicitudId;
  final Uint8List bytes;

  @override
  State<NuevaFotoAvancePantalla> createState() =>
      _NuevaFotoAvancePantallaState();
}

class _NuevaFotoAvancePantallaState extends State<NuevaFotoAvancePantalla> {
  late Uint8List _bytes = widget.bytes;
  String _uuid = const Uuid().v4();
  final _comentario = TextEditingController();
  final _progreso = ValueNotifier<double?>(null);
  String? _aviso;
  bool _sinRed = false;
  bool _subida = false;

  @override
  void dispose() {
    _comentario.dispose();
    _progreso.dispose();
    super.dispose();
  }

  Future<void> _cambiar() async {
    final l10n = AppLocalizations.of(context);
    try {
      final nueva = await elegirFotoAvance(context);
      if (nueva == null || !mounted) return;
      setState(() {
        _bytes = nueva;
        // Es otra foto: el servidor no la confunde con la anterior.
        _uuid = const Uuid().v4();
        _aviso = null;
      });
    } on Object catch (e) {
      _mostrar(
        describirFalla(e, l10n: l10n, porDefecto: l10n.fotoNoProcesable),
      );
    }
  }

  Future<void> _subir() async {
    final l10n = AppLocalizations.of(context);
    final repositorio = context.read<AvancesRepositorio>();
    FocusScope.of(context).unfocus();
    setState(() => _aviso = null);
    _progreso.value = null;
    try {
      await enviarConCarga(
        context,
        () => repositorio.subir(
          widget.solicitudId,
          uuid: _uuid,
          bytes: _bytes,
          comentario: _comentario.text,
          // Enviada del todo, falta que el servidor la guarde: sin medida.
          alAvanzar: (v) {
            if (mounted) _progreso.value = v < 1 ? v : null;
          },
        ),
        mensaje: l10n.avancesSubiendo,
        progreso: _progreso,
      );
    } on SinConexion {
      _mostrar((mensaje: l10n.avancesSinConexion, sinRed: true));
      return;
    } on Object catch (e) {
      _mostrar(
        describirFalla(e, l10n: l10n, porDefecto: l10n.avancesErrorSubir),
      );
      return;
    }
    if (!mounted) return;
    HapticaCampo.confirmacion();
    setState(() => _subida = true);
    Navigator.of(context).pop();
  }

  void _mostrar(({String mensaje, bool sinRed}) falla) {
    if (!mounted) return;
    setState(() {
      _aviso = falla.mensaje;
      _sinRed = falla.sinRed;
    });
  }

  Future<void> _confirmarSalida() async {
    final l10n = AppLocalizations.of(context);
    final salir = await showDialog<bool>(
      context: context,
      builder: (dialogo) => AlertDialog(
        title: Text(l10n.avancesSalirTitulo),
        content: Text(l10n.avancesSalirDetalle),
        actions: [
          TextButton(
            key: const ValueKey('avance-salir'),
            onPressed: () => Navigator.of(dialogo).pop(true),
            child: Text(l10n.avancesSalirSi),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogo).pop(false),
            child: Text(l10n.avancesSalirNo),
          ),
        ],
      ),
    );
    if (salir == true && mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final paleta = context.paleta;
    final aviso = _aviso;
    return PopScope(
      canPop: _subida,
      onPopInvokedWithResult: (salio, _) {
        if (!salio) _confirmarSalida();
      },
      child: Scaffold(
        body: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            CabeceraVerdeCampo(
              titulo: l10n.avancesNuevaTitulo,
              alVolver: () => Navigator.of(context).maybePop(),
              ladoVolver: ObjetivoTactilCampo.guantes,
              conPasto: true,
            ),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.all(EspaciadoCampo.l),
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(RadioCampo.cuadro),
                    child: ColoredBox(
                      color: paleta.superficie,
                      child: SizedBox(
                        height: 240,
                        child: Image.memory(
                          _bytes,
                          key: const ValueKey('avance-vista-previa'),
                          fit: BoxFit.contain,
                          semanticLabel: l10n.avancesVistaPrevia,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: EspaciadoCampo.s),
                  Text(
                    l10n.avancesRecordatorio,
                    style: EscalaPaginaCampo.secundario(context),
                  ),
                  const SizedBox(height: EspaciadoCampo.m),
                  BotonSecundarioCampo(
                    key: const ValueKey('avance-cambiar'),
                    texto: l10n.avancesCambiar,
                    icono: Icons.photo_camera_outlined,
                    enAcento: true,
                    anchoCompleto: true,
                    onPressed: _cambiar,
                  ),
                  const SizedBox(height: EspaciadoCampo.l),
                  // El rótulo va arriba: dentro del campo se corta al 200 %.
                  ExcludeSemantics(
                    child: Text(
                      l10n.avancesComentario,
                      style: EscalaPaginaCampo.rotuloGrupo(context),
                    ),
                  ),
                  Semantics(
                    label: l10n.avancesComentario,
                    child: TextField(
                      key: const ValueKey('avance-comentario'),
                      controller: _comentario,
                      minLines: 1,
                      maxLines: 5,
                      maxLength: largoMaximoComentarioAvance,
                      textCapitalization: TextCapitalization.sentences,
                    ),
                  ),
                ],
              ),
            ),
            DecoratedBox(
              decoration: BoxDecoration(
                color: paleta.fondo,
                border: Border(top: BorderSide(color: paleta.borde)),
              ),
              child: SafeArea(
                top: false,
                child: Padding(
                  padding: const EdgeInsets.all(EspaciadoCampo.l),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      // Junto al botón, siempre a la vista.
                      if (aviso != null) ...[
                        Semantics(
                          liveRegion: true,
                          child: AvisoMarketplace(
                            key: const ValueKey('avance-aviso'),
                            mensaje: aviso,
                            tono: TonoAviso.error,
                            icono: _sinRed ? Icons.wifi_off_rounded : null,
                          ),
                        ),
                        const SizedBox(height: EspaciadoCampo.m),
                      ],
                      BotonPrimarioCampo(
                        key: const ValueKey('avance-subir'),
                        texto: aviso == null
                            ? l10n.avancesSubir
                            : l10n.avancesReintentar,
                        icono: Icons.cloud_upload_outlined,
                        anchoCompleto: true,
                        onPressed: _subir,
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
