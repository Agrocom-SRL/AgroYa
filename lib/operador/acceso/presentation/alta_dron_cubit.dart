import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:agroya/l10n/app_localizations.dart';
import 'package:agroya/nucleo/camara/diagnostico_foto.dart';
import 'package:agroya/nucleo/marketplace/dominio/falla.dart';
import 'package:agroya/operador/acceso/domain/acceso_proveedor.dart';
import 'package:agroya/operador/dron/domain/drones_repositorio.dart';

/// Los pasos propios del operador tras crear su cuenta.
enum PasoAltaDron { dron, fotos, listo }

class AltaDronEstado {
  const AltaDronEstado({
    this.enviando = false,
    this.paso = PasoAltaDron.dron,
    this.mensaje,
    this.dronId,
  });

  final bool enviando;
  final PasoAltaDron paso;
  final String? mensaje;

  /// El dron ya creado, desde el paso de las fotos.
  final String? dronId;

  bool get terminado => paso == PasoAltaDron.listo;
}

/// Los pasos propios del operador tras crear su cuenta en el registro común
/// (ADR 0060, fase 1c): el dron y sus fotos. La cuenta ya existe y la sesión
/// está abierta. El dron se crea al pasar a las fotos y una sola vez; las
/// fotos las sube cada una en su página (`FotosDronCubit`) y nunca son
/// obligatorias (ADR 0063). Todo se puede dejar para después; el estado de la
/// cuenta dice qué falta.
class AltaDronCubit extends Cubit<AltaDronEstado> {
  AltaDronCubit({
    required AppLocalizations l10n,
    required DronesRepositorio drones,
  }) : _l10n = l10n,
       _drones = drones,
       super(const AltaDronEstado());

  final AppLocalizations _l10n;
  final DronesRepositorio _drones;

  /// Registra el dron y pasa al paso de las fotos.
  Future<void> guardarDron(DatosDron dron) async {
    if (state.enviando || state.paso != PasoAltaDron.dron) return;
    emit(const AltaDronEstado(enviando: true));
    try {
      final id = (await _drones.registrar(dron)).id;
      _emitir(AltaDronEstado(paso: PasoAltaDron.fotos, dronId: id));
    } on SinConexion {
      _fallo(_l10n.proveedorAccesoSinConexionQueEscribiste);
    } on OperacionRechazada catch (e) {
      _fallo(e.mensaje);
    } on Object catch (e, pila) {
      // Cualquier otro fallo no deja la pantalla «enviando» para siempre.
      registrarFalloFoto('altaDron.guardarDron', e, pila);
      _fallo(_l10n.proveedorAccesoPudimosCompletarRegistroIntenta);
    }
  }

  /// Termina el alta, con o sin dron y con o sin fotos («Agregar después»).
  /// No llama al servidor: el estado de la cuenta dice qué falta.
  void terminar() {
    if (state.enviando || state.terminado) return;
    emit(const AltaDronEstado(paso: PasoAltaDron.listo));
  }

  void _fallo(String mensaje) => _emitir(AltaDronEstado(mensaje: mensaje));

  void _emitir(AltaDronEstado estado) {
    if (!isClosed) emit(estado);
  }
}
