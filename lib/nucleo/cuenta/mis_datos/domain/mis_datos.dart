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
