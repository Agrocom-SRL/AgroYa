import 'package:agroya/nucleo/auth/presentation/portada_acceso_pantalla.dart';
import 'package:agroya/nucleo/ui/componentes/encabezado_de_marca.dart';
import 'package:agroya/nucleo/ui/imagenes_campo.dart';

/// Lo propio de la portada del operador: la foto de un dron fumigando, su
/// lema y «Soy operador y quiero registrarme». La pantalla es la compartida
/// ([PortadaAccesoPantalla], ADR 0047).
final contenidoPortadaOperador = ContenidoPortadaAcceso(
  rol: RolApp.operador,
  imagen: ImagenesCampo.portadaOperador,
  imagenAncha: ImagenesCampo.portadaOperadorAncha,
  lema: (l10n) => l10n.portadaOperadorLema,
  registrarse: (l10n) => l10n.proveedorAccesoSoyOperadorQuieroRegistrarme,
);
