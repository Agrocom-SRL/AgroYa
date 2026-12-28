import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../l10n/app_localizations.dart';
import '../../../nucleo/marketplace/ui/mapa_con_hoja_campo.dart';

import 'package:agroya/cliente/propiedades/presentation/mapa_puntos_campo.dart';

import '../../../nucleo/ui/componentes/componentes_campo.dart';
import '../../../nucleo/ui/imagenes_campo.dart';
import '../../../nucleo/ui/paleta_campo.dart';
import '../../../nucleo/ui/tipografia_campo.dart';
import '../../../nucleo/ui/tokens_campo.dart';
import '../../propiedades/presentation/foto_propiedad.dart';
import 'pasos_solicitud.dart';
import 'solicitar_cubit.dart';
import 'solicitar_estado.dart';

/// Abre el mapa de las propiedades del paso «Propiedad» a pantalla completa,
/// sobre el mismo [SolicitarCubit]: la propiedad que se elige en la hoja
/// queda elegida en el paso al volver.
Future<void> abrirMapaDePropiedades(BuildContext context) {
  final cubit = context.read<SolicitarCubit>();
  return MapaConHojaCampo.abrir<void>(
    context,
    (context) => BlocProvider.value(
      value: cubit,
      child: BlocBuilder<SolicitarCubit, SolicitarEstado>(
        builder: (context, estado) => MapaPropiedadesSolicitud(
          key: const ValueKey('publicar-mapa-completo'),
          estado: estado,
          alCerrar: () => Navigator.of(context).maybePop(),
        ),
      ),
    ),
  );
}

/// El mapa a pantalla completa del paso «Propiedad» (patrón de Propiedades):
/// un pin por propiedad guardada y la lista con foto en la hoja de dos
/// alturas (media y completa). Tocar un pin la resalta, lleva la hoja a
/// media altura y desplaza la lista hasta su fila; tocar una fila la elige
/// en el paso ([SolicitarCubit.elegirLote]) y vuelve. «Usar mi ubicación»
/// solo centra el mapa en el teléfono. El resaltado del pin
/// es solo de esta vista: la elección vive en el cubit.
class MapaPropiedadesSolicitud extends StatefulWidget {
  const MapaPropiedadesSolicitud({
    required this.estado,
    required this.alCerrar,
    super.key,
  });

  final SolicitarEstado estado;
  final VoidCallback alCerrar;

  @override
  State<MapaPropiedadesSolicitud> createState() =>
      _MapaPropiedadesSolicitudState();
}

class _MapaPropiedadesSolicitudState extends State<MapaPropiedadesSolicitud> {
  final _hoja = ControladorMapaConHojaCampo();
  final _claves = <String, GlobalKey>{};

  /// La propiedad del pin tocado; arranca en la ya elegida en el paso.
  late String? _resaltada = widget.estado.modoLote == ModoLote.guardado
      ? widget.estado.loteGuardado?.id
      : null;

  GlobalKey _clave(String id) => _claves.putIfAbsent(id, GlobalKey.new);

  @override
  void initState() {
    super.initState();
    // Con una propiedad ya elegida, la hoja abre mostrando su fila.
    final resaltada = _resaltada;
    if (resaltada != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _hoja.mostrar(_clave(resaltada));
      });
    }
  }

  @override
  void dispose() {
    _hoja.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final paleta = context.paleta;
    final cubit = context.read<SolicitarCubit>();
    final lotes = widget.estado.lotes;
    return MapaConHojaCampo(
      controlador: _hoja,
      titulo: l10n.solicitarQueLoteFumigamos,
      alCerrar: widget.alCerrar,
      // Centrar en el teléfono ayuda a ubicar el campo; solo mueve el mapa.
      conMiUbicacion: true,
      mapa: MapaPuntosCampo(
        key: const ValueKey('publicar-mapa-completo-mapa'),
        puntos: [
          for (final l in lotes)
            PuntoMapaCampo(id: l.id, punto: l.centro, etiqueta: l.nombre),
        ],
        etiqueta: l10n.propiedadesMapaAccesible(lotes.length),
        seleccionado: _resaltada,
        alTocar: (p) {
          HapticaCampo.seleccion();
          setState(() => _resaltada = p.id);
          _hoja.mostrar(_clave(p.id));
        },
      ),
      hoja: [
        Text(
          l10n.publicarMapaHojaAyuda,
          style: TipografiaCampo.ayuda.copyWith(color: paleta.textoSecundario),
        ),
        const SizedBox(height: EspaciadoCampo.m),
        for (final (i, l) in lotes.indexed) ...[
          if (i > 0) const SizedBox(height: EspaciadoCampo.m),
          KeyedSubtree(
            key: _clave(l.id),
            child: TarjetaFotoFilaCampo(
              key: ValueKey('publicar-mapa-propiedad-${l.id}'),
              foto: fotoDePropiedad(l),
              fotoRespaldo: ImagenesCampo.cultivoGenerico,
              titulo: l.nombre,
              dato: detalleDePropiedad(l),
              seleccionada: l.id == _resaltada,
              onTap: () {
                HapticaCampo.seleccion();
                cubit.elegirLote(l);
                widget.alCerrar();
              },
            ),
          ),
        ],
      ],
    );
  }
}
