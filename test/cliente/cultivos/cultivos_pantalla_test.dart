import 'dart:async';

import 'package:agroya/cliente/cultivos/presentation/cultivo_detalle_pantalla.dart';
import 'package:agroya/cliente/cultivos/presentation/cultivos_pantalla.dart';
import 'package:agroya/nucleo/ui/componentes/componentes_campo.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'ayudas_cultivos.dart';

SolicitudesControladas _repo() => SolicitudesControladas([
  solicitudDe('1', 'Soya', '120', propiedad: 'La Cañada'),
  solicitudDe('2', 'Maíz', '85.5', propiedad: 'El Palmar'),
  solicitudDe('3', 'Soya', '30', propiedad: 'Rincón Norte'),
  solicitudDe('4', '', '10', propiedad: 'Sin sembrar'),
]);

Future<void> _abrir(
  WidgetTester tester,
  SolicitudesControladas repo, {
  Size tamano = const Size(360, 640),
  double escala = 1,
}) async {
  prepararPantallaCultivos(tester, tamano: tamano, escala: escala);
  await tester.pumpWidget(envolverCultivos(repo, const CultivosPantalla()));
  await asentarCultivos(tester);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('lista', () {
    testWidgets('usa la plantilla del perfil y nombra las propiedades de '
        'cada cultivo con sus hectáreas', (tester) async {
      await _abrir(tester, _repo());
      expect(find.byType(PaginaPerfilCampo), findsOneWidget);
      expect(find.byType(FondoPastoCampo), findsOneWidget);
      expect(find.text('Mis cultivos'), findsOneWidget);
      expect(find.byType(MiniaturaCultivoCampo), findsNWidgets(2));
      expect(find.text('Soya'), findsOneWidget);
      expect(find.text('La Cañada, Rincón Norte'), findsOneWidget);
      expect(find.text('El Palmar'), findsOneWidget);
      expect(find.text('150 ha', findRichText: true), findsOneWidget);
      // La propiedad sin cultivo no aparece.
      expect(find.text('Sin sembrar'), findsNothing);
    });

    testWidgets('sin cultivos orienta con el estado vacío', (tester) async {
      await _abrir(tester, SolicitudesControladas([]));
      expect(find.text('Aún no tienes cultivos'), findsOneWidget);
      expect(find.byType(MiniaturaCultivoCampo), findsNothing);
      expect(find.textContaining('Cuando publiques una solicitud'), findsOne);
    });

    testWidgets('carga con esqueleto', (tester) async {
      final repo = _repo()..cargaPendiente = Completer<void>();
      await _abrir(tester, repo);
      expect(find.byType(EsqueletoGrupoFilasCampo), findsOneWidget);
      repo.cargaPendiente!.complete();
      await asentarCultivos(tester);
      expect(find.byType(EsqueletoGrupoFilasCampo), findsNothing);
      expect(find.text('Soya'), findsOneWidget);
    });

    testWidgets('el error ofrece reintentar y se recupera', (tester) async {
      final repo = _repo()..falloCarga = StateError('x');
      await _abrir(tester, repo);
      expect(find.text('No pudimos cargar tus cultivos'), findsOneWidget);
      repo.falloCarga = null;
      await tester.tap(find.text('Reintentar ahora'));
      await asentarCultivos(tester);
      expect(find.text('Soya'), findsOneWidget);
    });
  });

  group('detalle', () {
    testWidgets('tocar un cultivo muestra sus solicitudes', (tester) async {
      await _abrir(tester, _repo());
      await tester.tap(find.text('Soya'));
      await asentarCultivos(tester);
      expect(find.byType(CultivoDetallePantalla), findsOneWidget);
      expect(find.text('Solicitudes con este cultivo'), findsOneWidget);
      expect(find.text('La Cañada'), findsOneWidget);
      expect(find.text('Rincón Norte'), findsOneWidget);
      expect(find.text('El Palmar'), findsNothing);
      expect(find.byIcon(Icons.edit_outlined), findsNothing);
    });
  });
}
