// A dónde lleva la notificación tocada en el cliente (push y bandeja): la
// solicitud de cambio de datos resuelta abre «Mis datos», que carga del
// servidor cada vez; un recurso desconocido no abre nada.

import 'package:agroya/cliente/inicio/presentation/abrir_bandeja_avisos.dart';
import 'package:agroya/l10n/app_localizations.dart';
import 'package:agroya/nucleo/cuenta/datos/domain/datos_personales.dart';
import 'package:agroya/nucleo/cuenta/datos/domain/datos_personales_repositorio.dart';
import 'package:agroya/nucleo/cuenta/datos/presentation/datos_personales_pantalla.dart';
import 'package:agroya/nucleo/notificaciones/domain/aviso.dart';
import 'package:agroya/nucleo/notificaciones/domain/destino_aviso.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';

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

/// Responde lo que tenga el «servidor» en cada carga y cuenta las cargas.
class _Servidor implements DatosPersonalesRepositorio {
  _Servidor(this.solicitud);

  SolicitudCambio solicitud;
  int cargas = 0;

  @override
  bool get disponible => true;

  @override
  Future<EstadoDatosPersonales> cargar() async {
    cargas++;
    return EstadoDatosPersonales(
      datos: _datos,
      puedeEditar: false,
      puedeSolicitar: solicitud.estado != EstadoSolicitudCambio.pendiente,
      solicitud: solicitud,
    );
  }

  @override
  Future<EstadoDatosPersonales> editarUnaVez(DatosEditables datos) =>
      throw UnimplementedError();

  @override
  Future<SolicitudCambio> solicitarCambio({
    required String motivo,
    required DatosEditables datos,
  }) => throw UnimplementedError();
}

Aviso _aviso(String recurso, {int id = 12}) => Aviso(
  id: 1,
  tipo: 'cambio_de_datos_rechazado',
  titulo: 'Aviso',
  recursoTipo: recurso,
  recursoId: id,
  leida: false,
  creadaEn: DateTime(2026, 12, 17),
);

Future<BuildContext> _montar(
  WidgetTester tester,
  DatosPersonalesRepositorio? repo,
) async {
  tester.view.physicalSize = const Size(412, 1400);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  late BuildContext contexto;
  Widget app = MaterialApp(
    localizationsDelegates: AppLocalizations.localizationsDelegates,
    supportedLocales: AppLocalizations.supportedLocales,
    locale: const Locale('es'),
    home: Scaffold(
      body: Builder(
        builder: (context) {
          contexto = context;
          return const SizedBox();
        },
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
  return contexto;
}

void main() {
  testWidgets('el push de la solicitud de cambio de datos abre «Mis datos» '
      'y muestra el rechazo con su motivo', (tester) async {
    final servidor = _Servidor(
      _solicitud(
        EstadoSolicitudCambio.rechazada,
        rechazo: 'El documento no coincide.',
      ),
    );
    final contexto = await _montar(tester, servidor);
    abrirDestinoDeNotificacion(
      contexto,
      DestinoAviso.deCarga('solicitud_cambio_datos:12')!,
    );
    await tester.pumpAndSettle();
    expect(find.byType(DatosPersonalesPantalla), findsOneWidget);
    expect(find.byKey(const Key('datos-solicitud-rechazada')), findsOneWidget);
    expect(find.textContaining('El documento no coincide.'), findsOneWidget);
  });

  testWidgets('el aviso de la bandeja abre «Mis datos» y recarga del servidor '
      'cada vez', (tester) async {
    final servidor = _Servidor(_solicitud(EstadoSolicitudCambio.pendiente));
    final contexto = await _montar(tester, servidor);
    abrirDestinoDeAviso(contexto, _aviso('solicitud_cambio_datos'));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('datos-solicitud-pendiente')), findsOneWidget);
    expect(servidor.cargas, 1);

    // El panel la aprobó mientras tanto: al volver a abrirla no queda el
    // estado viejo.
    Navigator.of(contexto).pop();
    await tester.pumpAndSettle();
    servidor.solicitud = _solicitud(EstadoSolicitudCambio.aprobada);
    abrirDestinoDeAviso(contexto, _aviso('solicitud_cambio_datos'));
    await tester.pumpAndSettle();
    expect(servidor.cargas, 2);
    expect(find.byKey(const Key('datos-solicitud-pendiente')), findsNothing);
    expect(find.byKey(const Key('datos-solicitud-aprobada')), findsOneWidget);
  });

  testWidgets('un recurso desconocido no abre nada', (tester) async {
    final servidor = _Servidor(_solicitud(EstadoSolicitudCambio.aprobada));
    final contexto = await _montar(tester, servidor);
    abrirDestinoDeNotificacion(contexto, const DestinoAviso('reclamo', 3));
    abrirDestinoDeAviso(contexto, _aviso('reclamo'));
    await tester.pumpAndSettle();
    expect(find.byType(DatosPersonalesPantalla), findsNothing);
    expect(servidor.cargas, 0);
  });

  testWidgets('sin datos personales compuestos no abre nada', (tester) async {
    final contexto = await _montar(tester, null);
    abrirDestinoDeNotificacion(
      contexto,
      const DestinoAviso('solicitud_cambio_datos', 12),
    );
    await tester.pumpAndSettle();
    expect(find.byType(DatosPersonalesPantalla), findsNothing);
  });
}
