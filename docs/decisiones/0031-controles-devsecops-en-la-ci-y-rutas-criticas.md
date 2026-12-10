# ADR 0031 — Controles DevSecOps en la CI

**Estado:** Aceptada · **Serie:** ADR propios de `AgroYa` · **Fecha:** 2026-12-04 · **Decide:** el dueño · Referencia: ADR 0056 de `agroya-web` (mismas brechas, mismo mecanismo) y la auditoría `docs/seguridad/auditoria-devsecops.md`.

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
3. **Sin fusión manual por ruta (enmendado el 2026-12-08).** `auto-merge.yml` fusiona con squash todo PR con `flutter-tests` en verde, toque lo que toque. Se retiraron `.github/rutas-criticas.txt`, `.github/CODEOWNERS`, la etiqueta `requiere-fusion-manual` y la comprobación 7 de `verificar-pipeline`.
4. **Permisos mínimos.** Cada workflow declara `permissions: contents: read` a nivel de workflow; cada job pide solo lo suyo. El job de auto-merge no hace checkout.
5. **Versión por PR y tag desde `master`.** `version.yml` sube la versión en una rama `chore/version-X.Y.Z` y abre un PR a `develop`; nunca empuja a `master` ni a `develop`. `etiquetar.yml` valida un commit de `master` que llegó por un PR fusionado y muestra el comando para que un administrador cree el tag anotado `vX.Y.Z` (ADR 0007, enmienda 2026-12-10).

El resto de lo crítico para el negocio (verificación de identidad, rescisión, negociación) sigue la regla de `CLAUDE.md`: se integra con la CI en verde y el dueño lo revisa sobre `develop`.

## Consecuencias

- Ningún PR espera al dueño, tampoco los de Dependabot ni los que tocan `.github/`, `bin/`, la firma o la sesión.
- Un aviso alto nuevo sobre una dependencia bloquea los PR hasta actualizarla; la salida es el PR de Dependabot.
- Los ajustes que solo el dueño puede hacer en GitHub (ruleset, «Require review from Code Owners», secret scanning, environment de release) están en `docs/seguridad/rulesets.md`.

## Enmienda 2026-12-08: sin fusión manual por ruta (decisión revisable)

**Decisión del dueño:** «es crucial el automerge sin mi autorización en cuanto a los PR». **Motivo:** los cambios se ejecutan de noche con agentes y un PR retenido detiene el ciclo hasta que una persona despierta. **Riesgo aceptado:** un PR que cambia el pipeline, los hooks, el selector de pruebas, el build nativo, la firma o el almacenamiento del token se integra con la CI en verde, sin lectura humana previa; un cambio malicioso o erróneo en esas rutas puede debilitar los controles antes de que alguien lo vea. **Controles que siguen:** gitleaks, OSV-Scanner, acciones por hash, permisos declarados, coherencia de ADR y `flutter-tests` como único check requerido, más el ruleset (sin borrado ni force push). **Reactivar:** recuperar `rutas-criticas.txt`, `CODEOWNERS`, el paso «Revisar rutas críticas» y la comprobación 7 desde el historial de git y marcar «Require review from Code Owners» en el ruleset.

## Enmienda 2026-12-10: el auto-merge espera al CI sin fallar

`goldens-macos` corre en `macos-26` y con varios PR abiertos queda en cola; el sondeo de 10 min de `auto-merge.yml` se agotaba en rojo aunque el PR estuviera bien y no había reintento. Ahora el sondeo de `pull_request` llega a 45 min y, si se agota, termina en éxito sin fusionar; además `auto-merge.yml` se dispara con `workflow_run` (CI completed), resuelve el PR, exige `flutter-tests` en `success` sobre el head SHA vigente y fusiona con `--match-head-commit`. Sin cambios de política: sin excepciones por ruta, sin checkout, permisos mínimos y solo PR del mismo repositorio hacia `develop` o `master`.
