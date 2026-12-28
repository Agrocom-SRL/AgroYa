import 'package:flutter_bloc/flutter_bloc.dart';

import '../../marketplace/dominio/falla.dart';
import '../domain/avances.dart';

class AvancesEstado {
  const AvancesEstado({this.avances, this.cargando = true, this.fallo});

  /// La última lectura; `null` mientras no se pudo leer ninguna.
  final AvancesDelTrabajo? avances;
  final bool cargando;

  /// Por qué falló la última lectura.
  final Object? fallo;

  /// El trabajo no es de la cuenta (o ya no lo muestra): no hay sección.
  bool get noDisponible => switch (fallo) {
    OperacionRechazada(:final codigo) => codigo == 404,
    _ => false,
  };
}

/// Lee y quita las fotos del avance de un trabajo. Subir es de
/// `NuevaFotoAvancePantalla`, que al volver pide [cargar].
class AvancesCubit extends Cubit<AvancesEstado> {
  AvancesCubit(this._repositorio, this.solicitudId)
    : super(const AvancesEstado());

  final AvancesRepositorio _repositorio;
  final int solicitudId;

  /// Las URL firmadas vencen a los 15 minutos.
  static const _vigencia = Duration(minutes: 12);

  var _lectura = 0;
  DateTime? _leidaEn;

  /// Vuelve a leer. Si falla, conserva lo que ya se veía. Dos lecturas
  /// cruzadas: vale la última que se pidió.
  Future<void> cargar() async {
    final lectura = ++_lectura;
    _emitir(AvancesEstado(avances: state.avances));
    try {
      final avances = await _repositorio.listar(solicitudId);
      if (lectura != _lectura) return;
      _leidaEn = DateTime.now();
      _emitir(AvancesEstado(avances: avances, cargando: false));
    } on Object catch (e) {
      if (lectura != _lectura) return;
      _emitir(AvancesEstado(avances: state.avances, cargando: false, fallo: e));
    }
  }

  /// Antes de abrir una foto: renueva las URL si están por vencer.
  Future<void> renovar() async {
    final leida = _leidaEn;
    if (leida != null && DateTime.now().difference(leida) < _vigencia) return;
    await cargar();
  }

  /// Quita una foto propia; lanza si el servidor no la quitó. Si ya no
  /// existe, se da por quitada.
  Future<void> quitar(int avanceId) async {
    try {
      await _repositorio.quitar(solicitudId, avanceId);
    } on OperacionRechazada catch (e) {
      if (e.codigo != 404) {
        await cargar();
        rethrow;
      }
    }
    // Deja de verse aunque la lectura siguiente falle.
    final antes = state.avances;
    if (antes != null) {
      _emitir(
        AvancesEstado(
          avances: AvancesDelTrabajo(
            fotos: [
              for (final f in antes.fotos)
                if (f.id != avanceId) f,
            ],
            puedeSubir: antes.puedeSubir,
            maximo: antes.maximo,
          ),
        ),
      );
    }
    await cargar();
  }

  void _emitir(AvancesEstado estado) {
    if (!isClosed) emit(estado);
  }
}
