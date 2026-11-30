import 'package:flutter/material.dart';
import 'package:package_info_plus/package_info_plus.dart';

import '../../../l10n/app_localizations.dart';
import '../../auth/bloqueo_biometrico.dart';
import '../../auth/presentation/bloqueo_biometrico_widgets.dart';
import '../../flavor.dart';
import '../../notificaciones/presentation/canales_pantalla.dart';
import '../../permisos/permisos_servicio.dart';
import '../componentes/hoja_inferior_campo.dart';
import '../componentes/menu_acciones_campo.dart';
import '../paleta_campo.dart';
import '../tema_campo.dart';
import '../tokens_campo.dart';
import 'apariencia_pantalla.dart';

/// El menú ⋮ de la cabecera del perfil: la configuración de la app en este
/// teléfono, y solo eso. Apariencia, Notificaciones (canales), Huella o
/// rostro (si la app ofrece el desbloqueo), Permisos del teléfono y Acerca
/// de (con la versión). Lo propio de la persona y de su cuenta vive en la
/// página del perfil; nada de este menú se repite allí.
class MenuConfiguracionCampo extends StatelessWidget {
  const MenuConfiguracionCampo({this.bloqueo, super.key});

  /// Si está, ofrece el desbloqueo con huella o rostro (ADR 0026).
  final BloqueoBiometrico? bloqueo;

  /// Llaves de cada entrada, en el orden en que aparecen. Las usan las
  /// pruebas que verifican que ninguna opción se repite.
  static const claves = [
    Key('ajustes-apariencia'),
    Key('ajustes-notificaciones'),
    Key('ajustes-biometria'),
    Key('ajustes-permisos'),
    Key('ajustes-acerca'),
  ];

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    void abrir(Widget pantalla) => Navigator.of(
      context,
    ).push(MaterialPageRoute<void>(builder: (_) => pantalla));
    return MenuAccionesCampo(
      key: const Key('perfil-menu'),
      tooltip: t.ajustesMenuTooltip,
      colorIcono: context.paleta.sobreCabecera,
      // 28 en un botón de 48: la cabecera lo corre 10 para que el ícono
      // quede al ras del margen, igual que la insignia del otro lado.
      tamanoIcono: 28,
      acciones: [
        AccionMenuCampo(
          clave: claves[0],
          texto: t.ajustesApariencia,
          icono: Icons.palette_outlined,
          onElegir: () => abrir(const AparienciaPantalla()),
        ),
        AccionMenuCampo(
          clave: claves[1],
          texto: t.ajustesNotificaciones,
          icono: Icons.notifications_none_rounded,
          onElegir: () => abrir(const CanalesPantalla()),
        ),
        if (bloqueo case final b?)
          AccionMenuCampo(
            clave: claves[2],
            texto: t.ajustesBiometria,
            icono: Icons.fingerprint_rounded,
            onElegir: () => mostrarHojaInferiorCampo<void>(
              context: context,
              builder: (_) => Padding(
                padding: const EdgeInsets.all(EspaciadoCampo.l),
                child: FilaBloqueoBiometrico(
                  bloqueo: b,
                  motivoActivacion: t.biometriaMotivoActivar,
                ),
              ),
            ),
          ),
        AccionMenuCampo(
          clave: claves[3],
          texto: t.ajustesPermisos,
          icono: Icons.app_settings_alt_outlined,
          onElegir: () => PermisosServicio.instancia.abrirAjustes(),
        ),
        AccionMenuCampo(
          clave: claves[4],
          texto: t.ajustesAcercaDe,
          icono: Icons.info_outline_rounded,
          onElegir: () => _acercaDe(context),
        ),
      ],
    );
  }

  /// Nombre de la app, versión instalada y licencias. Si el teléfono no da
  /// la versión, el diálogo sale sin ella.
  static Future<void> _acercaDe(BuildContext context) async {
    final t = AppLocalizations.of(context);
    final nombre = context.temaCampo.flavor == Flavor.cliente
        ? t.marcaNombre
        : t.ajustesNombrePiloto;
    String? version;
    try {
      final paquete = await PackageInfo.fromPlatform();
      version = t.ajustesVersion(paquete.version);
    } on Object {
      version = null;
    }
    if (!context.mounted) return;
    showAboutDialog(
      context: context,
      applicationName: nombre,
      applicationVersion: version,
    );
  }
}
