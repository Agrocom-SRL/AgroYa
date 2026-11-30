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
/// `justificacion_precio`). El total no forma parte: lo calcula el servidor.
typedef ContraofertaEscrita = ({Decimal precio, String? mensaje});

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

/// Contenido de la hoja: las dos referencias (su oferta y tu precio
/// inicial), el selector −/+ de a Bs 1, el total en vivo, el mensaje
/// opcional y «Enviar contraoferta».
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

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final paleta = context.paleta;
    final total = widget.hectareas * _precio;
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
          const SizedBox(height: EspaciadoCampo.xs - 2),
          Text(
            l10n.contraofertaRonda(widget.ronda),
            style: TipografiaCampo.cuerpoSecundario.copyWith(
              color: paleta.textoSecundario,
            ),
          ),
          const SizedBox(height: EspaciadoCampo.l),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: _Referencia(
                  clave: const ValueKey('contraoferta-su-oferta'),
                  etiqueta: l10n.contraofertaSuOferta,
                  valor: l10n.ofertasBsHa(
                    FormatoMarketplace.bsNumero(widget.suOferta),
                  ),
                ),
              ),
              const SizedBox(width: EspaciadoCampo.rejilla),
              Expanded(
                child: _Referencia(
                  clave: const ValueKey('contraoferta-tu-precio'),
                  etiqueta: l10n.contraofertaTuPrecioInicial,
                  valor: l10n.ofertasBsHa(
                    FormatoMarketplace.bsNumero(widget.tuPrecioInicial),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: EspaciadoCampo.l),
          // La caja con el borde en el acento marca el valor que se envía.
          Container(
            padding: const EdgeInsets.all(EspaciadoCampo.m),
            decoration: BoxDecoration(
              color: paleta.superficie,
              borderRadius: BorderRadius.circular(RadioCampo.tarjeta),
              border: Border.all(color: paleta.acento, width: 1.5),
            ),
            child: SelectorCantidadCampo(
              key: const ValueKey('contraoferta-selector'),
              valor: _precio,
              minimo: Decimal.one,
              etiqueta: l10n.contraofertaEtiquetaSelector,
              etiquetaMenos: l10n.contraofertaBajar,
              etiquetaMas: l10n.contraofertaSubir,
              unidad: l10n.contraofertaLeyenda,
              formato: FormatoMarketplace.bs,
              lado: SelectorCantidadCampo.ladoPrecio,
              estiloValor: TipografiaCampo.cifraHeroe,
              expandido: true,
              onCambio: (v) => setState(() => _precio = v),
            ),
          ),
          const SizedBox(height: EspaciadoCampo.l),
          Semantics(
            container: true,
            liveRegion: true,
            child: Wrap(
              key: const ValueKey('contraoferta-total'),
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: EspaciadoCampo.m,
              children: [
                Text(
                  l10n.contraofertaTotal(
                    FormatoMarketplace.hectareas(widget.hectareas),
                    FormatoMarketplace.bs(_precio),
                  ),
                  style: TipografiaCampo.cifraSecundaria.copyWith(
                    color: paleta.textoSecundario,
                  ),
                ),
                Text(
                  FormatoMarketplace.bs(total),
                  style: TipografiaCampo.cifraMedia.copyWith(
                    color: paleta.texto,
                  ),
                ),
              ],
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
          BotonPrimarioCampo(
            key: const ValueKey('contraoferta-enviar'),
            texto: l10n.ofertasEnviarContraoferta,
            anchoCompleto: true,
            onPressed: () => Navigator.of(context).pop((
              precio: _precio,
              mensaje: JustificacionPrecio.normalizar(_mensaje.text),
            )),
          ),
        ],
      ),
    );
  }
}

/// Casilla de referencia: «Su oferta / Bs 85/ha».
class _Referencia extends StatelessWidget {
  const _Referencia({
    required this.clave,
    required this.etiqueta,
    required this.valor,
  });

  final Key clave;
  final String etiqueta;
  final String valor;

  @override
  Widget build(BuildContext context) {
    final paleta = context.paleta;
    return Semantics(
      container: true,
      child: Container(
        key: clave,
        padding: const EdgeInsets.all(EspaciadoCampo.m),
        decoration: BoxDecoration(
          color: paleta.fondo,
          borderRadius: BorderRadius.circular(RadioCampo.campo),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              etiqueta,
              style: TipografiaCampo.minimo.copyWith(
                color: paleta.textoSecundario,
              ),
            ),
            Text(
              valor,
              style: TipografiaCampo.cifraMedia.copyWith(color: paleta.texto),
            ),
          ],
        ),
      ),
    );
  }
}
