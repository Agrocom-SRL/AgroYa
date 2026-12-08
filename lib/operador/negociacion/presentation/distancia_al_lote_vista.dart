import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:agroya/l10n/app_localizations.dart';
import 'package:agroya/nucleo/ui/componentes/hoja_inferior_campo.dart';
import 'package:agroya/nucleo/ui/componentes/icono_burbuja_campo.dart';
import 'package:agroya/nucleo/ui/paleta_campo.dart';
import 'package:agroya/nucleo/ui/tipografia_campo.dart';
import 'package:agroya/nucleo/ui/tokens_campo.dart';
import 'package:agroya/nucleo/marketplace/dominio/geo.dart';
import 'package:agroya/nucleo/marketplace/ui/boton_principal_marketplace.dart';
import 'package:agroya/nucleo/marketplace/ui/formato_marketplace.dart';
import 'package:agroya/nucleo/ubicacion/domain/servicio_ubicacion.dart';
import 'package:agroya/operador/negociacion/presentation/distancia_cubit.dart';

/// «A 12,4 km del lote»: la distancia del operador al lote para decidir su
/// precio. Se calcula en el teléfono cuando la persona la pide; el permiso de
/// ubicación aparece en ese momento, con su explicación. Nada se guarda ni se
/// envía.
class DistanciaAlLoteVista extends StatelessWidget {
  const DistanciaAlLoteVista({
    required this.lote,
    required this.servicio,
    this.compacta = false,
    super.key,
  });

  /// El punto del lote (centro de su polígono); `null` si no hay.
  final GeoPunto? lote;
  final ServicioUbicacion servicio;

  /// Fila discreta para el detalle: ícono simple, texto de apoyo y la acción
  /// como texto, sin la casilla verde ni la ayuda de la pregunta.
  final bool compacta;

  @override
  Widget build(BuildContext context) => BlocProvider(
    create: (_) => DistanciaCubit(servicio),
    child: _Contenido(lote: lote, compacta: compacta),
  );
}

class _Contenido extends StatelessWidget {
  const _Contenido({required this.lote, required this.compacta});

  final GeoPunto? lote;
  final bool compacta;

  Future<bool> _explicar(BuildContext context) async =>
      await mostrarHojaInferiorCampo<bool>(
        context: context,
        builder: (_) => const _HojaDistancia(),
      ) ??
      false;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final paleta = context.paleta;
    final cubit = context.read<DistanciaCubit>();
    return BlocBuilder<DistanciaCubit, DistanciaEstado>(
      builder: (context, e) {
        final calculando = e.fase == FaseDistancia.calculando;
        final (String titulo, String? detalle) = switch (e.fase) {
          FaseDistancia.lista => (
            l10n.distanciaResultado(FormatoMarketplace.kilometros(e.km!)),
            l10n.distanciaResultadoAyuda,
          ),
          FaseDistancia.calculando => (l10n.distanciaCalculando, null),
          FaseDistancia.sinPermiso => (l10n.distanciaSinPermiso, null),
          FaseDistancia.denegadoParaSiempre => (
            l10n.distanciaDenegadoSiempre,
            null,
          ),
          FaseDistancia.servicioApagado => (
            l10n.distanciaServicioApagado,
            null,
          ),
          FaseDistancia.sinPosicion => (l10n.distanciaSinPosicion, null),
          FaseDistancia.sinLote => (l10n.distanciaSinLote, null),
          FaseDistancia.inicial => (
            l10n.distanciaPregunta,
            l10n.distanciaAyuda,
          ),
        };
        final hayAccion =
            e.fase != FaseDistancia.sinLote &&
            e.fase != FaseDistancia.denegadoParaSiempre;
        return Semantics(
          container: true,
          liveRegion: true,
          child: ConstrainedBox(
            constraints: const BoxConstraints(
              minHeight: ObjetivoTactilCampo.guantes,
            ),
            child: Row(
              key: const ValueKey('distancia-al-lote'),
              children: [
                // La casilla green-100 de las filas del catálogo: el mismo
                // ícono y tamaño que el resto de la página.
                if (compacta)
                  ExcludeSemantics(
                    child: Icon(
                      Icons.near_me_outlined,
                      size: 20,
                      color: paleta.textoSecundario,
                    ),
                  )
                else
                  IconoBurbujaCampo(
                    e.fase == FaseDistancia.lista
                        ? Icons.near_me_rounded
                        : Icons.near_me_outlined,
                  ),
                const SizedBox(width: EspaciadoCampo.m),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        titulo,
                        style: compacta
                            ? TipografiaCampo.cuerpoSecundario.copyWith(
                                color: paleta.textoSecundario,
                              )
                            : TipografiaCampo.etiquetaCampo.copyWith(
                                color: paleta.texto,
                              ),
                      ),
                      if (detalle != null &&
                          (!compacta || e.fase == FaseDistancia.lista))
                        Text(
                          detalle,
                          style: TipografiaCampo.ayuda.copyWith(
                            color: paleta.textoSecundario,
                          ),
                        ),
                    ],
                  ),
                ),
                if (calculando)
                  SizedBox(
                    width: 24,
                    height: 24,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: paleta.acento,
                    ),
                  )
                else if (hayAccion)
                  TextButton(
                    key: const ValueKey('distancia-calcular'),
                    style: TextButton.styleFrom(
                      minimumSize: const Size(
                        ObjetivoTactilCampo.guantes,
                        ObjetivoTactilCampo.guantes,
                      ),
                    ),
                    onPressed: () => cubit.calcular(
                      lote,
                      explicar: () => _explicar(context),
                    ),
                    child: Text(
                      e.fase == FaseDistancia.lista
                          ? l10n.distanciaActualizar
                          : l10n.distanciaVer,
                    ),
                  ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _HojaDistancia extends StatelessWidget {
  const _HojaDistancia();

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final texto = Theme.of(context).textTheme;
    final paleta = context.paleta;
    return SingleChildScrollView(
      padding: const EdgeInsets.all(EspaciadoCampo.xl),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Icon(Icons.near_me_outlined, size: 36, color: paleta.acentoTexto),
          const SizedBox(height: EspaciadoCampo.m),
          Semantics(
            header: true,
            child: Text(l10n.distanciaHojaTitulo, style: texto.titleLarge),
          ),
          const SizedBox(height: EspaciadoCampo.s),
          Text(l10n.distanciaHojaMotivo, style: texto.bodyLarge),
          const SizedBox(height: EspaciadoCampo.m),
          Text(
            l10n.distanciaHojaPrivacidad,
            style: texto.bodyMedium?.copyWith(color: paleta.textoSecundario),
          ),
          const SizedBox(height: EspaciadoCampo.xl),
          BotonPrincipalMarketplace(
            key: const ValueKey('distancia-continuar'),
            texto: l10n.distanciaHojaContinuar,
            alto: ObjetivoTactilCampo.guantes,
            onPressed: () => Navigator.of(context).pop(true),
          ),
          const SizedBox(height: EspaciadoCampo.s),
          TextButton(
            key: const ValueKey('distancia-ahora-no'),
            style: TextButton.styleFrom(
              minimumSize: const Size.fromHeight(ObjetivoTactilCampo.guantes),
            ),
            onPressed: () => Navigator.of(context).pop(false),
            child: Text(l10n.distanciaHojaAhoraNo),
          ),
        ],
      ),
    );
  }
}
