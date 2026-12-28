// Inicio del cliente: reglas del resumen, cubit y pantalla en sus estados.

import 'package:agroya/nucleo/cuenta/estado/domain/estado_cuenta.dart';
import 'dart:async';

import 'package:agroya/cliente/app/app_cliente.dart';
import 'package:agroya/cliente/cuenta/domain/cuenta_repositorio.dart';
import 'package:agroya/cliente/cuenta/presentation/cuenta_pantalla.dart';
import 'package:agroya/cliente/cultivos/presentation/cultivos_pantalla.dart';
import 'package:agroya/cliente/inicio/data/inicio_cliente_demo.dart';
import 'package:agroya/cliente/inicio/domain/inicio_cliente_repositorio.dart';
import 'package:agroya/cliente/inicio/domain/reglas_inicio_cliente.dart';
import 'package:agroya/cliente/inicio/presentation/inicio_cliente_cubit.dart';
import 'package:agroya/cliente/propiedades/presentation/propiedad_detalle_pantalla.dart';
import 'package:agroya/cliente/propiedades/presentation/propiedades_pantalla.dart';
import 'package:agroya/cliente/solicitar/presentation/solicitar_cubit.dart';
import 'package:agroya/cliente/solicitar/presentation/solicitar_pantalla.dart';
import 'package:agroya/cliente/seguimiento/presentation/seguimiento_pantalla.dart';
import 'package:agroya/cliente/solicitudes/domain/solicitud.dart';
import 'package:agroya/cliente/solicitudes/presentation/historial_pantalla.dart';
import 'package:agroya/cliente/solicitudes/presentation/solicitud_detalle_pantalla.dart';
import 'package:agroya/nucleo/marketplace/ui/marketplace_ui.dart';
import 'package:agroya/nucleo/ui/componentes/componentes_campo.dart';
import 'package:agroya/nucleo/ui/saludo_por_hora.dart';
import 'package:bloc_test/bloc_test.dart';
import 'package:agroya/nucleo/cuenta/estado/presentation/estado_cuenta_pantalla.dart';
import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:agroya/nucleo/ui/paleta_campo.dart';
import 'package:agroya/nucleo/ui/tokens_campo.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../nucleo/marketplace/ayudas_prueba.dart';
import '../dobles_cliente.dart';

/// El desplazamiento vertical del inicio (el carrusel de «Mis campos» es
/// otro, horizontal).
final _vertical = find.byType(Scrollable).first;

ResumenInicio _resumenDemo() {
  final almacen = almacenFijo();
  return ReglasInicioCliente.resumir(
    nombre: 'Hugo',
    empresa: 'Agropecuaria Los Tajibos',
    solicitudes: almacen.solicitudes,
    avisos: InicioClienteDemo.avisos,
    notificacionesSinLeer: 2,
    lotes: almacen.datos.lotes,
    ahora: relojFijo(),
  );
}

class _CuentaRechazada implements EstadoCuentaRepositorio {
  const _CuentaRechazada();

  @override
  Future<EstadoCuenta> cargar() async => const EstadoCuenta(
    aprobacion: EstadoAprobacion.rechazado,
    puedePublicar: false,
  );
}

Future<void> _abrir(
  WidgetTester tester,
  InicioClienteRepositorio inicio,
) async {
  await tester.pumpWidget(
    AppCliente(dependencias: dependenciasDePrueba(inicio: inicio)),
  );
  // La splash termina; el inicio queda en el estado que dicte `inicio`.
  await tester.pump();
  await tester.pump(const Duration(seconds: 2));
  await tester.pump(const Duration(seconds: 1));
}

void main() {
  group('ReglasInicioCliente', () {
    test('la que espera una decisión del cliente es la principal', () {
      final r = _resumenDemo();
      expect(r.solicitudActiva?.estado, EstadoSolicitud.conOfertas);
      expect(r.otrosActivos, 1);
      // La finalizada sin calificar tiene su propio bloque.
      expect(r.porCalificar.map((s) => s.id), ['4103']);
      expect(
        r.recientes.length,
        lessThanOrEqualTo(ReglasInicioCliente.maximoRecientes),
      );
      // Terminadas (finalizadas o calificadas), en el orden de la lista.
      expect(r.recientes.map((s) => s.id), ['4103', '4104', '4106']);
      expect(r.recientes.first.puntajeDelCliente, isNull);
      expect(
        r.recientes.skip(1).every((s) => s.puntajeDelCliente != null),
        isTrue,
      );
    });

    test('«Mis campos» ordena por la solicitud más nueva y muestra cinco', () {
      final r = _resumenDemo();
      final lotes = almacenFijo().datos.lotes;
      expect(lotes.length, greaterThan(ReglasInicioCliente.maximoCampos));
      expect(r.propiedades, lotes.length);
      expect(r.misCampos, hasLength(ReglasInicioCliente.maximoCampos));
    });

    test('una propiedad sin solicitudes va después, en su orden', () {
      final datos = almacenFijo();
      final lotes = datos.datos.lotes;
      final solicitudes = datos.solicitudes;
      // La solicitud de la tercera propiedad pasa a ser la más nueva.
      final nueva = solicitudes.firstWhere((s) => s.lote.id == lotes[2].id);
      final ordenados = ReglasInicioCliente.ordenarPorActividad(lotes, [
        nueva,
        solicitudes.firstWhere((s) => s.lote.id == lotes[0].id),
      ]);
      expect(ordenados.map((l) => l.id), [
        lotes[2].id,
        lotes[0].id,
        for (final l in lotes)
          if (l.id != lotes[2].id && l.id != lotes[0].id) l.id,
      ]);
    });

    test('sin solicitudes no hay activa ni historial', () {
      final r = ReglasInicioCliente.resumir(
        nombre: 'Ana',
        solicitudes: const [],
      );
      expect(r.solicitudActiva, isNull);
      expect(r.otrosActivos, 0);
      expect(r.recientes, isEmpty);
    });

    test('sin ofertas esperando, la que está en ejecución es la activa', () {
      final solicitudes = almacenFijo().solicitudes
          .where((s) => s.estado != EstadoSolicitud.conOfertas)
          .toList();
      final r = ReglasInicioCliente.resumir(
        nombre: 'Ana',
        solicitudes: solicitudes,
      );
      expect(r.solicitudActiva?.estado, EstadoSolicitud.enEjecucion);
      expect(r.otrosActivos, 0);
    });

    test('destaca la que está en ejecución y resume campos y franja', () {
      final r = _resumenDemo();
      expect(r.enEjecucion?.estado, EstadoSolicitud.enEjecucion);
      expect(r.destacada, same(r.enEjecucion));
      expect(r.notificacionesSinLeer, 2);
      expect(r.propiedades, almacenFijo().datos.lotes.length);
      expect(r.hectareasTotales, isNotNull);
      expect(r.campos.first.hectareas >= r.campos.last.hectareas, isTrue);
      expect(r.franja, FranjaDelDia.manana);
      // Descartar un aviso conserva lo demás.
      final sin = r.sinAviso('clima-favorable');
      expect(sin.campos, r.campos);
      expect(sin.notificacionesSinLeer, 2);
    });

    test('la franja del día sale de la hora local', () {
      expect(FranjaDelDia.de(DateTime(2026, 1, 1, 9)), FranjaDelDia.manana);
      expect(FranjaDelDia.de(DateTime(2026, 1, 1, 15)), FranjaDelDia.tarde);
      expect(FranjaDelDia.de(DateTime(2026, 1, 1, 22)), FranjaDelDia.noche);
      expect(FranjaDelDia.de(DateTime(2026, 1, 1, 3)), FranjaDelDia.noche);
    });

    test('el estado de la cuenta se lee del servidor', () {
      expect(EstadoCuentaCliente.desdeApi('aprobado').aprobada, isTrue);
      expect(
        EstadoCuentaCliente.desdeApi('pendiente'),
        EstadoCuentaCliente.pendiente,
      );
      expect(
        EstadoCuentaCliente.desdeApi('baja'),
        EstadoCuentaCliente.suspendido,
      );
      expect(EstadoCuentaCliente.desdeApi(null).aprobada, isTrue);
    });

    test('una abierta sin ofertas es activa pero pesa menos', () {
      final solicitudes = almacenFijo().solicitudes;
      final abierta = solicitudes.first.copiarCon(
        estado: EstadoSolicitud.abierta,
      );
      final r = ReglasInicioCliente.resumir(
        nombre: 'Ana',
        solicitudes: [abierta, solicitudes[1]],
      );
      expect(r.solicitudActiva?.estado, EstadoSolicitud.enEjecucion);
      expect(r.otrosActivos, 1);
    });
  });

  group('InicioClienteCubit', () {
    blocTest<InicioClienteCubit, InicioClienteEstado>(
      'carga y expone el resumen',
      build: () => InicioClienteCubit(InicioControlado.fijo(_resumenDemo())),
      act: (c) => c.cargar(),
      expect: () => [
        isA<InicioClienteCargando>(),
        isA<InicioClienteListo>().having(
          (e) => e.resumen.avisos.length,
          'avisos',
          2,
        ),
      ],
    );

    blocTest<InicioClienteCubit, InicioClienteEstado>(
      'un error de red queda como sin conexión',
      build: () => InicioClienteCubit(
        InicioControlado(() => Stream.error(const InicioSinConexion())),
      ),
      act: (c) => c.cargar(),
      skip: 1,
      expect: () => [
        isA<InicioClienteFallido>().having(
          (e) => e.sinConexion,
          'sinConexion',
          isTrue,
        ),
      ],
    );

    test('un aviso descartado no vuelve al actualizar', () async {
      final cubit = InicioClienteCubit(InicioControlado.fijo(_resumenDemo()))
        ..cargar();
      await Future<void>.delayed(Duration.zero);
      cubit.descartarAviso('clima-favorable');
      expect((cubit.state as InicioClienteListo).resumen.avisos.length, 1);
      await cubit.actualizar();
      expect((cubit.state as InicioClienteListo).resumen.avisos.length, 1);
      await cubit.close();
    });

    // Como `InicioClienteRed`: un `async*` que, tras el primer dato, queda
    // en un `await for` esperando cambios que pueden no llegar. Cancelar esa
    // suscripción no termina hasta el próximo cambio; esperar ese `cancel`
    // dejaba el deslizar para actualizar girando para siempre.
    test(
      'actualizar termina aunque el resumen anterior siga abierto',
      () async {
        final cambios = StreamController<int>.broadcast();
        addTearDown(cambios.close);
        Stream<int> fuente() async* {
          yield 0;
          yield* cambios.stream;
        }

        Stream<ResumenInicio> resumen() async* {
          await for (final _ in fuente()) {
            yield _resumenDemo();
          }
        }

        final cubit = InicioClienteCubit(InicioControlado(resumen))..cargar();
        await Future<void>.delayed(Duration.zero);
        expect(cubit.state, isA<InicioClienteListo>());

        await cubit.actualizar().timeout(
          const Duration(seconds: 2),
          onTimeout: () => fail('el refresco quedó colgado'),
        );
        expect(cubit.state, isA<InicioClienteListo>());
        await cubit.close().timeout(
          const Duration(seconds: 2),
          onTimeout: () => fail('el cierre quedó colgado'),
        );
      },
    );

    test(
      'un error al actualizar termina el refresco y queda visible',
      () async {
        var llamadas = 0;
        final cubit = InicioClienteCubit(
          InicioControlado(
            () => llamadas++ == 0
                ? Stream.value(_resumenDemo())
                : Stream.error(const InicioSinConexion()),
          ),
        )..cargar();
        await Future<void>.delayed(Duration.zero);
        await cubit.actualizar().timeout(
          const Duration(seconds: 2),
          onTimeout: () => fail('el refresco quedó colgado'),
        );
        expect(
          cubit.state,
          isA<InicioClienteFallido>().having(
            (e) => e.sinConexion,
            'sin red',
            true,
          ),
        );
        await cubit.close();
      },
    );
  });

  group('cuenta en espera (ADR 0041)', () {
    testWidgets(
      'el aviso dice qué falta, lleva al estado de cuenta y publicar queda '
      'bloqueado',
      (tester) async {
        prepararTelefono(tester);
        await tester.pumpWidget(
          AppCliente(
            dependencias: dependenciasDePrueba(
              estadoCuenta: const EstadoCuentaDemo(enEspera: true),
            ),
          ),
        );
        await tester.pump();
        await tester.pump(const Duration(seconds: 2));
        await tester.pump(const Duration(seconds: 1));
        expect(find.byKey(const ValueKey('aviso-estado-cuenta')), findsOne);
        expect(find.textContaining('Tu cuenta está en espera'), findsOneWidget);
        expect(find.textContaining('Falta enviar: tu selfie'), findsOneWidget);
        final boton = tester.widget<BotonPrimarioCampo>(
          find.byKey(const Key('inicio-solicitar')),
        );
        expect(boton.onPressed, isNull);
        await tester.tap(find.text('Verificar identidad'));
        await tester.pumpAndSettle();
        expect(find.byType(EstadoCuentaPantalla), findsOneWidget);
      },
    );

    testWidgets('sin espera ni documentos por subir no hay aviso', (
      tester,
    ) async {
      prepararTelefono(tester);
      await tester.pumpWidget(
        AppCliente(
          dependencias: dependenciasDePrueba(
            estadoCuenta: const EstadoCuentaDemo(),
          ),
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(seconds: 3));
      expect(find.byKey(const ValueKey('aviso-estado-cuenta')), findsNothing);
    });
  });

  group('InicioClientePantalla', () {
    testWidgets(
      'mientras carga muestra el esqueleto y la acción principal sigue visible',
      (tester) async {
        prepararTelefono(tester);
        await _abrir(tester, InicioControlado.pendiente());
        expect(find.byType(EsqueletoCampo), findsWidgets);
        expect(find.text('Cargando tus solicitudes…'), findsOneWidget);
        expect(find.byKey(const Key('inicio-solicitar')), findsOneWidget);
        expect(find.byType(BarraInferiorCampo), findsOneWidget);
      },
    );

    testWidgets(
      'muestra el saludo, la tarjeta en ejecución, mis campos y los accesos',
      (tester) async {
        prepararTelefono(tester);
        await _abrir(tester, InicioControlado.fijo(_resumenDemo()));
        await tester.pumpAndSettle();
        expect(find.text('Buenos días'), findsOneWidget);
        expect(find.text('Hola, Hugo', findRichText: true), findsOneWidget);
        expect(find.text('Agropecuaria Los Tajibos'), findsNothing);
        // Campana con las no leídas.
        expect(
          find.descendant(
            of: find.byKey(const Key('inicio-notificaciones')),
            matching: find.text('2'),
          ),
          findsOneWidget,
        );
        // La tarjeta destaca la solicitud en ejecución como contrato.
        final destacada = find.byKey(const Key('inicio-destacada'));
        expect(
          find.descendant(
            of: destacada,
            matching: find.text('Trabajo en marcha'),
          ),
          findsOneWidget,
        );
        expect(
          find.descendant(of: destacada, matching: find.text('Ver trabajo')),
          findsOneWidget,
        );
        expect(find.byKey(const Key('inicio-solicitar')), findsOneWidget);
        await tester.scrollUntilVisible(
          find.text('Mis campos'),
          200,
          scrollable: _vertical,
        );
        expect(
          find.byType(TarjetaMiniaturaFotoCampo),
          findsNWidgets(ReglasInicioCliente.maximoCampos),
        );
        expect(
          find.bySemanticsLabel('Mis campos, 7 propiedades'),
          findsOneWidget,
        );
        for (final k in [
          'propiedades',
          'servicios',
          'calificaciones',
          'cultivos',
        ]) {
          await tester.scrollUntilVisible(
            find.byKey(Key('inicio-acceso-$k')),
            200,
            scrollable: _vertical,
          );
          expect(find.byKey(Key('inicio-acceso-$k')), findsOneWidget);
        }
        // «Mis solicitudes» lleva el contador de las activas (1 + 1 más).
        expect(
          find.descendant(
            of: find.byKey(const Key('inicio-acceso-servicios')),
            matching: find.text('2'),
          ),
          findsOneWidget,
        );
        expect(
          find.descendant(
            of: find.byKey(const Key('inicio-acceso-calificaciones')),
            matching: find.text('1'),
          ),
          findsOneWidget,
        );
      },
    );

    Future<void> tocarAcceso(WidgetTester tester, String clave) async {
      final acceso = find.byKey(Key('inicio-acceso-$clave'));
      await tester.scrollUntilVisible(acceso, 200, scrollable: _vertical);
      await tester.tap(acceso);
      await tester.pumpAndSettle();
    }

    testWidgets('«Mis solicitudes» lleva a la pestaña Solicitudes', (
      tester,
    ) async {
      prepararTelefono(tester);
      await _abrir(tester, InicioControlado.fijo(_resumenDemo()));
      await tester.pumpAndSettle();
      await tocarAcceso(tester, 'servicios');
      expect(find.byType(HistorialPantalla), findsOneWidget);
    });

    testWidgets('«Mis propiedades» lleva a la pestaña Propiedades', (
      tester,
    ) async {
      prepararTelefono(tester);
      await _abrir(tester, InicioControlado.fijo(_resumenDemo()));
      await tester.pumpAndSettle();
      await tocarAcceso(tester, 'propiedades');
      expect(find.byType(PropiedadesPantalla), findsOneWidget);
    });

    testWidgets('el carrusel termina en «Ver todas», que abre Propiedades', (
      tester,
    ) async {
      prepararTelefono(tester);
      await _abrir(tester, InicioControlado.fijo(_resumenDemo()));
      await tester.pumpAndSettle();
      final verTodas = find.byKey(const Key('inicio-campos-ver-todas'));
      await tester.ensureVisible(verTodas);
      await tester.pumpAndSettle();
      expect(
        find.bySemanticsLabel('Ver todas las propiedades'),
        findsOneWidget,
      );
      await tester.tap(verTodas);
      await tester.pumpAndSettle();
      expect(find.byType(PropiedadesPantalla), findsOneWidget);
    });

    testWidgets('una tarjeta de «Mis campos» abre la vista de esa propiedad', (
      tester,
    ) async {
      prepararTelefono(tester);
      await _abrir(tester, InicioControlado.fijo(_resumenDemo()));
      await tester.pumpAndSettle();
      final primera = find.byKey(
        const ValueKey('inicio-campo-lote-soya-norte'),
      );
      await tester.ensureVisible(primera);
      await tester.pumpAndSettle();
      await tester.tap(primera);
      await tester.pumpAndSettle();
      expect(find.byType(PropiedadDetallePantalla), findsOneWidget);
      expect(find.byType(PropiedadesPantalla), findsNothing);
      expect(find.text('Soya Norte'), findsWidgets);
      expect(find.byKey(const ValueKey('propiedad-editar')), findsOneWidget);
    });

    testWidgets('«Publicar solicitud aquí» abre el flujo de publicar con esa '
        'propiedad ya elegida', (tester) async {
      prepararTelefono(tester);
      await _abrir(tester, InicioControlado.fijo(_resumenDemo()));
      await tester.pumpAndSettle();
      final primera = find.byKey(
        const ValueKey('inicio-campo-lote-soya-norte'),
      );
      await tester.ensureVisible(primera);
      await tester.pumpAndSettle();
      await tester.tap(primera);
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('propiedad-publicar')));
      await tester.pumpAndSettle();
      expect(find.byType(PropiedadDetallePantalla), findsNothing);
      expect(find.byType(SolicitarPantalla), findsOneWidget);
      final cubit = BlocProvider.of<SolicitarCubit>(
        tester.element(find.byType(SolicitarVista)),
      );
      expect(cubit.state.loteGuardado?.id, 'lote-soya-norte');
    });

    testWidgets('«Recientes» abre el detalle de la solicitud', (tester) async {
      prepararTelefono(tester);
      await _abrir(tester, InicioControlado.fijo(_resumenDemo()));
      await tester.pumpAndSettle();
      final fila = find.byKey(const ValueKey('inicio-reciente-4104'));
      await tester.scrollUntilVisible(fila, 200, scrollable: _vertical);
      await tester.pumpAndSettle();
      expect(find.text('Recientes'), findsOneWidget);
      expect(
        find.byWidgetPredicate((w) => '${w.key}'.contains('inicio-reciente-')),
        findsNWidgets(ReglasInicioCliente.maximoRecientes),
      );
      expect(
        find.bySemanticsLabel(RegExp('calificaste con 5 de 5')),
        findsOneWidget,
      );
      await tester.tap(fila);
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));
      final detalle = tester.widget<SolicitudDetallePantalla>(
        find.byType(SolicitudDetallePantalla),
      );
      expect(detalle.solicitudId, '4104');
    });

    testWidgets('«Ver todas» de «Recientes» lleva a Solicitudes', (
      tester,
    ) async {
      prepararTelefono(tester);
      await _abrir(tester, InicioControlado.fijo(_resumenDemo()));
      await tester.pumpAndSettle();
      final verTodas = find.byKey(const Key('inicio-recientes-ver-todas'));
      await tester.scrollUntilVisible(verTodas, 200, scrollable: _vertical);
      await tester.tap(verTodas);
      await tester.pumpAndSettle();
      expect(find.byType(HistorialPantalla), findsOneWidget);
    });

    testWidgets('sin solicitudes terminadas no hay «Recientes»', (
      tester,
    ) async {
      prepararTelefono(tester);
      final almacen = almacenFijo();
      final resumen = ReglasInicioCliente.resumir(
        nombre: 'Hugo',
        solicitudes: [
          for (final s in almacen.solicitudes)
            if (!s.estado.terminada) s,
        ],
        lotes: almacen.datos.lotes,
        ahora: relojFijo(),
      );
      expect(resumen.recientes, isEmpty);
      await _abrir(tester, InicioControlado.fijo(resumen));
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(
        find.byKey(const Key('inicio-acceso-cultivos')),
        200,
        scrollable: _vertical,
      );
      expect(find.text('Recientes'), findsNothing);
      expect(find.byKey(const Key('inicio-recientes-ver-todas')), findsNothing);
    });

    testWidgets('«Mis cultivos» abre su página', (tester) async {
      prepararTelefono(tester);
      await _abrir(tester, InicioControlado.fijo(_resumenDemo()));
      await tester.pumpAndSettle();
      await tocarAcceso(tester, 'cultivos');
      expect(find.byType(CultivosPantalla), findsOneWidget);
    });

    testWidgets('«Mis calificaciones» abre su página', (tester) async {
      prepararTelefono(tester);
      await _abrir(tester, InicioControlado.fijo(_resumenDemo()));
      await tester.pumpAndSettle();
      await tocarAcceso(tester, 'calificaciones');
      expect(find.byType(CalificacionesPantalla), findsOneWidget);
    });

    testWidgets('«Ver trabajo» abre el trabajo de la solicitud', (
      tester,
    ) async {
      prepararTelefono(tester);
      await _abrir(tester, InicioControlado.fijo(_resumenDemo()));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Ver trabajo'));
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));
      expect(find.byType(SeguimientoPantalla), findsOneWidget);
    });

    testWidgets(
      'los accesos y las tarjetas de «Mis campos» llevan borde de 1 px',
      (tester) async {
        prepararTelefono(tester);
        await _abrir(tester, InicioControlado.fijo(_resumenDemo()));
        await tester.pumpAndSettle();
        final token = PaletaCampo.claroCliente.bordeTarjeta;
        for (final raiz in [
          find.byKey(const Key('inicio-acceso-servicios')),
          find.byType(TarjetaMiniaturaFotoCampo).first,
        ]) {
          final tarjeta = tester.widget<Material>(
            find.descendant(of: raiz, matching: find.byType(Material)).first,
          );
          final forma = tarjeta.shape! as RoundedRectangleBorder;
          expect(forma.side.color, token);
          expect(forma.side.width, 1);
          expect(forma.borderRadius, BorderRadius.circular(RadioCampo.cuadro));
        }
      },
    );

    testWidgets('el avatar es de avataaars aunque haya foto de perfil', (
      tester,
    ) async {
      prepararTelefono(tester);
      final base = _resumenDemo();
      await _abrir(
        tester,
        InicioControlado.fijo(
          ReglasInicioCliente.resumir(
            nombre: 'Hugo',
            fotoUrl: 'https://ejemplo.invalid/foto.jpg',
            cuentaId: 'demo-cliente-1',
            solicitudes: almacenFijo().solicitudes,
            avisos: base.avisos,
            ahora: relojFijo(),
          ),
        ),
      );
      await tester.pump();
      final avatar = tester.widget<AvatarCuenta>(
        find.byKey(const Key('inicio-avatar')),
      );
      expect(avatar.cuentaId, 'demo-cliente-1');
      expect(find.byType(SvgPicture), findsOneWidget);
    });

    testWidgets('el avatar lleva al perfil', (tester) async {
      prepararTelefono(tester);
      await _abrir(tester, InicioControlado.fijo(_resumenDemo()));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('inicio-avatar')));
      await tester.pumpAndSettle();
      expect(find.byType(CuentaPantalla), findsOneWidget);
    });

    testWidgets('sin solicitudes orienta hacia la primera solicitud', (
      tester,
    ) async {
      prepararTelefono(tester);
      await _abrir(
        tester,
        InicioControlado.fijo(const ResumenInicio(nombre: 'Ana')),
      );
      await tester.pumpAndSettle();
      expect(find.text('Hola, Ana', findRichText: true), findsOneWidget);
      expect(find.text('No tienes solicitudes en curso'), findsOneWidget);
      expect(find.text('Mis campos'), findsNothing);
      await tester.tap(find.byKey(const Key('inicio-solicitar')));
      await tester.pumpAndSettle();
      expect(find.text('1 de 4'), findsOneWidget);
    });

    testWidgets('con la cuenta sin aprobar, publicar queda bloqueado', (
      tester,
    ) async {
      prepararTelefono(tester);
      await _abrir(
        tester,
        InicioControlado.fijo(
          const ResumenInicio(
            nombre: 'Ana',
            estadoCuenta: EstadoCuentaCliente.pendiente,
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('aviso-estado-cuenta')), findsOneWidget);
      expect(find.textContaining('en revisión'), findsOneWidget);
      final boton = tester.widget<FilledButton>(
        find.descendant(
          of: find.byKey(const Key('inicio-solicitar')),
          matching: find.byType(FilledButton),
        ),
      );
      expect(boton.onPressed, isNull);
      await tester.tap(find.byKey(const Key('inicio-solicitar')));
      await tester.pumpAndSettle();
      expect(find.text('1 de 4'), findsNothing);
    });

    testWidgets('con la cuenta rechazada, el aviso lleva al estado de cuenta', (
      tester,
    ) async {
      prepararTelefono(tester);
      await tester.pumpWidget(
        AppCliente(
          dependencias: dependenciasDePrueba(
            inicio: InicioControlado.fijo(
              const ResumenInicio(
                nombre: 'Ana',
                estadoCuenta: EstadoCuentaCliente.rechazado,
              ),
            ),
            estadoCuenta: const _CuentaRechazada(),
          ),
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(seconds: 2));
      await tester.pumpAndSettle();
      expect(find.text('Tu cuenta fue rechazada'), findsOneWidget);
      await tester.tap(find.byKey(const Key('aviso-cuenta-abrir')));
      await tester.pumpAndSettle();
      expect(find.byType(EstadoCuentaPantalla), findsOneWidget);
    });

    testWidgets('sin conexión explica y permite reintentar', (tester) async {
      prepararTelefono(tester);
      var intentos = 0;
      final inicio = InicioControlado(() {
        intentos++;
        return intentos == 1
            ? Stream.error(const InicioSinConexion())
            : Stream.value(_resumenDemo());
      });
      await _abrir(tester, inicio);
      await tester.pumpAndSettle();
      expect(find.text('Sin conexión'), findsOneWidget);
      expect(find.byKey(const Key('inicio-solicitar')), findsOneWidget);
      await tester.tap(find.byKey(const Key('inicio-reintentar')));
      await tester.pumpAndSettle();
      expect(find.text('Hola, Hugo', findRichText: true), findsOneWidget);
    });

    testWidgets('un error que no es de red lo dice', (tester) async {
      prepararTelefono(tester);
      await _abrir(
        tester,
        InicioControlado(() => Stream.error(StateError('falla'))),
      );
      await tester.pumpAndSettle();
      expect(find.text('No pudimos cargar tu inicio'), findsOneWidget);
    });

    testWidgets('volver a la pestaña Inicio no repite la carga', (
      tester,
    ) async {
      prepararTelefono(tester);
      final inicio = InicioControlado.fijo(_resumenDemo());
      await _abrir(tester, inicio);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Perfil').last);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Inicio').last);
      await tester.pumpAndSettle();
      expect(find.text('Hola, Hugo', findRichText: true), findsOneWidget);
      expect(inicio.suscripciones, 1);
    });
  });
}
