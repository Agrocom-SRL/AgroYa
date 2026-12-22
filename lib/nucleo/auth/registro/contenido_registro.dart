import 'package:flutter/widgets.dart';

import 'package:agroya/l10n/app_localizations.dart';
import 'package:agroya/nucleo/auth/cuenta/domain/cuenta_seguridad.dart';

/// Los pasos que una app agrega después de crear la cuenta (en el operador,
/// el dron y sus fotos). La cuenta ya existe y la sesión está abierta;
/// [alTerminar] lleva a la app, también si la persona los deja para después.
typedef PasosTrasCrearCuenta =
    Widget Function(BuildContext context, VoidCallback alTerminar);

/// Lo que cambia el registro y la entrada de una app a otra (ADR 0060,
/// fase 1c). La pantalla, el estado y el orden de los pasos son los mismos
/// (`RegistroPantalla`); cada app declara el suyo en su `di/` y lo pasa por
/// `ConfiguracionDeApp`.
class ContenidoRegistro {
  const ContenidoRegistro({
    required this.app,
    required this.foto,
    required this.etiquetaEmpresa,
    this.pasosTrasCrearCuenta,
  });

  /// La app a la que se pide el código de verificación.
  final AppCuenta app;

  /// Foto de fondo del registro y la entrada.
  final String foto;

  /// Etiqueta del campo opcional de la empresa («Razón social (opcional)»
  /// en el cliente, «Empresa (opcional)» en el operador), ya traducida.
  final String Function(AppLocalizations l10n) etiquetaEmpresa;

  /// Pasos propios de la app tras crear la cuenta. Sin ellos, crear la
  /// cuenta lleva directo a la app.
  final PasosTrasCrearCuenta? pasosTrasCrearCuenta;
}
