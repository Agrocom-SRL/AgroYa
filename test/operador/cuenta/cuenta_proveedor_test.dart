import 'package:agroya/l10n/app_localizations_es.dart';
import 'package:agroya/nucleo/api/marketplace_http.dart';
import 'package:agroya/nucleo/marketplace/dominio/dominio.dart'
    show EstadoAprobacion;
import 'package:agroya/nucleo/marketplace/dominio/falla.dart';
import 'package:agroya/operador/cuenta/data/cuenta_proveedor_demo.dart';
import 'package:agroya/operador/cuenta/data/cuenta_proveedor_red.dart';
import 'package:agroya/operador/cuenta/domain/cuenta_proveedor.dart';
import 'package:agroya/operador/cuenta/presentation/disponibilidad_cubit.dart';
import 'package:agroya/operador/negociacion/domain/negociacion.dart';
import 'package:agroya/operador/negociacion/domain/negociacion_repositorios.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../cliente/red/dobles_red.dart';

Map<String, dynamic> _disp(String valor, {bool? propia}) => {
  'valor': valor,
  'cambiada_en': '2026-11-27T10:00:00Z',
  'cambiada_por_usuario_id': 31,
  'cambiada_por_propia': propia,
};

class _AvisosFalsos implements AvisosRepositorio {
  @override
  Future<PreferenciasAviso> leer() async => const PreferenciasAviso(
    departamentosTrabajo: ['04'],
    tiposAplicacionExcluidos: ['desecante', 'herbicida'],
  );

  @override
  Future<PreferenciasAviso> guardar(PreferenciasAviso preferencias) async =>
      preferencias;
}

void main() {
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
            'disponibilidad_proveedor': _disp('disponible', propia: true),
          },
        );
        final c = await repo.estado();
        expect(c.documentosPorSubir, [TipoDocumentoProveedor.selfie]);
        expect(c.pendientes, [TipoDocumentoProveedor.selfie]);
      },
    );

    test(
      'lee el estado, lo que falta y la disponibilidad del proveedor',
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
            'disponibilidad_proveedor': _disp('disponible', propia: true),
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
        expect(c.disponibilidad.laCambioOtraCuenta, isTrue);
        expect(c.disponibilidadProveedor.laCambioOtraCuenta, isFalse);
      },
    );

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

  group('DisponibilidadCubit', () {
    test(
      'carga la propia, la del proveedor y los parámetros de aviso',
      () async {
        final repo = CuentaProveedorDemo(
          conEncargado: true,
          estado: const EstadoCuentaProveedor(
            proveedorId: 1,
            aprobacion: EstadoAprobacion.aprobado,
            documentosFaltantes: [],
            aptoParaOfertas: true,
            disponibilidad: EstadoDisponibilidad(
              valor: Disponibilidad.ocupado,
              cambiadaPorPropia: false,
            ),
            disponibilidadProveedor: EstadoDisponibilidad(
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
        expect(c.state.propia!.laCambioOtraCuenta, isTrue);
        expect(c.state.proveedorOcupado, isTrue);
        expect(c.state.preferencias.tiposAplicacionExcluidos, hasLength(2));
      },
    );

    test('el independiente ocupado no tiene encargado que avisar', () async {
      final c = DisponibilidadCubit(
        CuentaProveedorDemo(),
        null,
        AppLocalizationsEs(),
      );
      await c.cargar();
      await c.cambiar(Disponibilidad.ocupado);
      expect(c.state.propia!.valor, Disponibilidad.ocupado);
      expect(c.state.proveedorOcupado, isFalse);
      await c.cargar();
      expect(c.state.proveedorOcupado, isFalse);
      await c.cambiar(Disponibilidad.disponible);
      expect(c.state.proveedorOcupado, isFalse);
    });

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

  test('cada estado tiene su frase completa', () {
    final l10n = AppLocalizationsEs();
    expect(
      l10n.disponibilidadTeMarcaron('ocupado'),
      'Te marcaron como ocupado',
    );
    expect(
      l10n.disponibilidadTeMarcaron('en_trabajo'),
      'Te marcaron en trabajo',
    );
    expect(
      l10n.disponibilidadTeMarcaron('disponible'),
      'Te marcaron como disponible',
    );
    expect(
      l10n.disponibilidadEncargadoOcupado('en_trabajo'),
      startsWith('Tu encargado está en un trabajo:'),
    );
    expect(
      l10n.disponibilidadEncargadoOcupado('ocupado'),
      startsWith('Tu encargado está ocupado:'),
    );
  });
}

class _CuentaSinRed implements CuentaProveedorRepositorio {
  _CuentaSinRed(this._base);

  final CuentaProveedorRepositorio _base;

  @override
  Future<bool> tieneEncargado() async => false;

  @override
  Future<EstadoCuentaProveedor> estado() => _base.estado();

  @override
  Future<void> reenviarARevision() => throw const SinConexion();

  @override
  Future<EstadoDisponibilidad> cambiarDisponibilidad(Disponibilidad valor) =>
      throw const SinConexion();
}
