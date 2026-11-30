import 'package:agrocom_field/cliente/propiedades/domain/propiedad.dart';
import 'package:agrocom_field/cliente/propiedades/presentation/nueva_propiedad_cubit.dart';
import 'package:agrocom_field/cliente/propiedades/presentation/propiedades_cubit.dart';
import 'package:agrocom_field/cliente/solicitar/domain/solicitud_repositorio.dart';
import 'package:agrocom_field/nucleo/marketplace/dominio/dominio.dart';
import 'package:decimal/decimal.dart';
import 'package:flutter_test/flutter_test.dart';

import 'ayudas_propiedades.dart';

const _inicio = GeoPunto(-17.2, -62.65);

NuevaPropiedadCubit _formulario({
  Future<Propiedad> Function(PropiedadNueva)? guardar,
  List<String> cultivos = const ['Soya', 'Maíz'],
}) => NuevaPropiedadCubit(
  cultivos: () async => cultivos,
  inicial: _inicio,
  zonaMarcada: 'Ubicación marcada',
  guardar: guardar,
  reloj: relojFijo,
);

void _completar(NuevaPropiedadCubit c) => c
  ..cambiarNombre('El Palmar')
  ..cambiarHectareas('420,5')
  ..elegirCultivo('Soya');

void main() {
  group('PropiedadesCubit', () {
    test('carga las propiedades y suma las hectáreas con Decimal', () async {
      final repo = PropiedadesControladas();
      final cubit = PropiedadesCubit(repo);
      addTearDown(cubit.close);
      await cubit.cargar();
      final s = cubit.state as PropiedadesListas;
      expect(s.propiedades, hasLength(7));
      expect(s.hectareasTotales, Decimal.parse('774'));
      expect(s.vista, VistaPropiedades.lista);
      final trigo = s.propiedades.firstWhere((p) => p.id == 'lote-trigo');
      expect(trigo.terreno, TipoTerreno.muchosObstaculos);
      final soya = s.propiedades.firstWhere((p) => p.id == 'lote-soya-norte');
      expect(soya.terreno, TipoTerreno.algunosObstaculos);
    });

    test('sin red queda en falla sin conexión; otro error, en falla', () async {
      final repo = PropiedadesControladas()..falloCarga = const SinConexion();
      final cubit = PropiedadesCubit(repo);
      addTearDown(cubit.close);
      await cubit.cargar();
      expect(
        cubit.state,
        isA<PropiedadesFallidas>().having((e) => e.sinConexion, 'red', true),
      );
      repo.falloCarga = Exception('500');
      await cubit.cargar();
      expect(
        cubit.state,
        isA<PropiedadesFallidas>().having((e) => e.sinConexion, 'red', false),
      );
    });

    test('alterna lista y mapa y resalta una propiedad', () async {
      final cubit = PropiedadesCubit(PropiedadesControladas());
      addTearDown(cubit.close);
      await cubit.cargar();
      cubit.cambiarVista(VistaPropiedades.mapa);
      expect((cubit.state as PropiedadesListas).vista, VistaPropiedades.mapa);
      cubit
        ..cambiarVista(VistaPropiedades.lista)
        ..verEnMapa('lote-trigo');
      final s = cubit.state as PropiedadesListas;
      expect(s.vista, VistaPropiedades.mapa);
      expect(s.elegida?.nombre, 'Trigo Okinawa');
    });

    test('seleccionar resalta sin cambiar de vista', () async {
      final cubit = PropiedadesCubit(PropiedadesControladas());
      addTearDown(cubit.close);
      await cubit.cargar();
      cubit.seleccionar('lote-trigo');
      final s = cubit.state as PropiedadesListas;
      expect(s.vista, VistaPropiedades.lista);
      expect(s.elegida?.nombre, 'Trigo Okinawa');
    });

    test('actualizar conserva la vista elegida', () async {
      final cubit = PropiedadesCubit(PropiedadesControladas());
      addTearDown(cubit.close);
      await cubit.cargar();
      cubit.verEnMapa('lote-trigo');
      await cubit.actualizar();
      final s = cubit.state as PropiedadesListas;
      expect(s.vista, VistaPropiedades.mapa);
      expect(s.seleccionada, 'lote-trigo');
    });

    test('la propiedad agregada entra ordenada y resaltada', () async {
      final repo = PropiedadesControladas()..fijas = const [];
      final cubit = PropiedadesCubit(repo);
      addTearDown(cubit.close);
      await cubit.cargar();
      final nueva = Propiedad(
        lote: Lote(
          id: '9',
          nombre: 'Aroma',
          zona: '',
          cultivo: 'Soya',
          hectareas: Decimal.parse('12'),
          poligono: const [_inicio],
        ),
      );
      cubit.agregada(nueva);
      final s = cubit.state as PropiedadesListas;
      expect(s.propiedades.single.id, '9');
      expect(s.seleccionada, '9');
    });
  });

  group('NuevaPropiedadCubit', () {
    test('carga los cultivos y pide nombre, hectáreas y cultivo', () async {
      final c = _formulario();
      addTearDown(c.close);
      await c.cargarCultivos();
      expect(c.state.cultivos, ['Soya', 'Maíz']);
      expect(c.state.completa, isFalse);
      c
        ..cambiarNombre('El Palmar')
        ..cambiarHectareas('420');
      expect(c.state.completa, isFalse, reason: 'falta el cultivo');
      c.elegirCultivo('Soya');
      expect(c.state.completa, isTrue);
    });

    test('sin lista de cultivos el cultivo no se pide', () async {
      final c = _formulario(cultivos: const []);
      addTearDown(c.close);
      await c.cargarCultivos();
      c
        ..cambiarNombre('El Palmar')
        ..cambiarHectareas('420');
      expect(c.state.completa, isTrue);
    });

    test('hectáreas y distancia: solo se lee el número', () {
      final c = _formulario();
      addTearDown(c.close);
      c.cambiarHectareas('0');
      expect(c.state.hectareasInvalidas, isTrue);
      c.cambiarHectareas('85,5');
      expect(c.state.hectareasValidas, Decimal.parse('85.5'));
      c.cambiarDistancia('7,');
      expect(c.state.distanciaInvalida, isTrue);
      c.cambiarDistancia('7,5');
      expect(c.state.distanciaInvalida, isFalse);
    });

    test('sin guardar, arma la propiedad con el punto del mapa', () async {
      final c = _formulario();
      addTearDown(c.close);
      await c.cargarCultivos();
      _completar(c);
      c
        ..moverMapa(const GeoPunto(-17.3, -62.7))
        ..elegirTerreno(TipoTerreno.muchosObstaculos)
        ..cambiarDistancia('12')
        ..cambiarAccesos('  Tranca norte ');
      await c.enviar();
      final r = c.state.resultado!;
      expect(r.lote.nombre, 'El Palmar');
      expect(r.lote.hectareas, Decimal.parse('420.5'));
      expect(r.lote.cultivo, 'Soya');
      expect(r.lote.poligono, [const GeoPunto(-17.3, -62.7)]);
      expect(r.tipoTerreno, TipoTerreno.muchosObstaculos);
      expect(r.distanciaKm, Decimal.fromInt(12));
      expect(r.accesos, 'Tranca norte');
    });

    test('con guardar, devuelve la propiedad del servidor', () async {
      final repo = PropiedadesControladas();
      final c = _formulario(guardar: repo.guardar);
      addTearDown(c.close);
      await c.cargarCultivos();
      _completar(c);
      await c.enviar();
      expect(repo.guardadas, hasLength(1));
      expect(c.state.resultado!.lote.id, startsWith('propiedad-demo-'));
      expect(c.state.enviando, isFalse);
    });

    test('sin red avisa y conserva lo escrito', () async {
      final repo = PropiedadesControladas()..falloGuardar = const SinConexion();
      final c = _formulario(guardar: repo.guardar);
      addTearDown(c.close);
      await c.cargarCultivos();
      _completar(c);
      await c.enviar();
      expect(c.state.aviso, isA<SinRedNuevaPropiedad>());
      expect(c.state.resultado, isNull);
      expect(c.state.nombre, 'El Palmar');
    });

    test('el reintento viaja con la misma clave de idempotencia', () async {
      final repo = PropiedadesControladas()..falloGuardar = const SinConexion();
      final c = _formulario(guardar: repo.guardar);
      addTearDown(c.close);
      await c.cargarCultivos();
      _completar(c);
      await c.enviar();
      repo.falloGuardar = null;
      await c.enviar();
      final claves = repo.guardadas.map((n) => n.claveIdempotencia).toSet();
      expect(claves, hasLength(1));
      expect(claves.single, c.claveIdempotencia);
      expect(c.state.resultado, isNotNull);
    });

    test('el 422 por campo va al campo y se limpia al corregirlo', () async {
      final repo = PropiedadesControladas()
        ..falloGuardar = const PropiedadRechazada(
          porCampo: {
            CampoPropiedad.nombre: 'Ya tienes un terreno con ese nombre.',
          },
        );
      final c = _formulario(guardar: repo.guardar);
      addTearDown(c.close);
      await c.cargarCultivos();
      _completar(c);
      await c.enviar();
      expect(
        c.state.errores[CampoPropiedad.nombre],
        'Ya tienes un terreno con ese nombre.',
      );
      expect(c.state.aviso, isNull);
      c.cambiarNombre('El Palmar 2');
      expect(c.state.errores, isEmpty);
    });

    test('un rechazo general muestra el mensaje del servidor', () async {
      final repo = PropiedadesControladas()
        ..falloGuardar = const OperacionRechazada('Tu cuenta está suspendida.');
      final c = _formulario(guardar: repo.guardar);
      addTearDown(c.close);
      await c.cargarCultivos();
      _completar(c);
      await c.enviar();
      expect(
        c.state.aviso,
        isA<RechazoNuevaPropiedad>().having(
          (a) => a.mensaje,
          'mensaje',
          'Tu cuenta está suspendida.',
        ),
      );
    });
  });
}
