import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../nucleo/cuenta/mis_datos/presentation/mis_datos_pagina.dart';
import '../../../nucleo/ui/componentes/componentes_campo.dart';
import '../domain/mis_datos_repositorio.dart';

/// «Mis datos» del cliente: abre siempre, aunque la cuenta no esté aprobada.
class MisDatosClientePantalla extends StatelessWidget {
  const MisDatosClientePantalla({this.alCerrarSesion, super.key});

  /// Limpia la sesión si la persona elimina su cuenta desde «Mis datos».
  final VoidCallback? alCerrarSesion;

  @override
  Widget build(BuildContext context) {
    final repo = context.read<MisDatosClienteRepositorio>();
    return MisDatosPagina(
      leer: repo.cargar,
      rol: RolApp.cliente,
      guardarEmpresa: repo.guardarEmpresa,
      alCerrarSesion: alCerrarSesion,
    );
  }
}
