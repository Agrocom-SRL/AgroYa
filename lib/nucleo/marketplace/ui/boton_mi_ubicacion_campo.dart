import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';

import '../../../l10n/app_localizations.dart';
import '../../permisos/permiso_app.dart';
import '../../permisos/permisos_servicio.dart';
import '../../permisos/presentation/asegurar_permiso.dart';
import '../../permisos/ubicacion_puntual.dart';
import '../../ui/paleta_campo.dart';
import '../../ui/tokens_campo.dart';
import '../dominio/geo.dart';
import 'ambito_mapa_campo.dart';
import 'mapa_google_campo.dart';

/// Cómo está «Usar mi ubicación».
enum _EstadoMiUbicacion {
  /// Sin pedir: la mira vacía.
  listo,

  /// Pidiendo la posición: indicador de carga en el lugar del ícono.
  buscando,

  /// El mapa se centró en el dispositivo: la mira en el acento.
  ubicado,

  /// Sin permiso, con la ubicación apagada o sin lectura: la mira tachada.
  sinUbicacion,
}

/// Botón flotante «Usar mi ubicación» (como el de Google Maps, con los
/// tokens de AgroYa): un círculo de 48 en el cliente y 56 en el operador
/// ([visibleDe]; en el modo campo responde en 72 alrededor) en
/// `superficieElevada`, con el borde de tarjeta y la sombra de
/// `ElevacionCampo` nivel 2, y la mira (`my_location`) en el color del
/// texto. Va abajo a la derecha del mapa, alineado con los demás controles.
///
/// Al tocarlo pide el permiso en ese momento (`asegurarPermiso`: primero el
/// motivo, después el aviso del sistema; denegado para siempre lleva a los
/// ajustes), lee la posición ([UbicacionPuntual], precisión media, sirve la
/// aproximada) y centra el mapa del [AmbitoMapaCampo] en [zoom], donde se
/// dibuja el punto «estás aquí». Con la ubicación del teléfono apagada
/// ofrece abrir sus ajustes; sin lectura, avisa y el mapa sigue igual.
///
/// La posición se usa solo en el dispositivo: no se guarda, no se envía y no
/// llena ningún dato por su cuenta (centrar no marca nada; [alUbicar] la
/// entrega a la pantalla, que decide).
class BotonMiUbicacionCampo extends StatefulWidget {
  const BotonMiUbicacionCampo({
    this.lado = ObjetivoTactilCampo.minimo,
    this.zoom = 15,
    this.alUbicar,
    this.permisos,
    this.ubicacion,
    super.key,
  });

  /// Lado del área de toque: 48 en el cliente, 56 o 72 en el operador.
  final double lado;

  /// Lado visible del círculo para un área de toque de [lado]: hasta 56
  /// (guantes); más allá crece solo el área invisible alrededor.
  static double visibleDe(double lado) =>
      math.min(lado, ObjetivoTactilCampo.guantes);

  /// Zoom al centrar.
  final double zoom;

  /// La posición leída, ya centrada en el mapa.
  final ValueChanged<GeoPunto>? alUbicar;

  /// Por defecto, [PermisosServicio.instancia].
  final PermisosServicio? permisos;

  /// Por defecto, [UbicacionPuntual.instancia].
  final UbicacionPuntual? ubicacion;

  @override
  State<BotonMiUbicacionCampo> createState() => _BotonMiUbicacionCampoState();
}

class _BotonMiUbicacionCampoState extends State<BotonMiUbicacionCampo> {
  _EstadoMiUbicacion _estado = _EstadoMiUbicacion.listo;

  void _fijar(_EstadoMiUbicacion estado) {
    if (mounted) setState(() => _estado = estado);
  }

  Future<void> _usar() async {
    if (_estado == _EstadoMiUbicacion.buscando) return;
    final permisos = widget.permisos ?? PermisosServicio.instancia;
    final ubicacion = widget.ubicacion ?? UbicacionPuntual.instancia;
    final ambito = AmbitoMapaCampo.de(context);
    final l10n = AppLocalizations.of(context);
    final mensajes = ScaffoldMessenger.maybeOf(context);

    if (!await asegurarPermiso(
      context,
      PermisoApp.ubicacion,
      servicio: permisos,
    )) {
      // «Ahora no» deja el botón como estaba; un «no» del sistema lo tacha.
      final ahora = await permisos.estado(PermisoApp.ubicacion);
      _fijar(
        ahora == EstadoPermiso.denegadoParaSiempre ||
                ahora == EstadoPermiso.restringido
            ? _EstadoMiUbicacion.sinUbicacion
            : _EstadoMiUbicacion.listo,
      );
      return;
    }

    _fijar(_EstadoMiUbicacion.buscando);
    final lectura = await ubicacion.leer();
    if (!mounted) return;
    switch (lectura) {
      case UbicacionLeida(:final latitud, :final longitud):
        final punto = GeoPunto(latitud, longitud);
        _fijar(_EstadoMiUbicacion.ubicado);
        ambito?.mostrarMiUbicacion(punto);
        ambito?.irA(punto, widget.zoom);
        widget.alUbicar?.call(punto);
      case UbicacionServicioApagado():
        _fijar(_EstadoMiUbicacion.sinUbicacion);
        await avisarUbicacionApagada(
          context,
          abrirAjustes: ubicacion.abrirAjustesDeUbicacion,
        );
      case UbicacionSinLectura():
        _fijar(_EstadoMiUbicacion.sinUbicacion);
        mensajes?.showSnackBar(
          SnackBar(content: Text(l10n.permisosUbicacionNoDisponible)),
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    final paleta = context.paleta;
    final l10n = AppLocalizations.of(context);
    final buscando = _estado == _EstadoMiUbicacion.buscando;
    final icono = switch (_estado) {
      _EstadoMiUbicacion.listo => Icon(
        Icons.my_location_rounded,
        color: paleta.texto,
      ),
      _EstadoMiUbicacion.buscando => SizedBox.square(
        dimension: ControlFlotanteCampo.icono,
        child: CircularProgressIndicator(
          strokeWidth: 2.5,
          color: paleta.acentoTexto,
        ),
      ),
      _EstadoMiUbicacion.ubicado => Icon(
        Icons.my_location_rounded,
        color: paleta.acentoTexto,
      ),
      _EstadoMiUbicacion.sinUbicacion => Icon(
        Icons.location_disabled_rounded,
        color: paleta.textoSecundario,
      ),
    };
    return Semantics(
      liveRegion: true,
      value: switch (_estado) {
        _EstadoMiUbicacion.buscando => l10n.permisosMiUbicacionBuscando,
        _EstadoMiUbicacion.ubicado => l10n.permisosMiUbicacionCentrado,
        _ => null,
      },
      child: SizedBox.square(
        dimension: widget.lado,
        child: Stack(
          alignment: Alignment.center,
          children: [
            SizedBox.square(
              dimension: BotonMiUbicacionCampo.visibleDe(widget.lado),
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: paleta.superficieElevada,
                  shape: BoxShape.circle,
                  border: Border.all(color: paleta.bordeTarjeta),
                  boxShadow: ElevacionCampo.sombras(paleta, 2),
                ),
              ),
            ),
            IconButton(
              key: const ValueKey('mapa-mi-ubicacion'),
              tooltip: l10n.permisosMiUbicacion,
              iconSize: ControlFlotanteCampo.icono,
              style: IconButton.styleFrom(
                fixedSize: Size.square(widget.lado),
                minimumSize: Size.square(widget.lado),
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                padding: EdgeInsets.zero,
              ),
              onPressed: buscando ? null : _usar,
              icon: AnimatedSwitcher(
                duration: MovimientoCampo.duracion(
                  context,
                  MovimientoCampo.rapida,
                ),
                child: KeyedSubtree(key: ValueKey(_estado), child: icono),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Capa de `flutter_map` con el punto «estás aquí» (el mismo de
/// [PuntoMiUbicacionGoogle]): el [punto] dado o, si no hay, el que dejó
/// «Usar mi ubicación» en el [AmbitoMapaCampo]. Sin punto no pinta nada.
class CapaMiUbicacionCampo extends StatelessWidget {
  const CapaMiUbicacionCampo({this.punto, super.key});

  final GeoPunto? punto;

  @override
  Widget build(BuildContext context) {
    final fijo = punto;
    if (fijo != null) return _capa(context, fijo);
    final ambito = AmbitoMapaCampo.de(context);
    if (ambito == null) return const SizedBox.shrink();
    return ValueListenableBuilder<GeoPunto?>(
      valueListenable: ambito.miUbicacion,
      builder: (context, yo, _) =>
          yo == null ? const SizedBox.shrink() : _capa(context, yo),
    );
  }

  Widget _capa(BuildContext context, GeoPunto p) {
    final paleta = context.paleta;
    return CircleLayer(
      circles: [
        CircleMarker(
          point: LatLng(p.latitud, p.longitud),
          radius: PuntoMiUbicacionGoogle.radio,
          color: paleta.rellenoInfo,
          borderColor: paleta.superficie,
          borderStrokeWidth: PuntoMiUbicacionGoogle.anillo,
        ),
      ],
    );
  }
}
