// El avatar del saludo de las dos apps: la foto de perfil si la hay y, si no,
// el dibujo de la cuenta.

import 'dart:async';

import 'package:agroya/l10n/app_localizations.dart';
import 'package:agroya/nucleo/marketplace/foto_perfil/foto_perfil_repositorio.dart';
import 'package:agroya/nucleo/marketplace/foto_perfil/presentation/avatar_cuenta_propia.dart';
import 'package:agroya/nucleo/marketplace/ui/avatar_aleatorio.dart';
import 'package:agroya/nucleo/ui/componentes/insignia_camara_campo.dart';
import 'package:agroya/nucleo/ui/imagenes_campo.dart';
import 'package:agroya/nucleo/ui/paleta_campo.dart';
import 'package:agroya/nucleo/ui/tema_campo.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';

class _Repo implements FotoPerfilRepositorio {
  String? url;
  bool sinRed = false;
  Completer<String?>? pendiente;

  @override
  Future<String?> actual() async {
    if (sinRed) throw Exception('red');
    return pendiente == null ? url : pendiente!.future;
  }

  @override
  Future<void> quitar() async => url = null;
  @override
  Future<String> subir(List<int> bytes) async => url!;
}

void main() {
  Future<void> montar(
    WidgetTester tester,
    _Repo repo, {
    String cuenta = '7',
  }) async {
    await tester.pumpWidget(const SizedBox());
    await tester.pumpWidget(
      RepositoryProvider<FotoPerfilRepositorio>.value(
        value: repo,
        child: FuenteAvatarAmbito(
          fuente: const FuenteAvatarSinRed(),
          child: MaterialApp(
            theme: AgrocomThemeCampo.construir(modo: ModoVisualCampo.claro),
            locale: const Locale('es'),
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: Center(
              child: AvatarCuentaPropia(
                cuentaId: cuenta,
                iniciales: 'H',
                etiqueta: 'Perfil',
                alTocar: () {},
              ),
            ),
          ),
        ),
      ),
    );
    // Bajar la imagen necesita tiempo real.
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 200)),
    );
    await tester.pump();
  }

  ImageProvider? foto(WidgetTester tester) =>
      tester.widget<AvatarCuenta>(find.byType(AvatarCuenta)).foto;

  testWidgets('sin foto muestra el dibujo de la cuenta', (tester) async {
    await montar(tester, _Repo());
    expect(foto(tester), isNull);
  });

  testWidgets('con foto la muestra, y al quitarla vuelve el dibujo', (
    tester,
  ) async {
    final repo = _Repo()..url = ImagenesCampo.dronMontana;
    await montar(tester, repo);
    expect(foto(tester), const AssetImage(ImagenesCampo.dronMontana));
    repo.url = null;
    await montar(tester, repo);
    expect(foto(tester), isNull);
  });

  testWidgets('sin red queda la última vista, solo de la misma cuenta', (
    tester,
  ) async {
    final repo = _Repo()..url = ImagenesCampo.dronMontana;
    await montar(tester, repo);
    repo.sinRed = true;
    await montar(tester, repo);
    expect(foto(tester), isNotNull);
    await montar(tester, repo, cuenta: '8');
    expect(foto(tester), isNull);
  });

  final insignia = find.byType(InsigniaCamaraCampo);
  const conAgregar = 'Abrir mi perfil y agregar tu foto';

  testWidgets('sin foto lleva la insignia y lo anuncia', (tester) async {
    await montar(tester, _Repo());
    expect(insignia, findsOneWidget);
    expect(find.bySemanticsLabel(conAgregar), findsOneWidget);
    // Ni el avatar ni el área táctil crecen.
    expect(tester.getSize(find.byType(InkWell)), const Size.square(48));
  });

  testWidgets('mientras carga no hay insignia', (tester) async {
    final repo = _Repo()..pendiente = Completer<String?>();
    await montar(tester, repo);
    expect(insignia, findsNothing);
    expect(find.bySemanticsLabel('Perfil'), findsOneWidget);
    repo.pendiente!.complete(null);
    await tester.pump();
    await tester.pump();
    expect(insignia, findsOneWidget);
  });

  testWidgets('si la carga falla no hay insignia', (tester) async {
    await montar(tester, _Repo()..sinRed = true);
    expect(insignia, findsNothing);
    expect(find.bySemanticsLabel('Perfil'), findsOneWidget);
  });

  testWidgets('con foto no hay insignia', (tester) async {
    await montar(tester, _Repo()..url = ImagenesCampo.dronMontana);
    expect(insignia, findsNothing);
    expect(find.bySemanticsLabel('Perfil'), findsOneWidget);
    expect(find.bySemanticsLabel(conAgregar), findsNothing);
  });

  testWidgets('tras subir la foto, al volver ya no está', (tester) async {
    final repo = _Repo();
    await montar(tester, repo);
    expect(insignia, findsOneWidget);
    repo.url = ImagenesCampo.dronMontana;
    await montar(tester, repo);
    expect(insignia, findsNothing);
  });

  testWidgets('el avatar de otra persona nunca la lleva', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: AvatarCuenta(cuentaId: null, iniciales: 'O', etiqueta: 'Otro'),
      ),
    );
    expect(insignia, findsNothing);
  });
}
