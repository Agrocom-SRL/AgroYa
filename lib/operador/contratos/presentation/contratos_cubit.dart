import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:agroya/nucleo/marketplace/dominio/dominio.dart';
import 'package:agroya/operador/contratos/domain/contrato.dart';

sealed class ContratosEstado {
  const ContratosEstado();
}

final class ContratosCargando extends ContratosEstado {
  const ContratosCargando();
}

/// No se pudo leer la lista y no hay nada que mostrar.
final class ContratosError extends ContratosEstado {
  const ContratosError({required this.sinRed});

  final bool sinRed;
}

final class ContratosListos extends ContratosEstado {
  const ContratosListos(this.contratos, {this.actualizacionFallo = false});

  final List<Contrato> contratos;

  /// La última actualización falló: se muestra lo último que llegó.
  final bool actualizacionFallo;
}

/// Los contratos del proveedor, leídos en línea. Sin red muestra el error
/// con «Reintentar»; si ya había datos, los conserva y solo avisa.
class ContratosCubit extends Cubit<ContratosEstado> {
  ContratosCubit(this._repositorio) : super(const ContratosCargando());

  final ContratosRepositorio _repositorio;

  /// Primera carga y «Reintentar»: muestra el esqueleto.
  Future<void> cargar() {
    emit(const ContratosCargando());
    return _leer();
  }

  /// Pull-to-refresh: sin esqueleto, conserva lo que ya se ve.
  Future<void> actualizar() => _leer();

  Future<void> _leer() async {
    final previos = switch (state) {
      ContratosListos(:final contratos) => contratos,
      _ => null,
    };
    try {
      final contratos = await _repositorio.listar();
      if (!isClosed) emit(ContratosListos(contratos));
    } on FallaMarketplace catch (e) {
      if (isClosed) return;
      emit(
        previos == null
            ? ContratosError(sinRed: e is SinConexion)
            : ContratosListos(previos, actualizacionFallo: true),
      );
    }
  }
}
