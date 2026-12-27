---
name: registrar-decisao
description: Use quando uma decisão de arquitetura for tomada (nova dependência, troca de abordagem, remoção de componente, mudança de persistência) ou quando uma regra de negócio RN-xx for criada, alterada ou removida no AppMusic. Cria/atualiza o ADR, as especificações e o CLAUDE.md juntos.
---

# Registrar decisão no AppMusic

A decisão é do humano. Se você está **propondo**, crie o ADR com status `Proposto` e pergunte
antes de implementar.

## Decisão de arquitetura → ADR

1. Veja `docs/adr/README.md`: próximo número livre e se algum ADR existente trata do assunto.
2. Copie `docs/adr/_modelo.md` para `docs/adr/NNNN-titulo-em-kebab-case.md` e preencha (curto: contexto, decisão, alternativas, consequências, o que testar).
3. Adicione a linha na tabela de `docs/adr/README.md`.
4. Substitui um ADR antigo? No antigo, troque o status para `Substituído por NNNN`. Nunca apague ADR.

## Regra de negócio → especificações

1. Em `docs/especificacoes.md`, seção "Regras de negócio": crie `RN-xx` com o próximo número do grupo, altere o texto ou marque `~~removida em <data>~~` (não reaproveite IDs).
2. Funcionalidade nova? Adicione `F-xx` na tabela da seção 2.
3. Garanta um teste que cite o ID (`// RN-xx`) — ver `docs/testes.md`.

## Sempre, no mesmo commit

- **Atualize `AGENTS.md` e `CLAUDE.md` na raiz** (e `docs/README.md`) se a decisão mudar onde encontrar algo, um comando, uma pasta, um arquivo `.md` ou uma regra de trabalho que os agentes devem seguir. Só ponteiros, nada de conteúdo longo.
- Atualize `docs/arquitetura.md` / `docs/contratos.md` se o fluxo ou contrato mudou.
- Atualize `docs/planejamento.md` se a decisão conclui ou cria um item de fase.
