// Datos de la negociación del operador: traducción del JSON de la API al
// dominio, repositorios de red contra un servidor falso y el aviso local de
// solicitudes nuevas.

import 'package:agroya/nucleo/api/marketplace_http.dart';
import 'package:agroya/nucleo/marketplace/dominio/dominio.dart';
import 'package:agroya/nucleo/marketplace/terrenos/presentation/imagen_terreno.dart';
import 'package:agroya/operador/negociacion/data/mapeo_negociacion.dart';
import 'package:agroya/operador/negociacion/data/negociacion_demo.dart';
import 'package:agroya/operador/negociacion/data/negociacion_red.dart';
import 'package:agroya/operador/negociacion/domain/avisador_solicitudes.dart';
import 'package:agroya/operador/negociacion/domain/negociacion.dart';
import 'package:agroya/nucleo/notificaciones/domain/canal_aviso.dart';
import 'package:agroya/nucleo/notificaciones/domain/categoria_aviso.dart';
import 'package:agroya/nucleo/notificaciones/notificador_local.dart';
import 'package:agroya/nucleo/ubicacion/domain/catalogo_ubicaciones.dart';
import 'package:decimal/decimal.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../cliente/red/dobles_red.dart';

Map<String, dynamic> _abierta({
  int id = 16,
  String ha = '40.0000',
  String precio = '121.0000',
  String macro = 'norte_integrado',
  Object? terreno,
}) => {
  'id': id,
  'centro': {'latitud': -17.5351, 'longitud': -63.1978},
  'hectareas_solicitadas': ha,
  'precio_ha_propuesto': precio,
  'departamento_codigo': '07',
  'provincia_codigo': '0702',
  'municipio': 'Warnes',
  'macrorregion': macro,
  'cultivo': 'Soya',
  'tipo_aplicacion': 'herbicida',
  'ventana_desde': '2026-12-06',
  'ventana_hasta': '2026-12-09',
  'ofertas_vigentes': 1,
  'mi_negociacion': null,
  'vence_en': '2026-12-01T04:03:45+00:00',
  'terreno': ?terreno,
};

Map<String, dynamic> _oferta({
  int id = 5,
  String autor = 'cliente',
  String estado = 'vigente',
  bool definitiva = false,
}) => {
  'id': id,
  'uuid_cliente': 'uuid-$id',
  'solicitud_id': 6,
  'numero': 2,
  'autor': autor,
  'tipo': 'contraoferta',
  'precio_ha': '122.0000',
  'monto_estimado': '12200.00',
  'estado': estado,
  'es_definitiva': definitiva,
  'nota': 'Tengo otra oferta más baja',
  'vence_en': '2026-11-26T06:03:45+00:00',
};

class _NotificadorFalso implements NotificadorLocal {
  final mostradas = <(String, String)>[];

  @override
  Future<bool> pedirPermiso() async => true;

  @override
  Future<void> mostrar({
    required int id,
    required String titulo,
    required String cuerpo,
    CanalAviso canal = CanalAviso.cuenta,
    CategoriaAviso? categoria,
    String? carga,
    bool silencioso = false,
    bool vibrar = true,
  }) async => mostradas.add((titulo, cuerpo));
}

void main() {
  group('mapeo', () {
    test('dias_restantes llega tal cual: 3, 0 (último día) y nulo', () {
      for (final dias in [3, 0, null]) {
        final s = MapeoNegociacion.solicitud({
          ..._abierta(),
          'urgente': dias != null,
          'dias_restantes': dias,
        });
        expect(s.diasRestantes, dias);
      }
      expect(MapeoNegociacion.solicitud(_abierta()).diasRestantes, isNull);
    });

    test('foto_portada_url relativa se completa con la base de la API', () {
      final s = MapeoNegociacion.solicitud({
        ..._abierta(),
        'foto_portada_url': '/api/terrenos/fotos/5/archivo?expires=1&firma=a',
      });
      expect(
        s.fotoPortadaUrl,
        ImagenTerreno.resolver(
          '/api/terrenos/fotos/5/archivo?expires=1&firma=a',
        ),
      );
      expect(s.fotoPortadaUrl, startsWith('http'));
      expect(
        s.fotoPortadaUrl,
        endsWith('/api/terrenos/fotos/5/archivo?expires=1&firma=a'),
      );
    });

    test('una foto de portada absoluta queda igual; sin foto, nulo', () {
      final absoluta = MapeoNegociacion.solicitud({
        ..._abierta(),
        'foto_portada_url': 'https://cdn.ejemplo.test/f.jpg?firma=a',
      });
      expect(absoluta.fotoPortadaUrl, 'https://cdn.ejemplo.test/f.jpg?firma=a');
      expect(MapeoNegociacion.solicitud(_abierta()).fotoPortadaUrl, isNull);
      expect(
        MapeoNegociacion.solicitud({
          ..._abierta(),
          'foto_portada_url': '',
        }).fotoPortadaUrl,
        isNull,
      );
    });

    test(
      'una solicitud del mapa conserva hectáreas y precio como decimal exacto',
      () {
        final s = MapeoNegociacion.solicitud(_abierta(ha: '40.1000'));
        expect(s.hectareas, Decimal.parse('40.1'));
        expect(s.precioHaPropuesto, Decimal.parse('121'));
        expect(s.montoPropuesto, Decimal.parse('4852.1'));
        expect(s.macrorregion, Macrorregion.norteIntegrado);
        expect(s.ubicacion, const GeoPunto(-17.5351, -63.1978));
      },
    );

    test('el detalle trae el polígono GeoJSON sin el vértice repetido', () {
      final s = MapeoNegociacion.solicitud(
        _abierta(
          terreno: {
            'nombre': 'Lote Norte',
            'hectareas': '80.0000',
            'referencias_acceso': 'Camino vecinal',
            'geometria': {
              'type': 'Polygon',
              'coordinates': [
                [
                  [-63.2, -17.5],
                  [-63.1, -17.5],
                  [-63.1, -17.4],
                  [-63.2, -17.5],
                ],
              ],
            },
          },
        ),
      );
      expect(s.terreno!.poligono, hasLength(3));
      expect(s.terreno!.poligono.first, const GeoPunto(-17.5, -63.2));
      expect(s.referenciasAcceso, 'Camino vecinal');
    });

    test('lee los obstáculos y el cultivo de la solicitud manda sobre el del '
        'terreno', () {
      final s = MapeoNegociacion.solicitud({
        ..._abierta(
          terreno: {
            'nombre': 'Lote Norte',
            'hectareas': '80',
            'cultivo': 'maiz',
          },
        ),
        'cultivo': 'soya',
        'limpieza': 'algunos_obstaculos',
        'observaciones': '  ',
      });
      expect(s.terreno!.cultivo, 'soya');
      expect(s.limpieza, 'algunos_obstaculos');
      expect(s.observaciones, isNull);
    });

    test(
      'un terreno sin geometría conserva su nombre y no dibuja contorno',
      () {
        final s = MapeoNegociacion.solicitud(
          _abierta(terreno: {'nombre': 'Finca Los Tajibos', 'hectareas': '80'}),
        );
        expect(s.terreno, isNotNull);
        expect(s.terreno!.nombre, 'Finca Los Tajibos');
        expect(s.terreno!.poligono.length, lessThan(3));
      },
    );

    test('el ítem de la lista trae solo el nombre de la propiedad', () {
      final s = MapeoNegociacion.solicitud(
        _abierta(terreno: {'nombre': 'Finca Los Tajibos'}),
      );
      expect(s.terreno!.nombre, 'Finca Los Tajibos');
      expect(s.terreno!.poligono.length, lessThan(3));
    });

    test('un ítem sin terreno sigue funcionando', () {
      final s = MapeoNegociacion.solicitud(_abierta());
      expect(s.terreno, isNull);
      expect(s.cultivo, 'Soya');
    });

    test('una oferta del cliente vigente le toca responder al operador', () {
      final o = MapeoNegociacion.oferta(_oferta());
      expect(o.esperaMiRespuesta, isTrue);
      expect(o.esperaAlCliente, isFalse);
      expect(o.hectareas, Decimal.parse('100'));
      final propia = MapeoNegociacion.oferta(_oferta(autor: 'proveedor'));
      expect(propia.esperaAlCliente, isTrue);
      final cerrada = MapeoNegociacion.oferta(_oferta(estado: 'reemplazada'));
      expect(cerrada.estado.activa, isFalse);
    });

    test('la oferta nombra el departamento y lee el lote del servidor', () {
      final catalogo = CatalogoUbicaciones.deJson(ubicacionesJson['data']);
      final sinLote = MapeoNegociacion.oferta({
        ..._oferta(),
        'departamento_codigo': '07',
        'lote': null,
      }, catalogo);
      final adjudicada = MapeoNegociacion.oferta({
        ..._oferta(),
        'departamento_codigo': '07',
        'lote': 'Lote Sur',
      });
      expect(sinLote.lugar, 'Santa Cruz');
      expect(sinLote.lote, isNull);
      expect(adjudicada.lote, 'Lote Sur');
      // Sin catálogo no hay nombre que mostrar.
      expect(adjudicada.lugar, isNull);
      expect(MapeoNegociacion.oferta(_oferta()).lugar, isNull);
    });

    test('la solicitud arma «municipio · provincia, departamento»', () {
      final catalogo = CatalogoUbicaciones.deJson(ubicacionesJson['data']);
      expect(
        MapeoNegociacion.solicitud(_abierta(), catalogo).lugar,
        'Warnes · Warnes, Santa Cruz',
      );
      expect(
        MapeoNegociacion.solicitud({
          ..._abierta(),
          'municipio': null,
        }, catalogo).lugar,
        'Warnes, Santa Cruz',
      );
      // Sin catálogo muestra lo que haya; sin nada, nada.
      expect(MapeoNegociacion.solicitud(_abierta()).lugar, 'Warnes');
      expect(
        MapeoNegociacion.solicitud({
          ..._abierta(),
          'municipio': null,
          'departamento_codigo': null,
          'provincia_codigo': null,
        }).lugar,
        isNull,
      );
    });

    test('el mapa no envía filtros de zona al servidor', () {
      expect(
        MapeoNegociacion.consulta(const FiltrosMapa()).keys,
        isNot(contains('zona_id')),
      );
    });

    test('las preferencias viajan de ida y vuelta', () {
      const p = PreferenciasAviso(
        departamentosTrabajo: ['07', '09'],
        tiposAplicacionExcluidos: ['desecante'],
      );
      final json = MapeoNegociacion.preferenciasAJson(p);
      expect(
        (json['nuevas_solicitudes'] as Map).containsKey('macrorregiones'),
        isFalse,
        reason: 'el contrato vigente rechazaría la clave con 422',
      );
      expect(
        (json['nuevas_solicitudes'] as Map).containsKey(
          'departamentos_excluidos',
        ),
        isFalse,
        reason: 'el servidor lo rechaza con 422 filtro_desconocido',
      );
      expect((json['nuevas_solicitudes'] as Map)['departamentos_trabajo'], [
        '07',
        '09',
      ]);
      final vuelta = MapeoNegociacion.preferencias(json);
      expect(vuelta.departamentosTrabajo, ['07', '09']);
      expect(vuelta.tiposAplicacionExcluidos, ['desecante']);
      expect(vuelta.nuevasSolicitudes, isTrue);
      expect(json.keys, [
        'nuevas_solicitudes',
      ], reason: 'las categorías booleanas salieron del servidor (ADR 0099)');
    });

    test('sin departamentos declarados el filtro viaja como null', () {
      final json = MapeoNegociacion.preferenciasAJson(
        const PreferenciasAviso(),
      );
      final nuevas = json['nuevas_solicitudes'] as Map;
      expect(nuevas.containsKey('departamentos_trabajo'), isTrue);
      expect(nuevas['departamentos_trabajo'], isNull);
    });

    test('la solicitud lee en_otro_departamento', () {
      final base = {
        'id': 1,
        'hectareas_solicitadas': '10',
        'precio_ha_propuesto': '100',
      };
      expect(MapeoNegociacion.solicitud(base).enOtroDepartamento, isFalse);
      expect(
        MapeoNegociacion.solicitud({
          ...base,
          'en_otro_departamento': true,
        }).enOtroDepartamento,
        isTrue,
      );
    });

    test('«Urgente» viaja como urgente=1 y sin él no se envía', () {
      expect(
        MapeoNegociacion.consulta(const FiltrosMapa(urgente: true))['urgente'],
        '1',
      );
      expect(
        MapeoNegociacion.consulta(const FiltrosMapa()).containsKey('urgente'),
        isFalse,
      );
      expect(const FiltrosMapa(urgente: true).hayFiltros, isTrue);
    });

    test('«Potrero» viaja como categoria_cultivo=pastura, sin cultivo; '
        'Soya y Maíz, como cultivo', () {
      final potrero = CultivoFiltro.potrero.alternar(const FiltrosMapa());
      final q = MapeoNegociacion.consulta(potrero);
      expect(q['categoria_cultivo'], 'pastura');
      expect(q.containsKey('cultivo'), isFalse);
      expect(potrero.hayFiltros, isTrue);
      expect(CultivoFiltro.potrero.esDe(potrero), isTrue);

      // Elegir Soya quita Potrero; volver a tocarlo quita el filtro.
      final soya = CultivoFiltro.soya.alternar(potrero);
      expect(MapeoNegociacion.consulta(soya)['cultivo'], 'Soya');
      expect(
        MapeoNegociacion.consulta(soya).containsKey('categoria_cultivo'),
        isFalse,
      );
      expect(CultivoFiltro.soya.alternar(soya).hayFiltros, isFalse);
    });

    test(
      'la lista trae la categoría del cultivo y la disposición de los lotes',
      () {
        final s = MapeoNegociacion.solicitud({
          'id': 5,
          'hectareas_solicitadas': '40.0000',
          'precio_ha_propuesto': '121.0000',
          'cultivo': 'Pasto',
          'categoria_cultivo': 'pastura',
          'disposicion_lotes': 'separados',
        });
        expect(s.categoriaCultivo, 'pastura');
        expect(s.disposicionLotes, 'separados');
      },
    );

    test('la consulta del mapa envía solo los filtros que se pusieron', () {
      final q = MapeoNegociacion.consulta(
        FiltrosMapa(
          macrorregion: Macrorregion.valles,
          hectareasMin: Decimal.parse('50'),
          orden: OrdenMapa.precioHa,
        ),
      );
      expect(q, {
        'macrorregion': 'valles',
        'hectareas_min': '50',
        'orden': 'precio_ha',
      });
    });

    test('las preferencias deciden qué solicitud merece un aviso', () {
      final grande = MapeoNegociacion.solicitud(_abierta(ha: '120'));
      final chica = MapeoNegociacion.solicitud(_abierta(ha: '10'));
      final valles = MapeoNegociacion.solicitud(_abierta(macro: 'valles'));
      final p = PreferenciasAviso(
        macrorregiones: const [Macrorregion.norteIntegrado],
        hectareasMinimas: Decimal.parse('50'),
      );
      expect(p.aplicaA(grande), isTrue);
      expect(p.aplicaA(chica), isFalse);
      expect(p.aplicaA(valles), isFalse);
      expect(
        const PreferenciasAviso(nuevasSolicitudes: false).aplicaA(grande),
        isFalse,
      );
    });
  });

  group('red', () {
    late EntornoRed e;
    late MarketplaceHttp http;

    setUp(() {
      e = EntornoRed();
      http = MarketplaceHttp(e.api);
    });

    test('el mapa pide los filtros, lee la página y trae el cursor', () async {
      e.servidor.responder(
        'GET',
        '/api/solicitudes-abiertas',
        cuerpo: {
          'solicitudes': [_abierta()],
          'siguiente_cursor': 'Mg==',
        },
      );
      final pagina = await MercadoRed(
        http,
      ).solicitudes(const FiltrosMapa(macrorregion: Macrorregion.valles));
      expect(pagina.solicitudes.single.id, 16);
      expect(pagina.solicitudes.single.lugar, 'Warnes · Warnes, Santa Cruz');
      expect(pagina.siguienteCursor, 'Mg==');
      final p = e.servidor.de('GET', '/api/solicitudes-abiertas').single;
      expect(p.query['macrorregion'], 'valles');
      expect(p.token, 'Bearer tok');
    });

    test('aceptar el precio propuesto no manda precio', () async {
      e.servidor.responder(
        'POST',
        '/api/solicitudes/16/ofertas',
        codigo: 201,
        cuerpo: {'oferta': _oferta(autor: 'proveedor')},
      );
      await MercadoRed(http).ofertar(
        solicitudId: 16,
        uuidCliente: 'clave-1',
        tipo: TipoOferta.aceptaPropuesta,
      );
      final cuerpo =
          e.servidor.de('POST', '/api/solicitudes/16/ofertas').single.cuerpo!
              as Map;
      expect(cuerpo['tipo'], 'acepta_propuesta');
      expect(cuerpo['uuid_cliente'], 'clave-1');
      expect(cuerpo.containsKey('precio_ha'), isFalse);
    });

    test('contraofertar manda el precio como texto decimal', () async {
      e.servidor.responder(
        'POST',
        '/api/solicitudes/16/ofertas',
        codigo: 201,
        cuerpo: {'oferta': _oferta(autor: 'proveedor')},
      );
      await MercadoRed(http).ofertar(
        solicitudId: 16,
        uuidCliente: 'clave-1',
        tipo: TipoOferta.contraoferta,
        precioHa: Decimal.parse('118.50'),
        nota: '  Con auxiliar  ',
      );
      final cuerpo =
          e.servidor.de('POST', '/api/solicitudes/16/ofertas').single.cuerpo!
              as Map;
      expect(cuerpo['precio_ha'], '118.5');
      expect(cuerpo['nota'], 'Con auxiliar');
    });

    test('un 409 trae el código de negocio y un mensaje en español', () async {
      e.servidor.responder(
        'POST',
        '/api/ofertas/5/aceptar',
        codigo: 409,
        cuerpo: {
          'message': 'El cliente ya eligió a otro operador.',
          'codigo': 'solicitud_ya_adjudicada',
        },
      );
      await expectLater(
        NegociacionRed(http).aceptar(5),
        throwsA(
          isA<OperacionRechazada>()
              .having((e) => e.motivo, 'motivo', 'solicitud_ya_adjudicada')
              .having((e) => e.codigo, 'codigo', 409)
              .having(
                (e) => e.mensaje,
                'mensaje',
                'El cliente ya eligió a otro operador.',
              ),
        ),
      );
    });

    test('sin red lanza SinConexion', () async {
      e.servidor.sinRed = true;
      await expectLater(
        NegociacionRed(http).misOfertas(),
        throwsA(isA<SinConexion>()),
      );
    });

    test('el chat envía el texto recortado con su clave', () async {
      e.servidor.responder(
        'POST',
        '/api/solicitudes/10/mensajes',
        codigo: 201,
        cuerpo: {
          'mensaje': {
            'id': 1,
            'uuid_cliente': 'm1',
            'solicitud_id': 10,
            'propio': true,
            'texto': 'Hola',
            'creado_en': '2026-11-24T12:00:00+00:00',
          },
        },
      );
      final m = await MensajesRed(
        http,
      ).enviarMensaje('10', claveCliente: 'm1', texto: '  Hola  ');
      expect(m.propio, isTrue);
      final cuerpo =
          e.servidor.de('POST', '/api/solicitudes/10/mensajes').single.cuerpo!
              as Map;
      expect(cuerpo, {'uuid_cliente': 'm1', 'texto': 'Hola'});
    });

    test('guardar preferencias usa PUT y devuelve lo guardado', () async {
      e.servidor.responder(
        'PUT',
        '/api/notificaciones/preferencias',
        cuerpo: {
          'preferencias': MapeoNegociacion.preferenciasAJson(
            const PreferenciasAviso(nuevasSolicitudes: false),
          ),
        },
      );
      final p = await AvisosRed(
        http,
      ).guardar(const PreferenciasAviso(nuevasSolicitudes: false));
      expect(p.nuevasSolicitudes, isFalse);
    });

    test('el PUT envía el cuerpo exacto de departamentos_trabajo', () async {
      e.servidor.responder(
        'PUT',
        '/api/notificaciones/preferencias',
        cuerpo: {
          'preferencias': {
            'nuevas_solicitudes': {
              'activo': true,
              'departamentos_trabajo': ['07', '09'],
            },
          },
        },
      );
      final p = await AvisosRed(
        http,
      ).guardar(const PreferenciasAviso(departamentosTrabajo: ['07', '09']));
      expect(p.departamentosTrabajo, ['07', '09']);
      final cuerpo =
          e.servidor
                  .de('PUT', '/api/notificaciones/preferencias')
                  .single
                  .cuerpo!
              as Map;
      expect(cuerpo['nuevas_solicitudes'], {
        'activo': true,
        'hectareas_minimas': null,
        'departamentos_trabajo': ['07', '09'],
        'tipos_aplicacion_excluidos': <String>[],
      });
    });

    test('un 422 de filtro_invalido llega con su mensaje', () async {
      e.servidor.responder(
        'PUT',
        '/api/notificaciones/preferencias',
        codigo: 422,
        cuerpo: {
          'message': 'Elige al menos un departamento del catálogo.',
          'codigo': 'filtro_invalido',
        },
      );
      await expectLater(
        AvisosRed(http).guardar(const PreferenciasAviso()),
        throwsA(
          isA<OperacionRechazada>()
              .having((e) => e.codigo, 'codigo', 422)
              .having((e) => e.motivo, 'motivo', 'filtro_invalido')
              .having(
                (e) => e.mensaje,
                'mensaje',
                'Elige al menos un departamento del catálogo.',
              ),
        ),
      );
    });
  });

  group('aviso local de solicitudes nuevas', () {
    late AlmacenNegociacionDemo almacen;
    late _NotificadorFalso notificador;
    late SolicitudesVistasMemoria vistas;
    late AvisadorSolicitudesNuevas avisador;

    setUp(() {
      almacen = AlmacenNegociacionDemo(latencia: Duration.zero);
      notificador = _NotificadorFalso();
      vistas = SolicitudesVistasMemoria();
      avisador = AvisadorSolicitudesNuevas(
        mercado: MercadoDemo(almacen),
        avisos: AvisosDemo(almacen),
        notificador: notificador,
        vistas: vistas,
      );
    });

    test('la primera vez solo registra lo que hay, sin avisar', () async {
      expect(await avisador.revisar(), 0);
      expect(notificador.mostradas, isEmpty);
      expect((await vistas.leer())!.length, 6);
    });

    test('una solicitud nueva de sus regiones avisa una sola vez', () async {
      await avisador.revisar();
      await vistas.guardar({1, 2, 3, 4, 5}); // la 6 «llega» ahora
      expect(await avisador.revisar(), 1);
      expect(
        notificador.mostradas.single.$1,
        contains('San José de Chiquitos'),
      );
      expect(await avisador.revisar(), 0);
      expect(notificador.mostradas, hasLength(1));
    });

    test('varias nuevas se resumen en un solo aviso', () async {
      await avisador.revisar();
      await vistas.guardar({1, 2, 3});
      expect(await avisador.revisar(), 3);
      expect(notificador.mostradas.single.$1, '3 solicitudes nuevas');
    });

    test('con los avisos apagados no se notifica nada', () async {
      almacen.preferencias = const PreferenciasAviso(nuevasSolicitudes: false);
      await avisador.revisar();
      await vistas.guardar({1});
      expect(await avisador.revisar(), 0);
      expect(notificador.mostradas, isEmpty);
    });

    test('solo avisa de las regiones elegidas', () async {
      almacen.preferencias = const PreferenciasAviso(
        macrorregiones: [Macrorregion.valles],
      );
      await avisador.revisar();
      await vistas.guardar({1, 2, 4, 5, 6}); // falta Vallegrande (valles)
      expect(await avisador.revisar(), 1);
      expect(notificador.mostradas.single.$1, contains('Vallegrande'));
    });
  });
}
