import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../../l10n/app_localizations.dart';
import '../../../marketplace/ui/campo_formulario_marketplace.dart';
import '../../../ui/componentes/componentes_campo.dart';
import '../../../ui/tokens_campo.dart';
import '../domain/datos_personales.dart';

/// Largo máximo de nombres y apellidos (sin contador a la vista).
const _largoNombre = 80;

/// Los datos que se editan (nombres, apellidos y documento), con sus
/// controladores. Lo comparten la edición única y la solicitud de cambio.
class ControlDatosEditables {
  ControlDatosEditables(DatosEditables inicial)
    : nombres = TextEditingController(text: inicial.nombres),
      apellidos = TextEditingController(text: inicial.apellidos),
      numero = TextEditingController(text: inicial.documento?.numero),
      tipo = inicial.documento?.tipo ?? TipoDocumentoIdentidad.ci;

  final TextEditingController nombres;
  final TextEditingController apellidos;
  final TextEditingController numero;
  TipoDocumentoIdentidad tipo;

  DocumentoIdentidad get documento =>
      DocumentoIdentidad(tipo: tipo, numero: numero.text.trim());

  void dispose() {
    nombres.dispose();
    apellidos.dispose();
    numero.dispose();
  }
}

/// Qué dato se pide cambiar en una solicitud.
enum CampoEditable { nombres, apellidos, documento }

String etiquetaTipoDocumento(AppLocalizations t, TipoDocumentoIdentidad tipo) =>
    switch (tipo) {
      TipoDocumentoIdentidad.ci => t.datosPersonalesDocCi,
      TipoDocumentoIdentidad.pasaporte => t.datosPersonalesDocPasaporte,
      TipoDocumentoIdentidad.licenciaConducir => t.datosPersonalesDocLicencia,
    };

String textoDocumento(AppLocalizations t, DocumentoIdentidad? d) => d == null
    ? t.datosPersonalesSinDato
    : '${etiquetaTipoDocumento(t, d.tipo)} ${d.numero}';

/// Los campos de [campos] para [control], uno por fila.
List<Widget> camposDatosEditables({
  required BuildContext context,
  required ControlDatosEditables control,
  required bool habilitado,
  required ValueChanged<TipoDocumentoIdentidad> alCambiarTipo,
  Set<CampoEditable> campos = const {...CampoEditable.values},
}) {
  final t = AppLocalizations.of(context);
  const separacion = SizedBox(height: PaginaPerfilCampo.separacion);
  String? obligatorio(String? v, String mensaje) =>
      (v ?? '').trim().isEmpty ? mensaje : null;
  return [
    if (campos.contains(CampoEditable.nombres)) ...[
      CampoFormularioMarketplace(
        key: const Key('datos-campo-nombres'),
        estilo: EstiloCampo.limpio,
        icono: Icons.person_outline_rounded,
        etiqueta: t.datosPersonalesNombres,
        controller: control.nombres,
        enabled: habilitado,
        inputFormatters: [LengthLimitingTextInputFormatter(_largoNombre)],
        textCapitalization: TextCapitalization.words,
        textInputAction: TextInputAction.next,
        autofillHints: const [AutofillHints.givenName],
        validator: (v) => obligatorio(v, t.datosPersonalesNombresObligatorio),
      ),
      separacion,
    ],
    if (campos.contains(CampoEditable.apellidos)) ...[
      CampoFormularioMarketplace(
        key: const Key('datos-campo-apellidos'),
        estilo: EstiloCampo.limpio,
        icono: Icons.person_outline_rounded,
        etiqueta: t.datosPersonalesApellidos,
        controller: control.apellidos,
        enabled: habilitado,
        inputFormatters: [LengthLimitingTextInputFormatter(_largoNombre)],
        textCapitalization: TextCapitalization.words,
        textInputAction: TextInputAction.next,
        autofillHints: const [AutofillHints.familyName],
        validator: (v) => obligatorio(v, t.datosPersonalesApellidosObligatorio),
      ),
      separacion,
    ],
    if (campos.contains(CampoEditable.documento)) ...[
      Text(
        t.datosPersonalesTipoDocumento,
        style: EscalaPaginaCampo.secundario(context),
      ),
      const SizedBox(height: EspaciadoCampo.s),
      GrupoOpcionesCampo<TipoDocumentoIdentidad>.segmentado(
        key: const Key('datos-tipo-documento'),
        opciones: [
          for (final tipo in TipoDocumentoIdentidad.values)
            OpcionCampo(tipo, etiquetaTipoDocumento(t, tipo)),
        ],
        seleccionado: control.tipo,
        onSeleccionar: habilitado ? alCambiarTipo : (_) {},
      ),
      separacion,
      CampoFormularioMarketplace(
        key: const Key('datos-campo-numero'),
        estilo: EstiloCampo.limpio,
        icono: Icons.badge_outlined,
        etiqueta: t.datosPersonalesNumeroDocumento,
        controller: control.numero,
        enabled: habilitado,
        textInputAction: TextInputAction.done,
        validator: (v) => obligatorio(v, t.datosPersonalesNumeroObligatorio),
      ),
      separacion,
    ],
  ];
}
