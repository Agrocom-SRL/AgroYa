import 'package:flutter/material.dart';

import '../../../l10n/app_localizations.dart';
import '../paleta_campo.dart';
import '../tipografia_campo.dart';
import '../tokens_campo.dart';
import 'opcion_seleccionable_campo.dart';

/// Molécula «calendario en bloques»: elige un día en tres pasos cortos —
/// año, mes y día — para pedir con semanas o meses de anticipación sin
/// recorrer una fila de fechas. Arriba los años del rango en casillas
/// (`OpcionSeleccionableCampo`), luego una rejilla de 4×3 meses con su
/// abreviatura y abajo los días del mes elegido bajo sus iniciales (L a D,
/// la semana empieza el lunes).
///
/// Solo se pueden elegir los días entre [primerDia] y [ultimoDia] (ambos
/// incluidos); los demás y los meses sin ningún día elegible se ven
/// deshabilitados y no reaccionan. No guarda estado de negocio: el día
/// elegido llega por [seleccionado] y sale por [alElegir]. Lo único propio
/// es el año y el mes a la vista, que arrancan en el del [seleccionado] o,
/// sin él, en el de [primerDia].
///
/// Cada día es un botón con su fecha completa para el lector de pantalla
/// («lunes 9 de febrero de 2027»); el elegido lleva fondo
/// `acentoContenedor`, borde de 2 en el acento y la cifra en negrita: no
/// depende solo del color. Con el texto ampliado (más de 1,3×) los meses
/// van de a 3 por fila y los días de a 4 con su día de la semana encima, así
/// nada se corta al 200 %. El cambio de mes es inmediato.
///
/// Con [plegableAlElegir], al elegir un día el calendario se pliega a una
/// fila resumen de 48 o más: ícono, la fecha completa y «Cambiar», que lo
/// vuelve a abrir. Sin día elegido se muestra abierto. Toda la fila es un
/// botón que anuncia «[etiquetaResumen]: lunes 8 de febrero de 2027.
/// Cambiar» (y lo anuncia al plegarse). El cambio de alto dura 160 ms y es
/// un salto con «reducir movimiento».
class CalendarioBloquesCampo extends StatefulWidget {
  const CalendarioBloquesCampo({
    required this.primerDia,
    required this.ultimoDia,
    required this.seleccionado,
    required this.alElegir,
    this.claveDia,
    this.plegableAlElegir = false,
    this.etiquetaResumen,
    super.key,
  }) : assert(
         !plegableAlElegir || etiquetaResumen != null,
         'Un calendario plegable necesita la etiqueta de su resumen.',
       );

  /// El primer día que se puede elegir (la hora no cuenta).
  final DateTime primerDia;

  /// El último día que se puede elegir (la hora no cuenta).
  final DateTime ultimoDia;

  /// El día elegido, o `null`.
  final DateTime? seleccionado;

  /// Un toque en un día elegible.
  final ValueChanged<DateTime> alElegir;

  /// Clave de la casilla de cada día (para pruebas y para desplazarse
  /// hasta él); `null` deja la casilla sin clave.
  final Key? Function(DateTime dia)? claveDia;

  /// Se pliega a una fila resumen al elegir un día.
  final bool plegableAlElegir;

  /// Qué fecha es («Fecha deseada»), para el lector de pantalla en la fila
  /// resumen.
  final String? etiquetaResumen;

  @override
  State<CalendarioBloquesCampo> createState() => _CalendarioBloquesCampoState();
}

DateTime _dia(DateTime f) => DateTime(f.year, f.month, f.day);

/// Primer día del mes de [f].
DateTime _mes(DateTime f) => DateTime(f.year, f.month);

class _CalendarioBloquesCampoState extends State<CalendarioBloquesCampo> {
  late DateTime _visible = _inicial();

  /// Abierto aunque haya un día elegido (tras «Cambiar»).
  late bool _abierto = widget.seleccionado == null;

  DateTime get _primero => _dia(widget.primerDia);
  DateTime get _ultimo => _dia(widget.ultimoDia);

  DateTime _inicial() {
    final elegido = widget.seleccionado;
    if (elegido != null && _enRango(_dia(elegido))) return _mes(elegido);
    return _mes(widget.primerDia);
  }

  bool _enRango(DateTime dia) =>
      !dia.isBefore(_primero) && !dia.isAfter(_ultimo);

  /// El mes tiene al menos un día elegible.
  bool _mesElegible(int anio, int mes) {
    final inicio = DateTime(anio, mes);
    final fin = DateTime(anio, mes + 1, 0);
    return !fin.isBefore(_primero) && !inicio.isAfter(_ultimo);
  }

  @override
  void didUpdateWidget(CalendarioBloquesCampo antes) {
    super.didUpdateWidget(antes);
    final elegido = widget.seleccionado;
    // Sin día elegido no hay nada que resumir.
    if (elegido == null) _abierto = true;
    final cambioElegido =
        elegido != null &&
        (antes.seleccionado == null ||
            _dia(antes.seleccionado!) != _dia(elegido));
    if (cambioElegido && _enRango(_dia(elegido))) {
      _visible = _mes(elegido);
    } else if (!_mesElegible(_visible.year, _visible.month)) {
      // Cambió el rango y el mes a la vista ya no tiene días elegibles.
      _visible = _mes(widget.primerDia);
    }
  }

  void _elegirAnio(int anio) {
    if (anio == _visible.year) return;
    setState(() {
      // Conserva el mes si ese año lo permite; si no, el primero que sí.
      if (_mesElegible(anio, _visible.month)) {
        _visible = DateTime(anio, _visible.month);
      } else {
        final mes = [
          for (var m = 1; m <= 12; m++)
            if (_mesElegible(anio, m)) m,
        ].first;
        _visible = DateTime(anio, mes);
      }
    });
  }

  void _elegirMes(int mes) {
    if (mes == _visible.month) return;
    setState(() => _visible = DateTime(_visible.year, mes));
  }

  void _alElegirDia(DateTime dia) {
    widget.alElegir(dia);
    if (widget.plegableAlElegir) setState(() => _abierto = false);
  }

  @override
  Widget build(BuildContext context) {
    if (!widget.plegableAlElegir) return _calendario(context);
    final elegido = widget.seleccionado;
    final plegado = !_abierto && elegido != null;
    final contenido = plegado
        ? _Resumen(
            etiqueta: widget.etiquetaResumen!,
            dia: _dia(elegido),
            alCambiar: () => setState(() => _abierto = true),
          )
        : _calendario(context);
    // Con «reducir movimiento», un salto. (`AnimatedSize` con duración cero
    // se vuelve a marcar durante su propio layout: no se usa.)
    if (MovimientoCampo.reducido(context)) return contenido;
    return AnimatedSize(
      duration: MovimientoCampo.rapida,
      curve: MovimientoCampo.entrada,
      alignment: Alignment.topCenter,
      child: contenido,
    );
  }

  Widget _calendario(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final ampliado = MediaQuery.textScalerOf(context).scale(10) > 13;
    final anios = [for (var a = _primero.year; a <= _ultimo.year; a++) a];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _Rotulo(l10n.componentesCalendarioAnio),
        Wrap(
          spacing: EspaciadoCampo.s,
          runSpacing: EspaciadoCampo.s,
          children: [
            for (final a in anios)
              OpcionSeleccionableCampo(
                key: ValueKey('calendario-anio-$a'),
                etiqueta: '$a',
                seleccionada: a == _visible.year,
                onTap: () => _elegirAnio(a),
              ),
          ],
        ),
        const SizedBox(height: EspaciadoCampo.l),
        _Rotulo(l10n.componentesCalendarioMes),
        _Rejilla(
          columnas: ampliado ? 3 : 4,
          casillas: [
            for (var m = 1; m <= 12; m++)
              _Casilla(
                key: ValueKey('calendario-mes-${_visible.year}-$m'),
                texto: l10n.componentesMesCorto('$m'),
                semantica: l10n.componentesMesDeAnio(
                  l10n.componentesMesLargo('$m'),
                  '${_visible.year}',
                ),
                seleccionada: m == _visible.month,
                onTap: _mesElegible(_visible.year, m)
                    ? () => _elegirMes(m)
                    : null,
              ),
          ],
        ),
        const SizedBox(height: EspaciadoCampo.l),
        _Rotulo(l10n.componentesCalendarioDia),
        _Dias(
          mes: _visible,
          ampliado: ampliado,
          seleccionado: widget.seleccionado == null
              ? null
              : _dia(widget.seleccionado!),
          elegible: _enRango,
          claveDia: widget.claveDia,
          alElegir: _alElegirDia,
        ),
      ],
    );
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

/// El calendario plegado: ícono, la fecha elegida (14/700) y «Cambiar» en
/// el acento, en una fila de 48 o más que es un solo botón.
class _Resumen extends StatelessWidget {
  const _Resumen({
    required this.etiqueta,
    required this.dia,
    required this.alCambiar,
  });

  final String etiqueta;
  final DateTime dia;
  final VoidCallback alCambiar;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final paleta = context.paleta;
    final fecha = _fechaCompleta(l10n, dia);
    return Semantics(
      button: true,
      liveRegion: true,
      label: l10n.componentesCalendarioResumen(etiqueta, fecha),
      onTap: alCambiar,
      excludeSemantics: true,
      child: Material(
        type: MaterialType.transparency,
        child: InkWell(
          key: const ValueKey('calendario-cambiar'),
          onTap: alCambiar,
          borderRadius: BorderRadius.circular(RadioCampo.chip),
          child: ConstrainedBox(
            constraints: const BoxConstraints(
              minHeight: ObjetivoTactilCampo.minimo,
            ),
            child: Row(
              children: [
                Icon(Icons.event_rounded, color: paleta.acentoTexto),
                const SizedBox(width: EspaciadoCampo.m),
                Expanded(
                  child: Text(
                    fecha,
                    style: TipografiaCampo.etiquetaCampo.copyWith(
                      color: paleta.texto,
                    ),
                  ),
                ),
                const SizedBox(width: EspaciadoCampo.s),
                Text(
                  l10n.componentesCalendarioCambiar,
                  style: TipografiaCampo.etiquetaCampo.copyWith(
                    color: paleta.acentoTexto,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Rótulo de un bloque (12/600, secundario).
class _Rotulo extends StatelessWidget {
  const _Rotulo(this.texto);

  final String texto;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: EspaciadoCampo.s),
      child: Text(
        texto,
        style: TipografiaCampo.minimo.copyWith(
          color: context.paleta.textoSecundario,
        ),
      ),
    );
  }
}

/// Los días del [mes]: iniciales de la semana y la rejilla de 7 columnas,
/// con huecos al principio para que el día 1 caiga en su columna. Con el
/// texto ampliado, 4 columnas sin huecos y el día de la semana en cada
/// casilla.
class _Dias extends StatelessWidget {
  const _Dias({
    required this.mes,
    required this.ampliado,
    required this.seleccionado,
    required this.elegible,
    required this.claveDia,
    required this.alElegir,
  });

  final DateTime mes;
  final bool ampliado;
  final DateTime? seleccionado;
  final bool Function(DateTime) elegible;
  final Key? Function(DateTime)? claveDia;
  final ValueChanged<DateTime> alElegir;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final paleta = context.paleta;
    final cantidad = DateTime(mes.year, mes.month + 1, 0).day;
    final dias = [
      for (var d = 1; d <= cantidad; d++) DateTime(mes.year, mes.month, d),
    ];
    String etiqueta(DateTime d) => _fechaCompleta(l10n, d);
    final casillas = [
      for (final d in dias)
        _Casilla(
          key: claveDia?.call(d),
          texto: '${d.day}',
          apoyo: ampliado
              ? l10n.componentesDiaSemanaCorto('${d.weekday}')
              : null,
          semantica: etiqueta(d),
          seleccionada: d == seleccionado,
          onTap: elegible(d) ? () => alElegir(d) : null,
        ),
    ];
    if (ampliado) return _Rejilla(columnas: 4, casillas: casillas);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ExcludeSemantics(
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
        ),
        const SizedBox(height: EspaciadoCampo.xs),
        _Rejilla(
          columnas: 7,
          huecos: dias.first.weekday - 1,
          casillas: casillas,
        ),
      ],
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

/// Una casilla de mes o de día: 48 de alto como mínimo. Elegida, fondo
/// `acentoContenedor`, borde de 2 en el acento y texto en negrita; sin
/// [onTap], deshabilitada (sin borde y con el texto tenue).
class _Casilla extends StatelessWidget {
  const _Casilla({
    required this.texto,
    required this.semantica,
    required this.seleccionada,
    required this.onTap,
    this.apoyo,
    super.key,
  });

  final String texto;
  final String? apoyo;
  final String semantica;
  final bool seleccionada;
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
                    style: TipografiaCampo.etiquetaCampo.copyWith(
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
