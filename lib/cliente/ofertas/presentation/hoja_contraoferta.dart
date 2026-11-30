import 'package:decimal/decimal.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../l10n/app_localizations.dart';
import '../../../nucleo/marketplace/precio/justificacion_precio.dart';
import '../../../nucleo/marketplace/ui/campo_formulario_marketplace.dart';
import '../../../nucleo/marketplace/ui/marketplace_ui.dart';
import '../../../nucleo/ui/componentes/componentes_campo.dart';
import '../../../nucleo/ui/paleta_campo.dart';
import '../../../nucleo/ui/tipografia_campo.dart';
import '../../../nucleo/ui/tokens_campo.dart';

/// Lo que el cliente decidió en la hoja: el precio por hectárea de su
/// contraoferta y el mensaje opcional con que lo explica (viaja como
/// `justificacion_precio`). Con [aceptar] eligió aceptar la oferta vigente
/// del piloto tal cual (quien abrió la hoja sigue el camino de aceptar, con
/// su confirmación). El total no forma parte: lo calcula el servidor.
typedef ContraofertaEscrita = ({Decimal precio, String? mensaje, bool aceptar});

/// Abre la hoja «Contraofertar» (handoff 1j). [ronda] es la que tendría la
/// respuesta (la oferta vigente más uno: el servidor numera las ofertas por
/// posición). Devuelve `null` si se cierra sin enviar.
Future<ContraofertaEscrita?> mostrarHojaContraoferta(
  BuildContext context, {
  required String alias,
  required int ronda,
  required Decimal suOferta,
  required Decimal tuPrecioInicial,
  required Decimal hectareas,
}) => mostrarHojaInferiorCampo<ContraofertaEscrita>(
  context: context,
  builder: (_) => HojaContraoferta(
    alias: alias,
    ronda: ronda,
    suOferta: suOferta,
    tuPrecioInicial: tuPrecioInicial,
    hectareas: hectareas,
  ),
);

/// Contenido de la hoja, con el mismo lenguaje que la negociación del
/// piloto: la oferta vigente del piloto en su tarjeta ámbar tenue
/// (`TarjetaPrecioContraparteCampo`) con tu precio inicial como referencia,
/// el selector −/+ de a Bs 1 (solo la cifra; «Bs por hectárea» debajo), el
/// total en vivo en la tarjeta clara (`TarjetaTotalCampo.liviana`), el
/// mensaje opcional y una sola acción principal: «Contraofertar Bs X/ha»
/// (con «Aceptar Bs Y/ha» como secundaria en verde) o, si dejaste su mismo
/// precio, «Aceptar Bs Y/ha».
class HojaContraoferta extends StatefulWidget {
  const HojaContraoferta({
    required this.alias,
    required this.ronda,
    required this.suOferta,
    required this.tuPrecioInicial,
    required this.hectareas,
    super.key,
  });

  final String alias;
  final int ronda;
  final Decimal suOferta;
  final Decimal tuPrecioInicial;
  final Decimal hectareas;

  /// Precio de partida del selector: el punto medio entre las dos
  /// referencias, redondeado hacia abajo a Bs entero (nunca menos de 1). Es
  /// solo un punto de partida; el cliente lo mueve.
  static Decimal precioInicial(Decimal suOferta, Decimal tuPrecio) {
    final medio = ((suOferta + tuPrecio) / Decimal.fromInt(2))
        .toDecimal(scaleOnInfinitePrecision: 2)
        .floor();
    return medio < Decimal.one ? Decimal.one : medio;
  }

  @override
  State<HojaContraoferta> createState() => _HojaContraofertaState();
}

class _HojaContraofertaState extends State<HojaContraoferta> {
  late Decimal _precio = HojaContraoferta.precioInicial(
    widget.suOferta,
    widget.tuPrecioInicial,
  );
  final _mensaje = TextEditingController();

  @override
  void dispose() {
    _mensaje.dispose();
    super.dispose();
  }

  void _cerrar({required bool aceptar}) => Navigator.of(context).pop((
    precio: aceptar ? widget.suOferta : _precio,
    mensaje: aceptar ? null : JustificacionPrecio.normalizar(_mensaje.text),
    aceptar: aceptar,
  ));

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final paleta = context.paleta;
    final total = widget.hectareas * _precio;
    final suPrecio = FormatoMarketplace.bsNumero(widget.suOferta);
    final mismoPrecio = _precio == widget.suOferta;
    final aceptarTexto = l10n.contraofertaAceptarPrecio(suPrecio);
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Semantics(
            header: true,
            child: Text(
              l10n.contraofertaTitulo(widget.alias),
              style: TipografiaCampo.tituloBloque.copyWith(color: paleta.texto),
            ),
          ),
          const SizedBox(height: EspaciadoCampo.xs),
          Text(
            l10n.contraofertaRonda(widget.ronda),
            style: TipografiaCampo.ayuda.copyWith(
              color: paleta.textoSecundario,
            ),
          ),
          const SizedBox(height: EspaciadoCampo.l),
          TarjetaPrecioContraparteCampo(
            key: const ValueKey('contraoferta-su-oferta'),
            titulo: l10n.contraofertaSuOferta,
            icono: Icons.flight_rounded,
            moneda: 'Bs',
            cifra: suPrecio,
            unidad: '/ha',
            detalle: l10n.contraofertaTuPrecioReferencia(
              FormatoMarketplace.bsNumero(widget.tuPrecioInicial),
            ),
          ),
          const SizedBox(height: EspaciadoCampo.l),
          // La caja con el borde en el acento marca el valor que se envía.
          Container(
            padding: const EdgeInsets.all(EspaciadoCampo.m),
            decoration: BoxDecoration(
              color: paleta.superficie,
              borderRadius: BorderRadius.circular(RadioCampo.tarjetaCompacta),
              border: Border.all(color: paleta.acento, width: 1.5),
            ),
            child: SelectorCantidadCampo(
              key: const ValueKey('contraoferta-selector'),
              valor: _precio,
              minimo: Decimal.one,
              etiqueta: l10n.contraofertaEtiquetaSelector,
              etiquetaMenos: l10n.contraofertaBajar,
              etiquetaMas: l10n.contraofertaSubir,
              unidad: l10n.contraofertaUnidad,
              formato: FormatoMarketplace.bsNumero,
              lado: SelectorCantidadCampo.ladoPrecio,
              estiloValor: TipografiaCampo.cifraHeroe,
              expandido: true,
              onCambio: (v) => setState(() => _precio = v),
            ),
          ),
          if (mismoPrecio) ...[
            const SizedBox(height: EspaciadoCampo.s),
            Text(
              l10n.contraofertaMismoPrecio,
              key: const ValueKey('contraoferta-ayuda-precio'),
              textAlign: TextAlign.center,
              style: TipografiaCampo.ayuda.copyWith(
                color: paleta.textoSecundario,
              ),
            ),
          ],
          const SizedBox(height: EspaciadoCampo.m),
          Semantics(
            container: true,
            liveRegion: true,
            child: TarjetaTotalCampo(
              key: const ValueKey('contraoferta-total'),
              liviana: true,
              titulo: l10n.contraofertaTotalTitulo,
              moneda: 'Bs',
              cifra: FormatoMarketplace.bsNumero(total),
              detalle: l10n.contraofertaTotalDetalle(
                FormatoMarketplace.hectareas(widget.hectareas),
                FormatoMarketplace.bsNumero(_precio),
              ),
              nota: l10n.negociacionNotaTotal,
            ),
          ),
          const SizedBox(height: EspaciadoCampo.l),
          CampoFormularioMarketplace(
            key: const ValueKey('contraoferta-mensaje'),
            etiqueta: l10n.contraofertaMensaje,
            opcional: true,
            controller: _mensaje,
            ayuda: l10n.contraofertaMensajeAyuda,
            minLines: 1,
            maxLines: 3,
            textCapitalization: TextCapitalization.sentences,
            inputFormatters: [
              FilteringTextInputFormatter.deny(RegExp(r'[\r\n]')),
              LengthLimitingTextInputFormatter(JustificacionPrecio.maximo),
            ],
          ),
          const SizedBox(height: EspaciadoCampo.xl),
          if (mismoPrecio)
            BotonPrimarioCampo(
              key: const ValueKey('contraoferta-aceptar'),
              texto: aceptarTexto,
              anchoCompleto: true,
              onPressed: () => _cerrar(aceptar: true),
            )
          else ...[
            BotonSecundarioCampo(
              key: const ValueKey('contraoferta-aceptar'),
              texto: aceptarTexto,
              anchoCompleto: true,
              onPressed: () => _cerrar(aceptar: true),
            ),
            const SizedBox(height: EspaciadoCampo.s),
            BotonPrimarioCampo(
              key: const ValueKey('contraoferta-enviar'),
              texto: l10n.contraofertaEnviarPrecio(
                FormatoMarketplace.bsNumero(_precio),
              ),
              anchoCompleto: true,
              onPressed: () => _cerrar(aceptar: false),
            ),
          ],
        ],
      ),
    );
  }
}
