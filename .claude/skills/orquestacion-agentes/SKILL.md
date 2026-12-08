---
name: orquestacion-agentes
description: Cómo el hilo principal orquesta el trabajo en agrocom-field con agentes en segundo plano — roles, modelo por complejidad (haiku, sonnet, opus), paralelismo sin choques, ciclo por función, plantilla de brief y reporte final. Usar cuando el usuario pida una función nueva, un arreglo o varios cambios a la vez.
---

# Orquestación de agentes

## Roles

- **Hilo principal (Opus) = orquestador.** Diagnostica lo justo, escribe briefs, decide modelo y orden, revisa diffs, integra resultados y reporta. **No escribe código, pruebas ni goldens.** Reparte el trabajo, resuelve conflictos, commitea lo que dejan los agentes en la carpeta principal y abre esos PR.
- **Todo el trabajo lo hacen agentes en segundo plano** (`run_in_background`), con los roles de `docs/gestion/agentes-por-funcionalidad.md`: desarrollador → probador → corrector (solo si hay fallos). Cuando corresponda se usan los especializados de `.claude/agents/` (`negociacion-ofertas`, `confianza-seguridad`, `qa-visual`, `distribucion-flutter`…; ver `.claude/agents/README.md`).

## Modelo por complejidad

| Modelo | Cuándo | Ejemplos de este repo |
|---|---|---|
| `haiku` | Mecánico y acotado | Probador que corre una lista dada de pruebas; textos y l10n; renombres; docs cortas; builds e instalación del APK; estado de PR/CI |
| `sonnet` | Implementación normal | Una pantalla, un caso de uso, un repositorio; corrector con fallos no triviales; cambios de CI |
| `opus` | Solo el orquestador, o un caso excepcional justificado en el brief | Diseño transversal; lo marcado en CLAUDE.md «Qué no delegar sin revisión línea por línea» |

- Lo de «Qué no delegar» (identidad y selfie, rescisión y penalización, «Trabajo terminado», tokens, ubicación, datos de contacto, eliminación de cuenta, negociación con red): el desarrollador puede ser `sonnet`, pero el orquestador **revisa el diff línea por línea** antes de commitear.
- Si un agente falla dos veces la misma tarea, se sube un nivel de modelo; a la tercera vuelta se detiene y se avisa a una persona.

## Paralelismo sin choques

- **Un solo cambio:** carpeta principal, en su rama, sin worktree (el usuario lo sigue con `flutter run` y hot reload desde ahí). **Varias funciones independientes:** un worktree y una rama por función (`isolation: worktree`).
- **Por archivos:** dos agentes nunca editan el mismo archivo. Si dos funciones tocan el mismo archivo de `nucleo/`, van en serie.
- **Pruebas:** todo comando pesado (`flutter test`, `flutter analyze`, `build_runner`, builds) pasa por `bin/probar`, que da turno con candado. Cada probador corre solo la lista de su función (`bin/tests-afectados --listar`, luego por ruta de archivo, nunca carpetas).
  - Listas disjuntas pueden probarse en paralelo solo cuando `bin/probar` admita más de un turno (`PROBAR_TURNOS`). Esa variable aún no existe en el repo: el valor vigente es un turno y se está agregando; hasta entonces las pruebas se encolan.
  - Si las funciones comparten pruebas o `nucleo/` central, un solo probador las corre juntas, una vez.
- `flutter run` en el teléfono no toma turno de `bin/probar`.

## Cada agente en worktree termina con su PR

Al acabar su cambio, el agente en worktree hace push de su rama y abre el PR con `gh pr create` contra `develop`. El brief lo dice siempre y el agente reporta la URL.

## Integración local

- El orquestador mantiene en la carpeta principal (`/Users/miguel/Applications/Flutter/AgroYa`) la rama `integracion/local` = `origin/develop` + todos los PR abiertos fusionados (`git merge --no-edit origin/<rama>`, tras `git fetch`). Sirve para detectar conflictos entre ramas antes de `develop` y para que el dueño pruebe todo junto en el teléfono (`flutter run` desde esa carpeta).
- `integracion/local` nunca se empuja ni se abre como PR.
- Un conflicto se corrige en la rama de su PR (que deje de tocar lo que otra rama borra o cambia, o se rebasa), no en `integracion/local`; después se rehace la integración.
- Cuando un PR se fusiona, `integracion/local` se recrea desde `origin/develop` con los PR que siguen abiertos.

## Cambios en la API

Si una función necesita cambios en la API `agroya-web` (clon `/Applications/MAMP/htdocs/agroya-web`), el orquestador encarga el cambio: el agente trabaja en un worktree de ese repo (`git worktree add ../agroya-web-<tema> -b feature/<tema> origin/develop`), sigue el `CLAUDE.md` y el flujo de ese repo, y abre su PR allí. La app consume el contrato cuando ese PR se fusiona.

## Ciclo por función

1. **Brief** (objetivo, archivos, criterio de aceptación ejecutable, rama, modelo).
2. **Desarrollador** → código, pruebas propias, formato y análisis limpios; actualiza `README.md` y el README por app (ADR 0033) si la función es nueva o se retira; entrega rama, archivos y pruebas.
3. **Probador** → corre solo esa lista; informa verde o fallos exactos.
4. **Corrector** solo con fallos; el probador repite lo que falló.
5. **Orquestador revisa el diff** (línea por línea en lo crítico).
6. **Commit** en español, imperativo, sin punto final y sin `Co-Authored-By`; **PR contra `develop`**, abierto por el agente si trabajó en worktree y por el orquestador si quedó en la carpeta principal.
7. `auto-merge` integra con squash al quedar `flutter-tests` en verde, para cualquier rama `feature/*`, `fix/*` o `bugfix/*`. Si el PR toca una ruta de `.github/rutas-criticas.txt`, lo fusiona el dueño. Ver `flujo-git-pr` y `verificacion`.

## Plantilla de brief

```
Función: <nombre corto>
Rama: feature/<nombre>   (desde origin/develop; worktree: sí/no)
Modelo: haiku | sonnet   Rol: desarrollador | probador | corrector
Objetivo: <qué debe poder hacer el usuario, en una frase>
Archivos a tocar: <rutas>   No tocar: <rutas>
Lee antes: CLAUDE.md, DESIGN.md (si hay UI), <ADR o plan>
Criterio de aceptación: <comando o prueba que lo evalúa>
Entrega: rama, commits, lista de archivos tocados, lista de pruebas propias y README actualizado si aplica. Si trabaja en worktree: push y `gh pr create` contra `develop`, y reporta la URL. Sin worktree no abre el PR.
```

## Reporte final al usuario

- Qué se hizo, por función, y en qué rama.
- Pruebas propias corridas y su resultado (nunca «toda la suite»).
- PR (URL) y estado del CI o del auto-merge; rutas críticas que esperan al dueño.
- Pendientes, riesgos y decisiones que le tocan a él.
