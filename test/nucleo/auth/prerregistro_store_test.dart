import 'package:agroya/nucleo/auth/prerregistro_store.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  const store = PrerregistroStore();

  setUp(() => SharedPreferences.setMockInitialValues({}));

  test('sin nada guardado, leer devuelve null', () async {
    expect(await store.leer(), isNull);
  });

  test('guarda y lee nombre y apellido', () async {
    await store.guardar(nombre: 'Ana', apellido: 'Rojas');
    expect(
      await store.leer(),
      const Prerregistro(nombre: 'Ana', apellido: 'Rojas'),
    );
  });

  test('recorta los espacios', () async {
    await store.guardar(nombre: '  Ana ', apellido: ' Rojas  ');
    final p = await store.leer();
    expect(p?.nombre, 'Ana');
    expect(p?.apellido, 'Rojas');
  });

  test('si ambos quedan vacíos no guarda nada', () async {
    await store.guardar(nombre: '  ', apellido: '');
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getKeys(), isEmpty);
    expect(await store.leer(), isNull);
  });

  test('borrar deja null', () async {
    await store.guardar(nombre: 'Ana', apellido: 'Rojas');
    await store.borrar();
    expect(await store.leer(), isNull);
  });

  test('solo escribe las dos claves propias', () async {
    await store.guardar(nombre: 'Ana', apellido: 'Rojas');
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getKeys(), {
      PrerregistroStore.claveNombre,
      PrerregistroStore.claveApellido,
    });
  });

  test('guarda el celular junto al nombre y lo conserva al editar', () async {
    await store.guardar(nombre: 'Ana', apellido: 'Rojas');
    await store.guardarTelefono('+59170000000');
    await store.guardar(nombre: 'Ana María', apellido: 'Rojas');
    expect(
      await store.leer(),
      const Prerregistro(
        nombre: 'Ana María',
        apellido: 'Rojas',
        telefono: '+59170000000',
      ),
    );
  });

  test('sin nombre guardado no guarda el celular', () async {
    await store.guardarTelefono('+59170000000');
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getKeys(), isEmpty);
  });

  test('borrar quita también el celular', () async {
    await store.guardar(nombre: 'Ana', apellido: 'Rojas');
    await store.guardarTelefono('+59170000000');
    await store.borrar();
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getKeys(), isEmpty);
  });

  test('nombreCompleto une nombre y apellido', () {
    const p = Prerregistro(nombre: 'Ana', apellido: 'Rojas');
    expect(p.nombreCompleto, 'Ana Rojas');
    expect(p.hayNombre, isTrue);
  });
}
