// El cubit de la verificación de identidad: carga, captura solo con cámara
// (la selfie, con la frontal y con el instante de la captura), envío, y que
// la copia en memoria de la foto se borre siempre: al subir bien, con 422 por
// selfie vieja, sin red o con un fallo inesperado.

import 'dart:typed_data';

import 'package:agroya/cliente/verificacion/data/verificacion_demo.dart';
import 'package:agroya/cliente/verificacion/domain/verificacion.dart';
import 'package:agroya/cliente/verificacion/domain/verificacion_repositorio.dart';
import 'package:agroya/cliente/verificacion/presentation/verificacion_cubit.dart';
import 'package:agroya/nucleo/camara/selector_imagen.dart';
import 'package:agroya/nucleo/marketplace/dominio/dominio.dart';
import 'package:agroya/nucleo/marketplace/foto_preparador.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../nucleo/marketplace/dobles_foto.dart';

/// Un repositorio que falla como se le pide y recuerda qué recibió.
class _RepoQueFalla extends VerificacionDemo {
  _RepoQueFalla({this.alSubir, this.alVer});

  final Object? alSubir;
  final Object? alVer;
  CapturaVerificacion? recibida;
  int bytesAlRecibir = 0;

  @override
  Future<VerificacionIdentidad> ver() {
    final e = alVer;
    if (e != null) throw e;
    return super.ver();
  }

  Future<VerificacionIdentidad> _falla(CapturaVerificacion c) {
    recibida = c;
    bytesAlRecibir = c.bytes.length;
    final e = alSubir;
    if (e != null) throw e;
    return super.subirSelfie(c);
  }

  @override
  Future<VerificacionIdentidad> subirSelfie(CapturaVerificacion c) => _falla(c);

  @override
  Future<VerificacionIdentidad> subirDocumento(CapturaVerificacion c) =>
      _falla(c);
}

VerificacionCubit _cubit(
  VerificacionRepositorio repo, {
  SelectorImagenFalso? selector,
  DateTime Function()? reloj,
}) => VerificacionCubit(
  repo,
  preparadorDePrueba(selector),
  reloj: reloj ?? () => DateTime.utc(2026, 12, 8, 14, 15),
);

void main() {
  group('cargar', () {
    test('trae la verificación del servidor', () async {
      final cubit = _cubit(VerificacionDemo());
      await cubit.cargar();
      expect(cubit.state.cargando, isFalse);
      expect(cubit.state.error, isFalse);
      expect(
        cubit.state.verificacion!.siguientePaso,
        SiguientePasoVerificacion.subirDocumentos,
      );
      await cubit.close();
    });

    test('sin red: error con sinRed', () async {
      final cubit = _cubit(_RepoQueFalla(alVer: const SinConexion()));
      await cubit.cargar();
      expect(cubit.state.error, isTrue);
      expect(cubit.state.sinRed, isTrue);
      expect(cubit.state.verificacion, isNull);
      await cubit.close();
    });

    test(
      'un rechazo del servidor (403, 404): error que no es de red',
      () async {
        final cubit = _cubit(
          _RepoQueFalla(alVer: const OperacionRechazada('No', codigo: 403)),
        );
        await cubit.cargar();
        expect(cubit.state.error, isTrue);
        expect(cubit.state.sinRed, isFalse);
        await cubit.close();
      },
    );
  });

  group('tomar', () {
    test('la selfie sale de la cámara frontal, nunca de la galería', () async {
      final selector = SelectorImagenFalso();
      final cubit = _cubit(VerificacionDemo(), selector: selector);
      final captura = await cubit.tomar(
        TipoFotoVerificacion.selfie,
        alDenegar: () {},
      );
      expect(captura, isNotNull);
      expect(selector.selfies, 1);
      expect(selector.galeria, 0);
      expect(captura!.tipo, TipoFotoVerificacion.selfie);
      expect(captura.bytes, isNotEmpty);
      await cubit.close();
    });

    test(
      'el documento sale de la cámara trasera, nunca de la galería',
      () async {
        final selector = SelectorImagenFalso();
        final cubit = _cubit(VerificacionDemo(), selector: selector);
        final captura = await cubit.tomar(
          TipoFotoVerificacion.documentoIdentidad,
          alDenegar: () {},
        );
        expect(captura, isNotNull);
        expect(selector.llamadas, 1);
        expect(selector.selfies, 0);
        expect(selector.galeria, 0);
        await cubit.close();
      },
    );

    test(
      'capturada_en es el instante de la captura, no el del envío',
      () async {
        var ahora = DateTime.utc(2026, 12, 8, 14, 15);
        final cubit = _cubit(VerificacionDemo(), reloj: () => ahora);
        final captura = await cubit.tomar(
          TipoFotoVerificacion.selfie,
          alDenegar: () {},
        );
        ahora = ahora.add(const Duration(minutes: 5));
        expect(captura!.capturadaEn, DateTime.utc(2026, 12, 8, 14, 15));
        await cubit.close();
      },
    );

    test('si la persona cancela no hay captura ni aviso', () async {
      final cubit = _cubit(
        VerificacionDemo(),
        selector: SelectorImagenFalso(cancela: true),
      );
      expect(
        await cubit.tomar(TipoFotoVerificacion.selfie, alDenegar: () {}),
        isNull,
      );
      expect(cubit.state.aviso, isNull);
      await cubit.close();
    });

    test('sin cámara: aviso, y ninguna foto cae a la galería', () async {
      final selector = SelectorImagenFalso()..sinCamara = true;
      final cubit = _cubit(VerificacionDemo(), selector: selector);
      expect(
        await cubit.tomar(TipoFotoVerificacion.selfie, alDenegar: () {}),
        isNull,
      );
      expect(cubit.state.aviso, AvisoCaptura.camaraNoDisponible);
      expect(selector.galeria, 0);
      await cubit.close();
    });

    test('el sistema negó la cámara: avisa a quien llama', () async {
      final cubit = VerificacionCubit(
        VerificacionDemo(),
        PreparadorFoto(_SelectorDenegado(), CompresorFalso()),
      );
      var denegada = false;
      expect(
        await cubit.tomar(
          TipoFotoVerificacion.selfie,
          alDenegar: () => denegada = true,
        ),
        isNull,
      );
      expect(denegada, isTrue);
      await cubit.close();
    });
  });

  group('enviar', () {
    Future<(VerificacionCubit, CapturaVerificacion)> preparar(
      VerificacionRepositorio repo,
      TipoFotoVerificacion tipo,
    ) async {
      final cubit = _cubit(repo);
      await cubit.cargar();
      final captura = await cubit.tomar(tipo, alDenegar: () {});
      return (cubit, captura!);
    }

    test('la selfie sube con su captura y se borra de la memoria', () async {
      final repo = _RepoQueFalla();
      final (cubit, captura) = await preparar(
        repo,
        TipoFotoVerificacion.selfie,
      );
      expect(captura.borrada, isFalse);
      await cubit.enviar(captura);
      expect(repo.bytesAlRecibir, greaterThan(0));
      expect(repo.recibida!.capturadaEn, DateTime.utc(2026, 12, 8, 14, 15));
      expect(captura.borrada, isTrue);
      expect(captura.bytes, isEmpty);
      expect(cubit.state.subiendo, isNull);
      expect(cubit.state.fallo, isNull);
      expect(
        cubit.state.verificacion!.ultima(TipoFotoVerificacion.selfie)!.estado,
        EstadoFotoVerificacion.enRevision,
      );
      await cubit.close();
    });

    test('el documento sube y con las dos fotos pasa a revisión', () async {
      final repo = VerificacionDemo();
      final cubit = _cubit(repo);
      await cubit.cargar();
      for (final tipo in TipoFotoVerificacion.values) {
        final c = await cubit.tomar(tipo, alDenegar: () {});
        await cubit.enviar(c!);
        expect(c.borrada, isTrue);
      }
      expect(
        cubit.state.verificacion!.siguientePaso,
        SiguientePasoVerificacion.enRevision,
      );
      await cubit.close();
    });

    test('422 por selfie vieja: muestra el motivo y borra la copia', () async {
      final repo = _RepoQueFalla(
        alSubir: const OperacionRechazada(
          'La selfie no es reciente.',
          codigo: 422,
          errores: {'capturada_en': 'Toma la selfie ahora mismo.'},
        ),
      );
      final (cubit, captura) = await preparar(
        repo,
        TipoFotoVerificacion.selfie,
      );
      await cubit.enviar(captura);
      expect(cubit.state.fallo!.tipo, TipoFotoVerificacion.selfie);
      expect(cubit.state.fallo!.mensaje, 'Toma la selfie ahora mismo.');
      expect(cubit.state.fallo!.sinRed, isFalse);
      expect(cubit.state.subiendo, isNull);
      expect(captura.borrada, isTrue);
      expect(captura.bytes, isEmpty);
      await cubit.close();
    });

    test('un 422 sin campo usa el mensaje general', () async {
      final repo = _RepoQueFalla(
        alSubir: const OperacionRechazada(
          'Documento ya aprobado.',
          codigo: 422,
        ),
      );
      final (cubit, captura) = await preparar(
        repo,
        TipoFotoVerificacion.documentoIdentidad,
      );
      await cubit.enviar(captura);
      expect(cubit.state.fallo!.mensaje, 'Documento ya aprobado.');
      expect(captura.borrada, isTrue);
      await cubit.close();
    });

    test('sin red: fallo sinRed y la copia también se borra', () async {
      final repo = _RepoQueFalla(alSubir: const SinConexion());
      final (cubit, captura) = await preparar(
        repo,
        TipoFotoVerificacion.selfie,
      );
      await cubit.enviar(captura);
      expect(cubit.state.fallo!.sinRed, isTrue);
      expect(cubit.state.fallo!.mensaje, isNull);
      expect(captura.borrada, isTrue);
      await cubit.close();
    });

    test(
      'un fallo inesperado libera el envío, borra la copia y muestra el fallo',
      () async {
        final repo = _RepoQueFalla(alSubir: StateError('inesperado'));
        final (cubit, captura) = await preparar(
          repo,
          TipoFotoVerificacion.selfie,
        );
        await cubit.enviar(captura);
        expect(cubit.state.subiendo, isNull);
        expect(cubit.state.fallo?.tipo, TipoFotoVerificacion.selfie);
        expect(cubit.state.fallo?.sinRed, isFalse);
        expect(cubit.state.fallo?.mensaje, isNull);
        expect(captura.borrada, isTrue);
        await cubit.close();
      },
    );

    test('un PlatformException al tomar deja el aviso y no propaga', () async {
      final cubit = _cubit(
        VerificacionDemo(),
        selector: SelectorImagenFalso()..fallaCon = StateError('nativo'),
      );
      final captura = await cubit.tomar(
        TipoFotoVerificacion.selfie,
        alDenegar: () => fail('no era un permiso'),
      );
      expect(captura, isNull);
      expect(cubit.state.aviso, AvisoCaptura.fotoNoProcesable);
      await cubit.close();
    });

    test('tras un fallo, tomar de nuevo limpia el aviso del fallo', () async {
      final repo = _RepoQueFalla(alSubir: const SinConexion());
      final (cubit, captura) = await preparar(
        repo,
        TipoFotoVerificacion.selfie,
      );
      await cubit.enviar(captura);
      expect(cubit.state.fallo, isNotNull);
      await cubit.tomar(TipoFotoVerificacion.selfie, alDenegar: () {});
      expect(cubit.state.fallo, isNull);
      await cubit.close();
    });
  });
}

class _SelectorDenegado implements SelectorImagen {
  @override
  Future<Uint8List?> tomarFoto() async => throw const PermisoCamaraDenegado();

  @override
  Future<Uint8List?> elegirDeGaleria() async => throw StateError('galería');

  @override
  Future<Uint8List?> tomarSelfie() async => throw const PermisoCamaraDenegado();
}
