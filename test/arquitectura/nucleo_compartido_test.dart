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
/// que queda es la base local (se retira con `drift`), y ubicación y permisos,
/// que las dos apps deben usar (el cliente aún no los cablea).
const _pendientesDeMover = <String>[
  'nucleo/db/database.dart',
  'nucleo/marketplace/ui/aparicion_marketplace.dart',
  'nucleo/permisos/presentation/hoja_permiso.dart',
  'nucleo/permisos/presentation/textos_permiso.dart',
  'nucleo/ubicacion/data/buscador_lugares_asset.dart',
  'nucleo/ubicacion/data/licencia_lugares.dart',
  'nucleo/ubicacion/data/servicio_ubicacion_demo.dart',
  'nucleo/ubicacion/data/servicio_ubicacion_geolocator.dart',
  'nucleo/ubicacion/domain/buscador_lugares.dart',
  'nucleo/ubicacion/domain/lugar.dart',
  'nucleo/ubicacion/domain/servicio_ubicacion.dart',
  'nucleo/ubicacion/presentation/buscador_lugares_cubit.dart',
  'nucleo/ubicacion/presentation/buscador_lugares_mapa_campo.dart',
];

/// Archivos de `nucleo/` que ninguna app alcanza (código muerto). Se ajusta
/// cuando entre la limpieza de código muerto.
const _sinUso = <String>[
  'nucleo/auth/login_service.dart',
  'nucleo/auth/persona_operativa_store.dart',
  'nucleo/auth/resultado_login.dart',
  'nucleo/auth/rol_activo.dart',
  'nucleo/auth/rol_activo_store.dart',
  'nucleo/linterna/linterna_controlador.dart',
  'nucleo/marketplace/acceso/presentation/elegir_rol_pantalla.dart',
  'nucleo/marketplace/ui/aviso_solicitudes_ocultas_campo.dart',
  'nucleo/marketplace/ui/pastilla_cola_oferta.dart',
  'nucleo/preferencias/preferencias_store.dart',
  'nucleo/tipos/decimal_json_converter.dart',
  'nucleo/ui/componentes/foto_decorativa_campo.dart',
  'nucleo/ui/contraste_wcag.dart',
  'nucleo/ui/tema_visual/selector_tema_visual.dart',
  'nucleo/ui/vitrina_campo/cola_sync_campo_vitrina.dart',
  'nucleo/ui/vitrina_campo/condiciones_campo_vitrina.dart',
  'nucleo/ui/vitrina_campo/crear_aplicacion_campo_vitrina.dart',
  'nucleo/ui/vitrina_campo/iconos_campo_vitrina.dart',
  'nucleo/ui/vitrina_campo/inicio_decision_campo_vitrina.dart',
  'nucleo/ui/vitrina_campo/inicio_operador_campo_vitrina.dart',
  'nucleo/ui/vitrina_campo/login_dispositivo_campo_vitrina.dart',
  'nucleo/ui/vitrina_campo/negociacion_campo_vitrina.dart',
  'nucleo/ui/vitrina_campo/onboarding_campo_vitrina.dart',
  'nucleo/ui/vitrina_campo/orden_detalle_campo_vitrina.dart',
  'nucleo/ui/vitrina_campo/reporte_equipos_campo_vitrina.dart',
  'nucleo/ui/vitrina_campo/sistema_visual_campo_vitrina.dart',
  'nucleo/ui/vitrina_campo/vitrina_campo_pantalla.dart',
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
