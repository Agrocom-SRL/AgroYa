// DESACTUALIZADO: usa ingreso con usuario y contraseña (`POST /api/auth/token`),
// que ya no existe; las apps entran con el celular y un código. No corre hasta
// que se reescriba. Ver docs/gestion/recorrido-visual.md.

// Recorrido visual del flavor operador contra la API real (no la demo): mapa de
// solicitudes abiertas, detalle, contraoferta, aceptación del cliente y el
// contrato adjudicado hasta que el cliente lo da por terminado.
//
// La contraparte (el cliente que publica y elige) actúa por la API con
// `Contraparte`. No corre en `bin/verify` ni en CI: necesita la
// API local con los datos demo y un simulador. Ver
// docs/gestion/recorrido-visual.md.
//
//   tool/recorrido_visual.sh operador <simulador>
import 'package:agroya/operador/di/composicion_proveedor.dart';
import 'package:agroya/nucleo/flavor.dart';
import 'package:agroya/operador/acceso/presentation/app_proveedor.dart';
import 'package:agroya/operador/app/app_operador.dart';
import 'package:flutter_test/flutter_test.dart';

import 'ayuda_capturas.dart';
import 'contraparte_api.dart';

void main() {
  binding;
  testWidgets('operador conectado: del mapa al contrato terminado', (t) async {
    final marca = 120 + DateTime.now().millisecondsSinceEpoch % 40;
    final cliente = await Contraparte.ingresar('agro.sanrafael');
    final solicitudId = await cliente.publicarSolicitud(
      precioHa: '$marca',
      hectareas: '45',
      observaciones: 'Recorrido visual operador $marca',
    );

    final c = await componerProveedor(Flavor.operador);
    await t.pumpWidget(
      AppProveedor(
        proveedor: c.proveedor,
        acceso: c.acceso,
        selectorImagen: c.selectorImagen,
        construirShell: (context, alSalir) => ShellOperador(alSalir: alSalir),
      ),
    );

    await paso('acceso', () async {
      await captura(t, 'operador_01_acceso', ms: 3500);
      if (find.text('Entrar').evaluate().isNotEmpty) {
        await escribir(t, find.bySemanticsLabel('Usuario'), 'rodrigo.suarez');
        await escribir(t, find.bySemanticsLabel('Contraseña'), '0000');
        await esperar(t, 300);
        await tocar(t, find.text('Entrar').last, ms: 4000);
      }
      await captura(t, 'operador_02_mapa', ms: 2500);
    });

    await paso('mapa y solicitud abierta', () async {
      await bajar(t, 400);
      await captura(t, 'operador_03_mapa_lista');
      final tarjeta = find.bySemanticsLabel(RegExp('Bs $marca'));
      await tocar(t, tarjeta, ms: 2500);
      await captura(t, 'operador_04_solicitud_detalle', ms: 1500);
      await bajar(t, 500);
      await captura(t, 'operador_05_solicitud_detalle_abajo');
      await bajar(t, -500);
    });

    await paso('contraofertar', () async {
      await tocar(t, find.text('Contraofertar mi precio'), ms: 1500);
      await captura(t, 'operador_06_contraoferta_hoja');
      await escribir(
        t,
        find.bySemanticsLabel('Tu precio por hectárea (Bs)'),
        '${marca + 8}',
      );
      await esperar(t, 300);
      await captura(t, 'operador_07_contraoferta_precio');
      await tocar(t, find.text('Enviar contraoferta'), ms: 3000);
      await captura(t, 'operador_08_contraoferta_enviada');
    });

    int? ofertaId;
    await paso('el cliente elige', () async {
      final r = await cliente.obtener('/api/solicitudes/$solicitudId/ofertas');
      ofertaId = ((r['ofertas'] as List).first as Map)['id'] as int;
      await cliente.aceptarOferta(ofertaId!);
    });

    await paso('mis ofertas', () async {
      await atras(t);
      await tocar(t, find.text('Ofertas').last, ms: 2500);
      await captura(t, 'operador_09_mis_ofertas');
    });

    await paso('servicio adjudicado', () async {
      await tocar(t, find.text('Servicio').last, ms: 2500);
      await captura(t, 'operador_10_servicios', ms: 1500);
      await tocar(t, find.bySemanticsLabel(RegExp('45')), ms: 2500);
      await captura(t, 'operador_11_servicio_adjudicado');
      await bajar(t, 500);
      await captura(t, 'operador_12_servicio_adjudicado_abajo');
      await bajar(t, -500);
    });

    await paso('el cliente da por terminado el trabajo', () async {
      await cliente.finalizar(solicitudId);
      // El contrato se lee en línea: se vuelve a pedir la lista.
      await atras(t);
      await tocar(t, find.text('Servicio').last, ms: 3000);
      await captura(t, 'operador_13_contrato_terminado', ms: 1500);
    });

    // Una solicitud finalizada sin calificar sigue ocupando el equipo del
    // operador: el cliente la califica para dejar la base lista para otra corrida.
    await paso('el cliente califica', () async {
      await cliente.calificar(solicitudId);
    });

    await paso('perfil', () async {
      await atras(t);
      await tocar(t, find.text('Perfil').last, ms: 2500);
      await captura(t, 'operador_14_perfil');
    });

    expect(pasosFallidos, isEmpty, reason: pasosFallidos.join('\n'));
  });
}
