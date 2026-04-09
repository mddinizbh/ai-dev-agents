# AI Dev Agents

Pipeline de agentes para desenvolvimento de software com Claude Code. Cada fase do desenvolvimento e feita por um agente especializado, com comunicacao estruturada via contratos de handoff em YAML.

## Guia de Instalacao no Projeto

### 1. Instalar o framework (uma vez por maquina)

```bash
git clone https://github.com/marleydiniz/ai-dev-agents.git
cd ai-dev-agents
chmod +x install.sh update.sh uninstall.sh
./install.sh
```

Isso instala:
- Skills dos agentes em `~/.claude/skills/`
- Contratos YAML em `~/.claude/contracts/`
- MCP writer server em `~/.claude/mcp-server/` (requer Node.js)
- Skill `/db-setup` para configuracao de PostgreSQL

### 2. Configurar no seu projeto de trabalho

```bash
cd seu-projeto
```

**Adicione ao `.gitignore`** do projeto:
```
# Claude Code agents
.claude/
```

**Configure PostgreSQL** (se o projeto usa banco):
```bash
/db-setup
# Responda as perguntas (connection string, permissoes)
# Reinicie o Claude Code apos a configuracao
```

### 3. Comecar a usar

```bash
# Explorar o projeto (opcional, recomendado na primeira vez)
/explorer

# Discutir uma ideia com o arquiteto
/brainstorm "ref: .claude/handoff/explorer/explorer-output.yaml — sua ideia aqui"

# Ou ir direto pro planejamento
/planner "Preciso adicionar cache Redis distribuido"
```

### 4. Atualizar o framework

```bash
cd ai-dev-agents
./update.sh
```

### 5. Desinstalar

```bash
cd ai-dev-agents
./uninstall.sh
```

## Pipeline

```
                /explorer                                 (Opus, mapeamento — opcional)
                     │
                     ▼ (ref opcional)
/brainstorm ──▶ /planner ──▶ /orchestrator
                                   │
                     ┌─────────────┼─────────────┐
                     ▼             ▼             ▼
                  /coder        /coder        /coder      (Sonnet, paralelo)
                     ▼             ▼             ▼
                 /reviewer     /reviewer     /reviewer    (Opus, review)
                     ▼             ▼             ▼
                  /tester       /tester       /tester     (Sonnet, testes)
                     │             │             │
                     └─────────────┼─────────────┘
                                   ▼
                              /resumer                    (Sonnet, consolidacao)
```

## Agentes

| Agente | Modelo | Papel |
|--------|--------|-------|
| **explorer** | Opus | Mapeia codebase: stack, patterns, endpoints, fluxos, consumidores, produtores |
| **brainstorm** | Opus | Arquiteto tecnico. Discute ideias, explora codigo, propoe abordagens |
| **planner** | Opus | Cria plano detalhado, divide em tasks, monta roadmap |
| **orchestrator** | Opus | Gerencia execucao autonoma do roadmap |
| **coder** | Sonnet | Implementa tasks seguindo checklist e padroes |
| **reviewer** | Opus | Revisa codigo, verifica conformidade com task e padroes |
| **tester** | Sonnet | Roda testes, reporta resultados detalhados |
| **resumer** | Sonnet | Consolida handoffs e tasks num resumo, limpa intermediarios |

## Como Usar

### Fluxo completo

```bash
# 0. (Opcional) Mapeie o projeto primeiro
/explorer
# Gera .claude/handoff/explorer/explorer-output.yaml

# 1. Discuta a ideia com o arquiteto (pode referenciar o explorer)
/brainstorm "ref: .claude/handoff/explorer/explorer-output.yaml — Preciso de um sistema de notificacoes em tempo real"

# 2. O brainstorm gera uma sessao (ex: "notificacoes-realtime")
#    e salva em .claude/handoff/notificacoes-realtime/brainstorm-output.yaml

# 3. Transforme a visao em plano + tasks + roadmap
/planner "ref: .claude/handoff/notificacoes-realtime/brainstorm-output.yaml"

# 4. Execute o roadmap (autonomo — inclui resumer ao final)
/orchestrator "ref: .claude/handoff/notificacoes-realtime/planner-output.yaml"
```

### Atalhos (pular etapas)

```bash
# Explorar so um modulo especifico
/explorer "src/auth/"
# Gera .claude/handoff/explorer-auth/explorer-output.yaml

# Ir direto pro planner sem brainstorm (ele gera o session name)
/planner "Preciso adicionar cache Redis distribuido"

# Rodar so o coder numa task especifica
/coder ".claude/task/minha-sessao/task-1.1-pipeline.md"
```

## Organizacao por Sessao

Cada execucao do pipeline e organizada numa **sessao** com nome semantico (slug kebab-case). O brainstorm gera o nome automaticamente.

```
.claude/
├── handoff/
│   └── minha-sessao/                  # durante execucao
│       ├── brainstorm-output.yaml
│       ├── planner-output.yaml
│       ├── orchestrator-status.yaml
│       └── task-1.1/
│           ├── coder-output.yaml
│           ├── reviewer-output.yaml
│           └── tester-output.yaml
│
│   └── minha-sessao/                  # apos resumer
│       └── resumo-final.md            # unico arquivo restante
│
├── task/
│   └── minha-sessao/                  # durante execucao
│       ├── roadmap-tasks.md
│       └── task-1.1-nome.md
│
│   └── minha-sessao/                  # apos resumer
│       └── resumo-tasks.md            # unico arquivo restante
│
└── agent-memory/
    └── brainstorm/
        ├── MEMORY.md                  # indice raiz (todas as sessoes)
        └── minha-sessao/              # memorias dessa sessao
            └── decisoes.md
```

**Limpeza:** Pra limpar uma sessao, basta deletar as subpastas:
```bash
rm -rf .claude/handoff/minha-sessao/ .claude/task/minha-sessao/
```

## Comunicacao entre Agentes

Os agentes se comunicam via **contratos de handoff** — arquivos YAML com formato fixo organizados por sessao.

```
~/.claude/contracts/        ← Templates YAML (globais, deste repo)
.claude/handoff/<session>/  ← Outputs gerados (por projeto, no .gitignore)
```

Cada contrato tem campos como `status`, `agent`, `next`, `session`, permitindo comunicacao deterministica.

## Memoria

Cada agente aprende com as interacoes e salva conhecimento por repositorio, organizado por sessao:

```
.claude/agent-memory/
├── brainstorm/
│   ├── MEMORY.md                  ← Indice raiz (agrupa por sessao)
│   ├── minha-sessao/              ← Memorias da sessao
│   │   └── decisoes.md
│   └── user-context.md            ← Memorias gerais
├── coder/
│   ├── MEMORY.md
│   └── minha-sessao/
│       └── padroes-codigo.md
├── reviewer/MEMORY.md
└── tester/MEMORY.md
```

Formato do MEMORY.md raiz:
```markdown
## Sessao: minha-sessao
- [Decisoes](minha-sessao/decisoes.md) — Decisoes arquiteturais

## Geral
- [Contexto do usuario](user-context.md) — Perfil e preferencias
```

## Estrutura do Repo

```
ai-dev-agents/
├── agents/                 ← Definicoes dos agentes
│   ├── explorer.md
│   ├── brainstorm.md
│   ├── planner.md
│   ├── orchestrator.md
│   ├── coder.md
│   ├── reviewer.md
│   ├── tester.md
│   └── resumer.md
├── contracts/              ← Templates de handoff (YAML)
│   ├── explorer-output.yaml
│   ├── brainstorm-output.yaml
│   ├── planner-output.yaml
│   ├── coder-output.yaml
│   ├── reviewer-output.yaml
│   ├── tester-output.yaml
│   ├── orchestrator-status.yaml
│   └── resumer-output.yaml
├── mcp-server/             ← MCP writer server (TypeScript)
│   ├── package.json
│   ├── tsconfig.json
│   └── src/index.ts
├── skills/                 ← Skills auxiliares
│   └── db-setup/
│       └── SKILL.md
├── templates/              ← Templates de configuracao
│   ├── mcp.json.template
│   └── pipeline-schema.sql
├── install.sh
├── update.sh
├── uninstall.sh
└── README.md
```
