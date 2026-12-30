import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';

import '../../marketplace/dominio/dominio.dart';
import '../domain/contacto.dart';
import '../domain/contactos_repositorio.dart';

sealed class ContactosEstado {
  const ContactosEstado();
}

final class ContactosCargando extends ContactosEstado {
  const ContactosCargando();
}

final class ContactosError extends ContactosEstado {
  const ContactosError({required this.sinConexion});

  final bool sinConexion;
}

final class ContactosListos extends ContactosEstado {
  const ContactosListos(this.lista, {this.ocupado = false});

  final ContactosDeReferencia lista;

  /// Hay un guardado o una baja en curso.
  final bool ocupado;
}

/// Por qué no se pudo guardar o dar de baja un contacto.
sealed class ResultadoContacto {
  const ResultadoContacto();
}

final class ContactoGuardado extends ResultadoContacto {
  const ContactoGuardado();
}

final class ContactoFallo extends ResultadoContacto {
  const ContactoFallo({
    required this.sinConexion,
    this.mensaje,
    this.porCampo = const {},
  });

  final bool sinConexion;

  /// Lo que dijo el servidor (número repetido, máximo alcanzado), si lo
  /// dijo.
  final String? mensaje;

  /// Errores por campo (`nombre`, `telefono`) de un `422`.
  final Map<String, String> porCampo;
}

/// Contactos de referencia de la cuenta.
class ContactosCubit extends Cubit<ContactosEstado> {
  ContactosCubit(this._repositorio) : super(const ContactosCargando());

  final ContactosRepositorio _repositorio;

  Future<void> cargar() async {
    if (state is! ContactosCargando) emit(const ContactosCargando());
    try {
      final lista = await _repositorio.listar();
      if (!isClosed) emit(ContactosListos(lista));
    } on SinConexion {
      if (!isClosed) emit(const ContactosError(sinConexion: true));
    } on Object {
      if (!isClosed) emit(const ContactosError(sinConexion: false));
    }
  }

  /// Agrega ([id] nulo) o corrige un contacto y recarga la lista.
  Future<ResultadoContacto> guardar(DatosContacto datos, {int? id}) =>
      _operar(() async {
        if (id == null) {
          await _repositorio.agregar(datos);
        } else {
          await _repositorio.actualizar(id, datos);
        }
      });

  Future<ResultadoContacto> eliminar(int id) =>
      _operar(() => _repositorio.eliminar(id));

  Future<ResultadoContacto> _operar(Future<void> Function() accion) async {
    final actual = state;
    if (actual is ContactosListos) {
      emit(ContactosListos(actual.lista, ocupado: true));
    }
    try {
      await accion();
      final lista = await _repositorio.listar();
      if (!isClosed) emit(ContactosListos(lista));
      return const ContactoGuardado();
    } on SinConexion {
      _volver(actual);
      return const ContactoFallo(sinConexion: true);
    } on OperacionRechazada catch (e) {
      _volver(actual);
      // Ya no está o ya se llegó al máximo: se muestra lo que hay.
      if (e.codigo == 404 || e.motivo == 'limite_de_contactos') {
        unawaited(cargar());
      }
      return ContactoFallo(
        sinConexion: false,
        mensaje: e.errores.values.firstOrNull ?? e.mensaje,
        porCampo: e.errores,
      );
    } on Object {
      _volver(actual);
      return const ContactoFallo(sinConexion: false);
    }
  }

  void _volver(ContactosEstado anterior) {
    if (isClosed) return;
    emit(
      anterior is ContactosListos ? ContactosListos(anterior.lista) : anterior,
    );
  }
}
