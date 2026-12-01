// El repositorio de drones contra un servidor falso: mapeo del contrato
// (`Dron`, `FotoDeDron`), cuerpos enviados y errores de la API (422 por
// campo, 409 con mensaje, sin red).

import 'dart:typed_data';

import 'package:agrocom_field/nucleo/api/marketplace_http.dart';
import 'package:agrocom_field/nucleo/marketplace/dominio/dominio.dart';
import 'package:agrocom_field/nucleo/marketplace/proveedor/acceso/domain/acceso_proveedor.dart';
import 'package:agrocom_field/nucleo/marketplace/proveedor/dron/data/drones_red.dart';
import 'package:decimal/decimal.dart';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../../cliente/red/dobles_red.dart';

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
  'numero_serie': '1WNDH2K00A0001',
  'anio': 2024,
  'capacidad_tanque_l': '40.00',
  'ancho_pasada_m': '11.00',
  'ciclos_bateria': 118,
  'estado': estado,
  'motivo_estado': motivo,
  'origen': 'externo',
};

Map<String, Object?> _foto(int id, String tipo, String estado) => {
  'id': id,
  'dron_id': 9,
  'tipo': tipo,
  'estado': estado,
  'motivo': estado == 'rechazada' ? 'Foto borrosa' : null,
  'url': '/api/drones/fotos/$id/archivo',
  'url_miniatura': '/api/drones/fotos/$id/archivo?variante=miniatura',
};

final _datos = DatosDron(
  marca: ' DJI ',
  modelo: 'Agras T40',
  numeroSerie: '1WNDH2K00A0001',
  anio: 2024,
  capacidadTanqueL: Decimal.parse('40.00'),
  anchoPasadaM: Decimal.parse('11.00'),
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
          'data': [_dron(estado: 'rechazado', motivo: 'Serie ilegible')],
        },
      );
      e.servidor.responder(
        'GET',
        '/api/proveedores/drones/9/fotos',
        cuerpo: {
          'fotos': [_foto(5, 'frontal', 'rechazada')],
        },
      );
      final d = (await repo.observar().first).single;
      expect(d.id, '9');
      expect(d.marca, 'DJI');
      expect(d.nombreModelo, 'Agras T40');
      expect(d.modelo, 'DJI Agras T40');
      expect(d.matricula, '1WNDH2K00A0001');
      expect(d.anio, 2024);
      expect(d.capacidadLitros, Decimal.parse('40.00'));
      expect(d.anchoPasadaM, Decimal.parse('11.00'));
      expect(d.aprobacion, EstadoAprobacion.rechazado);
      expect(d.motivoEstado, 'Serie ilegible');
      expect(d.fotos.single.estado, EstadoFotoDron.rechazada);
      expect(d.fotos.single.motivo, 'Foto borrosa');
      expect(
        d.fotos.single.urlMiniatura,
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
    test('registrar manda los campos con decimales como string', () async {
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
        'numero_serie': '1WNDH2K00A0001',
        'anio': 2024,
        'capacidad_tanque_l': '40',
        'ancho_pasada_m': '11',
      });
    });

    test('un 422 trae los errores por campo (serie repetida)', () async {
      e.servidor.responder(
        'POST',
        '/api/proveedores/drones',
        codigo: 422,
        cuerpo: {
          'message': 'Ese número de serie ya está registrado.',
          'errors': {
            'numero_serie': ['Ese número de serie ya está registrado.'],
          },
        },
      );
      await expectLater(
        repo.registrar(_datos),
        throwsA(
          isA<OperacionRechazada>()
              .having((x) => x.codigo, 'codigo', 422)
              .having(
                (x) => x.errores['numero_serie'],
                'numero_serie',
                'Ese número de serie ya está registrado.',
              ),
        ),
      );
    });

    test('un 409 llega como mensaje del servidor', () async {
      e.servidor.responder(
        'POST',
        '/api/proveedores/drones',
        codigo: 409,
        cuerpo: {'message': 'Ya hay un dron con esa serie.'},
      );
      await expectLater(
        repo.registrar(_datos),
        throwsA(
          isA<OperacionRechazada>()
              .having((x) => x.codigo, 'codigo', 409)
              .having(
                (x) => x.mensaje,
                'mensaje',
                'Ya hay un dron con esa serie.',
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

  group('fotos', () {
    test('subir manda el tipo y devuelve la foto en revisión', () async {
      e.servidor.responder(
        'POST',
        '/api/proveedores/drones/9/fotos',
        codigo: 201,
        cuerpo: {'foto': _foto(7, 'placa_serie', 'en_revision')},
      );
      final f = await repo.subirFoto(
        '9',
        FotoDronLista(TipoFotoDron.placaSerie, Uint8List.fromList([1, 2])),
      );
      expect(f.id, 7);
      expect(f.estado, EstadoFotoDron.enRevision);
      final form =
          e.servidor
                  .de('POST', '/api/proveedores/drones/9/fotos')
                  .single
                  .cuerpo!
              as FormData;
      expect(form.fields.single.key, 'tipo');
      expect(form.fields.single.value, 'placa_serie');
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
          tipo: 'frontal',
          estado: EstadoFotoDron.enRevision,
          urlMiniatura: '/api/drones/fotos/5/archivo?variante=miniatura',
        ),
      );
      expect(bytes, isNotEmpty);
      expect(e.servidor.peticiones.single.token, 'Bearer tok');
    });
  });
}
