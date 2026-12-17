import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../l10n/app_localizations.dart';
import '../../notificaciones/data/preferencias_de_avisos_red.dart';
import '../../notificaciones/domain/preferencias_de_avisos.dart';
import '../../notificaciones/preferencias/preferencias_avisos_pantalla.dart';
import '../componentes/menu_acciones_campo.dart';
import '../paleta_campo.dart';
import 'acerca_de_pantalla.dart';
import 'apariencia_pantalla.dart';

/// El menú ⋮ de la cabecera del perfil: la configuración de la app en este
/// teléfono, y solo eso. Apariencia, Notificaciones (canales) y Acerca de
/// AgroYa (marca, versión, términos y privacidad). Lo propio de la persona y
/// de su cuenta vive en la página del perfil; nada de este menú se repite
/// allí. Sin huella ni rostro y sin atajo a los permisos del sistema: los
/// permisos se piden en contexto, al usarlos (ADR 0052).
class MenuConfiguracionCampo extends StatelessWidget {
  const MenuConfiguracionCampo({super.key});

  /// Llaves de cada entrada, en el orden en que aparecen. Las usan las
  /// pruebas que verifican que ninguna opción se repite.
  static const claves = [
    Key('ajustes-apariencia'),
    Key('ajustes-notificaciones'),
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
          onElegir: () => abrir(
            PreferenciasAvisosPantalla(
              repositorio:
                  context.read<PreferenciasDeAvisosRepositorio?>() ??
                  PreferenciasDeAvisosDemo(),
            ),
          ),
        ),
        AccionMenuCampo(
          clave: claves[2],
          texto: t.ajustesAcercaDe,
          icono: Icons.info_outline_rounded,
          onElegir: () => abrir(const AcercaDePantalla()),
        ),
      ],
    );
  }
}
