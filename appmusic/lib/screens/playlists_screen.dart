import 'package:audio_service/audio_service.dart';
import 'package:flutter/material.dart';

import '../models/audio_track.dart';
import '../providers/app_controller.dart';
import '../theme/music_play_theme.dart';
import '../widgets/artwork_tile.dart';
import '../widgets/mini_player.dart';
import '../widgets/text_input_dialog.dart';
import '../widgets/track_picker_sheet.dart';
import '../widgets/track_tile.dart';

class PlaylistsScreen extends StatelessWidget {
  const PlaylistsScreen({
    required this.controller,
    this.standalone = false,
    super.key,
  });

  final AppController controller;
  final bool standalone;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: controller,
    builder: (context, _) {
      final playlists = controller.catalog.playlists;
      final body = playlists.isEmpty
          ? Center(
              child: Padding(
                padding: const EdgeInsets.all(28),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 78,
                      height: 78,
                      decoration: const BoxDecoration(
                        shape: BoxShape.circle,
                        color: MusicPlayColors.lavenderTint,
                      ),
                      child: const Icon(
                        Icons.queue_music_rounded,
                        size: 38,
                        color: MusicPlayColors.royalViolet,
                      ),
                    ),
                    const SizedBox(height: 16),
                    Text(
                      'Suas playlists começam aqui',
                      style: Theme.of(context).textTheme.titleLarge?.copyWith(
                        color: MusicPlayColors.inkDeep,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 8),
                    const Text(
                      'Crie uma playlist personalizada e escolha suas músicas favoritas.',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: MusicPlayColors.inkMuted),
                    ),
                    const SizedBox(height: 20),
                    NeonPillButton(
                      label: 'Criar playlist',
                      leadingIcon: Icons.add_rounded,
                      onPressed: () => _createPlaylist(context),
                    ),
                  ],
                ),
              ),
            )
          : ListView(
              padding: const EdgeInsets.fromLTRB(18, 12, 18, 100),
              children: [
                for (final entry in playlists.entries)
                  _PlaylistCard(
                    controller: controller,
                    name: entry.key,
                    trackCount: controller.tracksInPlaylist(entry.key).length,
                  ),
              ],
            );

      return Scaffold(
        backgroundColor: standalone
            ? MusicPlayColors.canvasWhite
            : Colors.transparent,
        appBar: standalone
            ? AppBar(
                title: const Text('Playlists'),
                actions: [
                  IconButton(
                    tooltip: 'Criar playlist',
                    onPressed: () => _createPlaylist(context),
                    icon: const Icon(Icons.add_rounded),
                  ),
                ],
              )
            : null,
        floatingActionButton: FloatingActionButton.extended(
          backgroundColor: MusicPlayColors.royalViolet,
          foregroundColor: Colors.white,
          onPressed: () => _createPlaylist(context),
          icon: const Icon(Icons.add_rounded),
          label: const Text('Nova playlist'),
        ),
        body: standalone
            ? MusicPlayAppBackground(imageOpacity: 0.08, child: body)
            : body,
        bottomNavigationBar: standalone
            ? MiniPlayer(controller: controller)
            : null,
      );
    },
  );

  Future<void> _createPlaylist(BuildContext context) async {
    final name = await showTextInputDialog(
      context,
      title: 'Criar playlist',
      label: 'Nome da playlist',
      hintText: 'Ex: Hits do Momento, Treino...',
    );
    if (name == null || !context.mounted) return;
    try {
      await controller.createPlaylist(name);
      if (!context.mounted) return;
      if (controller.tracks.isNotEmpty) {
        await showTrackPickerSheet(
          context,
          controller: controller,
          playlistName: name,
        );
      }
    } catch (error) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('$error')));
    }
  }
}

class _PlaylistCard extends StatelessWidget {
  const _PlaylistCard({
    required this.controller,
    required this.name,
    required this.trackCount,
  });

  final AppController controller;
  final String name;
  final int trackCount;

  @override
  Widget build(BuildContext context) {
    final resolvedTracks = controller.tracksInPlaylist(name);
    return Card(
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
        leading: resolvedTracks.isNotEmpty
            ? ArtworkTile(
                track: resolvedTracks.first,
                size: 54,
                borderRadius: 14,
              )
            : Container(
                width: 54,
                height: 54,
                decoration: BoxDecoration(
                  color: MusicPlayColors.lavenderTint,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: const Icon(
                  Icons.queue_music_rounded,
                  color: MusicPlayColors.royalViolet,
                ),
              ),
        title: Text(
          name,
          style: const TextStyle(
            color: MusicPlayColors.inkDeep,
            fontWeight: FontWeight.w700,
          ),
        ),
        subtitle: Text(
          '$trackCount ${trackCount == 1 ? 'música' : 'músicas'}',
          style: const TextStyle(color: MusicPlayColors.inkMuted),
        ),
        trailing: const Icon(
          Icons.chevron_right_rounded,
          color: MusicPlayColors.inkMuted,
        ),
        onTap: () => Navigator.of(context).push(
          MaterialPageRoute<void>(
            builder: (_) => PlaylistDetailScreen(
              controller: controller,
              playlistName: name,
            ),
          ),
        ),
      ),
    );
  }
}

class PlaylistDetailScreen extends StatefulWidget {
  const PlaylistDetailScreen({
    required this.controller,
    required this.playlistName,
    super.key,
  });

  final AppController controller;
  final String playlistName;

  @override
  State<PlaylistDetailScreen> createState() => _PlaylistDetailScreenState();
}

class _PlaylistDetailScreenState extends State<PlaylistDetailScreen> {
  late String _currentName;

  @override
  void initState() {
    super.initState();
    _currentName = widget.playlistName;
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: widget.controller,
    builder: (context, _) {
      final tracks = widget.controller.tracksInPlaylist(_currentName);
      return Scaffold(
        backgroundColor: MusicPlayColors.canvasWhite,
        appBar: AppBar(
          title: Text(
            _currentName,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          actions: [
            IconButton(
              tooltip: 'Adicionar músicas',
              onPressed: () => showTrackPickerSheet(
                context,
                controller: widget.controller,
                playlistName: _currentName,
              ),
              icon: const Icon(Icons.playlist_add_rounded),
            ),
            PopupMenuButton<_PlaylistAction>(
              onSelected: (action) => _handleAction(context, action),
              itemBuilder: (context) => const [
                PopupMenuItem(
                  value: _PlaylistAction.rename,
                  child: Text('Renomear'),
                ),
                PopupMenuItem(
                  value: _PlaylistAction.delete,
                  child: Text('Excluir playlist'),
                ),
              ],
            ),
          ],
        ),
        body: MusicPlayAppBackground(
          imageOpacity: 0.08,
          child: tracks.isEmpty
              ? Center(
                  child: Padding(
                    padding: const EdgeInsets.all(28),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(
                          Icons.library_music_outlined,
                          size: 52,
                          color: MusicPlayColors.royalViolet,
                        ),
                        const SizedBox(height: 14),
                        Text(
                          'Esta playlist está vazia',
                          style: Theme.of(context).textTheme.titleLarge
                              ?.copyWith(
                                color: MusicPlayColors.inkDeep,
                                fontWeight: FontWeight.w700,
                              ),
                        ),
                        const SizedBox(height: 8),
                        const Text(
                          'Toque abaixo para selecionar músicas da sua biblioteca.',
                          textAlign: TextAlign.center,
                          style: TextStyle(color: MusicPlayColors.inkMuted),
                        ),
                        const SizedBox(height: 20),
                        NeonPillButton(
                          label: 'Adicionar músicas',
                          leadingIcon: Icons.add_rounded,
                          onPressed: () => showTrackPickerSheet(
                            context,
                            controller: widget.controller,
                            playlistName: _currentName,
                          ),
                        ),
                      ],
                    ),
                  ),
                )
              : Column(
                  children: [
                    Padding(
                      padding: const EdgeInsets.fromLTRB(20, 12, 20, 14),
                      child: Container(
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: MusicPlayColors.surfaceWhite,
                          borderRadius: BorderRadius.circular(22),
                          border: Border.all(
                            color: MusicPlayColors.lavenderBorder,
                          ),
                          boxShadow: MusicPlayTheme.softCardShadow(),
                        ),
                        child: Row(
                          children: [
                            ArtworkTile(
                              track: tracks.first,
                              size: 72,
                              borderRadius: 18,
                            ),
                            const SizedBox(width: 14),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    _currentName,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      color: MusicPlayColors.inkDeep,
                                      fontSize: 17,
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    '${tracks.length} ${tracks.length == 1 ? 'música' : 'músicas'}',
                                    style: const TextStyle(
                                      color: MusicPlayColors.inkMuted,
                                      fontSize: 13,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            IconButton.filledTonal(
                              tooltip: 'Ordem aleatória',
                              onPressed: () => _playShuffle(tracks),
                              icon: const Icon(Icons.shuffle_rounded),
                            ),
                            const SizedBox(width: 8),
                            FilledButton.icon(
                              onPressed: () => _playAll(tracks),
                              icon: const Icon(Icons.play_arrow_rounded),
                              label: const Text('Tocar'),
                            ),
                          ],
                        ),
                      ),
                    ),
                    Expanded(
                      child: ReorderableListView.builder(
                        padding: const EdgeInsets.only(bottom: 24),
                        itemCount: tracks.length,
                        onReorderItem: (oldIndex, newIndex) =>
                            widget.controller.reorderPlaylistTrack(
                              _currentName,
                              oldIndex,
                              newIndex > oldIndex ? newIndex + 1 : newIndex,
                            ),
                        itemBuilder: (context, index) {
                          final track = tracks[index];
                          return TrackTile(
                            key: ValueKey('pl_${_currentName}_${track.id}'),
                            controller: widget.controller,
                            track: track,
                            playlistName: _currentName,
                            onPlay: () => widget.controller.playTrack(
                              track,
                              fromQueue: tracks,
                            ),
                          );
                        },
                      ),
                    ),
                  ],
                ),
        ),
        bottomNavigationBar: MiniPlayer(controller: widget.controller),
      );
    },
  );

  Future<void> _playAll(List<AudioTrack> tracks) async {
    try {
      await widget.controller.audioHandler.setShuffleMode(
        AudioServiceShuffleMode.none,
      );
      await widget.controller.playTrack(tracks.first, fromQueue: tracks);
    } catch (error) {
      widget.controller.reportError(error);
    }
  }

  Future<void> _playShuffle(List<AudioTrack> tracks) async {
    try {
      final shuffled = List<AudioTrack>.from(tracks)..shuffle();
      await widget.controller.playTrack(shuffled.first, fromQueue: shuffled);
    } catch (error) {
      widget.controller.reportError(error);
    }
  }

  Future<void> _handleAction(
    BuildContext context,
    _PlaylistAction action,
  ) async {
    if (action == _PlaylistAction.rename) {
      final newName = await showTextInputDialog(
        context,
        title: 'Renomear playlist',
        label: 'Nome da playlist',
        initialValue: _currentName,
      );
      if (newName == null || newName == _currentName) return;
      try {
        await widget.controller.renamePlaylist(_currentName, newName);
        if (mounted) {
          setState(() => _currentName = newName);
        }
      } catch (error) {
        if (!context.mounted) return;
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('$error')));
      }
      return;
    }

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Excluir playlist?'),
        content: const Text('As músicas continuarão salvas no dispositivo.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Excluir'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    await widget.controller.deletePlaylist(_currentName);
    if (context.mounted) Navigator.pop(context);
  }
}

enum _PlaylistAction { rename, delete }
