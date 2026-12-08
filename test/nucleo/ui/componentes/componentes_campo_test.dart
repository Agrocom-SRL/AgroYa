// Catálogo de componentes del modo "campo" (ADR 0008) — smoke test de cada
// widget montado bajo `AgrocomThemeCampo.construir()`, más el comportamiento
// interactivo de los que lo tienen (selector segmentado, grid de evidencias).

import 'package:agroya/l10n/app_localizations.dart';
import 'package:agroya/nucleo/flavor.dart';
import 'package:agroya/nucleo/ui/componentes/componentes_campo.dart';
import 'package:agroya/nucleo/ui/imagenes_campo.dart';
import 'package:agroya/nucleo/ui/paleta_campo.dart';
import 'package:agroya/nucleo/ui/tema_campo.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

Widget _envolver(Widget child) {
  return MaterialApp(
    localizationsDelegates: AppLocalizations.localizationsDelegates,
    supportedLocales: AppLocalizations.supportedLocales,
    theme: AgrocomThemeCampo.construir(),
    home: Scaffold(body: Center(child: child)),
  );
}

void main() {
  testWidgets('BotonPrimarioCampo muestra el texto y dispara onPressed', (
    tester,
  ) async {
    var presionado = false;
    await tester.pumpWidget(
      _envolver(
        BotonPrimarioCampo(
          texto: 'Comenzar',
          onPressed: () => presionado = true,
        ),
      ),
    );

    expect(find.text('Comenzar'), findsOneWidget);
    await tester.tap(find.text('Comenzar'));
    expect(presionado, isTrue);
  });

  testWidgets(
    'BotonPrimarioCampo cargando muestra spinner y deshabilita el tap',
    (tester) async {
      var presionado = false;
      await tester.pumpWidget(
        _envolver(
          BotonPrimarioCampo(
            texto: 'Comenzar',
            enviando: true,
            onPressed: () => presionado = true,
          ),
        ),
      );

      expect(find.byType(CircularProgressIndicator), findsOneWidget);
      await tester.tap(
        find.byType(CircularProgressIndicator),
        warnIfMissed: false,
      );
      expect(presionado, isFalse);
    },
  );

  testWidgets('BotonSecundarioCampo muestra el texto', (tester) async {
    await tester.pumpWidget(
      _envolver(
        BotonSecundarioCampo(texto: 'Volver a medir', onPressed: () {}),
      ),
    );

    expect(find.text('Volver a medir'), findsOneWidget);
  });

  testWidgets('BotonSecundarioCampo del operador sigue neutro: texto principal '
      'y borde tenue de 1, no el acento del cliente', (tester) async {
    await tester.pumpWidget(
      _envolver(
        BotonSecundarioCampo(texto: 'Volver a medir', onPressed: () {}),
      ),
    );
    final paleta = Theme.of(
      tester.element(find.byType(OutlinedButton)),
    ).extension<PaletaCampo>()!;
    final estilo = tester
        .widget<OutlinedButton>(find.byType(OutlinedButton))
        .style!;
    expect(estilo.foregroundColor!.resolve({}), paleta.texto);
    expect(estilo.side!.resolve({})!.width, 1);
    expect(estilo.side!.resolve({})!.color, isNot(paleta.acento));
  });

  testWidgets('TarjetaCampo renderiza su contenido', (tester) async {
    await tester.pumpWidget(
      _envolver(const TarjetaCampo(child: Text('contenido'))),
    );

    expect(find.text('contenido'), findsOneWidget);
  });

  testWidgets('StatChipCampo muestra etiqueta, valor, unidad y nota', (
    tester,
  ) async {
    await tester.pumpWidget(
      _envolver(
        const StatChipCampo(
          etiqueta: 'Viento',
          valor: '9',
          unidad: 'km/h',
          notaAlerta: 'Ráfagas 21',
        ),
      ),
    );

    expect(find.text('VIENTO'), findsOneWidget);
    // Valor + unidad concatenados en un solo Text.rich (ver
    // stat_chip_campo.dart: RichText no hereda DefaultTextStyle — bug
    // detectado por captura visual, no por este `find`, que no distingue
    // RichText de Text.rich al comparar el texto plano renderizado).
    expect(find.text('9 km/h'), findsOneWidget);
    expect(find.text('Ráfagas 21'), findsOneWidget);
  });

  testWidgets('StatChipCampo sin unidad muestra solo el valor', (tester) async {
    await tester.pumpWidget(
      _envolver(const StatChipCampo(etiqueta: 'Hectáreas', valor: '42,5')),
    );

    expect(find.text('42,5'), findsOneWidget);
  });

  testWidgets('BarraProgresoCampo no explota con fracción fuera de rango', (
    tester,
  ) async {
    await tester.pumpWidget(_envolver(const BarraProgresoCampo(fraccion: 1.4)));
    expect(find.byType(BarraProgresoCampo), findsOneWidget);
  });

  testWidgets('ItemListaCampo muestra título, subtítulo, valor e iniciales', (
    tester,
  ) async {
    await tester.pumpWidget(
      _envolver(
        const ItemListaCampo(
          titulo: 'Glifosato',
          subtitulo: 'herbicida',
          valor: '3,0 L',
          iniciales: 'GLI',
        ),
      ),
    );

    expect(find.text('Glifosato'), findsOneWidget);
    expect(find.text('herbicida'), findsOneWidget);
    expect(find.text('3,0 L'), findsOneWidget);
    expect(find.text('GLI'), findsOneWidget);
  });

  testWidgets('BannerAlertaCampo muestra texto y valor', (tester) async {
    await tester.pumpWidget(
      _envolver(
        const BannerAlertaCampo(
          texto: 'SIN CONEXIÓN · LOTE',
          valor: '4 pendientes ↑',
        ),
      ),
    );

    expect(find.text('SIN CONEXIÓN · LOTE'), findsOneWidget);
    expect(find.text('4 pendientes ↑'), findsOneWidget);
  });

  testWidgets('EncabezadoCampo muestra título, subtítulo y vuelve atrás', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        theme: AgrocomThemeCampo.construir(),
        home: Scaffold(
          appBar: const EncabezadoCampo(
            titulo: 'Mezcla del caldo',
            subtitulo: 'Tanque 600 L · vuelo 1 de 6',
          ),
          body: Builder(
            builder: (context) => Center(
              child: BotonPrimarioCampo(
                texto: 'Abrir',
                onPressed: () => Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (_) => const Scaffold(
                      appBar: EncabezadoCampo(titulo: 'Detalle'),
                      body: SizedBox(),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );

    expect(find.text('Mezcla del caldo'), findsOneWidget);
    expect(find.text('Tanque 600 L · vuelo 1 de 6'), findsOneWidget);

    await tester.tap(find.text('Abrir'));
    await tester.pumpAndSettle();
    expect(find.text('Detalle'), findsOneWidget);

    await tester.tap(find.byIcon(Icons.arrow_back));
    await tester.pumpAndSettle();
    expect(find.text('Mezcla del caldo'), findsOneWidget);
  });

  // --- Átomos de la segunda tanda (ronda 2 del mockup) ---

  testWidgets('BotonCircularCampo muestra el ícono y dispara onPressed', (
    tester,
  ) async {
    var presionado = false;
    await tester.pumpWidget(
      _envolver(
        BotonCircularCampo(
          icono: Icons.arrow_forward,
          tamano: 56,
          onPressed: () => presionado = true,
        ),
      ),
    );

    await tester.tap(find.byIcon(Icons.arrow_forward));
    expect(presionado, isTrue);
  });

  testWidgets('TarjetaCampo con onTap es tocable entera', (tester) async {
    var tocada = false;
    await tester.pumpWidget(
      _envolver(
        TarjetaCampo(onTap: () => tocada = true, child: const Text('orden')),
      ),
    );

    await tester.tap(find.text('orden'));
    expect(tocada, isTrue);
  });

  testWidgets('ItemListaCampo con onTap muestra chevron y navega al tocar', (
    tester,
  ) async {
    var tocado = false;
    await tester.pumpWidget(
      _envolver(
        ItemListaCampo(
          key: const Key('rol_1'),
          titulo: 'Operador de dron',
          icono: Icons.flight_takeoff,
          onTap: () => tocado = true,
        ),
      ),
    );

    expect(find.byIcon(Icons.chevron_right), findsOneWidget);
    await tester.tap(find.byKey(const Key('rol_1')));
    expect(tocado, isTrue);
  });

  testWidgets('ItemListaCampo sin onTap no muestra chevron', (tester) async {
    await tester.pumpWidget(
      _envolver(const ItemListaCampo(titulo: 'Glifosato', valor: '3,0 L')),
    );

    expect(find.byIcon(Icons.chevron_right), findsNothing);
  });

  testWidgets(
    'CampoTextoCampo: label en mayúscula, escribe, valida y dispara la acción',
    (tester) async {
      final formKey = GlobalKey<FormState>();
      final controller = TextEditingController();
      addTearDown(controller.dispose);
      var accionDisparada = false;

      await tester.pumpWidget(
        _envolver(
          Form(
            key: formKey,
            child: CampoTextoCampo(
              key: const Key('campo_usuario'),
              etiqueta: 'Usuario',
              controller: controller,
              accionTexto: 'ver',
              onAccion: () => accionDisparada = true,
              validator: (valor) => (valor == null || valor.isEmpty)
                  ? 'Ingresá tu usuario'
                  : null,
            ),
          ),
        ),
      );

      expect(find.text('USUARIO'), findsOneWidget);
      expect(find.text('VER'), findsOneWidget);

      expect(formKey.currentState!.validate(), isFalse);
      await tester.pump();
      expect(find.text('Ingresá tu usuario'), findsOneWidget);

      await tester.enterText(find.byKey(const Key('campo_usuario')), 'camila');
      expect(controller.text, 'camila');
      expect(formKey.currentState!.validate(), isTrue);

      await tester.tap(find.text('VER'));
      expect(accionDisparada, isTrue);
    },
  );

  testWidgets('CampoTextoCampo deshabilitado no acepta foco', (tester) async {
    await tester.pumpWidget(
      _envolver(
        const CampoTextoCampo(
          key: Key('campo_contrasena'),
          etiqueta: 'Contraseña',
          enabled: false,
          obscureText: true,
        ),
      ),
    );

    await tester.tap(find.byKey(const Key('campo_contrasena')));
    await tester.pump();
    expect(find.byType(EditableText), findsOneWidget);
    expect(
      tester.widget<EditableText>(find.byType(EditableText)).obscureText,
      isTrue,
    );
    final editable = tester.widget<EditableText>(find.byType(EditableText));
    expect(editable.focusNode.hasFocus, isFalse);
  });

  testWidgets('PieEntornoCampo muestra flavor, entorno y versión', (
    tester,
  ) async {
    await tester.pumpWidget(
      _envolver(
        const PieEntornoCampo(
          flavor: Flavor.operador,
          entorno: '192.168.0.3',
          version: '0.1.0',
        ),
      ),
    );

    expect(find.textContaining('OPERADOR'), findsOneWidget);
    expect(find.textContaining('192.168.0.3'), findsOneWidget);
    expect(find.textContaining('v0.1.0'), findsOneWidget);
  });

  testWidgets('LogoAgroYa carga el logo con y sin sombra', (tester) async {
    await tester.pumpWidget(
      _envolver(
        const Column(
          children: [
            LogoAgroYa(ancho: 120),
            LogoAgroYa(ancho: 120, sombra: false),
          ],
        ),
      ),
    );

    expect(find.bySemanticsLabel('AgroYa'), findsNWidgets(2));
    // Con sombra: la copia teñida + el logo; sin sombra: solo el logo.
    expect(find.byType(Image), findsNWidgets(3));
  });

  testWidgets('FondoFotoCampo pinta la foto detrás del contenido', (
    tester,
  ) async {
    await tester.pumpWidget(
      _envolver(
        const FondoFotoCampo(
          imagen: ImagenesCampo.dronPulverizando,
          cobertura: CoberturaFondoFoto.superior,
          altoSuperior: 200,
          child: Center(child: Text('contenido')),
        ),
      ),
    );

    expect(find.text('contenido'), findsOneWidget);
    expect(find.byType(Image), findsOneWidget);
  });

  testWidgets('CampoTextoCampo avisa cada cambio con onChanged', (
    tester,
  ) async {
    final cambios = <String>[];
    await tester.pumpWidget(
      _envolver(
        CampoTextoCampo(
          key: const Key('campo'),
          etiqueta: 'Viento',
          maxLines: 3,
          onChanged: cambios.add,
        ),
      ),
    );

    await tester.enterText(find.byKey(const Key('campo')), '12');
    expect(cambios, ['12']);
  });
}
