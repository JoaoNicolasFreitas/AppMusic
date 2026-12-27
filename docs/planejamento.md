# Planejamento

Trabalho na branch `Allan`; o João decide o que vai para a `main`.
Atualize o status aqui ao concluir cada item.

## Fase 1 — Documentação base ✅

- [x] Especificações, funcionalidades e regras de negócio — [especificacoes.md](especificacoes.md)
- [x] Arquitetura e contratos — [arquitetura.md](arquitetura.md), [contratos.md](contratos.md)
- [x] ADRs retroativos 0001–0007 — [adr/](adr/README.md)
- [x] Mapa de testes e bugs conhecidos — [testes.md](testes.md), [bugs-conhecidos.md](bugs-conhecidos.md)
- [x] `CLAUDE.md` como mapa para agentes + skills do projeto em `.claude/skills/`

## Fase 2 — Testes de caracterização (rede de segurança) — em grande parte ✅

Objetivo: travar o comportamento **atual** antes de mudar qualquer coisa. Detalhes em [testes.md](testes.md).

- [x] Ambiente: Flutter 3.50.1 instalado, os 17 testes originais verdes
- [x] `AppController`
- [x] `AudioLibraryService.scan` e ordenação
- [x] Injeção mínima em `DownloadService` / `DownloadResolver` (D-03, parcial)
- [x] `DownloadService` com SQLite real, HTTP local e migração v1→v5
- [x] `DownloadResolver` cascata e links diretos
- [x] Widgets: `TrackTile` e `DownloadScreen`
- [x] Servidor do conversor Python
- [ ] `MusicAudioHandler`, demais telas, Kotlin (ver "Ainda sem cobertura" em [testes.md](testes.md))

Resultado: 101 testes Flutter + 20 Python, e 7 bugs confirmados por teste (B-01, B-03, B-04, B-09, B-10, B-11, B-12).

## Fase 3 — Correções guiadas por teste

Cada bug de [bugs-conhecidos.md](bugs-conhecidos.md) com teste de regressão antes da correção.
Os que já têm teste pulado são os mais baratos: remover o `skip`, corrigir, ver passar.
Sugestão de ordem: B-12 → B-11 → B-01 → B-04 → B-03 → B-10 → B-09; depois B-02 e B-05 (Kotlin).

## Fase 4 — Melhorias (a decidir com o João)

Candidatas, cada uma com ADR antes de começar:

- Remover ou religar o caminho nativo morto (D-01)
- Unificar SharedPreferences (D-02)
- Download em segundo plano de verdade (serviço/WorkManager)
- CI rodando `flutter analyze` + `flutter test` a cada push
- `applicationId` próprio e assinatura de release (D-06)
- Atualizar os READMEs (D-05)
