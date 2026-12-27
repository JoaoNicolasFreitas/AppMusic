# CLAUDE.md — mapa do AppMusic

App mobile (Flutter + Kotlin no Android + Swift no iOS) que baixa áudio de links do YouTube/diretos e
toca offline. Conversor Python opcional no PC. Tudo em português (UI, docs, commits).

**Este arquivo é um mapa, não um manual.** Os detalhes moram em `docs/`. Leia só o que a tarefa pedir.

## Onde encontrar

| Preciso de… | Vá em |
|---|---|
| O que o app faz, funcionalidades `F-xx`, regras de negócio `RN-xx` | [docs/especificacoes.md](docs/especificacoes.md) |
| Camadas, fluxos (biblioteca, download, player), banco, preferências | [docs/arquitetura.md](docs/arquitetura.md) |
| Canais Flutter ↔ Kotlin e API do conversor Python | [docs/contratos.md](docs/contratos.md) |
| Por que algo é assim (decisões) | [docs/adr/README.md](docs/adr/README.md) |
| Como testar, cobertura, prioridades | [docs/testes.md](docs/testes.md) |
| Bugs `B-xx` e débitos `D-xx` já mapeados | [docs/bugs-conhecidos.md](docs/bugs-conhecidos.md) |
| Fases e status do trabalho | [docs/planejamento.md](docs/planejamento.md) |

## Código

| Pasta | Conteúdo |
|---|---|
| `appmusic/lib/models/` | lógica pura (catálogo, fila, jobs) — o lugar mais fácil de testar |
| `appmusic/lib/services/` | MediaStore, player, downloads, resolver do YouTube |
| `appmusic/lib/providers/app_controller.dart` | estado global (ChangeNotifier único) |
| `appmusic/lib/screens/`, `widgets/` | UI |
| `appmusic/android/app/src/main/kotlin/com/example/appmusic/` | ponte nativa Android (MediaStore, importação, extração AAC, solver JS) |
| `appmusic/ios/Runner/AppDelegate.swift` | ponte nativa iOS (`Documents/AppMusic`, extração AAC, exclusão, solver JS via `WKWebView`) |
| `.github/workflows/build-ios.yml` | CI macOS que compila e publica o artefato `AppMusic-iOS.ipa` |
| `appmusic/test/` | testes Flutter; fakes e rede isolada em `test/support/` |
| `python_converter/` | GUI + servidor yt-dlp (porta 5000); testes em `python_converter/tests/` |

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

1. **TDD sempre.** Teste falhando antes de código de produção. Bug = teste de regressão primeiro. Rode `flutter analyze`, `flutter test` e o pytest antes de dizer que terminou. Bug ainda não corrigido fica com o teste marcado `skip: 'B-xx: …'` / `xfail(strict=True)` — ver [docs/testes.md](docs/testes.md#convenções).
2. **Não quebre o que está nas specs.** Antes de mudar comportamento, procure o `RN-xx` em `docs/especificacoes.md`. Mudar uma regra é decisão do humano: pergunte.
3. **Contratos nativos mudam nos lados afetados** (Dart + Kotlin + Swift) e em `docs/contratos.md`.
4. **Banco:** schema novo = subir `version` + passo em `onUpgrade` + tabela em `docs/arquitetura.md`. Nunca reordene `DownloadJobStatus` (é salvo como índice).
5. **Branch:** o trabalho do Allan vai na branch `Allan`. Não faça commit/push sem pedido.
6. **Dúvida de produto ou de escopo → pergunte**, não suponha.

## Manter este mapa atualizado (obrigatório)

Sempre que, na sua tarefa:

- um **ADR novo** for criado ou um existente mudar de status,
- uma **regra de negócio** (`RN-xx`) for criada, alterada ou removida,
- um documento, pasta ou comando citado aqui mudar de lugar ou nome,

→ atualize `docs/` **e** este `CLAUDE.md` no mesmo commit, para que a próxima IA chegue no lugar certo.
Mantenha este arquivo curto: acrescente ponteiros, não conteúdo.

## Skills

### Do projeto (`.claude/skills/`, versionadas no repositório)

| Skill | Quando usar |
|---|---|
| `corrigir-bug-com-tdd` | Corrigir qualquer bug (`B-xx` ou novo): onde pôr o teste, como simular canais, como registrar |
| `alterar-contrato-nativo` | Criar/alterar método de canal Flutter ↔ Kotlin ou rota do conversor Python |
| `registrar-decisao` | Decisão de arquitetura ou mudança de regra de negócio → ADR + specs + este mapa |

### Do plugin superpowers (se instalado)

Se a skill não existir no seu ambiente, siga a mesma ideia manualmente.

| Skill | Quando usar |
|---|---|
| `superpowers-extended-cc:brainstorming` | Antes de criar funcionalidade nova ou mudar comportamento |
| `superpowers-extended-cc:writing-plans` | Tarefa com vários passos, antes de mexer no código |
| `superpowers-extended-cc:test-driven-development` | Ao implementar qualquer código |
| `superpowers-extended-cc:systematic-debugging` | Bug, teste falhando ou comportamento estranho, antes de propor correção |
| `superpowers-extended-cc:verification-before-completion` | Antes de dizer "pronto", commitar ou abrir PR |
| `superpowers-extended-cc:requesting-code-review` | Ao concluir uma funcionalidade ou antes de levar para a `main` |
