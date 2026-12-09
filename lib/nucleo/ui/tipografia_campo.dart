import 'package:flutter/material.dart';

import 'colores_campo.dart';

/// Escala tipográfica del modo "campo" (ADR 0008) — el equivalente de
/// `ColoresCampo`/`OpacidadesCampo` para texto: cada estilo con nombre fija
/// familia, tamaño, peso y opacidad de una vez, para que ninguna pantalla
/// arme su propio `TextStyle(fontFamily: 'monospace', ...)` suelto.
///
/// Dos familias (ADR 0008, ampliación 14/9/2026 — reabre la decisión
/// original de no empaquetar fuente propia; ver `assets/fonts/FUENTES.md`
/// para procedencia/licencia): Manrope para texto humano y JetBrains Mono
/// para dato técnico — labels en mayúscula, timestamps, notas de sync. Un
/// uso puntual ajusta con `copyWith` (tamaño, color semántico), nunca
/// reescribe la familia.
abstract final class TipografiaCampo {
  static const String _humano = 'Manrope';
  static const String _mono = 'JetBrains Mono';

  // --- Texto humano (Manrope) ---

  /// Titular de una pantalla de bienvenida ("El lote no tiene señal.").
  static const TextStyle tituloHero = TextStyle(
    fontFamily: _humano,
    fontWeight: FontWeight.w800,
    fontSize: 38,
    height: 1.08,
    letterSpacing: -0.5,
    color: ColoresCampo.textoPrincipal,
  );

  /// Título principal de una pantalla ("Vincular dispositivo").
  static const TextStyle tituloPantalla = TextStyle(
    fontFamily: _humano,
    fontWeight: FontWeight.w800,
    fontSize: 28,
    height: 1.1,
    letterSpacing: -0.56,
    color: ColoresCampo.textoPrincipal,
  );

  /// Título de sección o de encabezado ("Nueva aplicación", "Hola, Rubén").
  static const TextStyle tituloSeccion = TextStyle(
    fontFamily: _humano,
    fontWeight: FontWeight.w800,
    fontSize: 17,
    color: ColoresCampo.textoPrincipal,
  );

  /// Dato protagonista dentro de una tarjeta ("Lote 14 — La Nena").
  static const TextStyle valorDestacado = TextStyle(
    fontFamily: _humano,
    fontWeight: FontWeight.w800,
    fontSize: 24,
    height: 1.15,
    letterSpacing: -0.48,
    color: ColoresCampo.textoPrincipal,
  );

  /// Título de una tarjeta o de un ítem de lista ("Mezcla del caldo").
  static const TextStyle tituloTarjeta = TextStyle(
    fontFamily: _humano,
    fontWeight: FontWeight.w700,
    fontSize: 14,
    color: ColoresCampo.textoPrincipal,
  );

  /// Párrafo de lectura (subtítulo de bienvenida, explicación corta).
  static final TextStyle cuerpo = TextStyle(
    fontFamily: _humano,
    fontWeight: FontWeight.w500,
    fontSize: 15,
    height: 1.5,
    color: ColoresCampo.textoPrincipal.withValues(alpha: OpacidadesCampo.alta),
  );

  /// Texto de apoyo bajo un título ("Soja · Glifosato + 24D · líquido").
  static final TextStyle cuerpoSecundario = TextStyle(
    fontFamily: _humano,
    fontWeight: FontWeight.w500,
    fontSize: 14,
    height: 1.45,
    color: ColoresCampo.textoPrincipal.withValues(alpha: OpacidadesCampo.media),
  );

  /// Título de bloque grande (22/800).
  static const TextStyle tituloBloque = TextStyle(
    fontFamily: _humano,
    fontWeight: FontWeight.w800,
    fontSize: 22,
    height: 1.15,
    color: ColoresCampo.textoPrincipal,
  );

  /// Etiqueta de chip, campo o botón pequeño (12/700).
  static const TextStyle etiqueta = TextStyle(
    fontFamily: _humano,
    fontWeight: FontWeight.w700,
    fontSize: 12,
    color: ColoresCampo.textoPrincipal,
  );

  // --- Escala del cliente (handoff «AgroYa Cliente») ---
  //
  // Sin color: lo pone quien la usa desde `context.paleta`.

  /// Saludo del inicio («Hola, Hugo»), 24/800.
  static const TextStyle saludo = TextStyle(
    fontFamily: _humano,
    fontWeight: FontWeight.w800,
    fontSize: 24,
    height: 1.2,
  );

  /// Título de una pantalla de confirmación a pantalla completa («Tu
  /// solicitud está publicada»), 30/800.
  static const TextStyle tituloConfirmacion = TextStyle(
    fontFamily: _humano,
    fontWeight: FontWeight.w800,
    fontSize: 30,
    height: 1.15,
  );

  /// Título de página con «volver» y título de tarjeta grande, 20/800.
  static const TextStyle tituloPagina = TextStyle(
    fontFamily: _humano,
    fontWeight: FontWeight.w800,
    fontSize: 20,
    height: 1.2,
  );

  /// Etiqueta de botón principal, 17/800.
  static const TextStyle botonPrincipal = TextStyle(
    fontFamily: _humano,
    fontWeight: FontWeight.w800,
    fontSize: 17,
  );

  /// Etiqueta de campo y de acceso, 14/700.
  static const TextStyle etiquetaCampo = TextStyle(
    fontFamily: _humano,
    fontWeight: FontWeight.w700,
    fontSize: 14,
    height: 1.3,
  );

  /// Texto secundario o de ayuda, 13/500.
  static const TextStyle ayuda = TextStyle(
    fontFamily: _humano,
    fontWeight: FontWeight.w500,
    fontSize: 13,
    height: 1.4,
  );

  /// Pestaña de la barra inferior, chip y etiqueta de stats, 12/600.
  static const TextStyle minimo = TextStyle(
    fontFamily: _humano,
    fontWeight: FontWeight.w600,
    fontSize: 12,
  );

  /// Cifra destacada en una línea de tarjeta («62 %»), 17/700 mono.
  static const TextStyle cifraDato = TextStyle(
    fontFamily: _mono,
    fontWeight: FontWeight.w700,
    fontSize: 17,
  );

  /// Cifra secundaria («130 de 210 ha»), 13/500 mono.
  static const TextStyle cifraSecundaria = TextStyle(
    fontFamily: _mono,
    fontWeight: FontWeight.w500,
    fontSize: 13,
  );

  /// Cifra de contador sobre un círculo, 12/700 mono.
  static const TextStyle cifraContador = TextStyle(
    fontFamily: _mono,
    fontWeight: FontWeight.w700,
    fontSize: 12,
    height: 1,
  );

  /// Cifra héroe (precio por hectárea, total), 36/700 mono.
  static const TextStyle cifraHeroe = TextStyle(
    fontFamily: _mono,
    fontWeight: FontWeight.w700,
    fontSize: 36,
    height: 1.1,
  );

  // --- Cifras (JetBrains Mono) ---
  //
  // Toda cifra de negocio (hectáreas, Bs/ha, totales, rondas, calificación)
  // se escribe en mono: columnas que se alinean y números que se leen de un
  // vistazo. La unidad ("ha", "Bs/ha") va en [cifraUnidad].

  /// Número protagonista de una pantalla (56/700, mono).
  static const TextStyle cifraDisplay = TextStyle(
    fontFamily: _mono,
    fontWeight: FontWeight.w700,
    fontSize: 56,
    height: 1.0,
    letterSpacing: -2.24,
    color: ColoresCampo.textoPrincipal,
  );

  /// Número grande dentro de una tarjeta (26/700, mono).
  static const TextStyle cifraGrande = TextStyle(
    fontFamily: _mono,
    fontWeight: FontWeight.w700,
    fontSize: 26,
    height: 1.1,
    color: ColoresCampo.textoPrincipal,
  );

  /// Número mediano en filas y burbujas (20/700, mono).
  static const TextStyle cifraMedia = TextStyle(
    fontFamily: _mono,
    fontWeight: FontWeight.w700,
    fontSize: 20,
    height: 1.15,
    color: ColoresCampo.textoPrincipal,
  );

  /// Unidad junto a una cifra ("ha", "Bs/ha"), 12/700 mono.
  static const TextStyle cifraUnidad = TextStyle(
    fontFamily: _mono,
    fontWeight: FontWeight.w700,
    fontSize: 12,
    color: ColoresCampo.textoPrincipal,
  );

  // --- Metadatos (Manrope, cifras tabulares) ---
  //
  // Líneas con palabras y números mezclados (fechas, periodos, teléfonos,
  // ubicaciones, subtítulos, motivos, «N de M») van en Manrope: el mono es
  // solo para la cifra que es el dato protagonista. Las cifras tabulares
  // evitan que los números bailen.

  static const List<FontFeature> _tabulares = [FontFeature.tabularFigures()];

  /// Metadato en una línea de tarjeta o cabecera, 13/500.
  static const TextStyle metadato = TextStyle(
    fontFamily: _humano,
    fontWeight: FontWeight.w500,
    fontSize: 13,
    fontFeatures: _tabulares,
  );

  /// Metadato con peso, 17/700 (teléfono, hectáreas · cultivo, valor de fila).
  static const TextStyle metadatoFuerte = TextStyle(
    fontFamily: _humano,
    fontWeight: FontWeight.w700,
    fontSize: 17,
    fontFeatures: _tabulares,
  );

  /// Rótulo en mayúscula sobre un valor («USUARIO», «TUS DATOS»). Quien lo
  /// usa aplica `toUpperCase()` — el estilo no transforma el texto.
  static final TextStyle rotulo = TextStyle(
    fontFamily: _humano,
    fontSize: 11,
    fontWeight: FontWeight.w700,
    letterSpacing: 0.88,
    fontFeatures: _tabulares,
    color: ColoresCampo.textoPrincipal.withValues(
      alpha: OpacidadesCampo.secundaria,
    ),
  );

  /// Dato corto junto a un título (timestamp, subtítulo de encabezado).
  static final TextStyle dato = TextStyle(
    fontFamily: _humano,
    fontSize: 12,
    fontFeatures: _tabulares,
    color: ColoresCampo.textoPrincipal.withValues(
      alpha: OpacidadesCampo.secundaria,
    ),
  );

  /// Dato que pide atención (enlace «3 productos →», acción «VER») — mismo
  /// cuerpo que [dato] en semibold; el color verde es el default, un uso de
  /// alerta lo cambia con `copyWith`.
  static const TextStyle datoDestacado = TextStyle(
    fontFamily: _humano,
    fontSize: 12,
    fontWeight: FontWeight.w600,
    fontFeatures: _tabulares,
    color: ColoresCampo.acentoHoja,
  );

  /// Nota de varias líneas, atenuada (estado de sync, aclaración).
  static final TextStyle nota = TextStyle(
    fontFamily: _humano,
    fontSize: 12,
    height: 1.6,
    fontFeatures: _tabulares,
    color: ColoresCampo.textoPrincipal.withValues(
      alpha: OpacidadesCampo.secundaria,
    ),
  );
}
