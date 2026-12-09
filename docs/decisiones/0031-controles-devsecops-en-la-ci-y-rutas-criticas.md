# ADR 0031 — Controles DevSecOps en la CI

**Estado:** Aceptada, enmendada por el ADR 0034 (2026-12-09) · **Serie:** ADR propios de `agrocom-field` · **Fecha:** 2026-12-04 · **Decide:** el dueño · Referencia: ADR 0056 de `agroya-web` (mismas brechas, mismo mecanismo) y la auditoría `docs/seguridad/auditoria-devsecops.md`.

## Contexto

La monografía DevSecOps del dueño sobre un proyecto hermano encontró ocho brechas en su pipeline. Cinco aplican a este repo: controles de seguridad escritos pero no instalados o solo informativos (brecha 1), cadena del pipeline sin fijar (brecha 2), artefactos del release sin hash, SBOM ni firma (brechas 3 y 4), permisos implícitos y fusión automática de rutas críticas (brecha 6) y documentos que afirman lo que el pipeline no hace (brecha 7). La auditoría de este repo detalla la evidencia de cada una.

Lo que bloquea lo decide la CI; ningún PR espera a una persona.

## Decisión

1. **Controles que bloquean.** `.github/workflows/seguridad.yml` corre en cada PR (llamado desde `ci.yml`) y cada lunes. Sus cuatro jobs entran al agregador `flutter-tests`, el único check requerido, así que todos bloquean:
   - `secretos`: gitleaks 8.30.1 (binario con SHA-256 verificado) sobre los commits del PR, y sobre todo el historial en la corrida semanal. Configuración en `.gitleaks.toml`.
   - `dependencias`: OSV-Scanner 2.7.1 (binario con SHA-256 verificado) sobre `pubspec.lock`; bloquea desde severidad alta (CVSS ≥ 7,0); un aviso sin severidad asignada sale como advertencia.
   - `pipeline`: `.github/scripts/verificar-pipeline` (acciones por hash con versión en comentario, `permissions:` en cada workflow, sin `pull_request_target` ni runner propio, `id-token: write` solo en los workflows de firma, toda descarga con `sha256sum --check`) y actionlint 1.7.12.
   - `coherencia-adr`: `.github/scripts/verificar-afirmaciones-adr` comprueba las afirmaciones de `.github/afirmaciones-adr.tsv`.
2. **Cadena fijada.** Toda acción externa se referencia por el hash de su commit con la versión exacta en un comentario; Dependabot (`github-actions`) propone las actualizaciones. Toda herramienta descargada se verifica con su SHA-256 antes de ejecutarse. La versión de Flutter vive en `.fvmrc` y los workflows la leen con `flutter-version-file` (ADR 0034).
3. **Fusión manual de las rutas críticas (enmendado el 2026-12-08 y el 2026-12-09).** `auto-merge.yml` fusiona con squash todo PR con `flutter-tests` en verde, salvo los que tocan las rutas críticas del ADR 0034 (`.github/`, `bin/`, `android/`, `ios/`, `fastlane/`, `Gemfile*`, `config/`, `lib/nucleo/entorno/`, `.fvmrc`, `.ruby-version`, `.gitleaks.toml`): en esos comenta que requieren fusión manual del responsable. `.github/CODEOWNERS` lista las mismas rutas.
4. **Permisos mínimos.** Cada workflow declara `permissions: contents: read` a nivel de workflow; cada job pide solo lo suyo. El job de auto-merge no hace checkout.
5. **Versión por PR y tag desde `master`.** `version.yml` sube la versión en una rama `chore/version-X.Y.Z` y abre un PR a `develop`; nunca empuja a `master` ni a `develop`. `etiquetar.yml` crea el tag anotado `vX.Y.Z` sobre un commit de `master` que llegó por un PR fusionado (ADR 0007).

El resto de lo crítico para el negocio (verificación de identidad, rescisión, negociación) sigue la regla de `CLAUDE.md`: se integra con la CI en verde y el dueño lo revisa sobre `develop`.

## Consecuencias

- Un PR que toca rutas críticas espera al responsable (ADR 0034); el resto no espera a nadie.
- Un aviso alto nuevo sobre una dependencia bloquea los PR hasta actualizarla; la salida es el PR de Dependabot.
- Los ajustes que solo el dueño puede hacer en GitHub (ruleset, «Require review from Code Owners», secret scanning, environment de release) están en `docs/seguridad/rulesets.md`.

## Enmienda 2026-12-08: sin fusión manual por ruta (decisión revisable)

**Decisión del dueño:** «es crucial el automerge sin mi autorización en cuanto a los PR». **Motivo:** los cambios se ejecutan de noche con agentes y un PR retenido detiene el ciclo hasta que una persona despierta. **Riesgo aceptado:** un PR que cambia el pipeline, los hooks, el selector de pruebas, el build nativo, la firma o el almacenamiento del token se integra con la CI en verde, sin lectura humana previa; un cambio malicioso o erróneo en esas rutas puede debilitar los controles antes de que alguien lo vea. **Controles que siguen:** gitleaks, OSV-Scanner, acciones por hash, permisos declarados, coherencia de ADR y `flutter-tests` como único check requerido, más el ruleset (sin borrado ni force push). **Reactivar:** recuperar `rutas-criticas.txt`, `CODEOWNERS`, el paso «Revisar rutas críticas» y la comprobación 7 desde el historial de git y marcar «Require review from Code Owners» en el ruleset.

## Enmienda 2026-12-09: rutas críticas otra vez manuales (ADR 0034)

**Decisión del dueño:** con el pipeline de publicación en las tiendas, un cambio en el pipeline, los scripts, el build nativo, fastlane o la configuración de entorno puede llegar a los usuarios. Esas rutas vuelven a requerir fusión manual del responsable; el resto de los PR conserva el auto-merge, así que el turno de noche sigue integrando el código de la app. **Mecanismo:** lista `RUTAS_CRITICAS` en `auto-merge.yml` (comenta y no fusiona), `.github/CODEOWNERS` y «Require review from Code Owners» en el ruleset, con el bypass de administrador como fusión manual. Detalle en el ADR 0034, punto 6. La enmienda del 2026-12-08 queda sustituida en lo que respecta a esas rutas.
