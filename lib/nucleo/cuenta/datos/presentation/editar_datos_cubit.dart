import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../marketplace/dominio/falla.dart';
import '../domain/datos_personales.dart';
import '../domain/datos_personales_repositorio.dart';

enum FaseEditarDatos { cargando, lista, guardando, error, solicitudEnviada }

class EditarDatosEstado {
  const EditarDatosEstado({
    this.fase = FaseEditarDatos.cargando,
    this.datos,
    this.sinConexion = false,
    this.errores = const {},
    this.mensaje,
    this.motivo,
  });

  final FaseEditarDatos fase;
  final EstadoDatosPersonales? datos;
  final bool sinConexion;

  /// Mensajes del servidor por campo (`nombres`, `documento_identidad`,
  /// `telefono`…) de un `422`.
  final Map<String, String> errores;

  /// Aviso general del último intento fallido, ya listo para mostrar.
  final String? mensaje;

  /// El `codigo` del servidor en el último rechazo (`telefono_en_uso`…).
  final String? motivo;
}

/// Lee los datos y guarda un bloque. El servidor decide: sin aprobar, todo va
/// directo (`PUT`); aprobada, nombre y documento van como solicitud de cambio
/// y el celular directo. La app solo arma lo que cambió.
class EditarDatosCubit extends Cubit<EditarDatosEstado> {
  EditarDatosCubit(this._repositorio) : super(const EditarDatosEstado());

  final DatosPersonalesRepositorio _repositorio;

  Future<void> cargar() async {
    emit(const EditarDatosEstado());
    try {
      final datos = await _repositorio.cargar();
      if (!isClosed) {
        emit(EditarDatosEstado(fase: FaseEditarDatos.lista, datos: datos));
      }
    } on Object catch (e) {
      if (!isClosed) {
        emit(
          EditarDatosEstado(
            fase: FaseEditarDatos.error,
            sinConexion: e is SinConexion,
          ),
        );
      }
    }
  }

  /// Guarda [directo] con `PUT` y, si hay [solicitud], la envía con
  /// [motivo]. Devuelve `true` si todo quedó guardado o enviado.
  Future<bool> guardar({
    DatosEditables directo = const DatosEditables(),
    DatosEditables solicitud = const DatosEditables(),
    String motivo = '',
  }) async {
    final previo = state.datos;
    emit(EditarDatosEstado(fase: FaseEditarDatos.guardando, datos: previo));
    try {
      var datos = previo;
      if (!directo.vacio) datos = await _repositorio.guardar(directo);
      if (!solicitud.vacio) {
        await _repositorio.solicitarCambio(motivo: motivo, datos: solicitud);
        datos = await _repositorio.cargar();
        if (isClosed) return true;
        emit(
          EditarDatosEstado(
            fase: FaseEditarDatos.solicitudEnviada,
            datos: datos,
          ),
        );
        return true;
      }
      if (!isClosed) {
        emit(EditarDatosEstado(fase: FaseEditarDatos.lista, datos: datos));
      }
      return true;
    } on OperacionRechazada catch (e) {
      if (isClosed) return false;
      if (e.motivo == 'requiere_solicitud' ||
          e.motivo == 'edicion_disponible') {
        // La cuenta cambió de estado en el servidor: se vuelve a leer.
        await cargar();
        if (!isClosed) {
          emit(
            EditarDatosEstado(
              fase: FaseEditarDatos.lista,
              datos: state.datos,
              mensaje: e.mensaje,
            ),
          );
        }
        return false;
      }
      emit(
        EditarDatosEstado(
          fase: FaseEditarDatos.lista,
          datos: previo,
          errores: {
            for (final MapEntry(:key, :value) in e.errores.entries)
              key.split('.').first: value,
          },
          mensaje: e.errores.isEmpty ? e.mensaje : null,
          motivo: e.motivo,
        ),
      );
      return false;
    } on Object catch (e) {
      if (!isClosed) {
        emit(
          EditarDatosEstado(
            fase: FaseEditarDatos.lista,
            datos: previo,
            sinConexion: e is SinConexion,
            mensaje: '',
          ),
        );
      }
      return false;
    }
  }
}
