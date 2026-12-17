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

/// Alto máximo de la foto a sangre de la confirmación.
const _altoFotoMaximo = 280.0;

/// Lado del círculo del check.
const _ladoCheck = 44.0;

/// Ancho máximo de lectura del cuerpo y del pie en tableta.
const _anchoMaximo = 560.0;

/// Confirmación de una solicitud publicada: la foto del dron a sangre bajo
/// la barra de estado, con las esquinas de abajo redondeadas como la banda
/// de las cabeceras; debajo, sobre el fondo claro, el check en green-100, el
/// título, qué pasa ahora y una tarjeta blanca con lo publicado y el total
/// estimado. La acción principal (ámbar) abre la solicitud; «Volver al
/// inicio» (verde) cierra el flujo. Regla 60/30/10: sin bloques verde
/// oscuro en el cuerpo.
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
    final s = solicitud;
    final titulo = [
      if (s.cultivo.trim().isNotEmpty) s.cultivo,
      s.lote.nombre,
    ].join(' · ');
    final altoFoto = (MediaQuery.sizeOf(context).height * 0.24).clamp(
      140.0,
      _altoFotoMaximo,
    );
    const forma = BorderRadius.vertical(
      bottom: Radius.circular(CabeceraVerdeCampo.radio),
    );
    Widget acotado(Widget hijo) => Center(
      heightFactor: 1,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: _anchoMaximo),
        child: hijo,
      ),
    );
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: BarrasSistemaCampo.sobreBanda(paleta.brillo),
      child: ColoredBox(
        key: const ValueKey('publicar-confirmacion'),
        color: paleta.fondo,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SizedBox(
              height: altoFoto,
              child: ClipRRect(
                borderRadius: forma,
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    ExcludeSemantics(
                      child: Image.asset(
                        ImagenesCampo.dronMontana,
                        fit: BoxFit.cover,
                        alignment: const Alignment(0.1, 0),
                      ),
                    ),
                    // Un velo suave arriba para leer la hora y la batería.
                    DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [
                            paleta.cabecera.withValues(alpha: 0.45),
                            paleta.cabecera.withValues(alpha: 0),
                          ],
                          stops: const [0, 0.4],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(
                  EspaciadoCampo.margenCliente,
                  EspaciadoCampo.l,
                  EspaciadoCampo.margenCliente,
                  EspaciadoCampo.l,
                ),
                child: acotado(
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      // El check junto al título: en un teléfono chico, lo
                      // publicado y su total quedan a la vista sin desplazar.
                      Row(
                        children: [
                          ExcludeSemantics(
                            child: Container(
                              width: _ladoCheck,
                              height: _ladoCheck,
                              decoration: BoxDecoration(
                                color: paleta.acentoContenedor,
                                shape: BoxShape.circle,
                              ),
                              child: Icon(
                                Icons.check_rounded,
                                size: 26,
                                color: paleta.sobreAcentoContenedor,
                              ),
                            ),
                          ),
                          const SizedBox(width: EspaciadoCampo.m),
                          Expanded(
                            child: Semantics(
                              header: true,
                              liveRegion: true,
                              child: Text(
                                l10n.publicarConfirmacionTitulo,
                                style: TipografiaCampo.tituloPagina.copyWith(
                                  color: paleta.texto,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: EspaciadoCampo.s),
                      Text(
                        l10n.publicarConfirmacionTexto,
                        style: TipografiaCampo.cuerpo.copyWith(
                          color: paleta.textoSecundario,
                        ),
                      ),
                      const SizedBox(height: EspaciadoCampo.m),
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
                    ],
                  ),
                ),
              ),
            ),
            SafeArea(
              top: false,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(
                  EspaciadoCampo.margenCliente,
                  EspaciadoCampo.s,
                  EspaciadoCampo.margenCliente,
                  EspaciadoCampo.l,
                ),
                child: acotado(
                  Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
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
                          foregroundColor: paleta.acentoTexto,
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
          ],
        ),
      ),
    );
  }
}

/// Lo publicado en una tarjeta blanca: la foto del cultivo, propiedad,
/// superficie, fecha y precio y, bajo un divisor, el total estimado en mono.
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
      child: Material(
        color: paleta.superficie,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(RadioCampo.cuadro),
          side: BorderSide(color: paleta.bordeTarjeta),
        ),
        child: Padding(
          padding: const EdgeInsets.all(EspaciadoCampo.l),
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
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          titulo,
                          style: TipografiaCampo.tituloSeccion.copyWith(
                            color: paleta.texto,
                          ),
                        ),
                        const SizedBox(height: EspaciadoCampo.xs),
                        Text(
                          detalle,
                          style: TipografiaCampo.metadato.copyWith(
                            color: paleta.textoSecundario,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: EspaciadoCampo.m),
              Divider(height: 1, thickness: 1, color: paleta.borde),
              const SizedBox(height: EspaciadoCampo.m),
              Text(
                estimado,
                key: const ValueKey('publicar-confirmacion-estimado'),
                style: TipografiaCampo.cifraMedia.copyWith(color: paleta.texto),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
