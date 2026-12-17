import 'package:flutter/material.dart';

import '../flavor.dart';
import 'colores_campo.dart';

/// Los dos modos visuales del marketplace: [claro] (el predeterminado de los
/// dos flavors) y [oscuro] (alto contraste AAA sobre un fondo casi negro y
/// neutro, no negro puro). Cualquier modo es válido en cualquier flavor y se elige en el
/// perfil; cada flavor tiene su propia paleta clara —
/// [PaletaCampo.claroCliente] (AA, uso cotidiano) y [PaletaCampo.claroOperador]
/// (AAA, modo de campo, ADR 0029) — porque el operador trabaja siempre a pleno
/// sol y con guantes, también en su claro.
enum ModoVisualCampo { claro, oscuro }

/// Paleta semántica del sistema visual Industrial AgTech (DESIGN.md y
/// docs/diseno/sistema-visual.md); la fuente de los valores es
/// `docs/diseno/tokens/tokens.json`.
///
/// Cada rol existe en los dos modos y cumple WCAG 2.2 AA como mínimo, AAA en
/// el claro y el oscuro del operador (verificado en
/// `test/nucleo/ui/paleta_campo_test.dart`). Las pantallas leen roles
/// (`context.paleta.texto`), nunca valores hexadecimales.
///
/// Los colores de texto semánticos ([alerta], [error], [info]) son las
/// variantes que alcanzan AA sobre el fondo; los rellenos de marca más vivos
/// son [ambar], [rellenoInfo] y [rellenoError].
@immutable
class PaletaCampo extends ThemeExtension<PaletaCampo> {
  const PaletaCampo({
    required this.brillo,
    required this.fondo,
    required this.superficie,
    required this.superficieElevada,
    required this.borde,
    required this.bordeFuerte,
    required this.bordeTarjeta,
    required this.texto,
    required this.textoSecundario,
    required this.acento,
    required this.apoyo,
    required this.sobreAcento,
    required this.acentoTexto,
    required this.exito,
    required this.alerta,
    required this.error,
    required this.info,
    required this.superficie2,
    required this.acentoContenedor,
    required this.sobreAcentoContenedor,
    required this.acentoHover,
    required this.grafito,
    required this.sobreGrafito,
    required this.ambar,
    required this.sobreAmbar,
    required this.ambarContenedor,
    required this.sobreAmbarContenedor,
    required this.rellenoInfo,
    required this.infoContenedor,
    required this.sobreInfoContenedor,
    required this.rellenoError,
    required this.pinUbicacion,
    required this.errorContenedor,
    required this.sobreErrorContenedor,
    required this.papel,
    required this.papel2,
    required this.papelDoblez,
    required this.sobrePapel,
    required this.cabecera,
    required this.sobreCabecera,
    required this.sobreCabeceraSecundario,
    required this.navegacionActiva,
    required this.sobreNavegacionActiva,
    required this.etiquetaNavegacionActiva,
    required this.estrella,
    this.esqueleto,
    this.esqueletoBrillo,
  });

  final Brightness brillo;

  /// Es la paleta oscura de alto contraste: objetivos táctiles de 72.
  bool get esCampo => brillo == Brightness.dark;

  /// Fondo de pantalla.
  final Color fondo;

  /// Tarjetas y hojas sobre el fondo.
  final Color superficie;

  /// Superficie de un nivel por encima (modal, oferta entrante, menú).
  final Color superficieElevada;

  /// Divisores y bordes decorativos (no portan información por sí solos).
  final Color borde;

  /// Borde de 1 px de tarjetas, cuadros y grupos de filas: un gris que se nota
  /// sobre la superficie y el fondo (claro `#B8C2BA`: 1,83:1 sobre la
  /// superficie blanca y 1,67:1 sobre el fondo; oscuro `#3A4740`: 1,82:1
  /// sobre la superficie y 2,0:1 sobre el fondo). `borde` queda para
  /// divisores.
  final Color bordeTarjeta;

  /// Borde de campos y controles: contraste >= 3:1 contra fondo y superficie.
  final Color bordeFuerte;

  /// Texto principal.
  final Color texto;

  /// Texto de apoyo; contraste >= 4,5:1 sobre fondo, superficie y superficie2.
  final Color textoSecundario;

  /// Relleno de la acción principal (verde agrícola de marca).
  final Color acento;

  /// Relleno de íconos, marcadores y gráficos (no texto); contraste >= 3:1 contra fondo y superficie.
  final Color apoyo;

  /// Texto e íconos sobre [acento].
  final Color sobreAcento;

  /// El acento usado como color de texto o ícono sobre [fondo].
  final Color acentoTexto;

  /// Estado correcto como texto o ícono.
  final Color exito;

  /// Advertencia como texto o ícono.
  final Color alerta;

  /// Error como texto o ícono.
  final Color error;

  /// Información como texto o ícono.
  final Color info;

  /// Superficie de segundo nivel: chips, filtros inactivos y bloques dentro de una tarjeta (`surface2` de tokens.json).
  final Color superficie2;

  /// Fondo tonal del acento (chip de estado correcto, aviso positivo).
  final Color acentoContenedor;

  /// Texto e íconos sobre [acentoContenedor].
  final Color sobreAcentoContenedor;

  /// Acento al presionar.
  final Color acentoHover;

  /// Estructura: cabecera de ticket, filtro activo, FAB secundario.
  final Color grafito;

  /// Texto e íconos sobre [grafito].
  final Color sobreGrafito;

  /// Relleno de lo que pide atención (banner sin señal, turno). No es color de texto: para texto usa [alerta].
  final Color ambar;

  /// Texto e íconos sobre [ambar].
  final Color sobreAmbar;

  /// Fondo tonal de advertencia.
  final Color ambarContenedor;

  /// Texto sobre [ambarContenedor].
  final Color sobreAmbarContenedor;

  /// Relleno informativo (pin, barra). No es color de texto: para texto usa [info].
  final Color rellenoInfo;

  /// Fondo tonal informativo.
  final Color infoContenedor;

  /// Texto sobre [infoContenedor].
  final Color sobreInfoContenedor;

  /// Relleno de error (botón destructivo, pin). No es color de texto: para texto usa [error].
  final Color rellenoError;

  /// Rojo del pin de ubicación de una solicitud en el mapa (el «aquí es» de
  /// Google Maps). No es un estado de error: no se usa para texto ni avisos.
  final Color pinUbicacion;

  /// Fondo tonal de error.
  final Color errorContenedor;

  /// Texto sobre [errorContenedor].
  final Color sobreErrorContenedor;

  /// Post-it de oferta: inicio del degradado.
  final Color papel;

  /// Post-it de oferta: fin del degradado.
  final Color papel2;

  /// Esquina doblada del post-it.
  final Color papelDoblez;

  /// Texto sobre el post-it.
  final Color sobrePapel;

  /// Banda de cabecera de perfil. En el oscuro es un verde profundo, no el
  /// acento vivo de los botones, que encandila a pantalla completa.
  final Color cabecera;

  /// Texto e íconos sobre [cabecera] (AAA).
  final Color sobreCabecera;

  /// Texto secundario sobre [cabecera] (AA).
  final Color sobreCabeceraSecundario;

  /// Indicador del destino activo de la barra inferior.
  final Color navegacionActiva;

  /// Ícono del destino activo, sobre [navegacionActiva].
  final Color sobreNavegacionActiva;

  /// Etiqueta del destino activo, sobre la superficie de la barra.
  final Color etiquetaNavegacionActiva;

  /// Estrella de calificación como ícono plano.
  final Color estrella;

  /// Bloques de carga; nulo = [texto] al 8 %.
  final Color? esqueleto;

  /// Brillo del barrido de carga; nulo = [texto] al 16 %.
  final Color? esqueletoBrillo;

  /// Base de los bloques de carga.
  Color get colorEsqueleto => esqueleto ?? texto.withValues(alpha: 0.08);

  /// Brillo del barrido de los bloques de carga.
  Color get colorEsqueletoBrillo =>
      esqueletoBrillo ?? texto.withValues(alpha: 0.16);

  /// Paleta clara original de Industrial AgTech (ADR 0008), previa al
  /// rediseño del operador (ADR 0029). `deModo` ya no la devuelve para
  /// ningún flavor — el operador usa [claroOperador] —, pero se conserva: la
  /// referencian directamente pruebas que no tocó esta fase.
  static const PaletaCampo claro = PaletaCampo(
    brillo: Brightness.light,
    fondo: Color(0xFFF3F5F1),
    superficie: Color(0xFFFFFFFF),
    superficieElevada: Color(0xFFFFFFFF),
    borde: Color(0xFFDDE4DC),
    bordeFuerte: Color(0xFF7A877D),
    bordeTarjeta: Color(0xFFB8C2BA),
    texto: Color(0xFF202A2E),
    textoSecundario: Color(0xFF5F6C65),
    acento: ColoresCampo.verdeHoja,
    apoyo: ColoresCampo.verdePasto,
    sobreAcento: Color(0xFFFFFFFF),
    acentoTexto: ColoresCampo.verdeHoja,
    exito: ColoresCampo.verdeHoja,
    alerta: Color(0xFF7A4B00),
    error: Color(0xFFA12727),
    info: Color(0xFF14577F),
    superficie2: Color(0xFFE9EEE7),
    acentoContenedor: Color(0xFFE1EEDD),
    sobreAcentoContenedor: Color(0xFF22562A),
    acentoHover: Color(0xFF28632C),
    grafito: Color(0xFF29343A),
    sobreGrafito: Color(0xFFFFFFFF),
    ambar: Color(0xFFF5A623),
    sobreAmbar: Color(0xFF29343A),
    ambarContenedor: Color(0xFFFDF0D3),
    sobreAmbarContenedor: Color(0xFF7A4B00),
    rellenoInfo: Color(0xFF2785C7),
    infoContenedor: Color(0xFFE2F0FA),
    sobreInfoContenedor: Color(0xFF14577F),
    rellenoError: Color(0xFFDC4545),
    pinUbicacion: Color(0xFFD93025),
    errorContenedor: Color(0xFFFCE6E6),
    sobreErrorContenedor: Color(0xFFA12727),
    papel: Color(0xFFFFE680),
    papel2: Color(0xFFFFDA55),
    papelDoblez: Color(0xFFE8C13E),
    sobrePapel: Color(0xFF29343A),
    cabecera: ColoresCampo.verdeHierba,
    sobreCabecera: Color(0xFFFFFFFF),
    sobreCabeceraSecundario: ColoresCampo.sobreVerdeProfundoSecundario,
    navegacionActiva: Color(0xFFE1EEDD),
    sobreNavegacionActiva: Color(0xFF22562A),
    etiquetaNavegacionActiva: Color(0xFF202A2E),
    estrella: ColoresCampo.dorado,
  );

  /// Claro del flavor `cliente` (handoff «AgroYa Cliente»): verde profundo
  /// de identidad, verde bosque de acento y ámbar solo en la acción
  /// principal y el contador de notificaciones. El `operador` sigue en
  /// [claro].
  static const PaletaCampo claroCliente = PaletaCampo(
    brillo: Brightness.light,
    fondo: Color(0xFFF3F5F1),
    superficie: Color(0xFFFFFFFF),
    superficieElevada: Color(0xFFFFFFFF),
    borde: ColoresCampo.bordeCliente,
    bordeFuerte: Color(0xFF7A877D),
    bordeTarjeta: Color(0xFFB8C2BA),
    texto: ColoresCampo.grafitoCliente,
    textoSecundario: ColoresCampo.apagadoCliente,
    acento: ColoresCampo.verdeBosque,
    apoyo: ColoresCampo.verdeBosque,
    sobreAcento: Color(0xFFFFFFFF),
    acentoTexto: ColoresCampo.verdeBosque,
    exito: ColoresCampo.verdeBosque,
    alerta: ColoresCampo.ambarTextoCliente,
    error: Color(0xFFA12727),
    info: Color(0xFF14577F),
    superficie2: Color(0xFFE9EEE7),
    acentoContenedor: ColoresCampo.verdeTenue,
    sobreAcentoContenedor: ColoresCampo.verdeProfundo,
    acentoHover: ColoresCampo.verdeProfundo,
    grafito: ColoresCampo.grafitoCliente,
    sobreGrafito: Color(0xFFFFFFFF),
    ambar: ColoresCampo.ambarCliente,
    sobreAmbar: ColoresCampo.grafitoCliente,
    ambarContenedor: Color(0xFFFDF0D3),
    sobreAmbarContenedor: ColoresCampo.ambarTextoCliente,
    rellenoInfo: Color(0xFF2785C7),
    infoContenedor: Color(0xFFE2F0FA),
    sobreInfoContenedor: Color(0xFF14577F),
    rellenoError: Color(0xFFDC4545),
    pinUbicacion: Color(0xFFD93025),
    errorContenedor: Color(0xFFFCE6E6),
    sobreErrorContenedor: Color(0xFFA12727),
    papel: Color(0xFFFFE680),
    papel2: Color(0xFFFFDA55),
    papelDoblez: Color(0xFFE8C13E),
    sobrePapel: ColoresCampo.grafitoCliente,
    cabecera: ColoresCampo.verdeProfundo,
    sobreCabecera: Color(0xFFFFFFFF),
    sobreCabeceraSecundario: ColoresCampo.sobreVerdeProfundoSecundario,
    navegacionActiva: ColoresCampo.verdeProfundo,
    sobreNavegacionActiva: Color(0xFFFFFFFF),
    etiquetaNavegacionActiva: ColoresCampo.verdeProfundo,
    estrella: ColoresCampo.estrellaCliente,
    esqueleto: ColoresCampo.esqueletoCliente,
    esqueletoBrillo: ColoresCampo.esqueletoBrilloCliente,
  );

  /// Claro del flavor `operador` (ADR 0029): la misma familia del cliente
  /// (verde profundo de identidad, verde bosque de acento, ámbar solo en la
  /// acción principal), oscurecida donde hacía falta para que todo texto
  /// llegue a AAA (7:1) — el operador trabaja siempre a pleno sol y con
  /// guantes, así que su claro exige el mismo contraste que antes solo pedía
  /// el modo oscuro. Ratios y el porqué de cada ajuste en
  /// `docs/decisiones/0029-operador-adopta-lenguaje-visual-cliente.md`.
  static const PaletaCampo claroOperador = PaletaCampo(
    brillo: Brightness.light,
    fondo: Color(0xFFF3F5F1),
    superficie: Color(0xFFFFFFFF),
    superficieElevada: Color(0xFFFFFFFF),
    borde: ColoresCampo.bordeCliente,
    bordeFuerte: Color(0xFF7A877D),
    bordeTarjeta: Color(0xFFB8C2BA),
    texto: ColoresCampo.grafitoCliente,
    textoSecundario: ColoresCampo.apagadoOperador,
    acento: ColoresCampo.verdeBosque,
    apoyo: ColoresCampo.verdeBosque,
    sobreAcento: Color(0xFFFFFFFF),
    acentoTexto: ColoresCampo.verdeBosque,
    exito: ColoresCampo.verdeBosque,
    alerta: ColoresCampo.ambarTextoOperador,
    error: ColoresCampo.errorOperador,
    info: ColoresCampo.infoOperador,
    superficie2: Color(0xFFE9EEE7),
    acentoContenedor: ColoresCampo.verdeTenue,
    sobreAcentoContenedor: ColoresCampo.verdeProfundo,
    acentoHover: ColoresCampo.verdeBosque,
    grafito: ColoresCampo.grafitoCliente,
    sobreGrafito: Color(0xFFFFFFFF),
    ambar: ColoresCampo.ambarCliente,
    sobreAmbar: ColoresCampo.grafitoCliente,
    ambarContenedor: Color(0xFFFDF0D3),
    sobreAmbarContenedor: ColoresCampo.ambarTextoOperador,
    rellenoInfo: Color(0xFF2785C7),
    infoContenedor: Color(0xFFE2F0FA),
    sobreInfoContenedor: ColoresCampo.infoOperador,
    rellenoError: Color(0xFFDC4545),
    pinUbicacion: Color(0xFFD93025),
    errorContenedor: Color(0xFFFCE6E6),
    sobreErrorContenedor: ColoresCampo.errorOperador,
    papel: Color(0xFFFFE680),
    papel2: Color(0xFFFFDA55),
    papelDoblez: Color(0xFFE8C13E),
    sobrePapel: ColoresCampo.grafitoCliente,
    cabecera: ColoresCampo.verdeProfundo,
    sobreCabecera: Color(0xFFFFFFFF),
    sobreCabeceraSecundario: ColoresCampo.sobreVerdeProfundoSecundario,
    navegacionActiva: ColoresCampo.verdeProfundo,
    sobreNavegacionActiva: Color(0xFFFFFFFF),
    etiquetaNavegacionActiva: ColoresCampo.verdeProfundo,
    estrella: ColoresCampo.estrellaOperador,
    esqueleto: ColoresCampo.esqueletoCliente,
    esqueletoBrillo: ColoresCampo.esqueletoBrilloCliente,
  );

  /// Modo oscuro: contraste AAA de texto y acentos (el antiguo «campo», ADR
  /// 0008) sobre un fondo casi negro y neutro (no negro puro), para que los
  /// verdes de la cabecera, el acento y los contenedores se distingan del
  /// fondo en vez de fundirse en una sola paleta.
  static const PaletaCampo oscuro = PaletaCampo(
    brillo: Brightness.dark,
    fondo: Color(0xFF0A0D0B),
    superficie: Color(0xFF141917),
    superficieElevada: Color(0xFF1A201D),
    borde: Color(0xFF2E3833),
    bordeFuerte: Color(0xFF6B8272),
    bordeTarjeta: Color(0xFF3A4740),
    texto: ColoresCampo.textoPrincipal,
    textoSecundario: Color(0xFFD7E2D9),
    acento: ColoresCampo.acentoHoja,
    apoyo: ColoresCampo.acentoHoja,
    sobreAcento: ColoresCampo.fondoProfundo,
    acentoTexto: ColoresCampo.acentoHoja,
    exito: ColoresCampo.acentoHoja,
    alerta: ColoresCampo.acentoAmbar,
    error: ColoresCampo.acentoRojo,
    info: Color(0xFF8CCBF2),
    superficie2: Color(0xFF1C2320),
    acentoContenedor: Color(0xFF1B3A22),
    sobreAcentoContenedor: Color(0xFFCBF5CB),
    acentoHover: Color(0xFFA8EBA8),
    grafito: Color(0xFF1C2320),
    sobreGrafito: Color(0xFFFFFFFF),
    ambar: ColoresCampo.acentoAmbar,
    sobreAmbar: Color(0xFF000000),
    ambarContenedor: Color(0xFF3A2C00),
    sobreAmbarContenedor: Color(0xFFFFE3A3),
    rellenoInfo: Color(0xFF8CCBF2),
    infoContenedor: Color(0xFF0E2A3B),
    sobreInfoContenedor: Color(0xFFC6E6FA),
    rellenoError: Color(0xFFFF9494),
    pinUbicacion: Color(0xFFFF6B5E),
    errorContenedor: Color(0xFF3D1214),
    sobreErrorContenedor: Color(0xFFFFC9C9),
    papel: Color(0xFFFFE680),
    papel2: Color(0xFFFFDA55),
    papelDoblez: Color(0xFFE8C13E),
    sobrePapel: Color(0xFF000000),
    cabecera: Color(0xFF24562F),
    sobreCabecera: Color(0xFFFFFFFF),
    sobreCabeceraSecundario: ColoresCampo.sobreVerdeProfundoSecundario,
    navegacionActiva: Color(0xFF1B3A22),
    sobreNavegacionActiva: Color(0xFFCBF5CB),
    etiquetaNavegacionActiva: ColoresCampo.textoPrincipal,
    estrella: ColoresCampo.dorado,
  );

  /// Fondo tonal y texto de un chip para el rol de color [rol]
  /// ([exito], [acentoTexto], [alerta], [error] o [info]); cualquier otro
  /// rol cae en el chip neutro. Todos los pares cumplen AA.
  ({Color fondo, Color texto}) contenedorDe(Color rol) {
    if (rol == alerta) {
      return (fondo: ambarContenedor, texto: sobreAmbarContenedor);
    }
    if (rol == error) {
      return (fondo: errorContenedor, texto: sobreErrorContenedor);
    }
    if (rol == info) {
      return (fondo: infoContenedor, texto: sobreInfoContenedor);
    }
    if (rol == exito || rol == acentoTexto) {
      return (fondo: acentoContenedor, texto: sobreAcentoContenedor);
    }
    return (fondo: superficie2, texto: textoSecundario);
  }

  /// La paleta de [modo] para [flavor]: cada flavor tiene su propio claro
  /// ([claroCliente] o [claroOperador], ADR 0029); el oscuro es común a los
  /// dos.
  static PaletaCampo deModo(
    ModoVisualCampo modo, {
    Flavor flavor = Flavor.operador,
  }) => switch (modo) {
    ModoVisualCampo.claro =>
      flavor == Flavor.cliente ? claroCliente : claroOperador,
    ModoVisualCampo.oscuro => oscuro,
  };

  @override
  PaletaCampo copyWith({
    Brightness? brillo,
    Color? fondo,
    Color? superficie,
    Color? superficieElevada,
    Color? borde,
    Color? bordeFuerte,
    Color? bordeTarjeta,
    Color? texto,
    Color? textoSecundario,
    Color? acento,
    Color? apoyo,
    Color? sobreAcento,
    Color? acentoTexto,
    Color? exito,
    Color? alerta,
    Color? error,
    Color? info,
    Color? superficie2,
    Color? acentoContenedor,
    Color? sobreAcentoContenedor,
    Color? acentoHover,
    Color? grafito,
    Color? sobreGrafito,
    Color? ambar,
    Color? sobreAmbar,
    Color? ambarContenedor,
    Color? sobreAmbarContenedor,
    Color? rellenoInfo,
    Color? infoContenedor,
    Color? sobreInfoContenedor,
    Color? rellenoError,
    Color? pinUbicacion,
    Color? errorContenedor,
    Color? sobreErrorContenedor,
    Color? papel,
    Color? papel2,
    Color? papelDoblez,
    Color? sobrePapel,
    Color? cabecera,
    Color? sobreCabecera,
    Color? sobreCabeceraSecundario,
    Color? navegacionActiva,
    Color? sobreNavegacionActiva,
    Color? etiquetaNavegacionActiva,
    Color? estrella,
    Color? esqueleto,
    Color? esqueletoBrillo,
  }) {
    return PaletaCampo(
      brillo: brillo ?? this.brillo,
      fondo: fondo ?? this.fondo,
      superficie: superficie ?? this.superficie,
      superficieElevada: superficieElevada ?? this.superficieElevada,
      borde: borde ?? this.borde,
      bordeFuerte: bordeFuerte ?? this.bordeFuerte,
      bordeTarjeta: bordeTarjeta ?? this.bordeTarjeta,
      texto: texto ?? this.texto,
      textoSecundario: textoSecundario ?? this.textoSecundario,
      acento: acento ?? this.acento,
      apoyo: apoyo ?? this.apoyo,
      sobreAcento: sobreAcento ?? this.sobreAcento,
      acentoTexto: acentoTexto ?? this.acentoTexto,
      exito: exito ?? this.exito,
      alerta: alerta ?? this.alerta,
      error: error ?? this.error,
      info: info ?? this.info,
      superficie2: superficie2 ?? this.superficie2,
      acentoContenedor: acentoContenedor ?? this.acentoContenedor,
      sobreAcentoContenedor:
          sobreAcentoContenedor ?? this.sobreAcentoContenedor,
      acentoHover: acentoHover ?? this.acentoHover,
      grafito: grafito ?? this.grafito,
      sobreGrafito: sobreGrafito ?? this.sobreGrafito,
      ambar: ambar ?? this.ambar,
      sobreAmbar: sobreAmbar ?? this.sobreAmbar,
      ambarContenedor: ambarContenedor ?? this.ambarContenedor,
      sobreAmbarContenedor: sobreAmbarContenedor ?? this.sobreAmbarContenedor,
      rellenoInfo: rellenoInfo ?? this.rellenoInfo,
      infoContenedor: infoContenedor ?? this.infoContenedor,
      sobreInfoContenedor: sobreInfoContenedor ?? this.sobreInfoContenedor,
      rellenoError: rellenoError ?? this.rellenoError,
      pinUbicacion: pinUbicacion ?? this.pinUbicacion,
      errorContenedor: errorContenedor ?? this.errorContenedor,
      sobreErrorContenedor: sobreErrorContenedor ?? this.sobreErrorContenedor,
      papel: papel ?? this.papel,
      papel2: papel2 ?? this.papel2,
      papelDoblez: papelDoblez ?? this.papelDoblez,
      sobrePapel: sobrePapel ?? this.sobrePapel,
      cabecera: cabecera ?? this.cabecera,
      sobreCabecera: sobreCabecera ?? this.sobreCabecera,
      sobreCabeceraSecundario:
          sobreCabeceraSecundario ?? this.sobreCabeceraSecundario,
      navegacionActiva: navegacionActiva ?? this.navegacionActiva,
      sobreNavegacionActiva:
          sobreNavegacionActiva ?? this.sobreNavegacionActiva,
      etiquetaNavegacionActiva:
          etiquetaNavegacionActiva ?? this.etiquetaNavegacionActiva,
      estrella: estrella ?? this.estrella,
      esqueleto: esqueleto ?? this.esqueleto,
      esqueletoBrillo: esqueletoBrillo ?? this.esqueletoBrillo,
    );
  }

  @override
  PaletaCampo lerp(ThemeExtension<PaletaCampo>? other, double t) {
    if (other is! PaletaCampo) return this;
    Color mezcla(Color a, Color b) => Color.lerp(a, b, t)!;
    return PaletaCampo(
      brillo: t < 0.5 ? brillo : other.brillo,
      fondo: mezcla(fondo, other.fondo),
      superficie: mezcla(superficie, other.superficie),
      superficieElevada: mezcla(superficieElevada, other.superficieElevada),
      borde: mezcla(borde, other.borde),
      bordeFuerte: mezcla(bordeFuerte, other.bordeFuerte),
      bordeTarjeta: mezcla(bordeTarjeta, other.bordeTarjeta),
      texto: mezcla(texto, other.texto),
      textoSecundario: mezcla(textoSecundario, other.textoSecundario),
      acento: mezcla(acento, other.acento),
      apoyo: mezcla(apoyo, other.apoyo),
      sobreAcento: mezcla(sobreAcento, other.sobreAcento),
      acentoTexto: mezcla(acentoTexto, other.acentoTexto),
      exito: mezcla(exito, other.exito),
      alerta: mezcla(alerta, other.alerta),
      error: mezcla(error, other.error),
      info: mezcla(info, other.info),
      superficie2: mezcla(superficie2, other.superficie2),
      acentoContenedor: mezcla(acentoContenedor, other.acentoContenedor),
      sobreAcentoContenedor: mezcla(
        sobreAcentoContenedor,
        other.sobreAcentoContenedor,
      ),
      acentoHover: mezcla(acentoHover, other.acentoHover),
      grafito: mezcla(grafito, other.grafito),
      sobreGrafito: mezcla(sobreGrafito, other.sobreGrafito),
      ambar: mezcla(ambar, other.ambar),
      sobreAmbar: mezcla(sobreAmbar, other.sobreAmbar),
      ambarContenedor: mezcla(ambarContenedor, other.ambarContenedor),
      sobreAmbarContenedor: mezcla(
        sobreAmbarContenedor,
        other.sobreAmbarContenedor,
      ),
      rellenoInfo: mezcla(rellenoInfo, other.rellenoInfo),
      infoContenedor: mezcla(infoContenedor, other.infoContenedor),
      sobreInfoContenedor: mezcla(
        sobreInfoContenedor,
        other.sobreInfoContenedor,
      ),
      rellenoError: mezcla(rellenoError, other.rellenoError),
      pinUbicacion: mezcla(pinUbicacion, other.pinUbicacion),
      errorContenedor: mezcla(errorContenedor, other.errorContenedor),
      sobreErrorContenedor: mezcla(
        sobreErrorContenedor,
        other.sobreErrorContenedor,
      ),
      papel: mezcla(papel, other.papel),
      papel2: mezcla(papel2, other.papel2),
      papelDoblez: mezcla(papelDoblez, other.papelDoblez),
      sobrePapel: mezcla(sobrePapel, other.sobrePapel),
      cabecera: mezcla(cabecera, other.cabecera),
      sobreCabecera: mezcla(sobreCabecera, other.sobreCabecera),
      sobreCabeceraSecundario: mezcla(
        sobreCabeceraSecundario,
        other.sobreCabeceraSecundario,
      ),
      navegacionActiva: mezcla(navegacionActiva, other.navegacionActiva),
      sobreNavegacionActiva: mezcla(
        sobreNavegacionActiva,
        other.sobreNavegacionActiva,
      ),
      etiquetaNavegacionActiva: mezcla(
        etiquetaNavegacionActiva,
        other.etiquetaNavegacionActiva,
      ),
      estrella: mezcla(estrella, other.estrella),
      esqueleto: Color.lerp(esqueleto, other.esqueleto, t),
      esqueletoBrillo: Color.lerp(esqueletoBrillo, other.esqueletoBrillo, t),
    );
  }
}

/// Acceso corto a la paleta del tema activo. Sin la extensión en el tema
/// (un `MaterialApp` pelado en un test) cae en la paleta de modo campo.
extension PaletaContextoCampo on BuildContext {
  PaletaCampo get paleta =>
      Theme.of(this).extension<PaletaCampo>() ?? PaletaCampo.oscuro;
}

/// Ámbar del foco de un campo de texto de las páginas de edición del perfil.
extension FocoAmbarPaleta on PaletaCampo {
  /// Línea o borde del campo enfocado, cursor y manijas: ≥ 3:1 sobre el
  /// fondo y la superficie en claro (`ambarFocoClaro`) y `acentoAmbar` en
  /// oscuro.
  Color get focoAmbar => brillo == Brightness.dark
      ? ColoresCampo.acentoAmbar
      : ColoresCampo.ambarFocoClaro;

  /// Fondo de la selección de texto: el mismo ámbar a media opacidad, para
  /// que el texto seleccionado siga leyéndose.
  Color get seleccionAmbar => focoAmbar.withValues(alpha: 0.35);
}

/// El botón principal (ADR 0057): naranja `#FF6A00` con texto e ícono
/// blancos, igual en los dos flavors y los dos temas. Es un rol propio, no
/// [PaletaCampo.ambar]: el ámbar sigue en lo que pide atención (contadores,
/// pines, marcas de elegido, el «+» de la cabecera).
extension BotonPrincipalPaleta on PaletaCampo {
  /// Relleno del botón principal.
  Color get botonPrincipal => ColoresCampo.naranjaBoton;

  /// Texto e ícono sobre [botonPrincipal].
  Color get sobreBotonPrincipal => ColoresCampo.sobreNaranjaBoton;

  /// Relleno al presionar: [botonPrincipal] oscurecido.
  Color get botonPrincipalPresionado => ColoresCampo.naranjaBotonPresionado;

  /// Capa de estado del botón principal: oscurece el naranja al presionar
  /// y, a medias, con foco o el puntero encima (en vez del blanco que
  /// derivaría Material de [sobreBotonPrincipal]).
  WidgetStateProperty<Color?> get capaBotonPrincipal =>
      WidgetStateProperty.resolveWith((estados) {
        if (estados.contains(WidgetState.disabled)) return null;
        if (estados.contains(WidgetState.pressed)) {
          return botonPrincipalPresionado;
        }
        if (estados.contains(WidgetState.hovered) ||
            estados.contains(WidgetState.focused)) {
          return botonPrincipalPresionado.withValues(alpha: 0.5);
        }
        return null;
      });
}
