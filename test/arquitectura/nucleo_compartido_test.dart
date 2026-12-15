// «nucleo/ solo es compartido» (ADR 0009, regla 2: lo que dos flavors
// necesitan va a `nucleo/`; lo que usa uno solo vive en su flavor).
//
// Calcula, por cierre transitivo de imports desde `main_cliente.dart` y
// `main_operador.dart`, qué archivos de `lib/nucleo/` alcanza cada app. Uno
// alcanzado por una sola app es una violación. Las listas de abajo son la
// deuda conocida: la prueba falla ante una violación nueva y también cuando
// un archivo de la lista deja de serlo, para que se mantengan al día.

import 'package:flutter_test/flutter_test.dart';

import 'grafo_importaciones.dart';

/// Archivos de `nucleo/` que solo usa una app (deuda conocida, ADR 0033).
/// El operador y lo exclusivo del cliente ya se movieron a sus carpetas; lo
/// que queda es ubicación y permisos,
/// que las dos apps deben usar (el cliente aún no los cablea).
const _pendientesDeMover = <String>[
  'nucleo/auth/cuenta/data/autocompletado_codigo_canal.dart',
  'nucleo/auth/cuenta/data/verificacion_codigo_demo.dart',
  'nucleo/auth/cuenta/data/verificacion_codigo_red.dart',
  'nucleo/auth/cuenta/domain/autocompletado_codigo.dart',
  'nucleo/auth/cuenta/presentation/codigo_celular_cubit.dart',
  'nucleo/auth/cuenta/presentation/codigo_celular_vista.dart',
  'nucleo/auth/cuenta/presentation/cuenta_ya_registrada_pantalla.dart',
  'nucleo/auth/cuenta/presentation/paso_celular_vista.dart',
  'nucleo/auth/cuenta/presentation/paso_nombre_vista.dart',
  'nucleo/auth/cuenta/presentation/verificacion_celular_registro.dart',
  'nucleo/auth/prerregistro_store.dart',
  // Solo el ingreso del operador con contraseña; se van al migrar el
  // operador a la entrada por celular (ADR 0045, etapa 3).
  'nucleo/auth/presentation/pagina_ingreso.dart',
  'nucleo/ubicacion/data/buscador_lugares_asset.dart',
  'nucleo/ubicacion/data/licencia_lugares.dart',
  'nucleo/ubicacion/domain/buscador_lugares.dart',
  'nucleo/ubicacion/domain/lugar.dart',
  'nucleo/ubicacion/presentation/buscador_lugares_cubit.dart',
  'nucleo/ubicacion/presentation/buscador_lugares_mapa_campo.dart',
  'nucleo/ui/componentes/armazon_ondas_campo.dart',
];

/// Archivos de `nucleo/` que ninguna app alcanza (código muerto). Se ajusta
/// cuando entre la limpieza de código muerto. Las piezas del registro por
/// celular (ADR 0045) están en construcción y salen de la lista cuando las
/// pantallas de registro de las dos apps las cableen; la propia prueba lo
/// exige.
const _sinUso = <String>[
  'nucleo/auth/persona_operativa_store.dart',
  'nucleo/auth/rol_activo.dart',
  'nucleo/auth/rol_activo_store.dart',
  'nucleo/marketplace/ui/aviso_solicitudes_ocultas_campo.dart',
  'nucleo/marketplace/ui/pastilla_cola_oferta.dart',
  'nucleo/preferencias/preferencias_store.dart',
  'nucleo/ui/contraste_wcag.dart',
  'nucleo/ui/tema_visual/selector_tema_visual.dart',
];

void main() {
  final grafo = cargarGrafo();
  final cliente = alcanzables(grafo, 'main_cliente.dart');
  final operador = alcanzables(grafo, 'main_operador.dart');
  final nucleo = grafo.keys.where((k) => k.startsWith('nucleo/')).toList()
    ..sort();

  final soloUnaApp = [
    for (final k in nucleo)
      if (cliente.contains(k) != operador.contains(k)) k,
  ];
  final sinUso = [
    for (final k in nucleo)
      if (!cliente.contains(k) && !operador.contains(k)) k,
  ];

  void compara(List<String> real, List<String> lista, String nombre) {
    final nuevas = real.where((k) => !lista.contains(k)).toList();
    final obsoletas = lista.where((k) => !real.contains(k)).toList();
    expect(
      nuevas,
      isEmpty,
      reason:
          'Violación nueva ($nombre): muévelo al flavor que lo usa, o déjalo '
          'en nucleo/ solo si lo usan las dos apps: $nuevas',
    );
    expect(
      obsoletas,
      isEmpty,
      reason:
          'Ya no es violación (o ya no existe); quítalo de $nombre: '
          '$obsoletas',
    );
  }

  test('nucleo solo contiene código compartido por las dos apps', () {
    compara(soloUnaApp, _pendientesDeMover, '_pendientesDeMover');
  });

  test('nucleo no conserva código que ninguna app usa', () {
    compara(sinUso, _sinUso, '_sinUso');
  });

  test('las listas están ordenadas y sin repetidos', () {
    for (final lista in [_pendientesDeMover, _sinUso]) {
      expect(lista, [...lista]..sort());
      expect(lista.toSet().length, lista.length);
    }
  });
}
