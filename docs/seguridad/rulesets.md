# Reglas de rama, tags y ajustes de GitHub (pasos en la web)

Estos ajustes requieren permiso de administrador del repositorio, que la automatización no tiene. El dueño los activa una vez en `https://github.com/Agrocom-SRL/AgroYa`. Sin el ruleset del punto 1, nada en el servidor impide un push directo ni un PR con la CI en rojo.

Las rutas críticas (ADR 0034) no se fusionan solas: `auto-merge.yml` comenta que requieren fusión manual y `.github/CODEOWNERS` las asigna al responsable. El resto de los PR con `flutter-tests` en verde se fusiona solo. El repositorio es público, así que los rulesets, los environments con revisores y CodeQL funcionan en el plan Free de la organización. Los environments, el ruleset de tags, las acciones permitidas y secret scanning los aplica `bin/configurar-entornos-release` (`configurar-tiendas.md` § 6).

## 1. Ruleset para `develop` y `master`

1. **Settings** > **Rules** > **Rulesets** > **New ruleset** > **New branch ruleset**.
2. **Ruleset name**: `ramas-integracion`. **Enforcement status**: `Active`.
3. **Bypass list**: `Repository admin`, con **For pull requests only**. El auto-merge usa `GITHUB_TOKEN`, que no es admin y respeta todas las reglas.
4. **Target branches** > **Add target** > **Include by pattern**: `develop`, y de nuevo `master`.
5. En **Branch rules** marca:
   - **Restrict deletions**.
   - **Block force pushes**.
   - **Require a pull request before merging**, con **Required approvals** en `0` y **Require review from Code Owners** marcado: un PR que toca una ruta de `.github/CODEOWNERS` necesita al responsable. Como nadie aprueba su propio PR, el responsable lo fusiona con el bypass de administrador («For pull requests only») después de revisar el diff; el auto-merge, que usa `GITHUB_TOKEN`, no puede.
   - **Require status checks to pass**: **Add checks** > `flutter-tests`. Los controles de seguridad (`seguridad / secretos`, `dependencias`, `pipeline`, `coherencia-adr`) no se marcan aparte: entran al agregador `flutter-tests`. `build-android` y `build-ios` son informativos, solo corren a mano y no se marcan.
6. **Create**.

Efecto: nadie puede borrar `develop`/`master`, reescribir su historia, empujarles commits directos ni integrar un PR con `flutter-tests` en rojo, y un PR de rutas críticas solo lo integra el responsable, aunque alguien cambie `auto-merge.yml` en el mismo PR.

## 2. Fusión manual de las rutas críticas

`auto-merge.yml` fusiona con squash hacia `develop` cuando `flutter-tests` queda en verde, salvo si el PR toca `.github/`, `bin/`, `android/`, `ios/`, `fastlane/`, `Gemfile*`, `config/`, `lib/nucleo/entorno/`, `.fvmrc`, `.ruby-version` o `.gitleaks.toml`: entonces comenta «Requiere fusión manual del responsable» y termina sin error. El responsable revisa el diff y fusiona (squash hacia `develop`). La lista está en `RUTAS_CRITICAS` de `auto-merge.yml` y en `.github/CODEOWNERS`; si cambia, cambian las dos.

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
- **Actions permissions**: `Allow ... select actions` con las acciones de GitHub (`actions/*`, `github/codeql-action`), `subosito/flutter-action` y `ruby/setup-ruby` permitidos, y **Require actions to be pinned to a full-length commit SHA** marcado. Las herramientas (gitleaks, OSV-Scanner, actionlint, Syft) no son acciones: se descargan con checksum fijado.
- **Runners**: vacío. Ningún workflow usa runners propios y `verificar-pipeline` falla si alguno lo pide.

Un PR que abre `GITHUB_TOKEN` (el de `version.yml`) no dispara `ci.yml` ni `auto-merge.yml`: el dueño lo cierra y lo reabre.

## 5. Environments de publicación

Los secretos de firma y publicación viven solo en los environments `tiendas` (release a las pistas de prueba) y `tiendas-produccion` (promoción en Play), con revisor obligatorio y despliegue solo desde tags `v*`. El revisor es el responsable, que también lanza el workflow: la autoaprobación está permitida a propósito porque el equipo es de una persona, y la aprobación es la segunda mirada humana sobre el código que escriben los agentes (ADR 0034). Pasos, lista exacta de secrets y rotación: [`configurar-tiendas.md`](configurar-tiendas.md). Nunca como secretos del repositorio: así un workflow de PR no puede leerlos.

## 6. Escaneo y alertas

**Settings** > **Advanced Security** (o **Code security**): activa **Dependabot alerts**, **Dependabot security updates**, **Secret scanning**, **Push protection** y **Code scanning** (lo alimenta `codeql.yml`; informativo hasta el 2026-12-23 y después bloqueante para severidad alta con una regla *Require code scanning results* en el ruleset de ramas, ADR 0034). Activa **Private vulnerability reporting** para que funcione el reporte descrito en `SECURITY.md`.

En la consola de Google Cloud, cada clave de Google Maps queda restringida a su plataforma, a los identificadores `com.agrocom.agroya.cliente` y `com.agrocom.agroya.operador` (con la huella SHA-1 del certificado de firma en Android) y solo a «Maps SDK for Android» o «Maps SDK for iOS».

## Verificación

- `git push --force origin develop` es rechazado; un push directo a `develop` también.
- Un PR con `flutter-tests` en rojo no se integra.
- Un PR que toca `.github/` con `flutter-tests` en verde no se fusiona solo: recibe el comentario de fusión manual.
- Un PR que no toca rutas críticas, en verde, se fusiona solo.
- `release.yml` lanzado desde una rama falla en su primer paso; lanzado desde un tag `v*` espera la aprobación de `tiendas`.
- Mover o borrar un tag `v*` es rechazado.
