import 'package:flutter/material.dart';

import 'package:agroya/nucleo/auth/presentation/pagina_acceso.dart';
import 'package:agroya/nucleo/ui/componentes/encabezado_de_marca.dart';

/// Marco del ingreso y del registro del operador: la misma página de acceso
/// del cliente (`PaginaAcceso`) con la marca «Operador».
///
/// Con [desplazable] el contenido se desplaza bajo la marca; sin él, el
/// [child] trae su propio desplazamiento (el registro, con barra fija).
class LienzoAccesoOperador extends StatelessWidget {
  const LienzoAccesoOperador({
    required this.child,
    this.accion,
    this.conVolver = false,
    this.desplazable = true,
    this.foto,
    super.key,
  });

  final Widget child;
  final Widget? accion;

  /// Flecha para volver en la barra superior (el nombre del registro).
  final bool conVolver;
  final bool desplazable;

  /// Foto de la cabecera de los pasos por celular (`PaginaAcceso.foto`).
  final String? foto;

  /// Ancho máximo del formulario.
  static const double anchoFormulario = PaginaAcceso.anchoFormulario;

  @override
  Widget build(BuildContext context) => PaginaAcceso(
    rol: RolApp.operador,
    accion: accion,
    conVolver: conVolver,
    desplazable: desplazable,
    foto: foto,
    child: child,
  );
}
