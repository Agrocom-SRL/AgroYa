// Los fallos nativos al tomar, comprimir o subir una foto (un
// `PlatformException` de image_picker, el plugin de compresión que revienta,
// una excepción inesperada al enviar) se muestran con un mensaje y no dejan
// la pantalla «enviando» ni la subida «en curso» para siempre.

import 'dart:typed_data';

import 'package:agroya/cliente/acceso/data/acceso_demo.dart';
import 'package:agroya/cliente/acceso/domain/acceso_repositorio.dart';
import 'package:agroya/cliente/acceso/presentation/registro_cliente_cubit.dart';
import 'package:agroya/cliente/demo/almacen_demo_cliente.dart';
import 'package:agroya/l10n/app_localizations_es.dart';
import 'package:agroya/nucleo/camara/selector_imagen.dart';
import 'package:agroya/nucleo/evidencias/compresor_adaptativo.dart';
import 'package:agroya/nucleo/evidencias/compresor_evidencia.dart';
import 'package:agroya/nucleo/legal/domain/legal.dart';
import 'package:agroya/operador/acceso/domain/acceso_proveedor.dart'
    hide MotivoFalloAcceso;
import 'package:agroya/operador/acceso/presentation/registro_cubit.dart';
import 'package:agroya/operador/cuenta/data/cuenta_proveedor_demo.dart';
import 'package:agroya/operador/cuenta/domain/cuenta_proveedor.dart';
import 'package:agroya/operador/cuenta/presentation/documentos_cubit.dart';
import 'package:flutter/services.dart' show PlatformException;
import 'package:flutter_test/flutter_test.dart';
import 'package:image_picker/image_picker.dart';

import '../marketplace/dobles_foto.dart';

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

class _AccesoQueRevienta implements AccesoProveedorRepositorio {
  @override
  dynamic noSuchMethod(Invocation invocation) => throw StateError('inesperado');
}

class _AccesoClienteQueRevienta extends AccesoDemo {
  _AccesoClienteQueRevienta()
    : super(AlmacenDemoCliente(), latencia: Duration.zero);

  @override
  Future<SesionCliente> registrar(DatosRegistroCliente datos) async =>
      throw StateError('inesperado');
}

class _Drones implements RegistroDronesRepositorio {
  @override
  Future<int> registrarDron(DatosDron datos) async => 1;

  @override
  Future<void> subirFoto(int dronId, FotoDronLista foto) async {}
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

  group('DocumentosCubit', () {
    Future<DocumentosCubit> crear(SelectorImagen selector) async {
      final cubit = DocumentosCubit(
        CuentaProveedorDemo(),
        preparadorDePrueba(selector),
        _l10n,
      );
      await cubit.cargar();
      return cubit;
    }

    test('tomar con un PlatformException muestra el aviso', () async {
      final cubit = await crear(
        _SelectorQueFalla(FotoNoProcesable(PlatformException(code: 'boom'))),
      );
      final foto = await cubit.tomar(
        TipoDocumentoProveedor.selfie,
        alDenegar: () => fail('no era un permiso'),
      );
      expect(foto, isNull);
      expect(cubit.state.aviso, _l10n.fotoNoProcesable);
      await cubit.close();
    });

    test('tomar con una excepción cualquiera muestra el aviso', () async {
      final cubit = await crear(_SelectorQueFalla(StateError('nativo')));
      final foto = await cubit.tomar(
        TipoDocumentoProveedor.cedulaAnverso,
        alDenegar: () {},
      );
      expect(foto, isNull);
      expect(cubit.state.aviso, _l10n.fotoNoProcesable);
      await cubit.close();
    });

    test(
      'enviar con una excepción inesperada deja error y reintento',
      () async {
        final repo = CuentaProveedorDemo()
          ..fallaProximaSubida = StateError('x');
        final cubit = DocumentosCubit(repo, preparadorDePrueba(), _l10n);
        await cubit.cargar();
        await cubit.enviar(
          DocumentoPorSubir(
            tipo: TipoDocumentoProveedor.selfie,
            bytes: fotoDePrueba,
          ),
        );
        final item = cubit.state.items.firstWhere(
          (i) => i.tipo == TipoDocumentoProveedor.selfie,
        );
        expect(item.etapa, EtapaDocumento.errorEnvio);
        expect(item.mensaje, _l10n.documentosErrorEnvio);
        await cubit.reintentar(TipoDocumentoProveedor.selfie);
        expect(
          cubit.state.items
              .firstWhere((i) => i.tipo == TipoDocumentoProveedor.selfie)
              .etapa,
          EtapaDocumento.enRevision,
        );
        await cubit.close();
      },
    );
  });

  group('RegistroCubit', () {
    RegistroCubit crear({
      SelectorImagen? selector,
      CompresorEvidencia? compresor,
      AccesoProveedorRepositorio? acceso,
    }) => RegistroCubit(
      acceso: acceso ?? _AccesoQueRevienta(),
      drones: _Drones(),
      selector: selector ?? SelectorImagenFalso(),
      compresor: compresor ?? CompresorFalso(),
      l10n: _l10n,
    );

    test('permiso de cámara denegado: aviso y sin carga colgada', () async {
      final c = crear(
        selector: _SelectorQueFalla(const PermisoCamaraDenegado()),
      );
      await c.elegirFoto(TipoFotoDron.values.first, deGaleria: false);
      expect(c.state.fotoCargando, isNull);
      expect(c.state.fotoError, _l10n.fotoPermisoCamaraDenegado);
      await c.close();
    });

    test('un PlatformException al abrir la cámara: aviso', () async {
      final c = crear(
        selector: _SelectorQueFalla(
          FotoNoProcesable(PlatformException(code: 'boom')),
        ),
      );
      await c.elegirFoto(TipoFotoDron.values.first, deGaleria: false);
      expect(c.state.fotoCargando, isNull);
      expect(c.state.fotoError, _l10n.fotoNoProcesable);
      await c.close();
    });

    test('el compresor que revienta: aviso', () async {
      final c = crear(compresor: _CompresorQueFalla());
      await c.elegirFoto(TipoFotoDron.values.first, deGaleria: false);
      expect(c.state.fotoCargando, isNull);
      expect(c.state.fotoError, _l10n.fotoNoProcesable);
      await c.close();
    });

    test(
      'una excepción inesperada al crear la cuenta libera el envío',
      () async {
        final c = crear();
        await c.crearCuenta(
          DatosPersona(
            nombres: 'Carlos',
            apellidos: 'Mamani',
            documentoIdentidad: '123',
            fechaNacimiento: DateTime(1990),
            telefono: '70012345',
            usuario: 'carlos.mamani',
            contrasena: 'abcd',
            correo: 'respaldo@correo.bo',
            aceptacion: const AceptacionLegal(
              terminosVersion: '2026-3',
              privacidadVersion: '2026-3',
            ),
          ),
        );
        expect(c.state.enviando, isFalse);
        expect(
          c.state.mensaje,
          _l10n.proveedorAccesoPudimosCompletarRegistroIntenta,
        );
        await c.close();
      },
    );
  });

  test('RegistroClienteCubit: un fallo inesperado deja de enviar', () async {
    final c = RegistroClienteCubit(_AccesoClienteQueRevienta());
    await c.enviar(
      const DatosRegistroCliente(
        nombre: 'Ana Roca',
        telefono: '77123456',
        usuario: 'ana',
        contrasena: 'segura123',
        correo: 'respaldo@correo.bo',
        aceptacion: AceptacionLegal(
          terminosVersion: '2026-3',
          privacidadVersion: '2026-3',
        ),
      ),
    );
    expect(c.state.enviando, isFalse);
    expect(c.state.fallo, MotivoFalloAcceso.desconocido);
    await c.close();
  });
}
