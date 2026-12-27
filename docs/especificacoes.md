# Especificações do AppMusic

> Estado documentado: branch `Allan`, versão `0.2.0+2` (commit `903462c`).
> Este documento descreve **o que o sistema faz hoje** e as regras que não podem quebrar.
> Mudou uma regra? Atualize aqui, crie/atualize o ADR correspondente e o `CLAUDE.md`.

## 1. Visão

App Android (Flutter) para **ouvir música offline**. O usuário cola o link de um vídeo do
YouTube (ou de um arquivo de áudio direto), o app baixa o áudio, grava na biblioteca de mídia
do aparelho (MediaStore) e a música passa a tocar sem internet, com playlists e favoritos.

Componentes:

| Componente | Pasta | Papel |
|---|---|---|
| App Flutter | `appmusic/lib/` | UI, estado, player, fila de downloads |
| Código nativo Android (Kotlin) | `appmusic/android/app/src/main/kotlin/…` | MediaStore (listar, capa, excluir), importar download, extrair áudio do MP4, solver JS |
| Código nativo iOS (Swift) | `appmusic/ios/Runner/AppDelegate.swift` | Pasta `Documents/AppMusic` (integrada ao app Arquivos), extração AAC (`AVAssetExportSession`), exclusão, solver JS (`WKWebView`) |
| Conversor Python (opcional, no PC) | `python_converter/` | GUI + servidor HTTP com yt-dlp/FFmpeg que o app pode usar como fonte |

Plataformas-alvo: **Android e iOS (iPhone, iOS 15+)** (ver [ADR-0001](adr/0001-flutter-com-ponte-nativa-android.md) e [ADR-0008](adr/0008-suporte-ios-swift-e-ci-macos.md)). As pastas `web/`, `windows/`, `linux/`, `macos/` são o scaffold padrão do Flutter.

## 2. Funcionalidades

Cada funcionalidade tem um ID (`F-xx`) para ser referenciada em testes, issues e commits.

### Biblioteca

| ID | Funcionalidade | Onde |
|---|---|---|
| F-01 | Listar músicas do aparelho via MediaStore (`IS_MUSIC != 0`) | `AudioLibraryService.scan` → `MainActivity.querySongs` |
| F-02 | Pedir permissão de áudio (`READ_MEDIA_AUDIO`; fallback `storage` no Android ≤ 12) | `AudioLibraryService.requestAudioPermission` |
| F-03 | Buscar por título, artista ou álbum (sem diferenciar maiúsculas) | `library_screen.dart` |
| F-04 | Ordenar: mais recentes, mais antigas, título A–Z / Z–A, artista A–Z | `AudioLibraryService.sortTracks` |
| F-05 | Exibir capa (cache do download → capa embutida → thumbnail do sistema → albumart) | `ArtworkTile` → `MainActivity.queryArtwork` |
| F-06 | Excluir música do aparelho com confirmação do app e do Android | `TrackTile` → `AppController.deleteTrack` → `MainActivity.deleteAudio` |
| F-07 | Atualizar biblioteca manualmente (botão, pull-to-refresh, Ajustes) | `AppController.refreshLibrary` |
| F-08 | Seleção múltipla e "adicionar selecionadas à playlist" | `library_screen.dart` |

### Favoritos e playlists

| ID | Funcionalidade | Onde |
|---|---|---|
| F-10 | Favoritar/desfavoritar faixa | `LibraryCatalog.toggleFavorite` |
| F-11 | Criar, renomear e excluir playlist | `LibraryCatalog` |
| F-12 | Adicionar/remover faixa de playlist (toggle) e adicionar em lote | `LibraryCatalog.toggleTrack` / `addTracks` |
| F-13 | Tocar playlist inteira ou a partir de uma faixa | `PlaylistDetailScreen` |
| F-14 | Persistir favoritos, playlists e tema entre sessões | `AppController._loadSavedData` / `_persistSavedData` |

### Player

| ID | Funcionalidade | Onde |
|---|---|---|
| F-20 | Tocar uma faixa com a lista visível como fila | `AppController.playTrack` → `MusicAudioHandler.playTracks` |
| F-21 | Play/pause, próxima, anterior, seek | `MusicAudioHandler` |
| F-22 | Aleatório e repetição (nenhuma → todas → uma) | `player_screen.dart` |
| F-23 | Reprodução em segundo plano com notificação e botões de mídia | `audio_service` + `AndroidManifest.xml` |
| F-24 | Pausar em interrupção (ligação) e retomar depois; pausar ao desconectar fone | `MusicAudioHandler._handleInterruption` |
| F-25 | Mini player fixo e tela "Tocando agora" com fila | `widgets/mini_player.dart` (`MiniPlayer`), `player_screen.dart` |

### Downloads

| ID | Funcionalidade | Onde |
|---|---|---|
| F-30 | Consultar link (YouTube URL/ID ou link HTTP direto) e mostrar prévia com opções de formato | `DownloadResolver.resolve` |
| F-31 | Detectar link compatível na área de transferência ao abrir a aba | `DownloadScreen._offerClipboardLink` |
| F-32 | Fila de downloads persistente, um por vez, com progresso, velocidade e tempo restante | `DownloadService` |
| F-33 | Cancelar, tentar novamente, remover do histórico, limpar concluídos | `DownloadService` |
| F-34 | Importar o arquivo baixado para o MediaStore (álbum "Downloads") com capa do YouTube | `DownloadManagerBridge.importDownloadedAudio` |
| F-35 | Extrair só a faixa de áudio (AAC) quando o download de áudio vier num MP4 com vídeo | `DownloadManagerBridge.extractAudioTrack` |
| F-36 | Usar o conversor Python do PC como fonte, configurando a URL em Ajustes | `SettingsScreen`, `DownloadResolver._resolveFromPythonServer` |

### Ajustes

| ID | Funcionalidade | Onde |
|---|---|---|
| F-40 | Tema único MusicPlay Branco & Violeta (com arte Anime Neon de fundo) | `MusicPlayTheme.white` |
| F-41 | Abrir ajustes do Android quando a permissão foi negada | `settings_screen.dart` |

### Conversor Python (PC)

| ID | Funcionalidade | Onde |
|---|---|---|
| F-50 | GUI Tkinter: vários links, MP3 128/192/256/320 kbps ou MP4, salva em `Desktop/ConvertedMp3` | `converter_gui.py` |
| F-51 | Servidor HTTP na porta 5000 (`/health`, `/api/info`, `/api/download`, `POST /api/convert`) | `converter_server.py` — contrato em [contratos.md](contratos.md) |

## 3. Regras de negócio

Regras que os testes devem proteger. ID `RN-xx`.

**Biblioteca**

- **RN-01** — O ID de uma faixa é o `_ID` do MediaStore. Favoritos e playlists guardam esse ID **como string**. Se a faixa sumir do MediaStore, ela some das listas na tela, mas o ID continua salvo (é filtrado em `tracksInPlaylist` / `favorites`).
- **RN-02** — Arquivos cujo nome começa com `AUD-` (sem diferenciar maiúsculas; padrão de áudios do WhatsApp) são ignorados. O filtro existe no Kotlin **e** no Dart.
- **RN-03** — Faixas com ID ou URI repetidos são descartadas (fica a primeira).
- **RN-04** — Metadado vazio ou `<unknown>` vira: título `Faixa sem título`, artista `Artista desconhecido`, álbum `Álbum desconhecido`.
- **RN-05** — Sem permissão de áudio, a biblioteca não é lida e `permissionDenied = true`.
- **RN-06** — Excluir uma faixa só remove de favoritos/playlists **depois** que o Android confirmar a exclusão. O cache de capa `artwork_<id>.jpg` é apagado antes.

**Playlists e favoritos**

- **RN-10** — Nome de playlist: aparado (`trim`), não pode ficar vazio, não pode repetir (comparação exata, diferencia maiúsculas).
- **RN-11** — Renomear para o mesmo nome é permitido e não faz nada.
- **RN-12** — Uma faixa aparece no máximo uma vez por playlist. `addTracks` ignora as já existentes e retorna quantas entraram.
- **RN-13** — A ordem da playlist é a ordem de inserção.
- **RN-14** — Operar sobre playlist inexistente lança `ArgumentError` (exceto `deletePlaylist`, que ignora).
- **RN-15** — Persistência em `SharedPreferencesAsync`: chaves `favorites` (JSON lista) e `playlists` (JSON mapa nome → lista de IDs). Dados corrompidos não derrubam o app: geram `errorMessage`.

**Player**

- **RN-20** — Tocar exige fila não vazia e índice válido; caso contrário `ArgumentError`. Tocar faixa que não está mais na fila de origem lança `StateError`.
- **RN-21** — Até 2 faixas com erro são puladas automaticamente (`maxSkipsOnError: 2`).
- **RN-22** — Interrupção do tipo *pause* retoma ao terminar; *duck/unknown* não retoma.

**Downloads**

- **RN-30** — Entrada aceita: ID de 11 caracteres `[A-Za-z0-9_-]`, URLs `youtube.com/watch?v=`, `youtu.be/`, `/shorts/`, `/embed/`, `/v/`, `m.youtube.com`, ou qualquer URL `http(s)` com host (link direto).
- **RN-31** — Ordem de resolução do YouTube: **conversor Python → Piped → InnerTube MWEB + EJS → youtube_explode_dart**. A primeira que devolver opções vence ([ADR-0005](adr/0005-resolucao-de-download-em-cascata.md)).
- **RN-32** — Para evitar HTTP 403, o áudio vem do stream **muxed** (vídeo+áudio, progressivo) e o áudio é extraído no aparelho; streams só-áudio DASH não são usados ([ADR-0006](adr/0006-download-http-dart-e-importacao-nativa.md)).
- **RN-33** — Link direto: título = último segmento da URL sem extensão; extensão = a da URL se tiver até 5 caracteres, senão `mp3`.
- **RN-34** — Um job por `source_url` (restrição `UNIQUE`). Enfileirar de novo uma URL com job ativo devolve o job existente; se o job anterior já terminou, ele é apagado e um novo é criado. Consequência: não dá para ter MP3 e MP4 do mesmo vídeo ao mesmo tempo.
- **RN-35** — Só um download roda por vez; a fila segue ordem de criação.
- **RN-36** — Ao abrir o app, jobs que estavam `running` voltam para `queued` e são retomados do zero.
- **RN-37** — Se o download falhar, a URL é resolvida de novo **uma vez** e o download é refeito antes de marcar `failed`.
- **RN-38** — Só pode cancelar job `queued`/`running`; só pode tentar de novo job `failed`/`cancelled`.
- **RN-39** — Ao importar: título vazio → `Música baixada`; artista vazio → `Artista desconhecido`; álbum sempre `Downloads`. Nome de arquivo: caracteres fora de letra/número/`._ -` viram `_`, máximo 120 caracteres, extensão permitida ou `mp3`.
- **RN-40** — Destino com extensão de áudio (`m4a`, `aac`, `mp3`) e arquivo com trilha de vídeo → extrai o AAC e grava como `.m4a`. Se a extração falhar, grava o arquivo original.
- **RN-41** — O conversor Python é procurado em: URL configurada em Ajustes (chave `python_converter_url` no `SharedPreferences` legado), `http://10.0.2.2:5000` (emulador) e `http://127.0.0.1:5000`, com timeout de 1,2 s no `/health`.

## 4. Requisitos não funcionais

- **Offline primeiro**: tocar e gerenciar a biblioteca não exige internet. Internet só para downloads.
- **Privacidade**: sem conta, sem telemetria, sem envio da biblioteca para servidores.
- **Resiliência**: falhas de serviço de áudio, permissão ou dados salvos aparecem como aviso (`MaterialBanner`) sem travar a UI.
- **Idioma**: UI, mensagens de erro e comentários em português.

## 5. Fora de escopo (hoje)

- Web e desktop.
- Streaming, contas, sincronização na nuvem.
- Edição de tags/metadados, letras, equalizador.

## 6. Riscos conhecidos

- **Dependência de terceiros instáveis**: instâncias Piped e o `youtube_explode_dart` quebram quando o YouTube muda; a URL das instâncias está fixa no código.
- **Termos de uso**: baixar conteúdo do YouTube pode violar os termos do serviço e direitos autorais. O README antigo (`appmusic/README.md`, v0.1) dizia explicitamente que o app não baixava do YouTube; a v0.2 mudou isso.
- **Bugs e débitos já mapeados**: ver [bugs-conhecidos.md](bugs-conhecidos.md).
