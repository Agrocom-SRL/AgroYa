import 'package:flutter/material.dart';

import 'package:agroya/nucleo/marketplace/dominio/dominio.dart';
import 'package:agroya/operador/dron/presentation/dron_formulario_pantalla.dart';
import 'package:agroya/operador/dron/presentation/fotos_dron_pantalla.dart';

/// Solo un dron en revisión o rechazado se corrige: uno aprobado cambiaría lo
/// que el administrador revisó (el servidor rechaza el `PUT`). De los demás
/// se gestionan solo las fotos.
bool dronSeCorrige(Dron d) =>
    d.aprobacion == EstadoAprobacion.pendiente ||
    d.aprobacion == EstadoAprobacion.rechazado;

/// Abre la ficha de un dron de la cuenta: el formulario con sus fotos si se
/// corrige, o solo sus fotos si está aprobado o si la cuenta no es la titular
/// (la página lo explica). Termina al volver.
Future<void> abrirDron(BuildContext context, Dron dron) =>
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => dronSeCorrige(dron) && dron.fotosLeidas
            ? DronFormularioPantalla(dron: dron)
            : FotosDronPantalla(dron: dron),
      ),
    );
