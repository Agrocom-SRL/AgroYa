# ADR 0007 — Versionado: SemVer + `versionCode` Android por PR y tag desde `master`

**Estado:** Aceptada · **Serie:** ADR propios de `AgroYa` · Revisada el 2026-12-04 junto con el ADR 0031.

## Contexto

`AgroYa` sigue GitFlow simplificado (ADR 0006 de `agroya-web`, "en ambos repositorios"):

- **`master`**: rama estable. Cada merge a `master` puede recibir un tag SemVer cuando corresponde publicar una versión candidata.
- **`develop`**: rama de integración.
- **Todo entra por PR**: nadie, ni persona ni workflow, empuja commits a `master` ni a `develop`.

La versión vive en `pubspec.yaml` como `version: X.Y.Z+N`: `X.Y.Z` es SemVer y `N` es el `versionCode` de Android, que Play Store exige estrictamente creciente. Hace falta subirla sin olvidos ni `versionCode` repetidos, y sin romper la regla de ramas protegidas.

## Decisión

1. **Subir la versión por PR** (`.github/workflows/version.yml`, `workflow_dispatch`). El dueño elige `major`, `minor` o `patch`. El workflow parte de `develop`, corre `bin/bump-version.sh`, empuja solo la rama `chore/version-X.Y.Z` con el commit «Sube la versión a X.Y.Z+N» (solo `pubspec.yaml`) y abre un PR a `develop`. Nunca empuja a `develop` ni a `master`.
   - GitHub no dispara workflows por un PR que abre `GITHUB_TOKEN`: el dueño cierra y reabre el PR para que corran `ci.yml` y `auto-merge.yml`. `pubspec.yaml` no es ruta crítica, así que el PR se integra solo con `flutter-tests` en verde.
2. **Algoritmo** (`bin/bump-version.sh`): `major` → `X+1.0.0`, `minor` → `X.Y+1.0`, `patch` → `X.Y.Z+1`; el `versionCode` siempre sube en uno. Imprime `X.Y.Z+N` sin prefijo. Falla si la versión actual no tiene la forma `X.Y.Z+N` o si el tipo es desconocido. Es portable entre el `sed`/`awk` de macOS y de Linux. `test/tool/bump_version_test.dart` lo prueba.
3. **La versión llega a `master` con el PR de release** `develop → master`, que corre la suite completa.
4. **Tag desde `master`** (`.github/workflows/etiquetar.yml`, `workflow_dispatch`). El dueño escribe la versión `X.Y.Z` como confirmación. El workflow lee `pubspec.yaml` en la punta de `master` y crea el tag **anotado** `vX.Y.Z` (sin `+N`; el mensaje lleva el `versionCode`) solo si la versión escrita coincide con la de `pubspec.yaml`, el tag no existe, es mayor que el último `vX.Y.Z` y la punta de `master` llegó por un PR fusionado a `master`. Empuja solo el tag.
5. **Permisos mínimos.** Los dos workflows declaran `contents: read` a nivel de workflow; el job pide `contents: write` y `pull-requests: write` (versión) o `pull-requests: read` (etiquetar). Acciones fijadas por hash (ADR 0031).

`android/app/build.gradle.kts` toma `versionCode` y `versionName` de `pubspec.yaml` (`flutter.versionCode`, `flutter.versionName`); no cambia nada en Gradle.

## Alternativas descartadas

- **Commit de versión empujado directo a `master` por el workflow**: rompe la regla de ramas protegidas y obliga a dar al token un bypass del ruleset.
- **Automático en cada merge a `master`**: pierde el control explícito de cuándo se publica.
- **Tag `vX.Y.Z+N`**: el `+N` es metadato de build en SemVer; el tag de la versión publicada es `vX.Y.Z` y coincide con el patrón del ruleset de tags (`v*`).

## Consecuencias

- Flujo del dueño: correr `Version` → cerrar y reabrir el PR que abre → integrar `develop` en `master` por el PR de release → correr `Etiquetar` con la versión.
- Un tag empujado con `GITHUB_TOKEN` no dispara otros workflows por `push`; un workflow que deba correr con el tag se lanza por `workflow_dispatch`.
- Las apps salen por Play Store y App Store: el servidor no publica una versión mínima ni la app la consulta. El bump solo prepara la versión que se publica en las tiendas.

## Referencias

- ADR 0006 (`agroya-web`): GitFlow simplificado.
- ADR 0031: controles DevSecOps en la CI.

## Enmienda 2026-12-10: el tag lo crea un administrador

El ruleset `tags-de-version` restringe la creación de tags `v*`. Al aplicarlo con la integración GitHub Actions como excepción, GitHub respondió `422: Actor GitHub Actions integration must be part of the ruleset source or owner organization`. Decisión del dueño: los tags `v*` los crea solo un administrador, a mano. `etiquetar.yml` conserva todas las comprobaciones (versión de `pubspec.yaml` en la punta de `master`, tag inexistente y mayor que el último, origen por PR), pero ya no crea ni empuja el tag (`contents: read`): escribe en el resumen del job el comando `git fetch origin master && git tag -a vX.Y.Z -m "AgroYa vX.Y.Z (versionCode N)" <SHA> && git push origin refs/tags/vX.Y.Z`. Esto reemplaza lo dicho en los puntos 4 y 5 sobre quién crea el tag y el permiso del job.

## Enmienda 2026-12-11: la primera publicación en tiendas es la 1.0.0

Decisión del dueño: la primera versión publicada en Google Play y App Store es la **1.0.0**. Las tiendas no conocen las versiones internas anteriores, así que la numeración SemVer se reinicia una sola vez: `pubspec.yaml` pasa de `2.0.1+2` a `1.0.0+3`, y un administrador borra los tags `v2.0.0` y `v2.0.1` del remoto para que `etiquetar.yml` acepte `v1.0.0` como mayor que el último tag (sin tags previos la comparación no aplica). El número de build (`versionCode` de Android, `CFBundleVersion` de iOS) es monótono y nunca se reinicia: sigue en 3 y sube en uno con cada bump, como dice el punto 2. Desde esta enmienda rige otra vez la regla de solo subir: ni la versión ni el número de build vuelven a bajar.
