/// Qué representa un dato: la página elige su ícono y, si se puede tocar,
/// adónde lleva (el bloque de edición o el cambio de correo).
enum ClaseDato {
  nombre,
  documento,
  celular,
  correo,
  tipo,
  empresa,
  documentoFiscal,
}

/// Un dato de la cuenta que la página «Mis datos» muestra en solo lectura.
/// [valor] nulo o vacío se pinta «Sin registrar».
class DatoCuenta {
  const DatoCuenta({required this.etiqueta, required this.clase, this.valor});

  final String etiqueta;
  final ClaseDato clase;
  final String? valor;

  bool get sinRegistrar => (valor ?? '').trim().isEmpty;
}

/// Un grupo con título («Identidad», «Contacto», «Operador»…).
class GrupoDatosCuenta {
  const GrupoDatosCuenta({required this.titulo, required this.datos});

  final String titulo;
  final List<DatoCuenta> datos;
}

/// Lo que el servidor entrega de la persona, ya agrupado. La app solo lo
/// muestra: nunca incluye selfie ni documento escaneado. El estado de la
/// cuenta no va aquí: se ve en el perfil (ADR 0056).
class MisDatos {
  const MisDatos({required this.grupos, this.empresa});

  final List<GrupoDatosCuenta> grupos;

  /// La empresa de referencia opcional (ADR 0096): `null` si el servidor no
  /// la informa (servidor anterior) o la cuenta no tiene una propia.
  final EmpresaMisDatos? empresa;
}

/// La empresa de referencia que la persona declaró al registrarse y que
/// edita desde «Mis datos» (`PATCH /api/cuenta/mis-datos`). La etiqueta la
/// pone la página según la app.
class EmpresaMisDatos {
  const EmpresaMisDatos({this.valor, this.editable = false, this.motivo});

  final String? valor;
  final bool editable;

  /// Por qué no se edita, listo para mostrar (lo da el servidor).
  final String? motivo;
}

/// Largo máximo de la empresa, igual que en el registro y el servidor.
const int largoMaximoEmpresaMisDatos = 150;

/// Textos fijos de «Mis datos» que las dos apps repiten.
abstract final class TextosMisDatos {
  static const grupoIdentidad = 'Identidad';
  static const grupoContacto = 'Contacto';
  static const grupoCliente = 'Cliente';
  static const grupoOperador = 'Operador';
  static const nombreCompleto = 'Nombre completo';
  static const cedula = 'Cédula de identidad';
  static const celular = 'Celular';
  static const correo = 'Correo electrónico';
  static const tipo = 'Tipo';
  static const empresa = 'Empresa';
  static const empresaTipo = 'Empresa';
  static const personaTipo = 'Persona';
  static const documentoFiscal = 'Documento fiscal';
  static const tipoProveedor = 'Tipo de proveedor';
  static const proveedorPropio = 'Operador';
  static const proveedorIndependiente = 'Operador independiente';
  static const proveedorTercero = 'Empresa o dueño de drones';

  /// Etiqueta de la fila del documento según su tipo.
  static String tipoDocumento(Object? tipo) => switch (tipo) {
    'pasaporte' => 'Pasaporte',
    'licencia_conducir' => 'Licencia de conducir',
    _ => cedula,
  };
}
