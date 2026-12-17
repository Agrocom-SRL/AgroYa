import '../../../nucleo/legal/domain/legal.dart';
import '../domain/acceso_repositorio.dart';

/// Pasos del registro del cliente por celular (ADR 0045).
enum PasoRegistroCelular { nombre, celular, codigo, creando, listo }

/// Por qué el registro no avanza. Son tipos, no textos: la pantalla los
/// traduce con l10n.
enum FallaRegistroCelular {
  /// El servidor pide verificar el celular de nuevo.
  tokenInvalido,

  /// Sin red; lo escrito se conserva.
  sinConexion,

  /// `429`; ver [RegistroCelularEstado.esperaSegundos].
  demasiadosIntentos,

  /// El acceso por celular está apagado.
  noDisponible,

  /// Respuesta inesperada.
  desconocida,

  /// Los términos cambiaron: hay que aceptar las versiones nuevas.
  versionLegalDesactualizada,

  /// No se pudieron leer las versiones legales vigentes.
  versionesNoDisponibles,

  /// Faltan casillas por marcar para crear la cuenta.
  aceptacionIncompleta,

  /// Entrada: `403 cuenta_deshabilitada`.
  cuentaDeshabilitada,

  /// Entrada: `409 telefono_en_conflicto`; lo resuelve soporte.
  telefonoEnConflicto,

  /// Entrada: el número tiene cuenta, pero no de cliente.
  cuentaAjena,
}

/// Estado inmutable del registro. No lleva textos, token ni código. No
/// define `toString`, así que no expone nombre ni teléfono.
class RegistroCelularEstado {
  const RegistroCelularEstado({
    this.paso = PasoRegistroCelular.nombre,
    this.nombre = '',
    this.apellido = '',
    this.telefono = '',
    this.otroContacto = '',
    this.cedula = '',
    this.mayorDeEdad = false,
    this.aceptaTerminos = false,
    this.aceptaPrivacidad = false,
    this.vigentes,
    this.enviando = false,
    this.falla,
    this.esperaSegundos,
    this.yaTieneCuenta = false,
    this.sinCuenta = false,
    this.sesion,
    this.falta = const [],
  });

  final PasoRegistroCelular paso;
  final String nombre;
  final String apellido;

  /// Ya normalizado; la app no lo valida.
  final String telefono;

  /// El otro contacto opcional, ya normalizado (`''` si no se escribió): el
  /// correo si [telefono] es un celular, o el celular si es un correo.
  final String otroContacto;

  /// Cédula de identidad escrita en el registro (obligatoria, ADR 0056).
  final String cedula;

  final bool mayorDeEdad;
  final bool aceptaTerminos;
  final bool aceptaPrivacidad;

  /// Versiones legales vigentes que la persona ve y acepta.
  final VersionesLegales? vigentes;

  final bool enviando;
  final FallaRegistroCelular? falla;
  final int? esperaSegundos;

  /// `409 cuenta_ya_registrada`: la pantalla ofrece «Iniciar sesión».
  final bool yaTieneCuenta;

  /// Entrada por celular: el número verificado no tiene cuenta y se sigue al
  /// registro con el mismo token (no se vuelve a pedir el celular).
  final bool sinCuenta;

  /// Solo en [PasoRegistroCelular.listo].
  final SesionCliente? sesion;
  final List<PasoPendienteRegistro> falta;

  bool get aceptado => mayorDeEdad && aceptaTerminos && aceptaPrivacidad;

  RegistroCelularEstado copiarCon({
    PasoRegistroCelular? paso,
    String? nombre,
    String? apellido,
    String? telefono,
    String? otroContacto,
    String? cedula,
    bool? mayorDeEdad,
    bool? aceptaTerminos,
    bool? aceptaPrivacidad,
    VersionesLegales? vigentes,
    bool? enviando,
    FallaRegistroCelular? falla,
    bool quitarFalla = false,
    int? esperaSegundos,
    bool? yaTieneCuenta,
    bool? sinCuenta,
    SesionCliente? sesion,
    List<PasoPendienteRegistro>? falta,
  }) => RegistroCelularEstado(
    paso: paso ?? this.paso,
    nombre: nombre ?? this.nombre,
    apellido: apellido ?? this.apellido,
    telefono: telefono ?? this.telefono,
    otroContacto: otroContacto ?? this.otroContacto,
    cedula: cedula ?? this.cedula,
    mayorDeEdad: mayorDeEdad ?? this.mayorDeEdad,
    aceptaTerminos: aceptaTerminos ?? this.aceptaTerminos,
    aceptaPrivacidad: aceptaPrivacidad ?? this.aceptaPrivacidad,
    vigentes: vigentes ?? this.vigentes,
    enviando: enviando ?? this.enviando,
    falla: quitarFalla ? null : (falla ?? this.falla),
    esperaSegundos: quitarFalla
        ? null
        : (esperaSegundos ?? this.esperaSegundos),
    yaTieneCuenta: yaTieneCuenta ?? this.yaTieneCuenta,
    sinCuenta: sinCuenta ?? this.sinCuenta,
    sesion: sesion ?? this.sesion,
    falta: falta ?? this.falta,
  );
}
