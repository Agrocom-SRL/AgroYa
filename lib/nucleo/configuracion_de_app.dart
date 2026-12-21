/// El único punto de variación de cada app en los flujos compartidos
/// (ADR 0060, punto 2): los flujos de `nucleo` no preguntan por el flavor,
/// leen lo que su app declara con `context.read<ConfiguracionDeApp>()`.
///
/// Nace vacía (fase 0) y cada fase le suma lo que su flujo necesita: el rol
/// de la app, las rutas propias, los contenidos, los pasos extra del
/// registro y los destinos de navegación. Cada app pone sus valores en su
/// `di/`.
class ConfiguracionDeApp {
  const ConfiguracionDeApp();
}
