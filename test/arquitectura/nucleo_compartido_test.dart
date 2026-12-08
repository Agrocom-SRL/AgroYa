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

/// Archivos de `nucleo/` que solo usa una app. Se vacía al mover el operador
/// a lib/operador/ (ADR de estructura).
const _pendientesDeMover = <String>[
  'nucleo/db/database.dart',
  'nucleo/di/composicion_proveedor.dart',
  'nucleo/di/service_locator_cliente.dart',
  'nucleo/marketplace/demo/avatar_demo.dart',
  'nucleo/marketplace/precio/presentation/total_solo_lectura.dart',
  'nucleo/marketplace/proveedor/acceso/data/acceso_proveedor_red.dart',
  'nucleo/marketplace/proveedor/acceso/domain/acceso_proveedor.dart',
  'nucleo/marketplace/proveedor/acceso/presentation/acceso_cubit.dart',
  'nucleo/marketplace/proveedor/acceso/presentation/acceso_pantallas.dart',
  'nucleo/marketplace/proveedor/acceso/presentation/app_proveedor.dart',
  'nucleo/marketplace/proveedor/acceso/presentation/lienzo_acceso_operador.dart',
  'nucleo/marketplace/proveedor/acceso/presentation/portada_operador_pantalla.dart',
  'nucleo/marketplace/proveedor/acceso/presentation/registro_cubit.dart',
  'nucleo/marketplace/proveedor/acceso/presentation/registro_proveedor_pantalla.dart',
  'nucleo/marketplace/proveedor/contratos/data/acciones_contrato_demo.dart',
  'nucleo/marketplace/proveedor/contratos/data/acciones_contrato_red.dart',
  'nucleo/marketplace/proveedor/contratos/data/contratos_demo.dart',
  'nucleo/marketplace/proveedor/contratos/data/contratos_red.dart',
  'nucleo/marketplace/proveedor/contratos/data/mapeo_contrato.dart',
  'nucleo/marketplace/proveedor/contratos/di/dependencias_contratos.dart',
  'nucleo/marketplace/proveedor/contratos/domain/acciones_contrato.dart',
  'nucleo/marketplace/proveedor/contratos/domain/contrato.dart',
  'nucleo/marketplace/proveedor/contratos/presentation/acciones_contrato_cubit.dart',
  'nucleo/marketplace/proveedor/contratos/presentation/contrato_pantalla.dart',
  'nucleo/marketplace/proveedor/contratos/presentation/contratos_cubit.dart',
  'nucleo/marketplace/proveedor/contratos/presentation/contratos_pantalla.dart',
  'nucleo/marketplace/proveedor/cuenta/data/cuenta_proveedor_demo.dart',
  'nucleo/marketplace/proveedor/cuenta/data/cuenta_proveedor_red.dart',
  'nucleo/marketplace/proveedor/cuenta/domain/cuenta_proveedor.dart',
  'nucleo/marketplace/proveedor/cuenta/presentation/disponibilidad_cubit.dart',
  'nucleo/marketplace/proveedor/cuenta/presentation/disponibilidad_pantalla.dart',
  'nucleo/marketplace/proveedor/cuenta/presentation/documentos_cubit.dart',
  'nucleo/marketplace/proveedor/cuenta/presentation/documentos_pantalla.dart',
  'nucleo/marketplace/proveedor/cuenta/presentation/estado_cuenta_cubit.dart',
  'nucleo/marketplace/proveedor/cuenta/presentation/estado_cuenta_pantalla.dart',
  'nucleo/marketplace/proveedor/cuenta/presentation/textos_cuenta.dart',
  'nucleo/marketplace/proveedor/demo/almacen_demo_proveedor.dart',
  'nucleo/marketplace/proveedor/di/dependencias_proveedor.dart',
  'nucleo/marketplace/proveedor/dron/data/drones_demo.dart',
  'nucleo/marketplace/proveedor/dron/data/drones_red.dart',
  'nucleo/marketplace/proveedor/dron/domain/drones_repositorio.dart',
  'nucleo/marketplace/proveedor/dron/presentation/dron_formulario_pantalla.dart',
  'nucleo/marketplace/proveedor/dron/presentation/dron_gestion_cubit.dart',
  'nucleo/marketplace/proveedor/dron/presentation/drones_cubit.dart',
  'nucleo/marketplace/proveedor/dron/presentation/drones_pantalla.dart',
  'nucleo/marketplace/proveedor/dron/presentation/foto_dron_remota.dart',
  'nucleo/marketplace/proveedor/negociacion/data/mapeo_negociacion.dart',
  'nucleo/marketplace/proveedor/negociacion/data/negociacion_demo.dart',
  'nucleo/marketplace/proveedor/negociacion/data/negociacion_red.dart',
  'nucleo/marketplace/proveedor/negociacion/di/dependencias_negociacion.dart',
  'nucleo/marketplace/proveedor/negociacion/domain/avisador_solicitudes.dart',
  'nucleo/marketplace/proveedor/negociacion/domain/distancia_al_lote.dart',
  'nucleo/marketplace/proveedor/negociacion/domain/negociacion.dart',
  'nucleo/marketplace/proveedor/negociacion/domain/negociacion_repositorios.dart',
  'nucleo/marketplace/proveedor/negociacion/presentation/avisos_pantalla.dart',
  'nucleo/marketplace/proveedor/negociacion/presentation/chat_cubit.dart',
  'nucleo/marketplace/proveedor/negociacion/presentation/chat_pantalla.dart',
  'nucleo/marketplace/proveedor/negociacion/presentation/cifras_negociacion.dart',
  'nucleo/marketplace/proveedor/negociacion/presentation/distancia_al_lote_vista.dart',
  'nucleo/marketplace/proveedor/negociacion/presentation/distancia_cubit.dart',
  'nucleo/marketplace/proveedor/negociacion/presentation/hoja_aceptar_precio.dart',
  'nucleo/marketplace/proveedor/negociacion/presentation/mapa_lote_completo_pantalla.dart',
  'nucleo/marketplace/proveedor/negociacion/presentation/mapa_solicitudes.dart',
  'nucleo/marketplace/proveedor/negociacion/presentation/mapa_solicitudes_cubit.dart',
  'nucleo/marketplace/proveedor/negociacion/presentation/mapa_solicitudes_google.dart',
  'nucleo/marketplace/proveedor/negociacion/presentation/mapa_solicitudes_pantalla.dart',
  'nucleo/marketplace/proveedor/negociacion/presentation/mis_ofertas_cubit.dart',
  'nucleo/marketplace/proveedor/negociacion/presentation/mis_ofertas_pantalla.dart',
  'nucleo/marketplace/proveedor/negociacion/presentation/negociacion_cubit.dart',
  'nucleo/marketplace/proveedor/negociacion/presentation/negociacion_pantalla.dart',
  'nucleo/marketplace/proveedor/negociacion/presentation/ofertar_cubit.dart',
  'nucleo/marketplace/proveedor/negociacion/presentation/pedir_precio_hoja.dart',
  'nucleo/marketplace/proveedor/negociacion/presentation/piezas_mercado.dart',
  'nucleo/marketplace/proveedor/negociacion/presentation/solicitud_detalle_pantalla.dart',
  'nucleo/marketplace/proveedor/perfil/data/perfil_demo.dart',
  'nucleo/marketplace/proveedor/perfil/data/perfil_red.dart',
  'nucleo/marketplace/proveedor/perfil/domain/perfil_repositorio.dart',
  'nucleo/marketplace/proveedor/perfil/presentation/actividad_pantalla.dart',
  'nucleo/marketplace/proveedor/perfil/presentation/perfil_cubit.dart',
  'nucleo/marketplace/proveedor/perfil/presentation/perfil_estado.dart',
  'nucleo/marketplace/proveedor/perfil/presentation/perfil_pantalla.dart',
  'nucleo/marketplace/terrenos/fotos_terreno_repositorio.dart',
  'nucleo/marketplace/terrenos/presentation/casilla_agregar_foto.dart',
  'nucleo/marketplace/terrenos/presentation/fotos_terreno_cubit.dart',
  'nucleo/marketplace/terrenos/presentation/fotos_terreno_estado.dart',
  'nucleo/marketplace/terrenos/presentation/galeria_fotos_terreno.dart',
  'nucleo/marketplace/terrenos/presentation/miniatura_foto_terreno.dart',
  'nucleo/marketplace/ui/aparicion_marketplace.dart',
  'nucleo/marketplace/ui/mapa_punto_central_campo.dart',
  'nucleo/marketplace/ui/mapa_punto_central_campo_google.dart',
  'nucleo/marketplace/ui/mapa_puntos_campo.dart',
  'nucleo/marketplace/ui/mapa_puntos_campo_google.dart',
  'nucleo/notificaciones/bandeja/presentation/bandeja_cubit.dart',
  'nucleo/notificaciones/bandeja/presentation/bandeja_notificaciones_pantalla.dart',
  'nucleo/notificaciones/presentation/bandeja_cubit.dart',
  'nucleo/notificaciones/presentation/bandeja_pantalla.dart',
  'nucleo/notificaciones/presentation/campana_avisos.dart',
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
  'nucleo/marketplace/proveedor/perfil/presentation/documentos_pantalla.dart',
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
