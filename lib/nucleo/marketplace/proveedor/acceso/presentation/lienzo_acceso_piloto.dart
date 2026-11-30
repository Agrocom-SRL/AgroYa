import 'package:flutter/material.dart';

import '../../../../../l10n/app_localizations.dart';
import '../../../../ui/componentes/fondo_foto_campo.dart';
import '../../../../ui/imagenes_campo.dart';
import '../../../../ui/sobre_foto_campo.dart';
import '../../../../ui/tokens_campo.dart';

/// Marco del ingreso del piloto, el mismo del ingreso del cliente: en
/// teléfono y iPad vertical, una columna centrada de lectura corta; en iPad
/// horizontal (ancho expandido) suma a la izquierda el panel de marca con la
/// foto del dron fumigando.
///
/// El contenido siempre se desplaza: con el teclado abierto o el texto al
/// 200 % ningún campo queda tapado ni cortado.
class LienzoAccesoPiloto extends StatelessWidget {
  const LienzoAccesoPiloto({required this.child, super.key});

  final Widget child;

  /// Ancho máximo del formulario.
  static const double anchoFormulario = 440;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: LayoutBuilder(
        builder: (context, c) {
          final columna = SafeArea(
            child: Center(
              child: SingleChildScrollView(
                padding: EdgeInsets.symmetric(
                  horizontal: EspaciadoCampo.margenLateral(c.maxWidth),
                  vertical: EspaciadoCampo.xl,
                ),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: anchoFormulario),
                  child: child,
                ),
              ),
            ),
          );
          if (ClasePantallaCampo.deAncho(c.maxWidth) !=
              ClasePantallaCampo.expandido) {
            return columna;
          }
          return Row(
            children: [
              const Expanded(flex: 5, child: PanelMarcaPiloto()),
              Expanded(flex: 6, child: columna),
            ],
          );
        },
      ),
    );
  }
}

/// Panel de marca del ingreso del piloto en pantallas anchas: la foto de la
/// portada a sangre y, abajo sobre un velo AAA, el lema y una línea de lo que
/// hace la app.
class PanelMarcaPiloto extends StatelessWidget {
  const PanelMarcaPiloto({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final texto = Theme.of(context).textTheme;
    return FondoFotoCampo(
      imagen: ImagenesCampo.portadaPiloto,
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
                      l10n.portadaPilotoLema,
                      style: texto.displaySmall?.copyWith(
                        color: SobreFotoCampo.texto,
                      ),
                    ),
                    const SizedBox(height: EspaciadoCampo.m),
                    Text(
                      l10n.portadaPilotoPanelDetalle,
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
