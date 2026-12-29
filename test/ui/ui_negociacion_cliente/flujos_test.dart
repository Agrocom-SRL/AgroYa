// Comportamiento de las pantallas del cliente de la negociación (solicitudes,
// ofertas, seguimiento, chat, calificación y reclamo) contra los
// repositorios demo.

import 'package:agroya/cliente/solicitudes/presentation/republicar_solicitud.dart';
import 'package:agroya/cliente/solicitudes/data/solicitudes_demo.dart';
import 'dart:async';

import 'package:decimal/decimal.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:agroya/cliente/cuenta/domain/cuenta_repositorio.dart';
import 'package:agroya/cliente/demo/almacen_demo_cliente.dart';
import 'package:agroya/cliente/di/dependencias_cliente.dart';
import 'package:agroya/cliente/ofertas/data/ofertas_demo.dart';
import 'package:agroya/cliente/ofertas/domain/comparador_ofertas.dart';
import 'package:agroya/cliente/ofertas/domain/oferta_recibida.dart';
import 'package:agroya/cliente/ofertas/domain/ofertas_repositorio.dart';
import 'package:agroya/cliente/ofertas/presentation/ofertas_cubit.dart';
import 'package:agroya/cliente/ofertas/presentation/ofertas_pantalla.dart';
import 'package:agroya/cliente/problema/presentation/reportar_problema_pantalla.dart';
import 'package:agroya/nucleo/chat/domain/chat.dart';
import 'package:agroya/nucleo/chat/domain/chat_repositorio.dart';
import 'package:agroya/cliente/chat/presentation/chat_pantalla.dart';
import 'package:agroya/cliente/solicitudes/domain/solicitud.dart';
import 'package:agroya/cliente/solicitudes/presentation/historial_pantalla.dart';
import 'package:agroya/nucleo/calificar/presentation/calificar_pagina.dart';
import 'package:agroya/cliente/solicitudes/presentation/solicitud_detalle_pantalla.dart';
import 'package:agroya/nucleo/marketplace/demo/datos_demo.dart';
import 'package:agroya/nucleo/marketplace/dominio/dominio.dart';
import 'package:agroya/nucleo/marketplace/ui/marketplace_ui.dart';
import 'package:agroya/nucleo/ui/componentes/imagen_red_campo.dart';
import 'package:agroya/nucleo/ui/componentes/visor_fotos_campo.dart';
import 'package:agroya/nucleo/ui/paleta_campo.dart';
import 'package:agroya/nucleo/ui/tokens_campo.dart';

import 'package:agroya/nucleo/flavor.dart';

import 'ayudas.dart';

/// Teléfono muy alto: la lista de ofertas arma sus tarjetas a medida que se
/// ven, y estas pruebas tocan las tres.
const _alta = Variante(ModoVisualCampo.claro, Size(412, 2400), 1);

/// Chat sin ningún mensaje (ni siquiera el del sistema).
class _ChatSinMensajes implements ChatRepositorio {
  _ChatSinMensajes({this.soloLectura = false});

  final bool soloLectura;

  @override
  Future<PaginaMensajes> mensajes(
    String solicitudId, {
    String? despues,
    String? antes,
  }) async => PaginaMensajes(mensajes: const [], soloLectura: soloLectura);

  @override
  Future<void> marcarLeidos(String solicitudId, String cursor) async {}

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

/// El `onPressed` del botón con la clave [clave] (o del que envuelve).
VoidCallback? alPresionar(WidgetTester tester, String clave) {
  final boton = find.descendant(
    of: find.byKey(ValueKey(clave)),
    matching: find.byWidgetPredicate((w) => w is ButtonStyleButton),
    matchRoot: true,
  );
  return tester.widget<ButtonStyleButton>(boton.first).onPressed;
}

/// Cuenta del cliente todavía sin aprobar.
class _CuentaPendiente implements CuentaRepositorio {
  _CuentaPendiente(this._almacen);

  final AlmacenDemoCliente _almacen;

  @override
  Future<CuentaCliente> cuenta() async => CuentaCliente(
    nombre: 'Cliente de prueba',
    empresa: '',
    telefono: '',
    usuario: 'cliente',
    serviciosTotales: _almacen.solicitudes.length,
    estado: EstadoCuentaCliente.pendiente,
  );
}

/// Ofertas de la demo como las manda el contrato: con nombre y foto del
/// operador (`proveedor.foto_url`), que la pantalla no debe mostrar antes de
/// adjudicar.
class _OfertasConFoto implements OfertasRepositorio {
  _OfertasConFoto(this._base, {this.fotosDron = const []});

  final OfertasRepositorio _base;

  /// Fotos del dron que se agregan a cada operador (la demo no trae).
  final List<FotoDron> fotosDron;

  OfertaRecibida _conFoto(OfertaRecibida o) {
    final p = o.proveedor;
    return OfertaRecibida(
      id: o.id,
      solicitudId: o.solicitudId,
      numero: o.numero,
      autor: o.autor,
      precioHa: o.precioHa,
      montoEstimado: o.montoEstimado,
      estado: o.estado,
      esDefinitiva: o.esDefinitiva,
      aceptaPropuesta: o.aceptaPropuesta,
      nota: o.nota,
      justificacionPrecio: o.justificacionPrecio,
      venceEn: o.venceEn,
      creadaEn: o.creadaEn,
      ronda: o.ronda,
      proveedor: ProveedorOfertante(
        id: p.id,
        nombre: p.nombre,
        calificacion: p.calificacion,
        calificaciones: p.calificaciones,
        tasaCancelacion: p.tasaCancelacion,
        marcaDron: p.marcaDron,
        modeloDron: p.modeloDron,
        capacidadLitros: p.capacidadLitros,
        fotosDron: fotosDron.isEmpty ? p.fotosDron : fotosDron,
        tipo: p.tipo,
        fotoUrl: 'https://ejemplo.invalid/foto-${p.id}.jpg',
      ),
    );
  }

  @override
  Future<List<OfertaRecibida>> deLaSolicitud(
    String solicitudId, {
    FiltrosOfertas filtros = const FiltrosOfertas(),
  }) async => [
    for (final o in await _base.deLaSolicitud(solicitudId, filtros: filtros))
      _conFoto(o),
  ];

  @override
  Future<void> aceptar(String ofertaId) => _base.aceptar(ofertaId);

  @override
  Future<void> contraofertar(
    String ofertaId, {
    required Decimal precioHa,
    required String claveIdempotencia,
    String? nota,
    String? justificacionPrecio,
  }) => _base.contraofertar(
    ofertaId,
    precioHa: precioHa,
    claveIdempotencia: claveIdempotencia,
    nota: nota,
    justificacionPrecio: justificacionPrecio,
  );

  @override
  Future<void> rechazar(String ofertaId) => _base.rechazar(ofertaId);
}

typedef DependenciasClienteFactory =
    DependenciasCliente Function(AlmacenDemoCliente almacen);

const _rechazo = OperacionRechazada(
  'Tu cuenta está suspendida.',
  codigo: 403,
  motivo: 'cuenta_restringida',
);

class _Restringida extends SolicitudesDemo {
  _Restringida(super.almacen) : super(latencia: Duration.zero);

  bool activa = false;

  @override
  Future<void> cancelar(String id, String motivo) =>
      activa ? Future.error(_rechazo) : super.cancelar(id, motivo);

  @override
  Future<Solicitud> republicar(String id, {bool publicar = true}) =>
      Future.error(_rechazo);
}

class _OtraParte extends OfertasDemo {
  _OtraParte(super.almacen) : super(latencia: Duration.zero);

  @override
  Future<void> aceptar(String ofertaId) async => throw const OperacionRechazada(
    'x',
    codigo: 409,
    motivo: 'otra_parte_no_disponible',
  );
}

/// Ofertas que rechazan al aceptar con [fallo] y que pueden guardarse una
/// ([oculta]) para que «llegue» después.
class _Guionada extends OfertasDemo {
  _Guionada(super.almacen) : super(latencia: Duration.zero);

  Object? fallo;
  String? oculta;

  @override
  Future<List<OfertaRecibida>> deLaSolicitud(
    String solicitudId, {
    FiltrosOfertas filtros = const FiltrosOfertas(),
  }) async => [
    for (final o in await super.deLaSolicitud(solicitudId, filtros: filtros))
      if (o.id != oculta) o,
  ];

  @override
  Future<void> aceptar(String ofertaId) async => throw fallo!;
}

const _mensaje = ValueKey('bloqueo-mensaje');

Future<void> _tocar(WidgetTester tester, Finder boton) async {
  await tester.ensureVisible(boton);
  await asentar(tester);
  await tester.tap(boton);
  await asentar(tester, veces: 10);
}

void main() {
  Widget historial() => Scaffold(
    body: SafeArea(child: HistorialPantalla(reloj: () => ahoraDePrueba)),
  );

  Widget ofertas(String id) =>
      OfertasPantalla(solicitudId: id, reloj: () => ahoraDePrueba);

  Future<void> bajarHasta(WidgetTester tester, Finder objetivo) async {
    await tester.dragUntilVisible(
      objetivo,
      find.byType(ListView).first,
      const Offset(0, -250),
    );
    await tester.ensureVisible(objetivo);
    await asentar(tester, veces: 2);
  }

  /// Abre el control de orden del comparador y elige [etiqueta] (el
  /// predeterminado es «Recomendado»: propios primero y luego por
  /// calificación).
  Future<void> ordenarPor(WidgetTester tester, String etiqueta) async {
    await tester.tap(find.byKey(const ValueKey('abrir-orden')));
    await asentar(tester);
    await tester.tap(find.text(etiqueta).last);
    await asentar(tester, veces: 6);
  }

  group('historial', () {
    testWidgets('resume lo fumigado y filtra la lista', (tester) async {
      final almacen = almacenDePrueba();
      await montar(
        tester,
        flavor: Flavor.cliente,
        pantalla: historial(),
        dependencias: dependenciasDePrueba(almacen),
      );
      await asentar(tester);
      expect(find.text('Mis solicitudes'), findsOneWidget);
      expect(find.text('520 ha', findRichText: true), findsOneWidget);
      expect(find.byKey(const ValueKey('solicitud-4101')), findsOneWidget);

      await tester.tap(
        find.byKey(const ValueKey('historial-filtro-completados')),
      );
      await asentar(tester);
      expect(find.byKey(const ValueKey('solicitud-4103')), findsOneWidget);
      expect(find.byKey(const ValueKey('solicitud-4101')), findsNothing);

      await tester.tap(find.byKey(const ValueKey('historial-filtro-activos')));
      await asentar(tester);
      expect(find.byKey(const ValueKey('solicitud-4101')), findsOneWidget);
      expect(find.byKey(const ValueKey('solicitud-4104')), findsNothing);
    });

    testWidgets('sin conexión ofrece reintentar y se recupera', (tester) async {
      final almacen = almacenDePrueba()..sinRed = true;
      await montar(
        tester,
        flavor: Flavor.cliente,
        pantalla: historial(),
        dependencias: dependenciasDePrueba(almacen),
      );
      await asentar(tester);
      expect(find.text('Sin conexión'), findsOneWidget);
      almacen.sinRed = false;
      await tester.tap(find.text('Reintentar ahora'));
      await asentar(tester);
      expect(find.text('Mis solicitudes'), findsOneWidget);
      expect(find.byKey(const ValueKey('solicitud-4101')), findsOneWidget);
    });

    testWidgets('abre el detalle de la solicitud tocada', (tester) async {
      final almacen = almacenDePrueba();
      await montar(
        tester,
        flavor: Flavor.cliente,
        pantalla: historial(),
        dependencias: dependenciasDePrueba(almacen),
      );
      await asentar(tester);
      await tester.tap(find.byKey(const ValueKey('solicitud-4102')));
      await asentar(tester, veces: 10);
      expect(find.byType(SolicitudDetallePantalla), findsOneWidget);
      expect(find.text('Soya Norte'), findsNothing);
      expect(find.text('La Curva'), findsWidgets);
    });
  });

  group('detalle', () {
    Future<AlmacenDemoCliente> abrir(WidgetTester tester, String id) async {
      final almacen = almacenDePrueba();
      await montar(
        tester,
        flavor: Flavor.cliente,
        pantalla: SolicitudDetallePantalla(solicitudId: id),
        dependencias: dependenciasDePrueba(almacen),
      );
      await asentar(tester);
      return almacen;
    }

    testWidgets('con ofertas: la acción es compararlas', (tester) async {
      await abrir(tester, '4101');
      expect(find.text('Ver 3 ofertas'), findsOneWidget);
      expect(find.text('Tu precio'), findsOneWidget);
      expect(find.textContaining('110', findRichText: true), findsWidgets);
      await tester.tap(find.byKey(const ValueKey('ver-ofertas')));
      await asentar(tester, veces: 10);
      expect(find.byType(OfertasPantalla), findsOneWidget);
    });

    testWidgets('cambiar el precio actualiza la solicitud', (tester) async {
      final a = await abrir(tester, '4101');
      await tester.tap(find.byKey(const ValueKey('cambiar-precio')));
      await asentar(tester);
      final enviar = find.byKey(const ValueKey('hoja-precio-enviar'));
      // El precio de partida es el vigente; se cambia por otro.
      await tester.enterText(find.byKey(const ValueKey('hoja-precio')), '');
      await asentar(tester);
      expect(
        tester
            .widget<FilledButton>(
              find.descendant(of: enviar, matching: find.byType(FilledButton)),
            )
            .onPressed,
        isNull,
        reason: 'sin precio no se puede guardar',
      );
      await tester.enterText(find.byKey(const ValueKey('hoja-precio')), '118');
      await asentar(tester);
      // El total es de solo lectura y lo calcula la app: 120 ha por 118.
      expect(
        find.descendant(
          of: find.byKey(const ValueKey('total-solo-lectura')),
          matching: find.textContaining('14.160'),
        ),
        findsOneWidget,
      );
      await tester.tap(enviar);
      await asentar(tester, veces: 8);
      expect(a.porId('4101')!.precioHaPropuesto, Decimal.fromInt(118));
      expect(find.byKey(const ValueKey('precio-propuesto')), findsOneWidget);
      expect(find.textContaining('118', findRichText: true), findsWidgets);
    });

    testWidgets('cancelar exige un motivo y cierra la solicitud', (
      tester,
    ) async {
      final a = await abrir(tester, '4101');
      await bajarHasta(
        tester,
        find.byKey(const ValueKey('cancelar-solicitud')),
      );
      await tester.tap(find.byKey(const ValueKey('cancelar-solicitud')));
      await asentar(tester);
      expect(find.text('¿Cancelar la solicitud?'), findsOneWidget);
      final confirmar = find.byKey(const ValueKey('confirmar-cancelar'));
      expect(tester.widget<FilledButton>(confirmar).onPressed, isNull);
      await tester.enterText(
        find.byKey(const ValueKey('motivo-cancelacion')),
        'Cambió la fecha de siembra',
      );
      await asentar(tester);
      await tester.tap(confirmar);
      await asentar(tester, veces: 8);
      expect(a.porId('4101')!.estado, EstadoSolicitud.cancelada);
      expect(find.text('Cancelada'), findsWidgets);
    });

    testWidgets('expirada: se puede volver a abrir', (tester) async {
      final a = await abrir(tester, '4105');
      expect(find.text('Volver a abrir la solicitud'), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('renovar')));
      await asentar(tester, veces: 8);
      expect(a.porId('4105')!.estado, EstadoSolicitud.abierta);
    });

    testWidgets('finalizada: no ofrece precio final y deja calificar', (
      tester,
    ) async {
      final a = await abrir(tester, '4103');
      expect(find.byKey(const ValueKey('precio-final')), findsNothing);
      expect(find.textContaining('Le pagas al operador'), findsNothing);
      await tester.tap(find.byKey(const ValueKey('calificar')));
      await asentar(tester);
      await tester.tap(find.bySemanticsLabel('4 estrellas'));
      await asentar(tester);
      await tester.tap(find.byKey(const ValueKey('enviar-calificacion')));
      await asentar(tester, veces: 8);
      // La página queda en «Ya calificaste»; al volver, el detalle se
      // actualiza.
      expect(find.byKey(const ValueKey('calificar-ya')), findsOneWidget);
      await tester.tap(find.byTooltip('Volver'));
      await asentar(tester, veces: 8);
      expect(a.porId('4103')!.puntajeDelCliente, 4);
      expect(a.porId('4103')!.estado, EstadoSolicitud.calificada);
      expect(find.text('Calificada'), findsWidgets);
      expect(find.byKey(const ValueKey('calificar')), findsNothing);
    });

    testWidgets('calificada: muestra estrellas y no ofrece acción', (
      tester,
    ) async {
      await abrir(tester, '4104');
      await bajarHasta(tester, find.text('Tu calificación'));
      expect(find.text('Tu calificación'), findsOneWidget);
      expect(find.byKey(const ValueKey('calificar')), findsNothing);
    });

    testWidgets('el mapa del lote se abre a pantalla completa', (tester) async {
      await abrir(tester, '4101');
      expect(
        find.byTooltip('Ver el mapa en pantalla completa'),
        findsOneWidget,
      );
      await tester.tap(find.byKey(const ValueKey('detalle-mapa-completo')));
      await asentar(tester);
      expect(find.byTooltip('Cerrar el mapa'), findsOneWidget);
      expect(find.byTooltip('Acercar el mapa'), findsOneWidget);
      await tester.tap(find.byTooltip('Cerrar el mapa'));
      await asentar(tester);
      expect(find.byTooltip('Cerrar el mapa'), findsNothing);

      // Tocar el mapa también lo abre.
      await tester.tap(find.byKey(const ValueKey('detalle-mapa-tocar')));
      await asentar(tester);
      expect(find.byTooltip('Cerrar el mapa'), findsOneWidget);
    });

    testWidgets('sin conexión al abrir ofrece reintentar', (tester) async {
      final almacen = almacenDePrueba()..sinRed = true;
      await montar(
        tester,
        flavor: Flavor.cliente,
        pantalla: const SolicitudDetallePantalla(solicitudId: '4101'),
        dependencias: dependenciasDePrueba(almacen),
      );
      await asentar(tester);
      expect(find.text('Sin conexión'), findsOneWidget);
      almacen.sinRed = false;
      await tester.tap(find.text('Reintentar ahora'));
      await asentar(tester);
      expect(find.text('Tu precio'), findsOneWidget);
    });

    testWidgets('sin conexión al cambiar el precio no pierde el cambio', (
      tester,
    ) async {
      final a = await abrir(tester, '4101');
      await tester.tap(find.byKey(const ValueKey('cambiar-precio')));
      await asentar(tester);
      await tester.enterText(find.byKey(const ValueKey('hoja-precio')), '99');
      await asentar(tester);
      a.sinRed = true;
      await tester.tap(find.byKey(const ValueKey('hoja-precio-enviar')));
      await asentar(tester, veces: 8);
      expect(find.byKey(const ValueKey('aviso-accion')), findsOneWidget);
      expect(a.porId('4101')!.precioHaPropuesto, Decimal.fromInt(110));
    });
  });

  group('ofertas', () {
    Future<AlmacenDemoCliente> abrirOfertas(
      WidgetTester tester, {
      AlmacenDemoCliente? almacen,
      DependenciasClienteFactory? deps,
    }) async {
      final a = almacen ?? almacenDePrueba();
      await montar(
        tester,
        flavor: Flavor.cliente,
        pantalla: ofertas('4101'),
        dependencias: (deps ?? dependenciasDePrueba)(a),
        variante: _alta,
      );
      await asentar(tester);
      return a;
    }

    Finder enTarjeta(String id, Finder f) =>
        find.descendant(of: find.byKey(ValueKey('oferta-$id')), matching: f);

    testWidgets('muestra la galería de la propiedad y se abre en el visor', (
      tester,
    ) async {
      await abrirOfertas(tester);
      final galeria = find.byKey(const ValueKey('ofertas-fotos-propiedad'));
      expect(galeria, findsOneWidget);
      expect(find.text('Fotos de la propiedad'), findsOneWidget);
      final celdas = find.descendant(
        of: galeria,
        matching: find.byWidgetPredicate(
          (w) =>
              w.key is ValueKey<String> &&
              (w.key! as ValueKey<String>).value.startsWith('visor-foto-'),
        ),
      );
      expect(celdas, findsWidgets);
      await tester.tap(celdas.first);
      await tester.pumpAndSettle();
      expect(find.byType(VisorFotosCampo), findsOneWidget);
      expect(find.textContaining('1 de '), findsOneWidget);
      await tester.tap(find.byTooltip('Cerrar las fotos'));
      await tester.pumpAndSettle();
      expect(find.byType(VisorFotosCampo), findsNothing);
    });

    testWidgets('las fotos del dron de la oferta van en la galería común y '
        'se abren en el visor', (tester) async {
      await abrirOfertas(
        tester,
        deps: (a) => dependenciasDePrueba(
          a,
          ofertas: _OfertasConFoto(
            OfertasDemo(a, latencia: Duration.zero),
            fotosDron: const [
              FotoDron(
                id: 'd1',
                ruta: 'assets/imagenes/fondo_dron_pulverizando.jpg',
              ),
              FotoDron(
                id: 'd2',
                ruta: 'assets/imagenes/fondo_dron_sobre_agua.jpg',
              ),
            ],
          ),
        ),
      );
      final galeria = find.byKey(const ValueKey('fotos-dron-of-4101-a'));
      expect(galeria, findsOneWidget);
      expect(find.text('Fotos del dron'), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('foto-dron-of-4101-a-1')));
      await tester.pumpAndSettle();
      expect(find.byType(VisorFotosCampo), findsOneWidget);
      expect(find.text('2 de 2'), findsOneWidget);
    });

    testWidgets(
      'cada operador es una letra; la primera tarjeta va desplegada',
      (tester) async {
        await abrirOfertas(tester);
        expect(find.text('3 ofertas'), findsOneWidget);
        // Orden recomendado: el propio de Agrocom primero y luego por
        // calificación. La letra sigue ese orden de llegada.
        expect(enTarjeta('of-4101-a', find.text('Operador A')), findsOneWidget);
        expect(enTarjeta('of-4101-c', find.text('Operador B')), findsOneWidget);
        expect(enTarjeta('of-4101-b', find.text('Operador C')), findsOneWidget);
        // Un operador propio no se distingue en la app.
        expect(find.textContaining('Propio'), findsNothing);
        expect(find.textContaining('AgroYa'), findsNothing);
        // Ninguna oferta muestra el tipo de proveedor.
        expect(find.text('Independiente'), findsNothing);
        expect(find.text('Dueño de drones'), findsNothing);
        expect(
          enTarjeta('of-4101-a', find.text('Aceptó tu precio')),
          findsOneWidget,
        );
        expect(
          enTarjeta('of-4101-c', find.text('Te contraofertó · ronda 1')),
          findsOneWidget,
        );
        expect(
          enTarjeta('of-4101-b', find.textContaining('Bs 104')),
          findsOneWidget,
        );
        expect(
          enTarjeta(
            'of-4101-a',
            find.textContaining('Bs 110', findRichText: true),
          ),
          findsWidgets,
        );
        expect(find.byKey(const ValueKey('aceptar-of-4101-a')), findsOneWidget);
        expect(find.byKey(const ValueKey('aceptar-of-4101-c')), findsNothing);
        expect(
          find.byKey(const ValueKey('ver-oferta-of-4101-c')),
          findsOneWidget,
        );
        // Tocar otra la despliega y pliega la anterior.
        await tester.tap(find.byKey(const ValueKey('ver-oferta-of-4101-b')));
        await asentar(tester);
        expect(find.byKey(const ValueKey('aceptar-of-4101-b')), findsOneWidget);
        expect(find.byKey(const ValueKey('aceptar-of-4101-a')), findsNothing);
        expect(find.textContaining('menos que tu precio'), findsOneWidget);
        expect(
          find.byKey(const ValueKey('ofertas-nota-privacidad')),
          findsOneWidget,
        );
      },
    );

    testWidgets(
      'antes de adjudicar no muestra nombre, teléfono ni foto del operador',
      (tester) async {
        // Aunque la oferta traiga nombre y foto (el contrato los manda), la
        // pantalla no los muestra hasta adjudicar.
        final almacen = almacenDePrueba();
        await abrirOfertas(
          tester,
          almacen: almacen,
          deps: (a) => dependenciasDePrueba(
            a,
            ofertas: _OfertasConFoto(OfertasDemo(a, latencia: Duration.zero)),
          ),
        );
        Future<void> sinDatosDelOperador() async {
          for (final nombre in [
            DatosDemo.operadorNombre,
            'Marcelo Roca Vaca',
            'Daniela Egüez Rojas',
          ]) {
            final primero = nombre.split(' ').first;
            expect(find.textContaining(primero), findsNothing, reason: nombre);
            expect(
              find.bySemanticsLabel(RegExp(primero)),
              findsNothing,
              reason: nombre,
            );
          }
          expect(find.textContaining('+591'), findsNothing);
          expect(find.byType(AvatarFoto), findsNothing);
          // Solo hay imágenes en la galería de la propiedad (el estado del
          // terreno es del cliente); ninguna es del operador.
          final galeria = find.byKey(const ValueKey('ofertas-fotos-propiedad'));
          expect(
            find.byType(ImagenRedCampo),
            findsExactly(
              tester
                  .widgetList(
                    find.descendant(
                      of: galeria,
                      matching: find.byType(ImagenRedCampo),
                    ),
                  )
                  .length,
            ),
          );
          expect(
            find.descendant(
              of: find.byKey(const ValueKey('oferta-of-4101-a')),
              matching: find.byType(ImagenRedCampo),
            ),
            findsNothing,
          );
          expect(
            find.descendant(
              of: find.byKey(const ValueKey('oferta-of-4101-b')),
              matching: find.byType(Image),
            ),
            findsNothing,
          );
        }

        final semantica = tester.ensureSemantics();
        await sinDatosDelOperador();
        for (final id in ['of-4101-c', 'of-4101-b']) {
          await tester.tap(find.byKey(ValueKey('ver-oferta-$id')));
          await asentar(tester);
          await sinDatosDelOperador();
        }
        await tester.tap(find.byKey(const ValueKey('contraofertar-of-4101-b')));
        await asentar(tester);
        expect(find.text('Contraofertar a Operador C'), findsOneWidget);
        await sinDatosDelOperador();
        await tester.tapAt(const Offset(10, 10));
        await asentar(tester);
        await tester.tap(find.byKey(const ValueKey('aceptar-of-4101-b')));
        await asentar(tester);
        expect(find.text('¿Adjudicar a Operador C?'), findsOneWidget);
        await sinDatosDelOperador();
        semantica.dispose();
      },
    );

    testWidgets('el control de orden reordena sin cambiar las letras', (
      tester,
    ) async {
      await abrirOfertas(tester);
      double alto(String id) =>
          tester.getTopLeft(find.byKey(ValueKey('oferta-$id'))).dy;

      await ordenarPor(tester, 'Mejor calificación');
      expect(alto('of-4101-c'), lessThan(alto('of-4101-a')));
      expect(alto('of-4101-a'), lessThan(alto('of-4101-b')));

      await ordenarPor(tester, 'Menor precio');
      expect(alto('of-4101-b'), lessThan(alto('of-4101-a')));
      expect(alto('of-4101-a'), lessThan(alto('of-4101-c')));
      // La letra es del operador, no de la posición.
      expect(enTarjeta('of-4101-b', find.text('Operador C')), findsOneWidget);
      expect(find.text('Menor precio'), findsOneWidget);
    });

    testWidgets(
      'el orden vive en un solo sitio: la hoja de filtros no lo repite',
      (tester) async {
        await abrirOfertas(tester);
        await tester.tap(find.byKey(const ValueKey('abrir-filtros')));
        await asentar(tester);
        expect(find.text('Filtrar ofertas'), findsOneWidget);
        expect(find.text('Ordenar por'), findsNothing);
        expect(find.byKey(const ValueKey('orden-precio')), findsNothing);
      },
    );

    testWidgets('aceptar pide confirmación y adjudica la solicitud', (
      tester,
    ) async {
      final almacen = await abrirOfertas(tester);
      await tester.tap(find.byKey(const ValueKey('aceptar-of-4101-a')));
      await asentar(tester);
      expect(find.text('¿Adjudicar a Operador A?'), findsOneWidget);
      expect(
        find.textContaining('Las demás ofertas se cierran'),
        findsOneWidget,
      );
      // Volver cancela: nada cambia.
      await tester.tap(find.text('Volver'));
      await asentar(tester);
      expect(almacen.porId('4101')!.estado, EstadoSolicitud.conOfertas);

      await tester.tap(find.byKey(const ValueKey('aceptar-of-4101-a')));
      await asentar(tester);
      await tester.tap(find.byKey(const ValueKey('confirmar-aceptar')));
      await asentar(tester, veces: 10);
      final s = almacen.porId('4101')!;
      expect(s.estado, EstadoSolicitud.adjudicada);
      expect(s.precioHaAcordado, Decimal.fromInt(110));
      expect(find.byType(SolicitudDetallePantalla), findsOneWidget);
    });

    testWidgets(
      'contraofertar: ronda, referencias, total en vivo y la oferta espera',
      (tester) async {
        final almacen = await abrirOfertas(tester);
        final hectareas = almacen.porId('4101')!.hectareas;
        await tester.tap(find.byKey(const ValueKey('ver-oferta-of-4101-c')));
        await asentar(tester);
        await tester.tap(find.byKey(const ValueKey('contraofertar-of-4101-c')));
        await asentar(tester);
        expect(find.text('Contraofertar a Operador B'), findsOneWidget);
        expect(
          find.text('Ronda 2 · tu respuesta reemplaza la oferta vigente'),
          findsOneWidget,
        );
        expect(
          find.descendant(
            of: find.byKey(const ValueKey('contraoferta-su-oferta')),
            matching: find.text('Bs 121/ha'),
          ),
          findsOneWidget,
        );
        expect(find.text('Tu precio inicial: Bs 110/ha'), findsOneWidget);
        // Parte del punto medio entre su oferta y tu precio.
        expect(find.text('115'), findsOneWidget);
        await tester.tap(find.byKey(const ValueKey('selector-mas')));
        await asentar(tester, veces: 2);
        expect(find.text('116'), findsOneWidget);
        expect(find.text('Contraofertar Bs 116/ha'), findsOneWidget);
        expect(
          find.descendant(
            of: find.byKey(const ValueKey('contraoferta-total')),
            matching: find.text(
              FormatoMarketplace.bs(hectareas * Decimal.fromInt(116)),
            ),
          ),
          findsOneWidget,
        );
        await tester.enterText(
          find.descendant(
            of: find.byKey(const ValueKey('contraoferta-mensaje')),
            matching: find.byType(TextField),
          ),
          'Es mi tope',
        );
        await tester.ensureVisible(
          find.byKey(const ValueKey('contraoferta-enviar')),
        );
        await asentar(tester);
        await tester.tap(find.byKey(const ValueKey('contraoferta-enviar')));
        await asentar(tester, veces: 10);

        final nueva = almacen
            .ofertasDe('4101')
            .firstWhere((o) => o.autor == AutorOferta.cliente);
        expect(nueva.precioHa, Decimal.fromInt(116));
        expect(nueva.justificacionPrecio, 'Es mi tope');
        expect(find.byKey(const ValueKey('aviso-respuesta')), findsOneWidget);
        expect(
          find.text('Esperando la respuesta de Operador B'),
          findsOneWidget,
        );
        // La letra va en la cabecera de la tarjeta y en su historial de
        // rondas.
        expect(enTarjeta(nueva.id, find.text('Operador B')), findsNWidgets(2));
        expect(find.byKey(ValueKey('aceptar-${nueva.id}')), findsNothing);
      },
    );

    testWidgets('rechazar pasa la oferta a las cerradas con su letra', (
      tester,
    ) async {
      await abrirOfertas(tester);
      await tester.tap(find.byKey(const ValueKey('ver-oferta-of-4101-c')));
      await asentar(tester);
      await tester.tap(find.byKey(const ValueKey('rechazar-of-4101-c')));
      await asentar(tester, veces: 8);
      expect(find.byKey(const ValueKey('oferta-of-4101-c')), findsNothing);
      expect(find.text('Ofertas cerradas'), findsOneWidget);
      expect(find.text('Rechazada'), findsOneWidget);
      expect(find.text('Operador B'), findsOneWidget);
      expect(find.text('2 ofertas'), findsOneWidget);
    });

    testWidgets('la última ronda no permite contraofertar', (tester) async {
      final almacen = almacenDePrueba();
      var o = almacen.ofertaPorId('of-4101-b')!;
      o = almacen.contraofertar(o, AutorOferta.cliente, Decimal.parse('100'));
      o = almacen.contraofertar(o, AutorOferta.proveedor, Decimal.parse('103'));
      o = almacen.contraofertar(o, AutorOferta.cliente, Decimal.parse('101'));
      final ultima = almacen.contraofertar(
        o,
        AutorOferta.proveedor,
        Decimal.parse('102'),
      );
      await abrirOfertas(tester, almacen: almacen);
      await tester.tap(find.byKey(ValueKey('ver-oferta-${ultima.id}')));
      await asentar(tester);
      expect(ultima.esDefinitiva, isTrue);
      expect(find.byKey(ValueKey('contraofertar-${ultima.id}')), findsNothing);
      expect(find.byKey(ValueKey('aceptar-${ultima.id}')), findsOneWidget);
      expect(find.byKey(ValueKey('rechazar-${ultima.id}')), findsOneWidget);
      expect(find.textContaining('Última ronda'), findsWidgets);
      // El historial de rondas usa la letra, no el nombre.
      final historial = find.byKey(ValueKey('historial-${ultima.id}'));
      Finder fila(int n) => find.descendant(
        of: historial,
        matching: find.byKey(ValueKey('historial-ronda-$n')),
      );
      expect(
        find.descendant(of: fila(5), matching: find.text('Operador C')),
        findsOneWidget,
      );
      expect(
        find.descendant(of: fila(5), matching: find.text('Bs 102/ha')),
        findsOneWidget,
      );
      expect(
        find.descendant(of: fila(4), matching: find.text('Tú')),
        findsOneWidget,
      );
      expect(
        find.descendant(of: fila(4), matching: find.text('Bs 101/ha')),
        findsOneWidget,
      );
      // La última del operador espera tu respuesta: va marcada «Vigente».
      expect(
        find.descendant(of: fila(5), matching: find.text('Vigente')),
        findsOneWidget,
      );
    });

    testWidgets(
      'el historial del servidor que ya trae la oferta actual no repite la ronda',
      (tester) async {
        final almacen = almacenDePrueba();
        final previa = almacen.contraofertar(
          almacen.ofertaPorId('of-4101-b')!,
          AutorOferta.cliente,
          Decimal.parse('100'),
        );
        // Como la arma `mapeo_solicitud.dart`: el `historial` del comparador
        // incluye la oferta vigente.
        OfertaRecibida conRonda(List<OfertaRecibida> ronda) => OfertaRecibida(
          id: 'of-servidor',
          solicitudId: previa.solicitudId,
          numero: 3,
          autor: AutorOferta.proveedor,
          precioHa: Decimal.parse('104'),
          montoEstimado: previa.montoEstimado,
          estado: EstadoOferta.vigente,
          proveedor: previa.proveedor,
          ronda: ronda,
        );
        final actual = conRonda([...previa.ronda, previa, conRonda(const [])]);
        almacen
          ..rechazarOferta(previa)
          ..agregarOferta(actual);
        await abrirOfertas(tester, almacen: almacen);
        await tester.tap(find.byKey(const ValueKey('ver-oferta-of-servidor')));
        await asentar(tester);
        expect(tester.takeException(), isNull);
        final historial = find.byKey(const ValueKey('historial-of-servidor'));
        expect(
          find.descendant(
            of: historial,
            matching: find.byKey(const ValueKey('historial-ronda-3')),
          ),
          findsOneWidget,
        );
      },
    );

    testWidgets('una oferta retirada mientras decidía se explica', (
      tester,
    ) async {
      final almacen = await abrirOfertas(tester);
      almacen.rechazarOferta(almacen.ofertaPorId('of-4101-a')!);
      await tester.tap(find.byKey(const ValueKey('aceptar-of-4101-a')));
      await asentar(tester);
      await tester.tap(find.byKey(const ValueKey('confirmar-aceptar')));
      await asentar(tester, veces: 8);
      expect(
        find.textContaining('La oferta cambió mientras decidías'),
        findsOneWidget,
      );
      expect(find.textContaining('ya no está vigente'), findsOneWidget);
      expect(find.byKey(const ValueKey('oferta-of-4101-a')), findsNothing);
      expect(almacen.porId('4101')!.estado, EstadoSolicitud.conOfertas);
    });

    testWidgets('sin conexión al responder avisa y conserva las ofertas', (
      tester,
    ) async {
      final almacen = await abrirOfertas(tester);
      almacen.sinRed = true;
      await tester.tap(find.byKey(const ValueKey('rechazar-of-4101-a')));
      await asentar(tester, veces: 8);
      expect(find.textContaining('Sin conexión'), findsWidgets);
      expect(find.byKey(const ValueKey('oferta-of-4101-a')), findsOneWidget);
    });

    testWidgets(
      'sin red con las ofertas a la vista, las acciones se bloquean',
      (tester) async {
        final almacen = await abrirOfertas(tester);
        almacen.sinRed = true;
        unawaited(
          tester
              .element(find.byType(ListView).first)
              .read<OfertasCubit>()
              .actualizar(),
        );
        await asentar(tester);
        expect(find.byKey(const ValueKey('ofertas-sin-red')), findsOneWidget);
        expect(alPresionar(tester, 'aceptar-of-4101-a'), isNull);
        expect(alPresionar(tester, 'rechazar-of-4101-a'), isNull);
        // Al volver la señal, se desbloquean.
        almacen.sinRed = false;
        unawaited(
          tester
              .element(find.byType(ListView).first)
              .read<OfertasCubit>()
              .actualizar(),
        );
        await asentar(tester);
        expect(find.byKey(const ValueKey('ofertas-sin-red')), findsNothing);
        expect(alPresionar(tester, 'aceptar-of-4101-a'), isNotNull);
      },
    );

    testWidgets('con la cuenta sin aprobar no se acepta ni se contraoferta', (
      tester,
    ) async {
      await abrirOfertas(
        tester,
        deps: (a) => dependenciasDePrueba(a, cuenta: _CuentaPendiente(a)),
      );
      expect(
        find.byKey(const ValueKey('ofertas-aviso-cuenta')),
        findsOneWidget,
      );
      expect(alPresionar(tester, 'aceptar-of-4101-a'), isNull);
      expect(alPresionar(tester, 'contraofertar-of-4101-a'), isNull);
      expect(alPresionar(tester, 'rechazar-of-4101-a'), isNotNull);
    });

    testWidgets(
      'mientras viaja la respuesta se ve y no se responde dos veces',
      (tester) async {
        const espera = Duration(milliseconds: 600);
        final almacen = await abrirOfertas(
          tester,
          deps: (a) => dependenciasDePrueba(
            a,
            ofertas: OfertasDemo(a, latencia: espera),
          ),
        );
        await tester.pump(espera);
        await asentar(tester);
        await tester.tap(find.byKey(const ValueKey('rechazar-of-4101-a')));
        await tester.pump(const Duration(milliseconds: 100));
        expect(find.text('Rechazando…'), findsOneWidget);
        expect(alPresionar(tester, 'aceptar-of-4101-a'), isNull);
        await tester.pump(espera);
        await tester.pump(espera);
        await asentar(tester);
        expect(
          almacen.ofertaPorId('of-4101-a')!.estado,
          EstadoOferta.rechazada,
        );
      },
    );

    testWidgets('los botones miden al menos 48 dp y tienen etiqueta', (
      tester,
    ) async {
      final semantica = tester.ensureSemantics();
      await abrirOfertas(tester);
      for (final k in [
        'aceptar-of-4101-a',
        'contraofertar-of-4101-a',
        'rechazar-of-4101-a',
        'ver-oferta-of-4101-c',
        'abrir-orden',
        'abrir-filtros',
      ]) {
        final alto = tester.getSize(find.byKey(ValueKey(k))).height;
        expect(
          alto,
          greaterThanOrEqualTo(ObjetivoTactilCampo.minimo),
          reason: k,
        );
      }
      await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
      await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
      semantica.dispose();
    });
  });

  group('detalle con el trabajo acordado', () {
    Future<AlmacenDemoCliente> abrir(
      WidgetTester tester,
      String id, {
      AlmacenDemoCliente? existente,
    }) async {
      final almacen = existente ?? almacenDePrueba();
      await montar(
        tester,
        flavor: Flavor.cliente,
        pantalla: SolicitudDetallePantalla(
          solicitudId: id,
          ofrecerCalificar: true,
        ),
        dependencias: dependenciasDePrueba(almacen),
      );
      await asentar(tester);
      return almacen;
    }

    testWidgets(
      'en marcha: operador, contacto, lo acordado, mensajes y rescindir',
      (tester) async {
        await abrir(tester, '4102');
        expect(find.text('Trabajo en marcha'), findsWidgets);
        expect(find.text('Marcelo Roca Vaca'), findsOneWidget);
        expect(find.byKey(const ValueKey('trabajo-contacto')), findsOneWidget);
        expect(find.byKey(const ValueKey('trabajo-dron')), findsOneWidget);
        expect(find.byKey(const ValueKey('monto-acordado')), findsOneWidget);
        expect(find.byKey(const ValueKey('trabajo-contacto')), findsOneWidget);
        expect(
          find.byKey(const ValueKey('rescindir-contrato')),
          findsOneWidget,
        );
        expect(find.text('Mensajes'), findsOneWidget);
        // El cierre lo marca el operador (ADR 0061).
        expect(find.byKey(const ValueKey('trabajo-terminado')), findsNothing);
        expect(
          find.byKey(const ValueKey('cierre-del-operador')),
          findsOneWidget,
        );
        expect(find.text('Ver trabajo y chat'), findsNothing);
        // Nada de la ejecución en el lote.
        expect(find.textContaining('%'), findsNothing);
        expect(find.textContaining('todavía no empezó'), findsNothing);
        expect(find.textContaining('Todavía no hay fotos'), findsNothing);
        expect(find.text('Dónde está el operador'), findsNothing);
        expect(find.textContaining('Inicio de vuelo'), findsNothing);
        expect(find.textContaining('Cierre y precio final'), findsNothing);
        expect(find.byKey(const ValueKey('foto-f1')), findsNothing);
      },
    );

    testWidgets('adjudicada antes de la fecha también es «Trabajo en '
        'marcha»', (tester) async {
      final almacen = almacenDePrueba();
      almacen.adjudicar(almacen.ofertaPorId('of-4101-a')!);
      await abrir(tester, '4101', existente: almacen);
      expect(find.text('Trabajo en marcha'), findsWidgets);
      expect(find.text('Trabajo adjudicado'), findsNothing);
    });

    testWidgets('sin operador no hay «Mensajes»', (tester) async {
      await abrir(tester, '4101');
      expect(find.byKey(const ValueKey('trabajo-chat')), findsNothing);
    });

    testWidgets('«Rescindir trabajo» pide un motivo de al menos 10 letras', (
      tester,
    ) async {
      final almacen = await abrir(tester, '4102');
      await tester.ensureVisible(
        find.byKey(const ValueKey('rescindir-contrato')),
      );
      await asentar(tester);
      await tester.tap(find.byKey(const ValueKey('rescindir-contrato')));
      await asentar(tester);
      expect(
        find.byKey(const ValueKey('tarjeta-consecuencia')),
        findsOneWidget,
      );
      FilledButton boton() => tester.widget<FilledButton>(
        find.byKey(const ValueKey('confirmar-rescindir')),
      );
      expect(boton().onPressed, isNull);
      await tester.enterText(
        find.byKey(const ValueKey('motivo-rescision')),
        'corto',
      );
      await tester.pump();
      expect(boton().onPressed, isNull);
      await tester.enterText(
        find.byKey(const ValueKey('motivo-rescision')),
        'No se presentó el día acordado',
      );
      await tester.pump();
      expect(boton().onPressed, isNotNull);
      await tester.tap(find.byKey(const ValueKey('confirmar-rescindir')));
      await asentar(tester, veces: 10);
      await tester.tap(find.byKey(const ValueKey('cerrar-rescision')));
      await asentar(tester, veces: 10);
      final s = almacen.porId('4102')!;
      expect(s.estado, EstadoSolicitud.cancelada);
      expect(s.rescindidaPor, RescindidaPor.cliente);
      expect(s.motivoRescision, 'No se presentó el día acordado');
      // Tras rescindir se puede calificar al operador.
      expect(find.byType(CalificarPagina), findsOneWidget);
    });

    testWidgets('terminada y por calificar: la calificación reemplaza al '
        'trabajo', (tester) async {
      await abrir(tester, '4103');
      expect(find.byType(CalificarPagina), findsOneWidget);
      expect(
        find.byType(SolicitudDetallePantalla, skipOffstage: false),
        findsNothing,
      );
    });

    testWidgets('terminada y ya calificada: sin acciones ni «Calificar»', (
      tester,
    ) async {
      final almacen = almacenDePrueba();
      almacen.reemplazar(
        almacen.porId('4103')!.copiarCon(puntajeDelCliente: 4),
      );
      await abrir(tester, '4103', existente: almacen);
      expect(find.byType(CalificarPagina), findsNothing);
      expect(find.byKey(const ValueKey('trabajo-terminado')), findsNothing);
      expect(find.byKey(const ValueKey('rescindir-contrato')), findsNothing);
      expect(find.byKey(const ValueKey('calificar')), findsNothing);
      expect(
        find.byKey(const ValueKey('seguimiento-precio-final')),
        findsNothing,
      );
    });

    testWidgets('«Mensajes» abre el chat', (tester) async {
      await abrir(tester, '4102');
      await tester.tap(find.byKey(const ValueKey('trabajo-chat')));
      await asentar(tester, veces: 10);
      expect(find.byType(ChatConOperadorPantalla), findsOneWidget);
    });

    testWidgets('sin conexión al abrir ofrece reintentar', (tester) async {
      final almacen = almacenDePrueba()..sinRed = true;
      await abrir(tester, '4102', existente: almacen);
      expect(find.text('Sin conexión'), findsOneWidget);
      almacen.sinRed = false;
      await tester.tap(find.text('Reintentar ahora'));
      await asentar(tester);
      expect(find.text('Trabajo en marcha'), findsWidgets);
    });
  });

  group('detalle de una solicitud rescindida', () {
    testWidgets('muestra quién rescindió, sin su motivo, y deja calificar', (
      tester,
    ) async {
      final almacen = almacenDePrueba();
      final s = almacen.porId('4102')!;
      almacen.reemplazar(
        s.copiarCon(
          estado: EstadoSolicitud.cancelada,
          rescindidaPor: RescindidaPor.proveedor,
          motivoRescision: 'Se dañó el dron y no hay repuesto',
          calificacion: const CalificacionDeSolicitud(puedeCalificar: true),
        ),
      );
      await montar(
        tester,
        flavor: Flavor.cliente,
        pantalla: const SolicitudDetallePantalla(solicitudId: '4102'),
        dependencias: dependenciasDePrueba(almacen),
      );
      await asentar(tester);
      expect(find.text('El operador rescindió este trabajo.'), findsOneWidget);
      // El motivo de la contraparte no se muestra (decisión del dueño, #480).
      expect(
        find.textContaining('Se dañó el dron y no hay repuesto'),
        findsNothing,
      );
      expect(find.byKey(const ValueKey('calificar')), findsOneWidget);
    });
  });

  group('chat', () {
    Future<AlmacenDemoCliente> abrir(WidgetTester tester, String id) async {
      final almacen = almacenDePrueba();
      await montar(
        tester,
        flavor: Flavor.cliente,
        pantalla: ChatConOperadorPantalla(solicitudId: id),
        dependencias: dependenciasDePrueba(almacen),
      );
      await asentar(tester);
      return almacen;
    }

    testWidgets('muestra la conversación y envía un mensaje', (tester) async {
      final almacen = await abrir(tester, '4102');
      expect(
        find.textContaining('Empezamos por el lado oeste'),
        findsOneWidget,
      );
      await tester.enterText(
        find.byKey(const ValueKey('chat-campo')),
        'Perfecto, nos vemos mañana.',
      );
      await tester.pump();
      await tester.tap(find.byKey(const ValueKey('chat-enviar')));
      await asentar(tester, veces: 8);
      expect(find.text('Perfecto, nos vemos mañana.'), findsOneWidget);
      expect(
        tester
            .widget<TextField>(find.byKey(const ValueKey('chat-campo')))
            .controller!
            .text,
        isEmpty,
      );
      expect(
        almacen.mensajesDe('4102').last.texto,
        'Perfecto, nos vemos mañana.',
      );
    });

    testWidgets('sin conexión el texto queda en el campo para reintentar', (
      tester,
    ) async {
      final almacen = await abrir(tester, '4102');
      await tester.enterText(
        find.byKey(const ValueKey('chat-campo')),
        'Llego a las 7.',
      );
      await tester.pump();
      almacen.sinRed = true;
      await tester.tap(find.byKey(const ValueKey('chat-enviar')));
      await asentar(tester, veces: 8);
      expect(find.byKey(const ValueKey('chat-fallo')), findsOneWidget);
      expect(find.text('Llego a las 7.'), findsOneWidget);
      almacen.sinRed = false;
      await tester.tap(find.byKey(const ValueKey('chat-enviar')));
      await asentar(tester, veces: 8);
      expect(find.byKey(const ValueKey('chat-fallo')), findsNothing);
      expect(
        almacen.mensajesDe('4102').where((m) => m.texto == 'Llego a las 7.'),
        hasLength(1),
      );
    });

    testWidgets('cerrado el plazo se lee pero no se escribe', (tester) async {
      await abrir(tester, '4104');
      expect(find.byKey(const ValueKey('chat-solo-lectura')), findsOneWidget);
      expect(find.byKey(const ValueKey('chat-campo')), findsNothing);
    });

    testWidgets('un chat recién adjudicado abre con el evento del sistema', (
      tester,
    ) async {
      final almacen = almacenDePrueba();
      almacen.adjudicar(almacen.ofertaPorId('of-4101-a')!);
      await montar(
        tester,
        flavor: Flavor.cliente,
        pantalla: ChatConOperadorPantalla(solicitudId: '4101'),
        dependencias: dependenciasDePrueba(almacen),
      );
      await asentar(tester);
      expect(
        find.text(
          'La solicitud quedó adjudicada. Ya pueden coordinar por aquí.',
        ),
        findsOneWidget,
      );
    });

    testWidgets(
      'chat cerrado sin mensajes no invita a escribir ni a reclamar',
      (tester) async {
        await montar(
          tester,
          flavor: Flavor.cliente,
          pantalla: ChatConOperadorPantalla(solicitudId: '4104'),
          dependencias: dependenciasDePrueba(
            almacenDePrueba(),
            chat: _ChatSinMensajes(soloLectura: true),
          ),
        );
        await asentar(tester);
        expect(find.text('Este chat quedó sin mensajes'), findsOneWidget);
        expect(find.textContaining('Escríbele al operador'), findsNothing);
        expect(find.textContaining('reclama a soporte'), findsNothing);
        expect(find.byKey(const ValueKey('chat-reclamar')), findsNothing);
      },
    );

    testWidgets('chat vacío orienta a escribir', (tester) async {
      final almacen = almacenDePrueba();
      await montar(
        tester,
        flavor: Flavor.cliente,
        pantalla: ChatConOperadorPantalla(solicitudId: '4101'),
        dependencias: dependenciasDePrueba(almacen, chat: _ChatSinMensajes()),
      );
      await asentar(tester);
      expect(find.text('Todavía no hay mensajes'), findsOneWidget);
    });
  });

  group('calificar', () {
    Future<AlmacenDemoCliente> abrirHoja(WidgetTester tester) async {
      final almacen = almacenDePrueba();
      await montar(
        tester,
        flavor: Flavor.cliente,
        pantalla: AbreHojaCalificar(almacen.porId('4103')!),
        dependencias: dependenciasDePrueba(almacen),
      );
      await asentar(tester);
      await tester.tap(find.text('Abrir'));
      await asentar(tester);
      return almacen;
    }

    testWidgets('las etiquetas y el comentario viajan con la calificación', (
      tester,
    ) async {
      final almacen = await abrirHoja(tester);
      await tester.tap(find.bySemanticsLabel('2 estrellas'));
      await asentar(tester);
      await tester.tap(find.byKey(const ValueKey('etiqueta-comunicacion')));
      await tester.enterText(
        find.byKey(const ValueKey('comentario-calificacion')),
        'Avisaron tarde el cambio de hora.',
      );
      await asentar(tester);
      await tester.tap(find.byKey(const ValueKey('enviar-calificacion')));
      await asentar(tester);
      final c = almacen.calificaciones['4103']!;
      expect(c.puntaje, 2);
      expect(c.etiquetas, {EtiquetaCalificacion.comunicacion});
      expect(c.comentario, 'Avisaron tarde el cambio de hora.');
    });

    testWidgets('sin conexión la hoja conserva lo elegido y deja reintentar', (
      tester,
    ) async {
      final almacen = await abrirHoja(tester);
      await tester.tap(find.bySemanticsLabel('5 estrellas'));
      await asentar(tester);
      almacen.sinRed = true;
      await tester.tap(find.byKey(const ValueKey('enviar-calificacion')));
      await asentar(tester);
      expect(
        find.textContaining('Tu calificación no se envió'),
        findsOneWidget,
      );
      expect(find.text('Excelente'), findsOneWidget);
      almacen.sinRed = false;
      // La hoja se desplaza: el botón puede quedar bajo el pliegue.
      await tester.ensureVisible(find.text('Reintentar'));
      await asentar(tester);
      await tester.tap(find.text('Reintentar'));
      await asentar(tester);
      expect(almacen.porId('4103')!.puntajeDelCliente, 5);
    });

    testWidgets('cada estrella y cada etiqueta miden al menos 48 dp', (
      tester,
    ) async {
      await abrirHoja(tester);
      await tester.tap(find.bySemanticsLabel('3 estrellas'));
      await asentar(tester);
      for (final f in [
        find.bySemanticsLabel('1 estrella'),
        find.byKey(const ValueKey('etiqueta-puntualidad')),
        find.byKey(const ValueKey('enviar-calificacion')),
      ]) {
        expect(
          tester.getSize(f).height,
          greaterThanOrEqualTo(ObjetivoTactilCampo.minimo),
          reason: '$f',
        );
      }
    });
  });

  group('reportar problema', () {
    testWidgets(
      'exige motivo y detalle, envía y deja la solicitud en reclamo',
      (tester) async {
        final almacen = almacenDePrueba();
        await montar(
          tester,
          flavor: Flavor.cliente,
          pantalla: const SolicitudDetallePantalla(solicitudId: '4103'),
          dependencias: dependenciasDePrueba(almacen),
        );
        await asentar(tester);
        await bajarHasta(tester, find.text('Reportar un problema'));
        await tester.tap(find.text('Reportar un problema'));
        await asentar(tester);
        expect(find.byType(ReportarProblemaPantalla), findsOneWidget);

        final enviar = find.descendant(
          of: find.byKey(const ValueKey('enviar-reporte')),
          matching: find.byType(FilledButton),
        );
        expect(tester.widget<FilledButton>(enviar).onPressed, isNull);
        await tester.tap(
          find.byKey(const ValueKey('motivo-coberturaIncompleta')),
        );
        await asentar(tester, veces: 2);
        expect(tester.widget<FilledButton>(enviar).onPressed, isNull);
        await bajarHasta(
          tester,
          find.byKey(const ValueKey('detalle-problema')),
        );
        await tester.enterText(
          find.byKey(const ValueKey('detalle-problema')),
          'Quedó sin aplicar la franja del borde norte.',
        );
        await asentar(tester, veces: 2);
        expect(tester.widget<FilledButton>(enviar).onPressed, isNotNull);
        await tester.tap(enviar);
        await asentar(tester);

        expect(find.text('Recibimos tu reporte'), findsOneWidget);
        expect(find.text('Caso C-2041 · Cobertura incompleta'), findsOneWidget);
        expect(almacen.problemas['4103']!.detalle, contains('borde norte'));
        expect(almacen.porId('4103')!.estado, EstadoSolicitud.enReclamo);

        await tester.tap(find.text('Volver al servicio'));
        await asentar(tester);
        expect(find.byType(SolicitudDetallePantalla), findsOneWidget);
        expect(find.byType(ReportarProblemaPantalla), findsNothing);
        await tester.drag(find.byType(ListView).first, const Offset(0, 2000));
        await asentar(tester);
        expect(
          find.textContaining('Reportaste un problema: Cobertura incompleta'),
          findsOneWidget,
        );
        // Con un reclamo abierto ya no se califica ni se reporta de nuevo.
        expect(find.byKey(const ValueKey('calificar')), findsNothing);
        expect(find.text('Reportar un problema'), findsNothing);
      },
    );

    testWidgets('sin conexión conserva el formulario', (tester) async {
      final almacen = almacenDePrueba();
      await montar(
        tester,
        flavor: Flavor.cliente,
        pantalla: ReportarProblemaPantalla(servicio: almacen.porId('4103')!),
        dependencias: dependenciasDePrueba(almacen),
      );
      await asentar(tester);
      await tester.tap(find.byKey(const ValueKey('motivo-equipoAusente')));
      await bajarHasta(tester, find.byKey(const ValueKey('detalle-problema')));
      await tester.enterText(
        find.byKey(const ValueKey('detalle-problema')),
        'El equipo se fue antes de terminar.',
      );
      await asentar(tester, veces: 2);
      almacen.sinRed = true;
      await tester.tap(find.byKey(const ValueKey('enviar-reporte')));
      await asentar(tester);
      expect(find.textContaining('El reporte no se envió'), findsOneWidget);
      expect(find.text('El equipo se fue antes de terminar.'), findsOneWidget);
      expect(almacen.problemas, isEmpty);
    });
  });

  testWidgets('cancelar en el detalle abre la salida', (tester) async {
    final almacen = almacenDePrueba();
    final repo = _Restringida(almacen)..activa = true;
    await montar(
      tester,
      pantalla: const SolicitudDetallePantalla(solicitudId: '4101'),
      dependencias: dependenciasDePrueba(almacen, solicitudes: repo),
      flavor: Flavor.cliente,
    );
    await asentar(tester);
    await _tocar(tester, find.byKey(const ValueKey('cancelar-solicitud')));
    await tester.enterText(find.byType(TextField).last, 'Cambió la fecha');
    await asentar(tester);
    await _tocar(tester, find.byKey(const ValueKey('confirmar-cancelar')));

    expect(find.byKey(_mensaje), findsOneWidget);
  });

  testWidgets('republicar en el detalle abre la salida', (tester) async {
    final almacen = almacenDePrueba();
    final repo = _Restringida(almacen);
    await tester.runAsync(() => repo.cancelar('4101', 'Cambió la fecha'));
    await montar(
      tester,
      pantalla: const SolicitudDetallePantalla(solicitudId: '4101'),
      dependencias: dependenciasDePrueba(almacen, solicitudes: repo),
      flavor: Flavor.cliente,
    );
    await asentar(tester);
    await _tocar(tester, find.byKey(const ValueKey('republicar')));
    await _tocar(tester, find.byKey(const ValueKey('confirmar-republicar')));

    expect(find.byKey(_mensaje), findsOneWidget);
  });

  testWidgets('republicar desde la lista abre la salida, sin SnackBar', (
    tester,
  ) async {
    final almacen = almacenDePrueba();
    final repo = _Restringida(almacen);
    await tester.runAsync(() => repo.cancelar('4101', 'Cambió la fecha'));
    final solicitud = almacen.porId('4101')!;
    await montar(
      tester,
      pantalla: Scaffold(
        body: Builder(
          builder: (context) => TextButton(
            onPressed: () =>
                republicarDesdeLista(context, solicitud, () async {}),
            child: const Text('republicar'),
          ),
        ),
      ),
      dependencias: dependenciasDePrueba(almacen, solicitudes: repo),
      flavor: Flavor.cliente,
    );
    await _tocar(tester, find.text('republicar'));
    await _tocar(tester, find.byKey(const ValueKey('confirmar-republicar')));

    expect(find.byKey(_mensaje), findsOneWidget);
    expect(find.byType(SnackBar), findsNothing);
  });

  testWidgets('el aviso de ofertas se ve y se anuncia desde abajo', (
    tester,
  ) async {
    final almacen = almacenDePrueba();
    await montar(
      tester,
      pantalla: OfertasPantalla(
        solicitudId: '4101',
        reloj: () => ahoraDePrueba,
      ),
      dependencias: dependenciasDePrueba(almacen, ofertas: _OtraParte(almacen)),
      variante: const Variante(ModoVisualCampo.claro, Variante.compacto, 1),
      flavor: Flavor.cliente,
    );
    await asentar(tester);
    final boton = find.byWidgetPredicate(
      (w) => '${w.key}'.startsWith("[<'aceptar-"),
    );
    await tester.scrollUntilVisible(
      boton,
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await _tocar(tester, boton.first);
    await _tocar(tester, find.byKey(const ValueKey('confirmar-aceptar')));

    final aviso = find.byKey(const ValueKey('aviso-respuesta')).hitTestable();
    expect(aviso, findsOneWidget);
    expect(
      find.ancestor(
        of: aviso,
        matching: find.byWidgetPredicate(
          (w) => w is Semantics && w.properties.liveRegion == true,
        ),
      ),
      findsOneWidget,
    );
  });

  for (final caso in ['409', 'contraoferta', 'cambio', 'nueva']) {
    testWidgets('con la lista desplazada, el aviso «$caso» no la mueve', (
      tester,
    ) async {
      final almacen = almacenDePrueba();
      final ofertas = _Guionada(almacen);
      if (caso == 'nueva') ofertas.oculta = 'of-4101-c';
      ofertas.fallo = caso == 'cambio'
          ? const OfertaCambio('La retiraron.')
          : const OperacionRechazada(
              'x',
              codigo: 409,
              motivo: 'otra_parte_no_disponible',
            );
      await montar(
        tester,
        pantalla: OfertasPantalla(
          solicitudId: '4101',
          reloj: () => ahoraDePrueba,
        ),
        dependencias: dependenciasDePrueba(almacen, ofertas: ofertas),
        variante: const Variante(ModoVisualCampo.claro, Variante.amplio, 1),
        flavor: Flavor.cliente,
      );
      await asentar(tester);
      // La de la lista: el aviso fijo trae su propio desplazamiento.
      final lista = find
          .descendant(
            of: find.byType(ListView),
            matching: find.byType(Scrollable),
          )
          .first;
      double posicion() => tester.state<ScrollableState>(lista).position.pixels;
      tester.state<ScrollableState>(lista).position.jumpTo(350);
      await asentar(tester);
      final cubit = tester
          .element(find.byType(RefreshIndicator))
          .read<OfertasCubit>();
      final tocada = cubit.state.ofertas.firstWhere((o) => o.id == 'of-4101-a');
      final boton = find.byKey(ValueKey('aceptar-${tocada.id}'));
      await tester.ensureVisible(boton);
      await asentar(tester);
      final antes = posicion();
      expect(antes, greaterThan(0));

      switch (caso) {
        case 'contraoferta':
          unawaited(cubit.contraofertar(tocada, Decimal.parse('100')));
        case 'nueva':
          ofertas.oculta = null;
          unawaited(cubit.actualizar());
        default:
          unawaited(cubit.aceptar(tocada));
      }
      await asentar(tester, veces: 10);

      expect(find.byKey(const ValueKey('aviso-respuesta')), findsOneWidget);
      expect(posicion(), antes, reason: 'al aparecer');
      if (caso == '409' || caso == 'cambio') {
        expect(boton.hitTestable(), findsOneWidget);
      }

      cubit.descartarAviso();
      await asentar(tester);
      expect(find.byKey(const ValueKey('aviso-respuesta')), findsNothing);
      expect(posicion(), antes, reason: 'al irse');
    });
  }

  testWidgets('el detalle de 500 caracteres se lee entero y a todo el ancho', (
    tester,
  ) async {
    final detalle = ('Lote cruzando el camino. ' * 20).substring(0, 493);
    final completo = '$detalle FINAL.';
    expect(completo.length, 500);
    final almacen = almacenDePrueba();
    almacen.reemplazar(
      almacen.porId('4101')!.copiarCon(detalleHectareas: completo),
    );
    await montar(
      tester,
      pantalla: const SolicitudDetallePantalla(solicitudId: '4101'),
      dependencias: dependenciasDePrueba(almacen),
      variante: const Variante(ModoVisualCampo.claro, Variante.compacto, 1),
      flavor: Flavor.cliente,
    );
    await asentar(tester);
    final valor = find.text(completo);
    await tester.scrollUntilVisible(
      valor,
      200,
      scrollable: find.byType(Scrollable).first,
    );
    final parrafo = tester.renderObject<RenderParagraph>(
      find.descendant(of: valor, matching: find.byType(RichText)),
    );
    expect(parrafo.didExceedMaxLines, isFalse);
    final rotulo = find.text('Detalle de las hectáreas');
    expect(tester.getTopLeft(valor).dx, tester.getTopLeft(rotulo).dx);
    expect(
      tester.getTopLeft(valor).dy,
      greaterThanOrEqualTo(tester.getBottomLeft(rotulo).dy),
    );
    expect(tester.getSize(valor).width, greaterThan(250));
  });
}
