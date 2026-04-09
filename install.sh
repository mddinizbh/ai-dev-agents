#!/bin/bash
set -e

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
CLAUDE_DIR="$HOME/.claude"

echo "=== AI Dev Agents - Install ==="
echo ""

# Criar diretorios se nao existem
mkdir -p "$CLAUDE_DIR/agents"
mkdir -p "$CLAUDE_DIR/contracts"
mkdir -p "$CLAUDE_DIR/skills"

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

# Linkar skills auxiliares
echo "Linkando skills auxiliares..."
for skill in "$SCRIPT_DIR/skills/"*/; do
    name=$(basename "$skill")
    skill_target_dir="$CLAUDE_DIR/skills/$name"
    target="$skill_target_dir/SKILL.md"
    mkdir -p "$skill_target_dir"
    if [ -L "$target" ]; then rm "$target"; fi
    ln -s "$skill/SKILL.md" "$target"
    echo "  /$name -> $target"
done

# Limpar contratos .md antigos (migracao pra YAML)
echo "Limpando contratos .md antigos..."
for old_contract in "$CLAUDE_DIR/contracts/"*-output.md "$CLAUDE_DIR/contracts/"*-status.md; do
    if [ -L "$old_contract" ]; then
        rm "$old_contract"
        echo "  Removido (legado): $(basename "$old_contract")"
    fi
done

# Linkar contratos
echo "Linkando contratos..."
for contract in "$SCRIPT_DIR/contracts/"*.yaml; do
    name=$(basename "$contract")
    target="$CLAUDE_DIR/contracts/$name"
    if [ -L "$target" ]; then rm "$target"; fi
    ln -s "$contract" "$target"
    echo "  $name -> $target"
done

# Build do MCP writer server
echo "Instalando MCP writer server..."
if command -v node >/dev/null 2>&1; then
    cd "$SCRIPT_DIR/mcp-server"
    npm install --production
    npx tsc
    MCP_DIR="$CLAUDE_DIR/mcp-server"
    mkdir -p "$MCP_DIR"
    if [ -L "$MCP_DIR/dist" ]; then rm "$MCP_DIR/dist"; fi
    ln -s "$SCRIPT_DIR/mcp-server/dist" "$MCP_DIR/dist"
    if [ -L "$MCP_DIR/node_modules" ]; then rm "$MCP_DIR/node_modules"; fi
    ln -s "$SCRIPT_DIR/mcp-server/node_modules" "$MCP_DIR/node_modules"
    if [ -L "$MCP_DIR/package.json" ]; then rm "$MCP_DIR/package.json"; fi
    ln -s "$SCRIPT_DIR/mcp-server/package.json" "$MCP_DIR/package.json"
    cd "$SCRIPT_DIR"
    echo "  MCP writer server instalado em $MCP_DIR"
else
    echo "  AVISO: Node.js nao encontrado. MCP writer server nao foi instalado."
    echo "  Instale Node.js e rode install.sh novamente para habilitar acesso ao banco."
fi

echo ""
echo "Instalacao concluida!"
echo ""
echo "Agentes disponiveis:"
echo "  /brainstorm   - Arquiteto tecnico (Opus)"
echo "  /planner      - Planejador (Opus)"
echo "  /orchestrator - Gerenciador de execucao (Opus)"
echo "  /coder        - Implementador (Sonnet)"
echo "  /reviewer     - Code review (Opus)"
echo "  /tester       - Validacao (Sonnet)"
echo ""
echo "Skills disponiveis:"
echo "  /db-setup     - Configurar PostgreSQL no projeto"
echo ""
echo "Para atualizar: ./update.sh"
echo "Para desinstalar: ./uninstall.sh"
