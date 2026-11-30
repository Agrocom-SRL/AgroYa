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
/// lo que un campo de formulario. Cada cuadro mide 56 de alto como mínimo,
/// con radio de campo (14), la etiqueta pequeña arriba junto a un chevron
/// que indica que se toca y el valor en grande (año y día en mono, el mes
/// con su nombre completo si cabe o abreviado); sin elegir, «—».
///
/// Tocar un cuadro abre una hoja modal (`mostrarHojaInferiorCampo`, con su
/// asa) de alto [fraccionHojaFecha] de la pantalla como mucho, con scroll si
/// no cabe: los años del rango, la rejilla de meses de 4×3 o la de días de 7
/// columnas bajo L…D del año y el mes a la vista. Fuera de [primerDia] …
/// [ultimoDia] las casillas se ven tenues y no reaccionan; la elegida lleva
/// `acentoContenedor`, borde de 2 en el acento y negrita. Elegir cierra la
/// hoja y entrega el valor nuevo por [alCambiar].
///
/// No guarda estado: lo elegido llega por [valor] y vive en quien lo usa (el
/// cubit). La coherencia al cambiar año o mes la resuelve [FechaEnCuadros]
/// (el día se acerca al válido más próximo). Con el texto ampliado (más de
/// 1,3×) los cuadros se apilan a todo el ancho y las rejillas de la hoja
/// van de a 3 meses y de a 4 días con su día de la semana: nada se corta al
/// 200 %.
///
/// Cada cuadro es un botón que anuncia «Año, 2027. Cambiar» (o «Día, sin
/// elegir. Elegir»); cada día de la hoja, su fecha completa («lunes 8 de
/// febrero de 2027»), y cada mes, «febrero de 2027».
class SelectorFechaTresCuadrosCampo extends StatelessWidget {
  const SelectorFechaTresCuadrosCampo({
    required this.primerDia,
    required this.ultimoDia,
    required this.valor,
    required this.alCambiar,
    required this.etiqueta,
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

  /// Prefijo de las claves de los cuadros (`<prefijo>-cuadro-anio`, `-mes`,
  /// `-dia`), para distinguir dos selectores en la misma pantalla.
  final String prefijoClave;

  /// Clave de la casilla de cada día en la hoja; `null` usa
  /// `calendario-dia-<año>-<mes>-<día>`.
  final Key? Function(DateTime dia)? claveDia;

  DateTime get _primero => _sinHora(primerDia);
  DateTime get _ultimo => _sinHora(ultimoDia);

  void _cambiar(FechaEnCuadros nuevo) {
    if (nuevo != valor) alCambiar(nuevo);
  }

  Future<void> _abrirAnio(BuildContext context) async {
    final elegido = await _mostrarHoja<int>(
      context,
      titulo: AppLocalizations.of(context).componentesFechaHojaAnio,
      contenido: (c) =>
          _HojaAnios(primero: _primero, ultimo: _ultimo, elegido: valor.anio),
    );
    if (elegido != null) _cambiar(valor.conAnio(elegido, _primero, _ultimo));
  }

  Future<void> _abrirMes(BuildContext context) async {
    final anio = valor.anioVista(_primero, _ultimo);
    final elegido = await _mostrarHoja<int>(
      context,
      titulo: AppLocalizations.of(context).componentesFechaHojaMes('$anio'),
      contenido: (c) => _HojaMeses(
        anio: anio,
        primero: _primero,
        ultimo: _ultimo,
        elegido: valor.anio == anio ? valor.mes : null,
      ),
    );
    if (elegido != null) _cambiar(valor.conMes(elegido, _primero, _ultimo));
  }

  Future<void> _abrirDia(BuildContext context) async {
    final l10n = AppLocalizations.of(context);
    final mes = DateTime(
      valor.anioVista(_primero, _ultimo),
      valor.mesVista(_primero, _ultimo),
    );
    final elegido = await _mostrarHoja<DateTime>(
      context,
      titulo: l10n.componentesFechaHojaDia(
        l10n.componentesMesDeAnio(
          l10n.componentesMesLargo('${mes.month}'),
          '${mes.year}',
        ),
      ),
      cabecera: const _InicialesSemana(),
      contenido: (c) => _HojaDias(
        mes: mes,
        primero: _primero,
        ultimo: _ultimo,
        elegido: valor.fecha,
        claveDia: claveDia,
      ),
    );
    if (elegido != null) _cambiar(FechaEnCuadros.de(elegido));
  }

  Future<T?> _mostrarHoja<T>(
    BuildContext context, {
    required String titulo,
    required WidgetBuilder contenido,
    Widget? cabecera,
  }) {
    return mostrarHojaInferiorCampo<T>(
      context: context,
      fraccionAltoMaximo: fraccionHojaFecha,
      desplazable: false,
      builder: (c) {
        final paleta = c.paleta;
        // Con el texto ampliado no hay cabecera de días de la semana (cada
        // casilla lleva el suyo) y el título se desplaza con las opciones:
        // fijo comería casi toda la media pantalla.
        final ampliado = _ampliado(c);
        final encabezado = [
          Text(
            etiqueta,
            style: TipografiaCampo.minimo.copyWith(
              color: paleta.textoSecundario,
            ),
          ),
          const SizedBox(height: EspaciadoCampo.xs),
          Semantics(
            header: true,
            child: Text(
              titulo,
              style: TipografiaCampo.tituloSeccion.copyWith(
                color: paleta.texto,
              ),
            ),
          ),
          const SizedBox(height: EspaciadoCampo.m),
        ];
        if (ampliado) {
          return SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [...encabezado, contenido(c)],
            ),
          );
        }
        // Título y cabecera fijos; solo las opciones se desplazan.
        return Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            ...encabezado,
            if (cabecera != null) ...[
              cabecera,
              const SizedBox(height: EspaciadoCampo.xs),
            ],
            Flexible(child: SingleChildScrollView(child: contenido(c))),
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final ampliado = _ampliado(context);
    final anio = valor.anio;
    final mes = valor.mes;
    final dia = valor.dia;
    final cuadros = [
      _Cuadro(
        key: ValueKey('$prefijoClave-cuadro-anio'),
        etiqueta: l10n.componentesCalendarioAnio,
        valor: anio == null ? null : '$anio',
        mono: true,
        onTap: () => _abrirAnio(context),
      ),
      _Cuadro(
        key: ValueKey('$prefijoClave-cuadro-mes'),
        etiqueta: l10n.componentesCalendarioMes,
        valor: mes == null
            ? null
            : _mayuscula(l10n.componentesMesLargo('$mes')),
        valorCorto: mes == null
            ? null
            : _mayuscula(l10n.componentesMesCorto('$mes')),
        valorSemantico: mes == null ? null : l10n.componentesMesLargo('$mes'),
        mono: false,
        onTap: () => _abrirMes(context),
      ),
      _Cuadro(
        key: ValueKey('$prefijoClave-cuadro-dia'),
        etiqueta: l10n.componentesCalendarioDia,
        valor: dia == null ? null : '$dia',
        mono: true,
        onTap: () => _abrirDia(context),
      ),
    ];
    return Semantics(
      container: true,
      label: etiqueta,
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

DateTime _sinHora(DateTime f) => DateTime(f.year, f.month, f.day);

bool _ampliado(BuildContext context) =>
    MediaQuery.textScalerOf(context).scale(10) > 13;

String _mayuscula(String s) =>
    s.isEmpty ? s : '${s[0].toUpperCase()}${s.substring(1)}';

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
/// [valorCorto] existe, se usa cuando [valor] no cabe en una línea.
class _Cuadro extends StatelessWidget {
  const _Cuadro({
    required this.etiqueta,
    required this.valor,
    required this.mono,
    required this.onTap,
    this.valorCorto,
    this.valorSemantico,
    super.key,
  });

  final String etiqueta;
  final String? valor;
  final String? valorCorto;
  final String? valorSemantico;
  final bool mono;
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
              color: valor == null ? paleta.textoSecundario : paleta.texto,
              fontFeatures: const [FontFeature.tabularFigures()],
            );
    final semantica = valor == null
        ? l10n.componentesFechaCuadroVacio(etiqueta)
        : l10n.componentesFechaCuadro(etiqueta, valorSemantico ?? valor!);
    return Semantics(
      button: true,
      label: semantica,
      onTap: onTap,
      excludeSemantics: true,
      child: Material(
        color: paleta.superficie,
        shape: RoundedRectangleBorder(
          borderRadius: forma,
          side: BorderSide(color: paleta.bordeFuerte),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: ConstrainedBox(
            constraints: const BoxConstraints(
              minHeight: ObjetivoTactilCampo.guantes,
            ),
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: EspaciadoCampo.m,
                vertical: EspaciadoCampo.xs + 2,
              ),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          etiqueta,
                          style: TipografiaCampo.minimo.copyWith(
                            color: paleta.textoSecundario,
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
                  LayoutBuilder(
                    builder: (context, restricciones) {
                      final texto = _queCabe(
                        context,
                        restricciones.maxWidth,
                        estiloValor,
                      );
                      return AnimatedSwitcher(
                        duration: MovimientoCampo.duracion(
                          context,
                          MovimientoCampo.rapida,
                        ),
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
