import 'package:flutter/material.dart';

import 'package:agroya/nucleo/auth/presentation/pagina_acceso.dart';
import 'package:agroya/nucleo/ui/componentes/encabezado_de_marca.dart';

/// Marco del ingreso y del registro de las dos apps (ADR 0060, fase 1a): la
/// página de acceso común (`PaginaAcceso`) con la marca de [rol] («Cliente» u
/// «Operador»).
class LienzoAcceso extends StatelessWidget {
  const LienzoAcceso({
    required this.rol,
    required this.child,
    this.accion,
    this.conVolver = false,
    this.desplazable = true,
    this.foto,
    super.key,
  });

  /// La app que se muestra en la marca.
  final RolApp rol;

  final Widget child;
  final Widget? accion;

  /// Flecha para volver en la barra superior (el registro).
  final bool conVolver;

  /// Con él, el contenido se desplaza bajo la marca; sin él, el [child] trae
  /// su propio desplazamiento (el registro, con barra fija).
  final bool desplazable;

  /// Foto de la cabecera de los pasos por celular (`PaginaAcceso.foto`).
  final String? foto;

  /// Ancho máximo del formulario.
  static const double anchoFormulario = PaginaAcceso.anchoFormulario;

  @override
  Widget build(BuildContext context) => PaginaAcceso(
    rol: rol,
    accion: accion,
    conVolver: conVolver,
    desplazable: desplazable,
    foto: foto,
    child: child,
  );
}
