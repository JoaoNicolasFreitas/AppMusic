import 'package:flutter/material.dart';

import '../providers/app_controller.dart';
import '../theme/music_play_theme.dart';
import '../widgets/mini_player.dart';

class HelpSupportScreen extends StatelessWidget {
  const HelpSupportScreen({required this.controller, super.key});

  final AppController controller;

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: MusicPlayColors.canvasWhite,
    appBar: AppBar(title: const Text('Ajuda e Suporte')),
    body: MusicPlayAppBackground(
      imageOpacity: 0.08,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(18, 12, 18, 32),
        children: [
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [
                  MusicPlayColors.surfaceWhite,
                  MusicPlayColors.lavenderTint,
                ],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(22),
              border: Border.all(color: MusicPlayColors.lavenderBorder),
              boxShadow: MusicPlayTheme.softCardShadow(),
            ),
            child: const Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                MusicPlayBrand(fontSize: 24),
                SizedBox(height: 8),
                Text(
                  'Central rápida de dúvidas para aproveitar suas músicas offline, capas, playlists e downloads sem bloqueio.',
                  style: TextStyle(
                    color: MusicPlayColors.inkMuted,
                    height: 1.4,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),
          const _FaqCard(
            icon: Icons.search_rounded,
            title: 'Como encontrar e baixar novas músicas?',
            body:
                'Na aba Busca, digite o nome da música ou toque em uma categoria (Trap, Anime, Rock...) e pressione a seta roxa para baixar o áudio M4A/AAC em 1 toque. Você também pode colar links diretos do YouTube na aba Download.',
          ),
          const _FaqCard(
            icon: Icons.album_rounded,
            title: 'Como funcionam as capas (CD) das músicas?',
            body:
                'Ao baixar pelo MusicPlay, a capa oficial é salva automaticamente junto à música e exibida nas listas, na notificação do Android e no disco CD do Player. Se quiser recarregar as miniaturas, use "Recarregar capas" nas Configurações.',
          ),
          const _FaqCard(
            icon: Icons.queue_music_rounded,
            title: 'Como criar e organizar Playlists?',
            body:
                'Em Perfil > Playlists (ou em "Ver mais" na tela Início), toque em "Nova playlist", dê um nome e selecione quantas músicas quiser. Dentro da playlist você pode arrastar para reordenar ou tocar em modo aleatório.',
          ),
          const _FaqCard(
            icon: Icons.shield_outlined,
            title: 'Download sem Erro 403',
            body:
                'O MusicPlay extrai a faixa AAC nativa diretamente no dispositivo em menos de 0,3s, evitando bloqueios 403 do YouTube e mantendo arquivos leves (~3 MB) com qualidade original.',
          ),
        ],
      ),
    ),
    bottomNavigationBar: MiniPlayer(controller: controller),
  );
}

class _FaqCard extends StatelessWidget {
  const _FaqCard({
    required this.icon,
    required this.title,
    required this.body,
  });

  final IconData icon;
  final String title;
  final String body;

  @override
  Widget build(BuildContext context) => Card(
    margin: const EdgeInsets.only(bottom: 12),
    child: Padding(
      padding: const EdgeInsets.all(16),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: MusicPlayColors.lavenderTint,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icon, color: MusicPlayColors.royalViolet, size: 22),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    color: MusicPlayColors.inkDeep,
                    fontWeight: FontWeight.w700,
                    fontSize: 15,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  body,
                  style: const TextStyle(
                    color: MusicPlayColors.inkMuted,
                    fontSize: 13.5,
                    height: 1.42,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    ),
  );
}
