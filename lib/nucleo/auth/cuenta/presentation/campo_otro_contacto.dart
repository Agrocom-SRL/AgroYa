import 'package:flutter/material.dart';

import '../../../../l10n/app_localizations.dart';
import '../../../marketplace/ui/campo_formulario_marketplace.dart';
import 'paso_celular_vista.dart';

/// El tipo del contacto opcional: el que la persona no usó para entrar.
DestinoAcceso otroDestinoDe(DestinoAcceso destino) =>
    destino == DestinoAcceso.celular
    ? DestinoAcceso.correo
    : DestinoAcceso.celular;

/// Normaliza el contacto opcional del registro (ADR 0087): vacío → `null`
/// (no se envía); con texto, igual que el campo principal del acceso. Si la
/// forma no es válida también devuelve `null`: antes se revisa con
/// [errorOtroContacto]. El celular se escribe sin `+591`.
String? normalizarOtroContacto(DestinoAcceso tipo, String crudo) {
  if (crudo.trim().isEmpty) return null;
  return tipo == DestinoAcceso.correo
      ? normalizarCorreoAcceso(crudo)
      : normalizarCelularRegistro(crudo);
}

/// Error de forma del contacto opcional, o `null` si está vacío o es válido.
/// Solo revisa la forma: la regla final la da el servidor.
String? errorOtroContacto(
  AppLocalizations l10n,
  DestinoAcceso tipo,
  String crudo,
) {
  if (crudo.trim().isEmpty) return null;
  if (normalizarOtroContacto(tipo, crudo) != null) return null;
  return tipo == DestinoAcceso.correo
      ? l10n.accesoCorreoNoValido
      : l10n.registroCelularNoValido;
}

/// Campo opcional del registro para el otro contacto: el correo si la
/// persona entró con el celular, o el celular si entró con el correo. No se
/// verifica acá: se verifica después en «Recuperar tu cuenta». Compartido por
/// las dos apps; no guarda nada.
class CampoOtroContacto extends StatelessWidget {
  const CampoOtroContacto({
    required this.tipo,
    required this.controller,
    this.error,
    this.enabled = true,
    this.onChanged,
    this.onFieldSubmitted,
    this.validator,
    super.key,
  });

  /// Lo que se escribe en el campo (no por dónde entró la persona).
  final DestinoAcceso tipo;
  final TextEditingController controller;

  /// Texto ya traducido, bajo el campo.
  final String? error;
  final bool enabled;
  final ValueChanged<String>? onChanged;
  final ValueChanged<String>? onFieldSubmitted;
  final FormFieldValidator<String>? validator;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final correo = tipo == DestinoAcceso.correo;
    return CampoFormularioMarketplace(
      key: Key(correo ? 'registro-otro-correo' : 'registro-otro-celular'),
      etiqueta: correo
          ? l10n.accesoCorreoEtiqueta
          : l10n.registroCelularEtiqueta,
      opcional: true,
      icono: correo ? Icons.mail_outline : null,
      prefijo: correo ? null : l10n.registroCelularPrefijo,
      prefijoChip: !correo,
      controller: controller,
      ayuda: l10n.registroOtroContactoAyuda,
      keyboardType: correo ? TextInputType.emailAddress : TextInputType.phone,
      textInputAction: TextInputAction.done,
      autofillHints: [
        correo ? AutofillHints.email : AutofillHints.telephoneNumber,
      ],
      inputFormatters: correo ? null : const [FormatoCelularBolivia()],
      enabled: enabled,
      onChanged: onChanged,
      onFieldSubmitted: onFieldSubmitted,
      validator: validator,
      errorServidor: error,
    );
  }
}
