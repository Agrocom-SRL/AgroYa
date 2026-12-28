// Ubicación de la propiedad: departamento y provincia obligatorios, municipio
// libre. Cubit, pantalla (nueva y edición), catálogo caído y
// rechazo `422`.

import 'dart:async';

import 'package:agroya/cliente/propiedades/domain/propiedad.dart';
import 'package:agroya/cliente/propiedades/presentation/nueva_propiedad_cubit.dart';
import 'package:agroya/cliente/solicitar/domain/solicitud_repositorio.dart';
import 'package:agroya/cliente/solicitar/presentation/nueva_propiedad_pantalla.dart';
import 'package:agroya/nucleo/marketplace/dominio/dominio.dart';
import 'package:agroya/nucleo/ubicacion/data/buscador_lugares_asset.dart';
import 'package:agroya/nucleo/ubicacion/domain/buscador_lugares.dart';
import 'package:agroya/nucleo/ubicacion/domain/catalogo_ubicaciones.dart';
import 'package:agroya/nucleo/ubicacion/domain/lugar.dart';
import 'package:decimal/decimal.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'ayudas_propiedades.dart';

const _inicio = GeoPunto(-17.2, -62.65);
const _cochabamba = GeoPunto(-17.3895, -66.1568);
const _laPaz = GeoPunto(-16.5, -68.15);
const _oceano = GeoPunto(-20, -80);

NuevaPropiedadCubit _formulario({
  Future<CatalogoUbicaciones> Function()? ubicaciones,
  Future<Propiedad> Function(PropiedadNueva)? guardar,
  Propiedad? editar,
  Future<IndiceLugares> Function()? lugares,
}) => NuevaPropiedadCubit(
  lugares: lugares,
  ubicaciones: ubicaciones ?? () async => CatalogoUbicaciones.demo,
  inicial: _inicio,
  ubicacionMarcada: 'Ubicación marcada',
  guardar: guardar,
  editar: editar,
  reloj: relojFijo,
);

void _datos(NuevaPropiedadCubit c) => c
  ..cambiarNombre('El Palmar')
  ..cambiarHectareas('420');

Finder _texto(String clave) => find.descendant(
  of: find.byKey(ValueKey(clave)),
  matching: find.byType(TextField),
);

Finder _enCampo(String clave, String texto) => find.descendant(
  of: find.byKey(ValueKey(clave)),
  matching: find.text(texto),
);

Future<void> _abrir(
  WidgetTester tester,
  PropiedadesControladas repo, {
  Propiedad? editar,
}) async {
  prepararPantallaPropiedades(tester, tamano: const Size(412, 915));
  await tester.pumpWidget(
    envolverPropiedades(
      repositorio: repo,
      child: Builder(
        builder: (context) => TextButton(
          onPressed: () => Navigator.of(context).push<PropiedadNueva>(
            MaterialPageRoute(
              builder: (_) => NuevaPropiedadPantalla(
                editar: editar,
                alGuardar: editar == null
                    ? repo.guardar
                    : (n) => repo.actualizar(editar.id, n),
              ),
            ),
          ),
          child: const Text('abrir'),
        ),
      ),
    ),
  );
  await tester.tap(find.text('abrir'));
  await tester.pumpAndSettle();
  await marcarPuntoPropiedad(tester);
  await tester.tap(find.byKey(const ValueKey('nueva-propiedad-usar-punto')));
  await tester.pumpAndSettle();
}

/// Vuelve al mapa con «Cambiar ubicación», lo deja en [punto] y avanza.
Future<void> _cambiarPunto(WidgetTester tester, GeoPunto punto) async {
  await tester.drag(find.byType(ListView), const Offset(0, 3000));
  await tester.pumpAndSettle();
  await tester.tap(
    find.byKey(const ValueKey('nueva-propiedad-cambiar-ubicacion')),
  );
  await tester.pumpAndSettle();
  await marcarPuntoPropiedad(tester, punto: punto);
  await tester.tap(find.byKey(const ValueKey('nueva-propiedad-usar-punto')));
  await tester.pumpAndSettle();
}

/// Una propiedad guardada en Warnes, aunque su punto cae en Cuatro Cañadas:
/// así se nota si abrirla la cambia.
Propiedad _guardada({
  UbicacionTerreno lugar = const UbicacionTerreno(
    departamentoCodigo: '07',
    provinciaCodigo: '0702',
    municipio: 'Warnes',
  ),
}) => Propiedad(
  lote: Lote(
    id: '5',
    nombre: 'Soya Norte',
    ubicacion: 'x',
    cultivo: 'Soya',
    hectareas: _ha,
    poligono: const [_inicio],
    lugar: lugar,
  ),
);

Future<void> _elegirDepartamento(WidgetTester tester, String nombre) async {
  final campo = find.byKey(const ValueKey('propiedad-departamento'));
  await tester.ensureVisible(campo);
  await tester.tap(campo);
  await tester.pumpAndSettle();
  await tester.tap(find.text(nombre).last);
  await tester.pumpAndSettle();
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(BuscadorLugaresAsset.compartido.indice);

  group('Sugerencia por el punto', () {
    late NuevaPropiedadCubit c;
    setUp(() async {
      c = _formulario(lugares: BuscadorLugaresAsset.compartido.indice);
      await c.cargarLugares();
      await c.cargarUbicaciones();
    });
    tearDown(() => c.close());

    test('sin punto queda Santa Cruz y nada más', () {
      expect(c.state.departamentoCodigo, '07');
      expect(c.state.provinciaCodigo, isNull);
      expect(c.state.municipio, isEmpty);
    });

    test('el punto rellena y moverlo vuelve a rellenar', () {
      c.marcarPunto(_inicio);
      expect(c.state.provinciaCodigo, '0711');
      expect(c.state.municipio, 'Cuatro Cañadas');
      c.marcarPunto(_cochabamba);
      expect(c.state.departamentoCodigo, '03');
      expect(c.state.municipio, isNot('Cuatro Cañadas'));
    });

    test('elegir a mano y mover el punto trae la zona del punto nuevo', () {
      c
        ..marcarPunto(_inicio)
        ..elegirProvincia('0702')
        ..marcarPunto(_cochabamba);
      expect(c.state.departamentoCodigo, '03');
      expect(c.state.provinciaCodigo, anyOf(isNull, startsWith('03')));
      expect(c.state.municipio, isNotEmpty);
      expect(c.state.ubicacionAMano, isFalse);
      // Y sigue al punto las veces que haga falta.
      c.marcarPunto(_inicio);
      expect(c.state.provinciaCodigo, '0711');
      expect(c.state.municipio, 'Cuatro Cañadas');
    });

    test('volver del mapa sin mover el punto respeta lo elegido a mano', () {
      c
        ..marcarPunto(_inicio)
        ..elegirProvincia('0702')
        ..marcarPunto(_inicio)
        ..marcarPunto(const GeoPunto(-17.2001, -62.65));
      expect(c.state.provinciaCodigo, '0702');
    });

    test('varios movimientos chicos seguidos cuentan como otro punto', () {
      c
        ..marcarPunto(_inicio)
        ..elegirProvincia('0702')
        ..marcarPunto(const GeoPunto(-17.2003, -62.65))
        ..marcarPunto(const GeoPunto(-17.2006, -62.65));
      expect(c.state.provinciaCodigo, '0711');
    });

    test('fuera de las zonas conocidas no queda la anterior y se elige a '
        'mano', () {
      c
        ..marcarPunto(_inicio)
        ..marcarPunto(_oceano);
      expect(c.state.departamentoCodigo, isNull);
      expect(c.state.provinciaCodigo, isNull);
      expect(c.state.municipio, isEmpty);
      expect(c.state.zonaDesconocida, isTrue);
      c.elegirDepartamento('02');
      expect(c.state.zonaDesconocida, isFalse);
      c.marcarPunto(_inicio);
      expect(c.state.departamentoCodigo, '07');
      expect(c.state.zonaDesconocida, isFalse);
    });

    test('la lista de municipios es la de la provincia elegida', () {
      c.marcarPunto(_inicio);
      final nombres = c.state.municipiosParaElegir.map((m) => m.nombre);
      expect(nombres, contains('San Julián'));
      expect(nombres, isNot(contains('Montero')));
    });
  });

  group('Zona del punto con lecturas tardías o fallidas', () {
    test(
      'el índice llega después de mover el punto: manda el último',
      () async {
        final indice = await BuscadorLugaresAsset.compartido.indice();
        final pendiente = Completer<IndiceLugares>();
        final c = _formulario(lugares: () => pendiente.future);
        addTearDown(c.close);
        final lectura = c.cargarLugares();
        await c.cargarUbicaciones();
        c
          ..marcarPunto(_inicio)
          ..marcarPunto(_cochabamba);
        expect(c.state.departamentoCodigo, isNull, reason: 'aún sin zona');
        pendiente.complete(indice);
        await lectura;
        expect(c.state.departamentoCodigo, '03');
      },
    );

    test(
      'lo elegido a mano antes de que llegue el índice se respeta',
      () async {
        final indice = await BuscadorLugaresAsset.compartido.indice();
        final pendiente = Completer<IndiceLugares>();
        final c = _formulario(lugares: () => pendiente.future);
        addTearDown(c.close);
        final lectura = c.cargarLugares();
        await c.cargarUbicaciones();
        c
          ..marcarPunto(_inicio)
          ..elegirDepartamento('02');
        pendiente.complete(indice);
        await lectura;
        expect(c.state.departamentoCodigo, '02');
      },
    );

    test('sin red no queda la zona anterior; al volver la señal se '
        'completa con el punto vigente', () async {
      var conRed = false;
      final c = _formulario(
        lugares: BuscadorLugaresAsset.compartido.indice,
        ubicaciones: () async =>
            conRed ? CatalogoUbicaciones.demo : throw const SinConexion(),
        editar: _guardada(),
      );
      addTearDown(c.close);
      await c.cargarLugares();
      await c.cargarUbicaciones();
      expect(c.state.completa, isTrue, reason: 'abrir no borra lo guardado');
      c.marcarPunto(_cochabamba);
      expect(c.state.departamentoCodigo, isNull);
      expect(c.state.completa, isFalse, reason: 'no guarda la zona vieja');
      await pumpEventQueue();
      conRed = true;
      // Volver al mapa y avanzar sin mover también reintenta.
      c.marcarPunto(_cochabamba);
      await pumpEventQueue();
      expect(c.state.departamentoCodigo, '03');
    });

    test('si el índice no se pudo leer, avisa y se relee al marcar', () async {
      var falla = true;
      final c = _formulario(
        lugares: () async => falla
            ? throw StateError('sin índice')
            : await BuscadorLugaresAsset.compartido.indice(),
      );
      addTearDown(c.close);
      await c.cargarLugares();
      await c.cargarUbicaciones();
      falla = false;
      c.marcarPunto(_laPaz);
      await pumpEventQueue();
      expect(c.state.departamentoCodigo, '02');
      expect(c.state.municipios, isNotEmpty);
    });
  });

  group('Editar una propiedad', () {
    Future<NuevaPropiedadCubit> abrir(Propiedad p) async {
      final c = _formulario(
        lugares: BuscadorLugaresAsset.compartido.indice,
        editar: p,
      );
      addTearDown(c.close);
      await c.cargarUbicaciones();
      await c.cargarLugares();
      return c;
    }

    test('abrirla y avanzar no cambia la zona guardada', () async {
      final c = await abrir(_guardada());
      c.marcarPunto(_inicio);
      expect(c.state.provinciaCodigo, '0702');
      expect(c.state.municipio, 'Warnes');
    });

    test('mover el punto actualiza la zona guardada', () async {
      final c = await abrir(_guardada());
      c.marcarPunto(_laPaz);
      expect(c.state.departamentoCodigo, '02');
      expect(c.state.municipio, isNot('Warnes'));
    });

    test('una antigua sin códigos conserva su municipio al abrirla', () async {
      final c = await abrir(
        _guardada(lugar: const UbicacionTerreno(municipio: 'Pailón')),
      );
      expect(c.state.municipio, 'Pailón');
      c.marcarPunto(_laPaz);
      expect(c.state.departamentoCodigo, '02');
      expect(c.state.municipio, isNot('Pailón'));
    });
  });

  group('NuevaPropiedadCubit: ubicación', () {
    test('sin departamento y provincia no está completa', () async {
      final c = _formulario();
      addTearDown(c.close);
      await c.cargarUbicaciones();
      _datos(c);
      expect(c.state.departamentoCodigo, '07', reason: 'por defecto');
      expect(c.state.completa, isFalse, reason: 'falta la provincia');
      c.elegirProvincia('0711');
      expect(c.state.completa, isTrue);
    });

    test('el catálogo trae los 9 departamentos y la provincia sale del '
        'departamento elegido', () async {
      final c = _formulario();
      addTearDown(c.close);
      await c.cargarUbicaciones();
      expect(c.state.cargaUbicaciones, CargaUbicaciones.lista);
      expect(c.state.catalogo.departamentos, hasLength(9));
      final santacruz = c.state.catalogo.provinciasDe('07');
      expect(santacruz.keys, everyElement(startsWith('07')));
      expect(santacruz['0711'], 'Ñuflo de Chávez');
      expect(santacruz, isNot(contains('0201')));
    });

    test(
      'cambiar de departamento limpia la provincia; repetir el mismo no',
      () async {
        final c = _formulario();
        addTearDown(c.close);
        await c.cargarUbicaciones();
        c
          ..elegirDepartamento('07')
          ..elegirProvincia('0711')
          ..elegirDepartamento('07');
        expect(c.state.provinciaCodigo, '0711');
        c.elegirDepartamento('02');
        expect(c.state.departamentoCodigo, '02');
        expect(c.state.provinciaCodigo, isNull);
      },
    );

    test('lo que se envía lleva códigos y textos, y la etiqueta del '
        'catálogo', () async {
      PropiedadNueva? enviada;
      final c = _formulario(
        guardar: (n) async {
          enviada = n;
          return Propiedad(lote: n.lote);
        },
      );
      addTearDown(c.close);
      await c.cargarUbicaciones();
      _datos(c);
      c
        ..elegirDepartamento('07')
        ..elegirProvincia('0711')
        ..elegirMunicipio(
          const Lugar(
            nombre: 'Cuatro Cañadas',
            departamento: 'Santa Cruz',
            provincia: 'Ñuflo de Chávez',
            tipo: TipoLugar.municipio,
            punto: _inicio,
          ),
        );
      await c.enviar();
      final lugar = enviada!.lote.lugar;
      expect(lugar.departamentoCodigo, '07');
      expect(lugar.provinciaCodigo, '0711');
      expect(lugar.municipio, 'Cuatro Cañadas');
      expect(
        enviada!.lote.ubicacion,
        'Cuatro Cañadas · Ñuflo de Chávez, Santa Cruz',
      );
    });

    test('al editar precarga la ubicación del terreno', () {
      final lote = Lote(
        id: '5',
        nombre: 'Soya Norte',
        ubicacion: 'x',
        cultivo: 'Soya',
        hectareas: _ha,
        poligono: const [_inicio],
        lugar: const UbicacionTerreno(
          departamentoCodigo: '07',
          provinciaCodigo: '0702',
          municipio: 'Warnes',
        ),
      );
      final c = _formulario(editar: Propiedad(lote: lote));
      addTearDown(c.close);
      expect(c.state.departamentoCodigo, '07');
      expect(c.state.provinciaCodigo, '0702');
      expect(c.state.municipio, 'Warnes');
      expect(c.state.completa, isTrue);
    });

    test('un terreno viejo sin ubicación pide completarla al editar', () {
      final sin = _formulario(
        editar: Propiedad(
          lote: Lote(
            id: '9',
            nombre: 'Viejo',
            ubicacion: 'Ubicación sin indicar',
            cultivo: 'Soya',
            hectareas: _ha,
            poligono: const [_inicio],
          ),
        ),
      );
      addTearDown(sin.close);
      expect(sin.state.completa, isFalse);
    });

    test(
      'catálogo vacío o que falla deja el estado de error y se reintenta',
      () async {
        var intento = 0;
        final c = _formulario(
          ubicaciones: () async {
            intento++;
            if (intento == 1) return CatalogoUbicaciones.vacio;
            if (intento == 2) throw const SinConexion();
            return CatalogoUbicaciones.demo;
          },
        );
        addTearDown(c.close);
        expect(c.state.cargaUbicaciones, CargaUbicaciones.cargando);
        await c.cargarUbicaciones();
        expect(c.state.cargaUbicaciones, CargaUbicaciones.error);
        await c.cargarUbicaciones();
        expect(c.state.cargaUbicaciones, CargaUbicaciones.error);
        await c.cargarUbicaciones();
        expect(c.state.cargaUbicaciones, CargaUbicaciones.lista);
      },
    );

    test(
      'el 422 de la ubicación queda en su campo y se quita al elegir',
      () async {
        final c = _formulario(
          guardar: (_) async => throw const PropiedadRechazada(
            porCampo: {
              CampoPropiedad.departamento: 'Elige un departamento válido.',
            },
          ),
        );
        addTearDown(c.close);
        await c.cargarUbicaciones();
        _datos(c);
        c
          ..elegirDepartamento('07')
          ..elegirProvincia('0711');
        await c.enviar();
        expect(
          c.state.errores[CampoPropiedad.departamento],
          'Elige un departamento válido.',
        );
        c.elegirDepartamento('02');
        expect(c.state.errores, isEmpty);
      },
    );
  });

  group('Pantalla: ubicación', () {
    testWidgets('sin provincia, guardar la marca y espera a que se elija', (
      tester,
    ) async {
      final repo = PropiedadesControladas();
      await _abrir(tester, repo);
      await _elegirDepartamento(tester, 'La Paz');
      await tester.tap(find.byKey(const ValueKey('propiedad-guardar')));
      await tester.pumpAndSettle();
      expect(find.text('Elige la provincia.'), findsOneWidget);
      expect(repo.guardadas, isEmpty);
    });

    testWidgets('el punto rellena departamento, provincia y municipio', (
      tester,
    ) async {
      await _abrir(tester, PropiedadesControladas());
      for (final (clave, texto) in [
        ('propiedad-departamento', 'Santa Cruz'),
        ('propiedad-provincia', 'Ñuflo de Chávez'),
        ('propiedad-municipio', 'Cuatro Cañadas'),
      ]) {
        expect(_enCampo(clave, texto), findsOneWidget, reason: clave);
      }
    });

    testWidgets('elegir a mano, volver, mover el punto y avanzar actualiza '
        'los tres campos', (tester) async {
      await _abrir(tester, PropiedadesControladas());
      final municipio = find.byKey(const ValueKey('propiedad-municipio'));
      await tester.ensureVisible(municipio);
      await tester.tap(municipio);
      await tester.pumpAndSettle();
      await tester.tap(find.text('San Julián').last);
      await tester.pumpAndSettle();
      expect(_enCampo('propiedad-municipio', 'San Julián'), findsOneWidget);

      // Ir al mapa y volver sin moverlo respeta lo elegido.
      await _cambiarPunto(tester, _inicio);
      expect(_enCampo('propiedad-municipio', 'San Julián'), findsOneWidget);

      await _cambiarPunto(tester, _cochabamba);
      expect(_enCampo('propiedad-departamento', 'Cochabamba'), findsOneWidget);
      expect(_enCampo('propiedad-provincia', 'Ñuflo de Chávez'), findsNothing);
      expect(_enCampo('propiedad-municipio', 'San Julián'), findsNothing);
      expect(find.text('Usar la ubicación del mapa'), findsNothing);
    });

    testWidgets('un punto fuera de las zonas conocidas lo avisa', (
      tester,
    ) async {
      await _abrir(tester, PropiedadesControladas());
      await _cambiarPunto(tester, _oceano);
      expect(_enCampo('propiedad-departamento', 'Santa Cruz'), findsNothing);
      await tester.scrollUntilVisible(
        find.byKey(const ValueKey('propiedad-zona-desconocida')),
        150,
        scrollable: find.byType(Scrollable).first,
      );
      expect(
        find.textContaining('No reconocimos la zona de este punto'),
        findsOneWidget,
      );
    });

    testWidgets('sin zona conocida, guardar dice qué falta y se completa a '
        'mano', (tester) async {
      final repo = PropiedadesControladas();
      await _abrir(tester, repo);
      await tester.enterText(_texto('propiedad-nombre'), 'El Palmar');
      await tester.enterText(_texto('propiedad-hectareas'), '420');
      await tester.pumpAndSettle();
      await _cambiarPunto(tester, _oceano);
      await tester.tap(find.byKey(const ValueKey('propiedad-guardar')));
      await tester.pumpAndSettle();
      expect(repo.guardadas, isEmpty);
      expect(find.text('Elige el departamento.'), findsOneWidget);
      await elegirUbicacionPropiedad(tester);
      await tester.tap(find.byKey(const ValueKey('propiedad-guardar')));
      await tester.pumpAndSettle();
      final lote = repo.guardadas.single.lote;
      expect(lote.lugar.departamentoCodigo, '07');
      expect(lote.lugar.provinciaCodigo, '0711');
      expect(lote.poligono, [_oceano]);
    });

    testWidgets('la hoja de provincias solo trae las del departamento y '
        'cambiar de departamento la limpia', (tester) async {
      final repo = PropiedadesControladas();
      await _abrir(tester, repo);
      await tester.ensureVisible(
        find.byKey(const ValueKey('propiedad-provincia')),
      );
      await tester.tap(find.byKey(const ValueKey('propiedad-provincia')));
      await tester.pumpAndSettle();
      expect(find.text('Andrés Ibáñez'), findsOneWidget);
      expect(find.text('Murillo'), findsNothing);
      await tester.tap(find.text('Ñuflo de Chávez').last);
      await tester.pumpAndSettle();
      expect(
        find.descendant(
          of: find.byKey(const ValueKey('propiedad-provincia')),
          matching: find.text('Ñuflo de Chávez'),
        ),
        findsOneWidget,
      );
      await _elegirDepartamento(tester, 'La Paz');
      expect(
        find.descendant(
          of: find.byKey(const ValueKey('propiedad-provincia')),
          matching: find.text('Ñuflo de Chávez'),
        ),
        findsNothing,
      );
      expect(find.text('Elige'), findsWidgets);
    });

    testWidgets('guarda con departamento, provincia y municipio', (
      tester,
    ) async {
      final repo = PropiedadesControladas();
      await _abrir(tester, repo);
      await tester.enterText(_texto('propiedad-nombre'), 'El Palmar');
      await tester.enterText(_texto('propiedad-hectareas'), '420');
      await tester.pumpAndSettle();
      await tester.ensureVisible(
        find.byKey(const ValueKey('propiedad-guardar')),
      );
      await tester.tap(find.byKey(const ValueKey('propiedad-guardar')));
      await tester.pumpAndSettle();
      final lugar = repo.guardadas.single.lote.lugar;
      expect(lugar.departamentoCodigo, '07');
      expect(lugar.provinciaCodigo, '0711');
      expect(lugar.municipio, 'Cuatro Cañadas');
    });

    testWidgets('al editar muestra la ubicación que trae el terreno', (
      tester,
    ) async {
      final repo = PropiedadesControladas();
      final p = await repo.propiedad('lote-soya-norte');
      await _abrir(tester, repo, editar: p);
      expect(
        find.descendant(
          of: find.byKey(const ValueKey('propiedad-departamento')),
          matching: find.text('Santa Cruz'),
        ),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: find.byKey(const ValueKey('propiedad-provincia')),
          matching: find.text('Ñuflo de Chávez'),
        ),
        findsOneWidget,
      );
      expect(_enCampo('propiedad-municipio', 'Cuatro Cañadas'), findsOneWidget);
    });

    testWidgets('el catálogo cargando muestra el indicador', (tester) async {
      final repo = PropiedadesControladas()
        ..catalogoPendiente = Completer<CatalogoUbicaciones>();
      prepararPantallaPropiedades(tester, tamano: const Size(412, 915));
      await tester.pumpWidget(
        envolverPropiedades(
          repositorio: repo,
          conScaffold: false,
          child: const NuevaPropiedadPantalla(),
        ),
      );
      await tester.pump();
      await marcarPuntoPropiedad(tester);
      await tester.tap(
        find.byKey(const ValueKey('nueva-propiedad-usar-punto')),
      );
      await tester.pump(const Duration(milliseconds: 400));
      await tester.dragUntilVisible(
        find.byKey(const ValueKey('propiedad-ubicacion-cargando')),
        find.byType(ListView),
        const Offset(0, -100),
      );
      expect(
        find.byKey(const ValueKey('propiedad-ubicacion-cargando')),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey('propiedad-departamento')),
        findsNothing,
      );
    });

    testWidgets('el catálogo caído avisa, deja reintentar y no guarda sin '
        'ubicación', (tester) async {
      final repo = PropiedadesControladas()
        ..catalogo = CatalogoUbicaciones.vacio;
      await _abrir(tester, repo);
      expect(
        find.byKey(const ValueKey('propiedad-ubicacion-error')),
        findsOneWidget,
      );
      expect(
        find.textContaining('No pudimos cargar los departamentos'),
        findsOne,
      );
      await tester.enterText(_texto('propiedad-nombre'), 'El Palmar');
      await tester.enterText(_texto('propiedad-hectareas'), '420');
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('propiedad-guardar')));
      await tester.pumpAndSettle();
      expect(repo.guardadas, isEmpty);
      // Vuelve la señal: «Reintentar» trae los selectores.
      repo.catalogo = CatalogoUbicaciones.demo;
      final lecturas = repo.lecturasCatalogo;
      await tester.tap(
        find.byKey(const ValueKey('propiedad-ubicacion-reintentar')),
      );
      await tester.pumpAndSettle();
      expect(repo.lecturasCatalogo, lecturas + 1);
      expect(find.byKey(const ValueKey('propiedad-departamento')), findsOne);
    });

    testWidgets('el 422 de provincia sale junto a su campo', (tester) async {
      final repo = PropiedadesControladas()
        ..falloGuardar = const PropiedadRechazada(
          porCampo: {
            CampoPropiedad.provincia: 'La provincia no es del departamento.',
          },
        );
      await _abrir(tester, repo);
      await tester.enterText(_texto('propiedad-nombre'), 'El Palmar');
      await tester.enterText(_texto('propiedad-hectareas'), '420');
      await tester.pumpAndSettle();
      await tester.ensureVisible(
        find.byKey(const ValueKey('propiedad-guardar')),
      );
      await tester.tap(find.byKey(const ValueKey('propiedad-guardar')));
      await tester.pumpAndSettle();
      expect(find.text('La provincia no es del departamento.'), findsOneWidget);
    });
  });
}

final _ha = Decimal.fromInt(100);
