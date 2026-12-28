// El repositorio de drones contra un servidor falso: mapeo del contrato
// (`Dron`, `FotoDeDron`), cuerpos enviados y errores de la API (422 por
// campo, 409 con mensaje, sin red).

import 'dart:typed_data';

import 'package:agroya/nucleo/api/marketplace_http.dart';
import 'package:agroya/nucleo/marketplace/dominio/dominio.dart';
import 'package:agroya/operador/acceso/domain/acceso_proveedor.dart';
import 'package:agroya/operador/dron/data/drones_red.dart';
import 'package:decimal/decimal.dart';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../cliente/red/dobles_red.dart';

Map<String, Object?> _dron({
  int id = 9,
  String estado = 'pendiente',
  String? motivo,
}) => {
  'id': id,
  'dueno_proveedor_id': 12,
  'operador_proveedor_id': 12,
  'marca': 'DJI',
  'modelo': 'Agras T40',
  'capacidad_tanque_l': '40.00',
  'ciclos_bateria': 118,
  'estado': estado,
  'motivo_estado': motivo,
  'origen': 'externo',
};

/// La foto del contrato, sin tipo (ADR 0091 de la API). [conTipo] simula a
/// un servidor anterior que todavía lo manda: la app lo ignora.
Map<String, Object?> _foto(int id, String estado, {bool conTipo = false}) => {
  'id': id,
  'dron_id': 9,
  if (conTipo) 'tipo': 'frontal',
  'estado': estado,
  'motivo': estado == 'rechazada' ? 'Foto borrosa' : null,
  'url': '/api/drones/fotos/$id/archivo',
  'url_miniatura': '/api/drones/fotos/$id/archivo?variante=miniatura',
};

final _datos = DatosDron(
  marca: ' DJI ',
  modelo: 'Agras T40',
  capacidadTanqueL: Decimal.parse('40.00'),
);

void main() {
  late EntornoRed e;
  late DronesRed repo;

  setUp(() {
    e = EntornoRed();
    repo = DronesRed(MarketplaceHttp(e.api));
  });

  group('lectura', () {
    test('mapea el dron con su estado, motivo y fotos', () async {
      e.servidor.responder(
        'GET',
        '/api/proveedores/drones',
        cuerpo: {
          'data': [_dron(estado: 'rechazado', motivo: 'Fotos borrosas')],
        },
      );
      e.servidor.responder(
        'GET',
        '/api/proveedores/drones/9/fotos',
        cuerpo: {
          'fotos': [
            _foto(5, 'rechazada', conTipo: true),
            _foto(6, 'en_revision'),
          ],
        },
      );
      final d = (await repo.observar().first).single;
      expect(d.id, '9');
      expect(d.marca, 'DJI');
      expect(d.nombreModelo, 'Agras T40');
      expect(d.modelo, 'DJI Agras T40');
      expect(d.capacidadLitros, Decimal.parse('40.00'));
      expect(d.aprobacion, EstadoAprobacion.rechazado);
      expect(d.motivoEstado, 'Fotos borrosas');
      expect(d.fotos.map((f) => f.estado), [
        EstadoFotoDron.rechazada,
        EstadoFotoDron.enRevision,
      ]);
      expect(d.fotos.first.motivo, 'Foto borrosa');
      expect(
        d.fotos.first.urlMiniatura,
        '/api/drones/fotos/5/archivo?variante=miniatura',
      );
    });

    test('cada estado de la API tiene su aprobación', () async {
      for (final (api, esperado) in [
        ('pendiente', EstadoAprobacion.pendiente),
        ('aprobado', EstadoAprobacion.aprobado),
        ('suspendido', EstadoAprobacion.suspendido),
        ('baja', EstadoAprobacion.suspendido),
        ('rechazado', EstadoAprobacion.rechazado),
      ]) {
        e.servidor.responder(
          'GET',
          '/api/proveedores/drones',
          cuerpo: {
            'data': [_dron(estado: api)],
          },
        );
        final d = (await repo.leer()).single;
        expect(d.aprobacion, esperado, reason: api);
      }
    });

    test('una cuenta sin proveedor (403) ve la lista vacía', () async {
      e.servidor.responder(
        'GET',
        '/api/proveedores/drones',
        codigo: 403,
        cuerpo: {'message': 'No gestiona drones.'},
      );
      expect(await repo.leer(), isEmpty);
    });

    test('si las fotos fallan se muestra el dron igual', () async {
      e.servidor.responder(
        'GET',
        '/api/proveedores/drones',
        cuerpo: {
          'data': [_dron()],
        },
      );
      e.servidor.responder(
        'GET',
        '/api/proveedores/drones/9/fotos',
        codigo: 500,
      );
      final d = (await repo.leer()).single;
      expect(d.fotos, isEmpty);
    });

    test('sin red lanza SinConexion', () async {
      e.servidor.sinRed = true;
      await expectLater(repo.leer(), throwsA(isA<SinConexion>()));
    });
  });

  group('alta y corrección', () {
    test('registrar manda marca, modelo y capacidad, sin serie, año ni '
        'ancho de pasada', () async {
      e.servidor.responder(
        'POST',
        '/api/proveedores/drones',
        codigo: 201,
        cuerpo: {'dron': _dron()},
      );
      final d = await repo.registrar(_datos);
      expect(d.aprobacion, EstadoAprobacion.pendiente);
      final cuerpo =
          e.servidor.de('POST', '/api/proveedores/drones').single.cuerpo!
              as Map;
      expect(cuerpo, {
        'marca': 'DJI',
        'modelo': 'Agras T40',
        'capacidad_tanque_l': '40',
      });
    });

    test('un 422 trae los errores por campo', () async {
      e.servidor.responder(
        'POST',
        '/api/proveedores/drones',
        codigo: 422,
        cuerpo: {
          'message': 'La capacidad debe ser mayor a 0.',
          'errors': {
            'capacidad_tanque_l': ['La capacidad debe ser mayor a 0.'],
          },
        },
      );
      await expectLater(
        repo.registrar(_datos),
        throwsA(
          isA<OperacionRechazada>()
              .having((x) => x.codigo, 'codigo', 422)
              .having(
                (x) => x.errores['capacidad_tanque_l'],
                'capacidad_tanque_l',
                'La capacidad debe ser mayor a 0.',
              ),
        ),
      );
    });

    test('un 409 llega como mensaje del servidor', () async {
      e.servidor.responder(
        'POST',
        '/api/proveedores/drones',
        codigo: 409,
        cuerpo: {'message': 'El proveedor no admite altas.'},
      );
      await expectLater(
        repo.registrar(_datos),
        throwsA(
          isA<OperacionRechazada>()
              .having((x) => x.codigo, 'codigo', 409)
              .having(
                (x) => x.mensaje,
                'mensaje',
                'El proveedor no admite altas.',
              ),
        ),
      );
    });

    test('actualizar usa PUT sobre el dron', () async {
      e.servidor.responder(
        'PUT',
        '/api/proveedores/drones/9',
        cuerpo: {'dron': _dron()},
      );
      await repo.actualizar('9', _datos);
      expect(e.servidor.de('PUT', '/api/proveedores/drones/9'), hasLength(1));
    });

    test('un dron que ya no se edita responde 422', () async {
      e.servidor.responder(
        'PUT',
        '/api/proveedores/drones/9',
        codigo: 422,
        cuerpo: {'message': 'El dron ya no se puede editar.', 'errors': {}},
      );
      await expectLater(
        repo.actualizar('9', _datos),
        throwsA(
          isA<OperacionRechazada>().having(
            (x) => x.mensaje,
            'mensaje',
            'El dron ya no se puede editar.',
          ),
        ),
      );
    });

    test('reenviar hace POST sin cuerpo (204)', () async {
      e.servidor.responder(
        'POST',
        '/api/proveedores/drones/9/reenviar',
        codigo: 204,
      );
      await repo.reenviar('9');
      expect(
        e.servidor.de('POST', '/api/proveedores/drones/9/reenviar'),
        hasLength(1),
      );
    });
  });

  group('dron principal (ADR 0064)', () {
    const ruta = '/api/proveedores/drones/9/principal';

    test('lee `principal` y, si el servidor no lo manda, es falso', () async {
      e.servidor.responder(
        'GET',
        '/api/proveedores/drones',
        cuerpo: {
          'data': [
            {..._dron(estado: 'aprobado'), 'principal': true},
            _dron(id: 10, estado: 'aprobado'),
          ],
        },
      );
      expect((await repo.leer()).map((d) => d.principal), [true, false]);
    });

    test('elegir hace PUT sin cuerpo y devuelve el dron', () async {
      e.servidor.responder(
        'PUT',
        ruta,
        cuerpo: {
          'dron': {..._dron(estado: 'aprobado'), 'principal': true},
        },
      );
      final d = await repo.elegirPrincipal('9');
      expect(d.principal, isTrue);
      expect(e.servidor.de('PUT', ruta).single.cuerpo, isNull);
    });

    test('cada 409 llega con su código', () async {
      for (final codigo in [
        'dron_no_aprobado',
        'dron_en_otro_equipo',
        'operador_no_disponible',
      ]) {
        e.servidor.responder(
          'PUT',
          ruta,
          codigo: 409,
          cuerpo: {'message': 'No se puede.', 'codigo': codigo},
        );
        await expectLater(
          repo.elegirPrincipal('9'),
          throwsA(
            isA<OperacionRechazada>().having((x) => x.motivo, 'motivo', codigo),
          ),
        );
      }
    });
  });

  group('fotos', () {
    test('subir manda solo el archivo, sin tipo, y devuelve la foto en '
        'revisión', () async {
      e.servidor.responder(
        'POST',
        '/api/proveedores/drones/9/fotos',
        codigo: 201,
        cuerpo: {'foto': _foto(7, 'en_revision')},
      );
      final f = await repo.subirFoto(
        '9',
        FotoDronLista(Uint8List.fromList([1, 2])),
      );
      expect(f.id, 7);
      expect(f.estado, EstadoFotoDron.enRevision);
      final form =
          e.servidor
                  .de('POST', '/api/proveedores/drones/9/fotos')
                  .single
                  .cuerpo!
              as FormData;
      expect(form.fields, isEmpty);
      expect(form.files.single.key, 'archivo');
    });

    test('una foto aprobada no se borra (422)', () async {
      e.servidor.responder(
        'DELETE',
        '/api/proveedores/drones/9/fotos/5',
        codigo: 422,
        cuerpo: {'message': 'La foto ya está aprobada.', 'errors': {}},
      );
      await expectLater(
        repo.borrarFoto('9', 5),
        throwsA(isA<OperacionRechazada>()),
      );
    });

    test('borrar llama DELETE de la foto', () async {
      e.servidor.responder(
        'DELETE',
        '/api/proveedores/drones/9/fotos/5',
        codigo: 204,
      );
      await repo.borrarFoto('9', 5);
      expect(
        e.servidor.de('DELETE', '/api/proveedores/drones/9/fotos/5'),
        hasLength(1),
      );
    });

    test('descargar pide la miniatura con la sesión', () async {
      e.servidor.responder(
        'GET',
        '/api/drones/fotos/5/archivo?variante=miniatura',
      );
      final bytes = await repo.descargarFoto(
        const FotoDelDron(
          id: 5,
          estado: EstadoFotoDron.enRevision,
          urlMiniatura: '/api/drones/fotos/5/archivo?variante=miniatura',
        ),
      );
      expect(bytes, isNotEmpty);
      expect(e.servidor.peticiones.single.token, 'Bearer tok');
    });
  });
}
