import 'package:agroya/cliente/acceso/domain/acceso_repositorio.dart';
import 'package:agroya/cliente/demo/almacen_demo_cliente.dart';
import 'package:agroya/nucleo/auth/acceso/data/acceso_demo.dart';
import 'package:agroya/nucleo/marketplace/demo/datos_demo.dart';

/// Acceso demo del cliente (ADR 0010): el común de las dos apps (ADR 0060,
/// fase 1b) con el cliente ficticio de los datos demo y la sesión guardada
/// en su almacén.
class AccesoDemoCliente
    extends AccesoDemo<SesionCliente, List<PasoPendienteRegistro>> {
  AccesoDemoCliente(
    AlmacenDemoCliente almacen, {
    super.latencia,
    super.onboardingVisto,
    super.sesionIniciada,
  }) : super(
         sesionBase: sesionDemo,
         sesionRegistrada: (datos) => SesionCliente(
           nombre: '${datos.nombre.trim()} ${datos.apellido.trim()}',
           usuario: '',
           telefono: sesionDemo.telefono,
         ),
         siguienteTrasRegistro: const [
           PasoPendienteRegistro.documento,
           PasoPendienteRegistro.correo,
         ],
         leerSesion: () => almacen.sesion,
         guardarSesion: (sesion) => almacen.sesion = sesion,
       );

  /// El cliente ficticio de los datos demo.
  static const sesionDemo = SesionCliente(
    nombre: DatosDemo.clienteNombre,
    empresa: DatosDemo.clienteEmpresa,
    usuario: 'hugo.antelo',
    telefono: '+591 7712 3456',
  );
}
