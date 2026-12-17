# Reglas de rama, tags y ajustes de GitHub (pasos en la web)

Estos ajustes requieren permiso de administrador del repositorio, que la automatización no tiene. El dueño los activa una vez en `https://github.com/Agrocom-SRL/AgroYa`. Los environments, el ruleset de tags, las acciones permitidas y secret scanning también los aplica `bin/configurar-entornos-release` (ADR 0034). Sin el ruleset del punto 1, nada en el servidor impide un push directo ni un PR con la CI en rojo.

No hay `.github/CODEOWNERS` ni revisión obligatoria de code owners: todo PR con `flutter-tests` en verde se fusiona solo (enmienda del ADR 0031). Si el repositorio es privado y la organización está en el plan Free, los rulesets no se aplican: hace falta el plan Team o un repositorio público.

## 1. Ruleset para `develop` y `master`

1. **Settings** > **Rules** > **Rulesets** > **New ruleset** > **New branch ruleset**.
2. **Ruleset name**: `ramas-integracion`. **Enforcement status**: `Active`.
3. **Bypass list**: `Repository admin`, con **For pull requests only**. El auto-merge usa `GITHUB_TOKEN`, que no es admin y respeta todas las reglas.
4. **Target branches** > **Add target** > **Include by pattern**: `develop`, y de nuevo `master`.
5. En **Branch rules** marca:
   - **Restrict deletions**.
   - **Block force pushes**.
   - **Require a pull request before merging**, con **Required approvals** en `0` y **Require review from Code Owners** desmarcado (no hay CODEOWNERS): ningún PR espera a una persona.
   - **Require status checks to pass**: **Add checks** > `flutter-tests`. Los controles de seguridad (`seguridad / secretos`, `dependencias`, `pipeline`, `coherencia-adr`) no se marcan aparte: entran al agregador `flutter-tests`. `build-android` y `build-ios` son informativos, solo corren a mano y no se marcan.
6. **Create**.

Efecto: nadie puede borrar `develop`/`master`, reescribir su historia, empujarles commits directos ni integrar un PR con `flutter-tests` en rojo. Riesgo aceptado: un PR que modifica `.github/` o `bin/` se integra solo con la CI en verde (ADR 0031).

## 2. Sin fusión manual

Ningún PR se retiene por ruta: `auto-merge.yml` fusiona con squash hacia `develop` cuando `flutter-tests` queda en verde. Un cambio sensible lo describe su cuerpo del PR.

## 3. Tags de versión

El tag `vX.Y.Z` lo crea un administrador a mano. `etiquetar.yml` solo comprueba que la punta de `master` llegó por un PR y que la versión coincide con `pubspec.yaml`, y muestra el comando exacto en el resumen del job (ADR 0007, enmienda 2026-12-10).

1. **Settings** > **Rules** > **Rulesets** > **New ruleset** > **New tag ruleset**. **Ruleset name**: `tags-de-version`. **Enforcement status**: `Active`.
2. **Bypass list**: solo `Repository admin`. GitHub rechaza `GitHub Actions` como excepción (422: la integración debe pertenecer al origen del ruleset u organización dueña).
3. **Target tags** > **Include by pattern**: `v*`.
4. Marca **Restrict creations**, **Restrict updates**, **Restrict deletions** y **Block force pushes**. **Create**.

*Restrict creations* deja crear tags `v*` solo a los administradores. `bin/configurar-entornos-release` lo aplica con el mismo bypass.

5. **Settings** > **General** > **Releases**: marca **Enable release immutability**.

## 4. Ajustes de Actions

**Settings** > **Actions** > **General**:

- **Fork pull request workflows from outside collaborators**: `Require approval for all outside collaborators`.
- **Workflow permissions**: `Read repository contents and packages permissions`. Cada workflow declara además sus permisos y cada job pide lo suyo.
- Marca **Allow GitHub Actions to create and approve pull requests**: `version.yml` abre el PR de versión con `GITHUB_TOKEN`. Ningún workflow aprueba PR.
- **Actions permissions**: `Allow ... select actions` con las acciones de GitHub (`actions/*`, `github/codeql-action`), y `ruby/setup-ruby` permitidos (Flutter se instala con la action local `.github/actions/instalar-flutter`), y **Require actions to be pinned to a full-length commit SHA** marcado. Las herramientas (gitleaks, OSV-Scanner, actionlint, Syft) no son acciones: se descargan con checksum fijado.
- **Runners**: vacío. Ningún workflow usa runners propios y `verificar-pipeline` falla si alguno lo pide.

Un PR que abre `GITHUB_TOKEN` (el de `version.yml`) no dispara `ci.yml` ni `auto-merge.yml`: el dueño lo cierra y lo reabre.

## 5. Environments de publicación

Los secretos de firma y publicación viven solo en los environments `tiendas` (release a las pistas internas: Play `internal` y TestFlight) y `tiendas-produccion` (promoción en Play), con revisor obligatorio y despliegue solo desde tags `v*`. Es la aprobación del **release**, no la del merge: los PR siguen fusionándose solos (ADR 0031). El revisor es el responsable, que también lanza el workflow: la autoaprobación está permitida a propósito porque el equipo es de una persona (ADR 0034). Los crea `bin/configurar-entornos-release`; pasos, lista de secrets y rotación en [`configurar-tiendas.md`](configurar-tiendas.md). Nunca como secretos del repositorio: así un workflow de PR no puede leerlos.

## 6. Escaneo y alertas

**Settings** > **Advanced Security** (o **Code security**): activa **Dependabot alerts**, **Dependabot security updates**, **Secret scanning**, **Push protection** y **Code scanning** (lo alimenta `codeql.yml`; informativo hasta el 2026-12-23 y después bloqueante para severidad alta, ADR 0034). Activa **Private vulnerability reporting** para que funcione el reporte descrito en `SECURITY.md`.

En la consola de Google Cloud, cada clave de Google Maps queda restringida a su plataforma, a los identificadores `com.agrocom.agroya.cliente` y `com.agrocom.agroya.operador` (con la huella SHA-1 del certificado de firma en Android) y solo a «Maps SDK for Android» o «Maps SDK for iOS».

## Verificación

- `git push --force origin develop` es rechazado; un push directo a `develop` también.
- Un PR con `flutter-tests` en rojo no se integra.
- Un PR que toca `.github/` con `flutter-tests` en verde se fusiona solo.
- Mover o borrar un tag `v*` es rechazado.
- `release.yml` lanzado desde una rama falla en su primer paso; lanzado desde un tag `v*` espera la aprobación del environment `tiendas`.
