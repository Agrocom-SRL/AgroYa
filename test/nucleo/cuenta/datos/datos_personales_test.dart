// Datos personales (ADR 0056 de la app, ADR 0093 de agroya-web): la versión
// de red contra el contrato (200, 409, 422 y sin red) y la demo. Las
// pantallas de edición se prueban en test/ui/ui_mis_datos.

import 'package:agroya/nucleo/api/marketplace_http.dart';
import 'package:agroya/nucleo/cuenta/datos/data/datos_personales_demo.dart';
import 'package:agroya/nucleo/cuenta/datos/data/datos_personales_red.dart';
import 'package:agroya/nucleo/cuenta/datos/domain/datos_personales.dart';
import 'package:agroya/nucleo/marketplace/demo/mis_datos_demo.dart';
import 'package:agroya/nucleo/marketplace/dominio/falla.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../cliente/red/dobles_red.dart';

const _datos = DatosPersonales(
  nombres: 'Hugo',
  apellidos: 'Antelo',
  nombreCompleto: 'Hugo Antelo',
  documento: DocumentoIdentidad(
    tipo: TipoDocumentoIdentidad.ci,
    numero: '1234567',
  ),
  correo: 'hugo@ejemplo.com',
  correoVerificado: true,
  telefono: '+591 77123456',
  telefonoVerificado: true,
);

DatosPersonalesDemo _demo({
  bool puedeEditar = true,
  SolicitudCambio? solicitud,
}) => DatosPersonalesDemo(
  _datos,
  puedeEditar: puedeEditar,
  solicitud: solicitud,
  latencia: Duration.zero,
  reloj: () => DateTime(2026, 12, 17),
);

/// Cuerpo de `GET /api/cuenta/datos` con la forma del contrato.
Map<String, Object?> _estadoJson({
  bool puedeEditar = false,
  bool puedeSolicitar = true,
  Object? solicitud,
}) => {
  'datos': {
    'nombres': 'Rosa',
    'apellidos': 'Condori Vargas',
    'documento_identidad': {'tipo': 'licencia_conducir', 'numero': '7654321'},
    'nombre_completo': 'Rosa Condori Vargas',
    'correo': 'rosa@correo.test',
    'correo_verificado': true,
    'telefono': '+59170012345',
    'telefono_verificado': false,
  },
  'puede_editar': puedeEditar,
  'edicion_usada_en': puedeEditar ? null : '2026-12-17T10:00:00Z',
  'puede_solicitar': puedeSolicitar,
  'solicitud': solicitud,
};

Map<String, Object?> _solicitudJson({
  String estado = 'pendiente',
  String? rechazo,
}) => {
  'id': 12,
  'estado': estado,
  'motivo': 'Mi segundo apellido está mal escrito en el registro.',
  'datos_anteriores': {'apellidos': 'Condori'},
  'datos_propuestos': {'apellidos': 'Condori Vargas'},
  'motivo_rechazo': rechazo,
  'creada_en': '2026-12-17T10:00:00Z',
  'resuelta_en': estado == 'pendiente' ? null : '2026-12-17T12:00:00Z',
};

void main() {
  test(
    'editar el nombre envía nombres y apellidos y Mis datos lo ve',
    () async {
      final red = EntornoRed();
      red.servidor.responder('PUT', '/api/cuenta/datos', cuerpo: _estadoJson());
      final estado = await DatosPersonalesRed(red.http).guardar(
        const DatosEditables(nombres: 'Rosa', apellidos: 'Condori Vargas'),
      );
      expect(red.servidor.peticiones.single.cuerpo, {
        'nombres': 'Rosa',
        'apellidos': 'Condori Vargas',
      });
      expect(estado.datos.nombreCompleto, 'Rosa Condori Vargas');

      final demo = _demo();
      final misDatos = MisDatosDemo.cliente(personales: () => demo.actual);
      await demo.guardar(const DatosEditables(nombres: 'Ana'));
      final primero = (await misDatos.cargar()).grupos.first.datos.first;
      expect(primero.valor, startsWith('Ana '));
    },
  );

  group('DatosPersonalesRed (contrato)', () {
    late EntornoRed e;
    late DatosPersonalesRed repo;

    setUp(() {
      e = EntornoRed();
      repo = DatosPersonalesRed(MarketplaceHttp(e.api));
    });

    test('está disponible', () => expect(repo.disponible, isTrue));

    test('200: mapea datos, banderas y la solicitud rechazada', () async {
      e.servidor.responder(
        'GET',
        '/api/cuenta/datos',
        cuerpo: _estadoJson(
          solicitud: _solicitudJson(estado: 'rechazada', rechazo: 'Ilegible'),
        ),
      );
      final r = await repo.cargar();
      expect(r.datos.nombres, 'Rosa');
      expect(r.datos.apellidos, 'Condori Vargas');
      expect(
        r.datos.documento,
        const DocumentoIdentidad(
          tipo: TipoDocumentoIdentidad.licenciaConducir,
          numero: '7654321',
        ),
      );
      expect(r.datos.correoVerificado, isTrue);
      expect(r.datos.telefonoVerificado, isFalse);
      expect(r.puedeEditar, isFalse);
      expect(r.puedeSolicitar, isTrue);
      expect(r.solicitud!.estado, EstadoSolicitudCambio.rechazada);
      expect(r.solicitud!.motivoRechazo, 'Ilegible');
      expect(r.solicitud!.datosPropuestos.apellidos, 'Condori Vargas');
      expect(r.solicitud!.resuelta, isNotNull);
    });

    test('200 sin solicitud ni persona', () async {
      e.servidor.responder(
        'GET',
        '/api/cuenta/datos',
        cuerpo: {
          'datos': {
            'nombres': null,
            'apellidos': null,
            'documento_identidad': null,
            'nombre_completo': 'Rosa',
            'correo': null,
            'correo_verificado': false,
            'telefono': '+59170012345',
            'telefono_verificado': true,
          },
          'puede_editar': true,
          'edicion_usada_en': null,
          'puede_solicitar': false,
          'solicitud': null,
        },
      );
      final r = await repo.cargar();
      expect(r.datos.documento, isNull);
      expect(r.puedeEditar, isTrue);
      expect(r.solicitud, isNull);
    });

    test('PUT envía nombres, apellidos y documento y lee el estado', () async {
      e.servidor.responder(
        'PUT',
        '/api/cuenta/datos',
        cuerpo: _estadoJson(puedeSolicitar: true),
      );
      final r = await repo.guardar(
        const DatosEditables(
          nombres: 'Rosa',
          apellidos: 'Condori Vargas',
          documento: DocumentoIdentidad(
            tipo: TipoDocumentoIdentidad.pasaporte,
            numero: 'P123',
          ),
        ),
      );
      expect(r.puedeEditar, isFalse);
      expect(e.servidor.de('PUT', '/api/cuenta/datos').single.cuerpo, {
        'nombres': 'Rosa',
        'apellidos': 'Condori Vargas',
        'documento_identidad': {'tipo': 'pasaporte', 'numero': 'P123'},
      });
    });

    test('PUT 409 requiere_solicitud llega con su código', () async {
      e.servidor.responder(
        'PUT',
        '/api/cuenta/datos',
        codigo: 409,
        cuerpo: {
          'message': 'Tu cuenta está aprobada.',
          'codigo': 'requiere_solicitud',
        },
      );
      await expectLater(
        repo.guardar(const DatosEditables(nombres: 'Rosa')),
        throwsA(
          isA<OperacionRechazada>()
              .having((x) => x.codigo, 'codigo', 409)
              .having((x) => x.motivo, 'motivo', 'requiere_solicitud'),
        ),
      );
    });

    test('PUT 422 documento_en_uso trae el mensaje', () async {
      e.servidor.responder(
        'PUT',
        '/api/cuenta/datos',
        codigo: 422,
        cuerpo: {
          'message': 'Ese documento ya está registrado.',
          'codigo': 'documento_en_uso',
          'errors': {
            'documento_identidad.numero': ['Ese documento ya está registrado.'],
          },
        },
      );
      await expectLater(
        repo.guardar(const DatosEditables(nombres: 'Rosa')),
        throwsA(
          isA<OperacionRechazada>()
              .having((x) => x.codigo, 'codigo', 422)
              .having((x) => x.motivo, 'motivo', 'documento_en_uso'),
        ),
      );
    });

    test('POST solicitud: envía motivo y solo lo que cambia (201)', () async {
      e.servidor.responder(
        'POST',
        '/api/cuenta/datos/solicitudes',
        codigo: 201,
        cuerpo: {'solicitud': _solicitudJson()},
      );
      final s = await repo.solicitarCambio(
        motivo: 'Mi segundo apellido está mal escrito en el registro.',
        datos: const DatosEditables(apellidos: 'Condori Vargas'),
      );
      expect(s.id, '12');
      expect(s.estado, EstadoSolicitudCambio.pendiente);
      expect(
        e.servidor.de('POST', '/api/cuenta/datos/solicitudes').single.cuerpo,
        {
          'motivo': 'Mi segundo apellido está mal escrito en el registro.',
          'datos': {'apellidos': 'Condori Vargas'},
        },
      );
    });

    test('POST 409 solicitud_abierta y 422 sin_cambios', () async {
      e.servidor.responder(
        'POST',
        '/api/cuenta/datos/solicitudes',
        codigo: 409,
        cuerpo: {'message': 'Ya tienes una.', 'codigo': 'solicitud_abierta'},
      );
      await expectLater(
        repo.solicitarCambio(
          motivo: 'motivo suficiente',
          datos: const DatosEditables(nombres: 'R'),
        ),
        throwsA(
          isA<OperacionRechazada>().having(
            (x) => x.motivo,
            'motivo',
            'solicitud_abierta',
          ),
        ),
      );
      e.servidor.responder(
        'POST',
        '/api/cuenta/datos/solicitudes',
        codigo: 422,
        cuerpo: {'message': 'Sin cambios.', 'codigo': 'sin_cambios'},
      );
      await expectLater(
        repo.solicitarCambio(
          motivo: 'motivo suficiente',
          datos: const DatosEditables(nombres: 'R'),
        ),
        throwsA(
          isA<OperacionRechazada>()
              .having((x) => x.codigo, 'codigo', 422)
              .having((x) => x.motivo, 'motivo', 'sin_cambios'),
        ),
      );
    });

    test('sin red llega como SinConexion', () async {
      e.servidor.sinRed = true;
      await expectLater(repo.cargar(), throwsA(isA<SinConexion>()));
    });
  });

  group('DatosPersonalesDemo', () {
    test('sin aprobar edita sin límite; aprobada pide solicitud', () async {
      final libre = _demo();
      await libre.guardar(const DatosEditables(nombres: 'Rosa'));
      final r = await libre.guardar(const DatosEditables(nombres: 'Ana'));
      expect(r.datos.nombres, 'Ana');
      expect(r.puedeEditar, isTrue);

      final aprobada = _demo(puedeEditar: false);
      final tel = await aprobada.guardar(
        const DatosEditables(telefono: '+59170000000'),
      );
      expect(tel.datos.telefono, '+59170000000');
      await expectLater(
        aprobada.guardar(const DatosEditables(nombres: 'Ana')),
        throwsA(
          isA<OperacionRechazada>().having(
            (x) => x.motivo,
            'motivo',
            'requiere_solicitud',
          ),
        ),
      );
    });

    test('una sola solicitud pendiente a la vez', () async {
      final demo = _demo(puedeEditar: false);
      await demo.solicitarCambio(
        motivo: 'Mi apellido está mal escrito.',
        datos: const DatosEditables(apellidos: 'Antelo Vaca'),
      );
      await expectLater(
        demo.solicitarCambio(
          motivo: 'Otro cambio más.',
          datos: const DatosEditables(nombres: 'Hugo'),
        ),
        throwsA(isA<OperacionRechazada>()),
      );
    });
  });
}
