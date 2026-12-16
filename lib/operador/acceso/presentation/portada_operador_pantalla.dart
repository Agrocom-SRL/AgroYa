import 'package:flutter/material.dart';

import 'package:agroya/nucleo/auth/presentation/portada_acceso_pantalla.dart';
import 'package:agroya/nucleo/ui/componentes/encabezado_de_marca.dart';
import 'package:agroya/nucleo/ui/imagenes_campo.dart';

/// Lo propio de la portada del operador: la foto de un dron fumigando, su
/// lema y «Soy operador y quiero registrarme». La pantalla es la compartida
/// ([PortadaAccesoPantalla], ADR 0047).
final contenidoPortadaOperador = ContenidoPortadaAcceso(
  rol: RolApp.operador,
  imagen: ImagenesCampo.portadaOperador,
  imagenAncha: ImagenesCampo.portadaOperadorAncha,
  lema: (l10n) => l10n.portadaOperadorLema,
  registrarse: (l10n) => l10n.proveedorAccesoSoyOperadorQuieroRegistrarme,
);

/// Portada de la app del operador, antes del ingreso.
class PortadaOperadorPantalla extends StatelessWidget {
  const PortadaOperadorPantalla({
    required this.alEntrar,
    this.alRegistrarse,
    super.key,
  });

  final VoidCallback alEntrar;

  /// Si es nulo (registro cerrado en este build) no se ofrece el alta.
  final VoidCallback? alRegistrarse;

  @override
  Widget build(BuildContext context) => PortadaAccesoPantalla(
    contenido: contenidoPortadaOperador,
    alEntrar: alEntrar,
    alRegistrarse: alRegistrarse,
  );
}
