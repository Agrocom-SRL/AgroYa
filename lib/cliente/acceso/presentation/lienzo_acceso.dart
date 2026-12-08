import 'package:flutter/material.dart';

import '../../../nucleo/auth/presentation/pagina_acceso.dart';
import '../../../nucleo/ui/componentes/encabezado_de_marca.dart';

/// Marco del ingreso y del registro del cliente: la página de acceso común
/// (`PaginaAcceso`) con la marca «Cliente».
class LienzoAcceso extends StatelessWidget {
  const LienzoAcceso({required this.child, this.accion, super.key});

  final Widget child;
  final Widget? accion;

  /// Ancho máximo del formulario.
  static const double anchoFormulario = PaginaAcceso.anchoFormulario;

  @override
  Widget build(BuildContext context) =>
      PaginaAcceso(rol: RolApp.cliente, accion: accion, child: child);
}
