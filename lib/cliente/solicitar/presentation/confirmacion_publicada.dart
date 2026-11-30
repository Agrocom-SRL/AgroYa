import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../l10n/app_localizations.dart';
import '../../../nucleo/marketplace/ui/marketplace_ui.dart';
import '../../../nucleo/ui/componentes/componentes_campo.dart';
import '../../../nucleo/ui/imagenes_campo.dart';
import '../../../nucleo/ui/paleta_campo.dart';
import '../../../nucleo/ui/tipografia_campo.dart';
import '../../../nucleo/ui/tokens_campo.dart';
import '../../solicitudes/domain/solicitud.dart';

/// Alto de la foto a sangre de la confirmación (handoff 1h).
const _altoFoto = 480.0;

/// Confirmación de una solicitud publicada (diseño 1h): pantalla completa en
/// el verde profundo, con la foto del dron a sangre bajo la barra de estado
/// y fundida en el verde por un degradado; abajo, el check, el título, qué
/// pasa ahora y una tarjeta con lo publicado y el total estimado. La acción
/// principal abre la solicitud; «Volver al inicio» cierra el flujo.
///
/// Todo lo que muestra viene de la solicitud que devolvió el servidor: la
/// cifra es la estimación que guarda la solicitud, no un cálculo de la app.
class ConfirmacionPublicada extends StatelessWidget {
  const ConfirmacionPublicada({
    required this.solicitud,
    required this.alVerSolicitud,
    required this.alVolverAlInicio,
    super.key,
  });

  final Solicitud solicitud;
  final VoidCallback alVerSolicitud;
  final VoidCallback alVolverAlInicio;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final paleta = context.paleta;
    final fondo = paleta.cabecera;
    final s = solicitud;
    final titulo = [
      if (s.cultivo.trim().isNotEmpty) s.cultivo,
      s.lote.nombre,
    ].join(' · ');
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: ColoredBox(
        key: const ValueKey('publicar-confirmacion'),
        color: fondo,
        child: Stack(
          children: [
            Positioned(
              top: 0,
              left: 0,
              right: 0,
              height: _altoFoto,
              child: ExcludeSemantics(
                child: Image.asset(
                  ImagenesCampo.dronMontana,
                  fit: BoxFit.cover,
                  alignment: const Alignment(0.1, 0),
                ),
              ),
            ),
            Positioned(
              top: 0,
              left: 0,
              right: 0,
              height: _altoFoto + 1,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      fondo.withValues(alpha: 0.45),
                      fondo.withValues(alpha: 0),
                      fondo.withValues(alpha: 0),
                      fondo,
                    ],
                    stops: const [0, 0.22, 0.55, 1],
                  ),
                ),
              ),
            ),
            SafeArea(
              child: LayoutBuilder(
                builder: (context, limites) => SingleChildScrollView(
                  child: ConstrainedBox(
                    constraints: BoxConstraints(minHeight: limites.maxHeight),
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(
                        EspaciadoCampo.margenCliente,
                        EspaciadoCampo.xl,
                        EspaciadoCampo.margenCliente,
                        EspaciadoCampo.margenCliente,
                      ),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.end,
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Align(
                            alignment: Alignment.centerLeft,
                            child: ExcludeSemantics(
                              child: Container(
                                width: ObjetivoTactilCampo.campo,
                                height: ObjetivoTactilCampo.campo,
                                decoration: BoxDecoration(
                                  color: paleta.sobreCabecera,
                                  shape: BoxShape.circle,
                                ),
                                child: Icon(
                                  Icons.check_rounded,
                                  size: 40,
                                  color: fondo,
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(height: EspaciadoCampo.l + 2),
                          Semantics(
                            header: true,
                            liveRegion: true,
                            child: Text(
                              l10n.publicarConfirmacionTitulo,
                              style: TipografiaCampo.tituloConfirmacion
                                  .copyWith(color: paleta.sobreCabecera),
                            ),
                          ),
                          const SizedBox(height: EspaciadoCampo.l + 2),
                          Text(
                            l10n.publicarConfirmacionTexto,
                            style: Theme.of(context).textTheme.bodyLarge
                                ?.copyWith(
                                  color: paleta.sobreCabeceraSecundario,
                                ),
                          ),
                          const SizedBox(height: EspaciadoCampo.l + 2),
                          _TarjetaPublicada(
                            foto: ImagenesCampo.deCultivo(s.cultivo),
                            titulo: titulo,
                            detalle: l10n.publicarConfirmacionResumen(
                              FormatoMarketplace.hectareas(s.hectareas),
                              FormatoMarketplace.fechaCorta(s.ventanaDesde),
                              FormatoMarketplace.bs(s.precioHaPropuesto),
                            ),
                            estimado: l10n.publicarConfirmacionEstimado(
                              FormatoMarketplace.bs(s.totalEstimado),
                            ),
                          ),
                          const SizedBox(height: EspaciadoCampo.xl),
                          BotonPrimarioCampo(
                            key: const ValueKey('publicar-ver-solicitud'),
                            texto: l10n.publicarVerMiSolicitud,
                            anchoCompleto: true,
                            onPressed: alVerSolicitud,
                          ),
                          const SizedBox(height: EspaciadoCampo.s),
                          TextButton(
                            key: const ValueKey('publicar-volver-inicio'),
                            style: TextButton.styleFrom(
                              foregroundColor: paleta.sobreCabecera,
                              minimumSize: const Size.fromHeight(
                                ObjetivoTactilCampo.minimo,
                              ),
                              textStyle: TipografiaCampo.etiquetaCampo.copyWith(
                                fontSize: 15,
                              ),
                            ),
                            onPressed: alVolverAlInicio,
                            child: Text(l10n.publicarVolverAlInicio),
                          ),
                        ],
                      ),
                    ),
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

/// Lo publicado sobre el verde del acento (green-700): la foto del cultivo,
/// propiedad, superficie, fecha, precio y el total estimado.
class _TarjetaPublicada extends StatelessWidget {
  const _TarjetaPublicada({
    required this.foto,
    required this.titulo,
    required this.detalle,
    required this.estimado,
  });

  final String foto;
  final String titulo;
  final String detalle;
  final String estimado;

  static const _ladoFoto = 56.0;

  @override
  Widget build(BuildContext context) {
    final paleta = context.paleta;
    return MergeSemantics(
      child: Container(
        padding: const EdgeInsets.all(EspaciadoCampo.l),
        decoration: BoxDecoration(
          color: paleta.acento,
          borderRadius: BorderRadius.circular(RadioCampo.tarjetaCompacta),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                ExcludeSemantics(
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(RadioCampo.chip),
                    child: SizedBox.square(
                      dimension: _ladoFoto,
                      child: ImagenRedCampo(
                        referencia: foto,
                        ancho: _ladoFoto,
                        alto: _ladoFoto,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: EspaciadoCampo.m),
                Expanded(
                  child: Text(
                    titulo,
                    style: TipografiaCampo.tituloSeccion.copyWith(
                      color: paleta.sobreAcento,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: EspaciadoCampo.s - 2),
            Text(
              detalle,
              style: TipografiaCampo.cifraSecundaria.copyWith(
                color: paleta.acentoContenedor,
              ),
            ),
            const SizedBox(height: EspaciadoCampo.s + 2),
            Text(
              estimado,
              key: const ValueKey('publicar-confirmacion-estimado'),
              style: TipografiaCampo.cifraMedia.copyWith(
                color: paleta.sobreAcento,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
