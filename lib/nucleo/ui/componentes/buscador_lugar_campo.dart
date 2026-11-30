import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../paleta_campo.dart';
import '../tema_campo.dart';
import '../tipografia_campo.dart';
import '../tokens_campo.dart';

/// Un resultado de [BuscadorLugarCampo]: el nombre en negrita y, debajo,
/// dónde queda («Localidad · Ángel Sandoval · Santa Cruz»).
@immutable
class ResultadoBuscadorCampo {
  const ResultadoBuscadorCampo({
    required this.titulo,
    this.detalle,
    this.icono = Icons.place_outlined,
  });

  final String titulo;
  final String? detalle;
  final IconData icono;
}

/// Molécula «buscador de lugar»: un campo de búsqueda de 48 o más con la
/// lupa a la izquierda y «Borrar la búsqueda» a la derecha (cuando hay
/// texto), y debajo, mientras tiene el foco, la lista de [resultados] (filas
/// de 56 con el nombre 14/700 y el [ResultadoBuscadorCampo.detalle] 13 en el
/// tono secundario) o el [aviso] («Sin resultados para «Xyz»»).
///
/// La lista flota sobre lo que haya debajo (otra parte del mapa o el
/// formulario) en la capa superior de la pantalla, con el ancho del campo, y
/// se acorta para no quedar bajo el teclado: lo que no entra se desplaza.
/// «Buscar» en el teclado elige el primer resultado.
///
/// No busca: el texto sale por [alCambiar] y los resultados llegan armados.
/// [texto] es el contenido del campo (al elegir, el nombre del lugar; al
/// limpiar, vacío). Con [sobreMapa] lleva la sombra de un control flotante.
class BuscadorLugarCampo extends StatefulWidget {
  const BuscadorLugarCampo({
    required this.texto,
    required this.marcador,
    required this.etiqueta,
    required this.etiquetaLimpiar,
    required this.alCambiar,
    required this.alElegir,
    this.resultados = const [],
    this.aviso,
    this.ayudaAviso,
    this.etiquetaResultados,
    this.alLimpiar,
    this.sobreMapa = false,
    super.key,
  });

  final String texto;

  /// Texto de ayuda dentro del campo vacío.
  final String marcador;

  /// Nombre del campo para el lector de pantalla.
  final String etiqueta;
  final String etiquetaLimpiar;
  final ValueChanged<String> alCambiar;

  /// Índice del resultado elegido en [resultados].
  final ValueChanged<int> alElegir;
  final List<ResultadoBuscadorCampo> resultados;

  /// Se muestra en lugar de la lista cuando no hay [resultados] (sin
  /// coincidencias o un fallo); nulo, nada.
  final String? aviso;

  /// Segunda línea del [aviso], qué probar.
  final String? ayudaAviso;

  /// Resumen que anuncia el lector de pantalla al cambiar la lista («3
  /// lugares encontrados»).
  final String? etiquetaResultados;

  /// Al borrar; por defecto, [alCambiar] con el texto vacío.
  final VoidCallback? alLimpiar;
  final bool sobreMapa;

  /// Alto de cada fila de resultado.
  static const double altoFila = ObjetivoTactilCampo.guantes;

  @override
  State<BuscadorLugarCampo> createState() => _BuscadorLugarCampoState();
}

class _BuscadorLugarCampoState extends State<BuscadorLugarCampo> {
  late final TextEditingController _texto = TextEditingController(
    text: widget.texto,
  );
  final _foco = FocusNode(debugLabel: 'buscador-lugar');
  final _portal = OverlayPortalController();
  final _enlace = LayerLink();
  final _claveCaja = GlobalKey();
  late bool _vacio = widget.texto.isEmpty;

  @override
  void initState() {
    super.initState();
    _foco.addListener(_alCambiarFoco);
    _texto.addListener(_alEditar);
    _portal.show();
  }

  @override
  void didUpdateWidget(BuscadorLugarCampo anterior) {
    super.didUpdateWidget(anterior);
    if (widget.texto != _texto.text) {
      _texto.value = TextEditingValue(
        text: widget.texto,
        selection: TextSelection.collapsed(offset: widget.texto.length),
      );
    }
  }

  @override
  void dispose() {
    _foco.dispose();
    _texto.dispose();
    super.dispose();
  }

  void _alCambiarFoco() => setState(() {});

  /// Redibuja el botón de borrar cuando el texto pasa de vacío a lleno.
  void _alEditar() {
    final vacio = _texto.text.isEmpty;
    if (vacio != _vacio) setState(() => _vacio = vacio);
  }

  bool get _abierta =>
      _foco.hasFocus && (widget.resultados.isNotEmpty || widget.aviso != null);

  void _limpiar() {
    _texto.clear();
    final limpiar = widget.alLimpiar;
    if (limpiar != null) {
      limpiar();
    } else {
      widget.alCambiar('');
    }
    _foco.requestFocus();
  }

  void _elegir(int i) {
    HapticaCampo.seleccion();
    widget.alElegir(i);
  }

  @override
  Widget build(BuildContext context) {
    final paleta = context.paleta;
    final tema = context.temaCampo;
    final forma = BorderRadius.circular(tema.radioCampoFormulario);
    final enfocado = _foco.hasFocus;
    return OverlayPortal(
      controller: _portal,
      overlayChildBuilder: _lista,
      child: CompositedTransformTarget(
        link: _enlace,
        child: DecoratedBox(
          key: _claveCaja,
          decoration: BoxDecoration(
            color: paleta.superficie,
            borderRadius: forma,
            border: Border.all(
              color: enfocado ? paleta.acento : paleta.bordeFuerte,
              width: enfocado ? tema.bordeFocoCampo : 1,
            ),
            boxShadow: widget.sobreMapa
                ? ElevacionCampo.sombras(paleta, 1)
                : const [],
          ),
          child: ConstrainedBox(
            constraints: const BoxConstraints(
              minHeight: ObjetivoTactilCampo.minimo,
            ),
            child: Row(
              children: [
                const SizedBox(width: EspaciadoCampo.m),
                ExcludeSemantics(
                  child: Icon(
                    Icons.search_rounded,
                    color: paleta.textoSecundario,
                  ),
                ),
                const SizedBox(width: EspaciadoCampo.s),
                Expanded(
                  child: Semantics(
                    label: widget.etiqueta,
                    child: TextField(
                      key: const ValueKey('buscador-lugar-texto'),
                      controller: _texto,
                      focusNode: _foco,
                      onChanged: widget.alCambiar,
                      onSubmitted: (_) {
                        if (widget.resultados.isNotEmpty) _elegir(0);
                      },
                      textInputAction: TextInputAction.search,
                      textAlignVertical: TextAlignVertical.center,
                      textCapitalization: TextCapitalization.words,
                      inputFormatters: [LengthLimitingTextInputFormatter(60)],
                      style: TipografiaCampo.cuerpo.copyWith(
                        color: paleta.texto,
                      ),
                      cursorColor: paleta.acento,
                      decoration: InputDecoration(
                        hintText: widget.marcador,
                        hintStyle: TipografiaCampo.cuerpo.copyWith(
                          color: paleta.textoSecundario,
                        ),
                        hintMaxLines: 2,
                        border: InputBorder.none,
                        enabledBorder: InputBorder.none,
                        focusedBorder: InputBorder.none,
                        filled: false,
                        isDense: true,
                        contentPadding: const EdgeInsets.symmetric(
                          vertical: EspaciadoCampo.m,
                        ),
                      ),
                    ),
                  ),
                ),
                // El lugar del botón queda reservado aunque no haya texto: si
                // no, el marcador (que sigue midiéndose con texto) se parte
                // en dos líneas al aparecer el botón y la caja crece.
                if (_vacio)
                  const SizedBox(width: ObjetivoTactilCampo.minimo)
                else
                  IconButton(
                    key: const ValueKey('buscador-lugar-limpiar'),
                    tooltip: widget.etiquetaLimpiar,
                    padding: EdgeInsets.zero,
                    // 48 exactos: el relleno de objetivo táctil del tema
                    // agrandaría la caja al aparecer el botón.
                    style: IconButton.styleFrom(
                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    ),
                    constraints: const BoxConstraints(
                      minWidth: ObjetivoTactilCampo.minimo,
                      minHeight: ObjetivoTactilCampo.minimo,
                    ),
                    icon: Icon(
                      Icons.close_rounded,
                      color: paleta.textoSecundario,
                    ),
                    onPressed: _limpiar,
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  /// La lista flotante bajo el campo, en la capa superior.
  Widget _lista(BuildContext context) {
    if (!_abierta) return const SizedBox.shrink();
    final caja = _claveCaja.currentContext?.findRenderObject();
    if (caja is! RenderBox || !caja.hasSize) return const SizedBox.shrink();
    final paleta = context.paleta;
    final medios = MediaQuery.of(context);
    const separacion = EspaciadoCampo.xs;
    final abajo = caja.localToGlobal(Offset(0, caja.size.height)).dy;
    // Lo que queda entre el campo y el teclado (o el borde de la pantalla).
    final disponible =
        medios.size.height -
        medios.viewInsets.bottom -
        medios.padding.bottom -
        abajo -
        separacion -
        EspaciadoCampo.s;
    final alto = math.max(BuscadorLugarCampo.altoFila, disponible);
    final forma = BorderRadius.circular(RadioCampo.tarjetaCompacta);
    final resultados = widget.resultados;
    return Positioned(
      left: 0,
      top: 0,
      child: CompositedTransformFollower(
        link: _enlace,
        showWhenUnlinked: false,
        targetAnchor: Alignment.bottomLeft,
        offset: const Offset(0, separacion),
        // Tocar la lista no cuenta como tocar fuera del campo.
        child: TextFieldTapRegion(
          child: SizedBox(
            width: caja.size.width,
            child: ConstrainedBox(
              constraints: BoxConstraints(maxHeight: alto),
              child: Semantics(
                key: const ValueKey('buscador-lugar-lista'),
                container: true,
                liveRegion: true,
                label: widget.etiquetaResultados,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    borderRadius: forma,
                    boxShadow: ElevacionCampo.sombras(paleta, 2),
                  ),
                  child: Material(
                    color: paleta.superficie,
                    shape: RoundedRectangleBorder(
                      borderRadius: forma,
                      side: BorderSide(color: paleta.borde),
                    ),
                    clipBehavior: Clip.antiAlias,
                    child: resultados.isEmpty
                        ? _Aviso(texto: widget.aviso!, ayuda: widget.ayudaAviso)
                        : ListView.separated(
                            padding: const EdgeInsets.symmetric(
                              vertical: EspaciadoCampo.xs,
                            ),
                            shrinkWrap: true,
                            keyboardDismissBehavior:
                                ScrollViewKeyboardDismissBehavior.manual,
                            itemCount: resultados.length,
                            separatorBuilder: (_, _) => Divider(
                              height: 1,
                              thickness: 1,
                              indent: EspaciadoCampo.l + 22 + EspaciadoCampo.m,
                              color: paleta.borde,
                            ),
                            itemBuilder: (context, i) => _Fila(
                              key: ValueKey('buscador-lugar-resultado-$i'),
                              resultado: resultados[i],
                              alTocar: () => _elegir(i),
                            ),
                          ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _Fila extends StatelessWidget {
  const _Fila({required this.resultado, required this.alTocar, super.key});

  final ResultadoBuscadorCampo resultado;
  final VoidCallback alTocar;

  @override
  Widget build(BuildContext context) {
    final paleta = context.paleta;
    final detalle = resultado.detalle;
    return Semantics(
      button: true,
      label: detalle == null
          ? resultado.titulo
          : '${resultado.titulo}, $detalle',
      excludeSemantics: true,
      child: InkWell(
        onTap: alTocar,
        child: ConstrainedBox(
          constraints: const BoxConstraints(
            minHeight: BuscadorLugarCampo.altoFila,
          ),
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: EspaciadoCampo.l,
              vertical: EspaciadoCampo.s,
            ),
            child: Row(
              children: [
                Icon(resultado.icono, size: 22, color: paleta.acentoTexto),
                const SizedBox(width: EspaciadoCampo.m),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        resultado.titulo,
                        style: TipografiaCampo.etiquetaCampo.copyWith(
                          color: paleta.texto,
                        ),
                      ),
                      if (detalle != null)
                        Text(
                          detalle,
                          style: TipografiaCampo.ayuda.copyWith(
                            color: paleta.textoSecundario,
                          ),
                        ),
                    ],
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

class _Aviso extends StatelessWidget {
  const _Aviso({required this.texto, this.ayuda});

  final String texto;
  final String? ayuda;

  @override
  Widget build(BuildContext context) {
    final paleta = context.paleta;
    return SingleChildScrollView(
      key: const ValueKey('buscador-lugar-aviso'),
      padding: const EdgeInsets.symmetric(
        horizontal: EspaciadoCampo.l,
        vertical: EspaciadoCampo.m,
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            Icons.search_off_rounded,
            size: 22,
            color: paleta.textoSecundario,
          ),
          const SizedBox(width: EspaciadoCampo.m),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  texto,
                  style: TipografiaCampo.etiquetaCampo.copyWith(
                    color: paleta.texto,
                  ),
                ),
                if (ayuda != null)
                  Text(
                    ayuda!,
                    style: TipografiaCampo.ayuda.copyWith(
                      color: paleta.textoSecundario,
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
