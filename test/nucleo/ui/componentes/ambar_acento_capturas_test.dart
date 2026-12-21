// Muestrario del ámbar como acento (ADR 0060, punto 3): los cinco usos y
// `ambarTexto` como texto, en el cliente y el operador, en claro y oscuro.
// Las capturas van a `docs/diseno/capturas/ambar/` para que el dueño
// confirme el tono de `ambarTexto` (ADR 0060, «Pendiente por decidir»).
//
// Se regeneran con
//   flutter test --update-goldens test/nucleo/ui/componentes/ambar_acento_capturas_test.dart
// Solo corren en macOS: el render de texto difiere en Linux.

import 'dart:io' show Platform;

import 'package:agroya/cliente/propiedades/presentation/mapa_punto_central_campo.dart';
import 'package:agroya/l10n/app_localizations.dart';
import 'package:agroya/nucleo/flavor.dart';
import 'package:agroya/nucleo/marketplace/ui/chip_estado_marketplace.dart';
import 'package:agroya/nucleo/ui/componentes/barra_inferior_campo.dart';
import 'package:agroya/nucleo/ui/componentes/encabezado_de_marca.dart';
import 'package:agroya/nucleo/ui/componentes/fila_accion_campo.dart';
import 'package:agroya/nucleo/ui/componentes/indicador_pasos_campo.dart';
import 'package:agroya/nucleo/ui/componentes/navegacion_adaptativa_campo.dart';
import 'package:agroya/nucleo/ui/paleta_campo.dart';
import 'package:agroya/nucleo/ui/tema_campo.dart';
import 'package:agroya/nucleo/ui/tokens_campo.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

final bool _saltar = !Platform.isMacOS;

Future<void> _cargarFuentes() async {
  for (final (familia, ruta) in const [
    ('Manrope', 'assets/fonts/Manrope.ttf'),
    ('JetBrains Mono', 'assets/fonts/JetBrainsMono.ttf'),
    ('MaterialIcons', 'fonts/MaterialIcons-Regular.otf'),
  ]) {
    await (FontLoader(familia)..addFont(rootBundle.load(ruta))).load();
  }
}

class _Rotulo extends StatelessWidget {
  const _Rotulo(this.texto);

  final String texto;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(
      top: EspaciadoCampo.l,
      bottom: EspaciadoCampo.s,
    ),
    child: Text(
      texto,
      style: Theme.of(context).textTheme.labelLarge?.copyWith(
        color: context.paleta.textoSecundario,
        fontWeight: FontWeight.w700,
      ),
    ),
  );
}

class _Muestrario extends StatelessWidget {
  const _Muestrario({required this.flavor});

  final Flavor flavor;

  @override
  Widget build(BuildContext context) {
    final paleta = context.paleta;
    final texto = Theme.of(context).textTheme;
    final rol = flavor == Flavor.cliente ? RolApp.cliente : RolApp.operador;
    return Scaffold(
      backgroundColor: paleta.fondo,
      body: SafeArea(
        child: ListView(
          physics: const NeverScrollableScrollPhysics(),
          padding: const EdgeInsets.symmetric(horizontal: EspaciadoCampo.l),
          children: [
            const _Rotulo('4. Distintivo de la app'),
            EncabezadoDeMarca(rol: rol, compacto: true),
            const _Rotulo('2. Paso en curso'),
            const IndicadorPasosCampo(
              pasos: ['Lote', 'Cultivo', 'Fecha', 'Precio'],
              actual: 1,
            ),
            const _Rotulo('5. Acción requerida'),
            const GrupoFilasCampo(
              filas: [
                FilaAjusteCampo(
                  icono: Icons.badge_outlined,
                  titulo: 'Cédula de identidad',
                  detalle: 'Súbela para que revisemos tu cuenta',
                  accionRequerida: true,
                ),
                FilaAjusteCampo(
                  icono: Icons.task_alt_rounded,
                  titulo: 'Correo verificado',
                ),
              ],
            ),
            const SizedBox(height: EspaciadoCampo.s),
            const Align(
              alignment: Alignment.centerLeft,
              child: ChipEstadoMarketplace(
                etiqueta: 'Documento rechazado',
                tono: TonoEstado.alerta,
                icono: Icons.error_outline_rounded,
              ),
            ),
            const _Rotulo('ambarTexto sobre fondo y superficie'),
            Text(
              'Muchos obstáculos en el lote',
              style: texto.bodyLarge?.copyWith(
                color: paleta.ambarTexto,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: EspaciadoCampo.xs),
            DecoratedBox(
              decoration: BoxDecoration(
                color: paleta.superficie,
                borderRadius: BorderRadius.circular(RadioCampo.chip),
                border: Border.all(color: paleta.bordeTarjeta),
              ),
              child: Padding(
                padding: const EdgeInsets.all(EspaciadoCampo.m),
                child: Row(
                  children: [
                    Icon(Icons.warning_amber_rounded, color: paleta.ambarTexto),
                    const SizedBox(width: EspaciadoCampo.s),
                    Expanded(
                      child: Text(
                        'Te falta un documento para ofertar',
                        style: texto.bodyMedium?.copyWith(
                          color: paleta.ambarTexto,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const _Rotulo('1. Marcador de la propiedad'),
            SizedBox(
              height: 120,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: paleta.mapaVacio,
                  borderRadius: BorderRadius.circular(RadioCampo.chip),
                ),
                child: const PinCentralMapaCampo(),
              ),
            ),
            const _Rotulo('3. Pestaña activa (abajo)'),
          ],
        ),
      ),
      bottomNavigationBar: BarraInferiorCampo(
        indice: 0,
        onSeleccionar: (_) {},
        destinos: const [
          DestinoCampo(
            icono: Icons.home_outlined,
            iconoActivo: Icons.home_rounded,
            etiqueta: 'Inicio',
          ),
          DestinoCampo(
            icono: Icons.list_alt_outlined,
            iconoActivo: Icons.list_alt_rounded,
            etiqueta: 'Solicitudes',
          ),
          DestinoCampo(
            icono: Icons.chat_bubble_outline_rounded,
            iconoActivo: Icons.chat_bubble_rounded,
            etiqueta: 'Mensajes',
          ),
          DestinoCampo(
            icono: Icons.person_outline_rounded,
            iconoActivo: Icons.person_rounded,
            etiqueta: 'Perfil',
          ),
        ],
      ),
    );
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(_cargarFuentes);

  for (final flavor in [Flavor.cliente, Flavor.operador]) {
    for (final modo in ModoVisualCampo.values) {
      testWidgets(
        'ámbar como acento: ${flavor.name} ${modo.name}',
        skip: _saltar,
        (tester) async {
          tester.view.physicalSize = const Size(412, 915);
          tester.view.devicePixelRatio = 1;
          addTearDown(tester.view.reset);
          await tester.pumpWidget(
            MaterialApp(
              debugShowCheckedModeBanner: false,
              localizationsDelegates: AppLocalizations.localizationsDelegates,
              supportedLocales: AppLocalizations.supportedLocales,
              locale: const Locale('es'),
              theme: AgrocomThemeCampo.construir(modo: modo, flavor: flavor),
              builder: (context, h) => MediaQuery(
                data: MediaQuery.of(context).copyWith(disableAnimations: true),
                child: h!,
              ),
              home: _Muestrario(flavor: flavor),
            ),
          );
          // El símbolo es un SVG que carga fuera del cuadro: se le da tiempo.
          await tester.runAsync(
            () => Future<void>.delayed(const Duration(milliseconds: 200)),
          );
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull);
          await expectLater(
            find.byType(MaterialApp),
            matchesGoldenFile(
              '../../../../docs/diseno/capturas/ambar/'
              'ambar_${flavor.name}_${modo.name}.png',
            ),
          );
        },
      );
    }
  }
}
