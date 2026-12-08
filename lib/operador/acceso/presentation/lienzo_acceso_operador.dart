import 'package:flutter/material.dart';

import 'package:agroya/l10n/app_localizations.dart';
import 'package:agroya/nucleo/ui/componentes/encabezado_de_marca.dart';
import 'package:agroya/nucleo/ui/componentes/fondo_acceso_campo.dart';
import 'package:agroya/nucleo/ui/componentes/fondo_foto_campo.dart';
import 'package:agroya/nucleo/ui/imagenes_campo.dart';
import 'package:agroya/nucleo/ui/sobre_foto_campo.dart';
import 'package:agroya/nucleo/ui/tokens_campo.dart';

/// Marco del ingreso y del registro del operador, el mismo del cliente: la foto
/// del dron fumigando a sangre detrás con la marca encima y, sobre ella, la
/// hoja con el formulario (`FondoAccesoCampo`). En iPad horizontal (ancho
/// expandido) la foto pasa a un panel de marca a la izquierda.
///
/// Con [desplazable] el contenido se desplaza con el encabezado; sin él, el
/// [child] trae su propio desplazamiento (el registro, con barra fija).
class LienzoAccesoOperador extends StatelessWidget {
  const LienzoAccesoOperador({
    required this.child,
    this.encabezado = const EncabezadoDeMarca(
      rol: RolApp.operador,
      sobreFoto: true,
    ),
    this.desplazable = true,
    super.key,
  });

  final Widget child;

  /// Lo que va sobre la foto; por defecto, la marca del operador.
  final Widget? encabezado;
  final bool desplazable;

  /// Ancho máximo del formulario.
  static const double anchoFormulario = FondoAccesoCampo.anchoFormulario;

  @override
  Widget build(BuildContext context) {
    return FondoAccesoCampo(
      imagen: ImagenesCampo.portadaOperador,
      alineacion: const Alignment(0, -0.2),
      encabezado: encabezado,
      desplazable: desplazable,
      panelExpandido: const PanelMarcaOperador(),
      child: child,
    );
  }
}

/// Panel de marca del ingreso del operador en pantallas anchas: la foto de la
/// portada a sangre y, abajo sobre un velo AAA, el lema y una línea de lo que
/// hace la app.
class PanelMarcaOperador extends StatelessWidget {
  const PanelMarcaOperador({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final texto = Theme.of(context).textTheme;
    return FondoFotoCampo(
      imagen: ImagenesCampo.portadaOperador,
      child: Column(
        mainAxisAlignment: MainAxisAlignment.end,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          DecoratedBox(
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: SobreFotoCampo.veloTextoAaa,
              ),
            ),
            child: SafeArea(
              top: false,
              child: Padding(
                padding: const EdgeInsets.all(EspaciadoCampo.xxl),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      l10n.portadaOperadorLema,
                      style: texto.displaySmall?.copyWith(
                        color: SobreFotoCampo.texto,
                      ),
                    ),
                    const SizedBox(height: EspaciadoCampo.m),
                    Text(
                      l10n.portadaOperadorPanelDetalle,
                      style: texto.bodyLarge?.copyWith(
                        color: SobreFotoCampo.textoSecundario,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
