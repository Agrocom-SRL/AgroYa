// Datos personales (ADR 0051 de la app, ADR 0088 de agroya-web): la versión
// de red contra el contrato (200, 409, 422 y sin red), la demo, el cubit y
// la pantalla en cada estado que decide el servidor.

import 'package:agroya/l10n/app_localizations.dart';
import 'package:agroya/nucleo/api/marketplace_http.dart';
import 'package:agroya/nucleo/cuenta/datos/data/datos_personales_demo.dart';
import 'package:agroya/nucleo/cuenta/datos/data/datos_personales_red.dart';
import 'package:agroya/nucleo/cuenta/datos/domain/datos_personales.dart';
import 'package:agroya/nucleo/cuenta/datos/domain/datos_personales_repositorio.dart';
import 'package:agroya/nucleo/cuenta/datos/presentation/datos_personales_cubit.dart';
import 'package:agroya/nucleo/cuenta/datos/presentation/datos_personales_pantalla.dart';
import 'package:agroya/nucleo/cuenta/presentation/secciones_cuenta_perfil.dart';
import 'package:agroya/nucleo/marketplace/dominio/falla.dart';
import 'package:agroya/nucleo/ui/paleta_campo.dart';
import 'package:agroya/nucleo/ui/tema_campo.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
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

SolicitudCambio _solicitud(EstadoSolicitudCambio estado, {String? rechazo}) =>
    SolicitudCambio(
      id: '12',
      estado: estado,
      motivo: 'Mi apellido está mal escrito.',
      datosAnteriores: const DatosEditables(apellidos: 'Antelo'),
      datosPropuestos: const DatosEditables(apellidos: 'Antelo Vaca'),
      motivoRechazo: rechazo,
      creada: DateTime(2026, 12, 17),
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

Future<void> _abrir(
  WidgetTester tester,
  DatosPersonalesRepositorio repo,
) async {
  tester.view.physicalSize = const Size(412, 1400);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    RepositoryProvider<DatosPersonalesRepositorio>.value(
      value: repo,
      child: MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        locale: const Locale('es'),
        theme: AgrocomThemeCampo.construir(modo: ModoVisualCampo.claro),
        home: const DatosPersonalesPantalla(),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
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
      expect(r.edicionUsadaEn, isNotNull);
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
      final r = await repo.editarUnaVez(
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

    test('PUT 409 edicion_agotada llega con su código', () async {
      e.servidor.responder(
        'PUT',
        '/api/cuenta/datos',
        codigo: 409,
        cuerpo: {
          'message': 'Ya usaste tu única edición de datos.',
          'codigo': 'edicion_agotada',
        },
      );
      await expectLater(
        repo.editarUnaVez(const DatosEditables(nombres: 'Rosa')),
        throwsA(
          isA<OperacionRechazada>()
              .having((x) => x.codigo, 'codigo', 409)
              .having((x) => x.motivo, 'motivo', 'edicion_agotada'),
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
        repo.editarUnaVez(const DatosEditables(nombres: 'Rosa')),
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
    test('una edición libre; la segunda se rechaza con 409', () async {
      final repo = _demo();
      final tras = await repo.editarUnaVez(
        const DatosEditables(nombres: 'Hugo A.'),
      );
      expect(tras.puedeEditar, isFalse);
      expect(tras.puedeSolicitar, isTrue);
      expect(tras.datos.nombres, 'Hugo A.');
      await expectLater(
        repo.editarUnaVez(const DatosEditables(nombres: 'X')),
        throwsA(
          isA<OperacionRechazada>().having((e) => e.codigo, 'codigo', 409),
        ),
      );
    });

    test('una sola solicitud pendiente a la vez', () async {
      final repo = _demo(puedeEditar: false);
      await repo.solicitarCambio(
        motivo: 'mi apellido está mal',
        datos: const DatosEditables(apellidos: 'Antelo Vaca'),
      );
      expect((await repo.cargar()).puedeSolicitar, isFalse);
      await expectLater(
        repo.solicitarCambio(
          motivo: 'otra vez lo mismo',
          datos: const DatosEditables(apellidos: 'Otro'),
        ),
        throwsA(
          isA<OperacionRechazada>().having(
            (e) => e.motivo,
            'motivo',
            'solicitud_abierta',
          ),
        ),
      );
    });
  });

  group('DatosPersonalesCubit', () {
    test('si otra sesión ya gastó la edición, relee y lo avisa', () async {
      final repo = _demo(puedeEditar: false);
      final cubit = DatosPersonalesCubit(repo);
      await cubit.cargar();
      await cubit.guardar(const DatosEditables(nombres: 'X'));
      expect(cubit.state.resultado, ResultadoDatosPersonales.edicionAgotada);
      expect(cubit.state.datos!.puedeEditar, isFalse);
      await cubit.close();
    });
  });

  group('DatosPersonalesPantalla', () {
    testWidgets(
      'puede editar: aviso de única vez y confirma antes de guardar',
      (tester) async {
        await _abrir(tester, _demo());
        expect(find.byKey(const Key('datos-formulario')), findsOneWidget);
        expect(find.byKey(const Key('datos-nota-una-vez')), findsOneWidget);
        expect(find.byKey(const Key('datos-contacto')), findsOneWidget);
        await tester.enterText(
          find.byKey(const Key('datos-campo-apellidos')),
          'Antelo Vaca',
        );
        await tester.tap(find.byKey(const Key('datos-guardar')));
        await tester.pumpAndSettle();
        expect(find.byType(AlertDialog), findsOneWidget);
        await tester.tap(find.byKey(const Key('datos-confirmar')));
        await tester.pumpAndSettle();
        expect(find.byKey(const Key('datos-formulario')), findsNothing);
        expect(find.text('Antelo Vaca'), findsOneWidget);
        expect(find.byKey(const Key('datos-solicitar-cambio')), findsOneWidget);
      },
    );

    testWidgets('ya editó: solicita un cambio con campos y motivo', (
      tester,
    ) async {
      final repo = _demo(puedeEditar: false);
      await _abrir(tester, repo);
      expect(find.byKey(const Key('datos-aviso-ya-editado')), findsOneWidget);
      await tester.tap(find.byKey(const Key('datos-solicitar-cambio')));
      await tester.pumpAndSettle();
      // Sin elegir un dato no se envía.
      await tester.tap(find.byKey(const Key('solicitar-cambio-enviar')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('solicitar-cambio-error')), findsOneWidget);
      await tester.tap(
        find.byKey(const ValueKey('opcion-CampoEditable.apellidos')),
      );
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byKey(const Key('datos-campo-apellidos')),
        'Antelo Vaca',
      );
      await tester.enterText(
        find.byKey(const Key('solicitar-cambio-motivo')),
        'Mi apellido está mal escrito.',
      );
      await tester.tap(find.byKey(const Key('solicitar-cambio-enviar')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('solicitar-cambio-listo')));
      await tester.pumpAndSettle();
      expect(
        find.byKey(const Key('datos-solicitud-pendiente')),
        findsOneWidget,
      );
      expect(find.byKey(const Key('datos-solicitar-cambio')), findsNothing);
    });

    testWidgets('solicitud pendiente: su estado y lo propuesto, sin botón', (
      tester,
    ) async {
      await _abrir(
        tester,
        _demo(
          puedeEditar: false,
          solicitud: _solicitud(EstadoSolicitudCambio.pendiente),
        ),
      );
      expect(
        find.byKey(const Key('datos-solicitud-pendiente')),
        findsOneWidget,
      );
      expect(
        find.byKey(const Key('datos-solicitud-propuesta')),
        findsOneWidget,
      );
      expect(find.text('Antelo Vaca'), findsOneWidget);
      expect(find.byKey(const Key('datos-solicitar-cambio')), findsNothing);
    });

    testWidgets('solicitud rechazada: muestra el motivo y deja pedir otra', (
      tester,
    ) async {
      await _abrir(
        tester,
        _demo(
          puedeEditar: false,
          solicitud: _solicitud(
            EstadoSolicitudCambio.rechazada,
            rechazo: 'El documento no coincide.',
          ),
        ),
      );
      expect(
        find.byKey(const Key('datos-solicitud-rechazada')),
        findsOneWidget,
      );
      expect(find.textContaining('El documento no coincide.'), findsOneWidget);
      expect(find.byKey(const Key('datos-solicitar-cambio')), findsOneWidget);
    });
  });

  group('Mi cuenta del perfil', () {
    testWidgets('ofrece «Datos personales» si la app compuso el repositorio', (
      tester,
    ) async {
      Future<void> abrir(DatosPersonalesRepositorio? repo) async {
        Widget app = MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          locale: const Locale('es'),
          home: Scaffold(
            body: Builder(
              builder: (context) => ListView(
                children: SeccionesCuentaPerfil.filasMiCuenta(context),
              ),
            ),
          ),
        );
        if (repo != null) {
          app = RepositoryProvider<DatosPersonalesRepositorio>.value(
            value: repo,
            child: app,
          );
        }
        await tester.pumpWidget(app);
        await tester.pumpAndSettle();
      }

      await abrir(_demo());
      expect(find.byKey(const Key('perfil-datos-personales')), findsOneWidget);
      await abrir(null);
      expect(find.byKey(const Key('perfil-datos-personales')), findsNothing);
    });
  });
}
