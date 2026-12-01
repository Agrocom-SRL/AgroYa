import 'package:flutter/material.dart';

import '../../../l10n/app_localizations.dart';
import '../../../nucleo/ui/componentes/componentes_campo.dart';
import '../../../nucleo/ui/imagenes_campo.dart';
import '../../../nucleo/ui/paleta_campo.dart';
import '../../../nucleo/ui/tokens_campo.dart';

/// Marco de las pantallas de ingreso y registro: la foto del campo a sangre
/// detrás con la marca encima y, sobre ella, la hoja con el formulario
/// (`FondoAccesoCampo`). En iPad horizontal (ancho expandido) la foto pasa a
/// un panel de marca a la izquierda y el formulario queda a la derecha.
///
/// El contenido siempre se desplaza: con el teclado abierto o el texto al
/// 200 % ningún campo queda tapado ni cortado, y la foto no se mueve.
class LienzoAcceso extends StatelessWidget {
  const LienzoAcceso({required this.child, super.key});

  final Widget child;

  /// Ancho máximo del formulario.
  static const double anchoFormulario = FondoAccesoCampo.anchoFormulario;

  @override
  Widget build(BuildContext context) {
    return FondoAccesoCampo(
      imagen: ImagenesCampo.perfilCliente,
      alineacion: const Alignment(-0.5, 0),
      encabezado: const EncabezadoDeMarca(rol: RolApp.cliente, sobreFoto: true),
      panelExpandido: const PanelMarcaAcceso(),
      child: child,
    );
  }
}

/// Panel de marca del acceso en pantallas anchas: foto a sangre con el
/// degradado del sistema y una línea de propuesta. El texto usa los roles
/// del modo campo porque el degradado termina siempre en fondo profundo.
class PanelMarcaAcceso extends StatelessWidget {
  const PanelMarcaAcceso({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final texto = Theme.of(context).textTheme;
    const sobreFoto = PaletaCampo.oscuro;
    return FondoFotoCampo(
      imagen: ImagenesCampo.perfilCliente,
      alineacion: const Alignment(-0.5, 0),
      child: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(EspaciadoCampo.xxl),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              Text(
                l10n.accesoFumigacionConDronesPedido,
                style: texto.displaySmall?.copyWith(color: sobreFoto.texto),
              ),
              const SizedBox(height: EspaciadoCampo.m),
              Text(
                l10n.accesoSolicitaServicioSigueVuelo,
                style: texto.bodyLarge?.copyWith(
                  color: sobreFoto.textoSecundario,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
