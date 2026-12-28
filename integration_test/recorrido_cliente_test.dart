// DESACTUALIZADO: usa ingreso con usuario y contraseña (`POST /api/auth/token`),
// que ya no existe; las apps entran con el celular y un código. No corre hasta
// que se reescriba. Ver docs/gestion/recorrido-visual.md.

// Recorrido visual del flavor cliente contra la API real (no la demo):
// acceso, publicar una solicitud, comparar ofertas, elegir operador, seguir el
// contrato (chat), trabajo terminado y calificación.
//
// La contraparte (los operadores que ofertan y ejecutan) actúa por la API con
// `Contraparte`. No corre en `bin/verify` ni en CI: necesita la API local con
// los datos demo y un simulador. Ver docs/gestion/recorrido-visual.md.
//
//   tool/recorrido_visual.sh cliente <simulador>
import 'package:agroya/cliente/app/app_cliente.dart';
import 'package:agroya/cliente/di/dependencias_cliente.dart';
import 'package:agroya/nucleo/api/api_client.dart';
import 'package:agroya/nucleo/auth/dispositivo_store.dart';
import 'package:agroya/nucleo/auth/token_store.dart';
import 'package:agroya/nucleo/entorno/api_base_url.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'ayuda_capturas.dart';
import 'contraparte_api.dart';
import 'package:agroya/nucleo/auth/acceso/data/onboarding_store.dart';

class _Memoria implements TokenStore, OnboardingStore {
  String? token;
  @override
  Future<String?> leerToken() async => token;
  @override
  Future<void> guardarToken(String t) async => token = t;
  @override
  Future<void> borrarToken() async => token = null;
  @override
  Future<bool> visto() async => true;
  @override
  Future<void> marcar() async {}
}

/// Vuelve atrás hasta ver la barra de pestañas del cliente.
Future<void> alInicio(WidgetTester t) async {
  for (var i = 0; i < 5; i++) {
    if (find.text('Solicitudes').evaluate().isNotEmpty) return;
    await atras(t);
  }
}

/// Abre el detalle de la solicitud [id] desde la pestaña Solicitudes.
Future<void> abrirSolicitud(WidgetTester t, int id) async {
  await alInicio(t);
  await tocar(t, find.text('Solicitudes').last, ms: 2500);
  await tocar(t, find.byKey(ValueKey('solicitud-$id')), ms: 2500);
}

void main() {
  binding;
  testWidgets('cliente conectado: del pedido a la calificación', (t) async {
    final marca = DateTime.now().millisecondsSinceEpoch % 100000;
    final rodrigo = await Contraparte.ingresar('rodrigo.suarez');
    final carlos = await Contraparte.ingresar(
      'carlos.mamani',
      rol: 'proveedor',
    );
    final cliente = await Contraparte.ingresar('agro.sanrafael');
    int? solicitudId;

    final memoria = _Memoria();
    final api = ApiClient(baseUrl: apiBaseUrl, tokenStore: memoria);
    await t.pumpWidget(
      AppCliente(
        dependencias: DependenciasCliente.red(
          api: api,
          tokenStore: memoria,
          dispositivoStore: DispositivoStoreSeguro(),
          onboarding: memoria,
        ),
      ),
    );

    await paso('acceso', () async {
      await captura(t, 'cliente_01_acceso', ms: 3500);
      await escribir(
        t,
        find.byKey(const Key('login-usuario')),
        'agro.sanrafael',
      );
      await escribir(t, find.byKey(const Key('login-contrasena')), '0000');
      await esperar(t, 300);
      await tocar(t, find.byKey(const Key('login-ingresar')), ms: 3500);
      await captura(t, 'cliente_02_inicio');
      expect(memoria.token, isNotNull);
    });

    await paso('publicar solicitud', () async {
      await tocar(t, find.text('Solicitar').last, ms: 2500);
      await captura(t, 'cliente_03_publicar_lote', ms: 2000);
      await tocar(t, find.text('Lote Norte'));
      await captura(t, 'cliente_04_publicar_lote_elegido');
      await tocar(t, find.byKey(const ValueKey('solicitar-continuar')));
      await escribir(
        t,
        find.byKey(const ValueKey('solicitar-hectareas')),
        '60',
      );
      await tocar(t, find.byKey(const ValueKey('cultivo-Soya')));
      await tocar(t, find.byKey(const ValueKey('opcion-TipoTerreno.limpio')));
      await tocar(t, find.byKey(const ValueKey('opcion-Insecticida')));
      await captura(t, 'cliente_05_publicar_aplicacion');
      await tocar(t, find.byKey(const ValueKey('solicitar-continuar')));
      await tocar(t, find.byKey(const ValueKey('fecha-2')));
      await escribir(
        t,
        find.byKey(const ValueKey('solicitar-observaciones')),
        'Recorrido visual $marca',
      );
      await captura(t, 'cliente_06_publicar_cuando');
      await tocar(t, find.byKey(const ValueKey('solicitar-continuar')));
      await escribir(t, find.byKey(const ValueKey('solicitar-precio')), '118');
      await captura(t, 'cliente_07_publicar_precio');
      await tocar(
        t,
        find.byKey(const ValueKey('solicitar-continuar')),
        ms: 3500,
      );
      await captura(t, 'cliente_08_publicada');
      await tocar(t, find.byKey(const ValueKey('publicar-ver-solicitud')));
    });

    await paso('ofertas de los operadores', () async {
      final lista = await cliente.obtener('/api/solicitudes');
      solicitudId = (lista['solicitudes'] as List)
          .cast<Map>()
          .where((s) => '${s['observaciones']}'.contains('$marca'))
          .map((s) => s['id'] as int)
          .first;
      await rodrigo.ofertar(
        solicitudId!,
        precioHa: '125',
        nota: 'Dron T50, puedo ir esa mañana.',
      );
      await carlos.ofertar(solicitudId!);
    });

    await paso('ver y comparar ofertas', () async {
      await atras(t);
      await captura(t, 'cliente_09_inicio_con_ofertas', ms: 800);
      await abrirSolicitud(t, solicitudId!);
      await captura(t, 'cliente_10_solicitud_con_ofertas');
      await tocar(t, find.byKey(const ValueKey('ver-ofertas')), ms: 2500);
      await captura(t, 'cliente_11_ofertas', ms: 1500);
      await bajar(t, 500);
      await captura(t, 'cliente_12_ofertas_abajo');
      await bajar(t, -500);
    });

    int? ofertaElegida;
    await paso('contraofertar', () async {
      final ofertas =
          (await cliente.obtener(
                '/api/solicitudes/$solicitudId/ofertas',
              ))['ofertas']
              as List;
      // La de Rodrigo es la contraoferta de 125; la elegida es la suya.
      ofertaElegida =
          ofertas.cast<Map>().firstWhere(
                (o) => '${o['precio_ha']}'.startsWith('125'),
              )['id']
              as int;
      await tocar(t, find.byKey(ValueKey('contraofertar-$ofertaElegida')));
      await captura(t, 'cliente_13_contraofertar');
      await atras(t);
    });

    await paso('elegir operador', () async {
      await tocar(t, find.byKey(ValueKey('aceptar-$ofertaElegida')));
      await captura(t, 'cliente_14_confirmar_eleccion');
      await tocar(t, find.byKey(const ValueKey('confirmar-aceptar')), ms: 3000);
      await captura(t, 'cliente_15_operador_elegido');
    });

    await paso('el operador escribe', () async {
      await rodrigo.escribir(solicitudId!, 'Ya coordiné el primer tramo.');
    });

    await paso('seguimiento', () async {
      await abrirSolicitud(t, solicitudId!);
      await captura(t, 'cliente_16_solicitud_en_ejecucion');
      await tocar(t, find.byKey(const ValueKey('ver-seguimiento')), ms: 3000);
      await captura(t, 'cliente_17_contrato', ms: 1500);
    });

    await paso('chat', () async {
      await tocar(t, find.byKey(const ValueKey('abrir-chat')), ms: 2500);
      await captura(t, 'cliente_19_chat');
      await escribir(
        t,
        find.byKey(const ValueKey('chat-campo')),
        'Perfecto, gracias. Avísame al terminar.',
      );
      await tocar(t, find.byKey(const ValueKey('chat-enviar')), ms: 2000);
      await captura(t, 'cliente_20_chat_enviado');
      await atras(t);
    });

    await paso('trabajo terminado', () async {
      await tocar(t, find.byKey(const ValueKey('trabajo-terminado')), ms: 1500);
      await captura(t, 'cliente_21_confirmar_terminado');
      await tocar(
        t,
        find.byKey(const ValueKey('confirmar-terminado')),
        ms: 3000,
      );
      await captura(t, 'cliente_22_contrato_terminado', ms: 1500);
    });

    await paso('calificar', () async {
      await abrirSolicitud(t, solicitudId!);
      await tocar(t, find.byKey(const ValueKey('calificar')), ms: 2000);
      await captura(t, 'cliente_23_calificar');
      await tocar(t, find.bySemanticsLabel('5 estrellas'));
      await captura(t, 'cliente_24_calificar_estrellas');
      await tocar(
        t,
        find.byKey(const ValueKey('enviar-calificacion')),
        ms: 3000,
      );
      await captura(t, 'cliente_25_calificado');
    });

    await paso('cuenta', () async {
      await atras(t);
      await tocar(t, find.text('Cuenta').last, ms: 2000);
      await captura(t, 'cliente_26_cuenta');
    });

    expect(pasosFallidos, isEmpty, reason: pasosFallidos.join('\n'));
  });
}
