// Publicar solicitud y agregar propiedad con los campos propios del
// contrato (terreno con `Point`, limpieza y `uuid_cliente`;
// solicitud con tipo de insumo, productos, aplicaciones y urgencia;
// catálogo de productos; resumen de calificaciones del cliente), contra los
// ejemplos de `agroya-web` (`docs/api/ejemplos/`, rama
// `feature/cliente-publicar-propiedades`), copiados en
// `test/fixtures/api_cliente/`.

import 'dart:convert';
import 'dart:io';

import 'package:agroya/cliente/calificar/data/calificacion_red.dart';
import 'package:agroya/cliente/propiedades/data/propiedades_red.dart';
import 'package:agroya/cliente/propiedades/domain/propiedad.dart';
import 'package:agroya/cliente/red/mapeo_catalogo.dart';
import 'package:agroya/cliente/red/mapeo_solicitud.dart';
import 'package:agroya/cliente/solicitar/data/solicitud_red.dart';
import 'package:agroya/cliente/solicitar/domain/solicitud_repositorio.dart';
import 'package:agroya/nucleo/marketplace/dominio/dominio.dart';
import 'package:decimal/decimal.dart';
import 'package:flutter_test/flutter_test.dart';

import 'dobles_red.dart';

Map<String, dynamic> _ejemplo(String nombre) =>
    jsonDecode(
          File('test/fixtures/api_cliente/$nombre.json').readAsStringSync(),
        )
        as Map<String, dynamic>;

Map<String, dynamic> _peticion(String nombre) => Map<String, dynamic>.from(
  (_ejemplo(nombre)['peticion'] as Map)['cuerpo'] as Map,
);

Map<String, dynamic> _respuesta(String nombre) => Map<String, dynamic>.from(
  (_ejemplo(nombre)['respuesta'] as Map)['cuerpo'] as Map,
);

int _estado(String nombre) =>
    (_ejemplo(nombre)['respuesta'] as Map)['estado'] as int;

/// La propiedad del ejemplo `terrenos-crear-punto`, tal como la arma el
/// formulario.
PropiedadNueva _laCanada({String? clave}) => PropiedadNueva(
  lote: Lote(
    id: 'lote-local',
    nombre: 'Propiedad La Cañada',
    ubicacion: 'Ubicación marcada',
    cultivo: 'Maíz',
    hectareas: Decimal.parse('45.0000'),
    poligono: const [GeoPunto(-17.3312, -63.1821)],
    lugar: const UbicacionTerreno(
      departamentoCodigo: '07',
      provinciaCodigo: '0702',
    ),
  ),
  claveIdempotencia: clave,
);

void main() {
  group('MapeoCatalogo', () {
    test('disposición de los lotes usa los códigos del contrato', () {
      expect(DisposicionLotes.values.map(MapeoCatalogo.disposicionLotes), [
        'continuos',
        'separados',
        'distantes',
      ]);
      for (final d in DisposicionLotes.values) {
        expect(
          MapeoCatalogo.disposicionLotesDe(MapeoCatalogo.disposicionLotes(d)),
          d,
        );
      }
      expect(MapeoCatalogo.disposicionLotesDe('otro'), isNull);
      expect(MapeoCatalogo.disposicionLotesDe(null), isNull);
    });

    test('limpieza, tipo de insumo y motivo usan los códigos del '
        'contrato', () {
      expect(TipoTerreno.values.map(MapeoCatalogo.limpieza), [
        'limpio',
        'algunos_obstaculos',
        'muchos_obstaculos',
      ]);
      for (final t in TipoTerreno.values) {
        expect(MapeoCatalogo.limpiezaDe(MapeoCatalogo.limpieza(t)), t);
      }
      expect(MapeoCatalogo.limpiezaDe('otro'), isNull);
      expect(MapeoCatalogo.limpiezaDe(null), isNull);
      expect(MapeoCatalogo.tipoInsumo(TipoProducto.solido), 'solido');
      expect(MapeoCatalogo.tipoProductoDe('liquido'), TipoProducto.liquido);
      final catalogo = _respuesta('catalogos-urgencia');
      final motivos = [
        for (final m in catalogo['motivos'] as List) (m as Map)['codigo'],
      ];
      expect(MotivoUrgencia.values.map(MapeoCatalogo.motivoUrgencia), motivos);
    });

    test('el catálogo empaquetado es el mismo que publica el servidor', () {
      final leido = CatalogoProductosApi.leer(
        _respuesta('catalogos-productos'),
      )!;
      expect(leido.codigos, CatalogoProductosApi.empaquetado.codigos);
      expect(leido.nombres, CatalogoProductos.porTipo);
    });

    test('separa los productos marcados en códigos y texto libre', () {
      final c = CatalogoProductosApi.empaquetado;
      final r = c.separar(
        'Herbicida, Coadyuvante, Glifosato 480 SL',
        TipoProducto.liquido,
      );
      expect(r.codigos, ['herbicida', 'coadyuvante']);
      expect(r.otros, ['Glifosato 480 SL']);
      expect(
        c.separar('Semilla de pasto', TipoProducto.liquido).codigos,
        isEmpty,
        reason: 'la semilla de pasto es solo sólida',
      );
    });
  });

  group('MapeoSolicitud con Point', () {
    test('lee el punto y centra el contorno de reserva en él', () {
      final terreno = (_respuesta('terrenos-crear-punto')['terreno'] as Map)
          .cast<String, dynamic>();
      expect(
        MapeoSolicitud.punto(terreno['geometria']),
        const GeoPunto(-17.3312, -63.1821),
      );
      final lote = MapeoSolicitud.lote(terreno);
      expect(lote.centro.latitud, closeTo(-17.3312, 1e-9));
      expect(lote.centro.longitud, closeTo(-63.1821, 1e-9));
      expect(MapeoSolicitud.punto({'type': 'Polygon'}), isNull);
      expect(MapeoSolicitud.punto(null), isNull);
    });

    test('el cuerpo del terreno nuevo es el del ejemplo del contrato', () {
      final esperado = _peticion('terrenos-crear-punto');
      final cuerpo = MapeoSolicitud.terrenoNuevo(
        uuidCliente: esperado['uuid_cliente'] as String,
        lote: _laCanada().lote,
      );
      for (final campo in [
        'uuid_cliente',
        'nombre',
        'geometria',
        'departamento_codigo',
        'provincia_codigo',
      ]) {
        expect(cuerpo[campo], esperado[campo], reason: campo);
      }
      // El cultivo y los obstáculos son de la solicitud: no viajan, así una
      // propiedad antigua conserva los suyos al corregirla (ADR 0062).
      expect(cuerpo.containsKey('cultivo'), isFalse);
      expect(cuerpo.containsKey('limpieza'), isFalse);
      // El municipio viaja siempre (vacío, como `null`); no hay comunidad.
      expect(cuerpo.containsKey('municipio'), isTrue);
      expect(cuerpo['municipio'], isNull);
      expect(cuerpo.containsKey('comunidad'), isFalse);
      expect(
        Decimal.parse(cuerpo['hectareas'] as String),
        Decimal.parse(esperado['hectareas'] as String),
      );
      expect(cuerpo.containsKey('referencias_acceso'), isFalse);
    });
  });

  group('PropiedadesRed con el contrato', () {
    late EntornoRed red;
    late PropiedadesRed repo;

    setUp(() {
      red = EntornoRed();
      repo = PropiedadesRed(red.api, red.http, red.fuente);
    });

    test('alta y reintento con el mismo uuid devuelven el mismo '
        'terreno', () async {
      expect(_estado('terrenos-crear-punto'), 201);
      expect(_estado('terrenos-crear-reintento'), 200);
      red.servidor.responder(
        'POST',
        '/api/terrenos',
        secuencia: [
          (201, _respuesta('terrenos-crear-punto')),
          (200, _respuesta('terrenos-crear-reintento')),
        ],
      );
      final uuid = _peticion('terrenos-crear-punto')['uuid_cliente'] as String;
      final nueva = _laCanada(clave: uuid);
      final creada = await repo.guardar(nueva);
      final repetida = await repo.guardar(nueva);
      expect(repetida.id, creada.id);
      expect(creada.id, '10');
      expect(creada.lote.limpieza, 'algunos_obstaculos');
      expect(creada.ubicacion, const GeoPunto(-17.3312, -63.1821));
      final enviados = red.servidor.de('POST', '/api/terrenos').toList();
      expect(enviados, hasLength(2));
      for (final p in enviados) {
        expect((p.cuerpo! as Map)['uuid_cliente'], uuid);
      }
    });
  });

  group('PropiedadesRed: ubicación', () {
    late EntornoRed red;
    late PropiedadesRed repo;

    setUp(() {
      red = EntornoRed();
      repo = PropiedadesRed(red.api, red.http, red.fuente);
    });

    PropiedadNueva conTextos() => PropiedadNueva(
      lote: Lote(
        id: '10',
        nombre: 'Propiedad La Cañada',
        ubicacion: 'x',
        cultivo: 'Maíz',
        hectareas: Decimal.parse('45'),
        poligono: const [GeoPunto(-17.3312, -63.1821)],
        lugar: const UbicacionTerreno(
          departamentoCodigo: '07',
          provinciaCodigo: '0702',
          municipio: ' Warnes ',
        ),
      ),
    );

    test('crear y editar envían códigos y municipio, sin comunidad', () async {
      red.servidor
        ..responder(
          'POST',
          '/api/terrenos',
          codigo: 201,
          cuerpo: _respuesta('terrenos-crear-punto'),
        )
        ..responder(
          'PUT',
          '/api/terrenos/10',
          cuerpo: _respuesta('terrenos-crear-punto'),
        );
      await repo.guardar(conTextos());
      await repo.actualizar('10', conTextos());
      final enviados = [
        red.servidor.de('POST', '/api/terrenos').single.cuerpo! as Map,
        red.servidor.de('PUT', '/api/terrenos/10').single.cuerpo! as Map,
      ];
      for (final c in enviados) {
        expect(c['departamento_codigo'], '07');
        expect(c['provincia_codigo'], '0702');
        expect(c['municipio'], 'Warnes');
        expect(c.containsKey('comunidad'), isFalse);
      }
    });

    test(
      'lee la ubicación del terreno con sus nombres del catálogo e ignora la comunidad de un servidor viejo',
      () async {
        red.servidor
          ..responder(
            'GET',
            '/api/terrenos/10',
            cuerpo: {
              'terreno': {
                ...(_respuesta('terrenos-crear-punto')['terreno'] as Map)
                    .cast<String, dynamic>(),
                'municipio': 'Warnes',
                'comunidad': 'Los Álamos',
              },
            },
          )
          ..responder(
            'GET',
            '/api/catalogos/ubicaciones',
            cuerpo: ubicacionesJson,
          );
        final p = await repo.propiedad('10');
        expect(p.lote.lugar.departamentoCodigo, '07');
        expect(p.lote.lugar.provinciaCodigo, '0702');
        expect(p.lote.lugar.municipio, 'Warnes');
        expect(p.lote.ubicacion, 'Warnes · Warnes, Santa Cruz');
      },
    );

    test('el 422 de departamento y provincia va por campo', () async {
      red.servidor.responder(
        'POST',
        '/api/terrenos',
        codigo: 422,
        cuerpo: {
          'message': 'Elige un departamento.',
          'errors': {
            'departamento_codigo': ['Elige un departamento.'],
            'provincia_codigo': ['La provincia no es de ese departamento.'],
          },
        },
      );
      await expectLater(
        repo.guardar(conTextos()),
        throwsA(
          isA<PropiedadRechazada>().having((e) => e.porCampo, 'porCampo', {
            CampoPropiedad.departamento: 'Elige un departamento.',
            CampoPropiedad.provincia: 'La provincia no es de ese departamento.',
          }),
        ),
      );
    });
  });

  group('SolicitudRed con el contrato', () {
    late EntornoRed red;
    late SolicitudRed repo;

    setUp(() {
      red = EntornoRed();
      red.servidor
        ..responder(
          'POST',
          '/api/solicitudes',
          codigo: 201,
          cuerpo: _respuesta('solicitudes-crear'),
        )
        ..responder(
          'POST',
          '/api/solicitudes/18/publicar',
          cuerpo: {
            'solicitud': {
              ...(_respuesta('solicitudes-crear')['solicitud'] as Map),
              'estado': 'abierta',
            },
          },
        )
        ..responder(
          'GET',
          '/api/solicitudes',
          cuerpo: {'solicitudes': [], 'pagina': 1, 'paginas': 1, 'total': 0},
        );
      repo = SolicitudRed(red.http, red.fuente);
    });

    NuevaSolicitud nueva({
      required Lote lote,
      String clave = 'clave-contrato',
      bool urgente = false,
    }) => NuevaSolicitud(
      lote: lote,
      hectareas: Decimal.parse('100'),
      cultivo: 'Soya',
      producto: 'Herbicida, Coadyuvante',
      fechaDeseada: DateTime(2026, 12, 20),
      precioHa: Decimal.parse('125'),
      claveIdempotencia: clave,
      observaciones: 'Entrar por el portón sur.',
      tipoTerreno: TipoTerreno.limpio,
      aplicaciones: 2,
      detalleHectareas: 'Dos lotes juntos',
      urgente: urgente,
      fechaLimite: urgente ? DateTime(2026, 12, 22) : null,
      motivoUrgencia: urgente ? MotivoUrgencia.clima : null,
    );

    final guardado = Lote(
      id: '11',
      nombre: 'Lote Los Álamos',
      ubicacion: 'Warnes',
      cultivo: 'Soya',
      hectareas: Decimal.parse('118.25'),
      poligono: const [GeoPunto(-17.5, -63.1)],
    );

    test(
      'un terreno sin ubicación rechazado al publicar lleva a completarla',
      () async {
        red.servidor.responder(
          'POST',
          '/api/solicitudes/18/publicar',
          codigo: 422,
          cuerpo: {
            'message': 'El terreno no tiene departamento.',
            'errors': {
              'departamento_codigo': ['El terreno no tiene departamento.'],
            },
          },
        );
        await expectLater(
          repo.publicar(nueva(lote: guardado)),
          throwsA(isA<SolicitudTerrenoSinUbicacion>()),
        );
        // Otro 422 (p. ej. el precio) sigue siendo un rechazo común.
        red.servidor.responder(
          'POST',
          '/api/solicitudes/18/publicar',
          codigo: 422,
          cuerpo: {
            'message': 'Falta el precio.',
            'errors': {
              'precio_ha_propuesto': ['Falta el precio.'],
            },
          },
        );
        await expectLater(
          repo.publicar(nueva(lote: guardado, clave: 'otra')),
          throwsA(isA<OperacionRechazada>()),
        );
      },
    );

    test('el borrador lleva los campos del ejemplo del contrato', () async {
      await repo.publicar(nueva(lote: guardado));
      final cuerpo =
          red.servidor.de('POST', '/api/solicitudes').single.cuerpo! as Map;
      final esperado = _peticion('solicitudes-crear');
      for (final campo in [
        'terreno_id',
        'detalle_hectareas',
        'tipo_aplicacion',
        'tipo_insumo',
        'productos',
        'numero_aplicaciones',
        'aporta_producto',
        'ventana_desde',
        'urgente',
        'limpieza',
        'observaciones',
      ]) {
        expect(cuerpo[campo], esperado[campo], reason: campo);
      }
      expect(
        Decimal.parse(cuerpo['precio_ha_propuesto'] as String),
        Decimal.parse(esperado['precio_ha_propuesto'] as String),
      );
      // La ventana de la app es de tres días desde la fecha deseada.
      expect(cuerpo['ventana_hasta'], '2026-12-23');
      // Todos los productos son del catálogo: el texto lo arma el servidor.
      expect(cuerpo.containsKey('producto_indicado'), isFalse);
      expect(cuerpo.containsKey('fecha_limite'), isFalse);
      expect(cuerpo.containsKey('motivo_urgencia'), isFalse);
    });

    test('una urgente lleva la fecha límite y el motivo en sus '
        'campos', () async {
      await repo.publicar(nueva(lote: guardado, urgente: true));
      final cuerpo =
          red.servidor.de('POST', '/api/solicitudes').single.cuerpo! as Map;
      expect(cuerpo['urgente'], isTrue);
      expect(cuerpo['fecha_limite'], '2026-12-22');
      expect(cuerpo['motivo_urgencia'], 'clima');
      expect(cuerpo['ventana_hasta'], '2026-12-22');
      expect(cuerpo['observaciones'], 'Entrar por el portón sur.');
    });

    test('el terreno nuevo reintentado tras perder la red usa el mismo '
        'uuid', () async {
      final marcado = Lote(
        id: 'lote-123',
        nombre: 'Propiedad La Cañada',
        ubicacion: 'Ubicación marcada',
        cultivo: 'Maíz',
        hectareas: Decimal.parse('45'),
        poligono: const [GeoPunto(-17.3312, -63.1821)],
      );
      red.servidor.sinRed = true;
      await expectLater(
        repo.publicar(nueva(lote: marcado)),
        throwsA(isA<SolicitudSinConexion>()),
      );
      red.servidor.sinRed = false;
      // Sin red la petición no llega: el primer intento se simula con una
      // respuesta perdida (el servidor la creó, el dispositivo no lo supo).
      red.servidor.responder(
        'POST',
        '/api/terrenos',
        secuencia: [
          (500, {'message': 'Error.'}),
          (200, _respuesta('terrenos-crear-reintento')),
        ],
      );
      await expectLater(
        repo.publicar(nueva(lote: marcado)),
        throwsA(isA<OperacionRechazada>()),
      );
      await repo.publicar(nueva(lote: marcado));
      final uuids = red.servidor
          .de('POST', '/api/terrenos')
          .map((p) => (p.cuerpo! as Map)['uuid_cliente'])
          .toSet();
      expect(uuids, hasLength(1));
      final solicitud =
          red.servidor.de('POST', '/api/solicitudes').single.cuerpo! as Map;
      expect(solicitud['terreno_id'], 10);
    });

    test('lee el catálogo de productos del servidor y, sin él, usa el '
        'empaquetado', () async {
      expect(await repo.productosSugeridos(), CatalogoProductos.porTipo);
      red.servidor.responder(
        'GET',
        '/api/catalogos/productos',
        cuerpo: {
          'tipos_insumo': [
            {
              'codigo': 'liquido',
              'nombre': 'Líquido',
              'productos': [
                {'codigo': 'herbicida', 'nombre': 'Herbicida total'},
              ],
            },
          ],
        },
      );
      final leidos = await repo.productosSugeridos();
      expect(leidos, {
        TipoProducto.liquido: ['Herbicida total'],
      });
      // El nombre que mandó el servidor se traduce a su código al publicar.
      await repo.publicar(
        NuevaSolicitud(
          tipoTerreno: TipoTerreno.limpio,
          lote: guardado,
          hectareas: Decimal.parse('10'),
          cultivo: 'Soya',
          producto: 'Herbicida total',
          fechaDeseada: DateTime(2026, 12, 20),
          precioHa: Decimal.parse('100'),
          claveIdempotencia: 'k-cat',
        ),
      );
      final cuerpo =
          red.servidor.de('POST', '/api/solicitudes').single.cuerpo! as Map;
      expect(cuerpo['productos'], ['herbicida']);
    });
  });

  group('CalificacionRed con el contrato', () {
    test(
      'lo recibido trae el resumen y las reseñas de los operadores',
      () async {
        final red = EntornoRed();
        red.servidor.responder(
          'GET',
          '/api/clientes/mi/calificaciones',
          cuerpo: _respuesta('clientes-mi-calificaciones'),
        );
        final r = await CalificacionRed(red.http, red.fuente).recibidas();
        expect(r.promedio, 5.0);
        expect(r.total, 1);
        expect(r.porPuntaje, {5: 1, 4: 0, 3: 0, 2: 0, 1: 0});
        final resenas =
            _respuesta('clientes-mi-calificaciones')['resenas'] as List;
        final ejemplo = resenas.single as Map;
        final resena = r.recientes.single;
        expect(resena.servicioId, '${ejemplo['solicitud_id']}');
        expect(resena.autor, (ejemplo['autor'] as Map)['nombre']);
        expect(resena.puntaje, ejemplo['estrellas']);
        expect(resena.comentario, ejemplo['comentario']);
        expect(resena.fecha, DateTime.parse(ejemplo['creada_en'] as String));
      },
    );

    test('una reseña sin autor ni comentario no rompe el mapeo', () {
      final r = CalificacionRed.resumenRecibido({
        'resenas': [
          {
            'id': 1,
            'solicitud_id': 9,
            'estrellas': 4,
            'etiquetas': <String>[],
            'comentario': null,
            'creada_en': '2026-11-20T10:00:00+00:00',
          },
        ],
      });
      expect(r.total, 1);
      expect(r.recientes.single.autor, CalificacionRed.autorSinNombre);
      expect(r.recientes.single.comentario, isNull);
      expect(r.recientes.single.servicioId, '9');
    });

    test('una respuesta sin resumen es un resumen vacío', () {
      final r = CalificacionRed.resumenRecibido(const {});
      expect(r.total, 0);
      expect(r.porPuntaje, isEmpty);
    });
  });
}
