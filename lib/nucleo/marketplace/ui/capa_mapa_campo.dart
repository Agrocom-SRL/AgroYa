import 'package:flutter/material.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart' as gm;
import 'package:shared_preferences/shared_preferences.dart';

import '../../../l10n/app_localizations.dart';
import '../../ui/paleta_campo.dart';
import '../../ui/tokens_campo.dart';
import 'boton_circular_mapa_campo.dart';
import 'configuracion_mapa.dart';

/// La capa de los mapas de Google: el estándar de Google o el híbrido
/// (satélite con nombres de lugares, rutas y referencias).
enum CapaMapaCampo {
  mapa,
  hibrido;

  gm.MapType get tipoGoogle => switch (this) {
    CapaMapaCampo.mapa => gm.MapType.normal,
    CapaMapaCampo.hibrido => gm.MapType.hybrid,
  };

  /// La otra: el botón alterna entre las dos.
  CapaMapaCampo get siguiente => switch (this) {
    CapaMapaCampo.mapa => CapaMapaCampo.hibrido,
    CapaMapaCampo.hibrido => CapaMapaCampo.mapa,
  };

  String nombre(AppLocalizations l10n) => switch (this) {
    CapaMapaCampo.mapa => l10n.mapaCapaMapa,
    CapaMapaCampo.hibrido => l10n.mapaCapaHibrido,
  };
}

/// La capa elegida, compartida por todos los mapas de la app y recordada
/// como preferencia local (`shared_preferences`; no es un dato sensible).
/// Arranca en «Mapa».
abstract final class CapaMapaPreferida {
  static const clave = 'preferencias_capa_mapa';

  /// La capa actual; los mapas de Google la escuchan.
  static final ValueNotifier<CapaMapaCampo> actual = ValueNotifier(
    CapaMapaCampo.mapa,
  );

  static Future<void>? _carga;

  /// Lee la preferencia guardada una sola vez (la llama el primer mapa que
  /// se construye). Sin almacenamiento disponible, queda «Mapa».
  static Future<void> cargar() => _carga ??= _leer();

  static Future<void> _leer() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final guardada = CapaMapaCampo.values.asNameMap()[prefs.getString(clave)];
      if (guardada != null) actual.value = guardada;
    } on Object {
      // Sin canal de plataforma: queda la capa por defecto.
    }
  }

  /// Cambia la capa de todos los mapas y la guarda.
  static Future<void> elegir(CapaMapaCampo capa) async {
    actual.value = capa;
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(clave, capa.name);
    } on Object {
      // Sin almacenamiento: la elección dura mientras la app esté abierta.
    }
  }

  /// Vuelve al estado inicial (pruebas).
  @visibleForTesting
  static void reiniciar() {
    _carga = null;
    actual.value = CapaMapaCampo.mapa;
  }
}

/// Botón flotante «Cambiar capa» (`BotonCircularMapaCampo`): un toque
/// alterna entre «Mapa» e «Híbrido» en todos los mapas de la app. El ícono
/// muestra la capa a la que se pasa (satélite desde «Mapa», mapa desde
/// «Híbrido») y el lector de pantalla dice la actual y a cuál cambia. Solo
/// existe sobre Google Maps: con el respaldo `flutter_map` no se muestra.
class BotonCapaMapaCampo extends StatelessWidget {
  const BotonCapaMapaCampo({
    this.lado = ObjetivoTactilCampo.minimo,
    this.forzarVisible = false,
    super.key,
  });

  /// Lado del área de toque: 48 en el cliente, 56 o 72 en el operador.
  final double lado;

  /// Se muestra aunque no haya Google Maps (pruebas del botón).
  @visibleForTesting
  final bool forzarVisible;

  @override
  Widget build(BuildContext context) {
    if (!forzarVisible && !ConfiguracionMapa.usaGoogle()) {
      return const SizedBox.shrink();
    }
    CapaMapaPreferida.cargar();
    final l10n = AppLocalizations.of(context);
    final paleta = context.paleta;
    return ValueListenableBuilder<CapaMapaCampo>(
      valueListenable: CapaMapaPreferida.actual,
      builder: (context, capa, _) {
        final destino = capa.siguiente;
        return BotonCircularMapaCampo(
          valor: l10n.mapaCapaActual(capa.nombre(l10n)),
          clave: const ValueKey('mapa-capa'),
          lado: lado,
          tooltip: l10n.mapaCapaCambiarA(destino.nombre(l10n)),
          onPressed: () => CapaMapaPreferida.elegir(destino),
          icono: AnimatedSwitcher(
            duration: MovimientoCampo.duracion(context, MovimientoCampo.rapida),
            child: Icon(
              switch (destino) {
                CapaMapaCampo.hibrido => Icons.satellite_alt_rounded,
                CapaMapaCampo.mapa => Icons.map_outlined,
              },
              key: ValueKey(destino),
              color: paleta.texto,
            ),
          ),
        );
      },
    );
  }
}
