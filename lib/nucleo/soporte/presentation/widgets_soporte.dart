import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../l10n/app_localizations.dart';
import '../../marketplace/dominio/falla.dart';
import '../../marketplace/foto_preparador.dart';
import '../../marketplace/ui/chip_estado_marketplace.dart';
import '../../ui/componentes/boton_secundario_campo.dart';
import '../../ui/componentes/selector_opciones_hoja_campo.dart';
import '../../ui/paleta_campo.dart';
import '../../ui/tipografia_campo.dart';
import '../../ui/tokens_campo.dart';
import '../domain/soporte.dart';
import 'capturas_ticket.dart';

/// Los textos de los tickets de soporte, en un solo lugar.
abstract final class TextosSoporte {
  static String categoria(AppLocalizations t, CategoriaTicket c) => switch (c) {
    CategoriaTicket.reclamo => t.soporteCatReclamo,
    CategoriaTicket.queja => t.soporteCatQueja,
    CategoriaTicket.sugerencia => t.soporteCatSugerencia,
    CategoriaTicket.consulta => t.soporteCatConsulta,
    CategoriaTicket.problemaTecnico => t.soporteCatProblemaTecnico,
  };

  static String estado(AppLocalizations t, EstadoTicket e) => switch (e) {
    EstadoTicket.abierto => t.soporteEstadoAbierto,
    EstadoTicket.enAtencion => t.soporteEstadoEnAtencion,
    EstadoTicket.respondido => t.soporteEstadoRespondido,
    EstadoTicket.cerrado => t.soporteEstadoCerrado,
  };

  static String app(AppLocalizations t, String app) =>
      app == 'operador' ? t.soporteAppOperador : t.soporteAppCliente;

  /// Qué decirle a la persona de un fallo en línea: sin red, el tope de
  /// tickets (`429`) o el mensaje en español del servidor.
  static String falla(AppLocalizations t, FallaMarketplace falla) =>
      switch (falla) {
        SinConexion() => t.soporteErrorSinRed,
        OperacionRechazada(codigo: 429) => t.soporteErrorLimite,
        OperacionRechazada(:final mensaje) when mensaje.trim().isNotEmpty =>
          mensaje,
        _ => t.soporteErrorGeneral,
      };

  static String fallo(AppLocalizations t, FalloCaptura f, int maximo) =>
      switch (f) {
        FalloCaptura.muyPesada => t.soporteFalloMuyPesada,
        FalloCaptura.sinPermiso => t.soporteFalloSinPermiso,
        FalloCaptura.sinCamara => t.soporteFalloSinCamara,
        FalloCaptura.llenas => t.soporteFalloLlenas(maximo),
        FalloCaptura.otro => t.soporteFalloOtro,
      };
}

/// El estado del ticket: ícono y texto, no solo color.
class ChipEstadoTicket extends StatelessWidget {
  const ChipEstadoTicket(this.estado, {super.key});

  final EstadoTicket estado;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final (tono, icono) = switch (estado) {
      EstadoTicket.abierto => (TonoEstado.info, Icons.schedule_rounded),
      EstadoTicket.enAtencion => (TonoEstado.info, Icons.support_agent_rounded),
      EstadoTicket.respondido => (
        TonoEstado.alerta,
        Icons.mark_chat_unread_outlined,
      ),
      EstadoTicket.cerrado => (
        TonoEstado.neutro,
        Icons.check_circle_outline_rounded,
      ),
    };
    return ChipEstadoMarketplace(
      etiqueta: TextosSoporte.estado(t, estado),
      tono: tono,
      icono: icono,
    );
  }
}

/// La imagen de una captura del servidor: se pide con la sesión (el archivo
/// es privado) y no se guarda en el dispositivo.
class CapturaRemota extends StatefulWidget {
  const CapturaRemota({
    required this.ruta,
    required this.descripcion,
    this.lado = 72,
    this.ajuste = BoxFit.cover,
    super.key,
  });

  final String ruta;
  final String descripcion;
  final double? lado;
  final BoxFit ajuste;

  @override
  State<CapturaRemota> createState() => _CapturaRemotaState();
}

class _CapturaRemotaState extends State<CapturaRemota> {
  late Future<Uint8List> _bytes;

  @override
  void initState() {
    super.initState();
    _bytes = context.read<SoporteRepositorio>().captura(widget.ruta);
  }

  @override
  Widget build(BuildContext context) {
    final paleta = context.paleta;
    final t = AppLocalizations.of(context);
    return FutureBuilder<Uint8List>(
      future: _bytes,
      builder: (context, snapshot) {
        final Widget contenido;
        if (snapshot.hasData) {
          contenido = Image.memory(
            snapshot.data!,
            fit: widget.ajuste,
            gaplessPlayback: true,
            semanticLabel: widget.descripcion,
            errorBuilder: (_, _, _) => _hueco(paleta, t),
          );
        } else if (snapshot.hasError) {
          contenido = _hueco(paleta, t);
        } else {
          contenido = ColoredBox(color: paleta.superficie2);
        }
        return SizedBox.square(dimension: widget.lado, child: contenido);
      },
    );
  }

  Widget _hueco(PaletaCampo paleta, AppLocalizations t) => ColoredBox(
    color: paleta.superficie2,
    child: Tooltip(
      message: t.soporteCapturaNoCarga,
      child: Icon(Icons.broken_image_outlined, color: paleta.textoSecundario),
    ),
  );
}

/// Las capturas que se van a enviar: miniaturas con «Quitar» y el botón
/// «Agregar captura» (cámara o galería, con el selector común). Muestra por
/// qué falló la última captura y no deja pasar del máximo del servidor.
class SelectorDeCapturas extends StatelessWidget {
  const SelectorDeCapturas({
    required this.capturas,
    required this.alAgregar,
    required this.alQuitar,
    this.deshabilitado = false,
    super.key,
  });

  final CapturasPendientes capturas;
  final ValueChanged<OrigenFoto> alAgregar;
  final ValueChanged<int> alQuitar;
  final bool deshabilitado;

  Future<void> _elegir(BuildContext context) async {
    final t = AppLocalizations.of(context);
    final origen = await mostrarSelectorOpcionesCampo<OrigenFoto>(
      context: context,
      titulo: t.soporteAgregarCaptura,
      opciones: [
        OpcionHojaCampo(
          valor: OrigenFoto.camara,
          texto: t.soporteCapturaCamara,
          icono: Icons.photo_camera_outlined,
        ),
        OpcionHojaCampo(
          valor: OrigenFoto.galeria,
          texto: t.soporteCapturaGaleria,
          icono: Icons.photo_library_outlined,
        ),
      ],
    );
    if (origen != null) alAgregar(origen);
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final paleta = context.paleta;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (capturas.imagenes.isNotEmpty) ...[
          Wrap(
            spacing: EspaciadoCampo.s,
            runSpacing: EspaciadoCampo.s,
            children: [
              for (var i = 0; i < capturas.imagenes.length; i++)
                _Miniatura(
                  bytes: capturas.imagenes[i],
                  numero: i + 1,
                  alQuitar: deshabilitado ? null : () => alQuitar(i),
                ),
            ],
          ),
          const SizedBox(height: EspaciadoCampo.m),
        ],
        Align(
          alignment: AlignmentDirectional.centerStart,
          child: BotonSecundarioCampo(
            key: const Key('soporte-agregar-captura'),
            texto: t.soporteAgregarCaptura,
            icono: Icons.add_photo_alternate_outlined,
            onPressed: deshabilitado || capturas.llenas
                ? null
                : () => _elegir(context),
          ),
        ),
        if (capturas.fallo != null) ...[
          const SizedBox(height: EspaciadoCampo.s),
          Semantics(
            liveRegion: true,
            child: Text(
              TextosSoporte.fallo(t, capturas.fallo!, capturas.limites.maximo),
              key: const Key('soporte-fallo-captura'),
              style: TipografiaCampo.ayuda.copyWith(color: paleta.error),
            ),
          ),
        ],
      ],
    );
  }
}

class _Miniatura extends StatelessWidget {
  const _Miniatura({
    required this.bytes,
    required this.numero,
    required this.alQuitar,
  });

  final Uint8List bytes;
  final int numero;
  final VoidCallback? alQuitar;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final paleta = context.paleta;
    const lado = 72.0;
    return SizedBox(
      width: lado + EspaciadoCampo.m,
      height: lado + EspaciadoCampo.m,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Positioned(
            left: 0,
            bottom: 0,
            child: ClipRRect(
              borderRadius: BorderRadius.circular(RadioCampo.cuadro),
              child: SizedBox.square(
                dimension: lado,
                child: Image.memory(
                  bytes,
                  fit: BoxFit.cover,
                  gaplessPlayback: true,
                  semanticLabel: t.soporteCapturaNumero(numero),
                  errorBuilder: (_, _, _) =>
                      ColoredBox(color: paleta.superficie2),
                ),
              ),
            ),
          ),
          Positioned(
            right: 0,
            top: 0,
            child: Semantics(
              button: true,
              label: t.soporteQuitarCaptura(numero),
              excludeSemantics: true,
              onTap: alQuitar,
              child: GestureDetector(
                key: Key('soporte-quitar-captura-$numero'),
                behavior: HitTestBehavior.opaque,
                onTap: alQuitar,
                child: SizedBox.square(
                  dimension: ObjetivoTactilCampo.minimo,
                  child: Align(
                    alignment: Alignment.topRight,
                    child: Container(
                      width: 28,
                      height: 28,
                      decoration: BoxDecoration(
                        color: paleta.superficie,
                        shape: BoxShape.circle,
                        border: Border.all(color: paleta.bordeFuerte),
                      ),
                      child: Icon(
                        Icons.close_rounded,
                        size: 18,
                        color: paleta.texto,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
