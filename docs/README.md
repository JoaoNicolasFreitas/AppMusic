# Documentação do AppMusic (MusicPlay)

Índice central da documentação técnica. Para o guia enxuto de trabalho dos agentes, comece por [AGENTS.md](../AGENTS.md) (ou [CLAUDE.md](../CLAUDE.md)).

## Documentos principais

| Documento | Finalidade |
|---|---|
| [especificacoes.md](especificacoes.md) | Visão do produto, funcionalidades (`F-xx`), regras de negócio (`RN-xx`), requisitos não funcionais e riscos |
| [arquitetura.md](arquitetura.md) | Camadas Flutter, pontes nativas Android (Kotlin) e iOS (Swift), fluxos, persistência e schema SQLite |
| [contratos.md](contratos.md) | Contratos dos 4 `MethodChannel` + `EventChannel` (Flutter ↔ Kotlin/Swift), API HTTP do conversor Python e API Piped |
| [adr/README.md](adr/README.md) | Índice dos *Architecture Decision Records* (`0001`–`0008`) e modelo para novas decisões |
| [testes.md](testes.md) | Estratégia TDD, comandos, cobertura atual (138 Flutter + 20 Python), ferramentas de teste e convenções |
| [bugs-conhecidos.md](bugs-conhecidos.md) | Bugs (`B-01`–`B-12`) e débitos técnicos (`D-01`–`D-07`) mapeados |
| [planejamento.md](planejamento.md) | Fases concluídas, estado atual e próximos passos |

## Especificações e planos de entrega (`docs/superpowers/`)

| Documento | Finalidade |
|---|---|
| [superpowers/specs/2026-12-17-musicplay-redesign-design.md](superpowers/specs/2026-12-17-musicplay-redesign-design.md) | Design do redesign visual e estrutural do MusicPlay (v2.0) |
| [superpowers/plans/2026-12-17-musicplay-redesign.md](superpowers/plans/2026-12-17-musicplay-redesign.md) | Plano de implementação do redesign MusicPlay |
| [superpowers/specs/2026-12-27-ios-support-design.md](superpowers/specs/2026-12-27-ios-support-design.md) | Design do suporte nativo iOS (Swift) e pipeline de `.ipa` |
| [superpowers/plans/2026-12-27-ios-support.md](superpowers/plans/2026-12-27-ios-support.md) | Plano de implementação do suporte iOS |

## Manter a documentação viva

- Mudou comportamento ou regra (`RN-xx`) → atualize `especificacoes.md` (e referencie o ID no teste).
- Mudou contrato de canal/API → atualize `contratos.md` e todas as pontas afetadas (Dart, Kotlin, Swift e/ou Python).
- Mudou schema SQLite ou persistência → atualize `arquitetura.md`.
- Nova decisão de arquitetura → crie um ADR em `docs/adr/` e registre em `docs/adr/README.md`.
- Criou, moveu ou removeu qualquer `.md` → atualize este índice e o mapa em [AGENTS.md](../AGENTS.md) e [CLAUDE.md](../CLAUDE.md) no mesmo commit.
