import 'package:agroya/nucleo/auth/onboarding/contenido_onboarding.dart';
import 'package:agroya/nucleo/auth/presentation/portada_acceso_pantalla.dart';
import 'package:agroya/nucleo/cuenta/estado/presentation/contenido_estado_cuenta.dart';
import 'package:agroya/nucleo/auth/registro/contenido_registro.dart';
import 'package:agroya/nucleo/ui/componentes/encabezado_de_marca.dart';

/// El único punto de variación de cada app en los flujos compartidos
/// (ADR 0060, punto 2): los flujos de `nucleo` no preguntan por el flavor,
/// leen lo que su app declara con `context.read<ConfiguracionDeApp>()`.
///
/// Cada fase le suma lo que su flujo necesita: el rol de la app, las rutas
/// propias, los contenidos, los pasos extra del registro y los destinos de
/// navegación. Cada app pone sus valores en su `di/`.
class ConfiguracionDeApp {
  const ConfiguracionDeApp({
    required this.rol,
    required this.portada,
    required this.onboarding,
    required this.registro,
    this.estadoCuenta,
  });

  /// Qué app es: el distintivo de la marca y la lista de capacidades.
  final RolApp rol;

  /// La portada antes del ingreso (ADR 0047).
  final ContenidoPortadaAcceso portada;

  /// La presentación del primer uso (ADR 0060, fase 1b).
  final ContenidoOnboarding onboarding;

  /// A qué pantalla lleva cada requisito del estado de la cuenta y cómo se
  /// reenvía a revisión (ADR 0060, fase 2). Sin él, los requisitos se
  /// muestran sin acceso directo.
  final ContenidoEstadoCuenta? estadoCuenta;

  /// El registro y la entrada (ADR 0060, fase 1c): la foto, la etiqueta de
  /// la empresa y los pasos propios tras crear la cuenta.
  final ContenidoRegistro registro;
}
