# AGENTS.md — Guia Central do AppMusic (MusicPlay)

> **Guia enxuto de navegação e governança para agentes de IA.**
> Não duplique manuais aqui: mantenha ponteiros atualizados para `docs/` e leia apenas o documento relevante para a tarefa.

## 1. Objetivo do projeto

O **AppMusic** (identidade de marca **MusicPlay**) é um aplicativo mobile **Flutter** para **Android e iOS (iOS 15+)** focado em **ouvir música offline**, acompanhado de um conversor opcional em Python para PC.

Problemas que resolve:
- Reproduzir músicas locais sem internet, sem conta na nuvem e sem telemetria, com controles em segundo plano e na tela de bloqueio.
- Baixar áudio (`.m4a`/`.mp3`) ou vídeo (`.mp4`) a partir de links do YouTube ou URLs HTTP diretas contornando bloqueios HTTP 403 (via cascata com solver JS local `yt-dlp/ejs` e extração nativa de áudio AAC).
- Organizar a biblioteca local com busca unificada, favoritos, playlists, histórico e estatísticas de escuta.

## 2. Contexto do produto (MusicPlay)

- **Identidade e experiência:** marca **MusicPlay**, tema único claro **Branco & Violeta Royal** com arte de fundo Anime Neon (`MusicPlayTheme`), interface, mensagens de erro, documentação e commits em **português**.
- **Modelo de funcionamento:** offline-first e privado (nenhum servidor próprio coleta dados ou biblioteca). No Android, a fonte da biblioteca é o `MediaStore`; no iOS, é a pasta `Documents/AppMusic` (visível no app **Arquivos** do iPhone).
- **Plataformas e entregas:** Android (`.apk` local via Flutter), iOS 15+ (`.ipa` compilado no CI macOS via GitHub Actions para sideload via `xtool install` / Sideloadly) e conversor complementar em Python (`python_converter/`, porta `5000`).
- **Regras de negócio críticas (`RN-01`–`RN-41`):** ignorar arquivos `AUD-` (`RN-02`), deduplicar por ID/URI (`RN-03`), confirmar exclusão nativa antes de remover do catálogo (`RN-06`), ordem de resolução YouTube (`RN-31`), extração nativa AAC para áudio (`RN-40`) e fila de downloads com `source_url` único (`RN-34`). Detalhes completos em [docs/especificacoes.md](docs/especificacoes.md).

## 3. Mapa de arquivos

| Caminho | Responsabilidade |
|---|---|
| `appmusic/lib/main.dart`, `app.dart` | Bootstrap (`AudioService`), tema, `Splash` → `Onboarding` → shell de 4 abas (`Início`, `Busca`, `Download`, `Perfil`) + `MiniPlayer` |
| `appmusic/lib/models/` | Modelos puros e testáveis (`AudioTrack`, `LibraryCatalog`, `PlaybackQueue`, `DownloadJob`, `DownloadPreview`, `UserProfile`, `ListeningHistoryEntry`) |
| `appmusic/lib/providers/app_controller.dart` | Estado global (`ChangeNotifier` único) orquestrando biblioteca, catálogo, perfil, histórico, player e downloads |
| `appmusic/lib/services/` | Ponte de canais nativos (`AudioLibraryService`, `MediaDeletionService`), player (`MusicAudioHandler`), busca (`MusicSearchService`) e downloads (`DownloadService`, `DownloadResolver`) |
| `appmusic/lib/screens/`, `widgets/`, `theme/` | Telas do app, `MiniPlayer`, `TrackTile`, `ArtworkTile` e identidade visual `MusicPlayTheme` |
| `appmusic/assets/` | Imagens de fundo (`assets/images/`) e solver JS offline `yt-dlp/ejs` 0.9.0 (`assets/js/`) |
| `appmusic/android/app/src/main/kotlin/com/example/appmusic/` | Ponte nativa Android (`MainActivity.kt`, `DownloadManagerBridge.kt`, `JsChallengeBridge.kt`) |
| `appmusic/ios/Runner/` | Ponte nativa iOS (`AppDelegate.swift`, `SceneDelegate.swift`, `Info.plist`) |
| `appmusic/test/` | Suíte Flutter (138 passando + 6 pulados); fakes e rede isolada em `test/support/` |
| `python_converter/` | GUI Tkinter (`converter_gui.py`), conversor `yt-dlp` (`converter.py`), servidor HTTP (`converter_server.py`) e testes (`tests/`) |
| `.github/workflows/build-ios.yml` | CI macOS (`macos-15-intel`, Flutter `3.47.2`): `flutter analyze`, `flutter test` e artefato `AppMusic-iOS.ipa` |
| `.agents/skills/` e `.claude/skills/` | Skills versionadas para agentes (TDD, contratos nativos, registro de decisões) |
| `AppMusic-APK/`, `AppMusic-IPA/` | Pastas locais para binários `.apk`/`.ipa` (ignoradas pelo Git) |

## 4. Mapa da documentação

| Arquivo `.md` | Finalidade |
|---|---|
| [AGENTS.md](AGENTS.md) | Guia central enxuto para todos os agentes (este arquivo) |
| [CLAUDE.md](CLAUDE.md) | Mapa equivalente para Claude Code (mantido sincronizado com `AGENTS.md`) |
| [README.md](README.md) | Visão geral pública do repositório |
| [docs/README.md](docs/README.md) | Índice completo da pasta `docs/` |
| [docs/especificacoes.md](docs/especificacoes.md) | Funcionalidades (`F-xx`), regras de negócio (`RN-xx`), requisitos e riscos |
| [docs/arquitetura.md](docs/arquitetura.md) | Camadas Flutter, pontes Kotlin/Swift, fluxos, persistência e schema SQLite |
| [docs/contratos.md](docs/contratos.md) | Contratos de canais Flutter ↔ Kotlin/Swift, API HTTP do conversor Python e API Piped |
| [docs/adr/README.md](docs/adr/README.md) | Índice de ADRs (`0001`–`0008`) e modelo [`_modelo.md`](docs/adr/_modelo.md) |
| [docs/testes.md](docs/testes.md) | Estratégia TDD, comandos, cobertura atual, ferramentas de teste e convenções |
| [docs/bugs-conhecidos.md](docs/bugs-conhecidos.md) | Bugs (`B-xx`) e débitos técnicos (`D-xx`) mapeados |
| [docs/planejamento.md](docs/planejamento.md) | Fases concluídas, estado atual por branch e backlog futuro |
| [docs/superpowers/specs/](docs/superpowers/specs/2026-12-27-ios-support-design.md) e [plans/](docs/superpowers/plans/2026-12-27-ios-support.md) | Specs e planos detalhados das entregas de redesign (2026-12-17) e iOS (2026-12-27) |
| [appmusic/README.md](appmusic/README.md) e [python_converter/README.md](python_converter/README.md) | READMEs legados específicos dos subprojetos (ver débito `D-05`) |

## 5. Regras gerais para agentes e desenvolvimento

1. **Leia antes de agir:** antes de modificar qualquer código, consulte este `AGENTS.md` e os documentos relacionados em `docs/`.
2. **Não assuma sem verificar:** leia o código existente antes de afirmar comportamentos, nomes de chaves, contratos ou caminhos.
3. **Simplicidade e aderência à arquitetura:** priorize soluções simples, organizadas e compatíveis com as camadas atuais (`models/` puro, `services/` sem UI, `AppController` como ponto central). Evite criar arquivos desnecessários ou duplicar responsabilidades.
4. **TDD obrigatório:** não corrija bugs nem implemente lógica nova sem antes compreender, reproduzir e validar com teste automatizado. Siga a skill [.agents/skills/tdd-workflow/SKILL.md](.agents/skills/tdd-workflow/SKILL.md).
5. **Proteção de regras e contratos:** não quebre regras `RN-xx` sem aprovação explícita do usuário; alterações em canais nativos exigem atualização simultânea de Dart, Kotlin, Swift e [docs/contratos.md](docs/contratos.md).
6. **Persistência segura:** nunca reordene `DownloadJobStatus` (persistido por índice); mudança de schema SQLite exige incrementar `version`, migração em `onUpgrade` e atualização em [docs/arquitetura.md](docs/arquitetura.md).
7. **Validação obrigatória antes de concluir:** nunca considere uma tarefa concluída sem rodar e verificar os testes/análise aplicáveis. Não faça `commit` ou `push` sem solicitação explícita.

### Comandos essenciais

```powershell
# Flutter (dentro de appmusic/)
flutter pub get
flutter analyze
flutter test                  # suíte completa offline (138 passando + 6 pulados)
flutter test --run-skipped    # inclui testes de bugs abertos (devem falhar)
flutter build apk --debug

# Conversor Python (na raiz do repositório)
python -m pytest python_converter/tests -q
```

## 6. Governança e atualização da documentação (obrigatório)

- **Funcionalidade criada, alterada ou removida:** atualize os documentos afetados em `docs/` (`especificacoes.md`, `arquitetura.md`, `contratos.md`, `testes.md`, `bugs-conhecidos.md`, `planejamento.md` ou ADRs) na mesma entrega.
- **Novo arquivo `.md` criado:** adicione-o ao Mapa da documentação deste `AGENTS.md`, em `docs/README.md` e em `CLAUDE.md`.
- **Referências obsoletas:** remova ou atualize referências a arquivos, telas, chaves ou comportamentos que não existam mais.
- **Sem duplicação:** concentre cada detalhe técnico em um único documento de `docs/` e mantenha `AGENTS.md` enxuto como índice/direcionador.

## 7. Skills do projeto

| Skill | Localização | Quando usar |
|---|---|---|
| `tdd-workflow` | [.agents/skills/tdd-workflow/SKILL.md](.agents/skills/tdd-workflow/SKILL.md) | Fluxo completo de TDD (7 etapas para bugs e Red-Green-Refactor para novas funcionalidades) |
| `corrigir-bug-com-tdd` | [.claude/skills/corrigir-bug-com-tdd/SKILL.md](.claude/skills/corrigir-bug-com-tdd/SKILL.md) | Guia específico de correção de bugs `B-xx` para Claude Code |
| `alterar-contrato-nativo` | [.claude/skills/alterar-contrato-nativo/SKILL.md](.claude/skills/alterar-contrato-nativo/SKILL.md) | Criar/alterar `MethodChannel`/`EventChannel` (Dart ↔ Kotlin/Swift) ou rota do conversor Python |
| `registrar-decisao` | [.claude/skills/registrar-decisao/SKILL.md](.claude/skills/registrar-decisao/SKILL.md) | Registrar nova decisão de arquitetura (ADR) ou alteração de regra `RN-xx` |
