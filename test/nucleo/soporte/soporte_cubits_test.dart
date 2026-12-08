// Los cubits de soporte: nuevo ticket (categoría, capturas, envío en línea),
// «Mis tickets» (filtro y páginas) y el detalle (responder, cerrar, reabrir).
// Usan `SoporteDemo` con reloj fijo y un repositorio que falla a pedido.

import 'dart:typed_data';

import 'package:agroya/nucleo/camara/selector_imagen.dart';
import 'package:agroya/nucleo/marketplace/dominio/falla.dart';
import 'package:agroya/nucleo/marketplace/foto_preparador.dart';
import 'package:agroya/nucleo/soporte/data/soporte_demo.dart';
import 'package:agroya/nucleo/soporte/domain/soporte.dart';
import 'package:agroya/nucleo/soporte/presentation/capturas_ticket.dart';
import 'package:agroya/nucleo/soporte/presentation/nuevo_ticket_cubit.dart';
import 'package:agroya/nucleo/soporte/presentation/ticket_detalle_cubit.dart';
import 'package:agroya/nucleo/soporte/presentation/tickets_cubit.dart';
import 'package:flutter_test/flutter_test.dart';

import '../marketplace/dobles_foto.dart';

final _ahora = DateTime(2026, 12, 8, 10);

SoporteDemo _demo({List<TicketSoporte>? tickets, int porPagina = 10}) =>
    SoporteDemo(reloj: () => _ahora, tickets: tickets, porPagina: porPagina);

TicketSoporte _t(int id, {EstadoTicket estado = EstadoTicket.abierto}) =>
    TicketSoporte(
      id: id,
      categoria: CategoriaTicket.consulta,
      asunto: 'Ticket $id',
      detalle: 'Detalle del ticket $id',
      estado: estado,
      creadoEn: _ahora.subtract(Duration(hours: id)),
      actualizadoEn: _ahora.subtract(Duration(hours: id)),
      cerradoEn: estado == EstadoTicket.cerrado ? _ahora : null,
      reabribleHasta: estado == EstadoTicket.cerrado
          ? _ahora.add(const Duration(days: 3))
          : null,
    );

/// Un repositorio que falla con [falla] en toda operación de red.
class _Falla extends SoporteDemo {
  _Falla(this.falla) : super(reloj: () => _ahora);

  FallaMarketplace? falla;

  @override
  Future<TicketSoporte> abrir(NuevoTicket nuevo) async {
    if (falla != null) throw falla!;
    return super.abrir(nuevo);
  }

  @override
  Future<TicketSoporte> responder(
    int id, {
    required String texto,
    List<Uint8List> capturas = const [],
  }) async {
    if (falla != null) throw falla!;
    return super.responder(id, texto: texto, capturas: capturas);
  }

  @override
  Future<PaginaTickets> listar({EstadoTicket? estado, int pagina = 1}) async {
    if (falla != null) throw falla!;
    return super.listar(estado: estado, pagina: pagina);
  }

  @override
  Future<TicketSoporte> ver(int id) async {
    if (falla != null) throw falla!;
    return super.ver(id);
  }
}

void main() {
  group('NuevoTicketCubit', () {
    NuevoTicketCubit crear(
      SoporteRepositorio repo, {
      SelectorImagen? selector,
    }) => NuevoTicketCubit(
      repo,
      preparadorDePrueba(selector),
      app: 'operador',
      versionApp: () async => '2.0.1',
    );

    test('envía con la app, la versión y la categoría elegida', () async {
      final repo = _demo();
      final cubit = crear(repo)..elegirCategoria(CategoriaTicket.sugerencia);
      await cubit.enviar(asunto: 'Una idea', detalle: 'Filtrar por cultivo');
      final enviado = cubit.state.enviado!;
      expect(enviado.categoria, CategoriaTicket.sugerencia);
      expect(enviado.app, 'operador');
      expect(enviado.versionApp, '2.0.1');
      expect(cubit.state.enviando, isFalse);
      final lista = await repo.listar();
      expect(lista.tickets.first.id, enviado.id);
    });

    test('sin categoría no envía nada', () async {
      final repo = _demo();
      final cubit = crear(repo);
      await cubit.enviar(asunto: 'a', detalle: 'detalle largo');
      expect(cubit.state.enviado, isNull);
      expect((await repo.listar()).total, 3);
    });

    test('sin red conserva lo escrito y no encola', () async {
      final repo = _Falla(const SinConexion());
      final cubit = crear(repo)..elegirCategoria(CategoriaTicket.queja);
      await cubit.enviar(asunto: 'a', detalle: 'detalle largo');
      expect(cubit.state.falla, isA<SinConexion>());
      expect(cubit.state.enviado, isNull);
      expect(cubit.state.enviando, isFalse);
      repo.falla = null;
      await cubit.enviar(asunto: 'a', detalle: 'detalle largo');
      expect(cubit.state.enviado, isNotNull);
      expect(cubit.state.falla, isNull);
    });

    test('un rechazo del servidor llega con su código', () async {
      final repo = _Falla(const OperacionRechazada('tope', codigo: 429));
      final cubit = crear(repo)..elegirCategoria(CategoriaTicket.queja);
      await cubit.enviar(asunto: 'a', detalle: 'detalle largo');
      expect((cubit.state.falla! as OperacionRechazada).codigo, 429);
    });

    test('agrega y quita capturas, y respeta el máximo del servidor', () async {
      final cubit = crear(_demo());
      await cubit.cargarLimites();
      for (var i = 0; i < 5; i++) {
        await cubit.agregarCaptura(OrigenFoto.galeria);
      }
      expect(cubit.state.capturas.imagenes, hasLength(5));
      expect(cubit.state.capturas.llenas, isTrue);
      await cubit.agregarCaptura(OrigenFoto.camara);
      expect(cubit.state.capturas.imagenes, hasLength(5));
      expect(cubit.state.capturas.fallo, FalloCaptura.llenas);
      cubit.quitarCaptura(0);
      expect(cubit.state.capturas.imagenes, hasLength(4));
      expect(cubit.state.capturas.fallo, isNull);
    });

    test('cancelar el selector no agrega nada ni falla', () async {
      final cubit = crear(
        _demo(),
        selector: SelectorImagenFalso(cancela: true),
      );
      await cubit.agregarCaptura(OrigenFoto.camara);
      expect(cubit.state.capturas.imagenes, isEmpty);
      expect(cubit.state.capturas.fallo, isNull);
    });

    test('un teléfono sin cámara lo dice', () async {
      final cubit = crear(
        _demo(),
        selector: SelectorImagenFalso()..sinCamara = true,
      );
      await cubit.agregarCaptura(OrigenFoto.camara);
      expect(cubit.state.capturas.fallo, FalloCaptura.sinCamara);
    });

    test('envía las capturas elegidas', () async {
      final repo = _demo();
      final cubit = crear(repo)..elegirCategoria(CategoriaTicket.consulta);
      await cubit.agregarCaptura(OrigenFoto.galeria);
      await cubit.agregarCaptura(OrigenFoto.camara);
      await cubit.enviar(asunto: 'Con fotos', detalle: 'Mira las capturas');
      expect(cubit.state.enviado!.capturas, hasLength(2));
    });
  });

  group('TicketsCubit', () {
    test('carga la primera página, la más nueva primero', () async {
      final cubit = TicketsCubit(_demo());
      await cubit.cargar();
      expect(cubit.state.cargandoInicial, isFalse);
      expect(cubit.state.tickets.map((t) => t.id), [2, 3, 1]);
      expect(cubit.state.hayMas, isFalse);
    });

    test('pide la página siguiente sin repetir tickets', () async {
      final repo = _demo(
        tickets: [for (var i = 1; i <= 5; i++) _t(i)],
        porPagina: 2,
      );
      final cubit = TicketsCubit(repo);
      await cubit.cargar();
      expect(cubit.state.tickets, hasLength(2));
      expect(cubit.state.hayMas, isTrue);
      await cubit.cargarMas();
      await cubit.cargarMas();
      expect(cubit.state.tickets.map((t) => t.id), [1, 2, 3, 4, 5]);
      expect(cubit.state.hayMas, isFalse);
      await cubit.cargarMas();
      expect(cubit.state.tickets, hasLength(5));
    });

    test('filtra por estado pidiéndolo al servidor', () async {
      final repo = _demo(
        tickets: [
          _t(1),
          _t(2, estado: EstadoTicket.cerrado),
          _t(3),
        ],
      );
      final cubit = TicketsCubit(repo);
      await cubit.cargar();
      await cubit.filtrar(EstadoTicket.cerrado);
      expect(cubit.state.filtro, EstadoTicket.cerrado);
      expect(cubit.state.tickets.map((t) => t.id), [2]);
      await cubit.filtrar(null);
      expect(cubit.state.tickets, hasLength(3));
    });

    test('sin red muestra el fallo y reintentar lo resuelve', () async {
      final repo = _Falla(const SinConexion());
      final cubit = TicketsCubit(repo);
      await cubit.cargar();
      expect(cubit.state.falla, isA<SinConexion>());
      expect(cubit.state.tickets, isEmpty);
      repo.falla = null;
      await cubit.cargar();
      expect(cubit.state.falla, isNull);
      expect(cubit.state.tickets, isNotEmpty);
    });

    test('si falla una página siguiente conserva lo cargado', () async {
      final cubit = TicketsCubit(
        _FallaEnSegunda([for (var i = 1; i <= 4; i++) _t(i)]),
      );
      await cubit.cargar();
      await cubit.cargarMas();
      expect(cubit.state.tickets, hasLength(2));
      expect(cubit.state.fallaPagina, isA<SinConexion>());
      expect(cubit.state.cargandoMas, isFalse);
    });
  });

  group('TicketDetalleCubit', () {
    TicketDetalleCubit crear(SoporteRepositorio repo, int id) =>
        TicketDetalleCubit(repo, preparadorDePrueba(), id);

    test('carga el ticket con su conversación', () async {
      final cubit = crear(_demo(), 3);
      await cubit.cargar();
      expect(cubit.state.cargando, isFalse);
      expect(cubit.state.ticket!.mensajes.single.autor, AutorTicket.soporte);
    });

    test('un ticket ajeno responde 404 con su mensaje', () async {
      final cubit = crear(_demo(), 99);
      await cubit.cargar();
      expect(cubit.state.ticket, isNull);
      expect((cubit.state.falla! as OperacionRechazada).codigo, 404);
    });

    test('responder agrega el mensaje y pasa a en atención', () async {
      final cubit = crear(_demo(), 3);
      await cubit.cargar();
      await cubit.agregarCaptura(OrigenFoto.galeria);
      final ok = await cubit.responder(' Ya actualicé ');
      expect(ok, isTrue);
      final t = cubit.state.ticket!;
      expect(t.estado, EstadoTicket.enAtencion);
      expect(t.mensajes.last.texto, 'Ya actualicé');
      expect(t.mensajes.last.capturas, hasLength(1));
      expect(cubit.state.capturas.imagenes, isEmpty);
      expect(cubit.state.ocupado, isFalse);
    });

    test('responder vacío no llama al servidor', () async {
      final cubit = crear(_demo(), 3);
      await cubit.cargar();
      expect(await cubit.responder('   '), isFalse);
      expect(cubit.state.ticket!.mensajes, hasLength(1));
    });

    test('si responder falla, el ticket queda como estaba y lo dice', () async {
      final repo = _Falla(null);
      final cubit = crear(repo, 3);
      await cubit.cargar();
      repo.falla = const SinConexion();
      expect(await cubit.responder('hola'), isFalse);
      expect(cubit.state.fallaAccion, isA<SinConexion>());
      expect(cubit.state.ticket!.mensajes, hasLength(1));
      expect(cubit.state.ocupado, isFalse);
    });

    test('cerrar lo deja cerrado con plazo para reabrir', () async {
      final cubit = crear(_demo(), 2);
      await cubit.cargar();
      expect(await cubit.cerrar(), isTrue);
      final t = cubit.state.ticket!;
      expect(t.cerrado, isTrue);
      expect(t.puedeReabrir(_ahora), isTrue);
    });

    test('reabrir un cerrado dentro del plazo lo deja abierto', () async {
      final cubit = crear(_demo(), 1);
      await cubit.cargar();
      expect(await cubit.reabrir(), isTrue);
      expect(cubit.state.ticket!.estado, EstadoTicket.abierto);
      expect(cubit.state.ticket!.reabribleHasta, isNull);
    });

    test('reabrir fuera de plazo muestra el rechazo del servidor', () async {
      final vencido = TicketSoporte(
        id: 7,
        categoria: CategoriaTicket.consulta,
        asunto: 'Viejo',
        detalle: 'Un ticket viejo',
        estado: EstadoTicket.cerrado,
        creadoEn: _ahora.subtract(const Duration(days: 40)),
        actualizadoEn: _ahora.subtract(const Duration(days: 30)),
        cerradoEn: _ahora.subtract(const Duration(days: 30)),
        reabribleHasta: _ahora.subtract(const Duration(days: 16)),
      );
      final cubit = crear(_demo(tickets: [vencido]), 7);
      await cubit.cargar();
      expect(cubit.state.ticket!.puedeReabrir(_ahora), isFalse);
      expect(await cubit.reabrir(), isFalse);
      expect((cubit.state.fallaAccion! as OperacionRechazada).codigo, 422);
      expect(cubit.state.ticket!.cerrado, isTrue);
    });

    test('no deja responder en un cerrado: el servidor responde 409', () async {
      final cubit = crear(_demo(), 1);
      await cubit.cargar();
      expect(await cubit.responder('hola'), isFalse);
      expect((cubit.state.fallaAccion! as OperacionRechazada).codigo, 409);
    });
  });
}

/// La primera página sale bien y la segunda falla sin red.
class _FallaEnSegunda extends SoporteDemo {
  _FallaEnSegunda(List<TicketSoporte> tickets)
    : super(reloj: () => _ahora, tickets: tickets, porPagina: 2);

  @override
  Future<PaginaTickets> listar({EstadoTicket? estado, int pagina = 1}) async {
    if (pagina > 1) throw const SinConexion();
    return super.listar(estado: estado, pagina: pagina);
  }
}
