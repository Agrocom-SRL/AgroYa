import 'package:agroya/nucleo/auth/acceso/domain/acceso_repositorio.dart';
import 'package:agroya/nucleo/legal/domain/legal.dart';

/// Pasos del registro y la entrada por el contacto verificado (ADR 0045),
/// comunes a las dos apps (ADR 0060, fase 1c).
enum PasoRegistro { nombre, celular, codigo, creando, listo }

/// Por qué el registro no avanza. Son tipos, no textos: la pantalla los
/// traduce con l10n.
enum FallaRegistro {
  /// El servidor pide verificar el celular de nuevo.
  tokenInvalido,

  /// Sin red; lo escrito se conserva.
  sinConexion,

  /// `429`; ver [RegistroEstado.esperaSegundos].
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

  /// Entrada: el contacto tiene cuenta, pero de la otra app.
  cuentaAjena,
}

/// Estado inmutable del registro. No lleva textos, token ni código. No
/// define `toString`, así que no expone nombre ni teléfono. [S] es la sesión
/// de la app.
class RegistroEstado<S extends SesionDeAcceso> {
  const RegistroEstado({
    this.paso = PasoRegistro.nombre,
    this.nombre = '',
    this.apellido = '',
    this.telefono = '',
    this.otroContacto = '',
    this.cedula = '',
    this.empresa = '',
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
    this.cuentaCreada = false,
  });

  final PasoRegistro paso;
  final String nombre;
  final String apellido;

  /// Ya normalizado; la app no lo valida.
  final String telefono;

  /// El otro contacto opcional, ya normalizado (`''` si no se escribió): el
  /// correo si [telefono] es un celular, o el celular si es un correo.
  final String otroContacto;

  /// Cédula de identidad escrita en el registro (obligatoria, ADR 0056).
  final String cedula;

  /// Empresa o razón social de referencia, opcional (`''` si no se escribió).
  final String empresa;

  final bool mayorDeEdad;
  final bool aceptaTerminos;
  final bool aceptaPrivacidad;

  /// Versiones legales vigentes que la persona ve y acepta.
  final VersionesLegales? vigentes;

  final bool enviando;
  final FallaRegistro? falla;
  final int? esperaSegundos;

  /// `409 cuenta_ya_registrada`: la pantalla ofrece «Iniciar sesión».
  final bool yaTieneCuenta;

  /// Entrada por celular: el número verificado no tiene cuenta y se sigue al
  /// registro con el mismo token (no se vuelve a pedir el celular).
  final bool sinCuenta;

  /// Solo en [PasoRegistro.listo].
  final S? sesion;

  /// La sesión de [sesion] es de una cuenta recién creada (no de una entrada
  /// a una cuenta que ya existía): la app puede sumar sus pasos propios.
  final bool cuentaCreada;

  bool get aceptado => mayorDeEdad && aceptaTerminos && aceptaPrivacidad;

  RegistroEstado<S> copiarCon({
    PasoRegistro? paso,
    String? nombre,
    String? apellido,
    String? telefono,
    String? otroContacto,
    String? cedula,
    String? empresa,
    bool? mayorDeEdad,
    bool? aceptaTerminos,
    bool? aceptaPrivacidad,
    VersionesLegales? vigentes,
    bool? enviando,
    FallaRegistro? falla,
    bool quitarFalla = false,
    int? esperaSegundos,
    bool? yaTieneCuenta,
    bool? sinCuenta,
    S? sesion,
    bool? cuentaCreada,
  }) => RegistroEstado<S>(
    paso: paso ?? this.paso,
    nombre: nombre ?? this.nombre,
    apellido: apellido ?? this.apellido,
    telefono: telefono ?? this.telefono,
    otroContacto: otroContacto ?? this.otroContacto,
    cedula: cedula ?? this.cedula,
    empresa: empresa ?? this.empresa,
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
    cuentaCreada: cuentaCreada ?? this.cuentaCreada,
  );
}
