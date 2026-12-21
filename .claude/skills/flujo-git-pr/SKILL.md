---
name: flujo-git-pr
description: Cómo se integra el trabajo en AgroYa — ramas GitFlow simplificado (misma política que agroya-web), convención de mensajes de commit en español, PR contra develop y el auto-merge que mergea solo cuando CI está en verde. Usar antes de crear una rama, commitear o abrir un PR.
---

# Flujo de integración — AgroYa

GitFlow simplificado (ADR 0006 de `agroya-web`, vigente "en ambos repositorios" — no es una decisión propia de este repo, es la misma política).

## Ramas

- **`master`**: estable. Cada merge puede recibir un tag `vX.Y.Z` (la versión de `pubspec.yaml` es `X.Y.Z+N`, con `N` el `versionCode` de Android) cuando corresponde publicar una versión candidata — nunca commits directos.
- **`develop`**: integración. Toda `feature/*`, `fix/*` y `bugfix/*` entra acá por PR.
- **`feature/<nombre-corto>`**: una por feature o tarea técnica. Nace de `develop`, muere mergeada a `develop`.
- **`fix/<nombre-corto>`** y **`bugfix/<nombre-corto>`**: corrección puntual. Nacen de `develop`, entran por PR contra `develop` y se auto-fusionan igual que una `feature/*`: `auto-merge.yml` no filtra por nombre de rama.

**Nombres de rama de 2–3 palabras**, de la función: `feature/rescindir-contrato`, `feature/nota-precio`, `fix/monto-acordado`. Nunca de la actividad ni de un número de tarea.

## Un PR = una feature completa, con varios commits adentro

La unidad de entrega es la feature o tarea técnica completa, no el commit y no el pedazo que entró en una sesión. Mientras se trabaje sobre el mismo objetivo se agregan commits a la misma rama y al mismo PR — nunca un PR por commit. Un PR nuevo se abre cuando cambia el objetivo.

**Nunca en borrador** (decisión del dueño, 2026-12-21): todo o nada. Un PR se abre listo para fusionarse, o no se abre. Lo que falte decidir va en otro PR, no frenando este en borrador. Si aparece un borrador, se pasa a listo o se cierra.

## Mensajes de commit

En español, imperativo, sin punto final:

```
agrega la rescisión con motivo y penalización
corrige cálculo de hectárea acumulada en relevo de operador
documenta la visión del proyecto y el alcance sin ejecución
```

**Sin trailer `Co-Authored-By`** — `.claude/settings.json` declara `"includeCoAuthoredBy": false`, mismo mecanismo que `agroya-web`. Vale también para los subagentes: ninguno commitea por su cuenta sin permiso explícito.

## El merge está automatizado

`.github/workflows/auto-merge.yml` mergea el PR con squash en cuanto el check `flutter-tests` queda verde — sin gesto manual. Mismo mecanismo que `agroya-web`: no usa el auto-merge nativo de GitHub, espera los check-runs por SHA con la API REST y mergea con `gh pr merge --squash`.

Consecuencias prácticas:

- **Goldens en la Mac, no en GitHub** (ADR 0019, enmienda del 2026-12-10). Si el cambio toca UI, antes de abrir el PR corre `bin/verify` en la Mac, regenera con `bin/tests-goldens --actualizar` y commitea los PNG en el mismo PR; `flutter-tests` no los valida.
- Abrir un PR equivale a decidir que ese código entra a `develop`. Si no está listo, no se abre el PR todavía.
- El gate real es `ci.yml` → `flutter-tests`: agrega formato, análisis, pruebas afectadas (o la suite completa) y `seguridad` (gitleaks, OSV-Scanner sobre `pubspec.lock`, cadena del pipeline y coherencia de los ADR). Si cualquier parte falla, no se integra (ADR 0031).
- **Espera del CI.** El sondeo de `pull_request` llega a 45 min y no falla al agotarse; el disparo `workflow_run` (CI completado) fusiona cuando `flutter-tests` del head vigente está en verde. Si un PR no se integró, no hace falta relanzar nada a mano.
- **Sin fusión manual por ruta.** Todo PR con `flutter-tests` en verde se fusiona solo, incluso si toca `.github/`, `bin/`, `android/`, `ios/`, `config/` o el almacenamiento del token (enmienda del ADR 0031). Un cambio sensible se describe bien en el cuerpo del PR, porque nadie lo aprueba antes de integrarse.
- **Un PR en draft NO se integra**, por eso ningún PR se abre en draft: ni a mano, ni desde un agente, ni desde el ciclo.
- La protección de ramas la activa el dueño en GitHub (`docs/seguridad/rulesets.md`).

## Versión y tag

La versión se sube con el workflow `Version` (abre un PR `chore/version-X.Y.Z` a `develop`) y el tag `vX.Y.Z` lo crea un administrador a mano sobre `master`, después del PR de release: el workflow `Etiquetar` valida y muestra el comando en el resumen (ADR 0007). Nadie empuja a `master` ni a `develop`.

## Antes de pushear

Ver el skill [verificacion] de este repo.
