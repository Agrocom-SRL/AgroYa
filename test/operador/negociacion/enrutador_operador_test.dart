// A qué pantalla del operador lleva cada notificación o aviso. La decisión es
// lógica pura (`paraCarga`, `paraAviso`, `paraSolicitud`): sin widgets ni
// temporizadores.

import 'package:agroya/nucleo/notificaciones/domain/aviso.dart';
import 'package:agroya/nucleo/notificaciones/domain/destino_aviso.dart';
import 'package:agroya/operador/negociacion/domain/negociacion.dart';
import 'package:agroya/operador/negociacion/presentation/enrutador_operador.dart';
import 'package:decimal/decimal.dart';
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
}
