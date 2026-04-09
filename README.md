# AI Dev Agents

Pipeline de agentes para desenvolvimento de software com Claude Code. Cada fase do desenvolvimento e feita por um agente especializado, com comunicacao estruturada via contratos de handoff.

## Pipeline

```
/brainstorm ──▶ /planner ──▶ /orchestrator
                                   │
                     ┌─────────────┼─────────────┐
                     ▼             ▼             ▼
                  /coder        /coder        /coder      (Sonnet, paralelo)
                     ▼             ▼             ▼
                 /reviewer     /reviewer     /reviewer    (Opus, review)
                     ▼             ▼             ▼
                  /tester       /tester       /tester     (Sonnet, testes)
```

## Agentes

| Agente | Modelo | Papel |
|--------|--------|-------|
| **brainstorm** | Opus | Arquiteto tecnico. Discute ideias, explora codigo, propoe abordagens |
| **planner** | Opus | Cria plano detalhado, divide em tasks, monta roadmap |
| **orchestrator** | Opus | Gerencia execucao autonoma do roadmap |
| **coder** | Sonnet | Implementa tasks seguindo checklist e padroes |
| **reviewer** | Opus | Revisa codigo, verifica conformidade com task e padroes |
| **tester** | Sonnet | Roda testes, reporta resultados detalhados |

## Instalacao

```bash
git clone https://github.com/marleydiniz/ai-dev-agents.git
cd ai-dev-agents
chmod +x install.sh update.sh uninstall.sh
./install.sh
```

Isso cria symlinks em `~/.claude/agents/` e `~/.claude/contracts/`.

## Atualizacao

```bash
cd ai-dev-agents
./update.sh
```

## Desinstalacao

```bash
cd ai-dev-agents
./uninstall.sh
```

## Como Usar

### Fluxo completo

```bash
# 1. Discuta a ideia com o arquiteto
/brainstorm "Preciso de um sistema de notificacoes em tempo real"

# 2. Transforme a visao em plano + tasks + roadmap
/planner "ref: .claude/handoff/brainstorm-output.md"

# 3. Execute o roadmap (autonomo)
/orchestrator "ref: .claude/handoff/planner-output.md"
```

### Atalhos (pular etapas)

```bash
# Ir direto pro planner sem brainstorm
/planner "Preciso adicionar cache Redis distribuido"

# Rodar so o coder numa task especifica
/coder ".claude/task/task-1.1-pipeline.md"
```

## Comunicacao entre Agentes

Os agentes se comunicam via **contratos de handoff** — arquivos com formato fixo em `.claude/handoff/`.

```
~/.claude/contracts/        ← Templates (globais, deste repo)
.claude/handoff/            ← Outputs gerados (por projeto, no .gitignore)
```

Cada contrato tem frontmatter YAML com `status`, `agent`, `next`, permitindo comunicacao deterministica.

## Memoria

Cada agente aprende com as interacoes e salva conhecimento por repositorio:

```
.claude/agent-memory/
├── brainstorm/MEMORY.md    ← Decisoes arquiteturais do projeto
├── coder/MEMORY.md         ← Padroes de codigo, convencoes
├── reviewer/MEMORY.md      ← Regras de qualidade, erros recorrentes
└── tester/MEMORY.md        ← Testes frageis, configuracoes
```

As memorias sao **por projeto** — cada repositorio tem seu conhecimento acumulado.

## Configuracao por Projeto

Se um projeto precisa de comportamento especifico (ex: `mvn test` ao inves de `./gradlew test`), crie overrides em `.claude/agents/` do projeto. O local sobrepoe o global.

## Estrutura do Repo

```
ai-dev-agents/
├── agents/                 ← Definicoes dos agentes
│   ├── brainstorm.md
│   ├── planner.md
│   ├── orchestrator.md
│   ├── coder.md
│   ├── reviewer.md
│   └── tester.md
├── contracts/              ← Templates de handoff
│   ├── brainstorm-output.md
│   ├── planner-output.md
│   ├── coder-output.md
│   ├── reviewer-output.md
│   ├── tester-output.md
│   └── orchestrator-status.md
├── install.sh
├── update.sh
├── uninstall.sh
└── README.md
```

## Gitignore (no seu projeto de trabalho)

Adicione ao `.gitignore` do seu projeto:

```
# Claude Code agents
.claude/
```

Isso evita commitar handoffs, memorias, e tasks no repo da empresa.
