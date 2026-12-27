import 'package:audio_service/audio_service.dart';
import 'package:flutter/material.dart';

import '../models/audio_track.dart';
import '../providers/app_controller.dart';
import '../screens/player_screen.dart';
import '../theme/music_play_theme.dart';
import 'artwork_tile.dart';

class MiniPlayer extends StatelessWidget {
  const MiniPlayer({
    required this.controller,
    this.safeArea = true,
    super.key,
  });

  final AppController controller;
  final bool safeArea;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: controller,
    builder: (context, _) => StreamBuilder<MediaItem?>(
      stream: controller.audioHandler.mediaItem,
      initialData: controller.audioHandler.mediaItem.value,
      builder: (context, itemSnapshot) {
        final item = itemSnapshot.data;
        if (item == null) return const SizedBox.shrink();
        final id = int.tryParse(item.id);
        AudioTrack? track;
        for (final candidate in controller.tracks) {
          if (candidate.id == id) {
            track = candidate;
            break;
          }
        }
        if (track == null) return const SizedBox.shrink();

        final bar = Container(
          margin: EdgeInsets.fromLTRB(12, safeArea ? 4 : 0, 12, 8),
          decoration: BoxDecoration(
            color: MusicPlayColors.surfaceWhite,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: MusicPlayColors.lavenderBorder),
            boxShadow: MusicPlayTheme.softCardShadow(opacity: 0.12),
          ),
          child: Material(
            color: Colors.transparent,
            child: InkWell(
              borderRadius: BorderRadius.circular(18),
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => PlayerScreen(controller: controller),
                ),
              ),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(10, 8, 6, 8),
                child: Row(
                  children: [
                    ArtworkTile(track: track, size: 44, borderRadius: 12),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            item.title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: MusicPlayColors.inkDeep,
                              fontWeight: FontWeight.w700,
                              fontSize: 14,
                            ),
                          ),
                          Text(
                            item.artist ?? '',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: MusicPlayColors.inkMuted,
                              fontSize: 12,
                            ),
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      tooltip: 'Música anterior',
                      onPressed: () => _runAudioAction(
                        controller,
                        controller.audioHandler.skipToPrevious(),
                      ),
                      icon: const Icon(
                        Icons.skip_previous_rounded,
                        color: MusicPlayColors.inkDeep,
                      ),
                    ),
                    StreamBuilder<PlaybackState>(
                      stream: controller.audioHandler.playbackState,
                      initialData: controller.audioHandler.playbackState.value,
                      builder: (context, stateSnapshot) {
                        final isPlaying = stateSnapshot.data?.playing ?? false;
                        return IconButton(
                          tooltip: isPlaying ? 'Pausar' : 'Reproduzir',
                          onPressed: () => _playPause(controller, isPlaying),
                          icon: Icon(
                            isPlaying
                                ? Icons.pause_circle_filled_rounded
                                : Icons.play_circle_fill_rounded,
                            size: 32,
                            color: MusicPlayColors.royalViolet,
                          ),
                        );
                      },
                    ),
                    IconButton(
                      tooltip: 'Próxima música',
                      onPressed: () => _runAudioAction(
                        controller,
                        controller.audioHandler.skipToNext(),
                      ),
                      icon: const Icon(
                        Icons.skip_next_rounded,
                        color: MusicPlayColors.inkDeep,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );

        if (!safeArea) return bar;
        return SafeArea(top: false, child: bar);
      },
    ),
  );

  Future<void> _playPause(AppController controller, bool isPlaying) async {
    await _runAudioAction(
      controller,
      isPlaying
          ? controller.audioHandler.pause()
          : controller.audioHandler.play(),
    );
  }

  Future<void> _runAudioAction(
    AppController controller,
    Future<void> action,
  ) async {
    try {
      await action;
    } catch (error) {
      controller.reportError(error);
    }
  }
}
