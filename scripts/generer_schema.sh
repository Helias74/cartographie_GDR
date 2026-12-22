#!/usr/bin/env bash
# Régénère docs/schema-relationnel.svg et .png à partir du bloc Mermaid
# de docs/schema-relationnel.md (seule source du diagramme).
# Prérequis : Node.js (npx). Au premier lancement, npx télécharge
# @mermaid-js/mermaid-cli et un Chromium (~150 Mo, dans le cache npm).
# Usage, depuis la racine du dépôt : bash scripts/generer_schema.sh
set -euo pipefail

SRC="docs/schema-relationnel.md"
OUT="docs/schema-relationnel"
MMD="$(mktemp "${TMPDIR:-/tmp}/schema.XXXXXX")"

# Extraire le contenu du bloc ```mermaid ... ```
awk '/^```mermaid/{f=1;next} /^```/{f=0} f' "$SRC" > "$MMD"
if [ ! -s "$MMD" ]; then
  echo "Aucun bloc mermaid trouvé dans $SRC" >&2
  exit 1
fi

MMDC="npx --yes -p @mermaid-js/mermaid-cli@11 mmdc"
$MMDC -i "$MMD" -o "$OUT.svg" -b white
$MMDC -i "$MMD" -o "$OUT.png" -b white -s 2

echo "Écrit : $OUT.svg, $OUT.png"
