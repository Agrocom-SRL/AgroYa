// Alta del operador independiente con correo de respaldo, mayoría de edad y
// versiones legales (agroya-web #414), contra los ejemplos de
// `docs/api/ejemplos/` copiados en `test/fixtures/api_cliente/`: el cuerpo
// enviado, el `422 version_legal_desactualizada`, los errores por campo y el
// cubit del registro.

import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:agroya/nucleo/auth/cuenta/domain/entrada_con_celular.dart';
import 'package:agroya/nucleo/auth/cuenta/domain/verificacion_codigo.dart';
import 'package:agroya/l10n/app_localizations_es.dart';
import 'package:agroya/nucleo/camara/selector_imagen.dart';
import 'package:agroya/nucleo/legal/data/legal_demo.dart';
import 'package:agroya/nucleo/legal/domain/legal.dart';
import 'package:agroya/operador/acceso/data/acceso_proveedor_red.dart';
import 'package:agroya/operador/acceso/domain/acceso_proveedor.dart';
import 'package:agroya/operador/acceso/presentation/registro_cubit.dart';
import 'package:flutter_test/flutter_test.dart';

import '../cliente/red/dobles_red.dart';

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

/// Los datos del ejemplo `proveedores-registro` de la API.
DatosPersona _personaDelEjemplo({String? terminos}) {
  final p = _peticion('proveedores-registro');
  return DatosPersona(
    nombres: p['nombres'] as String,
    apellidos: p['apellidos'] as String,
    documentoIdentidad: p['documento_identidad'] as String,
    telefono: p['telefono'] as String,
    usuario: p['username'] as String,
    contrasena: p['password'] as String,
    razonSocial: p['razon_social'] as String,
    documentoFiscal: p['documento_fiscal'] as String,
    correo: p['email'] as String,
    aceptacion: AceptacionLegal(
      terminosVersion: terminos ?? p['acepta_terminos_version'] as String,
      privacidadVersion: p['acepta_privacidad_version'] as String,
    ),
  );
}

class _AccesoQueRechaza implements AccesoProveedorRepositorio {
  _AccesoQueRechaza(this.falla);

  Object? falla;
  final enviados = <DatosPersona>[];

  @override
  Future<SesionProveedor?> sesionActual() async => null;

  @override
  Future<SesionProveedor> iniciarSesion({
    required String usuario,
    required String contrasena,
  }) async => SesionProveedor(nombre: 'M', usuario: usuario, rol: 'proveedor');

  @override
  Future<void> registrar(DatosPersona datos) async {
    enviados.add(datos);
    final f = falla;
    if (f != null) {
      falla = null;
      throw f;
    }
  }

  @override
  Future<RegistroConCelularResultado> registrarConCelular(
    DatosRegistroConCelular datos,
  ) => throw UnimplementedError();

  @override
  Future<EntradaConCelularResultado<SesionProveedor>> entrarConCelular(
    TokenDeVerificacion token,
  ) => throw UnimplementedError();

  @override
  Future<void> cerrarSesion() async {}
}

class _Drones implements RegistroDronesRepositorio {
  @override
  Future<int> registrarDron(DatosDron datos) async => 1;

  @override
  Future<void> subirFoto(int dronId, FotoDronLista foto) async {}
}

class _Imagenes implements SelectorImagen {
  @override
  Future<Uint8List?> tomarFoto() async => null;

  @override
  Future<Uint8List?> elegirDeGaleria() async => null;

  @override
  Future<Uint8List?> tomarSelfie() async => null;
}

void main() {
  group('AccesoProveedorRed.registrar', () {
    late EntornoRed red;
    late AccesoProveedorRed acceso;

    setUp(() {
      red = EntornoRed(token: null);
      acceso = AccesoProveedorRed(
        api: red.api,
        tokenStore: red.tokens,
        dispositivoStore: DispositivoFijo(),
        rolesPreferidos: const ['proveedor', 'operador'],
        nombreDispositivo: 'Agrocom Operador',
      );
    });

    test('envía el correo, la mayoría de edad y las versiones aceptadas '
        'como el ejemplo de la API', () async {
      red.servidor.responder(
        'POST',
        '/api/proveedores/registro',
        codigo: _estado('proveedores-registro'),
        cuerpo: _respuesta('proveedores-registro'),
      );
      await acceso.registrar(_personaDelEjemplo());
      final enviado = Map<String, dynamic>.from(
        red.servidor.de('POST', '/api/proveedores/registro').single.cuerpo!
            as Map,
      );
      final ejemplo = _peticion('proveedores-registro');
      for (final campo in [
        'tipo',
        'nombre',
        'username',
        'email',
        'password',
        'telefono',
        'razon_social',
        'documento_fiscal',
        'nombres',
        'apellidos',
        'documento_identidad',
        'mayor_de_edad',
        'acepta_terminos_version',
        'acepta_privacidad_version',
      ]) {
        expect(enviado[campo], ejemplo[campo], reason: campo);
      }
    });

    test('422 version_legal_desactualizada trae las vigentes', () async {
      red.servidor.responder(
        'POST',
        '/api/proveedores/registro',
        codigo: 422,
        cuerpo: _respuesta('clientes-registro-version-vieja'),
      );
      await expectLater(
        acceso.registrar(_personaDelEjemplo(terminos: '2025-1')),
        throwsA(
          isA<VersionLegalDesactualizada>().having(
            (e) => e.vigentes.privacidad.version,
            'privacidad vigente',
            '2026-2',
          ),
        ),
      );
    });

    test('422 sin correo ni mayoría marca cada campo', () async {
      red.servidor.responder(
        'POST',
        '/api/proveedores/registro',
        codigo: 422,
        cuerpo: _respuesta('clientes-registro-sin-mayoria'),
      );
      await expectLater(
        acceso.registrar(_personaDelEjemplo()),
        throwsA(
          isA<AccesoProveedorExcepcion>()
              .having((e) => e.motivo, 'motivo', MotivoFalloAcceso.validacion)
              .having(
                (e) => e.porCampo.keys,
                'campos',
                containsAll(['email', 'mayor_de_edad']),
              ),
        ),
      );
    });
  });

  group('RegistroCubit', () {
    test('versión desactualizada: no avanza, deja las vigentes nuevas y '
        'reintentar con las nuevas crea la cuenta', () async {
      final acceso = _AccesoQueRechaza(
        const VersionLegalDesactualizada(LegalDemo.vigentesNuevasDemo),
      );
      final cubit = RegistroCubit(
        l10n: AppLocalizationsEs(),
        acceso: acceso,
        drones: _Drones(),
        selector: _Imagenes(),
      );
      await cubit.crearCuenta(_personaDelEjemplo());
      expect(cubit.state.paso, PasoRegistro.cuenta);
      expect(cubit.state.enviando, isFalse);
      expect(cubit.state.mensaje, isNull);
      expect(cubit.state.vigentesNuevas, LegalDemo.vigentesNuevasDemo);

      await cubit.crearCuenta(_personaDelEjemplo(terminos: '2026-4'));
      expect(cubit.state.vigentesNuevas, isNull);
      expect(cubit.state.paso, PasoRegistro.dron);
      expect(acceso.enviados.last.aceptacion.terminosVersion, '2026-4');
      await cubit.close();
    });
  });

  test('un token de verificación inválido pide verificar el celular otra vez '
      '(ADR 0071)', () async {
    final acceso = _AccesoQueRechaza(
      const AccesoProveedorExcepcion(MotivoFalloAcceso.verificacionDeTelefono),
    );
    final cubit = RegistroCubit(
      l10n: AppLocalizationsEs(),
      acceso: acceso,
      drones: _Drones(),
      selector: _Imagenes(),
    );
    addTearDown(cubit.close);
    await cubit.crearCuenta(_personaDelEjemplo());
    expect(cubit.state.paso, PasoRegistro.cuenta);
    expect(cubit.state.verificarTelefono, isTrue);
    expect(cubit.state.mensaje, isNull);
    // Al reintentar, el aviso se limpia.
    await cubit.crearCuenta(_personaDelEjemplo());
    expect(cubit.state.verificarTelefono, isFalse);
    expect(cubit.state.paso, PasoRegistro.dron);
  });
}
