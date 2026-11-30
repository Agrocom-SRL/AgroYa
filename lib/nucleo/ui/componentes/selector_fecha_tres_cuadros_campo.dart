import 'dart:math' as math;

import 'package:date_picker_plus/date_picker_plus.dart';
import 'package:flutter/material.dart';

import '../../../l10n/app_localizations.dart';
import '../paleta_campo.dart';
import '../tema_campo.dart';
import '../tipografia_campo.dart';
import '../tokens_campo.dart';
import 'fecha_en_cuadros.dart';
import 'hoja_inferior_campo.dart';

export 'fecha_en_cuadros.dart';

/// Parte de la pantalla que ocupa como mucho cada hoja de opciones.
const fraccionHojaFecha = 0.5;

/// Molécula «fecha en tres cuadros»: una fila «Año | Mes | Día» que ocupa
/// lo que un campo de formulario. Cada cuadro es una superficie blanca de
/// radio 14 con borde de 1 y la sombra de tarjeta del catálogo, 56 de alto
/// como mínimo: arriba un ícono pequeño y la etiqueta en el acento, debajo
/// el valor grande en grafito (año y día en mono 20/700, el mes con su
/// nombre completo si cabe o abreviado) y un chevron que indica que se
/// toca; sin elegir, «—» tenue. Mientras su hoja está abierta, el cuadro
/// lleva borde de 2 en el acento.
///
/// Tocar un cuadro abre una hoja modal (`mostrarHojaInferiorCampo`, con su
/// asa) de alto [fraccionHojaFecha] de la pantalla como mucho, con el
/// calendario de `date_picker_plus` que corresponde: `YearsPicker`,
/// `MonthPicker` del año a la vista o `DaysPicker` del mes a la vista (la
/// semana empieza el lunes), acotados a [primerDia] … [ultimoDia] y
/// tematizados solo con tokens (ver [temaCalendarioCampo]). Si el
/// calendario no cabe, se desplaza bajo el título fijo. Elegir cierra la
/// hoja y entrega el valor nuevo por [alCambiar].
///
/// No guarda estado de negocio: lo elegido llega por [valor] y vive en
/// quien lo usa (el cubit). La coherencia al cambiar año o mes la resuelve
/// [FechaEnCuadros] (el día se acerca al válido más próximo). Con el texto
/// ampliado (más de 1,3×) los cuadros se apilan a todo el ancho y las
/// filas del calendario crecen con el texto.
///
/// Cada cuadro es un botón que anuncia «Año, 2027. Cambiar» (o «Día, sin
/// elegir. Elegir»); cada día del calendario, su fecha completa, y cada
/// mes, «febrero de 2027».
class SelectorFechaTresCuadrosCampo extends StatefulWidget {
  const SelectorFechaTresCuadrosCampo({
    required this.primerDia,
    required this.ultimoDia,
    required this.valor,
    required this.alCambiar,
    required this.etiqueta,
    this.hoy,
    this.prefijoClave = 'fecha',
    this.claveDia,
    super.key,
  });

  /// El primer día que se puede elegir (la hora no cuenta).
  final DateTime primerDia;

  /// El último día que se puede elegir (la hora no cuenta).
  final DateTime ultimoDia;

  /// Lo elegido hasta ahora.
  final FechaEnCuadros valor;

  /// Un cambio de año, mes o día (solo si cambia algo).
  final ValueChanged<FechaEnCuadros> alCambiar;

  /// Qué fecha es («Fecha deseada»): agrupa los tres cuadros para el lector
  /// de pantalla y encabeza cada hoja.
  final String etiqueta;

  /// El día de hoy, que el calendario marca con un anillo; `null` usa el
  /// reloj del dispositivo.
  final DateTime? hoy;

  /// Prefijo de las claves de los cuadros (`<prefijo>-cuadro-anio`, `-mes`,
  /// `-dia`), para distinguir dos selectores en la misma pantalla.
  final String prefijoClave;

  /// Clave de la casilla de cada día del calendario; `null` usa
  /// `calendario-dia-<año>-<mes>-<día>`.
  final Key? Function(DateTime dia)? claveDia;

  @override
  State<SelectorFechaTresCuadrosCampo> createState() =>
      _SelectorFechaTresCuadrosCampoState();
}

/// Qué cuadro tiene su hoja abierta.
enum _Parte { anio, mes, dia }

class _SelectorFechaTresCuadrosCampoState
    extends State<SelectorFechaTresCuadrosCampo> {
  _Parte? _abierta;

  FechaEnCuadros get _valor => widget.valor;
  DateTime get _primero => _sinHora(widget.primerDia);
  DateTime get _ultimo => _sinHora(widget.ultimoDia);
  DateTime get _hoy => _sinHora(widget.hoy ?? DateTime.now());

  void _cambiar(FechaEnCuadros nuevo) {
    if (nuevo != _valor) widget.alCambiar(nuevo);
  }

  /// El primer día del mes de [anio]/[mes], sin salir del rango (los
  /// calendarios exigen que lo que muestran esté dentro).
  DateTime _vista(int anio, int mes) {
    final f = DateTime(anio, mes);
    if (f.isBefore(_primero)) return _primero;
    if (f.isAfter(_ultimo)) return _ultimo;
    return f;
  }

  /// La fecha elegida, solo si el calendario la puede mostrar.
  DateTime? get _elegidaEnRango {
    final f = _valor.fecha;
    if (f == null || f.isBefore(_primero) || f.isAfter(_ultimo)) return null;
    return f;
  }

  Future<void> _abrir(_Parte parte) async {
    final l10n = AppLocalizations.of(context);
    final anio = _valor.anioVista(_primero, _ultimo);
    final mes = _valor.mesVista(_primero, _ultimo);
    final elegida = _elegidaEnRango;
    final tema = temaCalendarioCampo(context);
    final fila = _altoFila(context);
    final filaMes = math.max(fila, _altoFilaMes);
    // Los años van de a 12 por página (3×4) desde el primero del rango. Con
    // una sola página no hacen falta cabecera ni flechas, y solo se muestran
    // las filas con años del rango: el resto de la rejilla queda recortado.
    final anios = _ultimo.year - _primero.year + 1;
    final unaPagina = anios <= 12;
    final filasAnio = unaPagina ? (anios / 3).ceil() : 4;
    // El día (o el mes) al que se desplaza la hoja al abrir si no cabe
    // entera: el elegido o el primero elegible del mes a la vista.
    final vistaDia = _vista(anio, mes);
    final diaObjetivo =
        elegida != null &&
            elegida.year == vistaDia.year &&
            elegida.month == vistaDia.month
        ? elegida
        : vistaDia;
    final claveObjetivo = GlobalKey();
    setState(() => _abierta = parte);
    final DateTime? resultado = await _mostrarHoja(
      titulo: switch (parte) {
        _Parte.anio => l10n.componentesFechaHojaAnio,
        _Parte.mes => l10n.componentesFechaHojaMes,
        _Parte.dia => l10n.componentesFechaHojaDia,
      },
      alto: switch (parte) {
        _Parte.dia => _altoCabecera + 7 * fila,
        _Parte.mes => _altoCabecera + 4 * filaMes,
        _Parte.anio => (unaPagina ? 0 : _altoCabecera) + filasAnio * filaMes,
      },
      objetivo: parte == _Parte.anio ? null : claveObjetivo,
      calendario: (c) => switch (parte) {
        _Parte.anio => ClipRect(
          child: OverflowBox(
            alignment: Alignment.topCenter,
            minHeight: (unaPagina ? 0 : _altoCabecera) + 4 * filaMes,
            maxHeight: (unaPagina ? 0 : _altoCabecera) + 4 * filaMes,
            child: YearsPicker(
              minDate: _primero,
              maxDate: _ultimo,
              displayedDate: DateTime(anio),
              selectedDate: _valor.anio == null ? null : DateTime(_valor.anio!),
              currentDate: _hoy,
              theme: unaPagina
                  ? tema.copyWith(
                      headerTheme: tema.headerTheme!.copyWith(
                        enableHeader: false,
                      ),
                    )
                  : tema,
              cellBuilder: (context, celda) => switch (celda) {
                YearCell(:final year) => KeyedSubtree(
                  key: ValueKey('calendario-anio-$year'),
                  child: celda.child,
                ),
                _ => celda.child,
              },
              onDateSelected: (d) => Navigator.of(c).pop(d),
            ),
          ),
        ),
        _Parte.mes => MonthPicker(
          minDate: _primero,
          maxDate: _ultimo,
          displayedDate: _vista(anio, mes),
          selectedDate: _valor.mes == null
              ? null
              : DateTime(_valor.anio!, _valor.mes!),
          currentDate: _hoy,
          theme: tema,
          cellBuilder: (context, celda) => switch (celda) {
            MonthCell(:final year, :final month) => KeyedSubtree(
              key: ValueKey('calendario-mes-$year-$month'),
              child: year == vistaDia.year && month == vistaDia.month
                  ? KeyedSubtree(key: claveObjetivo, child: celda.child)
                  : celda.child,
            ),
            _ => celda.child,
          },
          onDateSelected: (d) => Navigator.of(c).pop(d),
        ),
        _Parte.dia => DaysPicker(
          minDate: _primero,
          maxDate: _ultimo,
          displayedDate: _vista(anio, mes),
          selectedDate: elegida,
          currentDate: _hoy,
          theme: tema,
          cellBuilder: (context, celda) => switch (celda) {
            DayCell(:final day) => KeyedSubtree(
              key:
                  widget.claveDia?.call(day) ??
                  ValueKey(
                    'calendario-dia-${day.year}-${day.month}-${day.day}',
                  ),
              child: day == diaObjetivo
                  ? KeyedSubtree(key: claveObjetivo, child: celda.child)
                  : celda.child,
            ),
            _ => celda.child,
          },
          onDateSelected: (d) => Navigator.of(c).pop(d),
        ),
      },
    );
    if (!mounted) return;
    setState(() => _abierta = null);
    if (resultado == null) return;
    _cambiar(switch (parte) {
      _Parte.anio => _valor.conAnio(resultado.year, _primero, _ultimo),
      _Parte.mes =>
        (_valor.anio == resultado.year
                ? _valor
                : _valor.conAnio(resultado.year, _primero, _ultimo))
            .conMes(resultado.month, _primero, _ultimo),
      _Parte.dia => FechaEnCuadros.de(resultado),
    });
  }

  /// La hoja: «Fecha deseada» 12/700 en el acento y el título 17/800 fijos
  /// arriba; debajo, el calendario de [alto] con scroll si no cabe.
  Future<DateTime?> _mostrarHoja({
    required String titulo,
    required double alto,
    required WidgetBuilder calendario,
    GlobalKey? objetivo,
  }) {
    return mostrarHojaInferiorCampo<DateTime>(
      context: context,
      fraccionAltoMaximo: fraccionHojaFecha,
      desplazable: false,
      builder: (c) {
        final paleta = c.paleta;
        return Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              widget.etiqueta,
              style: TipografiaCampo.etiqueta.copyWith(
                color: paleta.acentoTexto,
              ),
            ),
            const SizedBox(height: EspaciadoCampo.xs / 2),
            Semantics(
              header: true,
              child: Text(
                titulo,
                style: TipografiaCampo.tituloSeccion.copyWith(
                  color: paleta.texto,
                ),
              ),
            ),
            const SizedBox(height: EspaciadoCampo.s),
            Flexible(
              child: _DesplazaAlObjetivo(
                objetivo: objetivo,
                child: SingleChildScrollView(
                  // Siete columnas de cifras en mono no caben al 200 %: el
                  // calendario escala su texto hasta 1,6× (el título y los
                  // cuadros sí llegan al 200 %).
                  child: MediaQuery.withClampedTextScaling(
                    maxScaleFactor: escalaMaximaCalendario,
                    child: SizedBox(height: alto, child: calendario(c)),
                  ),
                ),
              ),
            ),
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final ampliado = _ampliado(context);
    final anio = _valor.anio;
    final mes = _valor.mes;
    final dia = _valor.dia;
    final prefijo = widget.prefijoClave;
    final cuadros = [
      _Cuadro(
        key: ValueKey('$prefijo-cuadro-anio'),
        icono: Icons.calendar_today_rounded,
        etiqueta: l10n.componentesCalendarioAnio,
        valor: anio == null ? null : '$anio',
        mono: true,
        abierto: _abierta == _Parte.anio,
        onTap: () => _abrir(_Parte.anio),
      ),
      _Cuadro(
        key: ValueKey('$prefijo-cuadro-mes'),
        icono: Icons.calendar_view_month_rounded,
        etiqueta: l10n.componentesCalendarioMes,
        valor: mes == null
            ? null
            : _mayuscula(l10n.componentesMesLargo('$mes')),
        valorCorto: mes == null
            ? null
            : _mayuscula(l10n.componentesMesCorto('$mes')),
        valorSemantico: mes == null ? null : l10n.componentesMesLargo('$mes'),
        mono: false,
        abierto: _abierta == _Parte.mes,
        onTap: () => _abrir(_Parte.mes),
      ),
      _Cuadro(
        key: ValueKey('$prefijo-cuadro-dia'),
        icono: Icons.event_rounded,
        etiqueta: l10n.componentesCalendarioDia,
        valor: dia == null ? null : '$dia',
        mono: true,
        abierto: _abierta == _Parte.dia,
        onTap: () => _abrir(_Parte.dia),
      ),
    ];
    return Semantics(
      container: true,
      label: widget.etiqueta,
      explicitChildNodes: true,
      child: ampliado
          ? Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (final (i, c) in cuadros.indexed) ...[
                  if (i > 0) const SizedBox(height: EspaciadoCampo.s),
                  c,
                ],
              ],
            )
          // Sin `IntrinsicHeight`: el valor del mes elige su largo con un
          // `LayoutBuilder`. Los tres cuadros miden lo mismo (56 de mínimo).
          : Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                for (final (i, c) in cuadros.indexed) ...[
                  if (i > 0) const SizedBox(width: EspaciadoCampo.s),
                  Expanded(flex: i == 1 ? 4 : 3, child: c),
                ],
              ],
            ),
    );
  }
}

/// Al abrir, desplaza el scroll de la hoja hasta dejar [objetivo] (el día
/// elegido) a la vista, sin animación: la hoja ya entra con la suya.
class _DesplazaAlObjetivo extends StatefulWidget {
  const _DesplazaAlObjetivo({required this.objetivo, required this.child});

  final GlobalKey? objetivo;
  final Widget child;

  @override
  State<_DesplazaAlObjetivo> createState() => _DesplazaAlObjetivoState();
}

class _DesplazaAlObjetivoState extends State<_DesplazaAlObjetivo> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final contexto = widget.objetivo?.currentContext;
      if (!mounted || contexto == null) return;
      Scrollable.ensureVisible(contexto, alignment: 0.5);
    });
  }

  @override
  Widget build(BuildContext context) => widget.child;
}

/// Alto de la cabecera del calendario (flechas de 44 y su margen).
const double _altoCabecera = 52;

/// Alto mínimo de una fila de meses o años.
const double _altoFilaMes = 52;

/// Escala de texto máxima dentro del calendario de la hoja.
const double escalaMaximaCalendario = 1.6;

/// Alto de una fila de días: 44 como mínimo y más con el texto ampliado.
double _altoFila(BuildContext context) => math.max(
  44,
  MediaQuery.textScalerOf(
        context,
      ).clamp(maxScaleFactor: escalaMaximaCalendario).scale(16) *
      1.75,
);

DateTime _sinHora(DateTime f) => DateTime(f.year, f.month, f.day);

bool _ampliado(BuildContext context) =>
    MediaQuery.textScalerOf(context).scale(10) > 13;

String _mayuscula(String s) =>
    s.isEmpty ? s : '${s[0].toUpperCase()}${s.substring(1)}';

/// El tema de los calendarios de `date_picker_plus` hecho solo con tokens:
/// cabecera en Manrope 17/700 con flechas de 44 en el acento; días de la
/// semana L…D (empieza el lunes) en 12/700 secundario; cifras en JetBrains
/// Mono; la casilla elegida rellena del acento con el texto en
/// `sobreAcento`, hoy con anillo de 1,5 en el acento y los días fuera del
/// rango tenues. Casillas de radio 12 con 3 de aire alrededor.
DatePickerPlusTheme temaCalendarioCampo(BuildContext context) {
  final paleta = context.paleta;
  final forma = BorderRadius.circular(RadioCampo.chip);
  final elegida = BoxDecoration(color: paleta.acento, borderRadius: forma);
  final hoy = BoxDecoration(
    borderRadius: forma,
    border: Border.all(color: paleta.acento, width: 1.5),
  );
  const sinFondo = BoxDecoration();
  final tinta = InkResponseTheme(
    borderRadius: forma,
    containedInkWell: true,
    highlightShape: BoxShape.rectangle,
    splashColor: paleta.acentoContenedor,
    highlightColor: paleta.acentoContenedor,
  );
  TextStyle cifra(double tamano) => TipografiaCampo.cifraDato.copyWith(
    fontSize: tamano,
    fontWeight: FontWeight.w600,
    color: paleta.texto,
    fontFeatures: const [FontFeature.tabularFigures()],
  );
  final palabra = TipografiaCampo.etiquetaCampo.copyWith(
    fontSize: 15,
    color: paleta.texto,
  );
  const aire = EdgeInsets.all(3);
  final flecha = paleta.acentoTexto;
  return DatePickerPlusTheme(
    locale: Localizations.localeOf(context),
    headerTheme: HeaderTheme(
      leadingDateTextStyle: TipografiaCampo.tituloSeccion.copyWith(
        fontWeight: FontWeight.w700,
        color: paleta.texto,
      ),
      forwardArrowWidget: Icon(
        Icons.chevron_right_rounded,
        color: flecha,
        size: 24,
      ),
      backwardArrowWidget: Icon(
        Icons.chevron_left_rounded,
        color: flecha,
        size: 24,
      ),
      forwardButtonWidth: ObjetivoTactilCampo.minimo - 4,
      backwardButtonWidth: ObjetivoTactilCampo.minimo - 4,
      forwardButtonHeight: ObjetivoTactilCampo.minimo - 4,
      backwardButtonHeight: ObjetivoTactilCampo.minimo - 4,
      forwardButtonDecoration: ShapeDecoration(
        shape: RoundedRectangleBorder(
          borderRadius: forma,
          side: BorderSide(color: paleta.borde),
        ),
      ),
      backwardButtonDecoration: ShapeDecoration(
        shape: RoundedRectangleBorder(
          borderRadius: forma,
          side: BorderSide(color: paleta.borde),
        ),
      ),
      arrowButtonsSpace: EspaciadoCampo.s,
      headerPadding: const EdgeInsetsDirectional.only(bottom: EspaciadoCampo.s),
    ),
    daysPickerTheme: DaysPickerTheme(
      daysOfTheWeekTheme: DaysOfTheWeekTheme(
        startOfWeek: DateTime.monday,
        weekdayLength: WeekdayLength.narrow,
        textStyle: TipografiaCampo.etiqueta.copyWith(
          color: paleta.textoSecundario,
        ),
      ),
      enabledCellsTextStyle: cifra(16),
      enabledCellsDecoration: sinFondo,
      disabledCellsTextStyle: cifra(16).copyWith(color: paleta.bordeFuerte),
      disabledCellsDecoration: sinFondo,
      currentDateTextStyle: cifra(
        16,
      ).copyWith(color: paleta.acentoTexto, fontWeight: FontWeight.w700),
      currentDateDecoration: hoy,
      selectedCellTextStyle: cifra(
        16,
      ).copyWith(color: paleta.sobreAcento, fontWeight: FontWeight.w800),
      selectedCellDecoration: elegida,
      cellsPadding: aire,
      inkResponseTheme: tinta,
    ),
    monthsPickerTheme: MonthsPickerTheme(
      enabledCellsTextStyle: palabra,
      enabledCellsDecoration: sinFondo,
      disabledCellsTextStyle: palabra.copyWith(color: paleta.bordeFuerte),
      disabledCellsDecoration: sinFondo,
      currentDateTextStyle: palabra.copyWith(color: paleta.acentoTexto),
      currentDateDecoration: hoy,
      selectedCellTextStyle: palabra.copyWith(
        color: paleta.sobreAcento,
        fontWeight: FontWeight.w800,
      ),
      selectedCellDecoration: elegida,
      cellsPadding: aire,
      inkResponseTheme: tinta,
    ),
    yearsPickerTheme: YearsPickerTheme(
      enabledCellsTextStyle: cifra(17),
      enabledCellsDecoration: sinFondo,
      disabledCellsTextStyle: cifra(17).copyWith(color: paleta.bordeFuerte),
      disabledCellsDecoration: sinFondo,
      currentDateTextStyle: cifra(17).copyWith(color: paleta.acentoTexto),
      currentDateDecoration: hoy,
      selectedCellTextStyle: cifra(
        17,
      ).copyWith(color: paleta.sobreAcento, fontWeight: FontWeight.w800),
      selectedCellDecoration: elegida,
      cellsPadding: aire,
      inkResponseTheme: tinta,
    ),
  );
}

/// Un cuadro de la fila: superficie de radio 14 con borde de 1 y sombra de
/// tarjeta (borde de 2 en el acento mientras su hoja está abierta), ícono
/// de 14 y etiqueta 12/700 en el acento con el chevron a la derecha, y el
/// valor debajo en grafito (20/700 mono, o 17/800 el mes). Si [valorCorto]
/// existe, se usa cuando [valor] no cabe en una línea.
class _Cuadro extends StatelessWidget {
  const _Cuadro({
    required this.icono,
    required this.etiqueta,
    required this.valor,
    required this.mono,
    required this.abierto,
    required this.onTap,
    this.valorCorto,
    this.valorSemantico,
    super.key,
  });

  final IconData icono;
  final String etiqueta;
  final String? valor;
  final String? valorCorto;
  final String? valorSemantico;
  final bool mono;
  final bool abierto;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final paleta = context.paleta;
    final tema = context.temaCampo;
    final forma = BorderRadius.circular(tema.radioCampoFormulario);
    final estiloValor =
        (mono ? TipografiaCampo.cifraMedia : TipografiaCampo.tituloSeccion)
            .copyWith(
              color: valor == null ? paleta.bordeFuerte : paleta.texto,
              fontFeatures: const [FontFeature.tabularFigures()],
            );
    final semantica = valor == null
        ? l10n.componentesFechaCuadroVacio(etiqueta)
        : l10n.componentesFechaCuadro(etiqueta, valorSemantico ?? valor!);
    final duracion = MovimientoCampo.duracion(context, MovimientoCampo.rapida);
    return Semantics(
      button: true,
      label: semantica,
      onTap: onTap,
      excludeSemantics: true,
      child: AnimatedContainer(
        duration: duracion,
        curve: MovimientoCampo.entrada,
        decoration: BoxDecoration(
          color: paleta.superficie,
          borderRadius: forma,
          border: Border.all(
            color: abierto ? paleta.acento : paleta.borde,
            width: abierto ? 2 : 1,
          ),
          boxShadow: ElevacionCampo.sombras(paleta, 1),
        ),
        child: Material(
          type: MaterialType.transparency,
          borderRadius: forma,
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: onTap,
            child: ConstrainedBox(
              constraints: const BoxConstraints(
                minHeight: ObjetivoTactilCampo.guantes,
              ),
              child: Padding(
                // Con el borde de 2 el contenido no se mueve: se descuenta.
                padding: EdgeInsets.symmetric(
                  horizontal: EspaciadoCampo.m - (abierto ? 1 : 0),
                  vertical: EspaciadoCampo.s - (abierto ? 1 : 0),
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        Icon(icono, size: 14, color: paleta.acentoTexto),
                        const SizedBox(width: EspaciadoCampo.xs),
                        Expanded(
                          child: Text(
                            etiqueta,
                            style: TipografiaCampo.etiqueta.copyWith(
                              color: paleta.acentoTexto,
                            ),
                          ),
                        ),
                        Icon(
                          Icons.expand_more_rounded,
                          size: 18,
                          color: paleta.textoSecundario,
                        ),
                      ],
                    ),
                    const SizedBox(height: EspaciadoCampo.xs / 2),
                    LayoutBuilder(
                      builder: (context, restricciones) {
                        final texto = _queCabe(
                          context,
                          restricciones.maxWidth,
                          estiloValor,
                        );
                        return AnimatedSwitcher(
                          duration: duracion,
                          switchInCurve: MovimientoCampo.entrada,
                          switchOutCurve: MovimientoCampo.salida,
                          layoutBuilder: (actual, previos) => Stack(
                            alignment: Alignment.centerLeft,
                            children: [...previos, ?actual],
                          ),
                          child: Text(
                            texto,
                            key: ValueKey(texto),
                            style: estiloValor,
                          ),
                        );
                      },
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  /// El valor completo si cabe en una línea de [ancho]; si no, el corto.
  String _queCabe(BuildContext context, double ancho, TextStyle estilo) {
    final completo =
        valor ?? AppLocalizations.of(context).componentesFechaSinElegir;
    final corto = valorCorto;
    if (corto == null || !ancho.isFinite) return completo;
    final medida = TextPainter(
      text: TextSpan(text: completo, style: estilo),
      textScaler: MediaQuery.textScalerOf(context),
      textDirection: Directionality.of(context),
      maxLines: 1,
    )..layout();
    final cabe = medida.width <= ancho;
    medida.dispose();
    return cabe ? completo : corto;
  }
}

/// «lunes 8 de febrero de 2027».
String _fechaCompleta(AppLocalizations l10n, DateTime d) =>
    l10n.componentesFechaCompleta(
      l10n.componentesDiaSemanaLargo('${d.weekday}'),
      d.day,
      l10n.componentesMesLargo('${d.month}'),
      '${d.year}',
    );

/// Un cuadro de la fila: borde de campo, etiqueta 12/600 con el chevron a
/// la derecha y el valor (20/700 mono, o 17/800 el mes) debajo. Si

/// Los años del rango, de a 3 por fila.
class _HojaAnios extends StatelessWidget {
  const _HojaAnios({
    required this.primero,
    required this.ultimo,
    required this.elegido,
  });

  final DateTime primero;
  final DateTime ultimo;
  final int? elegido;

  @override
  Widget build(BuildContext context) {
    return _Rejilla(
      columnas: 3,
      casillas: [
        for (var a = primero.year; a <= ultimo.year; a++)
          _Casilla(
            key: ValueKey('calendario-anio-$a'),
            texto: '$a',
            mono: true,
            semantica: '$a',
            seleccionada: a == elegido,
            onTap: () => Navigator.of(context).pop(a),
          ),
      ],
    );
  }
}

/// Los 12 meses del [anio] en 4×3 (3×4 con el texto ampliado).
class _HojaMeses extends StatelessWidget {
  const _HojaMeses({
    required this.anio,
    required this.primero,
    required this.ultimo,
    required this.elegido,
  });

  final int anio;
  final DateTime primero;
  final DateTime ultimo;
  final int? elegido;

  /// El mes tiene al menos un día elegible.
  bool _elegible(int mes) {
    final inicio = DateTime(anio, mes);
    final fin = DateTime(anio, mes + 1, 0);
    return !fin.isBefore(primero) && !inicio.isAfter(ultimo);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return _Rejilla(
      columnas: _ampliado(context) ? 3 : 4,
      casillas: [
        for (var m = 1; m <= 12; m++)
          _Casilla(
            key: ValueKey('calendario-mes-$anio-$m'),
            texto: _mayuscula(l10n.componentesMesCorto('$m')),
            semantica: l10n.componentesMesDeAnio(
              l10n.componentesMesLargo('$m'),
              '$anio',
            ),
            seleccionada: m == elegido,
            onTap: _elegible(m) ? () => Navigator.of(context).pop(m) : null,
          ),
      ],
    );
  }
}

/// Los días del [mes]: iniciales de la semana (L…D, la semana empieza el
/// lunes) y la rejilla de 7 columnas, con huecos para que el día 1 caiga en
/// su columna. Con el texto ampliado, 4 columnas sin huecos y el día de la
/// semana en cada casilla. Si el día elegido queda fuera de la vista de la
/// hoja, se desplaza hasta él al abrir.
class _HojaDias extends StatefulWidget {
  const _HojaDias({
    required this.mes,
    required this.primero,
    required this.ultimo,
    required this.elegido,
    required this.claveDia,
  });

  final DateTime mes;
  final DateTime primero;
  final DateTime ultimo;
  final DateTime? elegido;
  final Key? Function(DateTime)? claveDia;

  @override
  State<_HojaDias> createState() => _HojaDiasState();
}

class _HojaDiasState extends State<_HojaDias> {
  final _elegidaKey = GlobalKey();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final contexto = _elegidaKey.currentContext;
      if (contexto == null || !mounted) return;
      Scrollable.ensureVisible(contexto, alignment: 0.5);
    });
  }

  bool _elegible(DateTime d) =>
      !d.isBefore(widget.primero) && !d.isAfter(widget.ultimo);

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final ampliado = _ampliado(context);
    final mes = widget.mes;
    final elegido = widget.elegido;
    final cantidad = diasDelMes(mes.year, mes.month);
    final dias = [
      for (var d = 1; d <= cantidad; d++) DateTime(mes.year, mes.month, d),
    ];
    final casillas = [
      for (final d in dias)
        KeyedSubtree(
          key: d == elegido ? _elegidaKey : null,
          child: _Casilla(
            key:
                widget.claveDia?.call(d) ??
                ValueKey('calendario-dia-${d.year}-${d.month}-${d.day}'),
            texto: '${d.day}',
            mono: true,
            apoyo: ampliado
                ? l10n.componentesDiaSemanaCorto('${d.weekday}')
                : null,
            semantica: _fechaCompleta(l10n, d),
            seleccionada: d == elegido,
            onTap: _elegible(d) ? () => Navigator.of(context).pop(d) : null,
          ),
        ),
    ];
    if (ampliado) return _Rejilla(columnas: 4, casillas: casillas);
    return _Rejilla(
      columnas: 7,
      huecos: dias.first.weekday - 1,
      casillas: casillas,
    );
  }
}

/// Las iniciales L…D sobre la rejilla de días (la semana empieza el lunes);
/// con el texto ampliado no se muestran: cada casilla lleva su día.
class _InicialesSemana extends StatelessWidget {
  const _InicialesSemana();

  @override
  Widget build(BuildContext context) {
    if (_ampliado(context)) return const SizedBox.shrink();
    final l10n = AppLocalizations.of(context);
    final paleta = context.paleta;
    return ExcludeSemantics(
      child: Row(
        children: [
          for (var i = 1; i <= 7; i++)
            Expanded(
              child: Text(
                l10n.componentesDiaSemanaInicial('$i'),
                textAlign: TextAlign.center,
                style: TipografiaCampo.minimo.copyWith(
                  color: paleta.textoSecundario,
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// Filas de [columnas] casillas del mismo ancho, con [huecos] vacíos antes
/// de la primera.
class _Rejilla extends StatelessWidget {
  const _Rejilla({
    required this.columnas,
    required this.casillas,
    this.huecos = 0,
  });

  final int columnas;
  final int huecos;
  final List<Widget> casillas;

  static const _separacion = EspaciadoCampo.xs;

  @override
  Widget build(BuildContext context) {
    final celdas = <Widget?>[
      for (var i = 0; i < huecos; i++) null,
      ...casillas,
    ];
    final filas = <Widget>[];
    for (var i = 0; i < celdas.length; i += columnas) {
      final fila = [
        for (var j = i; j < i + columnas; j++)
          j < celdas.length ? celdas[j] : null,
      ];
      if (filas.isNotEmpty) filas.add(const SizedBox(height: _separacion));
      filas.add(
        IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (final (n, celda) in fila.indexed) ...[
                if (n > 0) const SizedBox(width: _separacion),
                Expanded(child: celda ?? const SizedBox.shrink()),
              ],
            ],
          ),
        ),
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: filas,
    );
  }
}

/// Una casilla de año, mes o día: 48 de alto como mínimo. Elegida, fondo
/// `acentoContenedor`, borde de 2 en el acento y texto en negrita; sin
/// [onTap], deshabilitada (sin borde, texto tenue y sin reacción).
class _Casilla extends StatelessWidget {
  const _Casilla({
    required this.texto,
    required this.semantica,
    required this.seleccionada,
    required this.onTap,
    this.apoyo,
    this.mono = false,
    super.key,
  });

  final String texto;
  final String? apoyo;
  final String semantica;
  final bool seleccionada;
  final bool mono;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final paleta = context.paleta;
    final habilitada = onTap != null;
    final forma = BorderRadius.circular(RadioCampo.chip);
    final color = seleccionada
        ? paleta.sobreAcentoContenedor
        : habilitada
        ? paleta.texto
        : paleta.bordeFuerte;
    final borde = seleccionada
        ? BorderSide(color: paleta.acento, width: 2)
        : habilitada
        ? BorderSide(color: paleta.borde)
        : BorderSide.none;
    final base = mono
        ? TipografiaCampo.cifraDato
        : TipografiaCampo.etiquetaCampo;
    return Semantics(
      button: true,
      enabled: habilitada,
      selected: seleccionada,
      inMutuallyExclusiveGroup: true,
      label: semantica,
      onTap: onTap,
      excludeSemantics: true,
      child: Material(
        color: seleccionada
            ? paleta.acentoContenedor
            : habilitada
            ? paleta.superficie
            : Colors.transparent,
        shape: RoundedRectangleBorder(borderRadius: forma, side: borde),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: ConstrainedBox(
            constraints: const BoxConstraints(
              minHeight: ObjetivoTactilCampo.minimo,
            ),
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: EspaciadoCampo.xs / 2,
                vertical: EspaciadoCampo.xs,
              ),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  if (apoyo != null)
                    Text(
                      apoyo!,
                      textAlign: TextAlign.center,
                      style: TipografiaCampo.minimo.copyWith(color: color),
                    ),
                  Text(
                    texto,
                    textAlign: TextAlign.center,
                    style: base.copyWith(
                      color: color,
                      fontWeight: seleccionada
                          ? FontWeight.w800
                          : FontWeight.w600,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
