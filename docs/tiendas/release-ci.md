# Release en CI: cómo se compila y qué impide uno no autorizado

Resumen del pipeline de las dos apps (`cliente` y `operador`). La decisión está en el [ADR 0034](../decisiones/0034-publicacion-en-tiendas.md); cómo crear credenciales, environments y rotarlas, en [`configurar-tiendas.md`](../seguridad/configurar-tiendas.md). Las citas `archivo:línea` son sobre `develop` al 2026-12-10.

## 1. Cómo se compila

**`release.yml`** (`.github/workflows/release.yml`)

- Disparo: solo `workflow_dispatch` (`:22-39`), con `plataforma` (`ambas|android|ios`), `flavor` (`ambos|cliente|operador`) y `destino` (`interna` sube a la pista `internal` de Play y a TestFlight interno en iOS; `compilar` firma y atesta sin subir). Se lanza a mano **sobre un tag `vX.Y.Z`** (lo crea un administrador a mano sobre `master`; `etiquetar.yml` valida y muestra el comando, ADR 0007). No hay disparo por push de tag.
- `preparar` (`:60`, sin environment ni secrets): valida el tag contra `pubspec.yaml` (`validar-version-tag`), exige que el commit del tag sea el merge de un PR a `master` cuya cabecera tenga `flutter-tests` en verde (`:101-127`) y arma la matriz por flavor (`:129-148`).
- `sbom` (`:152`): SBOM CycloneDX con Syft 1.57.2, binario con SHA-256 verificado (`:177-198`).
- `android` (`:207`, matriz por flavor, environment `tiendas`): arma la config de producción (`:259-271`), decodifica el keystore a `$RUNNER_TEMP` con permisos 600 (`:276-285`) y compila `flutter build appbundle --release --flavor <f> --obfuscate --split-debug-info` (`:303-306`). Falla si el AAB no tiene certificado (`:309-312`). Después SHA256SUMS, attestation (`:327`), subida a `internal` con fastlane (`:332-345`) y limpieza `if: always()` (`:364`).
- `ios` (`:370`, matriz, environment `tiendas`): llavero temporal con el `.p12` (`:434`), perfil App Store comprobado (`:468-500`), `flutter build ipa --release --obfuscate --split-debug-info` con firma manual (`:542-556`), verificación `codesign --verify --strict --deep` y `aps-environment=production` del IPA (`:558-564`), SHA256SUMS, attestation (`:579`), subida a TestFlight (`:584-599`) y limpieza (`:615`).
- `github-release` (`:631`): crea el GitHub Release del tag en borrador y lo publica con **solo** los `SHA256SUMS-*` y el SBOM. Los AAB e IPA firmados nunca se suben como artifact ni al release; como artifact solo quedan sumas, SBOM y símbolos de Dart (retención corta).
- Procedencia: `actions/attest-build-provenance` (SLSA nivel 2, Sigstore, OIDC) sobre cada AAB e IPA. Cómo verificarla: [`configurar-tiendas.md`](../seguridad/configurar-tiendas.md#7-verificar-la-procedencia).
- Ofuscación: Dart con `--obfuscate`; R8 lo activa el plugin de Flutter en release y el workflow nunca pasa `--no-shrink` (lo exige `.github/afirmaciones-adr.tsv`). No hay Crashlytics.
- Config de producción: `.github/scripts/generar-config-produccion` escribe el `--dart-define-from-file` en `$RUNNER_TEMP` (permisos 600) desde los secrets y falla si `API_BASE_URL` no es `https://` (`:46-49`), si `REVERB_SCHEME` no es `wss` (`:50`), si falta algún campo (`:40-44`) o si `MODO_DEMO`/`SESION_DEMO` vienen activos (`:54-59`). El archivo nunca define esas claves, así que `lib/nucleo/entorno/modo_demo.dart:7` queda en `false`.

**`promover-produccion.yml`**: solo Google Play y solo `workflow_dispatch` sobre un tag. `promover` pasa el `versionCode` del tag de `internal` a `production` con `userFraction` 0 < f < 1 (por defecto 0.1); `ampliar` cambia la fracción de un release ya en producción (hasta 1). Se valida en `:79-86` y en `fastlane/Fastfile:35-44`, y el lane usa `track_promote_release_status: "inProgress"`. Corre en el environment `tiendas-produccion` (`:98`). Nunca publica al 100 % de golpe. El paso de TestFlight a la tienda de Apple es manual en App Store Connect: el pipeline solo llega a TestFlight.

## 2. Medidas contra un release no autorizado

| Medida | Qué hace en el código | Dónde |
|---|---|---|
| Solo a mano | `workflow_dispatch` único; `verificar-pipeline` lo exige en CI | `release.yml:22`, `promover-produccion.yml:14`, `verificar-pipeline:44-48` |
| Solo sobre un tag `v*` | El primer paso de **cada** job rechaza cualquier otra ref, antes de tocar secretos; luego la versión debe coincidir con `pubspec.yaml` | `release.yml:76-83,161-175,223-237`; `promover-produccion.yml:54-69,104-118` |
| Código probado = código compilado | El commit del tag debe ser el merge (segundo padre = cabecera) de un PR a `master` con `flutter-tests` en verde | `release.yml:101-127` |
| Aprobación humana del release | Los jobs con secretos corren en `environment: tiendas` (build y subida a la pista interna) o `tiendas-produccion` (promoción), con revisor obligatorio y despliegue solo desde tags `v*` | `release.yml:213,376`; `promover-produccion.yml:98`; `bin/configurar-entornos-release:66-87` |
| Secretos solo en environments | Ningún secret a nivel de repositorio: un workflow de PR no puede leerlos | `configurar-tiendas.md` §5; `rulesets.md:53` |
| Cuentas de servicio de Play separadas | `play-subir-interna` (solo pistas internas) en `tiendas`; `play-publicar-produccion` en `tiendas-produccion`. Las dos del proyecto `agroya-b37c8`, sin roles en Google Cloud y con permiso en Play Console solo en las dos apps | `configurar-tiendas.md` §2 |
| Tags `v*` inmutables | Ruleset `tags-de-version`: restringe creation, update, deletion y force-push; solo los administradores pueden crear tags `v*` (GitHub no admite a GitHub Actions como excepción). Se aplica con el script (`--aplicar`, con confirmación del dueño) | `bin/configurar-entornos-release:98-113` |
| Acciones fijadas | Solo acciones de GitHub y `ruby/setup-ruby` (Flutter se instala con la action local `.github/actions/instalar-flutter`), con `sha_pinning_required` | `bin/configurar-entornos-release:115-119` |
| Sin binarios fuera de las tiendas | Ningún upload de AAB/IPA/APK; `retention-days` en cada artifact | `verificar-pipeline:65-73` |
| Sin credenciales persistidas | `persist-credentials: false` en cada checkout; `contents: read` por defecto; `id-token` y `attestations` solo en `android`/`ios` | `release.yml:41-42,214-217`; `verificar-pipeline:59-63` |
| Config de producción segura | HTTPS, `wss`, sin modo demo | `generar-config-produccion:46-59` |
| Firma verificada | AAB con certificado obligatorio (nunca se firma con la clave debug); IPA con `codesign --strict --deep` y push de producción; perfil comprobado (equipo, bundle id, sin dispositivos, sin `get-task-allow`) | `release.yml:309-312,468-500,558-564` |
| Producción siempre escalonada | La primera publicación nunca sale al 100 % | `promover-produccion.yml:83-86`; `Fastfile:35-44` |
| Herramientas fijadas | fastlane 2.242.0 y Ruby 3.3.12 en `Gemfile.lock` y `.ruby-version`; ninguna acción de terceros recibe credenciales | `release.yml:255` |
| Detección de filtraciones | gitleaks, OSV-Scanner, secret scanning y push protection | `seguridad.yml`; `bin/configurar-entornos-release:121-122` |

## 3. Secretos esperados (sin valores)

Environment `tiendas`: `AGROCOM_KEYSTORE_BASE64`, `AGROCOM_KEYSTORE_PASSWORD`, `AGROCOM_KEY_PASSWORD`, `PLAY_SERVICE_ACCOUNT_JSON_BASE64`, `MAPS_API_KEY`, `MAPS_API_KEY_IOS`, `API_BASE_URL`, `FIREBASE_API_KEY_ANDROID`, `FIREBASE_API_KEY_IOS`, `FIREBASE_APP_ID_{CLIENTE,OPERADOR}_{ANDROID,IOS}`, `FIREBASE_MESSAGING_SENDER_ID`, `FIREBASE_PROJECT_ID`, `REVERB_APP_KEY`, `REVERB_HOST`, `REVERB_PORT`, `REVERB_SCHEME`, `APPLE_TEAM_ID`, `IOS_DIST_CERT_P12_BASE64`, `IOS_DIST_CERT_PASSWORD`, `IOS_PROFILE_CLIENTE_BASE64`, `IOS_PROFILE_OPERADOR_BASE64`, `ASC_KEY_ID`, `ASC_ISSUER_ID`, `ASC_KEY_P8_BASE64`. Variable (no secret): `AGROCOM_KEY_ALIAS`.

Environment `tiendas-produccion`: `PLAY_SERVICE_ACCOUNT_JSON_BASE64` (otra cuenta de servicio: `play-publicar-produccion`; en `tiendas` es `play-subir-interna`).

Cargados al 2026-12-11: en `tiendas`, todos menos `PLAY_SERVICE_ACCOUNT_JSON_BASE64`, y la variable `AGROCOM_KEY_ALIAS`; en `tiendas-produccion`, ninguno. Faltan las dos cuentas de servicio de Play (`configurar-tiendas.md` §2).

## 4. Riesgos y huecos

1. **Quién puede crear tags.** Mitigado: el ruleset `tags-de-version` restringe la creación; solo los administradores del repo crean tags `v*`, a mano; `etiquetar.yml` valida la punta de `master` y muestra el comando. El environment acepta solo tags `v*`, que solo nacen en `master`. El ruleset y los environments `tiendas` y `tiendas-produccion` ya están aplicados (`bin/configurar-entornos-release <usuario> --aplicar`); los secrets se cargan a mano en cada environment y falta `PLAY_SERVICE_ACCOUNT_JSON_BASE64` en los dos (§3).
2. **Los controles de `preparar` viven en el mismo archivo que se ejecuta.** Corre el `release.yml` del tag: un tag sobre un commit con el workflow modificado puede quitar la guarda del PR y de `flutter-tests`. Solo lo frena el revisor del environment, y GitHub no le muestra el diff de lo que va a ejecutar.
3. **El revisor es quien lanza el workflow** (`prevent_self_review: false`, ADR 0034). Con una sola persona, una cuenta de GitHub comprometida se aprueba sola. Un segundo revisor, o 2FA con llave física en la cuenta del dueño, lo cerraría.
4. **Credenciales de larga vida.** El JSON de Play y la API key de App Store Connect son estáticos, y la API key («GitHub CI»), el certificado Apple Distribution y la clave de subida de Android se comparten con otras apps de Agrocom; Workload Identity Federation está descrito como mejora sin comprobar con fastlane 2.242.0 (`configurar-tiendas.md` §9).
5. **Ajustes manuales sin garantía en el repo.** `bin/configurar-entornos-release` no toca el ruleset de ramas ni activa *release immutability* (`:124-128`); si no se aplicaron, nada en el servidor lo garantiza.
6. **Auto-merge a `develop` sin revisión humana (ADR 0031).** Un PR que toca `.github/` se integra solo; la defensa es que lo que llega a las tiendas pasa por el PR a `master` y por la aprobación del environment.

## 5. Permisos del manifest fusionado de release (2026-12-10)

Tareas `:app:processClienteReleaseMainManifest` y `:app:processOperadorReleaseMainManifest` (no requieren firma). Permisos finales, iguales en los dos flavors salvo el propio de cada paquete: `ACCESS_COARSE_LOCATION`, `ACCESS_FINE_LOCATION`, `ACCESS_NETWORK_STATE`, `CAMERA`, `INTERNET`, `POST_NOTIFICATIONS`, `USE_BIOMETRIC`, `USE_FINGERPRINT`, `VIBRATE`, `WAKE_LOCK`, `com.google.android.c2dm.permission.RECEIVE` y `<paquete>.DYNAMIC_RECEIVER_NOT_EXPORTED_PERMISSION`. No aparecen `AD_ID`, `FOREGROUND_SERVICE*`, `ACCESS_BACKGROUND_LOCATION`, `QUERY_ALL_PACKAGES` ni `READ/WRITE_EXTERNAL_STORAGE` (solo un comentario del manifest nombra los dos primeros). Las `<queries>` son acotadas (`PROCESS_TEXT`, `VIEW https`, Google Maps).

## 6. Checklist pre-release y trampas conocidas (2026-12-11)

Lecciones del release del 2026-12-11. Se revisan antes de abrir el PR `develop` → `master` y antes de lanzar `release.yml`.

### Checklist pre-release

- [ ] El PR de release tiene checks; si está `BLOCKED` sin ninguno, trampa 1.
- [ ] El PR de release no sale `CONFLICTING`; si sale, trampa 2 (nunca se edita `master`).
- [ ] El tag lo crea el dueño con la cuenta admin (trampa 3).
- [ ] Primera subida de cada app hecha a mano en Play y app creada en App Store Connect (trampa 4).
- [ ] Secrets cargados en el environment correcto, desde archivo (trampa 5).
- [ ] Huellas en Firebase y Maps al día, incluida la de la clave de firma de Play tras la primera subida (trampa 6).
- [ ] Si el release trae un bump de toolchain (Kotlin, AGP, Gradle, Xcode), se corrieron los builds a mano (trampa 7).

### Trampas conocidas

1. **PR de release `BLOCKED` sin ningún check.** El PR `develop` → `master` tiene como head `develop`. Cuando el auto-merge fusiona otro PR en `develop`, ese push lo hace el `GITHUB_TOKEN` (`.github/workflows/auto-merge.yml`: `GH_TOKEN: ${{ github.token }}` y `gh pr merge $MERGE_STRATEGY $DELETE_FLAG --match-head-commit "$SHA" "$PR_URL"`), y GitHub no dispara workflows por pushes hechos con el `GITHUB_TOKEN`. El PR queda con el head nuevo, sin checks y bloqueado. Remedio: `gh pr close N && gh pr reopen N` (el `reopened` sí dispara el CI).
2. **`master` y `develop` sin historia común.** El auto-merge fusiona hacia `master` con `--merge` para conservar la cadena (comentario en `auto-merge.yml`), pero un release fusionado a `master` por squash (a mano, desde la web) deja las dos ramas sin ancestro común: el siguiente PR de release sale `CONFLICTING` aunque `master` no tenga nada propio. Procedimiento:
   1. Comprobar que el árbol de `master` es idéntico al de algún commit de `develop`:

      ```bash
      git fetch origin
      git log --format='%H %T' origin/develop | grep "$(git rev-parse 'origin/master^{tree}')"
      ```

   2. **Si aparece**, `master` no tiene nada propio: desde `develop`, en una rama `release/vX.Y.Z`, `git merge -s ours origin/master` (registra la historia de `master` sin tomar nada de su contenido), push, y abrir el PR de release **desde esa rama** hacia `master`.
   3. **Si no aparece**, `master` tiene un hotfix: se integra primero a `develop` (PR a `develop`) y se vuelve a empezar.
3. **Tags `vX.Y.Z` protegidos.** El ruleset `tags-de-version` (§2 y [`configurar-tiendas.md` § 6](../seguridad/configurar-tiendas.md#6-environments-política-de-tags-y-ruleset)) solo deja crear o borrar tags `v*` al rol admin. La cuenta `Angello-27` no es admin; la admin es `agrocom-developer` (`gh auth switch -u agrocom-developer`). Los agentes no pueden crear ni borrar tags (los bloquean el hook y el clasificador): el comando lo ejecuta el dueño.
4. **Primera subida a las tiendas.** La API de Play no acepta una app sin ninguna versión: la primera subida de cada app (`cliente` y `operador`) se hace a mano en Play Console; desde la segunda, `release.yml`. En Apple, la app tiene que existir en App Store Connect antes de que la API acepte builds.
5. **Secrets solo en environments.** `tiendas` (los usa `release.yml`) y `tiendas-produccion` (`promover-produccion.yml`); ninguno a nivel de repositorio. Se cargan leyendo del archivo, nunca pegando valores en el chat: `gh secret set NOMBRE -R Agrocom-SRL/AgroYa --env tiendas < archivo` (los binarios en base64, [`configurar-tiendas.md` § 5](../seguridad/configurar-tiendas.md#5-secrets-de-los-environments)).
6. **Huellas.** Las de la clave de subida y la de debug (SHA-1 y SHA-256) van en las dos apps Android de Firebase; la SHA-1 de la clave de subida, en la restricción de la clave de Maps. Tras la primera subida se agrega la de la clave de firma de Play, que es distinta por app ([`configurar-tiendas.md` § 1](../seguridad/configurar-tiendas.md#1-android-clave-de-subida-y-play-app-signing), punto 5).
7. **Dependabot y toolchain.** Dependabot puede proponer versiones que exigen un Dart/Flutter más nuevo que el fijado en `.fvmrc` (`bloc` 9.2.3, `flutter_bloc` 9.1.3 y `bloc_test` 10.0.2 exigen Dart `^3.14`): esos PR se cierran. Los builds de Android e iOS no corren en los PR (solo `workflow_dispatch` con `builds=true`, `ci.yml`), así que un bump de toolchain (Kotlin, AGP, Gradle) se verifica con `gh workflow run ci.yml --ref develop -f builds=true` antes del release.
