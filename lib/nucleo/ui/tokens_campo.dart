import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'paleta_campo.dart';

/// Escala de espaciado en múltiplos de 4. Ninguna pantalla usa un número
/// suelto fuera de esta escala.
abstract final class EspaciadoCampo {
  static const double xs = 4;
  static const double s = 8;
  static const double m = 12;
  static const double l = 16;
  static const double xl = 24;
  static const double xxl = 32;
  static const double xxxl = 48;

  /// Margen lateral de las pantallas del cliente en teléfono (handoff
  /// «AgroYa Cliente»).
  static const double margenCliente = 20;

  /// Separación de las rejillas del cliente (accesos, tarjetas en fila). Es
  /// la única medida fuera de la escala de 4: la pide el handoff.
  static const double rejilla = 10;

  /// Separación entre bloques de una pantalla del cliente (tarjeta
  /// destacada, «Mis campos», accesos): el handoff pide 16–18 y el inicio
  /// usa 18.
  static const double bloque = 18;

  /// Margen lateral de pantalla: 16 en teléfono, 24 en tableta.
  static double margenLateral(double ancho) => ancho >= 600 ? xl : l;
}

/// Radios de esquina (tokens.json: radius). Ninguna pantalla declara un radio
/// propio; un test lo vigila (`test/nucleo/ui/tokens_sin_sueltos_test.dart`).
abstract final class RadioCampo {
  /// Marcas pequeñas: esquina de una pastilla de precio, borde de un tab.
  static const double xs = 6;

  /// Cuadros de las páginas del perfil, iguales en las dos apps: tarjetas,
  /// grupos de filas, cuadros de hora y botones. Casi cuadrados.
  static const double cuadro = 8;

  /// Chips y filtros.
  static const double chip = 12;

  /// Superficies medianas: avisos, banners, miniaturas y bloques de contenido.
  static const double media = 14;

  /// Campos de texto y burbujas de chat.
  static const double campo = 16;

  /// Tarjetas compactas (miniaturas, collage de fotos).
  static const double tarjetaCompacta = 18;

  /// Tarjetas.
  static const double tarjeta = 24;

  /// Tarjeta con foto a sangre (la tarjeta destacada del inicio).
  static const double tarjetaFoto = 26;

  /// Botones principales.
  static const double pildora = 28;

  /// Hoja inferior.
  static const double hoja = 32;

  /// Cápsula completa (insignias, indicadores de estado).
  static const double capsula = 999;
}

/// Medidas de los bloques de un esqueleto de carga que imitan texto o una
/// tarjeta del catálogo, para que la pantalla no declare números sueltos.
abstract final class EsqueletoMedidasCampo {
  /// Línea de texto chico (13–14), p. ej. «Buenos días».
  static const double altoLineaChica = 14;
  static const double anchoLineaChica = 96;

  /// Línea de saludo o título (22–24), p. ej. «Hola, Hugo».
  static const double altoLineaTitulo = 24;
  static const double anchoLineaTitulo = 160;

  /// Tarjeta miniatura con foto («Mis campos»): foto de 72, nombre y dato.
  static const double altoMiniaturaFoto = 128;

  /// Acceso rápido en fila con la etiqueta en dos líneas.
  static const double altoAccesoRapido = 56;
}

/// Tamaños de un ícono de Material (`Icon`) — mismos nombres de escala que
/// el resto del catálogo (`EspaciadoCampo`, `RadioCampo`); 24 es el tamaño
/// por defecto de `Icon` en el sistema visual (sistema-visual.md §6).
abstract final class TamanoIconoCampo {
  /// Junto a un texto pequeño (chip, fila de lista compacta).
  static const double chico = 18;

  /// El mismo tamaño que un `Icon` de Material en el catálogo.
  static const double estandar = 24;

  /// Encabezado de tarjeta, selector de modelo de dron.
  static const double grande = 32;

  /// Estado vacío, elección de modelo a pantalla completa.
  static const double destacado = 48;
}

/// Tamaño mínimo de un objetivo táctil: 48 en la app general (Material),
/// 56 de alto de botón con guantes y 72 para los controles propios del modo
/// campo (stepper, acciones del lote).
abstract final class ObjetivoTactilCampo {
  static const double minimo = 48;
  static const double guantes = 56;
  static const double campo = 72;
}

/// Controles que flotan sobre un mapa a sangre (patrón Apple Maps): se ven
/// chicos y translúcidos, pero el área de toque alrededor sigue siendo la
/// de [ObjetivoTactilCampo] (48 en el cliente, 56 con guantes y 72 en el
/// modo campo del operador). Lo que crece es el área invisible, no el botón.
abstract final class ControlFlotanteCampo {
  /// Lado visible del botón o ancho visible del grupo.
  static const double visible = 44;

  /// Ícono dentro del botón.
  static const double icono = 22;

  /// Desenfoque del fondo detrás de la superficie translúcida.
  static const double desenfoque = 16;

  /// Opacidad de la superficie en claro y oscuro.
  static const double opacidad = 0.84;

  /// Opacidad en el modo campo (alto contraste): casi opaca.
  static const double opacidadCampo = 0.94;

  /// Opacidad de la hoja inferior translúcida sobre el mapa.
  static const double opacidadHoja = 0.94;
}

/// Elevación: una sola sombra sutil en claro y oscuro (tokens.json: shadow);
/// el modo campo no lleva sombra (se apoya en el borde). Los niveles 2 y 3
/// (oferta, modal) escalan la misma sombra.
abstract final class ElevacionCampo {
  /// Niveles 0 (plano), 1 (tarjeta), 2 (oferta/menú), 3 (modal).
  static List<BoxShadow> sombras(PaletaCampo paleta, int nivel) {
    if (nivel <= 0 || paleta.esCampo) {
      return const [];
    }
    final oscuro = paleta.brillo == Brightness.dark;
    final base = oscuro ? const Color(0xFF000000) : const Color(0xFF202A2E);
    final (a1, a2) = oscuro ? (0.30, 0.25) : (0.06, 0.07);
    final escala = switch (nivel) {
      1 => 1.0,
      2 => 1.6,
      _ => 2.4,
    };
    return [
      BoxShadow(
        color: base.withValues(alpha: a1),
        blurRadius: 2 * escala,
        offset: Offset(0, 1 * escala),
      ),
      BoxShadow(
        color: base.withValues(alpha: (a2 * escala).clamp(0, 0.5)),
        blurRadius: 14 * escala,
        offset: Offset(0, 4 * escala),
      ),
    ];
  }

  /// Superficie correspondiente al nivel (en oscuro sube de claridad).
  static Color superficie(PaletaCampo paleta, int nivel) =>
      nivel >= 2 ? paleta.superficieElevada : paleta.superficie;
}

/// Tokens de movimiento. Una interacción de interfaz dura menos de 300 ms;
/// solo las entradas de pantalla y de hoja modal llegan a [lenta].
abstract final class MovimientoCampo {
  /// Respuesta a un toque (escala del botón, ripple).
  static const Duration toque = Duration(milliseconds: 100);

  /// Respuesta de una tarjeta o fila tocable al presionarla
  /// (`PresionableCampo`): un poco más que [toque], porque la superficie es
  /// más grande que un botón.
  static const Duration presion = Duration(milliseconds: 120);
  static const Duration rapida = Duration(milliseconds: 160);
  static const Duration media = Duration(milliseconds: 240);

  /// Entrada de pantalla u hoja modal.
  static const Duration lenta = Duration(milliseconds: 320);

  /// Ciclo del esqueleto de carga.
  static const Duration esqueleto = Duration(milliseconds: 1400);

  /// Elemento que aparece o entra: arranca rápido, frena suave.
  static const Curve entrada = Cubic(0.23, 1, 0.32, 1);

  /// Elemento que sale: acelera, sin rebote.
  static const Curve salida = Cubic(0.4, 0, 1, 1);

  /// Elemento que ya está en pantalla y se mueve o cambia de tamaño.
  static const Curve movimiento = Cubic(0.77, 0, 0.175, 1);

  /// Escala de un botón mientras se presiona.
  static const double escalaPresionado = 0.97;

  /// El usuario pidió reducir el movimiento (iOS "Reducir movimiento",
  /// Android "Quitar animaciones").
  static bool reducido(BuildContext context) =>
      MediaQuery.maybeDisableAnimationsOf(context) ?? false;

  /// [normal] salvo con movimiento reducido, donde el cambio es instantáneo.
  /// La opacidad puede seguir animándose: reducir no es eliminar el
  /// feedback (ver docs/diseno/sistema-visual.md).
  static Duration duracion(BuildContext context, Duration normal) =>
      reducido(context) ? Duration.zero : normal;
}

/// Háptica con vocabulario del producto. Nunca se usa como único canal de
/// feedback: siempre acompaña un cambio visible.
abstract final class HapticaCampo {
  /// Cambio de selección (estrella, pestaña, segmento).
  static Future<void> seleccion() => HapticFeedback.selectionClick();

  /// Acción confirmada (aceptar servicio, enviar calificación).
  static Future<void> confirmacion() => HapticFeedback.mediumImpact();

  /// Algo que exige atención (oferta por vencer, error).
  static Future<void> alerta() => HapticFeedback.heavyImpact();
}

/// Clases de ancho de pantalla (alineadas con las window size classes de
/// Material 3). Un iPad vertical es [medio]; horizontal, [expandido].
enum ClasePantallaCampo {
  compacto,
  medio,
  expandido;

  static ClasePantallaCampo deAncho(double ancho) {
    if (ancho < 600) return compacto;
    if (ancho < 840) return medio;
    return expandido;
  }

  static ClasePantallaCampo of(BuildContext context) =>
      deAncho(MediaQuery.sizeOf(context).width);
}

/// Medidas de las ilustraciones de los estados vacíos, de error, de «no
/// encontrado» y sin conexión (`IlustracionCampo`).
abstract final class IlustracionMedidasCampo {
  /// Ancho máximo: en teléfono ancho, horizontal o tableta no crece más y se
  /// centra.
  static const double anchoMaximo = 480;

  /// Fracción del alto disponible que puede ocupar, para que el título, el
  /// texto y el botón sigan a la vista en una pantalla de 360 × 640.
  static const double fraccionAlto = 0.45;
}
