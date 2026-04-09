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

# Remover skills auxiliares
echo "Removendo skills auxiliares..."
for skill in "$SCRIPT_DIR/skills/"*/; do
    name=$(basename "$skill")
    skill_dir="$CLAUDE_DIR/skills/$name"
    target="$skill_dir/SKILL.md"
    if [ -L "$target" ]; then
        rm "$target"
        rmdir "$skill_dir" 2>/dev/null || true
        echo "  Removido: /$name"
    fi
done

# Remover symlinks de contratos .yaml
echo "Removendo contratos..."
for contract in "$SCRIPT_DIR/contracts/"*.yaml; do
    name=$(basename "$contract")
    target="$CLAUDE_DIR/contracts/$name"
    if [ -L "$target" ]; then
        rm "$target"
        echo "  Removido: $name"
    fi
done

# Remover symlinks de contratos .md (legado)
for contract in "$SCRIPT_DIR/contracts/"*.md; do
    if [ -f "$contract" ]; then
        name=$(basename "$contract")
        target="$CLAUDE_DIR/contracts/$name"
        if [ -L "$target" ]; then
            rm "$target"
            echo "  Removido (legado): $name"
        fi
    fi
done

# Remover MCP server
echo "Removendo MCP server..."
MCP_DIR="$CLAUDE_DIR/mcp-server"
if [ -d "$MCP_DIR" ]; then
    rm -rf "$MCP_DIR"
    echo "  Removido: mcp-server"
fi

echo ""
echo "Desinstalacao concluida!"
echo "Nota: Memorias de agentes (.claude/agent-memory/) nos projetos NAO foram removidas."
