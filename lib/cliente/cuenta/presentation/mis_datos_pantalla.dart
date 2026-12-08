import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../nucleo/cuenta/mis_datos/presentation/mis_datos_pagina.dart';
import '../domain/mis_datos_repositorio.dart';

/// «Mis datos» del cliente: abre siempre, aunque la cuenta no esté aprobada.
class MisDatosClientePantalla extends StatelessWidget {
  const MisDatosClientePantalla({super.key});

  @override
  Widget build(BuildContext context) =>
      MisDatosPagina(leer: context.read<MisDatosClienteRepositorio>().cargar);
}
