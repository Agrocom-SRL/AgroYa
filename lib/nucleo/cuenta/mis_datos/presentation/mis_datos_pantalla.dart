import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:agroya/nucleo/configuracion_de_app.dart';
import 'package:agroya/nucleo/cuenta/mis_datos/domain/mis_datos_repositorio.dart';
import 'package:agroya/nucleo/cuenta/mis_datos/presentation/mis_datos_pagina.dart';

/// «Mis datos» de la cuenta, para las dos apps: abre siempre, aunque la
/// cuenta no esté aprobada. Lo que cambia entre ellas (la etiqueta de la
/// empresa) sale del rol de la [ConfiguracionDeApp] registrada.
class MisDatosPantalla extends StatelessWidget {
  const MisDatosPantalla({this.alCerrarSesion, super.key});

  /// Limpia la sesión si la persona elimina su cuenta desde «Mis datos».
  final VoidCallback? alCerrarSesion;

  @override
  Widget build(BuildContext context) {
    final repo = context.read<MisDatosRepositorio>();
    return MisDatosPagina(
      leer: repo.cargar,
      rol: context.read<ConfiguracionDeApp>().rol,
      guardarEmpresa: repo.guardarEmpresa,
      alCerrarSesion: alCerrarSesion,
    );
  }
}
