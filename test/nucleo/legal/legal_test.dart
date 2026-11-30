// Versiones legales del registro: el mapeo de `GET /api/legal/vigentes` y
// del `422 version_legal_desactualizada` contra los ejemplos de
// `agrocom-api` (`docs/api/ejemplos/`, copiados en `test/fixtures/api_cliente/`),
// el repositorio de red, el de la demo, el cubit y la aceptación que viaja en
// el registro.

import 'dart:convert';
import 'dart:io';

import 'package:agrocom_field/nucleo/legal/data/legal_demo.dart';
import 'package:agrocom_field/nucleo/legal/data/legal_red.dart';
import 'package:agrocom_field/nucleo/legal/domain/legal.dart';
import 'package:agrocom_field/nucleo/legal/presentation/legal_cubit.dart';
import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../cliente/red/dobles_red.dart';

Map<String, dynamic> _ejemplo(String nombre) =>
    jsonDecode(
          File('test/fixtures/api_cliente/$nombre.json').readAsStringSync(),
        )
        as Map<String, dynamic>;

Object? _respuesta(String nombre) =>
    (_ejemplo(nombre)['respuesta'] as Map)['cuerpo'];

Map<String, dynamic> _peticion(String nombre) => Map<String, dynamic>.from(
  (_ejemplo(nombre)['peticion'] as Map)['cuerpo'] as Map,
);

class _LegalQueFalla implements LegalRepositorio {
  _LegalQueFalla(this.motivo);

  MotivoFalloLegal? motivo;

  @override
  Future<VersionesLegales> vigentes() async {
    final m = motivo;
    if (m != null) throw LegalExcepcion(m);
    return LegalDemo.vigentesDemo;
  }
}

void main() {
  group('MapeoLegal', () {
    test('lee las vigentes del ejemplo de GET /api/legal/vigentes', () {
      final v = MapeoLegal.vigentes(_respuesta('legal-vigentes'))!;
      expect(v.terminos.version, '2026-2');
      expect(v.terminos.vigenteDesde, '2026-11-27');
      expect(v.terminos.url, 'http://localhost/terminos');
      expect(v.privacidad.version, '2026-2');
      expect(v.privacidad.url, 'http://localhost/privacidad');
      expect(v.edadMinima, 18);
    });

    test('un cuerpo sin los dos documentos no es válido', () {
      expect(MapeoLegal.vigentes(null), isNull);
      expect(MapeoLegal.vigentes({'terminos': {}}), isNull);
      expect(
        MapeoLegal.vigentes({
          'terminos': {'version': '2026-2', 'url': 'u'},
          'privacidad': {'version': '', 'url': 'u'},
        }),
        isNull,
      );
    });

    test('reconoce version_legal_desactualizada y trae las vigentes', () {
      final cuerpo = _respuesta('clientes-registro-version-vieja');
      final v = MapeoLegal.desactualizada(cuerpo)!;
      expect(v.terminos.version, '2026-2');
      expect(v.privacidad.version, '2026-2');
      expect(v.edadMinima, 18);
    });

    test('un 422 de validación por campo no es versión desactualizada', () {
      expect(
        MapeoLegal.desactualizada(_respuesta('clientes-registro-sin-mayoria')),
        isNull,
      );
    });
  });

  group('AceptacionLegal', () {
    test('viaja con los mismos campos y valores del ejemplo del registro', () {
      final ejemplo = _peticion('clientes-registro');
      final aceptacion = AceptacionLegal.de(
        MapeoLegal.vigentes(_respuesta('legal-vigentes'))!,
      );
      expect(aceptacion.aCuerpo(), {
        'mayor_de_edad': ejemplo['mayor_de_edad'],
        'acepta_terminos_version': ejemplo['acepta_terminos_version'],
        'acepta_privacidad_version': ejemplo['acepta_privacidad_version'],
      });
    });
  });

  group('ReglasCorreo', () {
    test('acepta un correo y rechaza lo que no lo es', () {
      expect(ReglasCorreo.esValido('juana.rojas@correo.bo'), isTrue);
      expect(ReglasCorreo.esValido('  ana@campo.com.bo '), isTrue);
      expect(ReglasCorreo.esValido('juana.rojas'), isFalse);
      expect(ReglasCorreo.esValido('juana@correo'), isFalse);
      expect(ReglasCorreo.esValido('ju ana@correo.bo'), isFalse);
      expect(ReglasCorreo.esValido(''), isFalse);
    });
  });

  group('LegalRed', () {
    test('pide las vigentes sin sesión', () async {
      final red = EntornoRed(token: null);
      red.servidor.responder(
        'GET',
        '/api/legal/vigentes',
        cuerpo: _respuesta('legal-vigentes'),
      );
      final v = await LegalRed(red.api).vigentes();
      expect(v.terminos.version, '2026-2');
      final peticion = red.servidor.de('GET', '/api/legal/vigentes').single;
      expect(peticion.token, isNull);
    });

    test('sin red avisa que falta conexión', () async {
      final red = EntornoRed(token: null)..servidor.sinRed = true;
      await expectLater(
        LegalRed(red.api).vigentes(),
        throwsA(
          isA<LegalExcepcion>().having(
            (e) => e.motivo,
            'motivo',
            MotivoFalloLegal.sinConexion,
          ),
        ),
      );
    });

    test('un error del servidor o un cuerpo raro es desconocido', () async {
      final red = EntornoRed(token: null);
      red.servidor.responder('GET', '/api/legal/vigentes', codigo: 500);
      await expectLater(
        LegalRed(red.api).vigentes(),
        throwsA(
          isA<LegalExcepcion>().having(
            (e) => e.motivo,
            'motivo',
            MotivoFalloLegal.desconocido,
          ),
        ),
      );
      red.servidor.responder(
        'GET',
        '/api/legal/vigentes',
        cuerpo: {'terminos': 'x'},
      );
      await expectLater(
        LegalRed(red.api).vigentes(),
        throwsA(isA<LegalExcepcion>()),
      );
    });
  });

  group('LegalDemo', () {
    test('responde sin red con la versión 2026-3', () async {
      final v = await LegalDemo().vigentes();
      expect(v.terminos.version, '2026-3');
      expect(v.privacidad.version, '2026-3');
      expect(v.terminos.url, startsWith('https://'));
      expect(v.edadMinima, 18);
    });
  });

  group('LegalCubit', () {
    blocTest<LegalCubit, EstadoLegal>(
      'carga las vigentes',
      build: () => LegalCubit(LegalDemo()),
      act: (c) => c.cargar(),
      expect: () => const [
        EstadoLegal(),
        EstadoLegal(fase: FaseLegal.lista, vigentes: LegalDemo.vigentesDemo),
      ],
    );

    blocTest<LegalCubit, EstadoLegal>(
      'sin red queda en sinConexion',
      build: () => LegalCubit(_LegalQueFalla(MotivoFalloLegal.sinConexion)),
      act: (c) => c.cargar(),
      expect: () => const [
        EstadoLegal(),
        EstadoLegal(fase: FaseLegal.sinConexion),
      ],
    );

    test('reintentar con red ya carga', () async {
      final legal = _LegalQueFalla(MotivoFalloLegal.desconocido);
      final cubit = LegalCubit(legal);
      await cubit.cargar();
      expect(cubit.state.fase, FaseLegal.error);
      legal.motivo = null;
      await cubit.cargar();
      expect(cubit.state.fase, FaseLegal.lista);
      expect(cubit.state.vigentes, LegalDemo.vigentesDemo);
      await cubit.close();
    });

    blocTest<LegalCubit, EstadoLegal>(
      'cambiaron reemplaza las versiones y lo marca',
      build: () => LegalCubit(LegalDemo()),
      act: (c) => c.cambiaron(LegalDemo.vigentesNuevasDemo),
      expect: () => const [
        EstadoLegal(
          fase: FaseLegal.lista,
          vigentes: LegalDemo.vigentesNuevasDemo,
          cambiaron: true,
        ),
      ],
    );
  });
}
