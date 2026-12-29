// Los contratos del proveedor en línea: el mapeo de
// `GET /api/proveedores/mi/servicios`, el error del servidor y la falta de
// red. Sin copia local: cada lectura es una llamada.

import 'package:agroya/nucleo/api/marketplace_http.dart';
import 'package:agroya/nucleo/marketplace/dominio/falla.dart';
import 'package:agroya/operador/contratos/data/contratos_red.dart';
import 'package:agroya/operador/contratos/domain/contrato.dart';
import 'package:decimal/decimal.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../cliente/red/dobles_red.dart';

Map<String, Object?> _terreno() => {
  'nombre': 'Lote Norte',
  'hectareas': '80.0',
  'referencias_acceso': 'Camino vecinal',
  'colindantes_sensibles': 'Apiario al este',
  'geometria': {
    'type': 'Polygon',
    'coordinates': [
      [
        [-63.2018, -17.5391],
        [-63.1918, -17.5391],
        [-63.1918, -17.5291],
        [-63.2018, -17.5291],
        [-63.2018, -17.5391],
      ],
    ],
  },
};

Map<String, Object?> _item(int id, {String estado = 'adjudicada'}) => {
  'id': id,
  'uuid_cliente': 'uuid-$id',
  'estado': estado,
  'tipo_aplicacion': 'herbicida',
  'hectareas_solicitadas': '80.50',
  'cultivo': 'soya',
  'producto_indicado': 'Glifosato',
  'aporta_producto': 'cliente',
  'ventana_desde': '2026-12-02',
  'ventana_hasta': '2026-12-05',
  'urgente': true,
  'observaciones': 'Entrar por el portón azul',
  'limpieza': 'muchos_obstaculos',
  'disposicion_lotes': 'separados',
  'terreno': _terreno(),
  'precio_ha_acordado': '115.00',
  'monto_final': null,
  'contacto': {'nombre': 'Rosario Antelo', 'telefono': '+591 76543210'},
  'contactos_de_referencia': [
    {'nombre': 'Mario Suárez', 'telefono': '+59171234567'},
  ],
  'detalle_hectareas': 'Dos lotes juntos',
};

void main() {
  late EntornoRed e;
  late ContratosRed repo;

  setUp(() {
    e = EntornoRed();
    repo = ContratosRed(MarketplaceHttp(e.api));
  });

  test('lee los contratos y mapea cada campo con decimales exactos', () async {
    e.servidor.responder(
      'GET',
      '/api/proveedores/mi/servicios',
      cuerpo: {
        'servicios': [_item(10)],
      },
    );

    final lista = await repo.listar();

    expect(lista, hasLength(1));
    final c = lista.single;
    expect(c.id, 10);
    expect(c.estado, EstadoContrato.enCurso);
    expect(c.hectareas, Decimal.parse('80.50'));
    expect(c.precioHaAcordado, Decimal.parse('115.00'));
    expect(c.montoAcordado, Decimal.parse('9257.5'));
    expect(c.cultivo, 'soya');
    expect(c.urgente, isTrue);
    expect(c.limpieza, 'muchos_obstaculos');
    expect(c.disposicionLotes, 'separados');
    expect(c.observaciones, 'Entrar por el portón azul');
    expect(c.referenciasAcceso, 'Camino vecinal');
    expect(c.colindantesSensibles, 'Apiario al este');
    expect(c.terreno?.nombre, 'Lote Norte');
    expect(c.terreno?.poligono, hasLength(4));
    expect(c.contactoNombre, 'Rosario Antelo');
    expect(c.contactoTelefono, '+591 76543210');
    expect(c.contactosDeReferencia.single.nombre, 'Mario Suárez');
    expect(c.detalleHectareas, 'Dos lotes juntos');
    expect(e.servidor.de('GET', '/api/proveedores/mi/servicios'), hasLength(1));
  });

  test('«Trabajo terminado» es un POST sin cuerpo', () async {
    e.servidor.responder(
      'POST',
      '/api/solicitudes/10/finalizar',
      cuerpo: {
        'solicitud': {'id': 10, 'estado': 'finalizada'},
      },
    );
    await repo.finalizar(10);
    final envio = e.servidor.de('POST', '/api/solicitudes/10/finalizar').single;
    expect(envio.cuerpo, isNull);
  });

  test('finalizar: el 409 queda identificable y sin red avisa', () async {
    e.servidor.responder(
      'POST',
      '/api/solicitudes/10/finalizar',
      codigo: 409,
      cuerpo: {
        'codigo': 'estado_no_permite_finalizar',
        'message': 'Ya no se puede finalizar.',
      },
    );
    await expectLater(
      repo.finalizar(10),
      throwsA(
        isA<OperacionRechazada>().having(
          (x) => x.motivo,
          'motivo',
          'estado_no_permite_finalizar',
        ),
      ),
    );
    e.servidor.sinRed = true;
    await expectLater(repo.finalizar(10), throwsA(isA<SinConexion>()));
  });

  test('traduce el estado: en curso, finalizado y rescindido', () async {
    e.servidor.responder(
      'GET',
      '/api/proveedores/mi/servicios',
      cuerpo: {
        'servicios': [
          _item(1, estado: 'en_ejecucion'),
          _item(2, estado: 'finalizada')..['monto_final'] = '9257.50',
          _item(3, estado: 'calificada'),
          _item(4, estado: 'cancelada')
            ..['rescindida_por'] = 'proveedor'
            ..['motivo_rescision'] = 'El cliente no dio acceso al lote.'
            ..['rescindida_en'] = '2026-12-01T10:00:00Z',
        ],
      },
    );

    final lista = await repo.listar();

    expect(lista.map((c) => c.estado), [
      EstadoContrato.enCurso,
      EstadoContrato.finalizado,
      EstadoContrato.finalizado,
      EstadoContrato.rescindido,
    ]);
    expect(lista[1].montoFinal, Decimal.parse('9257.50'));
    expect(lista[3].rescindidaPor, 'proveedor');
    expect(lista[3].motivoRescision, 'El cliente no dio acceso al lote.');
    expect(lista[3].rescindidaEn, isNotNull);
  });

  test(
    'en_reclamo y puede_calificar_cliente (opcional, falso si falta)',
    () async {
      e.servidor.responder(
        'GET',
        '/api/proveedores/mi/servicios',
        cuerpo: {
          'servicios': [
            _item(1, estado: 'en_reclamo'),
            _item(2, estado: 'finalizada')..['puede_calificar_cliente'] = true,
            _item(3, estado: 'finalizada'),
          ],
        },
      );

      final lista = await repo.listar();

      expect(lista[0].estado, EstadoContrato.enReclamo);
      expect(lista[0].estado.activo, isTrue);
      expect(lista[1].puedeCalificarCliente, isTrue);
      expect(lista[2].puedeCalificarCliente, isFalse);
    },
  );

  test(
    'calificacion.puede_calificar manda; sin bloque, el campo obsoleto',
    () async {
      e.servidor.responder(
        'GET',
        '/api/proveedores/mi/servicios',
        cuerpo: {
          'servicios': [
            _item(1, estado: 'finalizada')
              ..['calificacion'] = {
                'puede_calificar': true,
                'vence_en': '2026-12-15T12:00:00+00:00',
                'ya_califico': false,
              },
            _item(2, estado: 'finalizada')
              ..['puede_calificar_cliente'] = true
              ..['calificacion'] = {
                'puede_calificar': false,
                'vence_en': null,
                'ya_califico': true,
              },
            _item(3, estado: 'finalizada')..['puede_calificar_cliente'] = true,
          ],
        },
      );
      final lista = await repo.listar();
      expect(lista[0].puedeCalificarCliente, isTrue);
      expect(lista[1].puedeCalificarCliente, isFalse);
      expect(lista[2].puedeCalificarCliente, isTrue);
    },
  );

  test('un terreno sin geometría conserva su nombre', () async {
    e.servidor.responder(
      'GET',
      '/api/proveedores/mi/servicios',
      cuerpo: {
        'servicios': [
          {
            'id': 6,
            'estado': 'adjudicada',
            'hectareas_solicitadas': '10',
            'terreno': {'nombre': 'Finca Los Tajibos'},
          },
        ],
      },
    );

    final c = (await repo.listar()).single;

    expect(c.terreno?.nombre, 'Finca Los Tajibos');
    expect(c.terreno!.poligono.length, lessThan(3));
  });

  test('sin terreno ni contacto no falla', () async {
    e.servidor.responder(
      'GET',
      '/api/proveedores/mi/servicios',
      cuerpo: {
        'servicios': [
          {'id': 5, 'estado': 'adjudicada', 'hectareas_solicitadas': '10'},
        ],
      },
    );

    final c = (await repo.listar()).single;

    expect(c.terreno, isNull);
    expect(c.contactoNombre, isNull);
    expect(c.precioHaAcordado, isNull);
    expect(c.montoAcordado, isNull);
  });

  test('una lista vacía o sin la clave da una lista vacía', () async {
    e.servidor.responder('GET', '/api/proveedores/mi/servicios', cuerpo: {});
    expect(await repo.listar(), isEmpty);
  });

  test('sin red lanza SinConexion', () async {
    e.servidor.sinRed = true;
    await expectLater(repo.listar(), throwsA(isA<SinConexion>()));
  });

  test('un error del servidor llega como OperacionRechazada', () async {
    e.servidor.responder(
      'GET',
      '/api/proveedores/mi/servicios',
      codigo: 500,
      cuerpo: {'message': 'Falla'},
    );
    await expectLater(
      repo.listar(),
      throwsA(isA<OperacionRechazada>().having((x) => x.codigo, 'codigo', 500)),
    );
  });
}
