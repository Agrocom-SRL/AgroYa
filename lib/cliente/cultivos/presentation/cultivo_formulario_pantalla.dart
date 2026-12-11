import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../l10n/app_localizations.dart';
import '../../../nucleo/marketplace/ui/campo_formulario_marketplace.dart';
import '../../../nucleo/marketplace/ui/marketplace_ui.dart';
import '../../../nucleo/ui/componentes/componentes_campo.dart';
import '../../../nucleo/ui/paleta_campo.dart';
import '../../../nucleo/ui/tipografia_campo.dart';
import '../../../nucleo/ui/tokens_campo.dart';
import '../../../nucleo/ui/transiciones_campo.dart';
import '../../propiedades/domain/propiedad.dart';
import '../domain/cultivo_sugerido.dart';
import '../domain/cultivos_repositorio.dart';
import 'cultivos_cubit.dart';
import 'texto_de_categoria.dart';

/// Abre el formulario de cultivo sobre el [CultivosCubit] de la página:
/// con [propiedadId] cambia o quita el cultivo de esa propiedad; sin él, el
/// cliente elige la propiedad (agregar). [cultivoInicial] rellena el campo.
Future<void> abrirFormularioCultivo(
  BuildContext context, {
  String? propiedadId,
  String? cultivoInicial,
}) {
  final cubit = context.read<CultivosCubit>();
  return Navigator.of(context).push(
    TransicionesCampo.detalle<void>(
      (_) => BlocProvider.value(
        value: cubit,
        child: CultivoFormularioPantalla(
          propiedadId: propiedadId,
          cultivoInicial: cultivoInicial,
        ),
      ),
    ),
  );
}

/// «Agregar cultivo» y «Cambiar cultivo». El cliente elige la propiedad (las
/// que ya tienen cultivo muestran cuál y avisan que se reemplaza) y escribe
/// el cultivo: el campo sugiere los del catálogo mientras escribe y acepta
/// un texto propio, porque no está limitado al catálogo. Guardar manda el
/// cambio al servidor; con una propiedad que ya tiene cultivo también se
/// puede quitar, con confirmación.
class CultivoFormularioPantalla extends StatefulWidget {
  const CultivoFormularioPantalla({
    this.propiedadId,
    this.cultivoInicial,
    super.key,
  });

  final String? propiedadId;
  final String? cultivoInicial;

  @override
  State<CultivoFormularioPantalla> createState() =>
      _CultivoFormularioPantallaState();
}

class _CultivoFormularioPantallaState extends State<CultivoFormularioPantalla> {
  late final TextEditingController _cultivo;
  String? _propiedadId;

  bool get _edita => widget.propiedadId != null;

  @override
  void initState() {
    super.initState();
    _propiedadId = widget.propiedadId;
    final estado = context.read<CultivosCubit>().state;
    final actual = _edita && estado is CultivosListos
        ? estado.propiedad(widget.propiedadId!)?.cultivo
        : null;
    _cultivo = TextEditingController(
      text: widget.cultivoInicial ?? actual ?? '',
    );
  }

  @override
  void dispose() {
    _cultivo.dispose();
    super.dispose();
  }

  Future<void> _guardar() async {
    final id = _propiedadId;
    if (id == null) return;
    final cubit = context.read<CultivosCubit>();
    final navegador = Navigator.of(context);
    if (await cubit.asignar(id, _cultivo.text) && mounted) {
      navegador.pop();
    }
  }

  Future<void> _quitar(Propiedad propiedad) async {
    final t = AppLocalizations.of(context);
    final cubit = context.read<CultivosCubit>();
    final navegador = Navigator.of(context);
    final si = await showDialog<bool>(
      context: context,
      builder: (dialogo) => AlertDialog(
        title: Text(t.cultivosQuitarTitulo),
        content: Text(t.cultivosQuitarCuerpo(propiedad.nombre)),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogo).pop(false),
            child: Text(t.cultivosCancelar),
          ),
          FilledButton(
            key: const ValueKey('cultivo-quitar-confirmar'),
            onPressed: () => Navigator.of(dialogo).pop(true),
            child: Text(t.cultivosQuitarConfirmar),
          ),
        ],
      ),
    );
    if ((si ?? false) && await cubit.asignar(propiedad.id, null) && mounted) {
      navegador.pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final estado = context.watch<CultivosCubit>().state;
    if (estado is! CultivosListos) {
      return PaginaPerfilCampo(
        titulo: _edita ? t.cultivosEditarTitulo : t.cultivosAgregarTitulo,
        cuerpo: const SizedBox.shrink(),
      );
    }
    final propiedad = _propiedadId == null
        ? null
        : estado.propiedad(_propiedadId!);
    final texto = cultivoLimpio(_cultivo.text);
    final cambia = texto != null && texto != propiedad?.cultivo;
    return PaginaPerfilCampo(
      titulo: _edita ? t.cultivosEditarTitulo : t.cultivosAgregarTitulo,
      pie: estado.propiedades.isEmpty
          ? null
          : Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (estado.fallo != null) ...[
                  ChipNotaCampo(
                    key: const ValueKey('cultivo-fallo'),
                    tipo: TipoNotaCampo.error,
                    variante: VarianteNotaCampo.banner,
                    texto: estado.fallo!.sinConexion
                        ? t.cultivosSinConexionGuardar
                        : (estado.fallo!.mensaje ?? t.cultivosErrorGuardar),
                  ),
                  const SizedBox(height: EspaciadoCampo.m),
                ],
                BotonPrimarioCampo(
                  key: const ValueKey('cultivo-guardar'),
                  texto: t.cultivosGuardar,
                  textoEnviando: t.cultivosGuardando,
                  anchoCompleto: true,
                  enviando: estado.enviando,
                  onPressed: propiedad != null && cambia ? _guardar : null,
                ),
              ],
            ),
      cuerpo: estado.propiedades.isEmpty
          ? EstadoVacioMarketplace(
              icono: Icons.add_location_alt_outlined,
              titulo: t.cultivosSinPropiedadesTitulo,
              detalle: t.cultivosSinPropiedadesDetalle,
            )
          : SingleChildScrollView(
              padding: PaginaPerfilCampo.relleno,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (_edita)
                    _filaPropiedad(t, propiedad!, elegible: false)
                  else ...[
                    TituloSeccionPaginaCampo(titulo: t.cultivosElegirPropiedad),
                    const SizedBox(height: EspaciadoCampo.m),
                    for (final p in estado.propiedades) ...[
                      _filaPropiedad(t, p, elegible: true),
                      const SizedBox(height: EspaciadoCampo.s),
                    ],
                  ],
                  const SizedBox(height: EspaciadoCampo.l),
                  CampoFormularioMarketplace(
                    key: const ValueKey('cultivo-campo'),
                    etiqueta: t.cultivosEtiquetaCultivo,
                    controller: _cultivo,
                    marcador: t.cultivosMarcadorCultivo,
                    ayuda: t.cultivosAyudaCultivo,
                    textCapitalization: TextCapitalization.sentences,
                    textInputAction: TextInputAction.done,
                    inputFormatters: [
                      LengthLimitingTextInputFormatter(cultivoLargoMaximo),
                    ],
                    onChanged: (_) {
                      context.read<CultivosCubit>().limpiarFallo();
                      setState(() {});
                    },
                  ),
                  ..._sugerencias(t, estado.sugerencias),
                  if (_edita && (propiedad?.cultivo.isNotEmpty ?? false)) ...[
                    const SizedBox(height: EspaciadoCampo.xl),
                    BotonSecundarioCampo(
                      key: const ValueKey('cultivo-quitar'),
                      texto: t.cultivosQuitar,
                      icono: Icons.remove_circle_outline,
                      anchoCompleto: true,
                      onPressed: estado.enviando
                          ? null
                          : () => _quitar(propiedad!),
                    ),
                  ],
                ],
              ),
            ),
    );
  }

  Widget _filaPropiedad(
    AppLocalizations t,
    Propiedad p, {
    required bool elegible,
  }) {
    final ha = t.perfilHectareasUnidad(
      FormatoMarketplace.hectareasNumero(p.hectareas),
    );
    final tiene = p.cultivo.isNotEmpty;
    return FilaSeleccionableCampo(
      key: ValueKey('cultivo-propiedad-${p.id}'),
      titulo: p.nombre,
      detalle: tiene
          ? '${t.cultivosPropiedadSeReemplaza(p.cultivo)} · $ha'
          : t.cultivosPropiedadSinCultivo(ha),
      miniatura: tiene
          ? MiniaturaCultivoCampo(
              cultivo: p.cultivo,
              lado: FilaSeleccionableCampo.ladoFoto,
            )
          : null,
      icono: Icons.landscape_outlined,
      seleccionada: elegible && p.id == _propiedadId,
      onTap: elegible ? () => setState(() => _propiedadId = p.id) : null,
    );
  }

  /// Los cultivos del catálogo que coinciden con lo escrito, como opciones
  /// para tocar (autocompletar); lo escrito a mano también vale. Los pastos
  /// y potreros van después, bajo su propio rótulo.
  List<Widget> _sugerencias(
    AppLocalizations t,
    List<CultivoSugerido> catalogo,
  ) {
    final escrito = _cultivo.text.trim().toLowerCase();
    final coinciden = [
      for (final c in catalogo)
        if (c.nombre.toLowerCase() != escrito &&
            (escrito.isEmpty || c.nombre.toLowerCase().contains(escrito)))
          c,
    ].take(8).toList();
    if (coinciden.isEmpty) return const [];
    final grupos = agruparPorCategoria(coinciden);
    final paleta = context.paleta;
    return [
      const SizedBox(height: EspaciadoCampo.m),
      Semantics(
        container: true,
        label: t.cultivosSugerencias,
        child: Column(
          key: const ValueKey('cultivo-sugerencias'),
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            for (final (i, (categoria, cultivos)) in grupos.indexed) ...[
              if (i > 0) const SizedBox(height: EspaciadoCampo.m),
              if (grupos.length > 1)
                Padding(
                  padding: const EdgeInsets.only(bottom: EspaciadoCampo.s),
                  child: Semantics(
                    header: true,
                    child: Text(
                      textoDeCategoria(t, categoria),
                      style: TipografiaCampo.etiqueta.copyWith(
                        color: paleta.textoSecundario,
                      ),
                    ),
                  ),
                ),
              Wrap(
                spacing: EspaciadoCampo.s,
                children: [
                  for (final c in cultivos)
                    ChipCompactoCampo(
                      etiqueta: c.nombre,
                      seleccionado: false,
                      alTocar: () => setState(() {
                        _cultivo.value = TextEditingValue(
                          text: c.nombre,
                          selection: TextSelection.collapsed(
                            offset: c.nombre.length,
                          ),
                        );
                      }),
                    ),
                ],
              ),
            ],
          ],
        ),
      ),
    ];
  }
}
