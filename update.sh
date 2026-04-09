#!/bin/bash
set -e

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
CLAUDE_DIR="$HOME/.claude"

echo "=== AI Dev Agents - Update ==="
echo ""

# Pull latest
echo "Atualizando repositorio..."
cd "$SCRIPT_DIR"
git pull

# Limpeza de contratos .md antigos (migracao pre-YAML)
echo ""
echo "Limpando contratos .md antigos (se houver)..."
for old_contract in "$CLAUDE_DIR/contracts/"*-output.md "$CLAUDE_DIR/contracts/"*-status.md; do
    if [ -L "$old_contract" ]; then
        rm "$old_contract"
        echo "  Removido (legado): $(basename "$old_contract")"
    fi
done

# Re-instalar (re-cria symlinks)
echo ""
bash "$SCRIPT_DIR/install.sh"
