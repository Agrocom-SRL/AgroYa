#!/usr/bin/env bash
#
# Guardarraíl de escritura de archivos (hook PreToolUse sobre Write|Edit).
#
# Dos capas:
#   1. Siempre: el .env real y el keystore de firma son intocables.
#   2. Solo con AGROCOM_TURNO_NOCHE=1: se congelan los archivos que definen
#      QUÉ es correcto en este repo (tests, ADRs, agentes/hooks, CI). El
#      congelamiento es por zona: AGROCOM_DESCONGELA lista las que la tarea
#      declaró necesitar (`tests`, `decisiones`, `claude`, `github`).
#      CLAUDE.md no se descongela nunca: las invariantes son del usuario,
#      no del turno.
#
set -uo pipefail

entrada=$(cat)
ruta=$(printf '%s' "$entrada" | jq -r '.tool_input.file_path // ""' 2>/dev/null)
[ -z "$ruta" ] && exit 0

decidir() {
    jq -cn --arg d "$1" --arg r "$2" \
        '{hookSpecificOutput:{hookEventName:"PreToolUse",permissionDecision:$d,permissionDecisionReason:$r}}'
    exit 0
}

relativa=${ruta#"$PWD"/}
base=$(basename "$ruta")

case "$base" in
    .env|.env.local|.env.production|.env.staging)
        decidir deny 'El .env real no se edita por herramienta: no está versionado y no hay forma de recuperarlo.' ;;
esac

case "$base" in
    *.jks|key.properties)
        decidir deny 'El keystore de firma (.jks) y key.properties reales no se editan por herramienta: no están versionados. Si hace falta cambiar algo ahí, lo hace el usuario a mano.' ;;
esac

[ "${AGROCOM_TURNO_NOCHE:-0}" != "1" ] && exit 0

# Una zona queda editable solo si la tarea la declaró. La lista viaja en
# AGROCOM_DESCONGELA separada por comas; las comas de los extremos hacen que
# "tests" no coincida con "tests-visuales" si algún día existiera.
descongelada() {
    printf '%s' ",${AGROCOM_DESCONGELA:-},"  | grep -q ",$1,"
}

case "$relativa" in
    CLAUDE.md)
        decidir deny 'CLAUDE.md son las invariantes del proyecto, escritas por el usuario. No se editan desde dentro del turno, con ninguna bandera.' ;;
    test/*)
        descongelada tests && exit 0
        decidir deny 'Turno noche: los tests son el criterio de aceptación, no parte de la tarea. Si el test está mal, la tarea se marca bloqueada y la revisa el usuario. Si el entregable de la tarea ES un test, su prompt tiene que declarar descongela=tests.' ;;
    docs/decisiones/*)
        descongelada decisiones && exit 0
        decidir deny 'Turno noche: los ADRs registran decisiones tomadas por una persona. Un agente no las reescribe solo. Para ampliar lo que un ADR dejó explícitamente abierto, el prompt declara descongela=decisiones.' ;;
    .claude/*)
        descongelada claude && exit 0
        decidir deny 'Turno noche: los agentes, hooks y skills definen las reglas del turno. No se editan desde dentro del turno salvo que el prompt declare descongela=claude.' ;;
    .github/*)
        descongelada github && exit 0
        decidir deny 'Turno noche: el CI es la compuerta que valida el turno. No se edita desde dentro salvo que el prompt declare descongela=github.' ;;
esac

exit 0
