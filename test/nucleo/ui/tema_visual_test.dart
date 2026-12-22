import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:agroya/nucleo/notificaciones/domain/canales_del_aviso.dart';
import 'package:agroya/nucleo/preferencias/preferencias_de_app.dart';
import 'package:agroya/nucleo/ui/paleta_campo.dart';
import 'package:agroya/nucleo/ui/tema_visual/tema_visual_cubit.dart';

class _AlmacenQueFalla implements AlmacenTemaVisual {
  @override
  Future<ModoVisualCampo?> leer() async => throw StateError('sin disco');

  @override
  Future<void> guardar(ModoVisualCampo modo) async =>
      throw StateError('sin disco');
}

class _ServidorSinRed implements PreferenciasDeAppRepositorio {
  @override
  Future<ModoVisualCampo?> leerTema() async => throw StateError('sin red');

  @override
  Future<void> guardarTema(ModoVisualCampo tema) async =>
      throw StateError('sin red');

  @override
  Future<CanalesDelAviso?> leerCanales() async => throw StateError('sin red');

  @override
  Future<void> guardarCanales(CanalesDelAviso canales) async =>
      throw StateError('sin red');
}

void main() {
  group('tema en el servidor (/api/preferencias/app)', () {
    test('con sesión adopta el tema de la cuenta y lo guarda aquí', () async {
      final almacen = AlmacenTemaVisualMemoria(ModoVisualCampo.claro);
      final cubit = TemaVisualCubit(almacen);
      await cubit.cargar();
      await cubit.sincronizarCon(
        PreferenciasDeAppMemoria(ModoVisualCampo.oscuro),
      );
      expect(cubit.state, ModoVisualCampo.oscuro);
      expect(almacen.modo, ModoVisualCampo.oscuro);
      await cubit.close();
    });

    test('elegir guarda también en el servidor', () async {
      final servidor = PreferenciasDeAppMemoria();
      final cubit = TemaVisualCubit(AlmacenTemaVisualMemoria());
      await cubit.sincronizarCon(servidor);
      await cubit.elegir(ModoVisualCampo.oscuro);
      expect(servidor.tema, ModoVisualCampo.oscuro);
      await cubit.close();
    });

    test('sin red se queda el tema del teléfono y elegir no falla', () async {
      final cubit = TemaVisualCubit(
        AlmacenTemaVisualMemoria(ModoVisualCampo.oscuro),
      );
      await cubit.cargar();
      await cubit.sincronizarCon(_ServidorSinRed());
      expect(cubit.state, ModoVisualCampo.oscuro);
      await cubit.elegir(ModoVisualCampo.claro);
      expect(cubit.state, ModoVisualCampo.claro);
      await cubit.close();
    });

    test('la red lee y envía solo claro u oscuro', () async {
      Object? enviado;
      final red = PreferenciasDeAppRed(
        obtener: (ruta) async {
          expect(ruta, '/api/preferencias/app');
          return {
            'preferencias': {'tema': 'oscuro', 'idioma': 'es'},
          };
        },
        guardar: (ruta, {datos}) async {
          expect(ruta, '/api/preferencias/app');
          enviado = datos;
          return {
            'preferencias': {'tema': 'claro', 'idioma': 'es'},
          };
        },
      );
      expect(await red.leerTema(), ModoVisualCampo.oscuro);
      await red.guardarTema(ModoVisualCampo.claro);
      expect(enviado, {'tema': 'claro'});
      expect(
        PreferenciasDeAppRed.temaDe({
          'preferencias': {'tema': 'sistema'},
        }),
        isNull,
      );
    });
  });

  test('sin elección el cubit queda en null y carga lo guardado', () async {
    final almacen = AlmacenTemaVisualMemoria(ModoVisualCampo.oscuro);
    final cubit = TemaVisualCubit(almacen);
    expect(cubit.state, isNull);
    await cubit.cargar();
    expect(cubit.state, ModoVisualCampo.oscuro);
    await cubit.close();
  });

  test('elegir cambia el tema y lo guarda', () async {
    final almacen = AlmacenTemaVisualMemoria();
    final cubit = TemaVisualCubit(almacen);
    await cubit.elegir(ModoVisualCampo.oscuro);
    expect(cubit.state, ModoVisualCampo.oscuro);
    expect(almacen.modo, ModoVisualCampo.oscuro);
    await cubit.close();
  });

  test('un almacén roto no impide cambiar el tema', () async {
    final cubit = TemaVisualCubit(_AlmacenQueFalla());
    await cubit.cargar();
    expect(cubit.state, isNull);
    await cubit.elegir(ModoVisualCampo.claro);
    expect(cubit.state, ModoVisualCampo.claro);
    await cubit.close();
  });

  test(
    'sin elección, los dos flavors arrancan en claro y no siguen al sistema',
    () {
      final t = ConfiguracionTema.de(
        elegido: null,
        predeterminado: ModoVisualCampo.claro,
      );
      expect(t.modo, ThemeMode.light);
      expect(t.claro.brightness, Brightness.light);
      expect(t.claro, same(t.oscuro));
    },
  );

  test('una elección fija el tema aunque el sistema sea otro', () {
    final t = ConfiguracionTema.de(
      elegido: ModoVisualCampo.oscuro,
      predeterminado: ModoVisualCampo.claro,
    );
    expect(t.modo, ThemeMode.light);
    expect(t.claro.brightness, Brightness.dark);
  });
}
