# Reglas de rama, tags y ajustes de GitHub (pasos en la web)

Estos ajustes requieren permiso de administrador del repositorio, que la automatización no tiene. El dueño los activa una vez en `https://github.com/Agrocom-SRL/AgroYa`. Hasta entonces, la fusión manual de las rutas críticas la hace cumplir solo `auto-merge.yml` (que un PR podría modificar); con el ruleset del punto 1 la hace cumplir también el servidor.

`.github/CODEOWNERS` nombra a la cuenta `@agrocom-developer`: tiene que tener permiso de escritura en `Agrocom-SRL/AgroYa`, o se cambia por un equipo de la organización (en `CODEOWNERS` y en el mismo PR). Si el repositorio es privado y la organización está en el plan Free, los rulesets y la revisión obligatoria de code owners no se aplican: hace falta el plan Team o un repositorio público.

## 1. Ruleset para `develop` y `master`

1. **Settings** > **Rules** > **Rulesets** > **New ruleset** > **New branch ruleset**.
2. **Ruleset name**: `ramas-integracion`. **Enforcement status**: `Active`.
3. **Bypass list**: `Repository admin`, con **For pull requests only**. Sirve para que el dueño fusione un PR propio que toca rutas críticas (nadie aprueba su propio PR); el auto-merge usa `GITHUB_TOKEN`, que no es admin y respeta todas las reglas.
4. **Target branches** > **Add target** > **Include by pattern**: `develop`, y de nuevo `master`.
5. En **Branch rules** marca:
   - **Restrict deletions**.
   - **Block force pushes**.
   - **Require a pull request before merging**, con **Required approvals** en `0` y **Require review from Code Owners** marcado. Un PR que no toca rutas de `.github/CODEOWNERS` se integra solo; uno que toca alguna (son exactamente las de `.github/rutas-criticas.txt`, ADR 0031) necesita al dueño.
   - **Require status checks to pass**: **Add checks** > `flutter-tests`. Los controles de seguridad (`seguridad / secretos`, `dependencias`, `pipeline`, `coherencia-adr`) no se marcan aparte: entran al agregador `flutter-tests`. `build-android` y `build-ios` son informativos, solo corren a mano y no se marcan.
6. **Create**.

Efecto: nadie puede borrar `develop`/`master`, reescribir su historia, empujarles commits directos ni integrar un PR con `flutter-tests` en rojo. Un PR que toca rutas críticas no se integra sin el dueño aunque alguien modifique `auto-merge.yml` en ese mismo PR.

## 2. Code owners y fusión manual

Cuando un PR toca una ruta crítica:

1. `auto-merge.yml` no lo fusiona: le pone la etiqueta `requiere-fusion-manual` y un comentario con los archivos.
2. El dueño lee el diff, espera `flutter-tests` en verde y fusiona con **Squash and merge** hacia `develop` o **Create a merge commit** hacia `master`. Si el autor es él mismo, usa el bypass de admin del punto 1.

## 3. Tags de versión

El tag `vX.Y.Z` lo crea `etiquetar.yml` con `GITHUB_TOKEN`, después de comprobar que la punta de `master` llegó por un PR y que la versión coincide con `pubspec.yaml` (ADR 0007).

1. **Settings** > **Rules** > **Rulesets** > **New ruleset** > **New tag ruleset**. **Ruleset name**: `tags-de-version`. **Enforcement status**: `Active`.
2. **Bypass list**: `Repository admin`.
3. **Target tags** > **Include by pattern**: `v*`.
4. Marca **Restrict updates**, **Restrict deletions** y **Block force pushes**. **Create**.

No marques **Restrict creations**: bloquearía a `etiquetar.yml`, que no es admin. Si prefieres que solo el dueño cree tags, márcalo y crea el tag a mano con `git tag -a vX.Y.Z -m "AgroYa vX.Y.Z (versionCode N)"` sobre la punta de `master`, con las mismas comprobaciones.

5. **Settings** > **General** > **Releases**: marca **Enable release immutability**.

## 4. Ajustes de Actions

**Settings** > **Actions** > **General**:

- **Fork pull request workflows from outside collaborators**: `Require approval for all outside collaborators`.
- **Workflow permissions**: `Read repository contents and packages permissions`. Cada workflow declara además sus permisos y cada job pide lo suyo.
- Marca **Allow GitHub Actions to create and approve pull requests**: `version.yml` abre el PR de versión con `GITHUB_TOKEN`. Ningún workflow aprueba PR.
- **Actions permissions**: `Allow ... select actions` con `actions/*` y `subosito/flutter-action` permitidos, y **Require actions to be pinned to a full-length commit SHA** marcado. Las herramientas (gitleaks, OSV-Scanner, actionlint) no son acciones: se descargan con checksum fijado.
- **Runners**: vacío. Ningún workflow usa runners propios y `verificar-pipeline` falla si alguno lo pide.

Un PR que abre `GITHUB_TOKEN` (el de `version.yml`) no dispara `ci.yml` ni `auto-merge.yml`: el dueño lo cierra y lo reabre.

## 5. Secretos de build en un environment

La clave de Google Maps de release y la firma de Android no viven en el repositorio (`docs/seguridad/claves-google-maps.md`, `docs/seguridad/firma-release.md`). Cuando un workflow las use:

1. **Settings** > **Environments** > **New environment** > `release`.
2. **Deployment branches and tags**: `Selected branches and tags` > agrega el patrón de tag `v*` (y `master` si el workflow corre por `workflow_dispatch` desde ahí).
3. **Required reviewers**: el dueño.
4. **Environment secrets**: `MAPS_API_KEY` (Android), los de firma de `firma-release.md` y, para iOS, la clave `MAPS_API_KEY_IOS`. Nunca como secretos del repositorio: así un workflow de PR no puede leerlos.

## 6. Escaneo y alertas

**Settings** > **Advanced Security** (o **Code security**): activa **Dependabot alerts**, **Dependabot security updates**, **Secret scanning** y **Push protection**. Activa **Private vulnerability reporting** para que funcione el reporte descrito en `SECURITY.md`.

En la consola de Google Cloud, cada clave de Google Maps queda restringida a su plataforma, a los identificadores `com.agrocom.agroya.cliente` y `com.agrocom.agroya.operador` (con la huella SHA-1 del certificado de firma en Android) y solo a «Maps SDK for Android» o «Maps SDK for iOS».

## Verificación

- `git push --force origin develop` es rechazado; un push directo a `develop` también.
- Un PR con `flutter-tests` en rojo no se integra.
- Un PR que toca `.github/` queda con la etiqueta `requiere-fusion-manual` y sin fusionar aunque `flutter-tests` esté en verde.
- Mover o borrar un tag `v*` es rechazado.
