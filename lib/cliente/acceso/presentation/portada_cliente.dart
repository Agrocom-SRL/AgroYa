import '../../../nucleo/auth/presentation/portada_acceso_pantalla.dart';
import '../../../nucleo/ui/componentes/encabezado_de_marca.dart';
import '../../../nucleo/ui/imagenes_campo.dart';

/// Lo propio de la portada del cliente: la foto del productor en su cultivo,
/// su lema y «Soy cliente y quiero registrarme». La pantalla es la compartida
/// ([PortadaAccesoPantalla], ADR 0047).
final contenidoPortadaCliente = ContenidoPortadaAcceso(
  rol: RolApp.cliente,
  imagen: ImagenesCampo.perfilCliente,
  imagenAncha: ImagenesCampo.perfilCliente,
  lema: (l10n) => l10n.portadaClienteLema,
  registrarse: (l10n) => l10n.portadaClienteRegistrarse,
);
