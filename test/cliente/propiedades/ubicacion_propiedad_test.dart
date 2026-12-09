// Ubicación de la propiedad: departamento y provincia obligatorios, municipio
// libre. Cubit, pantalla (nueva y edición), catálogo caído y
// rechazo `422`.

import 'dart:async';

import 'package:agroya/cliente/cultivos/domain/cultivo_sugerido.dart';
import 'package:agroya/cliente/propiedades/domain/propiedad.dart';
import 'package:agroya/cliente/propiedades/presentation/nueva_propiedad_cubit.dart';
import 'package:agroya/cliente/solicitar/domain/solicitud_repositorio.dart';
import 'package:agroya/cliente/solicitar/presentation/nueva_propiedad_pantalla.dart';
import 'package:agroya/nucleo/marketplace/dominio/dominio.dart';
import 'package:agroya/nucleo/ubicacion/domain/catalogo_ubicaciones.dart';
import 'package:decimal/decimal.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'ayudas_propiedades.dart';

const _inicio = GeoPunto(-17.2, -62.65);

NuevaPropiedadCubit _formulario({
  Future<CatalogoUbicaciones> Function()? ubicaciones,
  Future<Propiedad> Function(PropiedadNueva)? guardar,
  Propiedad? editar,
}) => NuevaPropiedadCubit(
  cultivos: () async => const [CultivoSugerido('Soya')],
  ubicaciones: ubicaciones ?? () async => CatalogoUbicaciones.demo,
  inicial: _inicio,
  ubicacionMarcada: 'Ubicación marcada',
  guardar: guardar,
  editar: editar,
  reloj: relojFijo,
);

void _datos(NuevaPropiedadCubit c) => c
  ..cambiarNombre('El Palmar')
  ..cambiarHectareas('420')
  ..elegirCultivo('Soya');

Finder _texto(String clave) => find.descendant(
  of: find.byKey(ValueKey(clave)),
  matching: find.byType(TextField),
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

Future<void> _elegirDepartamento(WidgetTester tester, String nombre) async {
  final campo = find.byKey(const ValueKey('propiedad-departamento'));
  await tester.ensureVisible(campo);
  await tester.tap(campo);
  await tester.pumpAndSettle();
  await tester.tap(find.text(nombre).last);
  await tester.pumpAndSettle();
}

// Se toca la caja del selector y no su centro: con el rótulo largo la etiqueta
// ocupa dos líneas y el centro del campo cae sobre ella.
final _selectorCultivo = find.descendant(
  of: find.byKey(const ValueKey('propiedad-cultivo')),
  matching: find.byType(InkWell),
);

void main() {
  group('NuevaPropiedadCubit: ubicación', () {
    test('sin departamento y provincia no está completa', () async {
      final c = _formulario();
      addTearDown(c.close);
      await c.cargarUbicaciones();
      _datos(c);
      expect(c.state.completa, isFalse);
      c.elegirDepartamento('07');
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
        ..cambiarMunicipio(' Cuatro Cañadas ');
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
    testWidgets('sin elegir, guardar marca departamento y luego provincia', (
      tester,
    ) async {
      final repo = PropiedadesControladas();
      await _abrir(tester, repo);
      expect(find.text('Departamento'), findsOneWidget);
      expect(find.text('Provincia'), findsOneWidget);
      // La provincia espera al departamento.
      expect(find.text('Elige primero el departamento'), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('propiedad-guardar')));
      await tester.pumpAndSettle();
      expect(find.text('Elige el departamento.'), findsOneWidget);
      expect(repo.guardadas, isEmpty);
      await _elegirDepartamento(tester, 'Santa Cruz');
      expect(find.text('Elige el departamento.'), findsNothing);
      await tester.tap(find.byKey(const ValueKey('propiedad-guardar')));
      await tester.pumpAndSettle();
      expect(find.text('Elige la provincia.'), findsOneWidget);
    });

    testWidgets('la hoja de provincias solo trae las del departamento y '
        'cambiar de departamento la limpia', (tester) async {
      final repo = PropiedadesControladas();
      await _abrir(tester, repo);
      await _elegirDepartamento(tester, 'Santa Cruz');
      await tester.tap(find.byKey(const ValueKey('propiedad-provincia')));
      await tester.pumpAndSettle();
      expect(find.text('Ñuflo de Chávez'), findsOneWidget);
      expect(find.text('Murillo'), findsNothing);
      await tester.tap(find.text('Ñuflo de Chávez'));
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
      await tester.tap(_selectorCultivo);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Soya').last);
      await tester.pumpAndSettle();
      await elegirUbicacionPropiedad(tester);
      await tester.ensureVisible(_texto('propiedad-municipio'));
      await tester.enterText(_texto('propiedad-municipio'), 'Cuatro Cañadas');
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
      expect(
        tester
            .widget<TextField>(_texto('propiedad-municipio'))
            .controller!
            .text,
        'Cuatro Cañadas',
      );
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
      await tester.tap(_selectorCultivo);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Soya').last);
      await tester.pumpAndSettle();
      await elegirUbicacionPropiedad(tester);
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
