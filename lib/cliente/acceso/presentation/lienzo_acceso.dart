import 'package:flutter/material.dart';

import '../../../nucleo/auth/presentation/pagina_acceso.dart';
import '../../../nucleo/ui/componentes/encabezado_de_marca.dart';

/// Marco del ingreso y del registro del cliente: la página de acceso común
/// (`PaginaAcceso`) con la marca «Cliente».
class LienzoAcceso extends StatelessWidget {
  const LienzoAcceso({
    required this.child,
    this.accion,
    this.conVolver = false,
    this.desplazable = true,
    this.foto,
    super.key,
  });

  final Widget child;
  final Widget? accion;

  /// Flecha para volver en la barra superior (el registro).
  final bool conVolver;

  /// Sin él, el [child] trae su propio desplazamiento (el registro, con barra
  /// fija).
  final bool desplazable;

  /// Foto de la cabecera de los pasos por celular (`PaginaAcceso.foto`).
  final String? foto;

  /// Ancho máximo del formulario.
  static const double anchoFormulario = PaginaAcceso.anchoFormulario;

  @override
  Widget build(BuildContext context) => PaginaAcceso(
    rol: RolApp.cliente,
    accion: accion,
    conVolver: conVolver,
    desplazable: desplazable,
    foto: foto,
    child: child,
  );
}
