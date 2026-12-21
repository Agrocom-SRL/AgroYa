import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../ui/componentes/componentes_campo.dart';
import '../domain/mis_datos_repositorio.dart';
import 'mis_datos_pagina.dart';

/// «Mis datos» de la cuenta, para las dos apps: abre siempre, aunque la
/// cuenta no esté aprobada. [rol] decide lo que cambia entre ellas (la
/// etiqueta de la empresa).
class MisDatosPantalla extends StatelessWidget {
  const MisDatosPantalla({required this.rol, this.alCerrarSesion, super.key});

  final RolApp rol;

  /// Limpia la sesión si la persona elimina su cuenta desde «Mis datos».
  final VoidCallback? alCerrarSesion;

  @override
  Widget build(BuildContext context) {
    final repo = context.read<MisDatosRepositorio>();
    return MisDatosPagina(
      leer: repo.cargar,
      rol: rol,
      guardarEmpresa: repo.guardarEmpresa,
      alCerrarSesion: alCerrarSesion,
    );
  }
}
