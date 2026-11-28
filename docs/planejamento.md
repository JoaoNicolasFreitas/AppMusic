# Planejamento

Trabalho na branch `Allan`; o João decide o que vai para a `main`.
Atualize o status aqui ao concluir cada item.

## Fase 1 — Documentação base ✅

- [x] Especificações, funcionalidades e regras de negócio — [especificacoes.md](especificacoes.md)
- [x] Arquitetura e contratos — [arquitetura.md](arquitetura.md), [contratos.md](contratos.md)
- [x] ADRs retroativos 0001–0007 — [adr/](adr/README.md)
- [x] Mapa de testes e bugs conhecidos — [testes.md](testes.md), [bugs-conhecidos.md](bugs-conhecidos.md)
- [x] `CLAUDE.md` como mapa para agentes + skills do projeto em `.claude/skills/`

## Fase 2 — Testes de caracterização (rede de segurança)

Objetivo: travar o comportamento **atual** antes de mudar qualquer coisa. Seguir a ordem de
prioridade de [testes.md](testes.md#mapa-do-que-testar-prioridade).

- [ ] Ambiente: Flutter SDK instalado, `flutter test` verde com os 19 testes atuais
- [ ] `AppController` (prioridade 1)
- [ ] `AudioLibraryService.scan` (prioridade 2)
- [ ] Injeção de dependências mínima em `DownloadService` / `DownloadResolver` (D-03)
- [ ] `DownloadService` e migrações (prioridades 3 e 4)
- [ ] `DownloadResolver` cascata (prioridade 5)

## Fase 3 — Correções guiadas por teste

Cada bug de [bugs-conhecidos.md](bugs-conhecidos.md) com teste de regressão antes da correção.
Sugestão de ordem: B-01 → B-02 → B-03 → B-04 → B-05 → resto.

## Fase 4 — Melhorias (a decidir com o João)

Candidatas, cada uma com ADR antes de começar:

- Remover ou religar o caminho nativo morto (D-01)
- Unificar SharedPreferences (D-02)
- Download em segundo plano de verdade (serviço/WorkManager)
- CI rodando `flutter analyze` + `flutter test` a cada push
- `applicationId` próprio e assinatura de release (D-06)
- Atualizar os READMEs (D-05)
