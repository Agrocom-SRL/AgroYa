// Editar una solicitud (ADR 0038, ADR 0065 de la API): el botón y los campos
// salen solo de `acciones`, el PATCH lleva solo lo cambiado y cada error tiene
// su mensaje.

import 'package:agroya/cliente/demo/almacen_demo_cliente.dart';
import 'package:agroya/cliente/red/mapeo_solicitud.dart';
import 'package:agroya/cliente/solicitar/domain/reglas_solicitud.dart';
import 'package:agroya/cliente/solicitudes/data/solicitudes_demo.dart';
import 'package:agroya/nucleo/marketplace/demo/datos_demo.dart';
import 'package:agroya/cliente/solicitudes/data/solicitudes_red.dart';
import 'package:agroya/cliente/solicitudes/domain/solicitud.dart';
import 'package:agroya/cliente/solicitudes/domain/solicitudes_repositorio.dart';
import 'package:agroya/cliente/solicitudes/presentation/editar_solicitud_cubit.dart';
import 'package:agroya/cliente/solicitudes/presentation/editar_solicitud_pantalla.dart';
import 'package:agroya/l10n/app_localizations.dart';
import 'package:agroya/nucleo/flavor.dart';
import 'package:agroya/nucleo/ui/componentes/componentes_campo.dart';
import 'package:agroya/nucleo/marketplace/dominio/dominio.dart';
import 'package:agroya/nucleo/ui/paleta_campo.dart';
import 'package:agroya/nucleo/ui/tema_campo.dart';
import 'package:decimal/decimal.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';

import '../red/dobles_red.dart';

Solicitud _solicitud({
  String estado = 'abierta',
  bool puede = true,
  List<String> campos = const [
    'hectareas_solicitadas',
    'observaciones',
    'precio_ha_propuesto',
  ],
  DateTime? fecha,
  DateTime? limite,
  String? disposicion,
}) => MapeoSolicitud.solicitud({
  ...solicitudJson(id: 7, estado: estado),
  'disposicion_lotes': ?disposicion,
  if (limite != null) 'urgente': true,
  if (limite != null) 'fecha_limite': _dia(limite),
  if (fecha != null) 'ventana_desde': _dia(fecha),
  if (fecha != null) 'ventana_hasta': _dia(fecha),
  'acciones': {
    'puede_republicar': false,
    'puede_editar': puede,
    'campos_editables': campos,
  },
});

String _dia(DateTime f) =>
    '${f.year}-${f.month.toString().padLeft(2, '0')}-'
    '${f.day.toString().padLeft(2, '0')}';

class _Repo extends Fake implements SolicitudesRepositorio {
  _Repo(this.resultado);
  final Future<Solicitud> Function() resultado;
  CambiosSolicitud? recibido;

  @override
  Future<Solicitud> editar(String id, CambiosSolicitud cambios) {
    recibido = cambios;
    return resultado();
  }
}

Future<_Repo> _abrir(
  WidgetTester tester,
  Solicitud s, {
  Future<Solicitud> Function()? resultado,
}) async {
  final repo = _Repo(resultado ?? () async => s);
  // El formulario es largo: una pantalla alta evita desplazar en cada prueba.
  tester.view.physicalSize = const Size(900, 7000);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    MaterialApp(
      locale: const Locale('es'),
      theme: AgrocomThemeCampo.construir(
        modo: ModoVisualCampo.claro,
        flavor: Flavor.cliente,
      ),
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: RepositoryProvider<SolicitudesRepositorio>.value(
        value: repo,
        child: EditarSolicitudPantalla(solicitud: s),
      ),
    ),
  );
  return repo;
}

void main() {
  test('demo: se puede cambiar la propiedad de la solicitud', () async {
    final almacen = AlmacenDemoCliente(
      datos: DatosDemo(reloj: () => DateTime(2026, 11, 23, 9)),
    );
    final demo = SolicitudesDemo(almacen, latencia: Duration.zero);
    final editable = (await demo.observar().first).firstWhere(
      (s) => s.acciones.puedeEditar,
    );
    expect(editable.acciones.edita('terreno_id'), isTrue);
    final otro = almacen.datos.lotes.firstWhere(
      (l) => l.id != editable.lote.id,
    );
    final editada = await demo.editar(
      editable.id,
      CambiosSolicitud(terrenoId: otro.id),
    );
    expect(editada.lote.id, otro.id);
  });

  group('mapeo de acciones', () {
    test('lee puede_editar y campos_editables', () {
      final s = _solicitud();
      expect(s.acciones.puedeEditar, isTrue);
      expect(s.acciones.edita('observaciones'), isTrue);
      expect(s.acciones.edita('cultivo'), isFalse);
    });

    test('sin el bloque no se edita nada', () {
      final s = MapeoSolicitud.solicitud(solicitudJson(id: 7));
      expect(s.acciones.puedeEditar, isFalse);
      expect(s.acciones.edita('observaciones'), isFalse);
    });
  });

  group('campos de fondo', () {
    test('la lista sale de una sola fuente', () {
      expect(camposDeFondo, {
        'terreno_id',
        'hectareas_solicitadas',
        'tipo_aplicacion',
        'cultivo',
        'numero_aplicaciones',
        'tipo_insumo',
      });
      expect(
        const CambiosSolicitud(
          observaciones: 'x',
          aportaProducto: 'cliente',
        ).tocaFondo,
        isFalse,
      );
      expect(const CambiosSolicitud(terrenoId: '3').tocaFondo, isTrue);
    });
  });

  group('SolicitudesRed.editar', () {
    test('PATCH con los campos nuevos', () async {
      final red = EntornoRed();
      red.servidor.responder(
        'PATCH',
        '/api/solicitudes/7',
        cuerpo: {'solicitud': solicitudJson(id: 7, estado: 'abierta')},
      );
      red.servidor.responder(
        'GET',
        '/api/solicitudes',
        cuerpo: {'solicitudes': <Object>[], 'paginas': 1},
      );
      await SolicitudesRed(red.http, red.fuente).editar(
        '7',
        CambiosSolicitud(
          terrenoId: '12',
          tipoAplicacion: 'herbicida',
          tipoInsumo: 'liquido',
          productos: const ['herbicida'],
          numeroAplicaciones: 2,
          aportaProducto: 'proveedor',
          urgente: false,
          limpieza: 'limpio',
          fechaLimite: DateTime(2026, 12, 20),
          motivoUrgencia: 'plaga',
        ),
      );
      expect(red.servidor.de('PATCH', '/api/solicitudes/7').single.cuerpo, {
        'terreno_id': 12,
        'tipo_aplicacion': 'herbicida',
        'tipo_insumo': 'liquido',
        'productos': ['herbicida'],
        'numero_aplicaciones': 2,
        'aporta_producto': 'proveedor',
        'urgente': false,
        'fecha_limite': '2026-12-20',
        'motivo_urgencia': 'plaga',
        'limpieza': 'limpio',
      });
    });

    test('PATCH solo con lo cambiado', () async {
      final red = EntornoRed();
      red.servidor.responder(
        'PATCH',
        '/api/solicitudes/7',
        cuerpo: {'solicitud': solicitudJson(id: 7, estado: 'abierta')},
      );
      red.servidor.responder(
        'GET',
        '/api/solicitudes',
        cuerpo: {'solicitudes': <Object>[], 'paginas': 1},
      );
      final s = await SolicitudesRed(red.http, red.fuente).editar(
        '7',
        CambiosSolicitud(
          hectareas: Decimal.parse('60'),
          observaciones: ' Portón azul ',
        ),
      );
      expect(s.id, '7');
      expect(red.servidor.de('PATCH', '/api/solicitudes/7').single.cuerpo, {
        'hectareas_solicitadas': '60',
        'observaciones': 'Portón azul',
      });
    });

    test('quitar la disposición envía disposicion_lotes: null', () async {
      final red = EntornoRed();
      red.servidor.responder(
        'PATCH',
        '/api/solicitudes/7',
        cuerpo: {'solicitud': solicitudJson(id: 7, estado: 'abierta')},
      );
      red.servidor.responder(
        'GET',
        '/api/solicitudes',
        cuerpo: {'solicitudes': <Object>[], 'paginas': 1},
      );
      await SolicitudesRed(
        red.http,
        red.fuente,
      ).editar('7', const CambiosSolicitud(quitarDisposicionLotes: true));
      expect(red.servidor.de('PATCH', '/api/solicitudes/7').single.cuerpo, {
        'disposicion_lotes': null,
      });
    });

    for (final (codigo, cuerpo, esperado) in [
      (409, {'codigo': 'estado_no_permite_edicion'}, FalloEdicion.noPermitida),
      (404, <String, Object>{}, FalloEdicion.noEncontrada),
      (403, <String, Object>{}, FalloEdicion.cuentaNoAprobada),
      (422, {'message': 'Fecha vencida.'}, FalloEdicion.regla),
    ]) {
      test('el $codigo se traduce a $esperado', () async {
        final red = EntornoRed();
        red.servidor.responder(
          'PATCH',
          '/api/solicitudes/7',
          codigo: codigo,
          cuerpo: cuerpo,
        );
        await expectLater(
          SolicitudesRed(
            red.http,
            red.fuente,
          ).editar('7', const CambiosSolicitud(observaciones: 'x')),
          throwsA(
            isA<OperacionRechazada>().having(
              (e) => falloDeEditar(e),
              'fallo',
              esperado,
            ),
          ),
        );
      });
    }
  });

  group('EditarSolicitudCubit', () {
    test('con ofertas que se cierran informa ofertasAnuladas', () async {
      final antes = _solicitud(estado: 'con_ofertas');
      final cubit = EditarSolicitudCubit(
        _Repo(() async => _solicitud(estado: 'abierta')),
        antes,
      );
      await cubit.guardar(const CambiosSolicitud(observaciones: 'x'));
      expect(cubit.state.editada, isNotNull);
      expect(cubit.state.ofertasAnuladas, isTrue);
    });

    test('un cambio menor deja las ofertas', () async {
      final antes = _solicitud(estado: 'con_ofertas');
      final cubit = EditarSolicitudCubit(_Repo(() async => antes), antes);
      await cubit.guardar(const CambiosSolicitud(observaciones: 'x'));
      expect(cubit.state.ofertasAnuladas, isFalse);
    });

    test('un rechazo queda como fallo con su mensaje', () async {
      final cubit = EditarSolicitudCubit(
        _Repo(() async => throw const OperacionRechazada('No.', codigo: 422)),
        _solicitud(),
      );
      await cubit.guardar(const CambiosSolicitud(observaciones: 'x'));
      expect(cubit.state.fallo, FalloEdicion.regla);
      expect(cubit.state.mensaje, 'No.');
    });

    test('sin conexión', () async {
      final cubit = EditarSolicitudCubit(
        _Repo(() async => throw const SinConexion()),
        _solicitud(),
      );
      await cubit.guardar(const CambiosSolicitud(observaciones: 'x'));
      expect(cubit.state.fallo, FalloEdicion.sinConexion);
    });
  });

  group('formulario', () {
    bool habilitado(WidgetTester tester, String clave) => tester
        .widget<TextFormField>(
          find.descendant(
            of: find.byKey(ValueKey(clave)),
            matching: find.byType(TextFormField),
          ),
        )
        .enabled;

    testWidgets('los no editables se ven deshabilitados, no ocultos', (
      tester,
    ) async {
      await _abrir(tester, _solicitud());
      expect(habilitado(tester, 'editar-hectareas'), isTrue);
      expect(habilitado(tester, 'editar-precio'), isTrue);
      expect(find.byKey(const ValueKey('editar-cultivo')), findsOneWidget);
      expect(habilitado(tester, 'editar-cultivo'), isFalse);
      expect(habilitado(tester, 'editar-producto'), isFalse);
      // Los selectores de aplicación también se ven, sin responder al toque.
      expect(
        find.byKey(const ValueKey('editar-aplicacion-herbicida')),
        findsOneWidget,
      );
      expect(find.text('Ya no se puede cambiar'), findsWidgets);
    });

    testWidgets('sin puede_editar avisa y todo va deshabilitado', (
      tester,
    ) async {
      await _abrir(tester, _solicitud(puede: false, campos: const []));
      expect(find.byKey(const ValueKey('editar-sin-permiso')), findsOneWidget);
      expect(habilitado(tester, 'editar-hectareas'), isFalse);
    });

    testWidgets('una fecha límite ya pasada abre el calendario en hoy', (
      tester,
    ) async {
      final s = _solicitud(
        campos: const ['urgente', 'fecha_limite'],
        limite: DateTime(2025, 3, 4),
      );
      expect(s.fechaLimite, DateTime(2025, 3, 4));
      final repo = await _abrir(tester, s);
      await tester.tap(find.byKey(const ValueKey('editar-fecha-limite')));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      await tester.tap(find.text('ACEPTAR'));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('editar-guardar')));
      await tester.pumpAndSettle();
      expect(repo.recibido!.fechaLimite!.isAfter(DateTime(2026)), isTrue);
    });

    testWidgets('cada campo nuevo viaja en los cambios', (tester) async {
      final s = _solicitud(
        campos: const [
          'terreno_id',
          'tipo_aplicacion',
          'tipo_insumo',
          'productos',
          'numero_aplicaciones',
          'aporta_producto',
          'urgente',
          'fecha_limite',
          'motivo_urgencia',
          'limpieza',
        ],
      );
      final repo = await _abrir(tester, s);
      Future<void> tocar(String clave) async {
        final f = find.byKey(ValueKey(clave));
        await tester.ensureVisible(f);
        await tester.tap(f, warnIfMissed: false);
        await tester.pumpAndSettle();
      }

      await tocar('editar-aplicacion-fungicida');
      await tocar('opcion-TipoProducto.solido');
      await tocar('opcion-semilla_pasto');
      await tocar('opcion-proveedor');
      await tocar('opcion-TipoTerreno.muchosObstaculos');
      await tocar('editar-urgente');
      await tocar('editar-motivo-plaga');
      await tester.tap(find.byKey(const ValueKey('editar-guardar')));
      await tester.pumpAndSettle();
      // Falta la fecha límite de la urgente: no se envía.
      expect(repo.recibido, isNull);
      expect(
        find.byKey(const ValueKey('editar-error-fecha-limite')),
        findsOneWidget,
      );
      await tocar('editar-fecha-limite');
      await tester.tap(find.text('ACEPTAR'));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('editar-guardar')));
      await tester.pumpAndSettle();
      final c = repo.recibido!;
      expect(c.tipoAplicacion, 'fungicida');
      expect(c.tipoInsumo, 'solido');
      expect(c.productos, contains('semilla_pasto'));
      expect(c.aportaProducto, 'proveedor');
      expect(c.limpieza, 'muchos_obstaculos');
      expect(c.urgente, isTrue);
      expect(c.motivoUrgencia, 'plaga');
      expect(c.fechaLimite, isNotNull);
      expect(c.tocaFondo, isTrue);
    });

    testWidgets('el número de aplicaciones sube y es de fondo', (tester) async {
      final s = _solicitud(campos: const ['numero_aplicaciones']);
      final repo = await _abrir(tester, s);
      final mas = find.descendant(
        of: find.byKey(const ValueKey('editar-aplicaciones')),
        matching: find.byIcon(Icons.add_rounded),
      );
      await tester.ensureVisible(mas);
      await tester.tap(mas);
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('editar-guardar')));
      await tester.pumpAndSettle();
      expect(repo.recibido?.numeroAplicaciones, isNotNull);
      expect(repo.recibido?.camposDeFondoTocados, {'numero_aplicaciones'});
    });

    testWidgets('cambiar la disposición de los lotes la envía', (tester) async {
      final s = _solicitud(
        campos: const ['disposicion_lotes'],
        disposicion: 'continuos',
      );
      final repo = await _abrir(tester, s);
      final f = find.byKey(const ValueKey('opcion-DisposicionLotes.distantes'));
      await tester.ensureVisible(f);
      await tester.tap(f, warnIfMissed: false);
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('editar-guardar')));
      await tester.pumpAndSettle();
      expect(repo.recibido?.disposicionLotes, 'distantes');
      expect(repo.recibido?.quitarDisposicionLotes, isFalse);
    });

    testWidgets('tocar la disposición elegida la quita', (tester) async {
      final s = _solicitud(
        campos: const ['disposicion_lotes'],
        disposicion: 'continuos',
      );
      final repo = await _abrir(tester, s);
      final f = find.byKey(const ValueKey('opcion-DisposicionLotes.continuos'));
      await tester.ensureVisible(f);
      await tester.tap(f, warnIfMissed: false);
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('editar-guardar')));
      await tester.pumpAndSettle();
      expect(repo.recibido?.disposicionLotes, isNull);
      expect(repo.recibido?.quitarDisposicionLotes, isTrue);
      expect(repo.recibido?.vacio, isFalse);
    });

    testWidgets('guarda solo lo cambiado', (tester) async {
      final repo = await _abrir(tester, _solicitud());
      await tester.enterText(
        find.descendant(
          of: find.byKey(const ValueKey('editar-observaciones')),
          matching: find.byType(TextFormField),
        ),
        'Portón azul',
      );
      await tester.tap(find.byKey(const ValueKey('editar-guardar')));
      await tester.pumpAndSettle();
      expect(repo.recibido?.observaciones, 'Portón azul');
      expect(repo.recibido?.hectareas, isNull);
      expect(repo.recibido?.precioHa, isNull);
    });

    testWidgets('con ofertas pide confirmar y avisa', (tester) async {
      final s = _solicitud(estado: 'con_ofertas');
      final repo = await _abrir(tester, s);
      expect(find.byKey(const ValueKey('editar-aviso-ofertas')), findsOne);
      await tester.enterText(
        find.descendant(
          of: find.byKey(const ValueKey('editar-observaciones')),
          matching: find.byType(TextFormField),
        ),
        'Otro',
      );
      await tester.tap(find.byKey(const ValueKey('editar-guardar')));
      await tester.pumpAndSettle();
      expect(repo.recibido, isNull);
      await tester.tap(find.byKey(const ValueKey('confirmar-editar')));
      await tester.pumpAndSettle();
      expect(repo.recibido?.observaciones, 'Otro');
    });

    testWidgets('con ofertas, un cambio de fondo avisa que se anulan', (
      tester,
    ) async {
      final s = _solicitud(
        estado: 'con_ofertas',
        campos: const ['tipo_aplicacion', 'observaciones'],
      );
      final repo = await _abrir(tester, s);
      await tester.tap(
        find.byKey(const ValueKey('editar-aplicacion-fungicida')),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('editar-guardar')));
      await tester.pumpAndSettle();
      expect(
        find.text(
          'Las ofertas recibidas se anularán y avisaremos a los operadores '
          'para que vuelvan a ofertar.',
        ),
        findsOneWidget,
      );
      expect(repo.recibido, isNull);
      await tester.tap(find.byKey(const ValueKey('confirmar-editar')));
      await tester.pumpAndSettle();
      expect(repo.recibido?.tipoAplicacion, 'fungicida');
    });

    testWidgets('con ofertas, un cambio menor no dice que se anulan', (
      tester,
    ) async {
      final s = _solicitud(
        estado: 'con_ofertas',
        campos: const ['observaciones'],
      );
      await _abrir(tester, s);
      await tester.enterText(
        find.descendant(
          of: find.byKey(const ValueKey('editar-observaciones')),
          matching: find.byType(TextFormField),
        ),
        'Otro',
      );
      await tester.tap(find.byKey(const ValueKey('editar-guardar')));
      await tester.pumpAndSettle();
      expect(find.textContaining('se anularán y avisaremos'), findsNothing);
      expect(
        find.textContaining('sus ofertas siguen vigentes'),
        findsOneWidget,
      );
    });

    testWidgets('un error se dice en pantalla', (tester) async {
      await _abrir(
        tester,
        _solicitud(),
        resultado: () async => throw const OperacionRechazada('x', codigo: 409),
      );
      await tester.enterText(
        find.descendant(
          of: find.byKey(const ValueKey('editar-observaciones')),
          matching: find.byType(TextFormField),
        ),
        'Otro',
      );
      await tester.tap(find.byKey(const ValueKey('editar-guardar')));
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('editar-error')), findsOneWidget);
    });
  });

  group('fecha deseada', () {
    // El día de Bolivia, el mismo que usa la pantalla: con la hora local la
    // prueba fallaba según la zona y la hora del equipo.
    final hoy = DiaBolivia.de(DateTime.now());
    final futura = DateTime(hoy.year, hoy.month, hoy.day + 10);
    const campos = ['ventana_desde', 'ventana_hasta'];
    // Otro día del mismo mes que la fecha de partida (la hoja muestra ese mes).
    final otroDia = futura.day < 28 ? 11 : 9;

    Future<void> elegir(WidgetTester tester, int dias) async {
      await tester.tap(find.byKey(const ValueKey('editar-fecha-cuadro-dia')));
      await tester.pumpAndSettle();
      final f = find.byKey(ValueKey('fecha-$dias'));
      await tester.ensureVisible(f);
      await tester.tap(f);
      await tester.pumpAndSettle();
    }

    testWidgets('muestra el selector con la fecha actual preseleccionada', (
      tester,
    ) async {
      await _abrir(tester, _solicitud(campos: campos, fecha: futura));
      expect(
        find.byKey(const ValueKey('editar-calendario-fecha')),
        findsOneWidget,
      );
      expect(find.byKey(const ValueKey('editar-fecha-pasada')), findsNothing);
      final sel = tester.widget<SelectorFechaTresCuadrosCampo>(
        find.byKey(const ValueKey('editar-calendario-fecha')),
      );
      expect(sel.valor.fecha, futura);
    });

    testWidgets('cambiarla y guardar envia ventana_desde y ventana_hasta', (
      tester,
    ) async {
      final repo = await _abrir(
        tester,
        _solicitud(campos: campos, fecha: futura),
      );
      final sel = find.byKey(const ValueKey('editar-calendario-fecha'));
      await elegir(tester, otroDia);
      expect(
        tester.widget<SelectorFechaTresCuadrosCampo>(sel).valor.fecha,
        DateTime(hoy.year, hoy.month, hoy.day + otroDia),
      );
      await tester.tap(find.byKey(const ValueKey('editar-guardar')));
      await tester.pumpAndSettle();
      final nueva = DateTime(hoy.year, hoy.month, hoy.day + otroDia);
      final ventana = ReglasSolicitud.ventanaPara(nueva);
      expect(repo.recibido?.ventanaDesde, ventana.desde);
      expect(repo.recibido?.ventanaHasta, ventana.hasta);
      expect(ventana.hasta, DateTime(nueva.year, nueva.month, nueva.day + 3));
    });

    testWidgets('con periodo de varios dias, sin tocar la fecha no envia', (
      tester,
    ) async {
      final s = MapeoSolicitud.solicitud({
        ...solicitudJson(id: 7, estado: 'abierta'),
        'ventana_desde': _dia(futura),
        'ventana_hasta': _dia(
          DateTime(futura.year, futura.month, futura.day + 3),
        ),
        'acciones': {
          'puede_republicar': false,
          'puede_editar': true,
          'campos_editables': [...campos, 'observaciones'],
        },
      });
      final repo = await _abrir(tester, s);
      await tester.enterText(
        find.descendant(
          of: find.byKey(const ValueKey('editar-observaciones')),
          matching: find.byType(TextFormField),
        ),
        'Otro',
      );
      await tester.tap(find.byKey(const ValueKey('editar-guardar')));
      await tester.pumpAndSettle();
      expect(repo.recibido?.observaciones, 'Otro');
      expect(repo.recibido?.ventanaDesde, isNull);
      expect(repo.recibido?.ventanaHasta, isNull);
    });

    testWidgets('en una urgente la ventana no pasa de la fecha limite', (
      tester,
    ) async {
      final nueva = DateTime(hoy.year, hoy.month, hoy.day + otroDia);
      final limite = DateTime(nueva.year, nueva.month, nueva.day + 1);
      final s = MapeoSolicitud.solicitud({
        ...solicitudJson(id: 7, estado: 'abierta'),
        'ventana_desde': _dia(futura),
        'ventana_hasta': _dia(futura),
        'urgente': true,
        'fecha_limite': _dia(limite),
        'acciones': {
          'puede_republicar': false,
          'puede_editar': true,
          'campos_editables': campos,
        },
      });
      final repo = await _abrir(tester, s);
      await elegir(tester, otroDia);
      await tester.tap(find.byKey(const ValueKey('editar-guardar')));
      await tester.pumpAndSettle();
      expect(repo.recibido?.ventanaDesde, nueva);
      expect(repo.recibido?.ventanaHasta, limite);
    });

    testWidgets('con una sola punta editable, la fecha va deshabilitada', (
      tester,
    ) async {
      await _abrir(
        tester,
        _solicitud(campos: const ['ventana_desde'], fecha: futura),
      );
      final sel = tester.widget<SelectorFechaTresCuadrosCampo>(
        find.byKey(const ValueKey('editar-calendario-fecha')),
      );
      expect(sel.habilitado, isFalse);
      expect(find.text('Ya no se puede cambiar'), findsWidgets);
      final nodo = tester.getSemantics(
        find.byKey(const ValueKey('editar-fecha-cuadro-dia')),
      );
      expect(nodo.getSemanticsData().flagsCollection.isEnabled.name, 'isFalse');
    });

    testWidgets('una fecha pasada no se preselecciona y pide elegir otra', (
      tester,
    ) async {
      final repo = await _abrir(tester, _solicitud(campos: campos));
      expect(find.byKey(const ValueKey('editar-fecha-pasada')), findsOneWidget);
      final sel = tester.widget<SelectorFechaTresCuadrosCampo>(
        find.byKey(const ValueKey('editar-calendario-fecha')),
      );
      expect(sel.valor.fecha, isNull);
      await tester.tap(find.byKey(const ValueKey('editar-guardar')));
      await tester.pumpAndSettle();
      expect(repo.recibido?.ventanaDesde, isNull);
    });

    for (final caso in [
      (
        'el rechazo del servidor se dice en pantalla',
        () => const OperacionRechazada('x', codigo: 409),
      ),
      ('sin red avisa y no encola', () => const SinConexion()),
    ]) {
      testWidgets(caso.$1, (tester) async {
        final repo = await _abrir(
          tester,
          _solicitud(campos: campos, fecha: futura),
          resultado: () async => throw caso.$2(),
        );
        await elegir(tester, otroDia);
        await tester.tap(find.byKey(const ValueKey('editar-guardar')));
        await tester.pumpAndSettle();
        expect(repo.recibido?.ventanaDesde, isNotNull);
        expect(find.byKey(const ValueKey('editar-error')), findsOneWidget);
      });
    }
  });
}
