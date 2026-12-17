import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../l10n/app_localizations.dart';
import '../../marketplace/ui/boton_principal_marketplace.dart';
import '../../ui/componentes/hoja_inferior_campo.dart';
import '../../ui/paleta_campo.dart';
import '../../ui/tokens_campo.dart';
import '../domain/permiso.dart';
import 'textos_permiso.dart';

/// Pide un permiso con su explicación previa (ADR 0026): primero la hoja con
/// el motivo y quién ve lo que se captura; solo si la persona continúa, el
/// aviso del sistema. La cámara no lleva hoja previa: va directo al aviso del
/// sistema (ADR 0055). Un permiso denegado para siempre abre la hoja con la
/// salida a los ajustes. «Ahora no» devuelve [ResultadoPermiso.pospuesto] sin
/// molestar al sistema. [motivo] reemplaza el motivo general cuando una app
/// lo pide para otra cosa (las notificaciones del cliente no son las del
/// operador).
Future<ResultadoPermiso> pedirPermisoConExplicacion(
  BuildContext context,
  GestorPermisos gestor,
  PermisoApp permiso, {
  bool soloCamara = false,
  String? motivo,
}) {
  return FlujoPermiso(gestor).ejecutar(
    permiso,
    explicar: (p) async =>
        await mostrarHojaInferiorCampo<bool>(
          context: context,
          builder: (_) => HojaExplicacionPermiso(permiso: p, motivo: motivo),
        ) ??
        false,
    avisarDenegado: (p, {required ajustes}) async =>
        await mostrarHojaInferiorCampo<bool>(
          context: context,
          builder: (_) => HojaPermisoDenegado(
            permiso: p,
            conAjustes: ajustes,
            soloCamara: soloCamara,
          ),
        ) ??
        false,
  );
}

/// La cámara se pide en el punto de uso, nunca al abrir la app, directo con
/// el aviso del sistema (ADR 0055). Devuelve
/// `true` si se puede abrir la cámara. Si la app no provee un
/// [GestorPermisos] (pruebas, demos mínimas), no interpone nada.
Future<bool> permitirCamaraConExplicacion(BuildContext context) async {
  final GestorPermisos gestor;
  try {
    gestor = context.read<GestorPermisos>();
  } on ProviderNotFoundException {
    return true;
  }
  final resultado = await pedirPermisoConExplicacion(
    context,
    gestor,
    PermisoApp.camara,
  );
  return resultado == ResultadoPermiso.concedido;
}

class HojaExplicacionPermiso extends StatelessWidget {
  const HojaExplicacionPermiso({required this.permiso, this.motivo, super.key});

  final PermisoApp permiso;

  /// Motivo propio de quien pide; sin él, el general del permiso.
  final String? motivo;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final texto = Theme.of(context).textTheme;
    final paleta = context.paleta;
    return Semantics(
      scopesRoute: true,
      explicitChildNodes: true,
      namesRoute: true,
      label: permiso.titulo(l10n),
      child: _ContenidoDesplazable(
        children: [
          ExcludeSemantics(
            child: Icon(permiso.icono, size: 36, color: paleta.acentoTexto),
          ),
          const SizedBox(height: EspaciadoCampo.m),
          Text(permiso.titulo(l10n), style: texto.titleLarge),
          const SizedBox(height: EspaciadoCampo.s),
          Text(motivo ?? permiso.motivo(l10n), style: texto.bodyLarge),
          const SizedBox(height: EspaciadoCampo.m),
          Text(
            permiso.quienLoVe(l10n),
            style: texto.bodyMedium?.copyWith(color: paleta.textoSecundario),
          ),
          const SizedBox(height: EspaciadoCampo.xl),
          BotonPrincipalMarketplace(
            key: const Key('permiso-continuar'),
            texto: l10n.permisosContinuar,
            alto: ObjetivoTactilCampo.guantes,
            onPressed: () => Navigator.of(context).pop(true),
          ),
          const SizedBox(height: EspaciadoCampo.s),
          TextButton(
            key: const Key('permiso-ahora-no'),
            style: TextButton.styleFrom(
              minimumSize: const Size.fromHeight(ObjetivoTactilCampo.guantes),
            ),
            onPressed: () => Navigator.of(context).pop(false),
            child: Text(l10n.permisosAhoraNo),
          ),
        ],
      ),
    );
  }
}

class HojaPermisoDenegado extends StatelessWidget {
  const HojaPermisoDenegado({
    required this.permiso,
    required this.conAjustes,
    this.soloCamara = false,
    super.key,
  });

  final PermisoApp permiso;

  /// La captura no tiene salida a la galería (la selfie): el mensaje no la
  /// ofrece.
  final bool soloCamara;

  /// Solo los ajustes del teléfono pueden cambiarlo.
  final bool conAjustes;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final texto = Theme.of(context).textTheme;
    final paleta = context.paleta;
    return Semantics(
      scopesRoute: true,
      explicitChildNodes: true,
      namesRoute: true,
      label: l10n.permisosDenegadoTitulo,
      child: _ContenidoDesplazable(
        children: [
          ExcludeSemantics(
            child: Icon(
              Icons.block_rounded,
              size: 36,
              color: paleta.textoSecundario,
            ),
          ),
          const SizedBox(height: EspaciadoCampo.m),
          Text(l10n.permisosDenegadoTitulo, style: texto.titleLarge),
          const SizedBox(height: EspaciadoCampo.s),
          Text(
            soloCamara && permiso == PermisoApp.camara
                ? l10n.documentosSelfieSinCamara
                : permiso.sinPermiso(l10n),
            style: texto.bodyLarge,
          ),
          const SizedBox(height: EspaciadoCampo.s),
          Text(
            conAjustes
                ? l10n.permisosDenegadoAjustes
                : l10n.permisosDenegadoReintento,
            style: texto.bodyMedium?.copyWith(color: paleta.textoSecundario),
          ),
          const SizedBox(height: EspaciadoCampo.xl),
          if (conAjustes)
            BotonPrincipalMarketplace(
              key: const Key('permiso-abrir-ajustes'),
              texto: l10n.permisosAbrirAjustes,
              icono: Icons.settings_outlined,
              alto: ObjetivoTactilCampo.guantes,
              onPressed: () => Navigator.of(context).pop(true),
            ),
          TextButton(
            key: const Key('permiso-cerrar'),
            style: TextButton.styleFrom(
              minimumSize: const Size.fromHeight(ObjetivoTactilCampo.guantes),
            ),
            onPressed: () => Navigator.of(context).pop(false),
            child: Text(l10n.permisosCerrar),
          ),
        ],
      ),
    );
  }
}

/// Contenido de una hoja de permiso: con el texto al 200 % puede no caber en
/// pantalla, así que se desplaza dentro de un alto acotado en vez de desbordar.
class _ContenidoDesplazable extends StatelessWidget {
  const _ContenidoDesplazable({required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final alto = MediaQuery.sizeOf(context).height * 0.7;
    return ConstrainedBox(
      constraints: BoxConstraints(maxHeight: alto),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: children,
        ),
      ),
    );
  }
}
