import 'dart:async';

import 'package:flutter/foundation.dart' show ValueListenable;
import 'package:flutter/material.dart';

import '../../../l10n/app_localizations.dart';
import '../paleta_campo.dart';
import '../tokens_campo.dart';

/// Velo suave con una tarjeta que dice qué se está enviando: indicador
/// circular y mensaje, o una barra determinada cuando [progreso] trae un
/// valor entre 0 y 1 (subida de fotos, selfie, documentos).
///
/// Cubre la pantalla y absorbe los toques. Para mostrarla sobre un envío
/// largo se usa [enviarConCarga], que además impide salir con atrás.
class CapaEnviandoCampo extends StatelessWidget {
  const CapaEnviandoCampo({this.mensaje, this.progreso, super.key});

  /// Texto en gerundio («Publicando tu solicitud…»). Nulo = «Enviando…».
  final String? mensaje;

  /// Avance conocido (0 a 1). Nulo o no finito = indicador sin medida.
  final ValueListenable<double?>? progreso;

  @override
  Widget build(BuildContext context) {
    final paleta = context.paleta;
    final texto = mensaje ?? AppLocalizations.of(context).componentesEnviando;
    final duracion = MovimientoCampo.duracion(context, MovimientoCampo.media);
    return Semantics(
      container: true,
      liveRegion: true,
      label: texto,
      child: ExcludeSemantics(
        child: TweenAnimationBuilder<double>(
          tween: Tween(begin: 0, end: 1),
          duration: duracion,
          curve: MovimientoCampo.entrada,
          builder: (_, valor, hijo) => Opacity(opacity: valor, child: hijo),
          child: ColoredBox(
            color: paleta.fondo.withValues(alpha: 0.72),
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 320),
                child: Container(
                  margin: const EdgeInsets.all(EspaciadoCampo.xl),
                  padding: const EdgeInsets.all(EspaciadoCampo.xl),
                  decoration: BoxDecoration(
                    color: paleta.superficieElevada,
                    borderRadius: BorderRadius.circular(RadioCampo.tarjeta),
                    border: Border.all(color: paleta.bordeTarjeta),
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      _Indicador(progreso: progreso),
                      const SizedBox(height: EspaciadoCampo.l),
                      Text(
                        texto,
                        textAlign: TextAlign.center,
                        style: Theme.of(
                          context,
                        ).textTheme.titleMedium?.copyWith(color: paleta.texto),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _Indicador extends StatelessWidget {
  const _Indicador({this.progreso});

  final ValueListenable<double?>? progreso;

  @override
  Widget build(BuildContext context) {
    final paleta = context.paleta;
    final fuente = progreso;
    if (fuente == null) {
      return CircularProgressIndicator(color: paleta.acento);
    }
    return ValueListenableBuilder<double?>(
      valueListenable: fuente,
      builder: (_, valor, _) {
        if (valor == null || !valor.isFinite) {
          return CircularProgressIndicator(color: paleta.acento);
        }
        final p = valor.clamp(0.0, 1.0);
        return SizedBox(
          width: 240,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(RadioCampo.capsula),
                child: LinearProgressIndicator(
                  value: p,
                  minHeight: 8,
                  color: paleta.acento,
                  backgroundColor: paleta.borde,
                ),
              ),
              const SizedBox(height: EspaciadoCampo.s),
              Text(
                '${(p * 100).round()} %',
                style: TextStyle(color: paleta.textoSecundario),
              ),
            ],
          ),
        );
      },
    );
  }
}

/// Ejecuta [accion] con la [CapaEnviandoCampo] sobre la pantalla y sin
/// poder salir con atrás mientras dura. Al terminar, o al fallar, quita la
/// capa: si [accion] lanza, el error se relanza tal cual para que quien
/// llama lo muestre y el formulario quede con lo escrito. Nada se reintenta
/// solo.
///
/// Usarla en envíos largos o que bloquean la pantalla (publicar, subir
/// fotos, registrar o eliminar una cuenta). Los envíos cortos usan el
/// estado `enviando` del botón.
Future<T> enviarConCarga<T>(
  BuildContext context,
  Future<T> Function() accion, {
  String? mensaje,
  ValueListenable<double?>? progreso,
}) async {
  final navegador = Navigator.of(context, rootNavigator: true);
  final ruta = RawDialogRoute<void>(
    barrierDismissible: false,
    barrierColor: Colors.transparent,
    transitionDuration: Duration.zero,
    pageBuilder: (_, _, _) => PopScope(
      canPop: false,
      child: CapaEnviandoCampo(mensaje: mensaje, progreso: progreso),
    ),
  );
  unawaited(navegador.push(ruta));
  try {
    return await accion();
  } finally {
    if (ruta.isActive) navegador.removeRoute(ruta);
  }
}

/// Cubre [child] con la [CapaEnviandoCampo] mientras [enviando] es true y
/// bloquea el atrás del sistema. Para pantallas cuyo envío vive en un estado
/// del bloc (publicar, registrar, eliminar la cuenta): al terminar o fallar,
/// el bloc baja [enviando] y el formulario sigue como estaba, con su error.
class PantallaEnviandoCampo extends StatelessWidget {
  const PantallaEnviandoCampo({
    required this.enviando,
    required this.child,
    this.mensaje,
    this.progreso,
    super.key,
  });

  final bool enviando;
  final String? mensaje;
  final ValueListenable<double?>? progreso;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: !enviando,
      child: Stack(
        children: [
          child,
          if (enviando)
            Positioned.fill(
              child: CapaEnviandoCampo(mensaje: mensaje, progreso: progreso),
            ),
        ],
      ),
    );
  }
}
