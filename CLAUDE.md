# CLAUDE.md — mapa do AppMusic (MusicPlay)

App mobile (Flutter + Kotlin no Android + Swift no iOS 15+) para ouvir música offline e baixar áudio/vídeo do YouTube/links diretos, com conversor Python opcional no PC. Tudo em português (UI, docs, commits).

**Este arquivo é um mapa enxuto sincronizado com [AGENTS.md](AGENTS.md).** Os detalhes moram em `docs/`. Leia só o que a tarefa pedir.

## Onde encontrar

| Preciso de… | Vá em |
|---|---|
| Guia central de agentes, contexto do produto e governança | [AGENTS.md](AGENTS.md) |
| Índice geral da documentação | [docs/README.md](docs/README.md) |
| Funcionalidades `F-xx` e regras de negócio `RN-xx` | [docs/especificacoes.md](docs/especificacoes.md) |
| Camadas, fluxos (biblioteca, download, player), banco, preferências | [docs/arquitetura.md](docs/arquitetura.md) |
| Canais Flutter ↔ Kotlin/Swift e API do conversor Python | [docs/contratos.md](docs/contratos.md) |
| Decisões de arquitetura (`0001`–`0008`) | [docs/adr/README.md](docs/adr/README.md) |
| Estratégia TDD, cobertura atual e ferramentas de teste | [docs/testes.md](docs/testes.md) |
| Bugs `B-xx` e débitos `D-xx` mapeados | [docs/bugs-conhecidos.md](docs/bugs-conhecidos.md) |
| Fases e status do trabalho | [docs/planejamento.md](docs/planejamento.md) |

## Código

| Pasta / Arquivo | Conteúdo |
|---|---|
| `appmusic/lib/models/` | lógica pura (catálogo, fila, jobs, perfil, histórico) — lugar mais fácil de testar |
| `appmusic/lib/services/` | canais nativos, player, busca unificada, downloads, resolver do YouTube |
| `appmusic/lib/providers/app_controller.dart` | estado global (`ChangeNotifier` único) |
| `appmusic/lib/screens/`, `widgets/`, `theme/` | UI MusicPlay (4 abas + telas empilhadas com `MiniPlayer`) |
| `appmusic/android/app/src/main/kotlin/com/example/appmusic/` | ponte nativa Android (MediaStore, importação, extração AAC, solver JS) |
| `appmusic/ios/Runner/AppDelegate.swift` | ponte nativa iOS (`Documents/AppMusic`, extração AAC, exclusão, solver JS via `WKWebView`) |
| `.github/workflows/build-ios.yml` | CI macOS (`macos-15-intel`, Flutter `3.47.2`) que valida e publica `AppMusic-iOS.ipa` |
| `appmusic/test/` | testes Flutter (138 passando + 6 pulados); fakes e rede isolada em `test/support/` |
| `python_converter/` | GUI + servidor `yt-dlp` (porta 5000); testes em `python_converter/tests/` |

## Comandos

```powershell
# de dentro de appmusic/
flutter pub get
flutter analyze
flutter test                 # suíte inteira (sem rede, sem aparelho)
flutter test --run-skipped   # inclui testes de bugs abertos (devem falhar)
flutter build apk --debug

# da raiz do repositório
python -m pytest python_converter/tests -q
```

## Regras de trabalho

1. **Consulte antes de alterar:** leia `AGENTS.md`/`CLAUDE.md` e os docs em `docs/` relacionados; nunca assuma comportamento sem ler o código.
2. **TDD sempre:** siga [.agents/skills/tdd-workflow/SKILL.md](.agents/skills/tdd-workflow/SKILL.md). Teste falhando antes de código de produção; bug = teste de regressão primeiro; rode `flutter analyze`, `flutter test` (e `pytest` quando aplicável) antes de concluir. Bug aberto fica marcado `skip: 'B-xx: …'` / `xfail(strict=True)`.
3. **Não quebre as specs:** antes de mudar comportamento, procure o `RN-xx` em `docs/especificacoes.md`. Mudar uma regra exige aprovação do usuário.
4. **Contratos nativos mudam nos lados afetados** (Dart + Kotlin + Swift) e em `docs/contratos.md`.
5. **Banco:** schema novo = subir `version` + passo em `onUpgrade` + tabela em `docs/arquitetura.md`. Nunca reordene `DownloadJobStatus` (salvo como índice).
6. **Git:** não faça `commit` ou `push` sem solicitação explícita. Dúvida de produto ou escopo → pergunte, não suponha.

## Manter este mapa atualizado (obrigatório)

Sempre que um ADR, regra `RN-xx`, contrato, comando ou arquivo `.md` for criado, alterado ou removido → atualize `docs/`, `AGENTS.md` **e** este `CLAUDE.md` na mesma entrega. Mantenha este arquivo enxuto: ponteiros, não conteúdo duplicado.

## Skills

### Do projeto (versionadas no repositório)

| Skill | Caminho | Quando usar |
|---|---|---|
| `tdd-workflow` | `.agents/skills/tdd-workflow/SKILL.md` | Fluxo TDD em 7 etapas para bugs e Red-Green-Refactor para novas funcionalidades |
| `corrigir-bug-com-tdd` | `.claude/skills/corrigir-bug-com-tdd/SKILL.md` | Guia rápido de correção de bugs `B-xx` (alinhado ao `tdd-workflow`) |
| `alterar-contrato-nativo` | `.claude/skills/alterar-contrato-nativo/SKILL.md` | Criar/alterar canal Flutter ↔ Kotlin/Swift ou rota do conversor Python |
| `registrar-decisao` | `.claude/skills/registrar-decisao/SKILL.md` | Decisão de arquitetura ou mudança de regra `RN-xx` → ADR + specs + mapas |

### Do plugin superpowers (se instalado)

Se a skill não existir no seu ambiente, siga a mesma ideia manualmente: `brainstorming`, `writing-plans`, `test-driven-development`, `systematic-debugging`, `verification-before-completion`, `requesting-code-review`.
