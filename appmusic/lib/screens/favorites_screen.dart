import 'package:flutter/material.dart';

import '../models/audio_track.dart';
import '../providers/app_controller.dart';
import '../theme/music_play_theme.dart';
import '../widgets/mini_player.dart';
import '../widgets/track_tile.dart';

class FavoritesScreen extends StatelessWidget {
  const FavoritesScreen({required this.controller, super.key});

  final AppController controller;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: controller,
    builder: (context, _) {
      final favorites = controller.favorites;
      return Scaffold(
        backgroundColor: MusicPlayColors.canvasWhite,
        appBar: AppBar(title: const Text('Favoritos')),
        body: MusicPlayAppBackground(
          imageOpacity: 0.08,
          child: favorites.isEmpty
              ? Center(
                  child: Padding(
                    padding: const EdgeInsets.all(28),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Container(
                          width: 74,
                          height: 74,
                          decoration: const BoxDecoration(
                            shape: BoxShape.circle,
                            color: MusicPlayColors.lavenderTint,
                          ),
                          child: const Icon(
                            Icons.favorite_rounded,
                            size: 36,
                            color: MusicPlayColors.royalViolet,
                          ),
                        ),
                        const SizedBox(height: 16),
                        Text(
                          'Nenhuma música favorita ainda',
                          style: Theme.of(context).textTheme.titleLarge
                              ?.copyWith(
                                color: MusicPlayColors.inkDeep,
                                fontWeight: FontWeight.w800,
                              ),
                        ),
                        const SizedBox(height: 8),
                        const Text(
                          'Marque o coração no Player ou no menu de qualquer música para salvá-la aqui.',
                          textAlign: TextAlign.center,
                          style: TextStyle(color: MusicPlayColors.inkMuted),
                        ),
                      ],
                    ),
                  ),
                )
              : Column(
                  children: [
                    Padding(
                      padding: const EdgeInsets.fromLTRB(18, 8, 18, 12),
                      child: Row(
                        children: [
                          Expanded(
                            child: Text(
                              '${favorites.length} ${favorites.length == 1 ? 'música curtida' : 'músicas curtidas'}',
                              style: const TextStyle(
                                color: MusicPlayColors.inkMuted,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                          IconButton.filledTonal(
                            tooltip: 'Aleatório',
                            onPressed: () {
                              final shuffled = List<AudioTrack>.from(favorites)
                                ..shuffle();
                              controller.safePlayTrack(
                                shuffled.first,
                                fromQueue: shuffled,
                              );
                            },
                            icon: const Icon(Icons.shuffle_rounded),
                          ),
                          const SizedBox(width: 8),
                          FilledButton.icon(
                            onPressed: () => controller.safePlayTrack(
                              favorites.first,
                              fromQueue: favorites,
                            ),
                            icon: const Icon(Icons.play_arrow_rounded),
                            label: const Text('Tocar tudo'),
                          ),
                        ],
                      ),
                    ),
                    Expanded(
                      child: ListView.builder(
                        itemCount: favorites.length,
                        itemBuilder: (context, index) {
                          final track = favorites[index];
                          return TrackTile(
                            controller: controller,
                            track: track,
                            onPlay: () => controller.playTrack(
                              track,
                              fromQueue: favorites,
                            ),
                          );
                        },
                      ),
                    ),
                  ],
                ),
        ),
        bottomNavigationBar: MiniPlayer(controller: controller),
      );
    },
  );
}
