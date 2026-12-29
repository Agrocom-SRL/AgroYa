import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../../l10n/app_localizations.dart';
import '../../../marketplace/ui/campo_formulario_marketplace.dart';
import 'paso_celular_vista.dart';

/// El tipo del otro contacto: el que no recibió el código. Con el acceso solo
/// por correo (ADR 0053) es siempre el celular.
DestinoAcceso otroDestinoDe(DestinoAcceso destino) =>
    destino == DestinoAcceso.celular
    ? DestinoAcceso.correo
    : DestinoAcceso.celular;

/// Normaliza el otro contacto del registro: vacío → `null`; con texto, igual
/// que el campo principal del acceso. Si la forma no es válida también
/// devuelve `null`: antes se revisa con [errorOtroContacto]. El celular se
/// escribe sin `+591`.
String? normalizarOtroContacto(DestinoAcceso tipo, String crudo) {
  if (crudo.trim().isEmpty) return null;
  return tipo == DestinoAcceso.correo
      ? normalizarCorreoAcceso(crudo)
      : normalizarCelularRegistro(crudo);
}

/// Error del otro contacto, o `null` si es válido. Es obligatorio (ADR 0053):
/// vacío también es un error. Solo revisa la forma: la regla final la da el
/// servidor.
String? errorOtroContacto(
  AppLocalizations l10n,
  DestinoAcceso tipo,
  String crudo,
) {
  if (crudo.trim().isEmpty) {
    return tipo == DestinoAcceso.correo
        ? l10n.accesoCorreoVacio
        : l10n.registroCelularVacio;
  }
  if (normalizarOtroContacto(tipo, crudo) != null) return null;
  return tipo == DestinoAcceso.correo
      ? l10n.accesoCorreoNoValido
      : l10n.registroCelularNoValido;
}

/// Campo obligatorio del registro para el otro contacto: el celular, porque
/// el código llega al correo (ADR 0053). No se verifica: es el dato de
/// contacto. Compartido por las dos apps; no guarda nada.
class CampoOtroContacto extends StatelessWidget {
  const CampoOtroContacto({
    required this.tipo,
    required this.controller,
    this.error,
    this.enabled = true,
    this.onChanged,
    this.onFieldSubmitted,
    this.validator,
    this.textInputAction = TextInputAction.done,
    super.key,
  });

  /// «Siguiente» cuando hay otro campo debajo.
  final TextInputAction textInputAction;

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
      icono: correo ? Icons.mail_outline : Icons.phone_android_rounded,
      prefijo: correo ? null : l10n.registroCelularPrefijo,
      controller: controller,
      ayuda: correo
          ? l10n.registroOtroContactoAyuda
          : l10n.registroCelularContactoAyuda,
      keyboardType: correo ? TextInputType.emailAddress : TextInputType.phone,
      textInputAction: textInputAction,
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

/// Error de la cédula de identidad, o `null` si es válida: obligatoria y de 4
/// a 20 caracteres, con complemento y extensión opcionales (`1234567-1A LP`).
/// Solo revisa la forma: la regla final la da el servidor.
String? errorCedulaRegistro(AppLocalizations l10n, String crudo) {
  final v = crudo.trim();
  if (v.isEmpty) return l10n.registroCedulaVacia;
  if (v.length < 4 || v.length > 20) return l10n.registroCedulaNoValida;
  return null;
}

/// Campo de la cédula de identidad: el registro de las dos apps y el bloque
/// «Cédula y celular» de «Editar datos». No guarda nada.
class CampoCedulaRegistro extends StatelessWidget {
  const CampoCedulaRegistro({
    required this.controller,
    this.error,
    this.enabled = true,
    this.onChanged,
    this.onFieldSubmitted,
    this.validator,
    super.key,
  });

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
    return CampoFormularioMarketplace(
      etiqueta: l10n.registroCedulaEtiqueta,
      icono: Icons.badge_outlined,
      marcador: l10n.registroCedulaMarcador,
      controller: controller,
      keyboardType: TextInputType.text,
      textCapitalization: TextCapitalization.characters,
      textInputAction: TextInputAction.next,
      inputFormatters: [LengthLimitingTextInputFormatter(20)],
      enabled: enabled,
      onChanged: onChanged,
      onFieldSubmitted: onFieldSubmitted,
      validator: validator,
      errorServidor: error,
    );
  }
}
