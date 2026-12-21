import 'package:agroya/cliente/acceso/presentation/portada_cliente.dart';
import 'package:agroya/cliente/verificacion/presentation/requisitos_cuenta_cliente.dart';
import 'package:agroya/nucleo/auth/cuenta/domain/cuenta_seguridad.dart';
import 'package:agroya/nucleo/auth/onboarding/contenido_onboarding.dart';
import 'package:agroya/nucleo/auth/registro/contenido_registro.dart';
import 'package:agroya/nucleo/configuracion_de_app.dart';
import 'package:agroya/nucleo/ui/componentes/encabezado_de_marca.dart';
import 'package:agroya/nucleo/ui/imagenes_campo.dart';

/// La presentación del primer uso del cliente: publicar, negociar y pagar
/// lo acordado. La pantalla es la común (`OnboardingPantalla`, ADR 0060,
/// fase 1b).
final contenidoOnboardingCliente = ContenidoOnboarding(
  rol: RolApp.cliente,
  paginas: [
    PaginaOnboarding(
      titulo: (l10n) => l10n.accesoPortadaPublicaTitulo,
      detalle: (l10n) => l10n.accesoPortadaPublicaDetalle,
      foto: ImagenesCampo.dronPulverizandoVertical,
      fotoAncha: ImagenesCampo.dronPulverizando,
    ),
    PaginaOnboarding(
      titulo: (l10n) => l10n.accesoPortadaNegociaTitulo,
      detalle: (l10n) => l10n.accesoPortadaNegociaDetalle,
      foto: ImagenesCampo.dronAgrasT50,
      fotoAncha: ImagenesCampo.dronAgrasT50,
    ),
    PaginaOnboarding(
      titulo: (l10n) => l10n.accesoPortadaPagasTitulo,
      detalle: (l10n) => l10n.accesoPortadaPagasDetalle,
      foto: ImagenesCampo.equipoDron,
      fotoAncha: ImagenesCampo.equipoDron,
    ),
  ],
);

/// El registro del cliente (ADR 0060, fase 1c): sin pasos propios tras
/// crear la cuenta.
final contenidoRegistroCliente = ContenidoRegistro(
  app: AppCuenta.cliente,
  foto: ImagenesCampo.perfilCliente,
  etiquetaEmpresa: (l10n) => l10n.registroEmpresaCliente,
);

/// Lo que el cliente aporta a los flujos compartidos (ADR 0060, punto 2).
final configuracionCliente = ConfiguracionDeApp(
  rol: RolApp.cliente,
  portada: contenidoPortadaCliente,
  onboarding: contenidoOnboardingCliente,
  estadoCuenta: contenidoEstadoCuentaCliente,
  registro: contenidoRegistroCliente,
);
