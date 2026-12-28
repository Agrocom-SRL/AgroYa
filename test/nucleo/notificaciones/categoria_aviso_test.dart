import 'dart:io';

import 'package:agroya/nucleo/notificaciones/domain/aviso.dart';
import 'package:agroya/nucleo/notificaciones/domain/canal_aviso.dart';
import 'package:agroya/nucleo/notificaciones/domain/categoria_aviso.dart';
import 'package:agroya/nucleo/notificaciones/domain/fuente_de_push.dart';
import 'package:agroya/nucleo/notificaciones/domain/textos_canal.dart';
import 'package:agroya/nucleo/notificaciones/notificador_local.dart';
import 'package:agroya/l10n/app_localizations_es.dart';
import 'package:flutter/material.dart' show Icons;
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('catálogo (ADR 0072 de agroya-web)', () {
    test('canal de Android, sonido y alarma por categoría', () {
      final esperado = {
        'nuevas_solicitudes': (
          'nuevas_solicitudes_v2',
          'agroya_nueva_solicitud',
        ),
        'ofertas_recibidas': ('ofertas_v2', 'agroya_oferta'),
        'estado_de_mis_ofertas': ('estado_de_mis_ofertas_v1', null),
        'cambios_de_solicitud': ('cambios_de_solicitud_v1', null),
        'adjudicacion': ('adjudicacion_v1', 'agroya_oferta'),
        'cancelaciones': ('cancelaciones_v1', 'agroya_rescision'),
        'rescisiones': ('rescisiones_v1', 'agroya_rescision'),
        'mensajes': ('mensajes_v2', 'agroya_mensaje'),
        'trabajo': ('trabajo_v1', null),
        'cuenta': ('cuenta', null),
        'soporte': ('soporte_v1', null),
      };
      expect(CategoriaAviso.values.map((c) => c.id), esperado.keys);
      for (final c in CategoriaAviso.values) {
        expect((c.canalAndroid, c.sonido), esperado[c.id], reason: c.id);
      }
      expect(CategoriaAviso.values.where((c) => c.alarma), [
        CategoriaAviso.nuevasSolicitudes,
      ]);
      expect(CategoriaAviso.values.where((c) => c.critica), [
        CategoriaAviso.cuenta,
      ]);
      expect(CategoriaAviso.mensajes.sonidoIos, 'agroya_mensaje.caf');
      expect(CategoriaAviso.trabajo.sonidoIos, isNull);
    });

    test('el cliente no tiene las categorías del operador', () {
      final cliente = CategoriaAviso.deApp(operador: false);
      expect(cliente, isNot(contains(CategoriaAviso.nuevasSolicitudes)));
      expect(cliente, isNot(contains(CategoriaAviso.cambiosDeSolicitud)));
      expect(CategoriaAviso.deApp(operador: true), CategoriaAviso.values);
    });

    test('cada tipo de aviso cae en su categoría', () {
      const casos = {
        'nueva_solicitud_abierta': CategoriaAviso.nuevasSolicitudes,
        'oferta_recibida': CategoriaAviso.ofertasRecibidas,
        'oferta_creada': CategoriaAviso.ofertasRecibidas,
        'oferta_rechazada': CategoriaAviso.estadoDeMisOfertas,
        'oferta_vencida': CategoriaAviso.estadoDeMisOfertas,
        'precio_cambiado': CategoriaAviso.cambiosDeSolicitud,
        'solicitud_editada': CategoriaAviso.cambiosDeSolicitud,
        'solicitud_adjudicada': CategoriaAviso.adjudicacion,
        'solicitud_cancelada': CategoriaAviso.cancelaciones,
        'solicitud_rescindida': CategoriaAviso.rescisiones,
        'solicitud_republicada': CategoriaAviso.rescisiones,
        'penalizacion_resuelta': CategoriaAviso.rescisiones,
        'mensaje_nuevo': CategoriaAviso.mensajes,
        'solicitud_finalizada': CategoriaAviso.trabajo,
        'avance_registrado': CategoriaAviso.trabajo,
        'reprogramacion_propuesta': CategoriaAviso.trabajo,
        'ticket_respondido': CategoriaAviso.soporte,
        'reclamo_respondido': CategoriaAviso.soporte,
        'reporte_revisado': CategoriaAviso.soporte,
        'documento_aprobado': CategoriaAviso.cuenta,
        'dron_principal_cambiado': CategoriaAviso.cuenta,
        'tipo_que_no_existe': CategoriaAviso.cuenta,
      };
      casos.forEach((tipo, categoria) {
        expect(CategoriaAviso.deTipo(tipo), categoria, reason: tipo);
      });
    });

    test('el cambio de dron principal es un tipo conocido, con su ícono', () {
      expect(CategoriaAviso.conoceElTipo('dron_principal_cambiado'), isTrue);
      Aviso aviso(String tipo) => Aviso(
        id: 1,
        tipo: tipo,
        titulo: 'x',
        recursoTipo: 'dron',
        recursoId: 7,
        leida: false,
        creadaEn: DateTime(2026, 12, 28),
      );
      expect(aviso('dron_principal_cambiado').icono, Icons.flight_rounded);
      // Un tipo que la app no conoce se muestra con el ícono de la cuenta.
      expect(aviso('tipo_futuro').icono, CanalAviso.cuenta.icono);
    });

    test('cada categoría tiene nombre y descripción para su canal', () {
      final textos = AppLocalizationsEs();
      for (final c in CategoriaAviso.values) {
        expect(c.nombre(textos), isNotEmpty, reason: c.id);
        expect(c.descripcion(textos), isNotEmpty, reason: c.id);
      }
    });
  });

  group('push: categoría con compatibilidad hacia atrás', () {
    MensajePush? push(Map<String, dynamic> datos) => MensajePush.deDatos({
      'recurso_tipo': 'solicitud',
      'recurso_id': '5',
      ...datos,
    });

    test('data.categoria manda sobre todo lo demás', () {
      expect(
        push({
          'categoria': 'rescisiones',
          'canal': 'ofertas',
          'tipo': 'oferta_recibida',
        })!.categoria,
        CategoriaAviso.rescisiones,
      );
    });

    test('sin categoría, el tipo conocido la deduce', () {
      expect(
        push({'canal': 'ofertas', 'tipo': 'solicitud_rescindida'})!.categoria,
        CategoriaAviso.rescisiones,
      );
    });

    test('con data.canal viejo y sin categoría ni tipo, mapea al canal', () {
      final casos = {
        'nuevas_solicitudes': CategoriaAviso.nuevasSolicitudes,
        'ofertas': CategoriaAviso.ofertasRecibidas,
        'mensajes': CategoriaAviso.mensajes,
        'cuenta': CategoriaAviso.cuenta,
      };
      casos.forEach((canal, categoria) {
        expect(push({'canal': canal})!.categoria, categoria, reason: canal);
        // Un tipo que la app no conoce no pisa al canal.
        expect(
          push({'canal': canal, 'tipo': 'tipo_futuro'})!.categoria,
          categoria,
          reason: canal,
        );
      });
    });

    test('sin nada, cae en cuenta y se muestra', () {
      expect(push({})!.categoria, CategoriaAviso.cuenta);
      expect(
        push({'categoria': 'una_nueva'})!.categoria,
        CategoriaAviso.cuenta,
      );
    });

    test('data.alarma == "1" marca la alarma; lo demás no', () {
      expect(push({'alarma': '1'})!.alarma, isTrue);
      expect(push({'alarma': 1})!.alarma, isTrue);
      expect(push({'alarma': '0'})!.alarma, isFalse);
      expect(push({})!.alarma, isFalse);
    });

    test('el modo solo datos trae título y cuerpo', () {
      final m = push({'alarma': '1', 'titulo': 'Nueva', 'cuerpo': '12 ha'})!;
      expect((m.titulo, m.cuerpo), ('Nueva', '12 ha'));
    });

    test(
      'la familia vieja sigue existiendo para los filtros de la bandeja',
      () {
        expect(
          CanalAviso.deTipo('nueva_solicitud_abierta'),
          CanalAviso.nuevasSolicitudes,
        );
      },
    );
  });

  group('detalles de la notificación', () {
    final textos = AppLocalizationsEs();

    test(
      'alarma: pantalla completa, uso alarma, sonido largo, bucle y tope',
      () {
        final d = DetallesDeAviso.android(
          CategoriaAviso.nuevasSolicitudes,
          textos,
        );
        expect(d.channelId, 'nuevas_solicitudes_v2');
        expect(d.fullScreenIntent, isTrue);
        expect(d.category, AndroidNotificationCategory.alarm);
        expect(d.audioAttributesUsage, AudioAttributesUsage.alarm);
        expect(d.importance, Importance.max);
        expect(
          (d.sound! as RawResourceAndroidNotificationSound).sound,
          'agroya_nueva_solicitud',
        );
        // FLAG_INSISTENT repite el sonido; el tope es de 60 s.
        expect(d.additionalFlags, [4]);
        expect(d.timeoutAfter, 60000);
        expect(d.actions!.single.id, accionOmitirAlarma);
        expect(d.actions!.single.showsUserInterface, isFalse);
        expect(d.actions!.single.cancelNotification, isFalse);
      },
    );

    test('alarma omitida: canal mudo, sin pantalla completa ni acciones', () {
      final d = DetallesDeAviso.android(
        CategoriaAviso.nuevasSolicitudes,
        textos,
        silencioso: true,
      );
      expect(d.channelId, canalAlarmaOmitida);
      expect(d.playSound, isFalse);
      expect(d.silent, isTrue);
      expect(d.fullScreenIntent, isFalse);
      expect(d.actions, isNull);
      expect(d.timeoutAfter, isNull);
    });

    test('sin vibración de la cuenta suena sin vibrar; la alarma vibra', () {
      final oferta = DetallesDeAviso.android(
        CategoriaAviso.ofertasRecibidas,
        textos,
        vibrar: false,
      );
      expect(oferta.playSound, isTrue);
      expect(oferta.enableVibration, isFalse);
      final alarma = DetallesDeAviso.android(
        CategoriaAviso.nuevasSolicitudes,
        textos,
        vibrar: false,
      );
      expect(alarma.enableVibration, isTrue);
      expect(alarma.fullScreenIntent, isTrue);
    });

    test('un aviso común suena con el sonido de su categoría', () {
      final d = DetallesDeAviso.android(CategoriaAviso.mensajes, textos);
      expect(d.channelId, 'mensajes_v2');
      expect(d.fullScreenIntent, isFalse);
      expect(d.audioAttributesUsage, AudioAttributesUsage.notification);
      expect(
        (d.sound! as RawResourceAndroidNotificationSound).sound,
        'agroya_mensaje',
      );
      expect(d.timeoutAfter, isNull);
      expect(d.actions, isNull);
      // Sin sonido propio, el del sistema.
      expect(
        DetallesDeAviso.android(CategoriaAviso.trabajo, textos).sound,
        isNull,
      );
    });

    test('un aviso con sonido propio de la app sale mudo', () {
      final d = DetallesDeAviso.android(
        CategoriaAviso.mensajes,
        textos,
        silencioso: true,
      );
      expect(d.playSound, isFalse);
      expect(d.enableVibration, isFalse);
      expect(d.channelId, 'mensajes_v2');
    });

    test('iOS: la alarma es time-sensitive y lleva su .caf', () {
      final alarma = DetallesDeAviso.ios(CategoriaAviso.nuevasSolicitudes);
      expect(alarma.interruptionLevel, InterruptionLevel.timeSensitive);
      expect(alarma.sound, 'agroya_nueva_solicitud.caf');
      expect(alarma.categoryIdentifier, 'nuevas_solicitudes');
      final oferta = DetallesDeAviso.ios(CategoriaAviso.ofertasRecibidas);
      expect(oferta.interruptionLevel, InterruptionLevel.active);
      expect(oferta.sound, 'agroya_oferta.caf');
      expect(DetallesDeAviso.ios(CategoriaAviso.cuenta).sound, isNull);
      expect(
        DetallesDeAviso.ios(
          CategoriaAviso.mensajes,
          silencioso: true,
        ).presentSound,
        isFalse,
      );
    });

    test('la familia vieja usa la categoría por defecto de su canal', () {
      expect(
        DetallesDeAviso.deCanal(CanalAviso.ofertas),
        CategoriaAviso.ofertasRecibidas,
      );
      expect(
        DetallesDeAviso.deCanal(CanalAviso.nuevasSolicitudes),
        CategoriaAviso.nuevasSolicitudes,
      );
    });
  });

  group('recursos de sonido', () {
    // Cada sonido que el catálogo nombra existe en Android y en iOS: sin el
    // archivo el canal caería en el sonido del sistema sin avisar.
    for (final c in CategoriaAviso.values.where((c) => c.sonido != null)) {
      test('${c.sonido} para ${c.id}', () {
        final android = [
          'android/app/src/main/res/raw/${c.sonido}.wav',
          'android/app/src/operador/res/raw/${c.sonido}.wav',
        ];
        expect(
          android.where((r) => File(r).existsSync()),
          isNotEmpty,
          reason: 'falta el recurso de Android de ${c.sonido}',
        );
        expect(File('ios/Runner/Sonidos/${c.sonidoIos}').existsSync(), isTrue);
        expect(
          File(
            'ios/Runner.xcodeproj/project.pbxproj',
          ).readAsStringSync().contains('${c.sonidoIos} in Resources'),
          isTrue,
          reason: '${c.sonidoIos} no está en el target Runner',
        );
      });
    }

    test('la alarma solo se empaqueta en el operador', () {
      expect(
        File(
          'android/app/src/operador/res/raw/agroya_nueva_solicitud.wav',
        ).existsSync(),
        isTrue,
      );
      expect(
        File(
          'android/app/src/main/res/raw/agroya_nueva_solicitud.wav',
        ).existsSync(),
        isFalse,
      );
    });

    test('los nombres de recurso son válidos en Android (minúsculas)', () {
      for (final c in CategoriaAviso.values.where((c) => c.sonido != null)) {
        expect(c.sonido, matches(RegExp(r'^[a-z][a-z0-9_]*$')));
      }
    });
  });
}
