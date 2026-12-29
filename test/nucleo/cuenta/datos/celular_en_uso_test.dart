// «Mis datos»: si el servidor rechaza el celular porque ya tiene cuenta en
// esta app, se dice bajo su campo.

import 'package:agroya/l10n/app_localizations.dart';
import 'package:agroya/nucleo/cuenta/datos/data/datos_personales_demo.dart';
import 'package:agroya/nucleo/cuenta/datos/domain/datos_personales.dart';
import 'package:agroya/nucleo/cuenta/datos/domain/datos_personales_repositorio.dart';
import 'package:agroya/nucleo/cuenta/datos/presentation/editar_datos_pantalla.dart';
import 'package:agroya/nucleo/marketplace/dominio/falla.dart';
import 'package:agroya/nucleo/ui/paleta_campo.dart';
import 'package:agroya/nucleo/ui/tema_campo.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';

class _Repo implements DatosPersonalesRepositorio {
  final _demo = DatosPersonalesDemo(
    const DatosPersonales(
      nombreCompleto: 'Hugo Antelo',
      nombres: 'Hugo',
      apellidos: 'Antelo',
      documento: DocumentoIdentidad(
        tipo: TipoDocumentoIdentidad.ci,
        numero: '4561237 SC',
      ),
      telefono: '+59177123456',
    ),
    latencia: Duration.zero,
  );

  @override
  bool get disponible => true;

  @override
  Future<EstadoDatosPersonales> cargar() => _demo.cargar();

  @override
  Future<EstadoDatosPersonales> guardar(DatosEditables datos) async =>
      throw const OperacionRechazada(
        'Revisa los datos.',
        codigo: 422,
        motivo: 'telefono_en_uso',
        errores: {'telefono': 'El teléfono ya está en uso.'},
      );

  @override
  Future<SolicitudCambio> solicitarCambio({
    required String motivo,
    required DatosEditables datos,
  }) => throw UnimplementedError();
}

void main() {
  testWidgets('celular repetido: mensaje claro bajo el campo', (tester) async {
    await tester.pumpWidget(
      RepositoryProvider<DatosPersonalesRepositorio>.value(
        value: _Repo(),
        child: MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          locale: const Locale('es'),
          theme: AgrocomThemeCampo.construir(modo: ModoVisualCampo.claro),
          home: const Scaffold(
            body: EditarDatosPantalla(bloque: BloqueDatos.documento),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    final campo = find.byKey(const Key('editar-datos-celular'));
    await tester.enterText(
      find.descendant(of: campo, matching: find.byType(TextField)),
      '70000000',
    );
    await tester.pumpAndSettle();
    final guardar = find.byKey(const Key('editar-datos-guardar'));
    await tester.ensureVisible(guardar);
    await tester.tap(guardar);
    await tester.pumpAndSettle();
    final l10n = AppLocalizations.of(tester.element(campo));
    expect(
      find.descendant(
        of: campo,
        matching: find.text(l10n.editarDatosCelularEnUso),
      ),
      findsOneWidget,
    );
  });
}
