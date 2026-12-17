import 'package:flutter/material.dart';

import '../flavor.dart';
import 'borde_chip_campo.dart';
import 'colores_campo.dart';
import 'paleta_campo.dart';
import 'tipografia_campo.dart';
import 'tokens_campo.dart';

/// Radios, medidas de componentes y familia monoespaciada, como
/// `ThemeExtension`: un widget del catálogo los lee de `Theme.of(context)` en
/// vez de repetir números sueltos. Cada flavor instala la suya: el `operador`
/// la predeterminada (modo campo, ADR 0008) y el `cliente` [TemaCampo.cliente]
/// (handoff «AgroYa Cliente»), así un mismo componente se ve como pide cada
/// app sin que una pantalla declare medidas propias.
@immutable
class TemaCampo extends ThemeExtension<TemaCampo> {
  const TemaCampo({
    this.radioPill = RadioCampo.capsula,
    this.radioTarjetaGrande = RadioCampo.tarjeta,
    this.radioTarjetaChica = RadioCampo.tarjetaCompacta,
    this.radioBadge = 8,
    this.familiaMonoespaciada = 'JetBrains Mono',
    this.radioBotonPrincipal = RadioCampo.capsula,
    this.estiloBotonPrincipal = const TextStyle(
      fontWeight: FontWeight.w700,
      fontSize: 16,
    ),
    this.separacionIconoBoton = 10,
    this.radioBotonSecundario = RadioCampo.capsula,
    this.altoBotonSecundario = ObjetivoTactilCampo.guantes,
    this.bordeBotonSecundario = 1,
    this.secundarioEnAcento = false,
    this.radioCampoFormulario = RadioCampo.media,
    this.bordeFocoCampo = 2,
    this.anchoIndicadorNavegacion = 56,
    this.bordeTarjetaCompacta = 1,
    this.focoAmbar = false,
    this.flavor = Flavor.operador,
  });

  /// El del flavor `cliente`: botón principal de radio 18 y texto 17/800,
  /// secundario de 48 con borde de 1,5 en el acento, campo con foco de 1,5,
  /// indicador de navegación de 64.
  static const TemaCampo cliente = TemaCampo(
    radioBotonPrincipal: RadioCampo.tarjetaCompacta,
    estiloBotonPrincipal: TipografiaCampo.botonPrincipal,
    separacionIconoBoton: EspaciadoCampo.s,
    radioBotonSecundario: RadioCampo.campo,
    altoBotonSecundario: ObjetivoTactilCampo.minimo,
    bordeBotonSecundario: 1.5,
    secundarioEnAcento: true,
    bordeFocoCampo: 1.5,
    anchoIndicadorNavegacion: 64,
    flavor: Flavor.cliente,
  );

  final double radioPill;
  final double radioTarjetaGrande;
  final double radioTarjetaChica;
  final double radioBadge;

  /// JetBrains Mono (ADR 0008, ampliación 14/9/2026 — antes la
  /// monoespaciada nativa del SO, ver `assets/fonts/FUENTES.md`) para datos
  /// técnicos: labels, badges, timestamps, notas de estado de sync.
  final String familiaMonoespaciada;

  /// Radio del botón principal (`BotonPrimarioCampo`).
  final double radioBotonPrincipal;

  /// Etiqueta del botón principal; el color lo pone el botón.
  final TextStyle estiloBotonPrincipal;

  /// Separación entre el ícono y la etiqueta de un botón.
  final double separacionIconoBoton;

  /// Radio y alto mínimo del botón secundario (`BotonSecundarioCampo`).
  final double radioBotonSecundario;
  final double altoBotonSecundario;

  /// Grosor del borde del botón secundario.
  final double bordeBotonSecundario;

  /// El botón secundario va en el color de acento (borde y texto) en vez
  /// del texto principal con borde tenue.
  final bool secundarioEnAcento;

  /// Radio del campo de formulario y grosor de su borde con foco.
  final double radioCampoFormulario;
  final double bordeFocoCampo;

  /// Ancho del indicador del destino activo de la barra inferior.
  final double anchoIndicadorNavegacion;

  /// Grosor del borde de las tarjetas compactas del catálogo (acceso
  /// rápido, miniatura con foto). Con 0 no llevan borde: el cliente apoya la
  /// superficie blanca sobre el fondo, sin contorno.
  final double bordeTarjetaCompacta;

  /// Los campos de texto marcan el foco, el cursor y la selección en ámbar
  /// (`PaletaCampo.focoAmbar`) en vez de en verde. Solo lo activan las
  /// páginas de edición del perfil ([paraPerfil]).
  final bool focoAmbar;

  /// Grosor del borde de las tarjetas y los grupos de filas de las páginas
  /// del perfil, igual en las dos apps y en claro y oscuro.
  static const double bordePagina = 1;

  /// La geometría de las páginas del perfil: botones con el radio chico
  /// [RadioCampo.cuadro] en los dos flavors, nunca cápsula, y foco ámbar en los campos. Los altos de cada app no cambian.
  TemaCampo paraPerfil() => copyWith(
    radioBotonPrincipal: RadioCampo.cuadro,
    radioBotonSecundario: RadioCampo.cuadro,
    focoAmbar: true,
  );

  /// La app que instaló este tema (p. ej. para la vista previa de los temas
  /// en Apariencia).
  final Flavor flavor;

  @override
  TemaCampo copyWith({
    double? radioPill,
    double? radioTarjetaGrande,
    double? radioTarjetaChica,
    double? radioBadge,
    String? familiaMonoespaciada,
    double? radioBotonPrincipal,
    TextStyle? estiloBotonPrincipal,
    double? separacionIconoBoton,
    double? radioBotonSecundario,
    double? altoBotonSecundario,
    double? bordeBotonSecundario,
    bool? secundarioEnAcento,
    double? radioCampoFormulario,
    double? bordeFocoCampo,
    double? anchoIndicadorNavegacion,
    double? bordeTarjetaCompacta,
    bool? focoAmbar,
    Flavor? flavor,
  }) {
    return TemaCampo(
      radioPill: radioPill ?? this.radioPill,
      radioTarjetaGrande: radioTarjetaGrande ?? this.radioTarjetaGrande,
      radioTarjetaChica: radioTarjetaChica ?? this.radioTarjetaChica,
      radioBadge: radioBadge ?? this.radioBadge,
      familiaMonoespaciada: familiaMonoespaciada ?? this.familiaMonoespaciada,
      radioBotonPrincipal: radioBotonPrincipal ?? this.radioBotonPrincipal,
      estiloBotonPrincipal: estiloBotonPrincipal ?? this.estiloBotonPrincipal,
      separacionIconoBoton: separacionIconoBoton ?? this.separacionIconoBoton,
      radioBotonSecundario: radioBotonSecundario ?? this.radioBotonSecundario,
      altoBotonSecundario: altoBotonSecundario ?? this.altoBotonSecundario,
      bordeBotonSecundario: bordeBotonSecundario ?? this.bordeBotonSecundario,
      secundarioEnAcento: secundarioEnAcento ?? this.secundarioEnAcento,
      radioCampoFormulario: radioCampoFormulario ?? this.radioCampoFormulario,
      bordeFocoCampo: bordeFocoCampo ?? this.bordeFocoCampo,
      anchoIndicadorNavegacion:
          anchoIndicadorNavegacion ?? this.anchoIndicadorNavegacion,
      bordeTarjetaCompacta: bordeTarjetaCompacta ?? this.bordeTarjetaCompacta,
      focoAmbar: focoAmbar ?? this.focoAmbar,
      flavor: flavor ?? this.flavor,
    );
  }

  @override
  TemaCampo lerp(ThemeExtension<TemaCampo>? other, double t) {
    // Tokens discretos (radios/nombre de fuente), no hay nada que
    // interpolar entre dos temas "campo" — mismo criterio que
    // `CardThemeData` de Material cuando no anima geometría.
    if (other is! TemaCampo) return this;
    return t < 0.5 ? this : other;
  }
}

/// El [TemaCampo] instalado, o el predeterminado si el tema no lo trae (un
/// `MaterialApp` pelado en una prueba).
extension TemaCampoContexto on BuildContext {
  TemaCampo get temaCampo =>
      Theme.of(this).extension<TemaCampo>() ?? const TemaCampo();

  /// Contorno de una tarjeta compacta según el flavor:
  /// [TemaCampo.bordeTarjetaCompacta] en el color de borde, o ninguno.
  BorderSide get bordeTarjetaCompacta {
    final grosor = temaCampo.bordeTarjetaCompacta;
    return grosor > 0
        ? BorderSide(color: paleta.bordeTarjeta, width: grosor)
        : BorderSide.none;
  }

  /// Contorno de toda tarjeta o grupo de filas de una página del perfil:
  /// el mismo en el cliente y en el operador, en claro y oscuro.
  BorderSide get bordePerfil =>
      BorderSide(color: paleta.bordeTarjeta, width: TemaCampo.bordePagina);
}

/// Construye el `ThemeData` del sistema visual (docs/diseno/sistema-visual.md)
/// para uno de los dos [ModoVisualCampo] y un [Flavor]. Sin argumentos
/// devuelve el modo campo del `operador`, el tema de `app.dart` y de todo el
/// catálogo `*Campo`. Con `flavor: Flavor.cliente` instala el claro del
/// cliente y [TemaCampo.cliente].
abstract final class AgrocomThemeCampo {
  static ThemeData construir({
    ModoVisualCampo modo = ModoVisualCampo.oscuro,
    Flavor flavor = Flavor.operador,
  }) {
    final paleta = PaletaCampo.deModo(modo, flavor: flavor);
    final esCliente = flavor == Flavor.cliente;
    final tema = esCliente ? TemaCampo.cliente : const TemaCampo();
    final guantes = modo == ModoVisualCampo.oscuro;
    final altoBoton = guantes
        ? ObjetivoTactilCampo.guantes
        : ObjetivoTactilCampo.minimo;

    final colorScheme = ColorScheme.fromSeed(
      seedColor: ColoresCampo.verdeHoja,
      brightness: paleta.brillo,
      surface: paleta.fondo,
      onSurface: paleta.texto,
      primary: paleta.acento,
      onPrimary: paleta.sobreAcento,
      error: paleta.error,
      outline: paleta.bordeFuerte,
      outlineVariant: paleta.borde,
      primaryContainer: paleta.acentoContenedor,
      onPrimaryContainer: paleta.sobreAcentoContenedor,
      secondary: paleta.grafito,
      onSecondary: paleta.sobreGrafito,
      tertiary: paleta.ambar,
      onTertiary: paleta.sobreAmbar,
      tertiaryContainer: paleta.ambarContenedor,
      onTertiaryContainer: paleta.sobreAmbarContenedor,
      errorContainer: paleta.errorContenedor,
      onErrorContainer: paleta.sobreErrorContenedor,
      surfaceContainerHighest: paleta.superficie2,
    );

    final forma = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(
        esCliente ? tema.radioBotonPrincipal : RadioCampo.pildora,
      ),
    );
    final formaSecundaria = esCliente
        ? RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(tema.radioBotonSecundario),
          )
        : forma;
    final estiloBoton = esCliente
        ? tema.estiloBotonPrincipal
        : const TextStyle(
            fontFamily: 'Manrope',
            fontWeight: FontWeight.w700,
            fontSize: 16,
          );
    const estiloSecundarioCliente = TextStyle(
      fontFamily: 'Manrope',
      fontWeight: FontWeight.w700,
      fontSize: 15,
    );

    return ThemeData(
      useMaterial3: true,
      brightness: paleta.brillo,
      colorScheme: colorScheme,
      scaffoldBackgroundColor: paleta.fondo,
      materialTapTargetSize: MaterialTapTargetSize.padded,
      fontFamily: 'Manrope',
      textTheme: _textTheme(paleta),
      inputDecorationTheme: _decoracionCampo(paleta, flavor),
      cardTheme: CardThemeData(
        color: paleta.superficie,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(RadioCampo.tarjeta),
          side: BorderSide(color: paleta.bordeTarjeta),
        ),
      ),
      dividerColor: paleta.borde,
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          // El CTA es el 10 % de acento del sistema: naranja con texto
          // blanco en todo botón lleno (ADR 0057).
          backgroundColor: paleta.botonPrincipal,
          foregroundColor: paleta.sobreBotonPrincipal,
          minimumSize: Size(64, altoBoton),
          shape: forma,
          textStyle: estiloBoton,
        ).copyWith(overlayColor: paleta.capaBotonPrincipal),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: esCliente
            ? OutlinedButton.styleFrom(
                foregroundColor: paleta.acentoTexto,
                minimumSize: Size(64, tema.altoBotonSecundario),
                side: BorderSide(
                  color: paleta.acento,
                  width: tema.bordeBotonSecundario,
                ),
                shape: formaSecundaria,
                textStyle: estiloSecundarioCliente,
              )
            : OutlinedButton.styleFrom(
                foregroundColor: paleta.texto,
                minimumSize: Size(64, altoBoton),
                side: BorderSide(color: paleta.bordeFuerte),
                shape: forma,
                textStyle: estiloBoton,
              ),
      ),
      chipTheme: chipTema(paleta, flavor: flavor),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: paleta.superficie,
        indicatorColor: paleta.acentoContenedor,
        iconTheme: WidgetStateProperty.resolveWith(
          (estados) => IconThemeData(
            color: estados.contains(WidgetState.selected)
                ? paleta.sobreAcentoContenedor
                : paleta.textoSecundario,
          ),
        ),
        labelTextStyle: WidgetStateProperty.resolveWith(
          (estados) => TextStyle(
            fontFamily: 'Manrope',
            fontSize: 12,
            fontWeight: estados.contains(WidgetState.selected)
                ? FontWeight.w700
                : FontWeight.w500,
            color: estados.contains(WidgetState.selected)
                ? paleta.texto
                : paleta.textoSecundario,
          ),
        ),
      ),
      navigationRailTheme: NavigationRailThemeData(
        backgroundColor: paleta.superficie,
        indicatorColor: paleta.navegacionActiva,
        selectedIconTheme: IconThemeData(color: paleta.sobreNavegacionActiva),
        unselectedIconTheme: IconThemeData(color: paleta.textoSecundario),
        selectedLabelTextStyle: TextStyle(
          fontFamily: 'Manrope',
          fontWeight: FontWeight.w700,
          color: paleta.etiquetaNavegacionActiva,
        ),
        unselectedLabelTextStyle: TextStyle(
          fontFamily: 'Manrope',
          color: paleta.textoSecundario,
        ),
      ),
      extensions: [tema, paleta],
    );
  }

  /// Caja de un chip de Material: su área táctil, 48 en el cliente y 56 en
  /// el operador (guantes, ADR 0008).
  static double altoChip(Flavor flavor) => flavor == Flavor.cliente
      ? ObjetivoTactilCampo.minimo
      : ObjetivoTactilCampo.guantes;

  /// Lo que lo visible del chip se mete arriba y abajo dentro de su caja:
  /// queda 8 más bajo que el área táctil (40 y 48), como
  /// `OpcionSeleccionableCampo`.
  static const double margenChip = EspaciadoCampo.xs;

  /// Grosor del borde del chip, elegido o no.
  static const double bordeChip = 1.5;

  /// Tema de los `ChoiceChip` y `FilterChip` de Material con el lenguaje de
  /// `OpcionSeleccionableCampo`: superficie con el borde de la paleta;
  /// elegido, green-100 (`acentoContenedor`) con el borde en el acento,
  /// texto y check en `sobreAcentoContenedor` (AAA en los dos temas). El
  /// check queda verde: lo pinta el chip y no admite la marca ámbar. Una
  /// pantalla que pasa sus propios colores (la bandeja) los conserva.
  /// Aspecto único de todo campo de texto: sin caja ni relleno, etiqueta
  /// flotante y línea inferior (el mismo de `CampoFormularioMarketplace`),
  /// para que ningún `TextField` suelto vuelva a verse con caja.
  static InputDecorationTheme _decoracionCampo(
    PaletaCampo paleta,
    Flavor flavor,
  ) {
    UnderlineInputBorder linea(Color color, double ancho) =>
        UnderlineInputBorder(
          borderSide: BorderSide(color: color, width: ancho),
        );
    final foco = flavor == Flavor.cliente ? 1.5 : 2.0;
    return InputDecorationTheme(
      filled: false,
      isDense: false,
      contentPadding: const EdgeInsets.symmetric(vertical: EspaciadoCampo.s),
      border: linea(paleta.bordeFuerte, 1),
      enabledBorder: linea(paleta.bordeFuerte, 1),
      disabledBorder: linea(paleta.borde, 1),
      focusedBorder: linea(paleta.acentoTexto, foco),
      errorBorder: linea(paleta.error, 1.5),
      focusedErrorBorder: linea(paleta.error, 2),
      labelStyle: TextStyle(color: paleta.textoSecundario),
      floatingLabelStyle: TextStyle(color: paleta.acentoTexto),
      hintStyle: TextStyle(color: paleta.textoSecundario),
      errorStyle: TextStyle(color: paleta.error, fontWeight: FontWeight.w600),
      errorMaxLines: 3,
      helperMaxLines: 3,
    );
  }

  static ChipThemeData chipTema(PaletaCampo paleta, {required Flavor flavor}) {
    // Relleno vertical que lleva la etiqueta de una línea (14 × 1,3) a la
    // caja del flavor; el chip suma además el grosor del borde arriba y
    // abajo, por eso el borde mide lo mismo elegido o no (si cambiara, el
    // chip saltaría al elegirlo). Con texto ampliado el chip crece.
    final relleno =
        (altoChip(flavor) -
            TipografiaCampo.etiquetaCampo.fontSize! *
                TipografiaCampo.etiquetaCampo.height! -
            bordeChip * 2) /
        2;
    bool elegido(Set<WidgetState> e) => e.contains(WidgetState.selected);
    bool apagado(Set<WidgetState> e) => e.contains(WidgetState.disabled);
    return ChipThemeData(
      color: WidgetStateProperty.resolveWith(
        (e) => elegido(e)
            ? paleta.acentoContenedor
            : apagado(e)
            ? paleta.superficie2
            : paleta.superficie,
      ),
      side: WidgetStateBorderSide.resolveWith(
        (e) => elegido(e)
            ? BorderSide(color: paleta.acento, width: bordeChip)
            : BorderSide(color: paleta.borde, width: bordeChip),
      ),
      shape: const BordeChipCampo(
        radio: RadioCampo.media,
        margenVertical: margenChip,
      ),
      labelStyle: TipografiaCampo.etiquetaCampo.copyWith(
        color: WidgetStateColor.resolveWith(
          (e) => elegido(e)
              ? paleta.sobreAcentoContenedor
              : apagado(e)
              ? paleta.textoSecundario
              : paleta.texto,
        ),
      ),
      checkmarkColor: paleta.sobreAcentoContenedor,
      iconTheme: IconThemeData(color: paleta.textoSecundario, size: 18),
      showCheckmark: true,
      elevation: 0,
      pressElevation: 0,
      padding: EdgeInsets.symmetric(
        horizontal: EspaciadoCampo.s,
        vertical: relleno,
      ),
      labelPadding: const EdgeInsets.symmetric(horizontal: EspaciadoCampo.xs),
    );
  }

  /// Escala tipográfica de Material mapeada a [TipografiaCampo]: cada rol de
  /// Material apunta a un estilo con nombre del dominio, con el color de la
  /// paleta del modo.
  static TextTheme _textTheme(PaletaCampo paleta) {
    TextStyle con(TextStyle base, {bool secundario = false}) => base.copyWith(
      color: secundario ? paleta.textoSecundario : paleta.texto,
    );
    return TextTheme(
      displaySmall: con(TipografiaCampo.tituloHero),
      headlineMedium: con(TipografiaCampo.tituloPantalla),
      headlineSmall: con(TipografiaCampo.valorDestacado),
      titleSmall: con(TipografiaCampo.etiqueta, secundario: true),
      titleLarge: con(TipografiaCampo.tituloSeccion),
      titleMedium: con(TipografiaCampo.tituloTarjeta),
      bodyLarge: con(TipografiaCampo.cuerpo.copyWith(fontSize: 16)),
      bodyMedium: con(TipografiaCampo.cuerpoSecundario, secundario: true),
      labelLarge: con(TipografiaCampo.tituloTarjeta.copyWith(fontSize: 16)),
      labelSmall: con(TipografiaCampo.rotulo, secundario: true),
    );
  }
}
