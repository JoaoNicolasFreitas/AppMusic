# Planejamento

Branches principais: `main` (versão estável), `Allan` (desenvolvimento Android/base) e `Iphone` (suporte iOS 15+ e CI macOS).
Atualize o status aqui ao concluir cada marco.

## Fase 1 — Documentação base ✅

- [x] Especificações, funcionalidades e regras de negócio — [especificacoes.md](especificacoes.md)
- [x] Arquitetura e contratos — [arquitetura.md](arquitetura.md), [contratos.md](contratos.md)
- [x] ADRs 0001–0008 — [adr/README.md](adr/README.md)
- [x] Mapa de testes e bugs conhecidos — [testes.md](testes.md), [bugs-conhecidos.md](bugs-conhecidos.md)
- [x] `AGENTS.md` + `CLAUDE.md` como mapas enxutos + skills de TDD/contratos/ADRs (`.agents/skills/` e `.claude/skills/`)

## Fase 2 — Testes de caracterização e Versão 2.0 oficial ✅

- [x] Suíte de caracterização: `AppController`, `AudioLibraryService`, `DownloadService` (SQLite real + HTTP local), `DownloadResolver`, `TrackTile`, `DownloadScreen`, `LibraryScreen` e servidor Python
- [x] Redesign visual **MusicPlay** (Branco & Violeta Royal, 4 abas, onboarding, perfil local, histórico, busca unificada)
- [x] Correção do `MiniPlayer` em todas as telas empilhadas (incluindo *Minha Biblioteca*)
- [x] Restauração do download do YouTube (InnerTube `MWEB` + solver JS local `yt-dlp/ejs` 0.9.0) com escolha de Áudio M4A ou Vídeo MP4
- [x] Build release Android (`Versao 2.0 oficial`, tag `v2.0`, mesclado na `main`)
- [ ] Cobertura restante: `MusicAudioHandler`, telas secundárias e testes nativos Kotlin/Swift (ver [testes.md](testes.md))

Resultado atual: **138 testes Flutter passando (+ 6 pulados)** e **20 testes Python (+ 1 `xfail`)**.

## Fase 2.5 — Suporte iOS (branch `Iphone`) ✅

- [x] Ponte nativa Swift completa em `appmusic/ios/Runner/AppDelegate.swift` (biblioteca `Documents/AppMusic`, extração AAC, exclusão, solver JS via `WKWebView`)
- [x] Bypass de permissão no iOS em `AudioLibraryService` (coberto por teste)
- [x] Workflow CI macOS (`.github/workflows/build-ios.yml`, `macos-15-intel`, Flutter `3.47.2`) gerando `AppMusic-iOS.ipa`
- [x] Instalação e verificação em iPhone físico a partir do Windows 11 via `xtool install` (WSL + Apple Devices)
- [ ] Validação completa em uso real no iPhone e decisão sobre merge de `Iphone` → `main`

## Fase 3 — Correções guiadas por teste (TDD)

Cada bug de [bugs-conhecidos.md](bugs-conhecidos.md) segue o fluxo da skill [.agents/skills/tdd-workflow/SKILL.md](../.agents/skills/tdd-workflow/SKILL.md).
Ordem sugerida para os já confirmados por teste: `B-12` → `B-11` → `B-01` → `B-04` → `B-03` → `B-10` → `B-09`; depois `B-02` e `B-05` (Kotlin).

## Fase 4 — Melhorias futuras (decisão do mantenedor)

Candidatas (criar ADR antes de implementar):

- Remover ou religar o caminho legado do `DownloadManager` Android (`D-01`)
- Unificar backends de `SharedPreferences` (`D-02`)
- Download em segundo plano resiliente (serviço/WorkManager)
- `applicationId` / `bundleIdentifier` próprio e assinatura de release dedicada (`D-06`)
- Limpeza/atualização dos READMEs legados (`D-05`)
