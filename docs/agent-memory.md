# Agent Memory — Ontologia e Uso

Este documento explica o que mora em `.claude/agent-memory/<agent>/` em cada projeto que usa o framework `ai-dev-agents`.

> Nota: o diretorio `.claude/` esta no `.gitignore` deste repo (e dos projetos cobaia). Por isso este README mora em `docs/agent-memory.md`, e nao dentro de `.claude/agent-memory/README.md`.

## O que e agent memory

Memoria permanente de cada agente, organizada por projeto. Guarda conhecimento **sobre COMO operar** — nao sobre fatos do codigo.

## Onde mora cada tipo de conhecimento

| Categoria | Mora em | Caracteristica | Exemplo |
|---|---|---|---|
| **Fato sobre o codigo** (regeneravel) | `.claude/explorer/` (auto-gerado) | Pode ser reconstruido do codigo-fonte | "ProjetoX usa Spring Boot 3.2" |
| **Observacao duravel sobre o projeto** (nao regeneravel) | `.claude/explorer/insights/` | Nao sai do codigo sozinho, precisa de humano | "JwtFilter tem comportamento nao obvio com refresh token" |
| **Estado efemero da sessao** | `.claude/handoff/<session>/` | Morre no fim da sessao via resumer | "Brainstorm decidiu usar Redis nessa feature especifica" |
| **Conhecimento sobre usuario/processo** (duravel, por agente) | `.claude/agent-memory/<agent>/` | Sobre COMO operar, nao sobre fatos do codigo | "Usuario prefere direcionamento frank, sem hedging" |
| **Conhecimento sobre como o agente opera neste projeto** | `.claude/agent-memory/<agent>/` | Padroes de operacao especificos deste projeto | "Reviewer aceita codigo sem teste unitario se tiver integration test" |

**Principio central**: `agent-memory/` guarda conhecimento **sobre COMO operar**, nao **fatos do codigo**. Qualquer fato regeneravel pertence ao explorer, nao a memoria do agente.

## O que VAI em agent-memory

- Preferencias do usuario sobre comunicacao/estilo/abordagem
- Padroes de decisao recorrentes do usuario (ex: "sempre prefere Redis")
- Armadilhas operacionais especificas do projeto (ex: rodar migration antes de teste quebra setup)
- Correcoes recebidas do usuario que indicam padrao
- Convencoes de trabalho especificas deste projeto (ex: "sempre revisar testes antes de logica")

## O que NAO vai em agent-memory

- **Fatos sobre o codigo** -> vai pra `.claude/explorer/` (regeneravel pelo `/explorer`)
- **Observacoes duraveis sobre o projeto** -> vai pra `.claude/explorer/insights/` (nao regeneravel mas sobre o codigo)
- **Decisoes desta sessao especifica** -> vai pro handoff em `.claude/handoff/<session>/` (efemero, limpo pelo resumer)

## Como e populado

Pelo **Memory Check Obrigatorio** que cada agente executa ao final da sessao. O agente passa por perguntas concretas; se alguma bater, salva memoria; se nenhuma bater, reporta "Memory check: nenhuma memoria nova nesta sessao."

Cada agente tem 3 perguntas comuns (preferencia do usuario, correcao recebida, armadilha do projeto) + 2 perguntas especificas do seu papel — total 5 perguntas por sessao.

## Casos especiais

- **Explorer**: nao guarda fatos do codigo aqui (esses vao em `.claude/explorer/`). Mas usa `agent-memory/explorer/` pra preferencias de processo (escopo a ignorar, slugs preferidos).
- **Resumer**: NUNCA guarda conteudo da sessao (isso vai pros resumos finais). Usa `agent-memory/resumer/` apenas pra preferencias de **forma** do usuario sobre como gerar resumos.

## Estrutura

```
.claude/agent-memory/
├── brainstorm/
│   ├── MEMORY.md                # indice
│   └── <arquivo>.md             # memorias individuais
├── coder/
│   └── ...
├── explorer/
│   └── ...
├── orchestrator/
│   └── ...
├── planner/
│   └── ...
├── resumer/
│   └── ...
├── reviewer/
│   └── ...
└── tester/
    └── ...
```

## Formato do arquivo de memoria

````markdown
# [titulo curto do aprendizado]

**Categoria**: [preferencia_usuario | padrao_operacao_projeto | armadilha_evitada | correcao_recebida]
**Data**: YYYY-MM-DD
**Sessao**: <session name ou "standalone">

## Observacao

[1-3 paragrafos explicando o aprendizado de forma acionavel]

## Como aplicar

[1-2 linhas: como este aprendizado muda o comportamento do agente em sessoes futuras]
````

## Formato do MEMORY.md (indice por agente)

```
- [titulo](<arquivo>.md) — [categoria] — descricao curta
```

## Quando revisar

Se perceber que um agente esta sugerindo/fazendo coisas que contradizem tua preferencia atual, e sinal de que a memoria dele esta desatualizada. Edite ou delete arquivos em `.claude/agent-memory/<agent>/` diretamente — e markdown, e teu.
