/// Un dato de la cuenta que la página «Mis datos» muestra en solo lectura.
///
/// [valor] nulo o vacío se pinta «Sin registrar». [bloqueado] pinta el
/// candado y [nota] dice por qué no se edita o cómo se cambia.
class DatoCuenta {
  const DatoCuenta({
    required this.etiqueta,
    this.valor,
    this.bloqueado = false,
    this.nota,
  });

  final String etiqueta;
  final String? valor;
  final bool bloqueado;
  final String? nota;

  bool get sinRegistrar => (valor ?? '').trim().isEmpty;
}

/// Un grupo con título («Identidad», «Contacto», «Cuenta»…).
class GrupoDatosCuenta {
  const GrupoDatosCuenta({required this.titulo, required this.datos});

  final String titulo;
  final List<DatoCuenta> datos;
}

/// Lo que el servidor entrega de la persona y su cuenta, ya agrupado. La app
/// solo lo muestra: nunca incluye selfie ni documento escaneado.
class MisDatos {
  const MisDatos({required this.grupos});

  final List<GrupoDatosCuenta> grupos;
}

/// Textos fijos de «Mis datos» que las dos apps repiten.
abstract final class TextosMisDatos {
  static const notaAdministrador =
      'Lo valida un administrador. Para corregirlo, escríbenos desde Ayuda y '
      'soporte.';
  static const notaTelefono =
      'Se cambia con «Cambiar teléfono» en Mi cuenta, con un código a tu '
      'correo de respaldo.';

  static const grupoIdentidad = 'Identidad';
  static const grupoContacto = 'Contacto';
  static const grupoCuenta = 'Cuenta';
  static const grupoCliente = 'Cliente';
  static const grupoOperador = 'Operador';
  static const nombre = 'Nombre';
  static const nombres = 'Nombres';
  static const apellidos = 'Apellidos';
  static const telefono = 'Teléfono';
  static const correoRespaldo = 'Correo de respaldo';
  static const usuario = 'Usuario';
  static const estado = 'Estado';
  static const motivo = 'Motivo';
  static const verificada = 'Verificada';
  static const verificadaPorLaOficina = 'Verificada por la oficina';
  static const teFalta = 'Te falta';
  static const registradaEl = 'Registrada el';
  static const aprobadaEl = 'Aprobada el';
  static const tipo = 'Tipo';
  static const empresa = 'Empresa';
  static const empresaTipo = 'Empresa';
  static const personaTipo = 'Persona';
  static const documentoFiscal = 'Documento fiscal';
  static const rol = 'Rol';
  static const rolTitular = 'Titular';
  static const rolOperador = 'Operador de empresa';
  static const tipoProveedor = 'Tipo de proveedor';
  static const proveedorPropio = 'Operador de Agrocom';
  static const proveedorIndependiente = 'Operador independiente';
  static const proveedorTercero = 'Empresa o dueño de drones';

  /// Etiqueta de la fila del documento según su tipo.
  static String tipoDocumento(Object? tipo) => switch (tipo) {
    'ci' => 'Cédula de identidad',
    'pasaporte' => 'Pasaporte',
    'licencia_conducir' => 'Licencia de conducir',
    _ => 'Documento de identidad',
  };

  /// Un documento que falta (`documentos_faltantes`) en palabras de la persona.
  static String documentoFaltante(Object? clave) => switch (clave) {
    'selfie' => 'selfie',
    'documento_identidad' => 'documento de identidad',
    _ => '$clave'.replaceAll('_', ' '),
  };

  /// Estado de aprobación (`estado` del servidor) en palabras de la persona.
  static String estadoCuenta(Object? estado) => switch (estado) {
    'aprobado' => 'Aprobada: ya puedes operar',
    'pendiente' => 'En revisión: un administrador revisa tu cuenta',
    'rechazado' => 'Rechazada: corrige lo que se te pidió y vuelve a enviar',
    'suspendido' => 'Suspendida por un administrador',
    'baja' => 'Dada de baja',
    _ => 'Sin información',
  };
}
