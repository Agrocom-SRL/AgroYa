// Simetría de las páginas del Perfil, la Cuenta y la Configuración en los
// dos flavors: todas usan la plantilla `PaginaPerfilCampo` (cabecera verde
// también en el operador, ADR 0029), su texto sale de la escala
// `EscalaPaginaCampo` (nada de `textTheme` suelto ni tamaños propios),
// ninguna pinta ámbar (salvo la vista previa de Apariencia, que enseña el
// 60/30/10) y su botón principal es verde de marca. Las pruebas de fuente vigilan el código; las de
// widget, lo que se pinta.

import 'dart:io';

import 'package:agrocom_field/l10n/app_localizations.dart';
import 'package:agrocom_field/nucleo/flavor.dart';
import 'package:agrocom_field/nucleo/ui/componentes/componentes_campo.dart';
import 'package:agrocom_field/nucleo/ui/colores_campo.dart';
import 'package:agrocom_field/nucleo/ui/contraste_wcag.dart';
import 'package:agrocom_field/nucleo/ui/paleta_campo.dart';
import 'package:agrocom_field/nucleo/ui/tema_campo.dart';
import 'package:agrocom_field/nucleo/ui/tipografia_campo.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

/// Las páginas que se abren desde el Perfil y desde su menú ⋮.
const _paginas = [
  'lib/nucleo/cuenta/presentation/cambiar_contrasena_pantalla.dart',
  'lib/nucleo/auth/cuenta/presentation/cambiar_contrasena_pantalla.dart',
  'lib/nucleo/cuenta/datos/presentation/datos_personales_pantalla.dart',
  'lib/nucleo/cuenta/datos/presentation/solicitar_cambio_pantalla.dart',
  'lib/nucleo/auth/cuenta/presentation/eliminar_cuenta_pantalla.dart',
  'lib/nucleo/auth/cuenta/presentation/cuenta_en_eliminacion_pantalla.dart',
  'lib/nucleo/marketplace/ui/calificaciones_pantalla.dart',
  'lib/cliente/contactos/presentation/contactos_pantalla.dart',
  'lib/nucleo/ui/ajustes/apariencia_pantalla.dart',
  'lib/nucleo/notificaciones/presentation/canales_pantalla.dart',
  // Las del perfil del operador.
  'lib/nucleo/marketplace/proveedor/cuenta/presentation/disponibilidad_pantalla.dart',
  'lib/nucleo/marketplace/proveedor/cuenta/presentation/documentos_pantalla.dart',
  'lib/nucleo/marketplace/proveedor/cuenta/presentation/estado_cuenta_pantalla.dart',
  'lib/nucleo/marketplace/proveedor/dron/presentation/drones_pantalla.dart',
  'lib/nucleo/marketplace/proveedor/perfil/presentation/actividad_pantalla.dart',
  'lib/nucleo/marketplace/proveedor/perfil/presentation/documentos_pantalla.dart',
];

/// Piezas que esas páginas usan por dentro (hojas y vistas compartidas).
const _piezas = [
  'lib/nucleo/auth/cuenta/presentation/flujo_codigo_vista.dart',
  'lib/cliente/contactos/presentation/hoja_contacto.dart',
  // La tarjeta de cada documento (Mis documentos y Documentos).
  'lib/nucleo/marketplace/ui/tarjeta_documento_marketplace.dart',
];

Widget _app(Widget hijo, {Flavor flavor = Flavor.cliente}) => MaterialApp(
  theme: AgrocomThemeCampo.construir(
    modo: ModoVisualCampo.claro,
    flavor: flavor,
  ),
  localizationsDelegates: AppLocalizations.localizationsDelegates,
  supportedLocales: AppLocalizations.supportedLocales,
  locale: const Locale('es'),
  home: hijo,
);

void main() {
  group('fuente de las páginas del perfil', () {
    test('cada página usa la plantilla y ninguna su propio AppBar', () {
      for (final ruta in _paginas) {
        final codigo = File(ruta).readAsStringSync();
        expect(
          codigo.contains('PaginaPerfilCampo('),
          isTrue,
          reason: '$ruta no usa PaginaPerfilCampo',
        );
        expect(codigo.contains('AppBar('), isFalse, reason: ruta);
      }
    });

    test('el texto sale de la escala, sin textTheme ni tamaños sueltos', () {
      for (final ruta in [..._paginas, ..._piezas]) {
        final codigo = File(ruta).readAsStringSync();
        expect(codigo.contains('textTheme'), isFalse, reason: ruta);
        expect(codigo.contains('fontSize:'), isFalse, reason: ruta);
      }
    });

    test('ninguna pinta ámbar ni un CTA sin el tono de la plantilla', () {
      for (final ruta in [..._paginas, ..._piezas]) {
        final codigo = File(ruta).readAsStringSync();
        // Apariencia es la excepción: su vista previa enseña el 60/30/10 y
        // por eso pinta el ámbar del 10 % (pedido del dueño, 2026-11-30).
        // Notificaciones tambien: los cuadros de hora del horario de silencio
        // van en ambar suave (pedido del dueno, 2026-12-01).
        if (ruta != 'lib/nucleo/ui/ajustes/apariencia_pantalla.dart' &&
            ruta !=
                'lib/nucleo/notificaciones/presentation/canales_pantalla.dart') {
          expect(codigo.contains('paleta.ambar'), isFalse, reason: ruta);
        }
        // Todo botón principal declara su tono (el de la plantilla).
        final botones = RegExp(
          r'(BotonPrimarioCampo|BotonPrincipalMarketplace)\(',
        ).allMatches(codigo).length;
        final tonos = RegExp(
          r'\btono: (PaginaPerfilCampo\.tonoPrincipal|widget\.tonoConfirmar)',
        ).allMatches(codigo).length;
        expect(tonos, botones, reason: ruta);
      }
    });
  });

  group('PaginaPerfilCampo', () {
    testWidgets('en el cliente: cabecera verde con volver y título', (
      tester,
    ) async {
      await tester.pumpWidget(
        _app(
          Builder(
            builder: (context) => TextButton(
              onPressed: () => Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => const PaginaPerfilCampo(
                    titulo: 'Datos personales',
                    cuerpo: SizedBox.shrink(),
                  ),
                ),
              ),
              child: const Text('abrir'),
            ),
          ),
        ),
      );
      await tester.tap(find.text('abrir'));
      await tester.pumpAndSettle();
      expect(find.byType(CabeceraVerdeCampo), findsOneWidget);
      expect(find.byType(AppBar), findsNothing);
      expect(find.byKey(const ValueKey('cabecera-volver')), findsOneWidget);
      expect(find.text('Datos personales'), findsOneWidget);
    });

    testWidgets('en el operador: la misma cabecera verde, sin AppBar', (
      tester,
    ) async {
      await tester.pumpWidget(
        _app(
          const PaginaPerfilCampo(titulo: 'Apariencia', cuerpo: SizedBox()),
          flavor: Flavor.operador,
        ),
      );
      expect(find.byType(AppBar), findsNothing);
      expect(find.byType(CabeceraVerdeCampo), findsOneWidget);
    });

    testWidgets('al 200 % ninguna palabra del título se parte', (tester) async {
      tester.view.physicalSize = const Size(360, 640);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      tester.platformDispatcher.textScaleFactorTestValue = 2;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      Future<double> escalaDe(String titulo) async {
        await tester.pumpWidget(
          _app(
            PaginaPerfilCampo(titulo: titulo, cuerpo: const SizedBox()),
            flavor: Flavor.operador,
          ),
        );
        return MediaQuery.textScalerOf(
              tester.element(find.byType(CabeceraVerdeCampo)),
            ).scale(10) /
            10;
      }

      // Una palabra larga baja la escala justo lo necesario (sin fuentes
      // cargadas cada letra mide lo que el tamaño: 12 letras de 24 no entran
      // al 200 % en los 316 de la banda).
      final larga = await escalaDe('Notificación');
      expect(larga, lessThan(2));
      expect(larga, greaterThan(1));
      // Si entra, queda la del sistema.
      expect(await escalaDe('Ayuda'), 2);
    });

    Future<void> abrir(
      WidgetTester tester, {
      required Flavor flavor,
      required ModoVisualCampo modo,
    }) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: AgrocomThemeCampo.construir(modo: modo, flavor: flavor),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          locale: const Locale('es'),
          home: const PaginaPerfilCampo(
            titulo: 'Datos personales',
            cuerpo: SizedBox(),
          ),
        ),
      );
    }

    Finder pastoDeLaCabecera() => find.descendant(
      of: find.byType(CabeceraVerdeCampo),
      matching: find.byType(FondoPastoCampo),
    );

    testWidgets('las páginas de información llevan la cabecera con pasto', (
      tester,
    ) async {
      for (final flavor in Flavor.values) {
        await abrir(tester, flavor: flavor, modo: ModoVisualCampo.claro);
        final cabecera = tester.widget<CabeceraVerdeCampo>(
          find.byType(CabeceraVerdeCampo),
        );
        expect(cabecera.conPasto, isTrue, reason: flavor.name);
        expect(pastoDeLaCabecera(), findsOneWidget, reason: flavor.name);
      }
      // En el oscuro también, en las dos apps.
      for (final flavor in Flavor.values) {
        await abrir(tester, flavor: flavor, modo: ModoVisualCampo.oscuro);
        expect(pastoDeLaCabecera(), findsOneWidget, reason: flavor.name);
      }
    });

    testWidgets('una cabecera que no es de información no lleva pasto', (
      tester,
    ) async {
      await tester.pumpWidget(
        _app(const Scaffold(body: CabeceraVerdeCampo(titulo: 'Propiedades'))),
      );
      expect(pastoDeLaCabecera(), findsNothing);
    });

    // Peor caso: el verde más vivo del pasto bajo el velo más tenue (el de
    // arriba de la banda).
    const pastoVivo = Color(0xFF3F9A38);

    test('el título blanco sobre el pasto es AAA en el oscuro de las dos '
        'apps', () {
      for (final flavor in Flavor.values) {
        final paleta = PaletaCampo.deModo(
          ModoVisualCampo.oscuro,
          flavor: flavor,
        );
        final bajoTitulo = Color.alphaBlend(
          ColoresCampo.veloPastoOscuro.withValues(
            alpha: CabeceraVerdeCampo.opacidadVeloPastoOscuroArriba,
          ),
          pastoVivo,
        );
        expect(
          ContrasteWcag.ratio(paleta.sobreCabecera, bajoTitulo),
          greaterThanOrEqualTo(ContrasteWcag.aaaTexto),
          reason: flavor.name,
        );
      }
      expect(
        CabeceraVerdeCampo.opacidadVeloPastoOscuroAbajo,
        greaterThanOrEqualTo(CabeceraVerdeCampo.opacidadVeloPastoOscuroArriba),
      );
      // El velo deja ver al menos el 40 % del pasto: las briznas se notan.
      expect(
        CabeceraVerdeCampo.opacidadVeloPastoOscuroAbajo,
        lessThanOrEqualTo(0.6),
      );
    });

    test('el título blanco sobre el pasto es AA en los dos claros', () {
      final casos = {
        'claro cliente': PaletaCampo.deModo(
          ModoVisualCampo.claro,
          flavor: Flavor.cliente,
        ),
        'claro operador': PaletaCampo.deModo(
          ModoVisualCampo.claro,
          flavor: Flavor.operador,
        ),
      };
      for (final MapEntry(key: nombre, value: paleta) in casos.entries) {
        final bajoTitulo = Color.alphaBlend(
          paleta.cabecera.withValues(
            alpha: CabeceraVerdeCampo.opacidadVeloPastoArriba,
          ),
          pastoVivo,
        );
        expect(
          ContrasteWcag.ratio(paleta.sobreCabecera, bajoTitulo),
          greaterThanOrEqualTo(ContrasteWcag.aaTexto),
          reason: nombre,
        );
      }
      expect(
        CabeceraVerdeCampo.opacidadVeloPastoAbajo,
        greaterThanOrEqualTo(CabeceraVerdeCampo.opacidadVeloPastoArriba),
      );
    });

    test('la cabecera del operador es AAA y su botón verde de marca es AAA en '
        'el oscuro y AA en el claro (verde del cliente)', () {
      for (final modo in ModoVisualCampo.values) {
        final paleta = PaletaCampo.deModo(modo, flavor: Flavor.operador);
        expect(
          ContrasteWcag.ratio(paleta.sobreCabecera, paleta.cabecera),
          greaterThanOrEqualTo(ContrasteWcag.aaaTexto),
          reason: modo.name,
        );
        expect(
          ContrasteWcag.ratio(paleta.sobreAcento, paleta.acento),
          greaterThanOrEqualTo(
            modo == ModoVisualCampo.claro
                ? ContrasteWcag.aaTexto
                : ContrasteWcag.aaaTexto,
          ),
          reason: modo.name,
        );
      }
    });

    testWidgets('el pie lleva la acción y el tono es de marca en el cliente', (
      tester,
    ) async {
      late TonoBotonCampo tono;
      await tester.pumpWidget(
        _app(
          Builder(
            builder: (context) {
              tono = PaginaPerfilCampo.tonoPrincipal(context);
              return PaginaPerfilCampo(
                titulo: 'Contraseña',
                cuerpo: const SizedBox(),
                pie: BotonPrimarioCampo(
                  texto: 'Guardar',
                  tono: tono,
                  onPressed: () {},
                ),
              );
            },
          ),
        ),
      );
      expect(tono, TonoBotonCampo.marca);
      final boton = tester.widget<FilledButton>(find.byType(FilledButton));
      final paleta = PaletaCampo.claroCliente;
      expect(
        boton.style!.backgroundColor!.resolve(<WidgetState>{}),
        paleta.acento,
      );
      expect(
        boton.style!.foregroundColor!.resolve(<WidgetState>{}),
        paleta.sobreAcento,
      );
    });

    testWidgets('en el operador el tono principal también es de marca', (
      tester,
    ) async {
      late TonoBotonCampo tono;
      await tester.pumpWidget(
        _app(
          Builder(
            builder: (context) {
              tono = PaginaPerfilCampo.tonoPrincipal(context);
              return const SizedBox();
            },
          ),
          flavor: Flavor.operador,
        ),
      );
      expect(tono, TonoBotonCampo.marca);
    });
  });

  group('EscalaPaginaCampo', () {
    testWidgets('cada rol sale de un token de TipografiaCampo', (tester) async {
      late BuildContext contexto;
      await tester.pumpWidget(
        _app(
          Builder(
            builder: (context) {
              contexto = context;
              return const SizedBox();
            },
          ),
        ),
      );
      void igual(TextStyle estilo, TextStyle token) {
        expect(estilo.fontSize, token.fontSize);
        expect(estilo.fontWeight, token.fontWeight);
        expect(estilo.fontFamily, token.fontFamily);
      }

      igual(
        EscalaPaginaCampo.tituloSeccion(contexto),
        TipografiaCampo.tituloSeccion,
      );
      igual(
        EscalaPaginaCampo.tituloFila(contexto),
        TipografiaCampo.tituloTarjeta,
      );
      igual(
        EscalaPaginaCampo.secundario(contexto),
        TipografiaCampo.cuerpoSecundario,
      );
      igual(EscalaPaginaCampo.cuerpo(contexto), TipografiaCampo.cuerpo);
      igual(
        EscalaPaginaCampo.tituloEstado(contexto),
        TipografiaCampo.tituloPagina,
      );
      igual(EscalaPaginaCampo.rotuloGrupo(contexto), TipografiaCampo.etiqueta);
      // El cuerpo va en el tono suave, no en el negro del texto.
      expect(
        EscalaPaginaCampo.cuerpo(contexto).color,
        PaletaCampo.claroCliente.textoSecundario,
      );
    });

    testWidgets('la fila del perfil usa la misma escala', (tester) async {
      await tester.pumpWidget(
        _app(
          const Scaffold(
            body: GrupoFilasCampo(
              titulo: 'Mi cuenta',
              filas: [
                FilaAjusteCampo(
                  icono: Icons.lock_outline_rounded,
                  titulo: 'Contraseña',
                  detalle: 'Cámbiala con un código',
                ),
              ],
            ),
          ),
        ),
      );
      final titulo = tester.widget<Text>(find.text('Contraseña'));
      final detalle = tester.widget<Text>(find.text('Cámbiala con un código'));
      expect(titulo.style!.fontSize, TipografiaCampo.tituloTarjeta.fontSize);
      expect(
        detalle.style!.fontSize,
        TipografiaCampo.cuerpoSecundario.fontSize,
      );
    });
  });

  group('IconoBurbujaCampo', () {
    testWidgets('es la casilla green-100 de las filas, nunca ámbar', (
      tester,
    ) async {
      await tester.pumpWidget(
        _app(const Center(child: IconoBurbujaCampo(Icons.chat_outlined))),
      );
      final caja = tester.widget<Container>(
        find.descendant(
          of: find.byType(IconoBurbujaCampo),
          matching: find.byType(Container),
        ),
      );
      final decoracion = caja.decoration! as BoxDecoration;
      final paleta = PaletaCampo.claroCliente;
      expect(decoracion.color, paleta.acentoContenedor);
      expect(decoracion.shape, BoxShape.rectangle);
      expect(
        tester.getSize(find.byType(IconoBurbujaCampo)),
        const Size.square(FilaAjusteCampo.ladoIcono),
      );
      final icono = tester.widget<Icon>(find.byIcon(Icons.chat_outlined));
      expect(icono.color, paleta.sobreAcentoContenedor);
    });
  });
}
