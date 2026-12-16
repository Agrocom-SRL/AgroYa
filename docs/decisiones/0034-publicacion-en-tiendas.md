# ADR 0034 — Publicación en Google Play y App Store

**Estado:** Aceptada · **Serie:** ADR propios de `agrocom-field` · **Fecha:** 2026-12-09 · **Decide:** el dueño · Complementa el ADR 0031, que sigue vigente (auto-merge sin humano y sin excepciones por ruta), y el ADR 0007 (qué se hace con el tag). Referencia: auditoría `docs/seguridad/auditoria-devsecops.md` (brechas 3-4, 7c y M8), la guía de credenciales `docs/seguridad/configurar-tiendas.md` y el resumen del pipeline `docs/tiendas/release-ci.md`.

## Contexto

El tag `vX.Y.Z` existía (ADR 0007) pero nada lo llevaba a las tiendas: `firma-release.md` describía un workflow de release inexistente, los artefactos no tenían hash, SBOM ni procedencia y el código Dart salía sin ofuscar. El repositorio es **público** y está en el plan Free de la organización: cualquier artifact de un workflow lo puede descargar cualquiera, y los environments con revisores, los rulesets y CodeQL están disponibles porque el repositorio es público.

El repo hermano Qr-access tiene un pipeline con la misma estructura y tres fallas que este diseño corrige:

1. un `workflow_dispatch` lanzado desde cualquier rama llegaba al keystore (la única guarda era la política del environment, y la validación del tag corría después de decodificar secretos);
2. los secrets vivían a nivel de repositorio y el AAB firmado se subía como artifact;
3. la subida usaba una acción de terceros que recibía la cuenta de servicio de Play.

## Decisión

1. **Canal.** Las dos apps, `cliente` (`com.agrocom.agroya.cliente`) y `operador` (`com.agrocom.agroya.operador`), se publican en las dos tiendas. Cada una es una ficha propia en Play Console y en App Store Connect.
2. **Dos workflows, solo a mano y solo sobre un tag.**
   - `.github/workflows/release.yml` (`workflow_dispatch`: plataforma `ambas|android|ios`, flavor `ambos|cliente|operador`, destino `interna|compilar`) compila, firma, atesta y sube a la pista `internal` de Play y a TestFlight. Matriz por flavor.
   - `.github/workflows/promover-produccion.yml` pasa en Play el versionCode del tag de `internal` a `production` con **rollout escalonado** (`userFraction` por defecto 0.1, siempre menor que 1) o amplía la fracción de un release que ya está en producción (hasta 1). Nunca hay una publicación directa al 100 %.
   - App Store: la promoción de TestFlight a la tienda es manual en App Store Connect, con «Phased Release» de 7 días. `deliver` exigiría administrar la ficha, las capturas y el cuestionario de revisión desde el repo, que hoy viven en la consola.
3. **Guardas antes de cualquier secreto.** El primer paso de **cada** job rechaza una ref que no sea `refs/tags/v*`; después del checkout, `.github/scripts/validar-version-tag` exige la forma `vX.Y.Z` y que coincida con `pubspec.yaml`. El job `preparar`, sin environment, exige además que el commit del tag sea el merge de un PR a `master` cuya cabecera tenga `flutter-tests` en verde (API de checks con `GITHUB_TOKEN` de solo lectura). Se elige esto y no un `flutter analyze` en el release: el PR a `master` ya corrió la suite completa en shards, y comprobar el segundo padre del merge asegura que lo probado es lo que se compila.
4. **Environments.** Los jobs que firman o suben usan `environment: tiendas`; la promoción, `environment: tiendas-produccion`. Los dos piden revisor y su política de despliegue admite solo tags `v*`. Todos los secrets viven en ellos, nunca a nivel de repositorio. Play usa **dos cuentas de servicio**: la de `tiendas` solo puede publicar en pistas internas; la de `tiendas-produccion`, en producción.
5. **Aprobación del release, no del merge.** Los PR se siguen fusionando solos con `flutter-tests` en verde, toquen lo que toquen (ADR 0031, vigente). La aprobación humana está antes de usar los secretos de firma y publicar: los environments `tiendas` y `tiendas-produccion`. El equipo es de una persona: el revisor es el mismo usuario que lanza el workflow, y la autoaprobación está permitida a propósito (`prevent_self_review: false`). Esa aprobación es la segunda mirada humana sobre el código que escriben los agentes antes de que llegue a las tiendas.
6. **Herramienta: fastlane.** `Gemfile` y `Gemfile.lock` fijan fastlane 2.242.0 y todas sus dependencias; `.ruby-version` fija Ruby 3.3.12. `fastlane/Fastfile` usa `supply` (`upload_to_play_store`) y `pilot` (`upload_to_testflight`) con la API key de App Store Connect (rol **App Manager**). Ninguna acción de terceros recibe credenciales. Ruby se instala con `ruby/setup-ruby` fijado por SHA: el Ruby del runner cambia con la imagen y es distinto en Ubuntu y en macOS, y el lockfile necesita uno fijo; la acción no recibe secretos.
7. **Firma.**
   - Android: una sola clave de subida (alias `upload`) para los dos flavors, la misma que usa Qr-access (Play App Signing guarda la clave de firma de cada app); rotarla afecta a las tres apps. El alias es una variable del environment, no un secret: como secret, GitHub enmascararía «upload» en todos los logs. El keystore se decodifica a `$RUNNER_TEMP` con permisos 600 y las contraseñas entran a Gradle solo por las variables `AGROCOM_*` del paso de build; no se escribe `key.properties`. El workflow exige que el AAB tenga certificado.
   - iOS: llavero temporal con contraseña aleatoria; el `.p12` de Apple Distribution se importa con `-T /usr/bin/codesign` (nunca `-A`) y `set-key-partition-list`. Un perfil App Store por flavor, comprobado (equipo, bundle id, sin dispositivos, sin `get-task-allow`, con push de producción). La firma manual se configura solo en el runner con `ios/Flutter/Secretos.xcconfig`, que incluyen únicamente las configuraciones del target Runner; el `project.pbxproj` no cambia. `ExportOptions.plist` se genera en `$RUNNER_TEMP` (`app-store-connect`, firma manual).
   - Todo se borra en un paso `if: always()`.
8. **Configuración de producción.** `.github/scripts/generar-config-produccion` arma el archivo de `--dart-define-from-file` en `$RUNNER_TEMP` desde los secrets y falla si `API_BASE_URL` no es `https://`, si `REVERB_SCHEME` no es `wss`, si falta un campo de Firebase o Reverb, o si `MODO_DEMO`/`SESION_DEMO` vienen activos. Firebase recibe clave y appId por plataforma.
9. **Endurecimiento.** Todo build de tienda usa `--release --obfuscate --split-debug-info`. R8 (minify y `shrinkResources`) ya lo activa el plugin de Flutter en release y agrega sus reglas y las de `proguard-rules.pro` si existe; las dependencias nativas (Maps, Firebase, local_auth) traen sus reglas de consumidor, así que no hace falta R8 explícito ni `proguard-rules.pro`. El workflow nunca pasa `--no-shrink`. No hay Crashlytics: los símbolos de Dart se guardan como artifact 3 días; contienen nombres de clases y funciones (el código ya es público).
10. **Cadena de suministro (SLSA nivel 2).**
    - Procedencia: `actions/attest-build-provenance` sobre cada AAB e IPA, firmada con Sigstore y la identidad federada del workflow (OIDC); no hay claves de larga vida. `id-token: write` y `attestations: write` solo en esos jobs.
    - SHA256SUMS por binario y SBOM CycloneDX (Syft 1.57.2, binario con SHA-256 verificado).
    - El GitHub Release del tag lleva **solo** los SHA256SUMS y el SBOM. Los AAB e IPA firmados nunca se suben como artifact ni al release: van solo a las tiendas.
    - La versión de Flutter vive en `.fvmrc`; `ci.yml`, `release.yml` y `codeql.yml` la leen con `flutter-version-file`, así que lo que se prueba es lo que se construye.
11. **Política de bloqueo de los análisis.** gitleaks bloquea desde el día uno. OSV-Scanner ya bloquea desde severidad alta (ADR 0031). CodeQL (`codeql.yml`: `actions` y `java-kotlin`; `swift` no, porque exige compilar con Xcode y el código nativo de iOS es mínimo) corre informativo dos semanas, hasta el 2026-12-23; después se vuelve bloqueante para severidad alta (regla de code scanning en el ruleset o entrada al agregador `flutter-tests`).
12. **Rotación.** Las credenciales de tienda (cuentas de servicio de Play, API key de App Store Connect, contraseña del `.p12`) se rotan cada 6 meses o ante cualquier sospecha; el procedimiento está en `docs/seguridad/configurar-tiendas.md`. La clave de subida de Android se rota solo ante sospecha, por Play Console.

`.github/scripts/verificar-pipeline` exige en `release.yml` y `promover-produccion.yml`: solo `workflow_dispatch`, la guarda como primer paso de cada job, `persist-credentials: false` en cada checkout, ningún upload de AAB/IPA/APK y `retention-days` en cada artifact. Además, ningún workflow fija Flutter fuera de `.fvmrc`.

## Por qué se difiere de Qr-access

| Qr-access | Aquí |
|---|---|
| Validación del tag después de decodificar el keystore | Guarda de ref como primer paso de cada job y versión contra `pubspec.yaml` antes de cualquier secreto |
| Secrets a nivel de repositorio | Solo en `tiendas` y `tiendas-produccion`, con revisor y política de tags |
| AAB firmado como artifact | Ningún binario firmado sale del runner salvo a las tiendas; lo comprueba `verificar-pipeline` |
| Acción de terceros con la cuenta de servicio | fastlane con versiones fijadas en `Gemfile.lock` |
| Una cuenta de servicio con permiso de producción | Dos: pista interna y producción, en environments distintos |
| Publicación directa en producción | Pista `internal`/TestFlight y promoción aparte con rollout escalonado |

## Alternativas descartadas

- **Workload Identity Federation (OIDC) para Play desde el inicio.** Elimina el JSON de la cuenta de servicio, pero exige un proyecto de Google Cloud con pool y proveedor configurados y que `supply` acepte credenciales externas; se deja como mejora (guía, «Mejora: Workload Identity Federation»).
- **`flutter analyze` en el release.** Más débil que exigir la suite completa ya pasada en el PR a `master`.
- **Subir los símbolos o los binarios al GitHub Release.** El repositorio es público.
- **`sed` sobre el `project.pbxproj` para la firma.** Frágil ante cambios de Xcode; el xcconfig generado alcanza.

## Consecuencias

- Antes del primer release el dueño crea las cuentas, los environments y los secrets (`bin/configurar-entornos-release` y la guía) y sube a mano el primer AAB de cada app en Play Console (la API de Play no admite apps nuevas).
- Los PR de Dependabot para `bundler` se fusionan solos con `flutter-tests` en verde, como el resto (ADR 0031); un fastlane roto se detecta en el siguiente release, antes de publicar nada.

## Enmienda 2026-12-11: el destino `prueba` pasa a llamarse `interna`

**Decisión del dueño.** El input `destino` de `release.yml` admite ahora `interna|compilar` (antes `prueba|compilar`); el valor por defecto es `interna`. **Motivo:** el nombre anterior se confundía con las pruebas de software y no decía adónde sube el binario. `interna` nombra lo que hace: sube a la pista `internal` de Google Play y a TestFlight interno en iOS. `compilar` no cambia (firma y atesta sin subir).

Es solo un renombre: no cambian los environments, las cuentas de servicio, las aprobaciones ni lo que se publica. El texto de este ADR, `docs/tiendas/release-ci.md`, `docs/seguridad/rulesets.md` y los comentarios de `release.yml`, `promover-produccion.yml` y `fastlane/Fastfile` dicen ahora «pista interna» o «pistas internas (Play `internal` y TestFlight)» donde antes decían «pistas de prueba». Quien lance el workflow con `gh workflow run` debe pasar `-f destino=interna`; el valor anterior ya no existe y GitHub lo rechaza.

## Enmienda 2026-12-16: CodeQL deja de analizar `java-kotlin`

**Decisión del dueño.** `codeql.yml` analiza solo `actions`; se quita la entrada `java-kotlin` de la matriz junto con sus pasos (setup-java, instalación de Flutter y build del APK debug), y el filtro `android/**` del disparador. **Motivo:** cada corrida compilaba Android y consumía mucho runner para poco código: el nativo Kotlin quedó mínimo al quitar el canal de WhatsApp. El punto 11 («Política de bloqueo») sigue igual para `actions`. `codeql (java-kotlin)` no era check requerido (el ruleset `ramas-integracion` exige solo `flutter-tests`) ni entraba al agregador, así que nada espera ese check.
