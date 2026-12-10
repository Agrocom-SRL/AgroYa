import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:agroya/operador/alarma/domain/permisos_de_alarma.dart';

/// Los permisos que faltan para que la alarma suene. Vacío mientras no se
/// evaluó y cuando todo está en orden: el aviso del Inicio no se muestra.
class PermisosAlarmaCubit extends Cubit<List<PermisoDeAlarma>> {
  PermisosAlarmaCubit(this._evaluador) : super(const []);

  final EvaluadorDePermisosDeAlarma _evaluador;

  /// Vuelve a preguntar al sistema; se llama al abrir el Inicio y cada vez
  /// que la app vuelve a primer plano (la persona pudo activarlo en ajustes).
  Future<void> evaluar() async {
    final faltan = await _evaluador.faltantes();
    if (!isClosed && !_igual(faltan, state)) emit(faltan);
  }

  /// Lleva a activar [permiso] y, al volver, vuelve a evaluar.
  Future<void> activar(PermisoDeAlarma permiso) async {
    await _evaluador.activar(permiso);
    await evaluar();
  }

  static bool _igual(List<PermisoDeAlarma> a, List<PermisoDeAlarma> b) =>
      a.length == b.length &&
      [for (var i = 0; i < a.length; i++) a[i] == b[i]].every((x) => x);
}
