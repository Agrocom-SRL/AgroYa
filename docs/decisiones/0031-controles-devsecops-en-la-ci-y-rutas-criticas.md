# ADR 0031 — Controles DevSecOps en la CI y rutas críticas con fusión manual

**Estado:** Aceptada · **Serie:** ADR propios de `agrocom-field` · **Fecha:** 2026-12-04 · **Decide:** el dueño · Referencia: ADR 0056 de `agroya-web` (mismas brechas, mismo mecanismo) y la auditoría `docs/seguridad/auditoria-devsecops.md`.

## Contexto

La monografía DevSecOps del dueño sobre un proyecto hermano encontró ocho brechas en su pipeline. Cinco aplican a este repo: controles de seguridad escritos pero no instalados o solo informativos (brecha 1), cadena del pipeline sin fijar (brecha 2), artefactos del release sin hash, SBOM ni firma (brechas 3 y 4), permisos implícitos y fusión automática de rutas críticas (brecha 6) y documentos que afirman lo que el pipeline no hace (brecha 7). La auditoría de este repo detalla la evidencia de cada una.

Con una sola persona, la separación de funciones se da entre el dueño y los automatismos: lo que bloquea lo decide la CI y lo que toca la cadena, la firma o la sesión lo fusiona el dueño a mano.

## Decisión

1. **Controles que bloquean.** `.github/workflows/seguridad.yml` corre en cada PR (llamado desde `ci.yml`) y cada lunes. Sus cuatro jobs entran al agregador `flutter-tests`, el único check requerido, así que todos bloquean:
   - `secretos`: gitleaks 8.30.1 (binario con SHA-256 verificado) sobre los commits del PR, y sobre todo el historial en la corrida semanal. Configuración en `.gitleaks.toml`.
   - `dependencias`: OSV-Scanner 2.7.1 (binario con SHA-256 verificado) sobre `pubspec.lock`; bloquea desde severidad alta (CVSS ≥ 7,0); un aviso sin severidad asignada sale como advertencia.
   - `pipeline`: `.github/scripts/verificar-pipeline` (acciones por hash con versión en comentario, `permissions:` en cada workflow, sin `pull_request_target` ni runner propio, `id-token: write` solo en los workflows de firma, toda descarga con `sha256sum --check`, rutas críticas iguales en la lista y en CODEOWNERS) y actionlint 1.7.12.
   - `coherencia-adr`: `.github/scripts/verificar-afirmaciones-adr` comprueba las afirmaciones de `.github/afirmaciones-adr.tsv`.
2. **Cadena fijada.** Toda acción externa se referencia por el hash de su commit con la versión exacta en un comentario; Dependabot (`github-actions`) propone las actualizaciones. Toda herramienta descargada se verifica con su SHA-256 antes de ejecutarse. La versión de Flutter vive en `FLUTTER_VERSION` de `ci.yml`.
3. **Rutas críticas con fusión manual.** `.github/rutas-criticas.txt` lista la cadena (`.github/`, `.gitleaks.toml`, `bin/`, el selector de pruebas, los guardarraíles de `.claude/`), el build nativo y la firma (`android/`, los archivos de configuración de iOS), el entorno (`config/`, `lib/nucleo/entorno/`), el almacenamiento del token y el cliente HTTP que lo adjunta, la base local y la documentación de seguridad. `auto-merge.yml` lee la lista de la rama base; si el PR toca alguna ruta, lo etiqueta `requiere-fusion-manual` y no lo fusiona. `.github/CODEOWNERS` declara las mismas rutas para que el ruleset lo haga cumplir también en el servidor.
4. **Permisos mínimos.** Cada workflow declara `permissions: contents: read` a nivel de workflow; cada job pide solo lo suyo. El job de auto-merge no hace checkout.
5. **Versión por PR y tag desde `master`.** `version.yml` sube la versión en una rama `chore/version-X.Y.Z` y abre un PR a `develop`; nunca empuja a `master` ni a `develop`. `etiquetar.yml` crea el tag anotado `vX.Y.Z` sobre un commit de `master` que llegó por un PR fusionado (ADR 0007).

El resto de lo crítico para el negocio (verificación de identidad, rescisión, negociación) sigue la regla de `CLAUDE.md`: se integra con la CI en verde y el dueño lo revisa sobre `develop`.

## Consecuencias

- Un PR que toca una ruta crítica espera al dueño. Los PR de Dependabot sobre `android/` o `.github/` también.
- Un aviso alto nuevo sobre una dependencia bloquea los PR hasta actualizarla; la salida es el PR de Dependabot.
- Los ajustes que solo el dueño puede hacer en GitHub (ruleset, «Require review from Code Owners», secret scanning, environment de release) están en `docs/seguridad/rulesets.md`.
