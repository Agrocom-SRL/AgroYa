// Golden tests del flujo «Publicar solicitud» (handoff «DronAgro Cliente»,
// 1f a 1h): cada paso y estado (también la hoja de días de la fecha abierta) en el claro del cliente (360x640 y 412x915) y
// con el texto al 200 % (360x640), la confirmación, y el panel dividido de
// iPad.
//
// Se regeneran con
//   flutter test --update-goldens test/cliente/solicitar/solicitar_goldens_test.dart
// y se revisan a ojo antes de commitear.

import 'dart:async';
import 'dart:io' show Platform;

import 'package:agrocom_field/cliente/solicitar/domain/solicitud_repositorio.dart';
import 'package:agrocom_field/cliente/solicitar/presentation/solicitar_cubit.dart';
import 'package:agrocom_field/cliente/solicitar/presentation/solicitar_estado.dart';
import 'package:agrocom_field/cliente/solicitar/presentation/solicitar_pantalla.dart';
import 'package:agrocom_field/cliente/cuenta/domain/cuenta_repositorio.dart';
import 'package:agrocom_field/nucleo/marketplace/dominio/dominio.dart';
import 'package:agrocom_field/nucleo/ui/imagenes_campo.dart';
import 'package:agrocom_field/nucleo/ui/paleta_campo.dart';
import 'package:decimal/decimal.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';

import 'ayudas_solicitar.dart';

/// El render de texto difiere entre macOS y Linux: los golden de referencia
/// se generan en macOS y en CI (Linux) se omiten en vez de dar falsos rojos.
final String? _saltar = Platform.isMacOS
    ? null
    : 'golden de referencia generado en macOS';

typedef _Variante = ({
  String nombre,
  Size tamano,
  ModoVisualCampo modo,
  double escala,
});

const _chico = Size(360, 640);
const _grande = Size(412, 915);
const _ipad = Size(1194, 834);

const _variantes = <_Variante>[
  (nombre: 'claro_360', tamano: _chico, modo: ModoVisualCampo.claro, escala: 1),
  (
    nombre: 'claro_412',
    tamano: _grande,
    modo: ModoVisualCampo.claro,
    escala: 1,
  ),
  (
    nombre: 'claro_360_texto200',
    tamano: _chico,
    modo: ModoVisualCampo.claro,
    escala: 2,
  ),
];

const _soloChico = <_Variante>[
  (nombre: 'claro_360', tamano: _chico, modo: ModoVisualCampo.claro, escala: 1),
];

const _soloIpad = <_Variante>[
  (nombre: 'claro_ipad', tamano: _ipad, modo: ModoVisualCampo.claro, escala: 1),
];

/// Lleva el cubit al estado de la escena.
typedef _Preparar = Future<void> Function(SolicitarCubit, RepositorioEspia);

Future<void> _hastaAplicacion(SolicitarCubit c, RepositorioEspia _) async {
  await c.cargar();
  c
    ..elegirLote(c.state.lotes[1])
    ..alternarProducto('Insecticida');
  await c.avanzar();
}

final _escenasFormulario = <String, (_Preparar, List<_Variante>)>{
  'cargando': ((c, r) async {}, _soloChico),
  'error_de_carga': (
    (c, r) async {
      r.fallaLaCarga = true;
      await c.cargar();
    },
    _soloChico,
  ),
  'lote_sin_elegir': ((c, r) => c.cargar(), _soloChico),
  'lote_guardado': (
    (c, r) async {
      await c.cargar();
      c.elegirLote(c.state.lotes[1]);
    },
    _variantes,
  ),
  'lote_sin_propiedades': ((c, r) => c.cargar(), _soloChico),
  'aplicacion': (_hastaAplicacion, _variantes),
  'aplicacion_hectareas_invalidas': (
    (c, r) async {
      await _hastaAplicacion(c, r);
      c.cambiarHectareas('0');
    },
    _soloChico,
  ),
  'cuando': (
    (c, r) async {
      await _hastaAplicacion(c, r);
      await c.avanzar();
      c.elegirFecha(c.state.fechas.first);
    },
    _variantes,
  ),
  'cuando_nueva_con_accesos': (
    (c, r) async {
      await c.cargar();
      c.usarPropiedadNueva(
        PropiedadNueva(
          lote: Lote(
            id: 'lote-nuevo',
            nombre: 'Lote Norte',
            zona: 'Ubicación marcada',
            cultivo: '',
            hectareas: Decimal.fromInt(100),
            poligono: [contornoDePrueba.first],
          ),
          accesos: 'Portón azul, a 3 km de la ruta.',
        ),
      );
      await c.avanzar();
      c
        ..elegirCultivo('Soya')
        ..alternarProducto('Fertilizante');
      await c.avanzar();
      c
        ..elegirFecha(c.state.fechas[2])
        ..cambiarObservaciones('Línea eléctrica al sur del lote.');
    },
    _soloChico,
  ),
  'cuando_sugerencia_urgente': (
    (c, r) async {
      await _hastaAplicacion(c, r);
      await c.avanzar();
      c.elegirFecha(c.state.fechas.first);
    },
    _soloChico,
  ),
  'cuando_urgente': (
    (c, r) async {
      await _hastaAplicacion(c, r);
      await c.avanzar();
      c
        ..elegirFecha(c.state.fechas.first)
        ..cambiarUrgente(true)
        ..elegirFechaLimite(DateTime(2026, 11, 26))
        ..elegirMotivoUrgencia(MotivoUrgencia.plaga);
    },
    _variantes,
  ),
  'precio_vacio': (
    (c, r) => completarHastaPrecio(c, urgente: true),
    _variantes,
  ),
  'precio': (
    (c, r) async {
      await completarHastaPrecio(c);
      c.cambiarPrecio('118,40');
    },
    _variantes,
  ),
  'precio_invalido': (
    (c, r) async {
      await completarHastaPrecio(c);
      c.cambiarPrecio('0');
    },
    _soloChico,
  ),
  'precio_sin_conexion': (
    (c, r) async {
      await completarHastaPrecio(c);
      c
        ..cambiarPrecio('118,40')
        ..emit(c.state.copiarCon(falloEnvio: FalloEnvio.sinConexion));
    },
    _variantes,
  ),
  'precio_rechazado': (
    (c, r) async {
      await completarHastaPrecio(c);
      c
        ..cambiarPrecio('118,40')
        ..emit(
          c.state.copiarCon(
            falloEnvio: FalloEnvio.rechazado,
            mensajeRechazo: 'Falta un teléfono en tu cuenta.',
          ),
        );
    },
    _soloChico,
  ),
  'precio_cuenta_no_aprobada': (
    (c, r) async {
      await completarHastaPrecio(c);
      c
        ..cambiarPrecio('118,40')
        ..emit(c.state.copiarCon(estadoCuenta: EstadoCuentaCliente.pendiente));
    },
    _soloChico,
  ),
  'confirmacion': (
    (c, r) async {
      await completarHastaPrecio(c);
      c.cambiarPrecio('80');
      // Publicar espera la demo: el envío termina con el primer pump.
      unawaited(c.avanzar());
    },
    _variantes,
  ),
  'ipad_lote_guardado': (
    (c, r) async {
      await c.cargar();
      c.elegirLote(c.state.lotes[1]);
    },
    _soloIpad,
  ),
  'ipad_precio': (
    (c, r) async {
      await completarHastaPrecio(c);
      c.cambiarPrecio('118,40');
    },
    _soloIpad,
  ),
};

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(cargarFuentes);

  group('publicar solicitud', () {
    for (final MapEntry(key: escena, value: (preparar, variantes))
        in _escenasFormulario.entries) {
      for (final v in variantes) {
        testWidgets('$escena · ${v.nombre}', (tester) async {
          prepararPantalla(tester, v.tamano);
          final repo = RepositorioEspia();
          final cubit = crearCubit(repo);
          addTearDown(cubit.close);
          await preparar(cubit, repo);

          await tester.pumpWidget(
            envolver(
              repositorio: repo,
              modo: v.modo,
              escalaTexto: v.escala,
              sinAnimaciones: true,
              child: BlocProvider.value(
                value: cubit,
                child: SolicitarVista(alSolicitado: (_) {}),
              ),
            ),
          );
          await tester.runAsync(() async {
            await precacheImage(
              const AssetImage(ImagenesCampo.dronMontana),
              tester.element(find.byType(MaterialApp)),
            );
          });
          await tester.pumpAndSettle();

          await expectLater(
            find.byType(MaterialApp),
            matchesGoldenFile('goldens/${escena}_${v.nombre}.png'),
          );
        }, skip: _saltar != null);
      }
    }
  });

  // La hoja de días del paso «Cuándo», abierta desde el cuadro «Día»: no
  // pasa de media pantalla y desplaza si no cabe.
  group('hoja de fecha abierta', () {
    for (final v in _variantes) {
      testWidgets('cuando_hoja_dia · ${v.nombre}', (tester) async {
        prepararPantalla(tester, v.tamano);
        final repo = RepositorioEspia();
        final cubit = crearCubit(repo);
        addTearDown(cubit.close);
        await _hastaAplicacion(cubit, repo);
        await cubit.avanzar();
        cubit.elegirFecha(cubit.state.fechas[2]);

        await tester.pumpWidget(
          envolver(
            repositorio: repo,
            modo: v.modo,
            escalaTexto: v.escala,
            sinAnimaciones: true,
            child: BlocProvider.value(
              value: cubit,
              child: SolicitarVista(alSolicitado: (_) {}),
            ),
          ),
        );
        await tester.runAsync(() async {
          await precacheImage(
            const AssetImage(ImagenesCampo.dronMontana),
            tester.element(find.byType(MaterialApp)),
          );
        });
        await tester.pumpAndSettle();
        final dia = find.byKey(const ValueKey('publicar-fecha-cuadro-dia'));
        await tester.ensureVisible(dia);
        await tester.pumpAndSettle();
        await tester.tap(dia);
        await tester.pumpAndSettle();

        await expectLater(
          find.byType(MaterialApp),
          matchesGoldenFile('goldens/cuando_hoja_dia_${v.nombre}.png'),
        );
      }, skip: _saltar != null);
    }
  });

  // El mapa del paso «Propiedad» a pantalla completa, con la propiedad
  // elegida resaltada en la hoja a media altura.
  group('mapa de propiedades a pantalla completa', () {
    for (final v in _variantes) {
      testWidgets('lote_mapa_completo · ${v.nombre}', (tester) async {
        prepararPantalla(tester, v.tamano);
        final repo = RepositorioEspia();
        final cubit = crearCubit(repo);
        addTearDown(cubit.close);
        await cubit.cargar();
        cubit.elegirLote(cubit.state.lotes[1]);

        await tester.pumpWidget(
          envolver(
            repositorio: repo,
            modo: v.modo,
            escalaTexto: v.escala,
            sinAnimaciones: true,
            child: BlocProvider.value(
              value: cubit,
              child: SolicitarVista(alSolicitado: (_) {}),
            ),
          ),
        );
        // Las fotos por cultivo de la hoja, para que no salgan vacías.
        await tester.runAsync(() async {
          final contexto = tester.element(find.byType(MaterialApp));
          for (final imagen in const [
            ImagenesCampo.cultivoSoya,
            ImagenesCampo.cultivoMaiz,
            ImagenesCampo.cultivoGenerico,
          ]) {
            await precacheImage(AssetImage(imagen), contexto);
          }
        });
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const ValueKey('solicitar-mapa-completo')));
        await tester.pumpAndSettle();

        await expectLater(
          find.byType(MaterialApp),
          matchesGoldenFile('goldens/lote_mapa_completo_${v.nombre}.png'),
        );
      }, skip: _saltar != null);
    }
  });
}
