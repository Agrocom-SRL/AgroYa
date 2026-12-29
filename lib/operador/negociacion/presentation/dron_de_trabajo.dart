import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:agroya/l10n/app_localizations.dart';
import 'package:agroya/nucleo/marketplace/dominio/dominio.dart';
import 'package:agroya/nucleo/ui/componentes/componentes_campo.dart';
import 'package:agroya/nucleo/ui/paleta_campo.dart';
import 'package:agroya/nucleo/ui/tipografia_campo.dart';
import 'package:agroya/operador/dron/domain/drones_repositorio.dart';

/// Los drones aprobados con los que se puede ofertar y el elegido.
class DronDeTrabajoEstado {
  const DronDeTrabajoEstado({this.drones = const [], this.elegidoId});

  final List<Dron> drones;

  /// `null` mientras no se sabe: el servidor usa el principal.
  final String? elegidoId;

  Dron? get elegido => drones.where((d) => d.id == elegidoId).firstOrNull;
}

/// El dron de la oferta que se está armando: el principal, salvo que la
/// persona elija otro. Si los drones no se pueden leer, no se muestra nada y
/// la oferta sale sin `dron_id`, como siempre.
class DronDeTrabajoCubit extends Cubit<DronDeTrabajoEstado> {
  DronDeTrabajoCubit(this._repositorio) : super(const DronDeTrabajoEstado());

  final DronesRepositorio? _repositorio;

  Future<void> cargar() async {
    final repositorio = _repositorio;
    if (repositorio == null) return;
    final List<Dron> todos;
    try {
      todos = await repositorio.observar().first;
    } on Object {
      return;
    }
    if (isClosed) return;
    final aprobados = [
      for (final d in todos)
        if (d.aprobacion == EstadoAprobacion.aprobado) d,
    ];
    final sigue = aprobados.any((d) => d.id == state.elegidoId);
    emit(
      DronDeTrabajoEstado(
        drones: aprobados,
        elegidoId: sigue
            ? state.elegidoId
            : (aprobados.where((d) => d.principal).firstOrNull ??
                      aprobados.firstOrNull)
                  ?.id,
      ),
    );
  }

  void elegir(String dronId) =>
      emit(DronDeTrabajoEstado(drones: state.drones, elegidoId: dronId));
}

/// «Dron para este trabajo»: con varios aprobados se cambia en una hoja; con
/// uno solo, la fila informa y no se toca. Sin drones no ocupa lugar.
class FilaDronDeTrabajo extends StatefulWidget {
  const FilaDronDeTrabajo({this.separacion = 0, super.key});

  /// Espacio bajo la fila, solo cuando se muestra.
  final double separacion;

  @override
  State<FilaDronDeTrabajo> createState() => _FilaDronDeTrabajoState();
}

class _FilaDronDeTrabajoState extends State<FilaDronDeTrabajo> {
  @override
  void initState() {
    super.initState();
    final cubit = context.read<DronDeTrabajoCubit>();
    if (cubit.state.drones.isEmpty) unawaited(cubit.cargar());
  }

  Future<void> _cambiar(DronDeTrabajoEstado estado) async {
    final l10n = AppLocalizations.of(context);
    final cubit = context.read<DronDeTrabajoCubit>();
    final elegido = await mostrarSelectorOpcionesCampo<String>(
      context: context,
      titulo: l10n.operadorDronTrabajoTitulo,
      ayuda: l10n.operadorDronTrabajoAyuda,
      seleccionado: estado.elegidoId,
      opciones: [
        for (final d in estado.drones)
          OpcionHojaCampo(valor: d.id, texto: d.modelo),
      ],
    );
    if (elegido != null && !cubit.isClosed) cubit.elegir(elegido);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final paleta = context.paleta;
    return BlocBuilder<DronDeTrabajoCubit, DronDeTrabajoEstado>(
      builder: (context, estado) {
        final dron = estado.elegido;
        if (dron == null) return const SizedBox.shrink();
        final varios = estado.drones.length > 1;
        // Con letra grande «Cambiar» no cabe al lado: queda el chevron.
        final ampliado = MediaQuery.textScalerOf(context).scale(10) > 13;
        return Padding(
          padding: EdgeInsets.only(bottom: widget.separacion),
          child: GrupoFilasCampo(
            filas: [
              FilaAjusteCampo(
                clave: const ValueKey('oferta-dron'),
                icono: Icons.flight_rounded,
                titulo: l10n.operadorDronTrabajoTitulo,
                detalle: dron.modelo,
                alToque: varios ? () => unawaited(_cambiar(estado)) : null,
                trailing: varios && !ampliado
                    ? Text(
                        l10n.operadorDronTrabajoCambiar,
                        style: TipografiaCampo.etiquetaCampo.copyWith(
                          color: paleta.acento,
                        ),
                      )
                    : null,
              ),
            ],
          ),
        );
      },
    );
  }
}
