// Los fallos nativos al tomar, comprimir o subir una foto (un
// `PlatformException` de image_picker, el plugin de compresión que revienta,
// una excepción inesperada al enviar) se muestran con un mensaje y no dejan
// la pantalla «enviando» ni la subida «en curso» para siempre.

import 'dart:typed_data';

import 'package:decimal/decimal.dart';
import 'package:agroya/l10n/app_localizations_es.dart';
import 'package:agroya/nucleo/camara/selector_imagen.dart';
import 'package:agroya/nucleo/evidencias/compresor_adaptativo.dart';
import 'package:agroya/nucleo/evidencias/compresor_evidencia.dart';
import 'package:agroya/operador/acceso/domain/acceso_proveedor.dart';
import 'package:agroya/nucleo/marketplace/foto_preparador.dart';
import 'package:agroya/operador/dron/presentation/fotos_dron_cubit.dart';
import 'package:agroya/operador/acceso/presentation/alta_dron_cubit.dart';
import 'package:flutter/services.dart' show PlatformException;
import 'package:flutter_test/flutter_test.dart';

import '../marketplace/dobles_foto.dart';
import '../../operador/dron/dobles_drones.dart';

final _l10n = AppLocalizationsEs();

class _SelectorQueFalla implements SelectorImagen {
  _SelectorQueFalla(this.falla);

  final Object falla;

  @override
  Future<Uint8List?> tomarFoto() async => throw falla;

  @override
  Future<Uint8List?> elegirDeGaleria() async => throw falla;

  @override
  Future<Uint8List?> tomarSelfie() async => throw falla;
}

class _CompresorQueFalla implements CompresorEvidencia {
  @override
  Future<Uint8List> comprimir(Uint8List bytes) async => throw StateError('x');
}

void main() {
  group('selector y compresor', () {
    test('un PlatformException de otro código es FotoNoProcesable', () async {
      final selector = SelectorImagenImagePicker(
        elegir: (f, c) async =>
            throw PlatformException(code: 'invalid_image', message: 'x'),
      );
      await expectLater(
        selector.tomarFoto(),
        throwsA(
          isA<FotoNoProcesable>().having(
            (e) => (e.causa as PlatformException).code,
            'código',
            'invalid_image',
          ),
        ),
      );
    });

    test('si el plugin de compresión falla, es FotoNoProcesable', () async {
      final compresor = CompresorEvidenciaAdaptativo(
        pasada: (bytes, lado, calidad) async =>
            throw PlatformException(code: 'compress_error'),
      );
      await expectLater(
        compresor.comprimir(Uint8List(4)),
        throwsA(isA<FotoNoProcesable>()),
      );
    });
  });

  group('FotosDronCubit', () {
    FotosDronCubit crear({
      SelectorImagen? selector,
      CompresorEvidencia? compresor,
    }) => FotosDronCubit(
      DronesFalso(),
      PreparadorFoto(
        selector ?? SelectorImagenFalso(),
        compresor ?? CompresorFalso(),
      ),
      _l10n,
      '1',
    );

    test('permiso de cámara denegado: lo avisa a la pantalla', () async {
      final c = crear(
        selector: _SelectorQueFalla(const PermisoCamaraDenegado()),
      );
      var denegada = false;
      expect(
        await c.elegir(OrigenFoto.camara, alDenegar: () => denegada = true),
        isNull,
      );
      expect(denegada, isTrue);
      expect(c.state.enCurso, isFalse);
      await c.close();
    });

    test('un PlatformException al abrir la cámara: aviso', () async {
      final c = crear(
        selector: _SelectorQueFalla(
          FotoNoProcesable(PlatformException(code: 'boom')),
        ),
      );
      expect(await c.elegir(OrigenFoto.camara), isNull);
      expect(c.state.aviso, _l10n.fotoNoProcesable);
      await c.close();
    });

    test('el compresor que revienta: aviso', () async {
      final c = crear(compresor: _CompresorQueFalla());
      expect(await c.elegir(OrigenFoto.camara), isNull);
      expect(c.state.aviso, _l10n.fotoNoProcesable);
      await c.close();
    });
  });

  test('una excepción inesperada al crear el dron libera el envío', () async {
    final c = AltaDronCubit(
      drones: DronesFalso()..falla = StateError('x'),
      l10n: _l10n,
    );
    await c.guardarDron(
      DatosDron(
        marca: 'DJI',
        modelo: 'Agras T40',
        capacidadTanqueL: Decimal.fromInt(40),
      ),
    );
    expect(c.state.enviando, isFalse);
    expect(c.state.paso, PasoAltaDron.dron);
    expect(
      c.state.mensaje,
      _l10n.proveedorAccesoPudimosCompletarRegistroIntenta,
    );
    await c.close();
  });
}
