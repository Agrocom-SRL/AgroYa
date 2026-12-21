import 'package:agroya/nucleo/auth/prerregistro_store.dart';
import 'package:agroya/nucleo/auth/cuenta/domain/entrada_con_celular.dart';
import 'package:agroya/nucleo/auth/cuenta/domain/verificacion_codigo.dart';
import 'package:agroya/l10n/app_localizations_es.dart';
// Contratos del operador, ingreso y registro, en modo campo: comportamiento, estados, texto al 200 % y goldens.

import 'dart:typed_data';

import 'package:agroya/nucleo/auth/registro/domain/registro_con_celular.dart';
import 'package:agroya/nucleo/camara/selector_imagen.dart';
import 'package:agroya/operador/acceso/domain/acceso_proveedor.dart';
import 'package:agroya/operador/acceso/presentation/acceso_cubit.dart';
import 'package:agroya/operador/acceso/presentation/acceso_pantallas.dart';
import 'package:agroya/operador/acceso/presentation/registro_cubit.dart';
import 'package:agroya/operador/acceso/presentation/registro_proveedor_pantalla.dart';
import 'package:agroya/nucleo/marketplace/dominio/dominio.dart';
import 'package:agroya/operador/contratos/data/contratos_demo.dart';
import 'package:agroya/operador/contratos/domain/contrato.dart';
import 'package:decimal/decimal.dart';
import 'package:agroya/operador/contratos/presentation/contrato_pantalla.dart';
import 'package:agroya/operador/contratos/presentation/contratos_pantalla.dart';
import 'package:agroya/nucleo/ui/tokens_campo.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../nucleo/auth/cuenta/ayudas_verificacion.dart';
import 'ayudas.dart';

class _AccesoFalso implements AccesoProveedorRepositorio {
  _AccesoFalso({
    this.entrada = const EntradaConCelularSinCuenta(),
    this.sinRed = false,
  });

  /// Lo que responde la entrada con el celular.
  final EntradaConCelularResultado<SesionProveedor> entrada;

  /// Hay sesión guardada pero no se puede validar: sin red al abrir.
  final bool sinRed;

  @override
  Future<SesionProveedor?> sesionActual() async {
    if (sinRed) throw Exception('sin red');
    return null;
  }

  @override
  Future<RegistroProveedorResultado> registrarConCelular(
    DatosRegistroConCelular datos,
  ) => throw UnimplementedError();

  @override
  Future<EntradaConCelularResultado<SesionProveedor>> entrarConCelular(
    TokenDeVerificacion token,
  ) async => entrada;

  @override
  Future<void> cerrarSesion() async {}
}

class _DronesFalso implements RegistroDronesRepositorio {
  @override
  Future<int> registrarDron(DatosDron datos) async => 1;

  @override
  Future<void> subirFoto(int dronId, FotoDronLista foto) async {}
}

class _Imagenes implements SelectorImagen {
  @override
  Future<Uint8List?> tomarFoto() async => null;

  @override
  Future<Uint8List?> tomarSelfie() async => null;

  @override
  Future<Uint8List?> elegirDeGaleria() async => null;
}

void main() {
  setUpAll(cargarFuentes);

  late EntornoNegociacion entorno;
  setUp(() => entorno = EntornoNegociacion());

  Future<void> esperar(WidgetTester tester) async {
    await tester.pump();
    // Las imágenes de assets (el logo) se decodifican fuera del reloj falso:
    // sin esta espera el primer golden del archivo sale sin logo.
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 200)),
    );
    await tester.pump(const Duration(milliseconds: 50));
    await tester.pump(const Duration(milliseconds: 50));
  }

  group('Trabajos del equipo', () {
    for (final (tamano, escala) in matriz) {
      testWidgets('la lista se lee completa en ${sufijo(tamano, escala)}', (
        tester,
      ) async {
        await montar(
          tester,
          const ContratosPantalla(),
          dependencias: entorno.dependencias,
          tamano: tamano,
          escala: escala,
        );
        await esperar(tester);
        expect(find.text('Servicio'), findsOneWidget);
        expect(tester.takeException(), isNull);
        await decodificarImagenes(tester);
        await golden(tester, 'servicios_${sufijo(tamano, escala)}');
      });
    }

    testWidgets('los contratos se listan con su precio y monto, sin avance', (
      tester,
    ) async {
      await montar(
        tester,
        const ContratosPantalla(),
        dependencias: entorno.dependencias,
      );
      await esperar(tester);
      expect(find.text('Trabajo en marcha'), findsNWidgets(2));
      expect(find.text('Trabajo finalizado'), findsOneWidget);
      expect(find.textContaining('51,2', findRichText: true), findsNothing);
      expect(find.textContaining('%', findRichText: true), findsNothing);
    });

    testWidgets('sin red muestra el error con «Reintentar» y recarga', (
      tester,
    ) async {
      final sinRed = EntornoNegociacion(
        contratos: ContratosDemo(reloj: relojFijo)..sinRed = true,
      );
      await montar(
        tester,
        const ContratosPantalla(),
        dependencias: sinRed.dependencias,
      );
      await esperar(tester);
      expect(find.text('No pudimos leer tus trabajos'), findsOneWidget);
      expect(find.textContaining('Necesitamos señal'), findsOneWidget);
      expect(find.text('Trabajo en marcha'), findsNothing);
      sinRed.contratosDemo.sinRed = false;
      await tester.tap(find.text('Reintentar ahora'));
      await esperar(tester);
      expect(find.text('No pudimos leer tus trabajos'), findsNothing);
      expect(find.text('Trabajo en marcha'), findsNWidgets(2));
    });

    testWidgets('un error del servidor lo dice y deja reintentar', (
      tester,
    ) async {
      final conError = EntornoNegociacion(
        contratos: ContratosDemo(reloj: relojFijo)..conError = true,
      );
      await montar(
        tester,
        const ContratosPantalla(),
        dependencias: conError.dependencias,
      );
      await esperar(tester);
      expect(find.text('No pudimos leer tus trabajos'), findsOneWidget);
      expect(find.textContaining('Algo falló'), findsOneWidget);
      expect(find.text('Reintentar ahora'), findsOneWidget);
    });

    testWidgets('jalar para actualizar vuelve a pedir los contratos', (
      tester,
    ) async {
      await montar(
        tester,
        const ContratosPantalla(),
        dependencias: entorno.dependencias,
      );
      await esperar(tester);
      entorno.contratosDemo.sinRed = true;
      await tester.drag(find.byType(ListView).first, const Offset(0, 400));
      await tester.pumpAndSettle();
      // Con datos a la vista, el fallo solo avisa y conserva la lista.
      expect(
        find.byKey(const ValueKey('servicios-actualizacion-fallo')),
        findsOneWidget,
      );
      expect(find.text('Trabajo en marcha'), findsNWidgets(2));
    });

    testWidgets('sin servicios, el vacío explica cuándo aparecerán', (
      tester,
    ) async {
      final vacio = EntornoNegociacion(
        contratos: ContratosDemo(reloj: relojFijo, vacia: true),
      );
      await montar(
        tester,
        const ContratosPantalla(),
        dependencias: vacio.dependencias,
        tamano: telefonoChico,
      );
      await esperar(tester);
      expect(
        find.text('Todavía no tienes un servicio adjudicado'),
        findsOneWidget,
      );
      await decodificarImagenes(tester);
      await golden(tester, 'servicios_vacio_360x640_x1');
    });
  });

  group('Trabajo', () {
    Future<void> abrir(
      WidgetTester tester,
      int id, {
      Size tamano = telefonoGrande,
      double escala = 1.0,
    }) async {
      final elegido = (await entorno.contratosDemo.listar()).firstWhere(
        (c) => c.id == id,
      );
      await montar(
        tester,
        ContratoPantalla(contrato: elegido),
        dependencias: entorno.dependencias,
        tamano: tamano,
        escala: escala,
        envolverEnScaffold: false,
      );
      await esperar(tester);
    }

    testWidgets('un terreno sin contorno muestra igual el nombre', (
      tester,
    ) async {
      final sinContorno = Contrato(
        id: 99,
        estado: EstadoContrato.enCurso,
        hectareas: Decimal.parse('40'),
        terreno: Lote(
          id: 'servicio-99',
          nombre: 'Finca Los Tajibos',
          ubicacion: 'Warnes, Santa Cruz',
          cultivo: 'Soya',
          hectareas: Decimal.parse('40'),
          poligono: const [],
        ),
      );
      await montar(
        tester,
        ContratoPantalla(contrato: sinContorno),
        dependencias: entorno.dependencias,
        envolverEnScaffold: false,
      );
      await esperar(tester);
      expect(find.text('Finca Los Tajibos'), findsWidgets);
      expect(tester.takeException(), isNull);
    });

    for (final (tamano, escala) in matriz) {
      testWidgets('en ejecución se lee completo en ${sufijo(tamano, escala)}', (
        tester,
      ) async {
        await abrir(tester, 10, tamano: tamano, escala: escala);
        expect(find.text('Pasar a «En trabajo»'), findsOneWidget);
        expect(tester.takeException(), isNull);
        await decodificarImagenes(tester);
        await golden(tester, 'servicio_en_ejecucion_${sufijo(tamano, escala)}');
      });
    }

    testWidgets('muestra la persona de contacto con su cargo y su empresa', (
      tester,
    ) async {
      await abrir(tester, 10);
      await tester.scrollUntilVisible(
        find.byKey(const ValueKey('trabajo-detalle-parte')),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('Cliente'), findsOneWidget);
      expect(find.text('Rosario Antelo Vaca'), findsOneWidget);
      expect(
        find.text('Gerente · Agropecuaria San Rafael SRL'),
        findsOneWidget,
      );
      expect(find.text('+591 76543210'), findsOneWidget);
    });

    testWidgets('adjudicado: una sola acción principal, pasar a En trabajo', (
      tester,
    ) async {
      await abrir(tester, 9);
      expect(find.text('Pasar a «En trabajo»'), findsOneWidget);
      expect(find.text('Marcar en ejecución'), findsNothing);
      expect(find.text('Subir foto de avance'), findsNothing);
      await decodificarImagenes(tester);
      await golden(tester, 'servicio_adjudicado_412x915_x1');
      await tester.tap(find.text('Pasar a «En trabajo»'));
      await esperar(tester);
      expect(find.text('Pasar a «En trabajo»'), findsNothing);
      await irA(tester, find.byKey(const ValueKey('aviso-en-trabajo')));
      expect(find.byKey(const ValueKey('aviso-en-trabajo')), findsOneWidget);
    });

    testWidgets('el contacto del cliente se ve tras la adjudicación', (
      tester,
    ) async {
      await abrir(tester, 9);
      await irA(tester, find.text('Luis Antelo'));
      expect(find.text('+591 71234567'), findsOneWidget);
    });
  });

  group('Ingreso y registro', () {
    Widget conAcceso(Widget hijo) => MultiRepositoryProvider(
      providers: [
        RepositoryProvider<AccesoProveedorRepositorio>.value(
          value: _AccesoFalso(),
        ),
        RepositoryProvider<RegistroDronesRepositorio>.value(
          value: _DronesFalso(),
        ),
        RepositoryProvider<SelectorImagen>.value(value: _Imagenes()),
      ],
      child: BlocProvider(
        create: (_) =>
            AccesoCubit(_AccesoFalso(), AppLocalizationsEs())..iniciar(),
        child: hijo,
      ),
    );

    Widget conEntrada(
      EntradaConCelularResultado<SesionProveedor> entrada,
      Widget hijo,
    ) {
      final acceso = _AccesoFalso(entrada: entrada);
      return MultiRepositoryProvider(
        providers: [
          RepositoryProvider<AccesoProveedorRepositorio>.value(value: acceso),
          RepositoryProvider<RegistroDronesRepositorio>.value(
            value: _DronesFalso(),
          ),
          RepositoryProvider<SelectorImagen>.value(value: _Imagenes()),
        ],
        child: BlocProvider(
          create: (_) => AccesoCubit(acceso, AppLocalizationsEs())..iniciar(),
          child: hijo,
        ),
      );
    }

    Future<void> montarEntrada(
      WidgetTester tester,
      EntradaConCelularResultado<SesionProveedor> entrada,
    ) async {
      await montar(
        tester,
        PuertaAcceso(construir: (_, _) => const Text('superficie-operador')),
        dependencias: entorno.dependencias,
        envolverEnScaffold: false,
        envoltorios: [(hijo) => conEntrada(entrada, hijo)],
      );
      await esperar(tester);
    }

    for (final (tamano, escala) in matriz) {
      testWidgets('la entrada pide el correo en ${sufijo(tamano, escala)}', (
        tester,
      ) async {
        await montar(
          tester,
          PuertaAcceso(
            construir: (_, _) => const SizedBox(),
            nota: 'Servidor localhost:8000 · v0.1.0+1',
          ),
          dependencias: entorno.dependencias,
          tamano: tamano,
          escala: escala,
          envolverEnScaffold: false,
          envoltorios: [conAcceso],
        );
        await esperar(tester);
        expect(find.byKey(const Key('verificacion-celular')), findsOneWidget);
        expect(find.byKey(const Key('entrada-crear-cuenta')), findsOneWidget);
        expect(find.text('Usuario'), findsNothing);
        expect(tester.takeException(), isNull);
        await golden(tester, 'entrada_${sufijo(tamano, escala)}');
      });
    }

    testWidgets('sin red con sesión guardada muestra «Sin señal»', (
      tester,
    ) async {
      final acceso = _AccesoFalso(sinRed: true);
      await montar(
        tester,
        PuertaAcceso(construir: (_, _) => const Text('superficie-operador')),
        dependencias: entorno.dependencias,
        envolverEnScaffold: false,
        envoltorios: [
          (hijo) => RepositoryProvider<AccesoProveedorRepositorio>.value(
            value: acceso,
            child: BlocProvider(
              create: (_) =>
                  AccesoCubit(acceso, AppLocalizationsEs())..iniciar(),
              child: hijo,
            ),
          ),
        ],
      );
      await esperar(tester);
      expect(find.byKey(const Key('reintentar-sesion')), findsOneWidget);
      expect(find.byKey(const Key('verificacion-celular')), findsNothing);
      expect(find.text('superficie-operador'), findsNothing);
      expect(tester.takeException(), isNull);
      await golden(tester, 'sin_senal_412x915_x1');
    });

    testWidgets('con el código verificado entra a la app', (tester) async {
      await montarEntrada(
        tester,
        const EntradaConCelularAbierta(
          sesion: SesionProveedor(
            nombre: 'Rodrigo',
            usuario: 'rodrigo',
            rol: 'operador',
          ),
          falta: [],
        ),
      );
      await verificarCelularEnRegistro(tester);
      expect(find.text('superficie-operador'), findsOneWidget);
    });

    testWidgets('un número sin cuenta sigue al registro sin volver a pedirlo', (
      tester,
    ) async {
      await montarEntrada(tester, const EntradaConCelularSinCuenta());
      await verificarCelularEnRegistro(tester);
      expect(find.byType(RegistroProveedorPantalla), findsOneWidget);
      expect(find.textContaining('1 de 3'), findsOneWidget);
      expect(find.byKey(const Key('verificacion-celular')), findsNothing);
    });

    testWidgets('si la entrada falla vuelve a pedir el número con el aviso', (
      tester,
    ) async {
      await montarEntrada(
        tester,
        const EntradaConCelularFallida(
          MotivoFallaEntradaConCelular.cuentaDeshabilitada,
        ),
      );
      await verificarCelularEnRegistro(tester);
      expect(
        find.text(AppLocalizationsEs().proveedorEntradaCuentaDeshabilitada),
        findsOneWidget,
      );
      expect(find.byKey(const Key('verificacion-celular')), findsOneWidget);
    });

    testWidgets('sin señal la entrada lo avisa y deja reintentar', (
      tester,
    ) async {
      await montarEntrada(
        tester,
        const EntradaConCelularFallida(
          MotivoFallaEntradaConCelular.sinConexion,
        ),
      );
      await verificarCelularEnRegistro(tester);
      expect(find.textContaining('Sin conexión'), findsOneWidget);
      expect(find.byKey(const Key('verificacion-celular')), findsOneWidget);
    });

    testWidgets('«Crear cuenta» abre el registro por celular', (tester) async {
      await montarEntrada(tester, const EntradaConCelularSinCuenta());
      await tester.tap(find.byKey(const Key('entrada-crear-cuenta')));
      await tester.pumpAndSettle();
      expect(find.byType(RegistroProveedorPantalla), findsOneWidget);
    });

    Future<void> escribirNombre(WidgetTester tester) async {
      expect(find.byKey(const Key('paso-nombre-nombre')), findsOneWidget);
      await tester.enterText(
        find.descendant(
          of: find.byKey(const Key('paso-nombre-nombre')),
          matching: find.byType(EditableText),
        ),
        'Ana',
      );
      await tester.enterText(
        find.descendant(
          of: find.byKey(const Key('paso-nombre-apellido')),
          matching: find.byType(EditableText),
        ),
        'Rojas',
      );
      await tester.pump();
      await tester.ensureVisible(
        find.byKey(const Key('paso-nombre-continuar')),
      );
      await tester.tap(find.byKey(const Key('paso-nombre-continuar')));
      await tester.pumpAndSettle();
    }

    Future<void> abrirRegistro(
      WidgetTester tester, {
      Size tamano = telefonoGrande,
      double escala = 1.0,
      _PrerregistroFalso? prerregistro,
    }) async {
      await montar(
        tester,
        BlocProvider(
          create: (_) => RegistroCubit(
            acceso: _AccesoFalso(),
            drones: _DronesFalso(),
            selector: _Imagenes(),
            l10n: AppLocalizationsEs(),
          ),
          child: RegistroProveedorPantalla(
            alTerminar: () {},
            prerregistro: prerregistro ?? _PrerregistroFalso(),
          ),
        ),
        dependencias: entorno.dependencias,
        tamano: tamano,
        escala: escala,
        envolverEnScaffold: false,
      );
      await esperar(tester);
      // El registro empieza por el nombre y sigue con el correo (ADR 0047, 0053).
      await escribirNombre(tester);
      await verificarCelularEnRegistro(tester);
    }

    testWidgets(
      'el registro pide primero el nombre y lo guarda en el teléfono',
      (tester) async {
        final store = _PrerregistroFalso();
        await abrirRegistro(tester, prerregistro: store);
        expect(
          store.valor,
          const Prerregistro(nombre: 'Ana', apellido: 'Rojas'),
        );
        // Los datos personales vienen llenos con lo que escribió al empezar.
        expect(find.text('Ana'), findsOneWidget);
        expect(find.text('Rojas'), findsOneWidget);
      },
    );

    for (final (tamano, escala) in matriz) {
      testWidgets('el registro se lee completo en ${sufijo(tamano, escala)}', (
        tester,
      ) async {
        await abrirRegistro(tester, tamano: tamano, escala: escala);
        expect(find.textContaining('1 de 3'), findsOneWidget);
        expect(find.text('Datos personales'), findsOneWidget);
        expect(tester.takeException(), isNull);
        await golden(tester, 'registro_paso1_${sufijo(tamano, escala)}');
      });
    }

    testWidgets('no avanza con datos faltantes y marca cada campo', (
      tester,
    ) async {
      await abrirRegistro(tester);
      // Borra el nombre que traía del primer paso.
      await tester.enterText(
        find.byWidgetPredicate(
          (w) => w is EditableText && w.controller.text == 'Ana',
        ),
        '',
      );
      await tester.enterText(
        find.byWidgetPredicate(
          (w) => w is EditableText && w.controller.text == 'Rojas',
        ),
        '',
      );
      await tester.pump();
      // «Crear cuenta» va anclado al pie, siempre a la vista.
      await tester.tap(find.text('Crear cuenta'));
      await tester.pump();
      // El campo marca su estado de error un cuadro después de validar.
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.text('Este dato es obligatorio.'), findsWidgets);
      expect(find.text('1 de 3'), findsOneWidget);
      await golden(tester, 'registro_errores_412x915_x1');
    });

    testWidgets('el registro abierto desde la portada vuelve a la entrada', (
      tester,
    ) async {
      // Volver desde el nombre hace pop hasta la puerta: debe quedar la
      // entrada por celular, no otra vez la portada.
      await montar(
        tester,
        PuertaAcceso(conPortada: true, construir: (_, _) => const SizedBox()),
        dependencias: entorno.dependencias,
        envolverEnScaffold: false,
        envoltorios: [conAcceso],
      );
      await esperar(tester);
      await tester.tap(find.byKey(const Key('portada-operador-registro')));
      await tester.pumpAndSettle();
      // El registro empieza por el nombre, como en el cliente (ADR 0047).
      expect(find.byKey(const Key('paso-nombre-nombre')), findsOneWidget);
      await tester.tap(find.byKey(const Key('acceso-volver')).last);
      await tester.pumpAndSettle();
      expect(find.byType(RegistroProveedorPantalla), findsNothing);
      expect(find.byKey(const Key('entrada-crear-cuenta')), findsOneWidget);
    });

    testWidgets('la ✕ cierra el registro y la flecha vuelve un paso', (
      tester,
    ) async {
      await montar(
        tester,
        Builder(
          builder: (context) => TextButton(
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) => BlocProvider(
                  create: (_) => RegistroCubit(
                    acceso: _AccesoFalso(),
                    drones: _DronesFalso(),
                    selector: _Imagenes(),
                    l10n: AppLocalizationsEs(),
                  ),
                  child: RegistroProveedorPantalla(alTerminar: () {}),
                ),
              ),
            ),
            child: const Text('abrir'),
          ),
        ),
        dependencias: entorno.dependencias,
      );
      await tester.tap(find.text('abrir'));
      await tester.pumpAndSettle();
      // Primero el nombre y después el correo: solo la ✕, sin flecha.
      await escribirNombre(tester);
      expect(find.text('¿Cuál es tu correo?'), findsOneWidget);
      expect(find.byKey(const Key('registro-operador-atras')), findsNothing);
      await verificarCelularEnRegistro(tester);
      expect(find.text('Registro de operador'), findsOneWidget);
      expect(find.byKey(const Key('registro-operador-atras')), findsNothing);
      final cerrar = find.byKey(const Key('registro-operador-cerrar'));
      expect(
        tester.getSize(cerrar).height,
        greaterThanOrEqualTo(ObjetivoTactilCampo.guantes),
      );
      await tester.tap(cerrar);
      await tester.pumpAndSettle();
      expect(find.text('Registro de operador'), findsNothing);
      expect(find.text('abrir'), findsOneWidget);
    });
  });
}

class _PrerregistroFalso implements PrerregistroStore {
  Prerregistro? valor;
  @override
  Future<void> guardar({
    required String nombre,
    required String apellido,
  }) async => valor = Prerregistro(nombre: nombre, apellido: apellido);
  @override
  Future<Prerregistro?> leer() async => valor;
  @override
  Future<void> borrar() async => valor = null;
  @override
  Future<void> guardarTelefono(String telefono) async {}
}
