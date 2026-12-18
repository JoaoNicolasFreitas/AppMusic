import 'package:flutter/material.dart';

import '../models/audio_track.dart';
import '../models/download_job.dart';
import '../providers/app_controller.dart';
import '../theme/music_play_theme.dart';
import '../widgets/artwork_tile.dart';
import '../widgets/track_tile.dart';
import 'favorites_screen.dart';
import 'history_screen.dart';
import 'library_screen.dart';
import 'playlists_screen.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({
    required this.controller,
    this.onNavigateTab,
    super.key,
  });

  final AppController controller;
  final ValueChanged<int>? onNavigateTab;

  @override
  Widget build(BuildContext context) {
    final recent = controller.tracks.toList()
      ..sort((a, b) => (b.dateAdded ?? 0).compareTo(a.dateAdded ?? 0));
    final recommended = _recommendedTracks(recent);
    final customPlaylists = controller.catalog.playlists.keys.toList();

    return RefreshIndicator(
      color: MusicPlayColors.electricViolet,
      onRefresh: controller.refreshLibrary,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(18, 12, 18, 32),
        children: [
          // Top header: MusicPlay + Notification Bell
          Row(
            children: [
              const Expanded(child: MusicPlayBrand(fontSize: 25)),
              IconButton(
                tooltip: 'Notificações e atividades',
                onPressed: () => _showNotificationsSheet(context),
                icon: Stack(
                  clipBehavior: Clip.none,
                  children: [
                    const Icon(
                      Icons.notifications_none_rounded,
                      size: 26,
                      color: MusicPlayColors.textPrimary,
                    ),
                    if (controller.downloadService.jobs.any(
                      (j) => j.status == DownloadJobStatus.running,
                    ))
                      Positioned(
                        top: 2,
                        right: 2,
                        child: Container(
                          width: 8,
                          height: 8,
                          decoration: const BoxDecoration(
                            color: MusicPlayColors.electricViolet,
                            shape: BoxShape.circle,
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          _HeroBanner(
            onListenNow: () {
              if (controller.tracks.isEmpty) {
                onNavigateTab?.call(1);
                return;
              }
              controller.safePlayTrack(recent.first, fromQueue: recent);
            },
          ),
          const SizedBox(height: 18),
          SectionHeader(
            title: 'Playlists em destaque',
            actionLabel: 'Ver mais',
            onAction: () => Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) => PlaylistsScreen(
                  controller: controller,
                  standalone: true,
                ),
              ),
            ),
          ),
          SizedBox(
            height: 152,
            child: ListView(
              scrollDirection: Axis.horizontal,
              children: [
                _FeaturedCard(
                  title: 'Hits do\nMomento',
                  icon: Icons.workspace_premium_rounded,
                  gradientColors: const [
                    Color(0xFF43137A),
                    Color(0xFF1A0D33),
                  ],
                  onTap: () {
                    if (recent.isNotEmpty) {
                      controller.safePlayTrack(recent.first, fromQueue: recent);
                    } else {
                      Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          builder: (_) => HistoryScreen(controller: controller),
                        ),
                      );
                    }
                  },
                ),
                const SizedBox(width: 12),
                _FeaturedCard(
                  title: 'Favoritas',
                  icon: Icons.favorite_rounded,
                  gradientColors: const [
                    Color(0xFF5B1B99),
                    Color(0xFF1F0E3A),
                  ],
                  coverTrack: controller.favorites.firstOrNull,
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => FavoritesScreen(controller: controller),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                for (final playlistName in customPlaylists) ...[
                  _FeaturedCard(
                    title: playlistName,
                    icon: Icons.headphones_rounded,
                    gradientColors: const [
                      Color(0xFF391970),
                      Color(0xFF171029),
                    ],
                    coverTrack: controller
                        .tracksInPlaylist(playlistName)
                        .firstOrNull,
                    onTap: () => Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) => PlaylistDetailScreen(
                          controller: controller,
                          playlistName: playlistName,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                ],
                if (customPlaylists.isEmpty)
                  _FeaturedCard(
                    title: 'Sua Vibe\nMix',
                    icon: Icons.headphones_rounded,
                    gradientColors: const [
                      Color(0xFF38166D),
                      Color(0xFF150E26),
                    ],
                    onTap: () => Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) => PlaylistsScreen(
                          controller: controller,
                          standalone: true,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          SectionHeader(
            title: 'Recomendado para você',
            actionLabel: 'Ver mais',
            onAction: () => Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) => LibraryScreen(
                  controller: controller,
                  standalone: true,
                ),
              ),
            ),
          ),
          if (recommended.isEmpty)
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: MusicPlayColors.surfaceDark,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(
                  color: MusicPlayColors.electricViolet.withValues(alpha: 0.16),
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Sua biblioteca ainda está vazia',
                    style: TextStyle(fontWeight: FontWeight.w700, fontSize: 16),
                  ),
                  const SizedBox(height: 6),
                  const Text(
                    'Pesquise músicas na aba Busca ou cole um link na aba Download para começar.',
                    style: TextStyle(color: MusicPlayColors.textMuted),
                  ),
                  const SizedBox(height: 14),
                  NeonPillButton(
                    label: 'Descobrir músicas',
                    compact: true,
                    trailingIcon: Icons.search_rounded,
                    onPressed: () => onNavigateTab?.call(1),
                  ),
                ],
              ),
            )
          else
            for (final track in recommended.take(6))
              TrackTile(
                controller: controller,
                track: track,
                compactPadding: true,
                onPlay: () =>
                    controller.playTrack(track, fromQueue: recommended),
              ),
        ],
      ),
    );
  }

  List<AudioTrack> _recommendedTracks(List<AudioTrack> recent) {
    if (recent.isEmpty) return const [];
    final trackById = <int, AudioTrack>{for (final t in recent) t.id: t};
    final result = <AudioTrack>[];
    final seen = <int>{};
    for (final item in controller.history) {
      final found = trackById[item.trackId];
      if (found != null && seen.add(found.id)) {
        result.add(found);
      }
    }
    for (final track in recent) {
      if (seen.add(track.id)) {
        result.add(track);
      }
    }
    return result;
  }

  void _showNotificationsSheet(BuildContext context) {
    final jobs = controller.downloadService.jobs.reversed.take(8).toList();
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (sheetContext) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Atividade recente',
                style: TextStyle(fontSize: 19, fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 12),
              if (jobs.isEmpty)
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(
                    Icons.library_music_rounded,
                    color: MusicPlayColors.electricViolet,
                  ),
                  title: Text('${controller.tracks.length} músicas prontas'),
                  subtitle: const Text(
                    'Seus próximos downloads aparecerão aqui.',
                    style: TextStyle(color: MusicPlayColors.textMuted),
                  ),
                )
              else
                for (final job in jobs.take(4))
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: Icon(
                      job.status == DownloadJobStatus.completed
                          ? Icons.check_circle_rounded
                          : Icons.downloading_rounded,
                      color: MusicPlayColors.electricViolet,
                    ),
                    title: Text(
                      job.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    subtitle: Text(
                      job.status == DownloadJobStatus.completed
                          ? 'Download concluído e salvo offline'
                          : 'Status: ${job.status.name}',
                      style: const TextStyle(color: MusicPlayColors.textMuted),
                    ),
                  ),
            ],
          ),
        ),
      ),
    );
  }
}

class _HeroBanner extends StatelessWidget {
  const _HeroBanner({required this.onListenNow});

  final VoidCallback onListenNow;

  @override
  Widget build(BuildContext context) => Container(
    constraints: const BoxConstraints(minHeight: 208),
    clipBehavior: Clip.antiAlias,
    decoration: BoxDecoration(
      borderRadius: BorderRadius.circular(26),
      gradient: const LinearGradient(
        colors: [
          Color(0xFF1A0E30),
          Color(0xFF28124D),
          Color(0xFF0E081B),
        ],
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
      ),
      border: Border.all(
        color: MusicPlayColors.electricViolet.withValues(alpha: 0.25),
      ),
      boxShadow: [
        BoxShadow(
          color: MusicPlayColors.neonPurple.withValues(alpha: 0.22),
          blurRadius: 28,
          offset: const Offset(0, 10),
        ),
      ],
    ),
    child: Stack(
      children: [
        Positioned(
          right: -14,
          top: -8,
          bottom: -8,
          width: 220,
          child: ShaderMask(
            shaderCallback: (rect) => const LinearGradient(
              colors: [Colors.transparent, Colors.white, Colors.white],
              stops: [0.0, 0.35, 1.0],
              begin: Alignment.centerLeft,
              end: Alignment.centerRight,
            ).createShader(rect),
            blendMode: BlendMode.dstIn,
            child: Image.asset(
              'assets/images/anime_hero.png',
              fit: BoxFit.cover,
              errorBuilder: (context, error, stackTrace) =>
                  const SizedBox.shrink(),
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 22, 130, 22),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Text(
                'Música\nsem limites',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 27,
                  fontWeight: FontWeight.w800,
                  height: 1.08,
                  letterSpacing: -0.6,
                ),
              ),
              const SizedBox(height: 8),
              const Text(
                'Descubra, ouça e\nviva a sua vibe!',
                style: TextStyle(
                  color: Color(0xFFD6CEE8),
                  fontSize: 13,
                  height: 1.35,
                ),
              ),
              const SizedBox(height: 14),
              NeonPillButton(
                label: 'Ouvir agora',
                trailingIcon: Icons.play_arrow_rounded,
                compact: true,
                onPressed: onListenNow,
              ),
            ],
          ),
        ),
      ],
    ),
  );
}

class _FeaturedCard extends StatelessWidget {
  const _FeaturedCard({
    required this.title,
    required this.icon,
    required this.gradientColors,
    required this.onTap,
    this.coverTrack,
  });

  final String title;
  final IconData icon;
  final List<Color> gradientColors;
  final VoidCallback onTap;
  final AudioTrack? coverTrack;

  @override
  Widget build(BuildContext context) => SizedBox(
    width: 104,
    child: InkWell(
      borderRadius: BorderRadius.circular(20),
      onTap: onTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 104,
            height: 104,
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: gradientColors,
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(
                color: MusicPlayColors.electricViolet.withValues(alpha: 0.28),
              ),
              boxShadow: [
                BoxShadow(
                  color: MusicPlayColors.neonPurple.withValues(alpha: 0.22),
                  blurRadius: 16,
                  offset: const Offset(0, 6),
                ),
              ],
            ),
            child: coverTrack != null
                ? ArtworkTile(track: coverTrack!, size: 104, borderRadius: 20)
                : Center(
                    child: Icon(
                      icon,
                      size: 46,
                      color: MusicPlayColors.electricViolet,
                      shadows: [
                        Shadow(
                          color: MusicPlayColors.neonPurple.withValues(
                            alpha: 0.9,
                          ),
                          blurRadius: 20,
                        ),
                      ],
                    ),
                  ),
          ),
          const SizedBox(height: 8),
          Text(
            title,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              color: MusicPlayColors.textPrimary,
              fontSize: 12.5,
              fontWeight: FontWeight.w700,
              height: 1.18,
            ),
          ),
        ],
      ),
    ),
  );
}
