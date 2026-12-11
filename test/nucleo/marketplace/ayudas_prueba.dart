import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

/// Pantalla de teléfono (390 x 844 lógicos) y mapas sin red.
void prepararTelefono(WidgetTester tester) {
  tester.view.physicalSize = const Size(1170, 2532);
  tester.view.devicePixelRatio = 3;
  addTearDown(() {
    tester.view.resetPhysicalSize();
    tester.view.resetDevicePixelRatio();
  });
}

void prepararIpad(WidgetTester tester) {
  tester.view.physicalSize = const Size(2388, 1668);
  tester.view.devicePixelRatio = 2;
  addTearDown(() {
    tester.view.resetPhysicalSize();
    tester.view.resetDevicePixelRatio();
  });
}
