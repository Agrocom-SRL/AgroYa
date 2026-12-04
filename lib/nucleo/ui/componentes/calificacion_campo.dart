import 'package:flutter/material.dart';

import '../../../l10n/app_localizations.dart';
import '../paleta_campo.dart';
import 'estrella_campo.dart';
import '../tokens_campo.dart';

/// Calificación de 1 a 5 estrellas. Con [onCambio] es interactiva (la
/// escribe el cliente sobre el proveedor); sin él es de solo lectura (el
/// proveedor la ve en su perfil). Cada estrella es un objetivo táctil de
/// 48 px y anuncia "Calificación: 4 de 5" a los lectores de pantalla.
class CalificacionCampo extends StatelessWidget {
  const CalificacionCampo({
    required this.valor,
    this.onCambio,
    this.tamano,
    this.color,
    super.key,
  }) : assert(valor >= 0 && valor <= 5);

  final int valor;
  final ValueChanged<int>? onCambio;

  /// Lado de cada estrella; por defecto 22 en solo lectura y 28 si es
  /// interactiva.
  final double? tamano;

  /// Color plano de las estrellas (p. ej. `paleta.estrella` del cliente);
  /// sin él, el oro de [EstrellaCampo].
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final paleta = context.paleta;
    final tamano = this.tamano ?? (onCambio == null ? 22.0 : 28.0);
    final lado = onCambio == null ? tamano : ObjetivoTactilCampo.minimo;
    return Semantics(
      container: true,
      label: l10n.componentesCalificacion(valor),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (var i = 1; i <= 5; i++)
            _Estrella(
              llena: i <= valor,
              tamano: tamano,
              lado: lado,
              paleta: paleta,
              color: color,
              etiqueta: '$i ${i == 1 ? 'estrella' : 'estrellas'}',
              onTap: onCambio == null
                  ? null
                  : () {
                      HapticaCampo.seleccion();
                      onCambio!(i);
                    },
            ),
        ],
      ),
    );
  }
}

class _Estrella extends StatelessWidget {
  const _Estrella({
    required this.llena,
    required this.tamano,
    required this.lado,
    required this.paleta,
    required this.etiqueta,
    required this.onTap,
    this.color,
  });

  final bool llena;
  final double tamano;
  final double lado;
  final PaletaCampo paleta;
  final Color? color;
  final String etiqueta;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final icono = AnimatedScale(
      scale: llena ? 1 : 0.88,
      duration: MovimientoCampo.duracion(context, MovimientoCampo.rapida),
      curve: MovimientoCampo.entrada,
      child: EstrellaCampo(tamano: tamano, llena: llena, color: color),
    );
    if (onTap == null) {
      return SizedBox(width: lado, height: tamano, child: icono);
    }
    return Semantics(
      button: true,
      label: etiqueta,
      excludeSemantics: true,
      child: InkResponse(
        onTap: onTap,
        radius: lado / 2,
        child: SizedBox(width: lado, height: lado, child: icono),
      ),
    );
  }
}
