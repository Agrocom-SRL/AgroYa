// Cubit de la verificación del celular por WhatsApp «a la inversa» (ADR 0071):
// inicio, sondeo pendiente a verificada, vencida, 429, 503 y pausa en
// segundo plano.

import 'package:agroya/nucleo/auth/cuenta/domain/cuenta_seguridad.dart';
import 'package:agroya/nucleo/auth/cuenta/presentation/verificacion_whatsapp_cubit.dart';
import 'package:flutter_test/flutter_test.dart';

final _iniciada = VerificacionIniciada(
  verificacionId: 'abc',
  codigo: '482913',
  texto: 'Verifico mi número en AgroYa. Mi código es 482913',
  enlaceWhatsapp: 'https://wa.me/59177316593?text=x',
  numeroEmpresa: '+59177316593',
  expiraEn: DateTime.utc(2026, 12, 10, 12, 10),
);

const _ms = Duration(milliseconds: 10);

Future<void> _esperar([int veces = 4]) async {
  for (var i = 0; i < veces; i++) {
    await Future<void>.delayed(_ms);
  }
}

void main() {
  late int consultas;
  late List<Object> respuestas;

  VerificacionWhatsappCubit crear({
    Future<VerificacionIniciada> Function()? iniciar,
  }) => VerificacionWhatsappCubit(
    iniciar: iniciar ?? () async => _iniciada,
    consultar: (id) async {
      consultas++;
      expect(id, 'abc');
      final r = respuestas.length > 1 ? respuestas.removeAt(0) : respuestas[0];
      if (r is CuentaFalla) throw r;
      return r as ConsultaVerificacion;
    },
    intervalo: _ms,
  );

  setUp(() {
    consultas = 0;
    respuestas = [const ConsultaVerificacion(EstadoVerificacion.pendiente)];
  });

  test('iniciar deja el código a la vista y empieza a sondear', () async {
    final cubit = crear();
    addTearDown(cubit.close);
    expect(cubit.state.etapa, EtapaVerificacionWhatsapp.iniciando);
    await cubit.iniciar();
    expect(cubit.state.etapa, EtapaVerificacionWhatsapp.esperando);
    expect(cubit.state.verificacion?.codigo, '482913');
    await _esperar();
    expect(consultas, greaterThan(1));
  });

  test(
    'pendiente y luego verificada entrega el token y deja de sondear',
    () async {
      respuestas = [
        const ConsultaVerificacion(EstadoVerificacion.pendiente),
        const ConsultaVerificacion(
          EstadoVerificacion.verificada,
          token: 'tok-1',
        ),
      ];
      final cubit = crear();
      addTearDown(cubit.close);
      await cubit.iniciar();
      await _esperar(8);
      expect(cubit.state.etapa, EtapaVerificacionWhatsapp.verificada);
      expect(cubit.state.token, 'tok-1');
      final antes = consultas;
      await _esperar();
      expect(consultas, antes, reason: 'ya no sondea');
    },
  );

  test('vencida ofrece generar otro y iniciar vuelve a empezar', () async {
    respuestas = [const ConsultaVerificacion(EstadoVerificacion.vencida)];
    var iniciadas = 0;
    final cubit = crear(
      iniciar: () async {
        iniciadas++;
        return _iniciada;
      },
    );
    addTearDown(cubit.close);
    await cubit.iniciar();
    await _esperar();
    expect(cubit.state.etapa, EtapaVerificacionWhatsapp.vencida);
    respuestas = [const ConsultaVerificacion(EstadoVerificacion.pendiente)];
    await cubit.iniciar();
    expect(iniciadas, 2);
    expect(cubit.state.etapa, EtapaVerificacionWhatsapp.esperando);
  });

  test('429 al iniciar queda en fallo con la espera de Retry-After', () async {
    final cubit = crear(
      iniciar: () async =>
          throw const CuentaLimiteExcedido(espera: Duration(seconds: 30)),
    );
    addTearDown(cubit.close);
    await cubit.iniciar();
    expect(cubit.state.etapa, EtapaVerificacionWhatsapp.fallo);
    expect(cubit.state.falla, isA<CuentaLimiteExcedido>());
    expect(cubit.state.esperaSegundos, 30);
  });

  test('503 canal_no_disponible al iniciar queda en fallo', () async {
    final cubit = crear(
      iniciar: () async => throw const CuentaCanalNoDisponible(null),
    );
    addTearDown(cubit.close);
    await cubit.iniciar();
    expect(cubit.state.etapa, EtapaVerificacionWhatsapp.fallo);
    expect(cubit.state.falla, isA<CuentaCanalNoDisponible>());
  });

  test('un 429 en el sondeo espera Retry-After y no es un fallo', () async {
    respuestas = [
      const CuentaLimiteExcedido(espera: Duration(milliseconds: 80)),
      const ConsultaVerificacion(EstadoVerificacion.pendiente),
    ];
    final cubit = crear();
    addTearDown(cubit.close);
    await cubit.iniciar();
    await _esperar(3);
    expect(consultas, 1, reason: 'espera lo que pidió el servidor');
    expect(cubit.state.etapa, EtapaVerificacionWhatsapp.esperando);
    await Future<void>.delayed(const Duration(milliseconds: 150));
    expect(consultas, greaterThan(1));
  });

  test('sin red un momento sigue esperando y reintenta', () async {
    respuestas = [
      const CuentaSinConexion(),
      const ConsultaVerificacion(EstadoVerificacion.verificada, token: 't'),
    ];
    final cubit = crear();
    addTearDown(cubit.close);
    await cubit.iniciar();
    await _esperar(8);
    expect(cubit.state.etapa, EtapaVerificacionWhatsapp.verificada);
  });

  test('pausar detiene el sondeo y reanudar consulta de inmediato', () async {
    final cubit = crear();
    addTearDown(cubit.close);
    await cubit.iniciar();
    cubit.pausar();
    await _esperar();
    final alPausar = consultas;
    await _esperar(6);
    expect(consultas, alPausar, reason: 'en segundo plano no sondea');
    respuestas = [
      const ConsultaVerificacion(EstadoVerificacion.verificada, token: 'z'),
    ];
    cubit.reanudar();
    await _esperar(2);
    expect(cubit.state.etapa, EtapaVerificacionWhatsapp.verificada);
    expect(cubit.state.token, 'z');
  });

  test('una sesión vencida al sondear termina en fallo', () async {
    respuestas = [const CuentaSesionVencida()];
    final cubit = crear();
    addTearDown(cubit.close);
    await cubit.iniciar();
    await _esperar();
    expect(cubit.state.etapa, EtapaVerificacionWhatsapp.fallo);
    expect(cubit.state.falla, isA<CuentaSesionVencida>());
  });
}
