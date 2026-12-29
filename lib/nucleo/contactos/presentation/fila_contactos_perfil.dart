import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../l10n/app_localizations.dart';
import '../../ui/componentes/componentes_campo.dart';
import '../domain/contactos_repositorio.dart';
import 'contactos_pantalla.dart';

/// «Contactos de referencia» en el Perfil de las dos apps. Sin
/// [ContactosRepositorio] en el árbol, la app no lo compuso y no se muestra.
class FilaContactosPerfil extends StatelessWidget {
  const FilaContactosPerfil({super.key});

  static bool disponible(BuildContext context) =>
      context.read<ContactosRepositorio?>() != null;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    return FilaAjusteCampo(
      clave: const Key('perfil-contactos'),
      icono: Icons.groups_outlined,
      titulo: t.contactosPerfilFila,
      detalle: t.contactosPerfilDetalle,
      alToque: () => Navigator.of(context).push(
        MaterialPageRoute<void>(builder: (_) => const ContactosPantalla()),
      ),
    );
  }
}
