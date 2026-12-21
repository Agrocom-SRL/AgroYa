// «Los flujos compartidos viven una sola vez en `nucleo`» (ADR 0060, §5).
//
// Tres reglas, cada una con su lista de deudas: las violaciones que existían
// al aceptar el ADR, cada una con su ruta. La lista solo puede achicarse: la
// prueba falla ante una violación que no está en la lista y también ante una
// entrada de la lista que ya no es violación (o cuyo archivo ya no existe),
// para que quien paga la deuda la borre de aquí en el mismo PR.
//
// Solo lee archivos; no usa widgets.

import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// Regla 1: clases (y mixins y enums) de nivel superior, públicas o
/// privadas, declaradas a la vez en `lib/cliente` y en `lib/operador`.
/// Nombre → rutas (relativas a `lib/`) que lo declaran.
const _deudaClasesGemelas = <String, List<String>>{
  'AutorOferta': [
    'cliente/ofertas/domain/oferta_recibida.dart',
    'operador/negociacion/domain/negociacion.dart',
  ],
  'ChatCubit': [
    'cliente/chat/presentation/chat_cubit.dart',
    'operador/negociacion/presentation/chat_cubit.dart',
  ],
  'ChatEstado': [
    'cliente/chat/presentation/chat_cubit.dart',
    'operador/negociacion/presentation/chat_cubit.dart',
  ],
  'ChatPantalla': [
    'cliente/chat/presentation/chat_pantalla.dart',
    'operador/negociacion/presentation/chat_pantalla.dart',
  ],
  'DatosRegistroConCelular': [
    'cliente/acceso/domain/acceso_repositorio.dart',
    'operador/acceso/domain/acceso_proveedor.dart',
  ],
  'EstadoOferta': [
    'cliente/ofertas/domain/oferta_recibida.dart',
    'operador/negociacion/domain/negociacion.dart',
  ],
  'MensajeChat': [
    'cliente/chat/domain/chat.dart',
    'operador/negociacion/domain/negociacion.dart',
  ],
  'PaginaMensajes': [
    'cliente/chat/domain/chat.dart',
    'operador/negociacion/domain/negociacion.dart',
  ],
  'PaginaSolicitudes': [
    'cliente/solicitudes/domain/resumen_solicitudes.dart',
    'operador/negociacion/domain/negociacion.dart',
  ],
  'PantallaDestino': [
    'cliente/solicitudes/domain/destino_cliente.dart',
    'operador/negociacion/presentation/enrutador_operador.dart',
  ],
  'RegistroConCelularFalla': [
    'cliente/acceso/domain/acceso_repositorio.dart',
    'operador/acceso/domain/acceso_proveedor.dart',
  ],
  'RegistroConCelularResultado': [
    'cliente/acceso/domain/acceso_repositorio.dart',
    'operador/acceso/domain/acceso_proveedor.dart',
  ],
  'RegistroCuentaYaRegistrada': [
    'cliente/acceso/domain/acceso_repositorio.dart',
    'operador/acceso/domain/acceso_proveedor.dart',
  ],
  'RegistroDemasiadosIntentos': [
    'cliente/acceso/domain/acceso_repositorio.dart',
    'operador/acceso/domain/acceso_proveedor.dart',
  ],
  'RegistroDesconocido': [
    'cliente/acceso/domain/acceso_repositorio.dart',
    'operador/acceso/domain/acceso_proveedor.dart',
  ],
  'RegistroNoDisponible': [
    'cliente/acceso/domain/acceso_repositorio.dart',
    'operador/acceso/domain/acceso_proveedor.dart',
  ],
  'RegistroSinConexion': [
    'cliente/acceso/domain/acceso_repositorio.dart',
    'operador/acceso/domain/acceso_proveedor.dart',
  ],
  'RegistroTokenInvalido': [
    'cliente/acceso/domain/acceso_repositorio.dart',
    'operador/acceso/domain/acceso_proveedor.dart',
  ],
  'RegistroVersionLegalDesactualizada': [
    'cliente/acceso/domain/acceso_repositorio.dart',
    'operador/acceso/domain/acceso_proveedor.dart',
  ],
  'SolicitudDetallePantalla': [
    'cliente/solicitudes/presentation/solicitud_detalle_pantalla.dart',
    'operador/negociacion/presentation/solicitud_detalle_pantalla.dart',
  ],
  'TipoMensajeChat': [
    'cliente/chat/domain/chat.dart',
    'operador/negociacion/domain/negociacion.dart',
  ],
  '_Cabecera': [
    'cliente/chat/presentation/chat_pantalla.dart',
    'operador/acceso/presentation/registro_proveedor_pantalla.dart',
  ],
  '_Cargando': [
    'cliente/inicio/presentation/inicio_cliente_pantalla.dart',
    'cliente/ofertas/presentation/ofertas_pantalla.dart',
    'cliente/propiedades/presentation/propiedad_detalle_pantalla.dart',
    'cliente/propiedades/presentation/propiedades_pantalla.dart',
    'cliente/seguimiento/presentation/seguimiento_pantalla.dart',
    'cliente/solicitar/presentation/solicitar_pantalla.dart',
    'cliente/solicitudes/presentation/historial_pantalla.dart',
    'cliente/solicitudes/presentation/solicitud_detalle_pantalla.dart',
    'operador/cuenta/presentation/disponibilidad_pantalla.dart',
    'operador/negociacion/presentation/avisos_pantalla.dart',
    'operador/perfil/presentation/perfil_pantalla.dart',
  ],
  '_Cifra': [
    'cliente/ofertas/presentation/perfil_proveedor_pantalla.dart',
    'operador/negociacion/presentation/alarma_pantalla.dart',
    'operador/negociacion/presentation/mis_ofertas_pantalla.dart',
  ],
  '_Contenido': [
    'cliente/inicio/presentation/inicio_cliente_pantalla.dart',
    'cliente/seguimiento/presentation/seguimiento_pantalla.dart',
    'cliente/solicitudes/presentation/solicitud_detalle_pantalla.dart',
    'operador/contratos/presentation/contrato_pantalla.dart',
    'operador/negociacion/presentation/solicitud_detalle_pantalla.dart',
    'operador/perfil/presentation/perfil_pantalla.dart',
  ],
  '_Cuerpo': [
    'cliente/chat/presentation/chat_pantalla.dart',
    'cliente/propiedades/presentation/propiedad_detalle_pantalla.dart',
    'cliente/verificacion/presentation/verificacion_pantalla.dart',
    'operador/cuenta/presentation/disponibilidad_pantalla.dart',
    'operador/cuenta/presentation/documentos_pantalla.dart',
    'operador/negociacion/presentation/mapa_solicitudes_pantalla.dart',
    'operador/negociacion/presentation/negociacion_pantalla.dart',
  ],
  '_Datos': [
    'cliente/cuenta/presentation/cuenta_pantalla.dart',
    'operador/contratos/presentation/contrato_pantalla.dart',
  ],
  '_Encabezado': [
    'cliente/solicitar/presentation/solicitar_pantalla.dart',
    'operador/negociacion/presentation/negociacion_pantalla.dart',
  ],
  '_EntradaFallida': [
    'cliente/acceso/data/acceso_red.dart',
    'operador/acceso/data/acceso_proveedor_red.dart',
  ],
  '_FilaDato': [
    'cliente/propiedades/presentation/propiedad_detalle_pantalla.dart',
    'operador/negociacion/presentation/solicitud_detalle_pantalla.dart',
  ],
  '_Formulario': [
    'cliente/problema/presentation/reportar_problema_pantalla.dart',
    'cliente/solicitudes/presentation/editar_solicitud_pantalla.dart',
    'operador/dron/presentation/dron_formulario_pantalla.dart',
  ],
  '_FormularioState': [
    'cliente/solicitudes/presentation/editar_solicitud_pantalla.dart',
    'operador/dron/presentation/dron_formulario_pantalla.dart',
  ],
  '_HojaPrecioState': [
    'cliente/comun/presentation/hoja_precio.dart',
    'operador/negociacion/presentation/pedir_precio_hoja.dart',
  ],
  '_MapaConLista': [
    'cliente/propiedades/presentation/propiedades_pantalla.dart',
    'operador/negociacion/presentation/mapa_solicitudes_pantalla.dart',
  ],
  '_MapaConListaState': [
    'cliente/propiedades/presentation/propiedades_pantalla.dart',
    'operador/negociacion/presentation/mapa_solicitudes_pantalla.dart',
  ],
  '_Pagina': [
    'cliente/acceso/presentation/onboarding_pantalla.dart',
    'cliente/cultivos/presentation/cultivos_pantalla.dart',
    'cliente/verificacion/presentation/verificacion_pantalla.dart',
    'operador/cuenta/presentation/documentos_pantalla.dart',
  ],
  '_Pie': [
    'cliente/inicio/presentation/inicio_cliente_pantalla.dart',
    'operador/negociacion/presentation/negociacion_pantalla.dart',
    'operador/negociacion/presentation/solicitud_detalle_pantalla.dart',
  ],
  '_Resumen': [
    'cliente/solicitudes/presentation/historial_pantalla.dart',
    'cliente/verificacion/presentation/verificacion_pantalla.dart',
    'operador/cuenta/presentation/documentos_pantalla.dart',
  ],
  '_RutaAlarma': [
    'cliente/en_vivo/presentation/alertas_cliente_host.dart',
    'operador/negociacion/presentation/alertas_en_vivo_host.dart',
  ],
  '_RutaAlarmaState': [
    'cliente/en_vivo/presentation/alertas_cliente_host.dart',
    'operador/negociacion/presentation/alertas_en_vivo_host.dart',
  ],
  '_Saludo': [
    'cliente/inicio/presentation/inicio_cliente_pantalla.dart',
    'operador/negociacion/presentation/mapa_solicitudes_pantalla.dart',
  ],
  '_TarjetaFoto': [
    'cliente/verificacion/presentation/verificacion_pantalla.dart',
    'operador/acceso/presentation/registro_proveedor_pantalla.dart',
    'operador/dron/presentation/dron_formulario_pantalla.dart',
  ],
  '_Terreno': [
    'cliente/solicitar/presentation/nueva_propiedad_pantalla.dart',
    'operador/negociacion/presentation/solicitud_detalle_pantalla.dart',
  ],
  '_Vista': [
    'cliente/acceso/presentation/onboarding_pantalla.dart',
    'cliente/contactos/presentation/contactos_pantalla.dart',
    'cliente/ofertas/presentation/ofertas_pantalla.dart',
    'cliente/problema/presentation/reportar_problema_pantalla.dart',
    'cliente/propiedades/presentation/propiedad_detalle_pantalla.dart',
    'cliente/propiedades/presentation/propiedades_pantalla.dart',
    'cliente/solicitar/presentation/nueva_propiedad_pantalla.dart',
    'cliente/solicitudes/presentation/historial_pantalla.dart',
    'operador/negociacion/presentation/negociacion_pantalla.dart',
    'operador/negociacion/presentation/solicitud_detalle_pantalla.dart',
  ],
  '_VistaState': [
    'cliente/acceso/presentation/onboarding_pantalla.dart',
    'cliente/ofertas/presentation/ofertas_pantalla.dart',
    'cliente/solicitar/presentation/nueva_propiedad_pantalla.dart',
    'operador/negociacion/presentation/negociacion_pantalla.dart',
    'operador/negociacion/presentation/solicitud_detalle_pantalla.dart',
  ],
};

/// Regla 2: archivos de `lib/cliente` y `lib/operador` que son una pantalla,
/// un cubit o un repositorio de un flujo compartido (por su nombre de
/// archivo o por las clases que declaran) y no son un envoltorio fino de la
/// pantalla de `nucleo`.
const _deudaFlujosEnApps = <String>[
  'cliente/acceso/presentation/lienzo_acceso.dart',
  'cliente/acceso/presentation/puerta_acceso_cliente.dart',
  'cliente/acceso/presentation/registro_celular_cubit.dart',
  'cliente/acceso/presentation/registro_celular_pantalla.dart',
  'cliente/chat/presentation/chat_cubit.dart',
  'cliente/chat/presentation/chat_pantalla.dart',
  'cliente/cuenta/data/mis_datos_demo.dart',
  'cliente/cuenta/data/mis_datos_red.dart',
  'cliente/cuenta/domain/mis_datos_repositorio.dart',
  'cliente/verificacion/presentation/tarjeta_estado_cuenta.dart',
  'cliente/verificacion/presentation/verificacion_pantalla.dart',
  'operador/acceso/presentation/acceso_pantallas.dart',
  'operador/acceso/presentation/lienzo_acceso_operador.dart',
  'operador/acceso/presentation/registro_cubit.dart',
  'operador/acceso/presentation/registro_proveedor_pantalla.dart',
  'operador/cuenta/data/mis_datos_demo.dart',
  'operador/cuenta/data/mis_datos_red.dart',
  'operador/cuenta/domain/mis_datos_repositorio.dart',
  'operador/cuenta/presentation/documentos_pantalla.dart',
  'operador/cuenta/presentation/estado_cuenta_cubit.dart',
  'operador/cuenta/presentation/estado_cuenta_pantalla.dart',
  'operador/negociacion/presentation/avisos_pantalla.dart',
  'operador/negociacion/presentation/chat_cubit.dart',
  'operador/negociacion/presentation/chat_pantalla.dart',
  'operador/perfil/presentation/documentos_pantalla.dart',
];

/// Regla 3: clases fuera de `nucleo/api` que envuelven `ApiClient` como
/// puerta HTTP genérica (guardan un `ApiClient` y exponen métodos que
/// reciben la ruta). Ruta → clases.
const _deudaPuertasHttp = <String, List<String>>{
  'cliente/red/cliente_http.dart': ['ClienteHttp'],
};

/// Nombres de archivo (sin `.dart`) de los flujos compartidos (ADR 0060 §5,
/// regla 2).
final _archivoDeFlujo = RegExp(
  r'^(lienzo_acceso\w*|puerta_acceso\w*|registro\w*_pantalla|'
  r'registro\w*_cubit|\w*estado_cuenta\w*|verificacion\w*_pantalla|'
  r'documentos_pantalla|mis_datos_red|mis_datos_demo|avisos_pantalla|'
  r'chat_pantalla|chat_cubit)$',
);

/// Nombres de clase de los flujos compartidos: las pantallas, cubits y
/// repositorios de la regla 2, más los marcos del acceso.
final _claseDeFlujo = RegExp(
  r'^(LienzoAcceso\w*|PuertaAcceso\w*|Registro\w*(Pantalla|Cubit)|'
  r'EstadoCuenta\w*(Pantalla|Cubit|Repositorio)|Verificacion\w*Pantalla|'
  r'DocumentosPantalla|MisDatos\w*Repositorio|AvisosPantalla|ChatPantalla|'
  r'ChatCubit)$',
);

/// Un envoltorio de la app puede tener un `build` de hasta estas líneas.
const _maxLineasBuildEnvoltorio = 40;

final _declaracion = RegExp(
  r'^(?:(?:abstract|sealed|final|base|interface|mixin)\s+)*'
  r'(?:class|mixin|enum)\s+([A-Za-z_]\w*)',
  multiLine: true,
);

void main() {
  final lib = Directory('lib').absolute;
  final raiz = lib.path.replaceAll('\\', '/');
  String rel(File f) => f.path.replaceAll('\\', '/').substring(raiz.length + 1);

  final archivos = <String, String>{
    for (final f in lib.listSync(recursive: true).whereType<File>())
      if (f.path.endsWith('.dart') &&
          !f.path.endsWith('.g.dart') &&
          !f.path.endsWith('.freezed.dart'))
        rel(f): f.readAsStringSync(),
  };

  Iterable<String> de(String carpeta) =>
      archivos.keys.where((k) => k.startsWith('$carpeta/'));

  List<String> clasesDe(String ruta) => [
    for (final m in _declaracion.allMatches(archivos[ruta]!)) m.group(1)!,
  ];

  void compara(List<String> real, List<String> deuda, String nombre) {
    final nuevas = real.where((e) => !deuda.contains(e)).toList()..sort();
    final pagadas = deuda.where((e) => !real.contains(e)).toList()..sort();
    expect(
      nuevas,
      isEmpty,
      reason:
          'Violación nueva ($nombre, ADR 0060 §5): el flujo compartido vive '
          'una sola vez en nucleo/. $nuevas',
    );
    expect(
      pagadas,
      isEmpty,
      reason:
          'Deuda pagada (o archivo movido): quítala de $nombre en el mismo '
          'PR. $pagadas',
    );
  }

  List<String> aplana(Map<String, List<String>> m) => [
    for (final e in m.entries)
      for (final v in e.value) '${e.key} @ $v',
  ];

  // Regla 1 ---------------------------------------------------------------
  Map<String, List<String>> gemelas() {
    Map<String, Set<String>> porNombre(String app) {
      final r = <String, Set<String>>{};
      for (final k in de(app)) {
        for (final c in clasesDe(k)) {
          (r[c] ??= {}).add(k);
        }
      }
      return r;
    }

    final cliente = porNombre('cliente');
    final operador = porNombre('operador');
    return {
      for (final n in cliente.keys.where(operador.containsKey))
        n: [...cliente[n]!, ...operador[n]!]..sort(),
    };
  }

  test('ninguna clase se declara a la vez en cliente y en operador', () {
    compara(
      aplana(gemelas()),
      aplana(_deudaClasesGemelas),
      '_deudaClasesGemelas',
    );
  });

  // Regla 2 ---------------------------------------------------------------
  // Un envoltorio importa una pantalla de `nucleo` (`*_pantalla.dart`), solo
  // declara `StatelessWidget`, ningún `State` ni `Cubit`, y su `build` es
  // corto: el flujo vive en `nucleo` y la app solo pone su contenido.
  bool esEnvoltorio(String ruta) {
    final src = archivos[ruta]!;
    final importaNucleo = RegExp(
      r'''import\s+['"](package:agroya/nucleo/|(\.\./)+nucleo/)[^'"]*'''
      r'''_pantalla\.dart['"]''',
    ).hasMatch(src);
    final declaraEstado = RegExp(
      r'extends\s+(State|Cubit|Bloc)\s*<',
    ).hasMatch(src);
    final soloSinEstado = RegExp(
      r'^(?:final\s+)?class\s+\w+\s+extends\s+StatelessWidget\b',
      multiLine: true,
    ).allMatches(src).length;
    return importaNucleo &&
        !declaraEstado &&
        soloSinEstado == clasesDe(ruta).length &&
        lineasDeBuild(src).every((n) => n <= _maxLineasBuildEnvoltorio);
  }

  test('las apps no tienen pantallas, cubits ni repositorios de flujos '
      'compartidos', () {
    final real = <String>[
      for (final k in [...de('cliente'), ...de('operador')])
        if ((_archivoDeFlujo.hasMatch(_base(k)) ||
                clasesDe(k).any(_claseDeFlujo.hasMatch)) &&
            !esEnvoltorio(k))
          k,
    ];
    compara(real, _deudaFlujosEnApps, '_deudaFlujosEnApps');
  });

  // Regla 3 ---------------------------------------------------------------
  test(
    'una sola puerta HTTP: fuera de nucleo/api nadie envuelve ApiClient',
    () {
      final real = <String, List<String>>{};
      for (final k in archivos.keys.where(
        (k) => !k.startsWith('nucleo/api/'),
      )) {
        for (final (nombre, cuerpo) in _clasesConCuerpo(archivos[k]!)) {
          final guardaApi = RegExp(
            r'\bApiClient\??\s+_?\w+\s*;',
          ).hasMatch(cuerpo);
          final recibeRuta = RegExp(
            r'\(\s*(?:\{\s*)?(?:required\s+)?String\s+(ruta|path)\b',
          ).hasMatch(cuerpo);
          if (guardaApi && recibeRuta) (real[k] ??= []).add(nombre);
        }
      }
      compara(aplana(real), aplana(_deudaPuertasHttp), '_deudaPuertasHttp');
    },
  );

  test('las listas de deudas están ordenadas y sin repetidos', () {
    for (final lista in [
      _deudaClasesGemelas.keys.toList(),
      _deudaFlujosEnApps,
      _deudaPuertasHttp.keys.toList(),
      for (final v in _deudaClasesGemelas.values) v,
      for (final v in _deudaPuertasHttp.values) v,
    ]) {
      expect(lista, [...lista]..sort());
      expect(lista.toSet().length, lista.length);
    }
  });
}

String _base(String ruta) {
  final nombre = ruta.split('/').last;
  return nombre.substring(0, nombre.length - '.dart'.length);
}

/// Líneas de cada método `build` de [src] (cuerpo con llaves o flecha).
List<int> lineasDeBuild(String src) {
  final r = <int>[];
  for (final m in RegExp(r'Widget\s+build\s*\(').allMatches(src)) {
    var i = m.end;
    var parentesis = 1;
    while (i < src.length && parentesis > 0) {
      if (src[i] == '(') parentesis++;
      if (src[i] == ')') parentesis--;
      i++;
    }
    while (i < src.length && src[i].trim().isEmpty) {
      i++;
    }
    final fin = src.startsWith('=>', i)
        ? _finDeExpresion(src, i)
        : _finDeBloque(src, i);
    r.add('\n'.allMatches(src.substring(m.start, fin)).length + 1);
  }
  return r;
}

int _finDeBloque(String src, int desde) {
  var i = desde;
  var llaves = 0;
  do {
    if (src[i] == '{') llaves++;
    if (src[i] == '}') llaves--;
    i++;
  } while (i < src.length && llaves > 0);
  return i;
}

int _finDeExpresion(String src, int desde) {
  var i = desde;
  var nivel = 0;
  while (i < src.length) {
    final c = src[i];
    if ('([{'.contains(c)) nivel++;
    if (')]}'.contains(c)) nivel--;
    if (c == ';' && nivel == 0) return i + 1;
    i++;
  }
  return i;
}

/// Clases de nivel superior de [src] con el texto de su cuerpo.
List<(String, String)> _clasesConCuerpo(String src) {
  final r = <(String, String)>[];
  final cabecera = RegExp(
    r'^(?:(?:abstract|sealed|final|base|interface)\s+)*class\s+(\w+)[^{]*\{',
    multiLine: true,
  );
  for (final m in cabecera.allMatches(src)) {
    final fin = _finDeBloque(src, m.end - 1);
    r.add((m.group(1)!, src.substring(m.end, fin)));
  }
  return r;
}
