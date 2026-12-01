import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../../l10n/app_localizations.dart';
import '../../../../ui/componentes/componentes_campo.dart';
import '../../../../ui/imagenes_campo.dart';
import '../../../../ui/paleta_campo.dart';
import '../../../../ui/tokens_campo.dart';
import '../../../../ui/transiciones_campo.dart';
import '../../../ui/marketplace_ui.dart';
import '../data/preparacion_local.dart';
import '../domain/preparacion.dart';
import 'preparacion_cubit.dart';
import 'textos_preparacion.dart';

/// «Preparación del equipo»: la lista de lo que se revisa antes de salir, con
/// el progreso arriba. Se guarda en el teléfono, funciona sin red y no
/// bloquea ofertar ni iniciar un servicio.
///
/// Cabecera verde con volver, «N de 9 listos» con la barra del avance y un grupo de
/// filas del catálogo (casilla con el ícono, título, detalle y la marca de
/// hecho con forma: círculo vacío o check). «Empezar de nuevo» va al pie de
/// la lista, como secundaria.
class PreparacionEquipoPantalla extends StatelessWidget {
  const PreparacionEquipoPantalla({this.store, this.servicioId, super.key});

  /// Dónde se guarda; por defecto, el almacén local del teléfono.
  final PreparacionStore? store;

  /// La lista de un servicio; sin él, la genérica del piloto.
  final int? servicioId;

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) =>
          PreparacionCubit(store ?? PreparacionLocal(), servicioId: servicioId)
            ..cargar(),
      child: const Scaffold(body: _Cuerpo()),
    );
  }
}

class _Cuerpo extends StatelessWidget {
  const _Cuerpo();

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return BlocBuilder<PreparacionCubit, PreparacionEstado>(
      builder: (context, estado) {
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // La cabecera de pasto de las páginas del piloto (sólida en el
            // oscuro de campo), con solo el título en la banda.
            CabeceraVerdeCampo(
              titulo: l10n.preparacionTitulo,
              alVolver: () => Navigator.of(context).maybePop(),
              ladoVolver: context.paleta.esCampo
                  ? ObjetivoTactilCampo.campo
                  : ObjetivoTactilCampo.guantes,
              conPasto: true,
            ),
            Expanded(
              child: estado.cargando
                  ? const _Cargando()
                  : SafeArea(top: false, child: _Lista(estado: estado)),
            ),
          ],
        );
      },
    );
  }
}

class _Cargando extends StatelessWidget {
  const _Cargando();

  @override
  Widget build(BuildContext context) => const Padding(
    padding: EdgeInsets.all(EspaciadoCampo.l),
    child: Column(
      children: [
        EsqueletoCampo(alto: 72, radio: RadioCampo.tarjetaCompacta),
        SizedBox(height: EspaciadoCampo.l),
        EsqueletoCampo(alto: 320, radio: RadioCampo.tarjetaCompacta),
      ],
    ),
  );
}

class _Lista extends StatelessWidget {
  const _Lista({required this.estado});

  final PreparacionEstado estado;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final lista = estado.lista;
    final cubit = context.read<PreparacionCubit>();
    return ListView(
      padding: const EdgeInsets.all(EspaciadoCampo.l),
      children: [
        Text(l10n.preparacionIntro, style: EscalaPaginaCampo.cuerpo(context)),
        const SizedBox(height: EspaciadoCampo.l),
        _Progreso(lista: lista),
        if (estado.noSeGuardo) ...[
          const SizedBox(height: EspaciadoCampo.m),
          AvisoMarketplace(
            mensaje: l10n.preparacionNoGuardo,
            tono: TonoAviso.alerta,
          ),
        ],
        const SizedBox(height: EspaciadoCampo.l),
        GrupoFilasCampo(
          titulo: l10n.preparacionListaTitulo,
          filas: [
            for (final item in ItemPreparacion.values)
              _FilaItem(item: item, hecho: lista.estaHecho(item)),
          ],
        ),
        const SizedBox(height: EspaciadoCampo.l),
        BotonSecundarioCampo(
          key: const ValueKey('preparacion-reiniciar'),
          texto: l10n.preparacionReiniciar,
          icono: Icons.restart_alt_rounded,
          enAcento: true,
          anchoCompleto: true,
          onPressed: lista.completados == 0 ? null : cubit.reiniciar,
        ),
      ],
    );
  }
}

/// «3 de 9 listos» (o «Todo listo para salir») sobre la foto de un piloto
/// cargando el dron, con la barra del avance. Es región viva: el lector
/// anuncia cada cambio.
class _Progreso extends StatelessWidget {
  const _Progreso({required this.lista});

  final ChecklistPreparacion lista;

  /// Alto mínimo de la tarjeta con foto.
  static const double alto = 200;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final titulo = lista.completo
        ? l10n.preparacionCompleta
        : l10n.preparacionProgreso(lista.completados, lista.total);
    return Semantics(
      container: true,
      liveRegion: true,
      label: titulo,
      excludeSemantics: true,
      child: TarjetaFotoProgresoCampo(
        key: const ValueKey('preparacion-progreso'),
        foto: ImagenesCampo.dronPreparacion,
        alto: alto,
        titulo: titulo,
        progreso: lista.progreso,
        etiquetaProgreso: titulo,
      ),
    );
  }
}

/// Un paso de la lista como fila del catálogo. Se anuncia como casilla
/// marcada o sin marcar; la marca tiene forma (check o círculo vacío), no
/// solo color.
class _FilaItem extends StatelessWidget {
  const _FilaItem({required this.item, required this.hecho});

  final ItemPreparacion item;
  final bool hecho;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final paleta = context.paleta;
    final cubit = context.read<PreparacionCubit>();
    void alternar() {
      HapticaCampo.seleccion();
      cubit.alternar(item);
    }

    return MergeSemantics(
      child: Semantics(
        checked: hecho,
        child: FilaAjusteCampo(
          clave: ValueKey('preparacion-${item.name}'),
          icono: item.icono,
          titulo: item.titulo(l10n),
          detalle: item.detalle(l10n),
          alToque: alternar,
          trailing: AnimatedSwitcher(
            duration: MovimientoCampo.duracion(context, MovimientoCampo.rapida),
            switchInCurve: MovimientoCampo.entrada,
            child: Icon(
              hecho
                  ? Icons.check_circle_rounded
                  : Icons.radio_button_unchecked_rounded,
              key: ValueKey(hecho),
              color: hecho ? paleta.acentoTexto : paleta.bordeFuerte,
              size: 24,
            ),
          ),
        ),
      ),
    );
  }
}

/// La entrada a la preparación desde la pestaña Servicio: una fila del
/// catálogo con el avance guardado que abre la lista. No bloquea nada.
class AccesoPreparacionEquipo extends StatefulWidget {
  const AccesoPreparacionEquipo({this.store, super.key});

  final PreparacionStore? store;

  @override
  State<AccesoPreparacionEquipo> createState() =>
      _AccesoPreparacionEquipoState();
}

class _AccesoPreparacionEquipoState extends State<AccesoPreparacionEquipo> {
  late final PreparacionStore _store = widget.store ?? PreparacionLocal();
  ChecklistPreparacion _lista = const ChecklistPreparacion();

  @override
  void initState() {
    super.initState();
    _leer();
  }

  Future<void> _leer() async {
    try {
      final lista = await _store.leer();
      if (mounted) setState(() => _lista = lista);
    } on Object {
      // Es solo un resumen: sin lectura se muestra sin avance.
    }
  }

  Future<void> _abrir() async {
    await Navigator.of(context).push(
      TransicionesCampo.detalle<void>(
        (_) => PreparacionEquipoPantalla(store: _store),
      ),
    );
    if (mounted) await _leer();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return GrupoFilasCampo(
      filas: [
        FilaAjusteCampo(
          clave: const ValueKey('acceso-preparacion'),
          icono: Icons.checklist_rounded,
          titulo: l10n.preparacionAcceso,
          detalle: l10n.preparacionProgreso(_lista.completados, _lista.total),
          alToque: _abrir,
        ),
      ],
    );
  }
}
