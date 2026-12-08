# Política de seguridad

## Versiones con soporte

Se mantiene la última versión publicada desde `master`. Las correcciones de
seguridad se integran en `develop` y se liberan en la siguiente versión.

## Cómo reportar una vulnerabilidad

No abras un issue público. Usa el reporte privado de GitHub:
**Security → Report a vulnerability** en este repositorio. Incluye:

- Descripción e impacto.
- Pasos para reproducir (flavor, versión, dispositivo).
- Si afecta datos personales o la sesión, indícalo.

Se responde en un plazo de 5 días hábiles y se informa la fecha estimada de
corrección.

## Alcance

La app móvil AgroYa (flavors cliente y operador): almacenamiento local,
sesión, verificación de identidad, permisos y configuración de compilación.
La API y el panel web se reportan en `agroya-web`.

## Controles vigentes

El detalle, con la evidencia de cada uno y lo que falta, está en
[`docs/seguridad/auditoria-devsecops.md`](docs/seguridad/auditoria-devsecops.md).

- Sin secretos en el repositorio: la firma de release y las claves de
  Google Maps vienen de archivos locales fuera de git o de variables de
  entorno (`docs/seguridad/firma-release.md`,
  `docs/seguridad/claves-google-maps.md`). gitleaks bloquea cada PR.
- Tráfico en claro prohibido en profile y release (Android
  `network_security_config`, iOS ATS); `http` solo en debug.
- Token y sesión solo en almacenamiento seguro (Keychain/Keystore).
- Sin copias de respaldo del almacenamiento de la app.
- CI con permisos mínimos, acciones fijadas por hash, herramientas con
  checksum, OSV-Scanner bloqueante sobre `pubspec.lock` y Dependabot
  (ADR 0031).
- Todo PR con `flutter-tests` en verde se fusiona solo; los controles de la CI y el ruleset
  de ramas son la barrera (ADR 0031, `docs/seguridad/rulesets.md`).
