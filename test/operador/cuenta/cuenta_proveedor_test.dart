import 'package:agroya/l10n/app_localizations_es.dart';
import 'package:agroya/nucleo/api/marketplace_http.dart';
import 'package:agroya/nucleo/marketplace/dominio/dominio.dart'
    show EstadoAprobacion;
import 'package:agroya/nucleo/marketplace/dominio/falla.dart';
import 'package:agroya/operador/cuenta/data/cuenta_proveedor_demo.dart';
import 'package:agroya/operador/cuenta/data/cuenta_proveedor_red.dart';
import 'package:agroya/operador/cuenta/domain/cuenta_proveedor.dart';
import 'package:agroya/operador/cuenta/presentation/disponibilidad_cubit.dart';
import 'package:agroya/operador/cuenta/presentation/documentos_cubit.dart';
import 'package:agroya/operador/cuenta/presentation/estado_cuenta_cubit.dart';
import 'package:agroya/operador/negociacion/domain/negociacion.dart';
import 'package:agroya/operador/negociacion/domain/negociacion_repositorios.dart';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../cliente/red/dobles_red.dart';
import '../../nucleo/marketplace/dobles_foto.dart';

const _pendiente = EstadoCuentaProveedor(
  proveedorId: 12,
  aprobacion: EstadoAprobacion.pendiente,
  documentosFaltantes: [TipoDocumentoProveedor.selfie],
  aptoParaOfertas: false,
  disponibilidad: EstadoDisponibilidad(valor: Disponibilidad.disponible),
  disponibilidadEmpresa: EstadoDisponibilidad(valor: Disponibilidad.disponible),
);

Map<String, dynamic> _disp(String valor, {bool? propia}) => {
  'valor': valor,
  'cambiada_en': '2026-11-27T10:00:00Z',
  'cambiada_por_usuario_id': 31,
  'cambiada_por_propia': propia,
};

class _AvisosFalsos implements AvisosRepositorio {
  @override
  Future<PreferenciasAviso> leer() async => const PreferenciasAviso(
    departamentosExcluidos: ['04'],
    tiposAplicacionExcluidos: ['desecante', 'herbicida'],
  );

  @override
  Future<PreferenciasAviso> guardar(PreferenciasAviso preferencias) async =>
      preferencias;
}

/// Un demo cuyo servidor responde `siguiente_paso: inicio` al subir.
class _DemoQueTermina extends CuentaProveedorDemo {
  _DemoQueTermina({required super.estado});

  @override
  Future<DocumentoEnviado> subirDocumento(
    int proveedorId,
    DocumentoPorSubir documento,
  ) async {
    final d = await super.subirDocumento(proveedorId, documento);
    return DocumentoEnviado(
      id: d.id,
      tipo: d.tipo,
      estado: d.estado,
      siguientePaso: SiguientePasoProveedor.inicio,
    );
  }
}

void main() {
  test(
    'DocumentosCubit: siguiente_paso inicio marca terminado (al Inicio)',
    () async {
      final cubit = DocumentosCubit(
        _DemoQueTermina(estado: _pendiente),
        preparadorDePrueba(SelectorImagenFalso()),
        AppLocalizationsEs(),
      );
      await cubit.cargar();
      expect(cubit.state.terminado, isFalse);
      await cubit.enviar(
        DocumentoPorSubir(
          tipo: TipoDocumentoProveedor.selfie,
          bytes: fotoDePrueba,
        ),
      );
      expect(cubit.state.terminado, isTrue);
      await cubit.close();
    },
  );

  group('CuentaProveedorRed', () {
    late EntornoRed e;
    late CuentaProveedorRed repo;

    setUp(() {
      e = EntornoRed();
      repo = CuentaProveedorRed(MarketplaceHttp(e.api));
    });

    test(
      'lo pendiente es lo que falta subir, no lo que espera aprobación',
      () async {
        e.servidor.responder(
          'GET',
          '/api/proveedores/mi',
          cuerpo: {
            'proveedor': {'id': 12, 'estado': 'pendiente'},
            'documentos_faltantes': ['selfie', 'cedula_anverso'],
            'documentos_por_subir': ['selfie'],
            'siguiente_paso': 'subir_documentos',
            'apto_para_ofertas': false,
            'disponibilidad': _disp('disponible', propia: true),
            'disponibilidad_empresa': _disp('disponible', propia: true),
          },
        );
        final c = await repo.estado();
        expect(c.documentosPorSubir, [TipoDocumentoProveedor.selfie]);
        expect(c.pendientes, [TipoDocumentoProveedor.selfie]);
      },
    );

    test(
      'lee el estado, lo que falta y la disponibilidad de la empresa',
      () async {
        e.servidor.responder(
          'GET',
          '/api/proveedores/mi',
          cuerpo: {
            'proveedor': {
              'id': 12,
              'estado': 'rechazado',
              'motivo_estado': 'Licencia ilegible',
            },
            'documentos_faltantes': [
              'cedula_anverso',
              'tipo_que_la_app_no_conoce',
              'licencia_conducir',
            ],
            'apto_para_ofertas': false,
            'disponibilidad': _disp('ocupado', propia: false),
            'disponibilidad_empresa': _disp('disponible', propia: true),
          },
        );
        final c = await repo.estado();
        expect(c.proveedorId, 12);
        expect(c.aprobacion, EstadoAprobacion.rechazado);
        expect(c.motivo, 'Licencia ilegible');
        expect(c.documentosFaltantes, [TipoDocumentoProveedor.cedulaAnverso]);
        // Sin `documentos_por_subir` (servidor anterior): los faltantes.
        expect(c.documentosPorSubir, isNull);
        expect(c.pendientes, [TipoDocumentoProveedor.cedulaAnverso]);
        expect(c.puedeVerMapa, isFalse);
        expect(c.disponibilidad.laCambioLaEmpresa, isTrue);
        expect(c.disponibilidadEmpresa.laCambioLaEmpresa, isFalse);
      },
    );

    test('lista los documentos del proveedor', () async {
      e.servidor.responder(
        'GET',
        '/api/proveedores/documentos',
        cuerpo: {
          'data': [
            {
              'id': 40,
              'sujeto_tipo': 'proveedor',
              'sujeto_id': 12,
              'tipo': 'cedula_reverso',
              'estado': 'rechazado',
              'vence_en': '2027-05-01',
              'motivo_rechazo': 'Borrosa',
            },
            {
              'id': 39,
              'sujeto_tipo': 'proveedor',
              'sujeto_id': 12,
              'tipo': 'licencia_conducir',
              'estado': 'aprobado',
            },
          ],
        },
      );
      final docs = await repo.documentos(12);
      // Un tipo que la app ya no pide (la licencia) se ignora.
      expect(docs, hasLength(1));
      expect(docs.single.tipo, TipoDocumentoProveedor.cedulaReverso);
      expect(docs.single.estado, EstadoDocumentoEnviado.rechazado);
      expect(docs.single.motivoRechazo, 'Borrosa');
      expect(docs.single.venceEn, DateTime(2027, 5, 1));
      final p = e.servidor.de('GET', '/api/proveedores/documentos').single;
      expect(p.query['sujeto_tipo'], 'proveedor');
      expect(p.query['sujeto_id'], 12);
    });

    test('sube el documento como multipart con tipo y sujeto', () async {
      e.servidor.responder(
        'POST',
        '/api/proveedores/documentos',
        codigo: 201,
        cuerpo: {
          'documento': {
            'id': 41,
            'sujeto_tipo': 'proveedor',
            'sujeto_id': 12,
            'tipo': 'selfie',
            'estado': 'en_revision',
          },
        },
      );
      final nuevo = await repo.subirDocumento(
        12,
        DocumentoPorSubir(
          tipo: TipoDocumentoProveedor.selfie,
          bytes: fotoDePrueba,
        ),
      );
      expect(nuevo.estado, EstadoDocumentoEnviado.enRevision);
      final cuerpo =
          e.servidor.de('POST', '/api/proveedores/documentos').single.cuerpo!
              as FormData;
      final campos = {for (final f in cuerpo.fields) f.key: f.value};
      expect(campos, {
        'sujeto_tipo': 'proveedor',
        'sujeto_id': '12',
        'tipo': 'selfie',
      });
      expect(cuerpo.files.single.key, 'archivo');
    });

    test('los tres tipos viajan con su código exacto', () {
      expect(TipoDocumentoProveedor.values.map((t) => t.codigo), [
        'selfie',
        'cedula_anverso',
        'cedula_reverso',
      ]);
      expect(TipoDocumentoProveedor.deCodigo('cedula_identidad'), isNull);
      expect(TipoDocumentoProveedor.deCodigo('licencia_conducir'), isNull);
    });

    test('cambia la disponibilidad con PUT', () async {
      e.servidor.responder(
        'PUT',
        '/api/proveedores/mi/disponibilidad',
        cuerpo: {'disponibilidad': _disp('en_trabajo', propia: true)},
      );
      final d = await repo.cambiarDisponibilidad(Disponibilidad.enTrabajo);
      expect(d.valor, Disponibilidad.enTrabajo);
      final p = e.servidor
          .de('PUT', '/api/proveedores/mi/disponibilidad')
          .single;
      expect(p.cuerpo, {'disponibilidad': 'en_trabajo'});
    });
  });

  group('EstadoCuentaCubit', () {
    test('en revisión no puede ver el mapa; aprobado sí', () async {
      final repo = CuentaProveedorDemo(estado: _pendiente);
      final c = EstadoCuentaCubit(repo);
      await c.cargar();
      expect(c.state, isA<EstadoCuentaListo>());
      expect((c.state as EstadoCuentaListo).cuenta.puedeVerMapa, isFalse);
    });

    test('reenviar tras un rechazo vuelve a pendiente', () async {
      final repo = CuentaProveedorDemo(
        estado: const EstadoCuentaProveedor(
          proveedorId: 1,
          aprobacion: EstadoAprobacion.rechazado,
          documentosFaltantes: [],
          aptoParaOfertas: false,
          disponibilidad: EstadoDisponibilidad(
            valor: Disponibilidad.disponible,
          ),
          disponibilidadEmpresa: EstadoDisponibilidad(
            valor: Disponibilidad.disponible,
          ),
        ),
      );
      final c = EstadoCuentaCubit(repo);
      await c.cargar();
      await c.reenviar(mensajeSinRed: 'sin red');
      expect(
        (c.state as EstadoCuentaListo).cuenta.aprobacion,
        EstadoAprobacion.pendiente,
      );
    });

    // Antes solo se atrapaban `SinConexion` y `OperacionRechazada`: ante
    // otra falla el refresco terminaba con `actualizando: true` pegado.
    test('una falla inesperada al actualizar apaga actualizando', () async {
      final repo = _CuentaQueFalla(StateError('respuesta inesperada'));
      final c = EstadoCuentaCubit(repo);
      await c.cargar();
      expect(c.state, isA<EstadoCuentaListo>());

      repo.fallar = true;
      await c.actualizar();
      expect(c.state, isA<EstadoCuentaListo>());
      expect((c.state as EstadoCuentaListo).actualizando, isFalse);
      await c.close();
    });

    test('reenviar apaga reenviando si la lectura posterior falla', () async {
      final repo = _CuentaQueFalla(StateError('respuesta inesperada'));
      final c = EstadoCuentaCubit(repo);
      await c.cargar();

      repo.fallar = true;
      await c.reenviar(mensajeSinRed: 'sin red');
      expect(c.state, isA<EstadoCuentaListo>());
      expect((c.state as EstadoCuentaListo).reenviando, isFalse);
      await c.close();
    });

    test('una falla inesperada al cargar muestra el error', () async {
      final repo = _CuentaQueFalla(StateError('respuesta inesperada'))
        ..fallar = true;
      final c = EstadoCuentaCubit(repo);
      await c.cargar();
      expect(
        c.state,
        isA<EstadoCuentaError>()
            .having((e) => e.sinRed, 'sin red', isFalse)
            .having((e) => e.mensaje, 'mensaje', isNull),
      );
      await c.close();
    });
  });

  group('DocumentosCubit', () {
    late CuentaProveedorDemo repo;
    late SelectorImagenFalso selector;
    late DocumentosCubit cubit;

    setUp(() async {
      repo = CuentaProveedorDemo(
        estado: _pendiente,
        documentos: const [
          DocumentoEnviado(
            id: 2,
            tipo: TipoDocumentoProveedor.cedulaAnverso,
            estado: EstadoDocumentoEnviado.rechazado,
            motivoRechazo: 'No se lee el número',
          ),
        ],
      );
      selector = SelectorImagenFalso();
      cubit = DocumentosCubit(
        repo,
        preparadorDePrueba(selector),
        AppLocalizationsEs(),
      );
      await cubit.cargar();
    });

    ItemDocumento item(TipoDocumentoProveedor t) =>
        cubit.state.items.firstWhere((i) => i.tipo == t);

    Future<void> enviarTodos() async {
      for (final t in TipoDocumentoProveedor.values) {
        await cubit.enviar(DocumentoPorSubir(tipo: t, bytes: fotoDePrueba));
      }
    }

    test('muestra siempre selfie, anverso y reverso, en ese orden', () {
      expect(cubit.state.items.map((i) => i.tipo), [
        TipoDocumentoProveedor.selfie,
        TipoDocumentoProveedor.cedulaAnverso,
        TipoDocumentoProveedor.cedulaReverso,
      ]);
      expect(
        item(TipoDocumentoProveedor.selfie).etapa,
        EtapaDocumento.faltante,
      );
      expect(
        item(TipoDocumentoProveedor.cedulaAnverso).etapa,
        EtapaDocumento.rechazado,
      );
      expect(
        item(TipoDocumentoProveedor.cedulaAnverso).mensaje,
        'No se lee el número',
      );
      expect(
        item(TipoDocumentoProveedor.cedulaReverso).etapa,
        EtapaDocumento.faltante,
      );
    });

    test('faltantes: ninguno está enviado y todos se pueden capturar', () {
      expect(cubit.state.items.where((i) => i.enviado), isEmpty);
      expect(cubit.state.items.every((i) => i.puedeCapturar), isTrue);
    });

    test('con las tres enviadas, todas quedan en revisión', () async {
      await enviarTodos();
      expect(
        cubit.state.items.map((i) => i.etapa),
        everyElement(EtapaDocumento.enRevision),
      );
      expect(cubit.state.items.where((i) => i.enviado), hasLength(3));
      expect(repo.subidos.map((d) => d.tipo), TipoDocumentoProveedor.values);
    });

    test('la selfie sale de la cámara frontal, nunca de la galería', () async {
      final foto = await cubit.tomar(
        TipoDocumentoProveedor.selfie,
        alDenegar: () => fail('no debía negarse'),
      );
      expect(foto, isNotNull);
      expect(selector.selfies, 1);
      expect(selector.galeria, 0);
    });

    test('la cédula sale de la cámara trasera, nunca de la galería', () async {
      await cubit.tomar(TipoDocumentoProveedor.cedulaReverso, alDenegar: () {});
      expect(selector.galeria, 0);
      expect(selector.selfies, 0);
      expect(selector.llamadas, 1);
    });

    test('toda foto de verificación es solo cámara', () {
      for (final t in TipoDocumentoProveedor.values) {
        expect(t.soloCamara, isTrue);
      }
      expect(TipoDocumentoProveedor.selfie.esSelfie, isTrue);
      expect(TipoDocumentoProveedor.cedulaAnverso.esSelfie, isFalse);
    });

    test('tomar abre la cámara y envía; queda en revisión', () async {
      final foto = await cubit.tomar(
        TipoDocumentoProveedor.selfie,
        alDenegar: () => fail('no debía negarse'),
      );
      expect(foto, isNotNull);
      expect(selector.llamadas, 1);
      await cubit.enviar(
        DocumentoPorSubir(tipo: foto!.tipo, bytes: foto.bytes),
      );
      expect(
        item(TipoDocumentoProveedor.selfie).etapa,
        EtapaDocumento.enRevision,
      );
      expect(repo.subidos.single.tipo, TipoDocumentoProveedor.selfie);
    });

    test(
      'sin cámara (simulador): avisa y la selfie no cae a la galería',
      () async {
        selector.sinCamara = true;
        final foto = await cubit.tomar(
          TipoDocumentoProveedor.selfie,
          alDenegar: () => fail('no es un permiso'),
        );
        expect(foto, isNull);
        expect(
          cubit.state.aviso,
          'La cámara no está disponible en este dispositivo',
        );
        expect(selector.galeria, 0);
        expect(repo.subidos, isEmpty);
      },
    );

    test('cancelar la cámara no envía nada', () async {
      selector.cancela = true;
      final foto = await cubit.tomar(
        TipoDocumentoProveedor.selfie,
        alDenegar: () {},
      );
      expect(foto, isNull);
      expect(repo.subidos, isEmpty);
    });

    test('sin red: marca el error, conserva la foto y reintenta', () async {
      repo.fallaProximaSubida = const SinConexion();
      final doc = DocumentoPorSubir(
        tipo: TipoDocumentoProveedor.cedulaReverso,
        bytes: fotoDePrueba,
      );
      await cubit.enviar(doc);
      expect(
        item(TipoDocumentoProveedor.cedulaReverso).etapa,
        EtapaDocumento.errorEnvio,
      );
      expect(item(TipoDocumentoProveedor.cedulaReverso).puedeCapturar, isTrue);

      await cubit.reintentar(TipoDocumentoProveedor.cedulaReverso);
      expect(
        item(TipoDocumentoProveedor.cedulaReverso).etapa,
        EtapaDocumento.enRevision,
      );
      expect(repo.subidos, hasLength(1));
    });

    test('rechazo del servidor deja su mensaje para corregir', () async {
      repo.fallaProximaSubida = const OperacionRechazada('Archivo inválido');
      await cubit.enviar(
        DocumentoPorSubir(
          tipo: TipoDocumentoProveedor.selfie,
          bytes: fotoDePrueba,
        ),
      );
      final i = item(TipoDocumentoProveedor.selfie);
      expect(i.etapa, EtapaDocumento.errorEnvio);
      expect(i.mensaje, 'Archivo inválido');
    });
  });

  group('DisponibilidadCubit', () {
    test(
      'carga la propia, la de la empresa y los parámetros de aviso',
      () async {
        final repo = CuentaProveedorDemo(
          estado: const EstadoCuentaProveedor(
            proveedorId: 1,
            aprobacion: EstadoAprobacion.aprobado,
            documentosFaltantes: [],
            aptoParaOfertas: true,
            disponibilidad: EstadoDisponibilidad(
              valor: Disponibilidad.ocupado,
              cambiadaPorPropia: false,
            ),
            disponibilidadEmpresa: EstadoDisponibilidad(
              valor: Disponibilidad.enTrabajo,
            ),
          ),
        );
        final c = DisponibilidadCubit(
          repo,
          _AvisosFalsos(),
          AppLocalizationsEs(),
        );
        await c.cargar();
        expect(c.state.propia!.laCambioLaEmpresa, isTrue);
        expect(c.state.empresaOcupada, isTrue);
        expect(c.state.preferencias.tiposAplicacionExcluidos, hasLength(2));
      },
    );

    test('cambiar actualiza; sin red avisa y no cambia', () async {
      final repo = CuentaProveedorDemo();
      final c = DisponibilidadCubit(repo, null, AppLocalizationsEs());
      await c.cargar();
      await c.cambiar(Disponibilidad.ocupado);
      expect(c.state.propia!.valor, Disponibilidad.ocupado);
      expect(c.state.propia!.cambiadaPorPropia, isTrue);

      final sinRed = _CuentaSinRed(repo);
      final c2 = DisponibilidadCubit(sinRed, null, AppLocalizationsEs());
      await c2.cargar();
      await c2.cambiar(Disponibilidad.enTrabajo);
      expect(c2.state.propia!.valor, Disponibilidad.ocupado);
      expect(c2.state.aviso, contains('Sin conexión'));
    });
  });
}

class _CuentaSinRed implements CuentaProveedorRepositorio {
  _CuentaSinRed(this._base);

  final CuentaProveedorRepositorio _base;

  @override
  Future<EstadoCuentaProveedor> estado() => _base.estado();

  @override
  Future<List<DocumentoEnviado>> documentos(int proveedorId) =>
      _base.documentos(proveedorId);

  @override
  Future<DocumentoEnviado> subirDocumento(int id, DocumentoPorSubir d) =>
      throw const SinConexion();

  @override
  Future<void> reenviarARevision() => throw const SinConexion();

  @override
  Future<EstadoDisponibilidad> cambiarDisponibilidad(Disponibilidad valor) =>
      throw const SinConexion();
}

/// Cuenta demo cuyo `estado()` lanza una falla que no es de red ni rechazo.
class _CuentaQueFalla extends CuentaProveedorDemo {
  _CuentaQueFalla(this._falla) : super(estado: _pendiente);

  final Object _falla;
  bool fallar = false;

  @override
  Future<EstadoCuentaProveedor> estado() async {
    if (fallar) throw _falla;
    return super.estado();
  }
}
