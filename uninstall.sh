#!/bin/bash
set -e

CLAUDE_DIR="$HOME/.claude"
SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"

echo "=== AI Dev Agents - Uninstall ==="
echo ""

# Remover symlinks de agentes
echo "Removendo agentes..."
for agent in "$SCRIPT_DIR/agents/"*.md; do
    name=$(basename "$agent")
    target="$CLAUDE_DIR/agents/$name"
    if [ -L "$target" ]; then
        rm "$target"
        echo "  Removido: $name"
    fi
done

# Remover symlinks de contratos
echo "Removendo contratos..."
for contract in "$SCRIPT_DIR/contracts/"*.md; do
    name=$(basename "$contract")
    target="$CLAUDE_DIR/contracts/$name"
    if [ -L "$target" ]; then
        rm "$target"
        echo "  Removido: $name"
    fi
done

echo ""
echo "Desinstalacao concluida!"
echo "Nota: Memorias de agentes (.claude/agent-memory/) nos projetos NAO foram removidas."
