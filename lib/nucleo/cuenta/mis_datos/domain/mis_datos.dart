/// Qué representa un dato: la página elige su ícono y, si se puede tocar,
/// adónde lleva (el bloque de edición o el cambio de correo).
enum ClaseDato { nombre, documento, celular, correo }

/// Un dato de la cuenta que la página «Mis datos» muestra en solo lectura.
/// [valor] nulo o vacío se pinta «Sin registrar».
class DatoCuenta {
  const DatoCuenta({required this.etiqueta, required this.clase, this.valor});

  final String etiqueta;
  final ClaseDato clase;
  final String? valor;

  bool get sinRegistrar => (valor ?? '').trim().isEmpty;
}

/// Un grupo con título («Identidad», «Contacto»).
class GrupoDatosCuenta {
  const GrupoDatosCuenta({required this.titulo, required this.datos});

  final String titulo;
  final List<DatoCuenta> datos;
}

/// Lo que el servidor entrega de la persona, ya agrupado. La app solo lo
/// muestra: nunca incluye selfie ni documento escaneado. El estado de la
/// cuenta no va aquí: se ve en el perfil (ADR 0056).
class MisDatos {
  const MisDatos({required this.grupos});

  final List<GrupoDatosCuenta> grupos;
}

/// Textos fijos de «Mis datos» que las dos apps repiten.
abstract final class TextosMisDatos {
  static const grupoIdentidad = 'Identidad';
  static const grupoContacto = 'Contacto';
  static const nombreCompleto = 'Nombre completo';
  static const cedula = 'Cédula de identidad';
  static const celular = 'Celular';
  static const correo = 'Correo electrónico';

  /// Etiqueta de la fila del documento según su tipo.
  static String tipoDocumento(Object? tipo) => switch (tipo) {
    'pasaporte' => 'Pasaporte',
    'licencia_conducir' => 'Licencia de conducir',
    _ => cedula,
  };
}
