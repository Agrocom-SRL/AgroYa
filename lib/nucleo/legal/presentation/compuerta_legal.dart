import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../domain/legal.dart';
import 'reaceptacion_legal_cubit.dart';
import 'reaceptacion_legal_pantalla.dart';

/// Compuerta de la aceptación única de los documentos legales (ADR 0065), común
/// a los dos flavors: envuelve lo que ve una persona con sesión. Pregunta al
/// servidor qué falta aceptar al entrar y al volver a primer plano; mientras
/// haya algo pendiente muestra [ReaceptacionLegalPantalla] en lugar de
/// [child]. Mientras verifica deja ver [child] (sin pantalla de carga que
/// tape la UI). Sin un [ReaceptacionLegalRepositorio] en el árbol (demo y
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
  StreamSubscription<EstadoReaceptacion>? _suscripcion;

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
      final cubit = ReaceptacionLegalCubit(repositorio);
      _cubit = cubit;
      _suscripcion = cubit.stream.listen((_) {
        if (mounted) setState(() {});
      });
      cubit.verificar();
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
    _suscripcion?.cancel();
    _cubit?.close();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final cubit = _cubit;
    if (cubit == null) return widget.child;
    final estado = cubit.state;
    if (estado.bloquea) {
      return ReaceptacionLegalPantalla(
        estado: estado,
        alAceptar: cubit.aceptar,
        alCerrarSesion: widget.alCerrarSesion,
      );
    }
    return widget.child;
  }
}
