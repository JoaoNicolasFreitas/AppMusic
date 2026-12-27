# Architecture Decision Records (ADRs)

Um ADR registra **uma** decisão de arquitetura: o contexto, o que foi decidido e as consequências.
Os ADRs 0001–0007 são **retroativos**: documentam decisões que já estavam no código da v0.2.

| # | Decisão | Status |
|---|---|---|
| [0001](0001-flutter-com-ponte-nativa-android.md) | Flutter com ponte nativa Kotlin, só Android | Aceito |
| [0002](0002-mediastore-como-fonte-da-biblioteca.md) | MediaStore como fonte da verdade da biblioteca | Aceito |
| [0003](0003-estado-com-appcontroller-changenotifier.md) | Estado global com um `AppController` (ChangeNotifier) | Aceito |
| [0004](0004-persistencia-local.md) | Persistência: SharedPreferences + sqflite | Aceito (com débito) |
| [0005](0005-resolucao-de-download-em-cascata.md) | Resolução de download em cascata (Python → Piped → youtube_explode) | Aceito |
| [0006](0006-download-http-dart-e-importacao-nativa.md) | Download HTTP no Dart + importação/extração de AAC no Kotlin | Aceito |
| [0007](0007-reproducao-com-audio-service-e-just-audio.md) | Reprodução com audio_service + just_audio | Aceito |
| [0008](0008-suporte-ios-swift-e-ci-macos.md) | Suporte iOS com ponte nativa Swift e geração de `.ipa` via GitHub Actions | Aceito |

## Como criar um ADR

1. Copie [`_modelo.md`](_modelo.md) para `NNNN-titulo-em-kebab-case.md` (próximo número livre).
2. Preencha. Seja curto: o ADR explica o **porquê**; o **como** fica no código e em `docs/arquitetura.md`.
3. Adicione a linha na tabela acima.
4. Se ele substitui outro, marque o antigo como `Substituído por NNNN` — nunca apague ADRs.
5. **Atualize o `CLAUDE.md`** na raiz se a decisão muda onde encontrar algo ou uma regra que a IA deve seguir.

Status possíveis: `Proposto`, `Aceito`, `Rejeitado`, `Obsoleto`, `Substituído por NNNN`.
