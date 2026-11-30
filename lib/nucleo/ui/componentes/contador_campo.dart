import 'package:flutter/material.dart';

import '../paleta_campo.dart';
import '../tipografia_campo.dart';
import '../tokens_campo.dart';

/// Tono de un [ContadorCampo].
enum TonoContador {
  /// Verde profundo con cifra blanca: cuántas cosas esperan en un acceso.
  marca,

  /// Ámbar con cifra grafito: solo para notificaciones sin leer.
  aviso,
}

/// Átomo «contador»: círculo de 20 como mínimo con la cifra en mono 12/700.
/// Se monta en la esquina superior derecha de lo que cuenta (un acceso, la
/// campana). Con [valor] 0 no se dibuja nada; desde 100 muestra «99+».
///
/// Es decorativo para el lector de pantalla: quien lo usa suma la cifra a su
/// propia etiqueta («Mis solicitudes, 2»).
class ContadorCampo extends StatelessWidget {
  const ContadorCampo({
    required this.valor,
    this.tono = TonoContador.marca,
    super.key,
  });

  final int valor;
  final TonoContador tono;

  /// Diámetro mínimo.
  static const double diametro = 20;

  @override
  Widget build(BuildContext context) {
    if (valor <= 0) return const SizedBox.shrink();
    final paleta = context.paleta;
    final (fondo, cifra) = switch (tono) {
      TonoContador.marca => (paleta.cabecera, paleta.sobreCabecera),
      TonoContador.aviso => (paleta.ambar, paleta.sobreAmbar),
    };
    return ExcludeSemantics(
      child: Container(
        constraints: const BoxConstraints(
          minWidth: diametro,
          minHeight: diametro,
        ),
        padding: const EdgeInsets.symmetric(
          horizontal: EspaciadoCampo.xs + 1,
          vertical: 3,
        ),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: fondo,
          borderRadius: BorderRadius.circular(diametro / 2),
        ),
        child: Text(
          valor > 99 ? '99+' : '$valor',
          // Crece con el texto del sistema hasta 1,5×: más tapa lo que cuenta;
          // la cifra la lee el lector de pantalla en la etiqueta del dueño.
          textScaler: MediaQuery.textScalerOf(
            context,
          ).clamp(maxScaleFactor: 1.5),
          style: TipografiaCampo.cifraContador.copyWith(color: cifra),
        ),
      ),
    );
  }
}
