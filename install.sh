#!/bin/bash
set -e

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
CLAUDE_DIR="$HOME/.claude"

echo "=== AI Dev Agents - Install ==="
echo ""

# Criar diretorios se nao existem
mkdir -p "$CLAUDE_DIR/agents"
mkdir -p "$CLAUDE_DIR/contracts"

# Linkar agentes
echo "Linkando agentes..."
for agent in "$SCRIPT_DIR/agents/"*.md; do
    name=$(basename "$agent")
    target="$CLAUDE_DIR/agents/$name"
    if [ -L "$target" ]; then
        rm "$target"
    fi
    ln -s "$agent" "$target"
    echo "  $name -> $target"
done

# Linkar contratos
echo "Linkando contratos..."
for contract in "$SCRIPT_DIR/contracts/"*.md; do
    name=$(basename "$contract")
    target="$CLAUDE_DIR/contracts/$name"
    if [ -L "$target" ]; then
        rm "$target"
    fi
    ln -s "$contract" "$target"
    echo "  $name -> $target"
done

echo ""
echo "Instalacao concluida!"
echo ""
echo "Agentes disponiveis:"
echo "  /brainstorm  - Arquiteto tecnico (Opus)"
echo "  /planner     - Planejador (Opus)"
echo "  /orchestrator - Gerenciador de execucao (Opus)"
echo "  /coder       - Implementador (Sonnet)"
echo "  /reviewer    - Code review (Opus)"
echo "  /tester      - Validacao (Sonnet)"
echo ""
echo "Para atualizar: ./update.sh"
echo "Para desinstalar: ./uninstall.sh"
