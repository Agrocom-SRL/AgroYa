#!/usr/bin/env bash
# bin/bump-version.sh — sube la versión SemVer y el versionCode de pubspec.yaml.
#
# Uso: bin/bump-version.sh {major|minor|patch}
#
# Lee `version: X.Y.Z+N` del pubspec.yaml del directorio actual, calcula la
# versión nueva según el tipo y la escribe con N+1 (el versionCode de Android
# siempre crece y nunca se reutiliza). Imprime la versión nueva como
# `X.Y.Z+N`, sin prefijo: el tag `vX.Y.Z` lo crea .github/workflows/etiquetar.yml
# sobre master (ADR 0007). Sale con 1 y un mensaje en stderr si algo falla.
#
# Portable: corre igual con el sed/awk de macOS y de Linux (CI).

set -euo pipefail

BUMP_TYPE="${1:-patch}"
PUBSPEC_YAML="pubspec.yaml"

case "$BUMP_TYPE" in
  major|minor|patch) ;;
  *)
    echo "Error: el tipo debe ser major, minor o patch (recibido: $BUMP_TYPE)" >&2
    exit 1
    ;;
esac

if [[ ! -f "$PUBSPEC_YAML" ]]; then
  echo "Error: no se encontró $PUBSPEC_YAML" >&2
  exit 1
fi

CURRENT_VERSION=$(grep -E '^version:' "$PUBSPEC_YAML" | head -n 1 | sed -E 's/^version:[[:space:]]*//; s/[[:space:]]*$//')
if [[ ! "$CURRENT_VERSION" =~ ^([0-9]+)\.([0-9]+)\.([0-9]+)\+([0-9]+)$ ]]; then
  echo "Error: la versión de $PUBSPEC_YAML no tiene la forma X.Y.Z+N (actual: '$CURRENT_VERSION')" >&2
  exit 1
fi
MAJOR=${BASH_REMATCH[1]}
MINOR=${BASH_REMATCH[2]}
PATCH=${BASH_REMATCH[3]}
CURRENT_VERSIONCODE=${BASH_REMATCH[4]}

case "$BUMP_TYPE" in
  major) MAJOR=$((MAJOR + 1)); MINOR=0; PATCH=0 ;;
  minor) MINOR=$((MINOR + 1)); PATCH=0 ;;
  patch) PATCH=$((PATCH + 1)) ;;
esac

NEW_VERSIONCODE=$((CURRENT_VERSIONCODE + 1))
NEW_VERSION="$MAJOR.$MINOR.$PATCH+$NEW_VERSIONCODE"

# Reemplaza solo la primera línea `version:` y escribe por archivo temporal
# (sed -i difiere entre macOS y Linux).
TMP=$(mktemp "${TMPDIR:-/tmp}/pubspec.XXXXXX")
trap 'rm -f "$TMP"' EXIT
awk -v nueva="$NEW_VERSION" '
  !hecho && /^version:/ { print "version: " nueva; hecho = 1; next }
  { print }
' "$PUBSPEC_YAML" > "$TMP"
cat "$TMP" > "$PUBSPEC_YAML"

UPDATED_VERSION=$(grep -E '^version:' "$PUBSPEC_YAML" | head -n 1 | sed -E 's/^version:[[:space:]]*//; s/[[:space:]]*$//')
if [[ "$UPDATED_VERSION" != "$NEW_VERSION" ]]; then
  echo "Error: no se pudo escribir la versión en $PUBSPEC_YAML (esperada $NEW_VERSION, quedó $UPDATED_VERSION)" >&2
  exit 1
fi

echo "$NEW_VERSION"
