import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../nucleo/cuenta/mis_datos/presentation/mis_datos_pagina.dart';
import '../domain/mis_datos_repositorio.dart';

/// «Mis datos» del operador: abre siempre, aunque la cuenta no esté aprobada.
class MisDatosProveedorPantalla extends StatelessWidget {
  const MisDatosProveedorPantalla({super.key});

  @override
  Widget build(BuildContext context) =>
      MisDatosPagina(leer: context.read<MisDatosProveedorRepositorio>().cargar);
}
