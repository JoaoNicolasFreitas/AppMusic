import 'package:flutter/material.dart';

import '../models/audio_track.dart';
import '../providers/app_controller.dart';
import '../theme/music_play_theme.dart';
import '../widgets/artwork_tile.dart';
import '../widgets/mini_player.dart';

class HistoryScreen extends StatelessWidget {
  const HistoryScreen({required this.controller, super.key});

  final AppController controller;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: controller,
    builder: (context, _) {
      final entries = controller.history;
      final trackById = <int, AudioTrack>{
        for (final t in controller.tracks) t.id: t,
      };

      return Scaffold(
        backgroundColor: MusicPlayColors.canvasWhite,
        appBar: AppBar(
          title: const Text('Histórico de reprodução'),
          actions: [
            if (entries.isNotEmpty)
              TextButton(
                onPressed: controller.clearHistory,
                child: const Text('Limpar'),
              ),
          ],
        ),
        body: MusicPlayAppBackground(
          imageOpacity: 0.08,
          child: ListView(
            padding: const EdgeInsets.fromLTRB(18, 10, 18, 28),
            children: [
              Container(
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  color: MusicPlayColors.surfaceWhite,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: MusicPlayColors.lavenderBorder),
                  boxShadow: MusicPlayTheme.softCardShadow(),
                ),
                child: Row(
                  children: [
                    Container(
                      width: 48,
                      height: 48,
                      decoration: BoxDecoration(
                        color: MusicPlayColors.lavenderTint,
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: const Icon(
                        Icons.access_time_filled_rounded,
                        color: MusicPlayColors.royalViolet,
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            '${controller.formattedListeningTime} ouvidas no total',
                            style: const TextStyle(
                              color: MusicPlayColors.inkDeep,
                              fontSize: 17,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            '${entries.length} reproduções recentes salvas neste aparelho',
                            style: const TextStyle(
                              color: MusicPlayColors.inkMuted,
                              fontSize: 13,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 18),
              if (entries.isEmpty)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 48, horizontal: 20),
                  child: Column(
                    children: [
                      Icon(
                        Icons.history_rounded,
                        size: 52,
                        color: MusicPlayColors.royalViolet,
                      ),
                      SizedBox(height: 14),
                      Text(
                        'Seu histórico está vazio',
                        style: TextStyle(
                          color: MusicPlayColors.inkDeep,
                          fontSize: 18,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      SizedBox(height: 8),
                      Text(
                        'As músicas que você ouvir aparecerão automaticamente aqui.',
                        textAlign: TextAlign.center,
                        style: TextStyle(color: MusicPlayColors.inkMuted),
                      ),
                    ],
                  ),
                )
              else
                for (final entry in entries)
                  Builder(
                    builder: (context) {
                      final track = trackById[entry.trackId];
                      return Card(
                        child: ListTile(
                          leading: track != null
                              ? ArtworkTile(
                                  track: track,
                                  size: 48,
                                  borderRadius: 12,
                                )
                              : Container(
                                  width: 48,
                                  height: 48,
                                  decoration: BoxDecoration(
                                    color: MusicPlayColors.lavenderTint,
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                  child: const Icon(
                                    Icons.music_note_rounded,
                                    color: MusicPlayColors.royalViolet,
                                  ),
                                ),
                          title: Text(
                            entry.title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: MusicPlayColors.inkDeep,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          subtitle: Text(
                            '${entry.artist} · ${_formatTimestamp(entry.playedAtMillis)}',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: MusicPlayColors.inkMuted,
                              fontSize: 12.5,
                            ),
                          ),
                          trailing: track != null
                              ? const Icon(
                                  Icons.play_circle_fill_rounded,
                                  color: MusicPlayColors.royalViolet,
                                )
                              : null,
                          onTap: track == null
                              ? null
                              : () => controller.safePlayTrack(track),
                        ),
                      );
                    },
                  ),
            ],
          ),
        ),
        bottomNavigationBar: MiniPlayer(controller: controller),
      );
    },
  );

  String _formatTimestamp(int millis) {
    if (millis <= 0) return 'Recentemente';
    final diff = DateTime.now().difference(
      DateTime.fromMillisecondsSinceEpoch(millis),
    );
    if (diff.inMinutes < 1) return 'Agora mesmo';
    if (diff.inMinutes < 60) return 'Há ${diff.inMinutes} min';
    if (diff.inHours < 24) return 'Há ${diff.inHours}h';
    return 'Há ${diff.inDays}d';
  }
}
