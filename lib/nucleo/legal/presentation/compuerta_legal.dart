import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../l10n/app_localizations.dart';
import '../domain/legal.dart';
import 'reaceptacion_legal_cubit.dart';
import 'reaceptacion_legal_pantalla.dart';

/// Compuerta de la re-aceptación de los documentos legales (ADR 0042), común
/// a los dos flavors: envuelve lo que ve una persona con sesión. Pregunta al
/// servidor qué falta aceptar al entrar y al volver a primer plano; mientras
/// haya algo pendiente muestra [ReaceptacionLegalPantalla] en lugar de
/// [child]. Sin un [ReaceptacionLegalRepositorio] en el árbol (demo y
/// pruebas que no lo proveen), deja pasar.
class CompuertaLegal extends StatefulWidget {
  const CompuertaLegal({
    required this.child,
    required this.alCerrarSesion,
    this.repositorio,
    super.key,
  });

  final Widget child;
  final VoidCallback alCerrarSesion;

  /// Para las pruebas; por omisión, el `LegalRepositorio` del árbol.
  final ReaceptacionLegalRepositorio? repositorio;

  @override
  State<CompuertaLegal> createState() => _CompuertaLegalState();
}

class _CompuertaLegalState extends State<CompuertaLegal>
    with WidgetsBindingObserver {
  ReaceptacionLegalCubit? _cubit;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_cubit != null) return;
    final repositorio = widget.repositorio ?? _delArbol();
    if (repositorio != null) {
      _cubit = ReaceptacionLegalCubit(repositorio)..verificar();
    }
  }

  ReaceptacionLegalRepositorio? _delArbol() {
    try {
      final Object r = context.read<LegalRepositorio>();
      return r is ReaceptacionLegalRepositorio ? r : null;
    } on ProviderNotFoundException {
      return null;
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState estado) {
    if (estado == AppLifecycleState.resumed) {
      _cubit?.verificar(silencioso: true);
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _cubit?.close();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final cubit = _cubit;
    if (cubit == null) return widget.child;
    return BlocBuilder<ReaceptacionLegalCubit, EstadoReaceptacion>(
      bloc: cubit,
      builder: (context, estado) {
        if (estado.fase == FaseReaceptacion.verificando) {
          return Scaffold(
            body: Center(
              child: Semantics(
                label: AppLocalizations.of(context).reaceptacionVerificando,
                child: const CircularProgressIndicator(),
              ),
            ),
          );
        }
        if (estado.bloquea) {
          return ReaceptacionLegalPantalla(
            estado: estado,
            alAceptar: cubit.aceptar,
            alCerrarSesion: widget.alCerrarSesion,
          );
        }
        return widget.child;
      },
    );
  }
}
