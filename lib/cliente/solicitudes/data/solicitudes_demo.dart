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

  static bool _editable(EstadoSolicitud e) =>
      e == EstadoSolicitud.abierta || e == EstadoSolicitud.conOfertas;

  static const _camposDemo = {
    'hectareas_solicitadas',
    'cultivo',
    'producto_indicado',
    'ventana_desde',
    'ventana_hasta',
    'observaciones',
    'detalle_hectareas',
    'precio_ha_propuesto',
    'justificacion_precio',
    'terreno_id',
    'disposicion_lotes',
  };

  /// Antes de adjudicar no hay foto del operador: solo se agrega a una
  /// solicitud que ya tiene operador.
  Solicitud _conFoto(Solicitud s) {
    final nombre = s.nombreProveedor;
    final conAcciones = s.copiarCon(
      // Como el servidor: solo una cancelada que aún no se republicó.
      acciones: AccionesSolicitud(
        puedeRepublicar:
            s.estado == EstadoSolicitud.cancelada && s.republicadaEnId == null,
        // Como el servidor: hasta antes de adjudicar.
        puedeEditar: _editable(s.estado),
        camposEditables: _editable(s.estado) ? _camposDemo : const {},
      ),
    );
    if (fotoOperador == null || nombre == null || !s.estado.conOperador) {
      return conAcciones;
    }
    return conAcciones.copiarCon(fotoProveedorUrl: fotoOperador!(nombre));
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

  /// Simula que el operador marcó «Trabajo terminado» (ADR 0061): el cliente
  /// no puede hacerlo.
  Future<void> terminadaPorElOperador(String id) async {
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

  @override
  Future<Solicitud> editar(String id, CambiosSolicitud c) async {
    await Future<void>.delayed(latencia);
    _almacen.exigirRed();
    final s = _almacen.porId(id);
    if (s == null || !_editable(s.estado)) {
      throw const OperacionRechazada(
        'La solicitud ya no se puede editar.',
        codigo: 409,
        motivo: 'estado_no_permite_edicion',
      );
    }
    // Como el servidor: un cambio de fondo (ver `camposDeFondo`) cierra las
    // ofertas y la solicitud vuelve a «abierta».
    final fondo = c.tocaFondo;
    final terreno = c.terrenoId == null
        ? null
        : _almacen.datos.lotes.where((l) => l.id == c.terrenoId).firstOrNull;
    final editada = s.copiarCon(
      lote: terreno,
      hectareas: c.hectareas,
      cultivo: c.cultivo,
      producto: c.productoIndicado,
      ventanaDesde: c.ventanaDesde,
      ventanaHasta: c.ventanaHasta,
      observaciones: c.observaciones,
      detalleHectareas: c.detalleHectareas,
      precioHaPropuesto: c.precioHa,
      tipoAplicacion: c.tipoAplicacion,
      tipoInsumo: c.tipoInsumo,
      productos: c.productos,
      numeroAplicaciones: c.numeroAplicaciones,
      aportaProducto: c.aportaProducto,
      urgente: c.urgente,
      fechaLimite: c.fechaLimite,
      motivoUrgencia: c.motivoUrgencia,
      limpieza: c.limpieza,
      disposicionLotes: c.quitarDisposicionLotes
          ? null
          : c.disposicionLotes ?? s.disposicionLotes,
      estado: fondo && s.estado == EstadoSolicitud.conOfertas
          ? EstadoSolicitud.abierta
          : null,
      ofertasVigentes: fondo ? 0 : null,
    );
    _almacen.reemplazar(editada);
    return _conFoto(editada);
  }

  @override
  Future<Solicitud> republicar(String id, {bool publicar = true}) async {
    await Future<void>.delayed(latencia);
    _almacen.exigirRed();
    final s = _almacen.porId(id);
    if (s == null) {
      throw const OperacionRechazada(
        'No encontramos lo que buscas. Puede haber cambiado.',
        codigo: 404,
      );
    }
    if (s.estado != EstadoSolicitud.cancelada) {
      throw const OperacionRechazada(
        'Esta solicitud no se puede volver a publicar.',
        codigo: 409,
        motivo: 'estado_no_permite_republicar',
      );
    }
    final ahora = _almacen.ahora;
    final estado = publicar
        ? EstadoSolicitud.abierta
        : EstadoSolicitud.borrador;
    final copia = _almacen.agregarSolicitud(
      'republicar-$id',
      Solicitud(
        id: _almacen.nuevoId(),
        lote: s.lote,
        hectareas: s.hectareas,
        cultivo: s.cultivo,
        producto: s.producto,
        tipoAplicacion: s.tipoAplicacion,
        ventanaDesde: s.ventanaDesde,
        ventanaHasta: s.ventanaHasta,
        observaciones: s.observaciones,
        accesos: s.accesos,
        precioHaPropuesto: s.precioHaPropuesto,
        montoEstimado: s.hectareas * s.precioHaPropuesto,
        estado: estado,
        publicadaEn: publicar ? ahora : null,
        venceEn: publicar ? ahora.add(const Duration(days: 7)) : null,
        historial: [CambioEstado(estado: estado, momento: ahora)],
        ofertasVigentes: 0,
        republicadaDeId: id,
      ),
    );
    _almacen.reemplazar(s.copiarCon(republicadaEnId: copia.id));
    return copia;
  }
}
