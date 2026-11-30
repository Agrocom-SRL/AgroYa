// Registro del cliente con correo de respaldo, mayoría de edad y versiones
// legales (agrocom-api #414), contra los ejemplos de `docs/api/ejemplos/`
// copiados en `test/fixtures/api_cliente/`: el cuerpo enviado, el
// `422 version_legal_desactualizada`, los errores por campo, el cubit y la
// demo sin red.

import 'dart:convert';
import 'dart:io';

import 'package:agrocom_field/cliente/acceso/data/acceso_demo.dart';
import 'package:agrocom_field/cliente/acceso/data/acceso_red.dart';
import 'package:agrocom_field/cliente/acceso/domain/acceso_repositorio.dart';
import 'package:agrocom_field/cliente/acceso/presentation/formulario_acceso_estado.dart';
import 'package:agrocom_field/cliente/acceso/presentation/registro_cliente_cubit.dart';
import 'package:agrocom_field/cliente/demo/almacen_demo_cliente.dart';
import 'package:agrocom_field/nucleo/legal/data/legal_demo.dart';
import 'package:agrocom_field/nucleo/legal/domain/legal.dart';
import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';

import '../red/dobles_red.dart';

Map<String, dynamic> _ejemplo(String nombre) =>
    jsonDecode(
          File('test/fixtures/api_cliente/$nombre.json').readAsStringSync(),
        )
        as Map<String, dynamic>;

Map<String, dynamic> _peticion(String nombre) => Map<String, dynamic>.from(
  (_ejemplo(nombre)['peticion'] as Map)['cuerpo'] as Map,
);

Map<String, dynamic> _respuesta(String nombre) => Map<String, dynamic>.from(
  (_ejemplo(nombre)['respuesta'] as Map)['cuerpo'] as Map,
);

int _estado(String nombre) =>
    (_ejemplo(nombre)['respuesta'] as Map)['estado'] as int;

class _Onboarding implements OnboardingStore {
  @override
  Future<bool> visto() async => true;

  @override
  Future<void> marcar() async {}
}

/// Los datos del ejemplo `clientes-registro` de la API.
DatosRegistroCliente _datosDelEjemplo({String? terminos}) {
  final p = _peticion('clientes-registro');
  return DatosRegistroCliente(
    nombre: p['nombre'] as String,
    telefono: p['telefono'] as String,
    usuario: p['username'] as String,
    contrasena: p['password'] as String,
    correo: p['email'] as String,
    aceptacion: AceptacionLegal(
      terminosVersion: terminos ?? p['acepta_terminos_version'] as String,
      privacidadVersion: p['acepta_privacidad_version'] as String,
    ),
  );
}

void main() {
  group('AccesoRed.registrar', () {
    late EntornoRed red;
    late AccesoRed acceso;

    setUp(() {
      red = EntornoRed(token: null);
      acceso = AccesoRed(
        api: red.api,
        tokenStore: red.tokens,
        dispositivoStore: DispositivoFijo(),
        onboarding: _Onboarding(),
      );
    });

    test('envía el correo, la mayoría de edad y las versiones aceptadas '
        'como el ejemplo de la API', () async {
      red.servidor.responder(
        'POST',
        '/api/clientes/registro',
        codigo: _estado('clientes-registro'),
        cuerpo: _respuesta('clientes-registro'),
      );
      // Sin token de vuelta: interesa solo el cuerpo del registro.
      red.servidor.responder('POST', '/api/auth/token', codigo: 500);
      await expectLater(
        acceso.registrar(_datosDelEjemplo()),
        throwsA(isA<AccesoExcepcion>()),
      );
      final enviado = Map<String, dynamic>.from(
        red.servidor.de('POST', '/api/clientes/registro').single.cuerpo! as Map,
      );
      final ejemplo = _peticion('clientes-registro');
      for (final campo in [
        'tipo',
        'nombre',
        'username',
        'email',
        'password',
        'telefono',
        'mayor_de_edad',
        'acepta_terminos_version',
        'acepta_privacidad_version',
      ]) {
        expect(enviado[campo], ejemplo[campo], reason: campo);
      }
      expect(enviado['mayor_de_edad'], isTrue);
    });

    test('422 version_legal_desactualizada trae las vigentes', () async {
      red.servidor.responder(
        'POST',
        '/api/clientes/registro',
        codigo: _estado('clientes-registro-version-vieja'),
        cuerpo: _respuesta('clientes-registro-version-vieja'),
      );
      await expectLater(
        acceso.registrar(_datosDelEjemplo(terminos: '2025-1')),
        throwsA(
          isA<VersionLegalDesactualizada>().having(
            (e) => e.vigentes.terminos.version,
            'términos vigentes',
            '2026-2',
          ),
        ),
      );
      expect(red.servidor.de('POST', '/api/auth/token'), isEmpty);
    });

    test('422 sin correo ni mayoría marca cada campo', () async {
      red.servidor.responder(
        'POST',
        '/api/clientes/registro',
        codigo: _estado('clientes-registro-sin-mayoria'),
        cuerpo: _respuesta('clientes-registro-sin-mayoria'),
      );
      await expectLater(
        acceso.registrar(_datosDelEjemplo()),
        throwsA(
          isA<AccesoExcepcion>()
              .having((e) => e.motivo, 'motivo', MotivoFalloAcceso.validacion)
              .having((e) => e.porCampo, 'por campo', {
                CampoAcceso.correo:
                    'Escribe un correo de respaldo: ahí te llegará el código '
                    'si olvidas tu contraseña.',
                CampoAcceso.mayorDeEdad:
                    'Para usar la app debes ser mayor de 18 años.',
              }),
        ),
      );
    });
  });

  group('RegistroClienteCubit', () {
    blocTest<RegistroClienteCubit, FormularioAccesoEstado>(
      'versión desactualizada deja las vigentes nuevas, sin aviso general',
      build: () => RegistroClienteCubit(
        AccesoDemo(AlmacenDemoCliente(), latencia: Duration.zero),
      ),
      act: (c) {
        final d = _datosDelEjemplo();
        return c.enviar(
          DatosRegistroCliente(
            nombre: d.nombre,
            telefono: d.telefono,
            usuario: AccesoDemo.usuarioTerminosViejos,
            contrasena: d.contrasena,
            correo: d.correo,
            aceptacion: AceptacionLegal.de(LegalDemo.vigentesDemo),
          ),
        );
      },
      expect: () => const [
        FormularioAccesoEstado(enviando: true),
        FormularioAccesoEstado(vigentesNuevas: LegalDemo.vigentesNuevasDemo),
      ],
      verify: (c) => expect(c.state.fallo, isNull),
    );
  });

  group('AccesoDemo (modo demo, sin red)', () {
    test('registra de punta a punta con las vigentes de la demo', () async {
      final demo = AccesoDemo(AlmacenDemoCliente(), latencia: Duration.zero);
      final vigentes = await LegalDemo().vigentes();
      final sesion = await demo.registrar(
        DatosRegistroCliente(
          nombre: 'Ana Roca',
          telefono: '77123456',
          usuario: 'ana.finca',
          contrasena: 'segura123',
          correo: 'ana.roca@correo.bo',
          aceptacion: AceptacionLegal.de(vigentes),
        ),
      );
      expect(sesion.usuario, 'ana.finca');
      expect(await demo.sesionActual(), sesion);
    });

    test('«terminosviejos» pide aceptar los nuevos y después entra', () async {
      final demo = AccesoDemo(AlmacenDemoCliente(), latencia: Duration.zero);
      DatosRegistroCliente datos(VersionesLegales v) => DatosRegistroCliente(
        nombre: 'Ana Roca',
        telefono: '77123456',
        usuario: AccesoDemo.usuarioTerminosViejos,
        contrasena: 'segura123',
        correo: 'ana.roca@correo.bo',
        aceptacion: AceptacionLegal.de(v),
      );
      await expectLater(
        demo.registrar(datos(LegalDemo.vigentesDemo)),
        throwsA(isA<VersionLegalDesactualizada>()),
      );
      final sesion = await demo.registrar(datos(LegalDemo.vigentesNuevasDemo));
      expect(sesion.usuario, AccesoDemo.usuarioTerminosViejos);
    });
  });
}
