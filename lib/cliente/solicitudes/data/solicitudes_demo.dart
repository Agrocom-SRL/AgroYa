import 'dart:async';

import 'package:decimal/decimal.dart';

import '../../../nucleo/marketplace/dominio/dominio.dart';
import '../../demo/almacen_demo_cliente.dart';
import '../../../nucleo/paginacion/pagina_de.dart';
import '../../../nucleo/paginacion/pagina_demo.dart';
import '../domain/resumen_solicitudes.dart';
import '../domain/solicitud.dart';
import '../domain/solicitudes_repositorio.dart';

class SolicitudesDemo implements SolicitudesRepositorio {
  SolicitudesDemo(
    this._almacen, {
    this.latencia = const Duration(milliseconds: 300),
    this.fotoOperador,
  });

  final AlmacenDemoCliente _almacen;
  final Duration latencia;

  /// Foto de relleno del operador adjudicado (`avatarDemo`), solo para las
  /// pantallas posteriores a adjudicar. Las pruebas la dejan nula: quedan
  /// las iniciales, sin red.
  final String Function(String nombre)? fotoOperador;

  /// Antes de adjudicar no hay foto del operador: solo se agrega a una
  /// solicitud que ya tiene operador.
  Solicitud _conFoto(Solicitud s) {
    final nombre = s.nombreProveedor;
    if (fotoOperador == null || nombre == null || !s.estado.conOperador) {
      return s;
    }
    return s.copiarCon(fotoProveedorUrl: fotoOperador!(nombre));
  }

  @override
  Stream<List<Solicitud>> observar() async* {
    _almacen.exigirRed();
    yield* _almacen.observar().map((l) => [for (final s in l) _conFoto(s)]);
  }

  @override
  Future<PaginaSolicitudes> pagina({Object? desde}) async {
    _almacen.exigirRed();
    final numero = (desde as int?) ?? 1;
    final todas = [for (final s in _almacen.solicitudes) _conFoto(s)];
    final completadas = [
      for (final s in todas)
        if (s.estado == EstadoSolicitud.finalizada ||
            s.estado == EstadoSolicitud.calificada)
          s,
    ];
    final porMes = <String, Decimal>{};
    for (final s in completadas) {
      final mes =
          '${s.ventanaDesde.year}-'
          '${s.ventanaDesde.month.toString().padLeft(2, '0')}';
      porMes[mes] = (porMes[mes] ?? Decimal.zero) + s.hectareas;
    }
    return PaginaSolicitudes(
      pagina: PaginaDe(
        items: PaginaDemo.de(todas, numero),
        siguiente: numero < PaginaDemo.paginas(todas.length)
            ? numero + 1
            : null,
      ),
      resumen: ResumenSolicitudes(
        hectareasFumigadas: completadas.fold(
          Decimal.zero,
          (a, s) => a + s.hectareas,
        ),
        hectareasPorMes: porMes,
        todas: todas.length,
        activas: todas.where((s) => s.estado.activa).length,
        terminadas: completadas.length,
      ),
    );
  }

  @override
  Stream<void> get alCambiar => _almacen.observar().skip(1).map((_) {});

  @override
  Future<Solicitud?> porId(String id) async {
    _almacen.exigirRed();
    final s = _almacen.porId(id);
    return s == null ? null : _conFoto(s);
  }

  @override
  Future<void> refrescar() async {
    _almacen.exigirRed();
    _almacen.reemplazarTodas();
  }

  @override
  Future<void> cambiarPrecio(
    String id,
    Decimal precioHa, {
    String? justificacion,
  }) async {
    await Future<void>.delayed(latencia);
    _almacen.exigirRed();
    final s = _almacen.porId(id);
    if (s == null || !s.estado.negociando) return;
    _almacen.reemplazar(s.copiarCon(precioHaPropuesto: precioHa));
  }

  @override
  Future<void> cancelar(String id, String motivo) async {
    await Future<void>.delayed(latencia);
    _almacen.exigirRed();
    final s = _almacen.porId(id);
    if (s == null) return;
    _almacen.reemplazar(s.copiarCon(estado: EstadoSolicitud.cancelada));
  }

  @override
  Future<void> renovar(String id) async {
    await Future<void>.delayed(latencia);
    _almacen.exigirRed();
    final s = _almacen.porId(id);
    if (s == null || s.estado != EstadoSolicitud.expirada) return;
    _almacen.reemplazar(s.copiarCon(estado: EstadoSolicitud.abierta));
  }

  @override
  Future<void> finalizar(String id) async {
    await Future<void>.delayed(latencia);
    _almacen.exigirRed();
    final s = _almacen.porId(id);
    if (s == null) return;
    if (s.estado != EstadoSolicitud.adjudicada &&
        s.estado != EstadoSolicitud.enEjecucion) {
      throw const OperacionRechazada(
        'Este trabajo ya no se puede marcar como terminado.',
        codigo: 409,
        motivo: 'estado_no_permite_finalizar',
      );
    }
    _almacen.reemplazar(
      s.copiarCon(
        estado: EstadoSolicitud.finalizada,
        montoFinal: s.montoAcordado ?? s.totalEstimado,
        calificacion: const CalificacionDeSolicitud(puedeCalificar: true),
      ),
    );
  }

  @override
  Future<void> rescindir(String id, String motivo) async {
    await Future<void>.delayed(latencia);
    _almacen.exigirRed();
    final s = _almacen.porId(id);
    if (s == null) return;
    if (s.estado != EstadoSolicitud.adjudicada &&
        s.estado != EstadoSolicitud.enEjecucion) {
      throw const OperacionRechazada(
        'Este trabajo ya no se puede rescindir.',
        codigo: 409,
        motivo: 'estado_no_permite_rescindir',
      );
    }
    _almacen.reemplazar(
      s.copiarCon(
        estado: EstadoSolicitud.cancelada,
        rescindidaPor: RescindidaPor.cliente,
        motivoRescision: motivo.trim(),
        rescindidaEn: _almacen.ahora,
        calificacion: const CalificacionDeSolicitud(puedeCalificar: true),
      ),
    );
  }
}
