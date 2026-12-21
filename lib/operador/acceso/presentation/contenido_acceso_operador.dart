import 'package:agroya/nucleo/auth/cuenta/domain/cuenta_seguridad.dart';
import 'package:agroya/nucleo/auth/onboarding/contenido_onboarding.dart';
import 'package:agroya/nucleo/auth/registro/contenido_registro.dart';
import 'package:agroya/nucleo/configuracion_de_app.dart';
import 'package:agroya/nucleo/ui/componentes/encabezado_de_marca.dart';
import 'package:agroya/nucleo/ui/imagenes_campo.dart';
import 'package:agroya/operador/acceso/presentation/alta_dron_pasos.dart';
import 'package:agroya/operador/acceso/presentation/portada_operador_pantalla.dart';
import 'package:agroya/operador/cuenta/presentation/requisitos_cuenta_operador.dart';

/// La presentación del primer uso del operador (ADR 0060, fase 1b): qué
/// solicitudes recibe, cómo ofrece su precio y cómo cobra. La pantalla es la
/// común (`OnboardingPantalla`).
final contenidoOnboardingOperador = ContenidoOnboarding(
  rol: RolApp.operador,
  paginas: [
    PaginaOnboarding(
      titulo: (l10n) => l10n.accesoPortadaOperadorRecibeTitulo,
      detalle: (l10n) => l10n.accesoPortadaOperadorRecibeDetalle,
      foto: ImagenesCampo.mandoRc,
      fotoAncha: ImagenesCampo.mandoRc,
    ),
    PaginaOnboarding(
      titulo: (l10n) => l10n.accesoPortadaOperadorOfreceTitulo,
      detalle: (l10n) => l10n.accesoPortadaOperadorOfreceDetalle,
      foto: ImagenesCampo.operadorCargandoDron,
      fotoAncha: ImagenesCampo.operadorCargandoDron,
    ),
    PaginaOnboarding(
      titulo: (l10n) => l10n.accesoPortadaOperadorCobraTitulo,
      detalle: (l10n) => l10n.accesoPortadaOperadorCobraDetalle,
      foto: ImagenesCampo.dronPreparacion,
      fotoAncha: ImagenesCampo.dronPreparacion,
    ),
  ],
);

/// El registro del operador (ADR 0060, fase 1c): tras crear la cuenta,
/// sus pasos propios del dron y sus fotos ([AltaDronPasos]).
final contenidoRegistroOperador = ContenidoRegistro(
  app: AppCuenta.proveedor,
  foto: ImagenesCampo.portadaOperador,
  etiquetaEmpresa: (l10n) => l10n.registroEmpresaOperador,
  pasosTrasCrearCuenta: (context, alTerminar) =>
      AltaDronPasos(alTerminar: alTerminar),
);

/// Lo que el operador aporta a los flujos compartidos (ADR 0060, punto 2).
final configuracionOperador = ConfiguracionDeApp(
  rol: RolApp.operador,
  portada: contenidoPortadaOperador,
  onboarding: contenidoOnboardingOperador,
  estadoCuenta: contenidoEstadoCuentaOperador,
  registro: contenidoRegistroOperador,
);
