// A qué pantalla del operador lleva cada notificación o aviso. La decisión es
// lógica pura (`paraCarga`, `paraAviso`, `paraSolicitud`): sin widgets ni
// temporizadores.

import 'dart:async';

import 'package:agroya/l10n/app_localizations.dart';
import 'package:agroya/nucleo/cuenta/datos/data/datos_personales_demo.dart';
import 'package:agroya/nucleo/cuenta/datos/domain/datos_personales.dart';
import 'package:agroya/nucleo/cuenta/datos/domain/datos_personales_repositorio.dart';
import 'package:agroya/nucleo/cuenta/datos/presentation/editar_datos_pantalla.dart';
import 'package:agroya/nucleo/marketplace/dominio/falla.dart';
import 'package:agroya/nucleo/notificaciones/domain/aviso.dart';
import 'package:agroya/nucleo/notificaciones/domain/destino_aviso.dart';
import 'package:agroya/operador/negociacion/domain/negociacion.dart';
import 'package:agroya/operador/negociacion/presentation/enrutador_operador.dart';
import 'package:agroya/operador/negociacion/domain/negociacion_repositorios.dart';
import 'package:decimal/decimal.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';

Aviso _aviso(String tipo, {String recurso = 'solicitud', int id = 4}) => Aviso(
  id: 1,
  tipo: tipo,
  titulo: 'Aviso',
  recursoTipo: recurso,
  recursoId: id,
  leida: false,
  creadaEn: DateTime(2026, 11, 24),
);

SolicitudAbierta _solicitud(MiNegociacion mia) => SolicitudAbierta(
  id: 1,
  hectareas: Decimal.parse('10'),
  precioHaPropuesto: Decimal.parse('80'),
  ofertasVigentes: 0,
  miNegociacion: mia,
);

/// Registra qué solicitud se pidió al abrir; responde un rechazo para no
/// montar pantallas que no son de esta prueba.
class _Mercado extends Fake implements MercadoRepositorio {
  final detalles = <int>[];

  @override
  Future<SolicitudAbierta> detalle(int id) async {
    detalles.add(id);
    throw const OperacionRechazada('sin red', codigo: 500);
  }
}

void main() {
  group('carga de una notificación del sistema', () {
    test('solicitud nueva abre el detalle de esa solicitud', () {
      expect(
        EnrutadorOperador.paraCarga(const DestinoAviso('solicitud', 12)),
        PantallaDestino.detalleSolicitud,
      );
    });

    test('la carga con tipo y estado sigue abriendo la solicitud', () {
      final destino = DestinoAviso.deCarga(
        'solicitud:7?t=mensaje_nuevo&e=en_ejecucion',
      );
      expect(destino?.esMensaje, isTrue);
      expect(destino?.estado, 'en_ejecucion');
      expect(
        EnrutadorOperador.paraCarga(destino!),
        PantallaDestino.detalleSolicitud,
      );
    });

    test('ticket abre el detalle del ticket de soporte', () {
      expect(
        EnrutadorOperador.paraCarga(const DestinoAviso('ticket', 5)),
        PantallaDestino.ticket,
      );
    });

    test('oferta y varias solicitudes cambian de pestaña', () {
      expect(
        EnrutadorOperador.paraCarga(const DestinoAviso('oferta', 9)),
        PantallaDestino.pestanaOfertas,
      );
      expect(
        EnrutadorOperador.paraCarga(const DestinoAviso('solicitudes', 0)),
        PantallaDestino.pestanaMapa,
      );
    });

    test('un tipo desconocido no abre nada', () {
      expect(
        EnrutadorOperador.paraCarga(const DestinoAviso('otro', 1)),
        PantallaDestino.ninguna,
      );
    });
  });

  group('aviso de la bandeja o de una alerta', () {
    test('contraoferta, retiro y adjudicación: la negociación', () {
      for (final tipo in [
        'oferta_recibida',
        'oferta_retirada',
        'solicitud_adjudicada',
      ]) {
        expect(
          EnrutadorOperador.paraAviso(_aviso(tipo)),
          PantallaDestino.negociacion,
          reason: tipo,
        );
      }
    });

    test('mensaje nuevo: el chat de esa solicitud', () {
      expect(
        EnrutadorOperador.paraAviso(_aviso('mensaje_nuevo')),
        PantallaDestino.chat,
      );
    });

    test('reclamo respondido: el reclamo; reporte revisado: nada', () {
      expect(
        EnrutadorOperador.paraAviso(_aviso('reclamo_respondido')),
        PantallaDestino.reclamo,
      );
      expect(
        EnrutadorOperador.paraCarga(
          const DestinoAviso(
            'solicitud',
            7,
            tipoDeAviso: 'reclamo_respondido',
            estado: 'finalizada',
          ),
        ),
        PantallaDestino.reclamo,
      );
      expect(
        EnrutadorOperador.paraAviso(_aviso('reporte_revisado')),
        PantallaDestino.ninguna,
      );
      expect(
        EnrutadorOperador.paraCarga(
          const DestinoAviso('solicitud', 7, tipoDeAviso: 'reporte_revisado'),
        ),
        PantallaDestino.ninguna,
      );
    });

    test('ticket respondido: el ticket', () {
      expect(
        EnrutadorOperador.paraAviso(
          _aviso('ticket_respondido', recurso: 'ticket', id: 3),
        ),
        PantallaDestino.ticket,
      );
    });
  });

  group('solicitud leída del servidor', () {
    test('sin oferta del operador: el detalle', () {
      expect(
        EnrutadorOperador.paraSolicitud(_solicitud(MiNegociacion.ninguna)),
        PantallaDestino.detalleSolicitud,
      );
    });

    test('con negociación del operador: su negociación', () {
      for (final mia in [MiNegociacion.vigente, MiNegociacion.cerrada]) {
        expect(
          EnrutadorOperador.paraSolicitud(_solicitud(mia)),
          PantallaDestino.negociacion,
        );
      }
    });
  });

  group('paraEstado', () {
    test('mapea el estado del servidor a la pantalla', () {
      expect(
        EnrutadorOperador.paraEstado('con_ofertas'),
        PantallaDestino.negociacion,
      );
      for (final e in [
        'adjudicada',
        'en_ejecucion',
        'finalizada',
        'cancelada',
      ]) {
        expect(EnrutadorOperador.paraEstado(e), PantallaDestino.trabajo);
      }
      expect(
        EnrutadorOperador.paraEstado('rescindida'),
        PantallaDestino.trabajo,
      );
    });

    test('un mensaje abre el chat y sin estado se prueba la solicitud', () {
      expect(
        EnrutadorOperador.paraEstado('adjudicada', esMensaje: true),
        PantallaDestino.chat,
      );
      expect(
        EnrutadorOperador.paraEstado(null),
        PantallaDestino.detalleSolicitud,
      );
    });
  });

  group('alarma de nueva solicitud', () {
    testWidgets(
      'tocarla abre directo el detalle de esa solicitud, aunque traiga estado',
      (tester) async {
        final mercado = _Mercado();
        late EnrutadorOperador enrutador;
        await tester.pumpWidget(
          RepositoryProvider<MercadoRepositorio>.value(
            value: mercado,
            child: MaterialApp(
              localizationsDelegates: AppLocalizations.localizationsDelegates,
              supportedLocales: AppLocalizations.supportedLocales,
              home: Scaffold(
                body: Builder(
                  builder: (context) {
                    enrutador = EnrutadorOperador(
                      contexto: () => context,
                      irAPestana: (_) {},
                    );
                    return const SizedBox();
                  },
                ),
              ),
            ),
          ),
        );

        // El push de la alarma trae el estado `abierta`, que en otros avisos
        // lleva a la negociación: aquí va al detalle de la solicitud.
        await enrutador.abrir(
          const DestinoAviso(
            'solicitud',
            42,
            tipoDeAviso: 'nueva_solicitud_abierta',
            estado: 'abierta',
          ),
        );
        expect(mercado.detalles, [42]);

        // Sin ser la alarma, `abierta` va a la negociación (la decisión pura
        // de siempre) y no al detalle.
        expect(
          EnrutadorOperador.paraEstado('abierta'),
          PantallaDestino.negociacion,
        );
      },
    );
  });

  group('cambio del dron principal (ADR 0064)', () {
    test('el push y el aviso de la bandeja llevan a «Mis drones»', () {
      expect(
        EnrutadorOperador.paraCarga(
          DestinoAviso.deCarga('dron:7?t=dron_principal_cambiado')!,
        ),
        PantallaDestino.misDrones,
      );
      expect(
        EnrutadorOperador.paraAviso(
          _aviso('dron_principal_cambiado', recurso: 'dron', id: 7),
        ),
        PantallaDestino.misDrones,
      );
    });

    testWidgets('usa la misma entrada que el Perfil; un tipo desconocido no '
        'abre nada ni falla', (tester) async {
      var abiertos = 0;
      late EnrutadorOperador enrutador;
      await tester.pumpWidget(
        Builder(
          builder: (context) {
            enrutador = EnrutadorOperador(
              contexto: () => context,
              irAPestana: (_) {},
              abrirDrones: () => abiertos++,
            );
            return const SizedBox();
          },
        ),
      );
      await enrutador.abrirAviso(
        _aviso('dron_principal_cambiado', recurso: 'dron', id: 7),
      );
      expect(abiertos, 1);
      await enrutador.abrirAviso(_aviso('tipo_futuro', recurso: 'otro'));
      expect(abiertos, 1);
    });
  });

  group('solicitud de cambio de datos resuelta', () {
    test('la carga y el aviso de la bandeja llevan a «Mis datos»', () {
      expect(
        EnrutadorOperador.paraCarga(
          DestinoAviso.deCarga('solicitud_cambio_datos:12')!,
        ),
        PantallaDestino.datosPersonales,
      );
      expect(
        EnrutadorOperador.paraAviso(
          _aviso('cambio_de_datos_aprobado', recurso: 'solicitud_cambio_datos'),
        ),
        PantallaDestino.datosPersonales,
      );
    });

    testWidgets('tocarla abre «Mis datos» con lo que dice el servidor', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(412, 1400);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final repo = DatosPersonalesDemo(
        const DatosPersonales(
          nombres: 'Rosa',
          apellidos: 'Condori',
          nombreCompleto: 'Rosa Condori',
          documento: DocumentoIdentidad(
            tipo: TipoDocumentoIdentidad.ci,
            numero: '7654321',
          ),
          correo: 'rosa@correo.test',
          correoVerificado: true,
          telefono: '+59170012345',
          telefonoVerificado: true,
        ),
        puedeEditar: false,
        solicitud: SolicitudCambio(
          id: '12',
          estado: EstadoSolicitudCambio.aprobada,
          motivo: 'Mi apellido está mal escrito.',
          datosAnteriores: const DatosEditables(apellidos: 'Condori'),
          datosPropuestos: const DatosEditables(apellidos: 'Condori Vargas'),
          creada: DateTime(2026, 12, 17),
        ),
        latencia: Duration.zero,
      );
      late EnrutadorOperador enrutador;
      await tester.pumpWidget(
        RepositoryProvider<DatosPersonalesRepositorio>.value(
          value: repo,
          child: MaterialApp(
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            locale: const Locale('es'),
            home: Scaffold(
              body: Builder(
                builder: (context) {
                  enrutador = EnrutadorOperador(
                    contexto: () => context,
                    irAPestana: (_) {},
                  );
                  return const SizedBox();
                },
              ),
            ),
          ),
        ),
      );

      unawaited(
        enrutador.abrirAviso(
          _aviso('cambio_de_datos_aprobado', recurso: 'solicitud_cambio_datos'),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.byType(EditarDatosPantalla), findsOneWidget);
    });
  });
}
