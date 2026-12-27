# Especificação de Design — MusicPlay Neon Roxo (Redesign Completo, Correções e Funcionalidades)

**Data:** 17/12/2026  
**Projeto:** AppMusic / MusicPlay (`appmusic/`)  
**Abordagem escolhida:** Abordagem 1 — MusicPlay Completo com Busca Híbrida + Biblioteca Offline Completa

---

## 1. Intenção e Porquê

Transformar o aplicativo Flutter atual (`AppMusic` v0.2) na experiência visual e funcional **MusicPlay** apresentada nas imagens de referência (estética dark neon roxa com personagem anime), ao mesmo tempo em que:
1. Elimina o erro crítico de framework ao criar playlists (`Failed assertion: '_dependents.isEmpty': is not true`) e torna o fluxo de playlists completo;
2. Garante que toda música exiba a imagem/capa do CD já baixada em todas as listas, player, aba de downloads e notificações (sem alterar a arquitetura nativa de extração/salvamento de capa já existente);
3. Implementa as funcionalidades restantes de um player de música completo (Splash + Onboarding de primeira abertura, Busca híbrida local + YouTube com categorias e chips, Perfil com estatísticas reais, Histórico com contagem de tempo ouvido, Favoritos, Minha Biblioteca por Músicas/Artistas/Álbuns, Sleep Timer e velocidade no Player);
4. Corrige problemas estruturais e de desempenho no pacote Android gerando um **APK Release** fluido e pronto para instalação.

---

## 2. Objetivos, Não-Objetivos e Anti-Objetivos

### Objetivos
- **Fidelidade visual às imagens de referência:**
  - **1ª Imagem:** Tela de Splash (`MusicPlay — Sua música, do seu jeito! — Carregando...`) e Onboarding em 3 etapas (`1/3 Música sem limites`, `2/3 Descubra novas músicas`, `3/3 Crie sua experiência`) exibido na primeira abertura do app.
  - **2ª Imagem:** Navegação principal em 4 abas (`Início`, `Busca`, `Download`, `Perfil`) com MiniPlayer integrado e Player expandido seguindo a mesma identidade neon roxa.
- **Zero crash em diálogos e playlists:** Corrigir o ciclo de vida de todos os `TextEditingController` em diálogos, tornar `PlaylistDetailScreen` reativa e permitir adicionar/remover músicas facilmente ao criar ou editar playlists.
- **Capas visíveis em 100% dos pontos de exibição:** Manter o mecanismo atual de salvamento (`artwork_{mediaId}.jpg` + `MediaMetadataRetriever`), corrigindo falhas de cache `null`, fallback de URL de thumbnail do YouTube quando `maxresdefault.jpg` retorna 404, exibição na aba `Download`, na fila de reprodução e na notificação do sistema.
- **Busca Híbrida funcional:** Filtrar músicas locais instantaneamente e buscar faixas no YouTube pelos chips (*Trap, Anime, Rock, Funk, Eletrônica, Internacional, MPB*), *Categorias* (*Pop, Eletrônica, Hip Hop, Rock, Games, Anime*) e campo de texto, permitindo baixar em 1 toque.
- **APK Release estável e rápido:** Tirar operações pesadas de disco/mídia da thread principal do Android, corrigir manifesto/temas nativos e gerar APK Release em `AppMusic-APK/`.

### Não-Objetivos
- Não alterar o motor nativo de demuxing de áudio (`MediaExtractor` + `MediaMuxer` em `DownloadManagerBridge.kt`) nem o mecanismo de armazenamento de `artwork_{mediaId}.jpg` já implementado.
- Não exigir login em nuvem ou conta externa (o perfil do usuário, estatísticas, histórico e playlists funcionam 100% salvos localmente no dispositivo).

### Anti-Objetivos (O que tornaria o projeto falho mesmo funcionando tecnicamente)
- Botões ou itens de menu meramente decorativos ("mortos") nas abas `Início`, `Busca`, `Download` ou `Perfil`.
- Travamentos de interface (jank/ANR) ao rolar listas com capas de músicas ou ao finalizar downloads no celular.
- Quebrar o funcionamento offline quando o celular estiver sem internet (a aba `Busca` deve continuar filtrando músicas locais normalmente sem exibir erros intrusivos se estiver offline).

---

## 3. Restrições Técnicas

- **Stack existente:** Flutter (`sdk: ^3.13.2`), `just_audio`, `audio_service`, `audio_session`, `sqflite`, `shared_preferences`, `permission_handler`, `youtube_explode_dart`, `path_provider` + código nativo Android em Kotlin (`MainActivity.kt`, `DownloadManagerBridge.kt`).
- **Sem dependências externas desnecessárias:** Reaproveitar os pacotes já presentes em `pubspec.yaml` e os assets visuais já presentes na raiz do repositório (`Retrato Anime Neon com Fones e Música.png` e `Ícone Neon de Música Roxa.png`), copiando-os para `appmusic/assets/images/`.
- **Compatibilidade Android:** Suportar Android 9 e Android 10–15+ (Scoped Storage, `READ_MEDIA_AUDIO`, `POST_NOTIFICATIONS`, foreground service `mediaPlayback`).

---

## 4. Abordagens Avaliadas

1. **Abordagem 1 — MusicPlay Completo com Busca Híbrida (Escolhida pelo usuário):**
   - Implementa Splash + Onboarding (3 telas) e as 4 abas das imagens (`Início`, `Busca`, `Download`, `Perfil`), com busca híbrida local + YouTube (chips, categorias, download em 1 toque), correção completa de playlists, exibição de capas em todas as telas, todas as subtelas do Perfil e APK Release otimizado.
   - *Por que venceu:* Torna todas as seções visuais das imagens (*Buscas populares*, *Categorias*, *Novidades*, *Playlists em destaque*, *Perfil*) reais e úteis, sem depender de novos pacotes pesados.
2. **Abordagem 2 — MusicPlay 100% Local na Busca:**
   - Mesmo visual, porém chips e categorias filtrariam apenas arquivos já baixados. Descartada porque deixaria categorias vazias para a maioria das bibliotecas locais.
3. **Abordagem 3 — Manter 5 abas atuais com tema roxo:**
   - Descartada por não corresponder à arquitetura visual das imagens de referência.

---

## 5. Sistema Visual e Direção de Design (`frontend-design`)

### Paleta de Cores (Dark Neon Violet)
- `voidBlack` (`#07050C`): Fundo principal profundo das telas (evita cinza lavado e destaca o brilho neon).
- `surfaceDark` (`#130F1E`): Cards principais, itens de menu do Perfil, blocos de categorias e barra inferior.
- `surfaceElevated` (`#1C152E`): Campo de busca, chips inativos (`Buscas populares`), MiniPlayer e diálogos.
- `neonPurple` (`#8B2CF5`): Botões principais em pílula (`Próximo →`, `Começar →`, `Ouvir agora ▶`, `Baixar Músicas`) e destaque ativo.
- `electricViolet` (`#B565FF`): Brilhos secundários, bordas neon sutis (`1px` com baixa opacidade), palavra `Play` na marca `MusicPlay`, ícones de categorias e indicadores ativos.
- `textPrimary` (`#F8F7FC`) e `textMuted` (`#9E96B0`): Hierarquia tipográfica limpa de alto contraste.

### Tipografia e Hierarquia
- Fonte sans-serif geométrica limpa do sistema com escala clara de pesos:
  - Marca `MusicPlay` e títulos de Onboarding/Hero: `26–30px`, `FontWeight.w800`, `letterSpacing: -0.6`.
  - Cabeçalhos de seção (`Playlists em destaque`, `Categorias`, `Músicas baixadas`): `18px`, `FontWeight.w700`, alinhados à esquerda com ação `Ver mais >` em `#B565FF` (`13px`, `w600`).
  - Títulos de faixa: `15px`, `FontWeight.w600`; artista/subtítulo: `13px`, `FontWeight.w400` em `#9E96B0`.

### Estrutura Espacial (Wireframes de Referência)
```text
[Splash]               [Onboarding 1..3]       [Shell Principal - 4 Abas]
+------------------+   +------------------+    +----------------------+
|                  |   |            1 / 3 |    | MusicPlay         🔔 |
|  (Arte Anime     |   |                  |    | +------------------+ |
|   Neon Fones)    |   |  (Ilustração     |    | | Música sem | IMG | |
|                  |   |   Neon Central)  |    | | limites    |ANIME| |
|      |||         |   |                  |    | | [Ouvir ▶]  |     | |
|   MusicPlay      |   |   Título Forte   |    | +------------------+ |
| Sua música...    |   |   Destaque Roxo  |    | Playlists   Ver mais>|
|                  |   |  Subtítulo curto |    | [Hits] [Anime] [Trap]|
|       ◌          |   |      ● ○ ○       |    | Recomendado Ver mais>|
|  Carregando...   |   | [  Próximo ->  ] |    | [Capa] Título      ⋮ |
+------------------+   +------------------+    +----------------------+
                                               | [MiniPlayer Ativo]   |
                                               | 🏠   🔍   ⬇️   👤    |
                                               +----------------------+
```

---

## 6. Arquitetura Funcional Detalhada

### 6.1. Splash e Onboarding de Primeira Abertura
- **Splash Screen:** Exibida durante a inicialização do `AudioService` e leitura inicial de preferências/biblioteca (com duração mínima suave de ~1.2s na abertura a frio para evitar piscada brusca). Exibe `assets/images/anime_hero.png` com máscara radial escura nas bordas, ícone de ondas sonoras roxo, `MusicPlay`, `"Sua música, do seu jeito!"` e indicador circular roxo com `"Carregando..."`.
- **Onboarding (`OnboardingScreen`):** Controlado pela flag `onboarding_completed` no `SharedPreferences`.
  - `PageView` com 3 páginas, contador `1 / 3`, `2 / 3`, `3 / 3` no canto superior direito, ilustrações vetoriais/neon dedicadas (1: Fones 3D em órbita neon; 2: Smartphone player com ondas; 3: Coroa neon sobre equalizador), indicadores de página e botão pílula em largura total (`Próximo →` nas páginas 1–2 e `Começar →` na página 3).
  - Pode ser reaberto a qualquer momento em `Perfil > Configurações > Rever tela de boas-vindas`.

### 6.2. Correção Definitiva de Playlists (`_dependents.isEmpty`) e Melhorias de Uso
- **Causa raiz corrigida:** Substituir funções que criam e descartam `TextEditingController` fora da árvore de widgets (`_askForName`, `_createPlaylistName`, etc.) por widgets `StatefulWidget` dedicados (`TextInputDialog`) que instanciam o `TextEditingController` em `initState()` e só chamam `dispose()` no `State.dispose()`, depois que a animação de saída do `DialogRoute` terminou por completo.
- **Fluxo ao criar Playlist:**
  1. Usuário informa o nome da nova playlist;
  2. Logo após salvar (ou através do botão `"Adicionar músicas"` dentro da playlist), abre-se um seletor de músicas (`TrackPickerSheet`) com busca e checkboxes para já popular a playlist recém-criada;
- **Reatividade em rotas internas:** `PlaylistDetailScreen` escuta `AppController` via `ListenableBuilder`, atualizando a lista imediatamente ao adicionar, remover, reordenar, favoritar ou renomear.
- **Adicionar faixa individual (`TrackTile`):** O diálogo `"Adicionar à playlist"` passa a indicar quais playlists já possuem aquela música, adiciona sem remover por engano, permite criar nova playlist ali mesmo e mostra `SnackBar` de confirmação.

### 6.3. Exibição da Capa/CD Baixada
- **Preservação do backend atual:** `DownloadManagerBridge.kt` continua salvando `artwork_{mediaId}.jpg` em `context.filesDir` e `MainActivity.kt` continua resolvendo a capa via `artwork_{mediaId}.jpg` -> `MediaMetadataRetriever` -> `loadThumbnail` -> `albumart`.
- **Correções para exibição garantida:**
  1. **`ArtworkTile` (`lib/widgets/artwork_tile.dart`):** Não armazenar `null` permanentemente no cache em memória (apenas bytes válidos `Uint8List` não vazios são cacheados) e adicionar método `ArtworkTile.evict(int mediaId)` / `clearCache()` acionado quando novos downloads são importados. Suportar formato arredondado padrão e formato circular de CD (`isDisc: true`) para o Player.
  2. **Fallback de capa no `DownloadService`:** Ao baixar a miniatura de um vídeo do YouTube antes da importação, caso `artworkUrl` (`maxresdefault.jpg` ou proxy Piped) retorne HTTP 404/erro, tentar automaticamente `https://i.ytimg.com/vi/{videoId}/hqdefault.jpg` e `mqdefault.jpg` para que o arquivo `artwork_{mediaId}.jpg` seja sempre salvo.
  3. **Aba `Download` e Fila:** Na seção `"Músicas baixadas"`, renderizar `ArtworkTile` para cada faixa concluída (e miniatura `artworkUrl` para jobs em andamento na fila), além de exibir `ArtworkTile` nos itens da Fila de Reprodução do `PlayerScreen`.
  4. **Notificação e Tela de Bloqueio:** Em `MainActivity.querySongs()`, verificar se `File(filesDir, "artwork_$id.jpg")` existe e enviar `artworkUri` (`Uri.fromFile(...)`) para o `AudioTrack`, usando-o em `MediaItem.artUri` para que a capa apareça também nos controles de mídia do Android.

### 6.4. As 4 Abas e Funcionalidades Restantes do Aplicativo de Música
1. **Aba `Início` (`HomeScreen`):**
   - Top bar com logo `MusicPlay` e botão de notificações (mostra sheet com histórico recente de downloads concluídos e avisos do sistema).
   - Card Hero `"Música sem limites"` com `anime_hero.png` e botão `"Ouvir agora ▶"` (inicia reprodução da biblioteca; se vazia, navega para a aba `Busca`/`Download`).
   - **Playlists em destaque** (`Ver mais >` abre `PlaylistsScreen`): exibe cards quadrados neon combinando coleções automáticas inteligentes (*Hits do Momento* = mais tocadas; *Favoritas*; *Recentes*) e as playlists criadas pelo usuário.
   - **Recomendado para você** (`Ver mais >` abre `LibraryScreen`): faixas sugeridas com base no histórico/recentes com capa, título, artista e menu `⋮`.
2. **Aba `Busca` (`SearchScreen` — Busca Híbrida):**
   - Campo `"Buscar músicas, artistas..."` com debounce.
   - **Buscas populares:** chips `Trap`, `Anime`, `Rock`, `Funk`, `Eletrônica`, `Internacional`, `MPB`.
   - **Categorias** (`Ver mais >` expande categorias adicionais como `Sertanejo`, `Lo-Fi`, `Phonk`, `Acústico`): grade 3x2 (`Pop`, `Eletrônica`, `Hip Hop`, `Rock`, `Games`, `Anime`) com ícones neon.
   - **Novidades / Resultados:**
     - Filtra instantaneamente músicas locais correspondentes (toque para reproduzir).
     - Consulta resultados do YouTube via `MusicSearchService` (`YoutubeExplode` com fallback em API Piped), exibindo miniatura, título, artista, duração e botão de download rápido em 1 toque (enfileira áudio M4A/AAC e mostra indicador de progresso/concluído) ou menu `⋮` para escolher formato (Áudio/Vídeo).
     - Se o dispositivo estiver offline, exibe normalmente as músicas locais e Novidades da biblioteca sem erro bloqueante.
3. **Aba `Download` (`DownloadScreen`):**
   - Topo com título `"Downloads"` e botão `⚙️` (`SettingsScreen`).
   - Bloco Hero com anel neon de download, `"Suas músicas offline"`, subtítulo e botão `"Baixar Músicas"` que abre o modal/formulário de colar link ou ID do YouTube / link direto com preview da capa e seleção de formato.
   - Se houver downloads ativos/pendentes/com falha na fila, exibe-os logo abaixo com barra de progresso neon, velocidade, cancelar/retentar.
   - Seção `"Músicas baixadas"` (`Ver mais >`): lista das músicas baixadas com `ArtworkTile`, título, artista e badge circular roxo de concluído (`✓`), reproduzindo ao tocar.
4. **Aba `Perfil` (`ProfileScreen`) e Subtelas:**
   - Banner superior com `anime_hero.png`, engrenagem `⚙️`, avatar circular com borda neon, nome e `@handle` editáveis ao tocar (salvos em `SharedPreferences`, iniciando com `"João Nicolas"` / `"@JoaoNicolasFreitas"` e selo `"👑 Premium"` conforme a referência, totalmente personalizável pelo usuário).
   - Barra de estatísticas reais: **Músicas** (contagem da biblioteca), **Playlists** (contagem real), **Ouvidas** (tempo real ouvido monitorado pelo `AppController` durante reprodução ativa, exibido em minutos/horas).
   - Menu funcional completo:
     - `Minha Biblioteca` -> `LibraryScreen` (com abas `Músicas`, `Artistas`, `Álbuns`, busca, ordenação e multisseleção);
     - `Playlists` -> `PlaylistsScreen`;
     - `Favoritos` -> `FavoritesScreen` (lista de favoritos com Tocar Tudo / Aleatório);
     - `Histórico` -> `HistoryScreen` (últimas faixas ouvidas persistidas localmente + opção de limpar);
     - `Configurações` -> `SettingsScreen` (editar perfil, URL do servidor Python `yt-dlp`, reescanear biblioteca, rever Onboarding, permissões);
     - `Ajuda e Suporte` -> `HelpSupportScreen` (FAQ prático offline, dicas de download sem erro 403, status de permissões e versão);
     - `Sair` -> Diálogo de confirmação que pausa o player e encerra o app via `SystemNavigator.pop()`.
5. **Player Expandido (`PlayerScreen`):**
   - Visual neon roxo escuro com destaque para a capa/CD da música (alternável entre capa grande com brilho neon e visual de CD), título, artista, favoritar, adicionar à playlist, **Sleep Timer** (15/30/45/60 min), **Velocidade** (`0.75x`, `1.0x`, `1.25x`, `1.5x`), barra de progresso, controles de reprodução e Fila com capas.

### 6.5. Correções no APK e Nativo Android
- **Execução assíncrona no Kotlin (`MainActivity.kt` e `DownloadManagerBridge.kt`):** Mover `querySongs`, `queryArtwork` e `importDownloadedAudio` para um `ExecutorService` em segundo plano, retornando o resultado ao Flutter na `Looper.getMainLooper()`. Isso elimina travamentos de frame ao carregar dezenas de capas simultaneamente.
- **Manifesto Android (`AndroidManifest.xml`):** Adicionar `android:usesCleartextTraffic="true"` em `<application>` (necessário para o servidor local Python `http://` e links diretos HTTP) e ajustar `android:label="MusicPlay"`.
- **Temas Nativos (`styles.xml` / `values-v31/styles.xml`):** Isolar `android:windowSplashScreenBackground` para API 31+ e padronizar o fundo escuro `#07050C` em `values` e `values-night`.
- **Build Release (`build.gradle.kts` / `proguard-rules.pro`):** Configurar regras ProGuard seguras para `audio_service` e `just_audio`, compilar `flutter build apk --release` e disponibilizar o APK otimizado em `AppMusic-APK/MusicPlay-release.apk` (mantendo ou atualizando também o caminho esperado na pasta `AppMusic-APK/`).

---

## 7. Decisões Deixadas ao Implementador

- Organização interna dos widgets reutilizáveis em `lib/widgets/` e `lib/theme/` para manter arquivos enxutos e bem testáveis.
- Desenho exato em `CustomPainter` / composição de ícones neon para as 3 ilustrações do Onboarding e cards de playlists automáticas, respeitando fielmente a composição e as cores das imagens de referência.
- Quantidade máxima de itens armazenados no histórico local (ex.: últimas 100 reproduções) e debounce da barra de busca online (ex.: 450ms + submissão explícita).
