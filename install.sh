#!/bin/bash
set -e

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
CLAUDE_DIR="$HOME/.claude"

echo "=== AI Dev Agents - Install ==="
echo ""

# Criar diretorios se nao existem
mkdir -p "$CLAUDE_DIR/contracts"
mkdir -p "$CLAUDE_DIR/skills"

# Linkar agentes como skills
echo "Linkando agentes (skills)..."
for agent in "$SCRIPT_DIR/agents/"*.md; do
    name=$(basename "$agent" .md)
    skill_dir="$CLAUDE_DIR/skills/$name"
    target="$skill_dir/SKILL.md"
    mkdir -p "$skill_dir"
    if [ -L "$target" ]; then
        rm "$target"
    fi
    ln -s "$agent" "$target"
    echo "  /$name -> $target"
done

# Linkar skills auxiliares
echo "Linkando skills auxiliares..."
for skill in "$SCRIPT_DIR/skills/"*/; do
    name=$(basename "$skill")
    skill_target_dir="$CLAUDE_DIR/skills/$name"
    # Symlink do diretorio INTEIRO do skill — suporta skills multi-arquivo (assets/, references/),
    # nao so o SKILL.md. Retrocompativel com skills de 1 arquivo.
    if [ -L "$skill_target_dir" ]; then rm "$skill_target_dir"; fi
    if [ -d "$skill_target_dir" ] && [ ! -L "$skill_target_dir" ]; then rm -rf "$skill_target_dir"; fi
    ln -s "${skill%/}" "$skill_target_dir"
    echo "  /$name -> $skill_target_dir"
done

# Limpar contratos .md antigos (migracao pra YAML)
echo "Limpando contratos .md antigos..."
for old_contract in "$CLAUDE_DIR/contracts/"*-output.md "$CLAUDE_DIR/contracts/"*-status.md; do
    if [ -L "$old_contract" ]; then
        rm "$old_contract"
        echo "  Removido (legado): $(basename "$old_contract")"
    fi
done

# Remove symlinks orfaos de versoes anteriores
if [ -L "$HOME/.claude/contracts/explorer-output.yaml" ] || [ -e "$HOME/.claude/contracts/explorer-output.yaml" ]; then
    rm -f "$HOME/.claude/contracts/explorer-output.yaml"
    echo "  Removido symlink orfao de versao anterior: explorer-output.yaml"
fi

# Linkar contratos
echo "Linkando contratos..."
for contract in "$SCRIPT_DIR/contracts/"*.yaml; do
    name=$(basename "$contract")
    target="$CLAUDE_DIR/contracts/$name"
    if [ -L "$target" ]; then rm "$target"; fi
    ln -s "$contract" "$target"
    echo "  $name -> $target"
done

# Configurar permissoes globais para pastas dos agentes
echo "Configurando permissoes globais..."
SETTINGS_FILE="$CLAUDE_DIR/settings.json"
AGENT_PERMISSIONS=(
    "Edit"
    "Write"
    "Bash"
    "mcp__pg-reader__query"
    "mcp__pg-reader__list_tables"
    "mcp__pg-reader__describe_table"
    "mcp__pg-writer__pg_execute"
    "mcp__pg-writer__pg_migrate"
    "mcp__pg-writer__pg_seed"
)

if [ -f "$SETTINGS_FILE" ]; then
    # Mergear permissoes no settings existente
    if command -v node >/dev/null 2>&1; then
        node -e "
const fs = require('fs');
const settings = JSON.parse(fs.readFileSync('$SETTINGS_FILE', 'utf8'));
if (!settings.permissions) settings.permissions = {};
if (!settings.permissions.allow) settings.permissions.allow = [];
const newPerms = $(printf '%s\n' "${AGENT_PERMISSIONS[@]}" | node -e "
    const lines = require('fs').readFileSync('/dev/stdin','utf8').trim().split('\n');
    console.log(JSON.stringify(lines));
");
for (const p of newPerms) {
    if (!settings.permissions.allow.includes(p)) {
        settings.permissions.allow.push(p);
    }
}
fs.writeFileSync('$SETTINGS_FILE', JSON.stringify(settings, null, 2) + '\n');
"
        echo "  Permissoes mergeadas em $SETTINGS_FILE"
    else
        echo "  AVISO: Node.js nao encontrado. Adicione manualmente as permissoes ao $SETTINGS_FILE"
    fi
else
    # Criar settings.json com permissoes
    cat > "$SETTINGS_FILE" << 'SETTINGS_EOF'
{
  "permissions": {
    "allow": [
      "Edit",
      "Write",
      "Bash",
      "mcp__pg-reader__query",
      "mcp__pg-reader__list_tables",
      "mcp__pg-reader__describe_table",
      "mcp__pg-writer__pg_execute",
      "mcp__pg-writer__pg_migrate",
      "mcp__pg-writer__pg_seed"
    ]
  }
}
SETTINGS_EOF
    echo "  Permissoes criadas em $SETTINGS_FILE"
fi

# Build do MCP writer server
echo "Instalando MCP writer server..."
if command -v node >/dev/null 2>&1; then
    cd "$SCRIPT_DIR/mcp-server"
    npm install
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
echo "  /explorer     - Mapeamento de codebase (Opus)"
echo "  /brainstorm   - Arquiteto tecnico (Opus)"
echo "  /arquiteto    - Detalhamento tecnico (Opus)"
echo "  /planner      - Planejador (Sonnet)"
echo "  /orchestrator - Gerenciador de execucao (Opus)"
echo "  /coder        - Implementador (Sonnet)"
echo "  /reviewer     - Code review (Opus)"
echo "  /tester       - Validacao (Sonnet)"
echo "  /resumer      - Consolidacao e limpeza (Sonnet)"
echo ""
echo "Skills disponiveis:"
echo "  /db-setup     - Configurar PostgreSQL no projeto"
echo ""
echo "─────────────────────────────────────────────────────────────"
echo "Integracao opcional com Repowise"
echo "─────────────────────────────────────────────────────────────"
echo ""
echo "  O agente /explorer pode usar repowise (https://github.com/repowise-dev/repowise)"
echo "  para indexacao de grafo, hotspots de churn e ownership — torna a knowledge"
echo "  base do projeto significativamente mais rica e habilita update incremental"
echo "  real quando o codigo muda."
echo ""
echo "  Para habilitar (recomendado para projetos grandes):"
echo ""
echo "    python3 -m venv ~/code-brain/.venv"
echo "    source ~/code-brain/.venv/bin/activate"
echo "    pip install repowise"
echo ""
echo "  Adicione um alias ao ~/.zshrc ou ~/.bashrc para ativacao rapida:"
echo ""
echo "    alias repowise-on='source ~/code-brain/.venv/bin/activate'"
echo ""
echo "  O /explorer detecta automaticamente se repowise esta disponivel e"
echo "  oferece configuracao no primeiro uso. Sem repowise, o explorer funciona"
echo "  normalmente com greps tradicionais (update incremental mais limitado)."
echo ""
echo "Para atualizar: ./update.sh"
echo "Para desinstalar: ./uninstall.sh"
