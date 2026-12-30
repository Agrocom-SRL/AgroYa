import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:agroya/l10n/app_localizations.dart';
import 'package:agroya/nucleo/ui/componentes/componentes_campo.dart';
import 'package:agroya/nucleo/ui/paleta_campo.dart';
import 'package:agroya/nucleo/ui/tipografia_campo.dart';
import 'package:agroya/nucleo/ui/tokens_campo.dart';
import 'package:agroya/nucleo/marketplace/precio/presentation/campo_justificacion_precio.dart';
import 'package:agroya/nucleo/marketplace/ui/formato_marketplace.dart';
import 'package:agroya/operador/negociacion/domain/negociacion.dart';
import 'package:agroya/operador/negociacion/presentation/cifras_negociacion.dart';
import 'package:agroya/operador/negociacion/presentation/dron_de_trabajo.dart';

/// Abre la hoja para aceptar el precio del cliente tal cual: el precio y el
/// total a la vista, la nota opcional «¿Por qué este precio?» (se envía como
/// `justificacion_precio`) y la acción de enviar. Devuelve la nota escrita
/// (vacía si no hay) o `null` si la persona cerró la hoja sin enviar.
Future<String?> pedirNotaAlAceptar(
  BuildContext context, {
  required SolicitudAbierta solicitud,
  required DronDeTrabajoCubit drones,
}) => mostrarHojaInferiorCampo<String>(
  context: context,
  builder: (_) => BlocProvider.value(
    value: drones,
    child: _HojaAceptar(solicitud: solicitud),
  ),
);

class _HojaAceptar extends StatefulWidget {
  const _HojaAceptar({required this.solicitud});

  final SolicitudAbierta solicitud;

  @override
  State<_HojaAceptar> createState() => _HojaAceptarState();
}

class _HojaAceptarState extends State<_HojaAceptar> {
  final _nota = TextEditingController();

  @override
  void dispose() {
    _nota.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final paleta = context.paleta;
    final s = widget.solicitud;
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Semantics(
            header: true,
            child: Text(
              l10n.proveedorNegociacionAceptarPrecio(
                CifrasNegociacion.bsHa(s.precioHaPropuesto),
              ),
              style: TipografiaCampo.tituloPagina.copyWith(color: paleta.texto),
            ),
          ),
          const SizedBox(height: EspaciadoCampo.xs),
          Text(
            l10n.proveedorNegociacionPrecioClienteDetalle(
              CifrasNegociacion.bs(s.montoPropuesto),
              FormatoMarketplace.hectareas(s.hectareas),
            ),
            style: EscalaPaginaCampo.secundario(context),
          ),
          const SizedBox(height: EspaciadoCampo.l),
          const FilaDronDeTrabajo(separacion: EspaciadoCampo.l),
          CampoJustificacionPrecio(controller: _nota),
          const SizedBox(height: EspaciadoCampo.l),
          BotonPrimarioCampo(
            key: const ValueKey('hoja-aceptar-enviar'),
            texto: l10n.operadorDetalleEnviarOferta,
            anchoCompleto: true,
            onPressed: () => Navigator.of(context).pop(_nota.text),
          ),
        ],
      ),
    );
  }
}
