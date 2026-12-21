import 'package:agroya/nucleo/chat/domain/chat.dart';
import 'package:agroya/cliente/chat/presentation/chat_pantalla.dart';
import 'package:agroya/nucleo/marketplace/ui/foto_remota.dart';
import 'package:agroya/nucleo/ui/componentes/visor_fotos_campo.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../ui/ui_negociacion_cliente/ayudas.dart';

void main() {
  testWidgets('tocar la foto del chat la abre en el visor con zoom', (
    tester,
  ) async {
    final almacen = almacenDePrueba();
    almacen.agregarMensaje(
      '4102',
      MensajeChat(
        id: 'm-foto',
        texto: 'Así queda el punto de carga.',
        creadoEn: almacen.ahora,
        propio: false,
        tipo: TipoMensajeChat.foto,
        ruta: 'assets/imagenes/fondo_dron_pulverizando.jpg',
      ),
    );
    await montar(
      tester,
      pantalla: const ChatConOperadorPantalla(solicitudId: '4102'),
      dependencias: dependenciasDePrueba(almacen),
    );
    await asentar(tester);
    expect(find.byType(VisorFotosCampo), findsNothing);
    await tester.tap(find.byType(FotoRemota));
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.byType(VisorFotosCampo), findsOneWidget);
    expect(find.byType(InteractiveViewer), findsWidgets);
  });
}
