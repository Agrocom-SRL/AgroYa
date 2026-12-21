import 'package:agroya/nucleo/auth/acceso/data/acceso_demo.dart';
import 'package:agroya/operador/acceso/domain/acceso_proveedor.dart';
import 'package:agroya/operador/cuenta/domain/cuenta_proveedor.dart';

/// Acceso demo del operador (ADR 0010): el común de las dos apps (ADR 0060,
/// fase 1b) con el operador ficticio de los datos demo y la sesión en
/// memoria. Se entra con cualquier celular y el código `000000`.
class AccesoDemoOperador
    extends AccesoDemo<SesionProveedor, SiguientePasoProveedor?> {
  AccesoDemoOperador({
    Duration latencia = const Duration(milliseconds: 700),
    bool onboardingVisto = false,
    bool sesionIniciada = false,
  }) : this._(
         _SesionEnMemoria(),
         latencia: latencia,
         onboardingVisto: onboardingVisto,
         sesionIniciada: sesionIniciada,
       );

  AccesoDemoOperador._(
    _SesionEnMemoria memoria, {
    super.latencia,
    super.onboardingVisto,
    super.sesionIniciada,
  }) : super(
         sesionBase: sesionDemo,
         sesionRegistrada: (datos) => SesionProveedor(
           nombre: '${datos.nombre.trim()} ${datos.apellido.trim()}',
           usuario: '',
           rol: 'proveedor',
         ),
         siguienteTrasRegistro: null,
         leerSesion: () => memoria.sesion,
         guardarSesion: (sesion) => memoria.sesion = sesion,
       );

  /// El operador ficticio de los datos demo.
  static const sesionDemo = SesionProveedor(
    nombre: 'Rubén Mamani Quispe',
    usuario: 'ruben.mamani',
    rol: 'proveedor',
  );
}

class _SesionEnMemoria {
  SesionProveedor? sesion;
}

/// Alta de drones del modo demo: no guarda nada.
class RegistroDronesDemo implements RegistroDronesRepositorio {
  var _ultimo = 0;

  @override
  Future<int> registrarDron(DatosDron datos) async => ++_ultimo;

  @override
  Future<void> subirFoto(int dronId, FotoDronLista foto) async {}
}
