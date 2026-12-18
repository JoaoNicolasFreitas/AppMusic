import 'package:flutter/material.dart';

import '../models/audio_track.dart';
import '../providers/app_controller.dart';
import '../theme/music_play_theme.dart';
import 'artwork_tile.dart';
import 'text_input_dialog.dart';

class TrackTile extends StatelessWidget {
  const TrackTile({
    required this.controller,
    required this.track,
    required this.onPlay,
    this.playlistName,
    this.selectionMode = false,
    this.isSelected = false,
    this.onToggleSelected,
    this.showDownloadedBadge = false,
    this.subtitleOverride,
    this.compactPadding = false,
    super.key,
  });

  final AppController controller;
  final AudioTrack track;
  final Future<void> Function() onPlay;
  final String? playlistName;
  final bool selectionMode;
  final bool isSelected;
  final VoidCallback? onToggleSelected;
  final bool showDownloadedBadge;
  final String? subtitleOverride;
  final bool compactPadding;

  @override
  Widget build(BuildContext context) {
    final isFavorite = controller.catalog.favorites.contains('${track.id}');
    final trailing = selectionMode
        ? null
        : Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (showDownloadedBadge)
                Container(
                  width: 26,
                  height: 26,
                  margin: const EdgeInsets.only(right: 4),
                  decoration: const BoxDecoration(
                    color: MusicPlayColors.royalViolet,
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.check_rounded,
                    size: 16,
                    color: Colors.white,
                  ),
                ),
              PopupMenuButton<_TrackAction>(
                tooltip: 'Mais opções',
                icon: const Icon(
                  Icons.more_vert_rounded,
                  color: MusicPlayColors.inkDeep,
                ),
                onSelected: (action) => _handleAction(context, action),
                itemBuilder: (context) => [
                  const PopupMenuItem(
                    value: _TrackAction.play,
                    child: ListTile(
                      dense: true,
                      contentPadding: EdgeInsets.zero,
                      leading: Icon(Icons.play_arrow_rounded),
                      title: Text('Reproduzir agora'),
                    ),
                  ),
                  const PopupMenuItem(
                    value: _TrackAction.enqueue,
                    child: ListTile(
                      dense: true,
                      contentPadding: EdgeInsets.zero,
                      leading: Icon(Icons.queue_play_next_rounded),
                      title: Text('Adicionar à fila'),
                    ),
                  ),
                  PopupMenuItem(
                    value: _TrackAction.favorite,
                    child: ListTile(
                      dense: true,
                      contentPadding: EdgeInsets.zero,
                      leading: Icon(
                        isFavorite
                            ? Icons.favorite_rounded
                            : Icons.favorite_border_rounded,
                        color: isFavorite
                            ? MusicPlayColors.royalViolet
                            : null,
                      ),
                      title: Text(
                        isFavorite
                            ? 'Remover dos favoritos'
                            : 'Adicionar aos favoritos',
                      ),
                    ),
                  ),
                  PopupMenuItem(
                    value: _TrackAction.playlist,
                    child: ListTile(
                      dense: true,
                      contentPadding: EdgeInsets.zero,
                      leading: Icon(
                        playlistName == null
                            ? Icons.playlist_add_rounded
                            : Icons.playlist_remove_rounded,
                      ),
                      title: Text(
                        playlistName == null
                            ? 'Adicionar à playlist'
                            : 'Remover da playlist',
                      ),
                    ),
                  ),
                  const PopupMenuItem(
                    value: _TrackAction.delete,
                    child: ListTile(
                      dense: true,
                      contentPadding: EdgeInsets.zero,
                      leading: Icon(Icons.delete_outline_rounded),
                      title: Text('Excluir do dispositivo'),
                    ),
                  ),
                ],
              ),
            ],
          );

    return ListTile(
      contentPadding: EdgeInsets.symmetric(
        horizontal: compactPadding ? 4 : 16,
        vertical: 3,
      ),
      leading: selectionMode
          ? Checkbox(
              value: isSelected,
              activeColor: MusicPlayColors.royalViolet,
              onChanged: (_) => onToggleSelected?.call(),
            )
          : ArtworkTile(track: track, size: 52, borderRadius: 14),
      title: Text(
        track.title,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: const TextStyle(
          color: MusicPlayColors.inkDeep,
          fontWeight: FontWeight.w700,
          fontSize: 15,
        ),
      ),
      subtitle: Text(
        subtitleOverride ??
            (track.duration > Duration.zero
                ? '${track.artist} · ${_formatDuration(track.duration)}'
                : track.artist),
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: const TextStyle(
          color: MusicPlayColors.inkMuted,
          fontSize: 13,
        ),
      ),
      onTap: () {
        if (selectionMode) {
          onToggleSelected?.call();
          return;
        }
        _run(context, onPlay);
      },
      trailing: trailing,
    );
  }

  Future<void> _handleAction(BuildContext context, _TrackAction action) async {
    switch (action) {
      case _TrackAction.play:
        await _run(context, onPlay);
      case _TrackAction.enqueue:
        await _run(context, () async {
          await controller.enqueueTrack(track);
          if (context.mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(content: Text('"${track.title}" adicionada à fila.')),
            );
          }
        });
      case _TrackAction.favorite:
        await _run(context, () => controller.toggleFavorite(track));
      case _TrackAction.playlist:
        if (playlistName != null) {
          await _run(
            context,
            () => controller.toggleTrackInPlaylist(playlistName!, track),
          );
          return;
        }
        await _choosePlaylist(context);
      case _TrackAction.delete:
        await _confirmDelete(context);
    }
  }

  Future<void> _choosePlaylist(BuildContext context) async {
    final playlists = controller.catalog.playlists.keys.toList();
    if (playlists.isEmpty) {
      final createdName = await showTextInputDialog(
        context,
        title: 'Nova playlist',
        label: 'Nome da playlist',
        confirmLabel: 'Criar',
      );
      if (createdName == null || !context.mounted) return;
      await _run(context, () async {
        await controller.createPlaylist(createdName);
        await controller.addTrackToPlaylist(createdName, track);
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Adicionada à playlist "$createdName".')),
          );
        }
      });
      return;
    }

    const createSentinel = '__create_new_playlist__';
    final chosen = await showDialog<String>(
      context: context,
      builder: (dialogContext) => SimpleDialog(
        title: const Text('Adicionar à playlist'),
        children: [
          for (final name in playlists)
            SimpleDialogOption(
              onPressed: () => Navigator.pop(dialogContext, name),
              child: Row(
                children: [
                  Icon(
                    (controller.catalog.playlists[name] ?? const []).contains(
                          '${track.id}',
                        )
                        ? Icons.check_circle_rounded
                        : Icons.queue_music_rounded,
                    size: 20,
                    color: MusicPlayColors.royalViolet,
                  ),
                  const SizedBox(width: 12),
                  Expanded(child: Text(name)),
                ],
              ),
            ),
          const Divider(),
          SimpleDialogOption(
            onPressed: () => Navigator.pop(dialogContext, createSentinel),
            child: const Row(
              children: [
                Icon(
                  Icons.add_circle_outline_rounded,
                  size: 20,
                  color: MusicPlayColors.royalViolet,
                ),
                SizedBox(width: 12),
                Text('Criar nova playlist'),
              ],
            ),
          ),
        ],
      ),
    );

    if (chosen == null || !context.mounted) return;
    if (chosen == createSentinel) {
      final createdName = await showTextInputDialog(
        context,
        title: 'Nova playlist',
        label: 'Nome da playlist',
        confirmLabel: 'Criar',
      );
      if (createdName == null || !context.mounted) return;
      await _run(context, () async {
        await controller.createPlaylist(createdName);
        await controller.addTrackToPlaylist(createdName, track);
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Adicionada à playlist "$createdName".')),
          );
        }
      });
      return;
    }

    await _run(context, () async {
      final added = await controller.addTrackToPlaylist(chosen, track);
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              added
                  ? 'Adicionada à playlist "$chosen".'
                  : 'Esta música já está em "$chosen".',
            ),
          ),
        );
      }
    });
  }

  Future<void> _confirmDelete(BuildContext context) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Excluir música?'),
        content: Text(
          '"${track.title}" será removida do armazenamento do dispositivo. '
          'O Android poderá solicitar uma segunda confirmação.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Continuar'),
          ),
        ],
      ),
    );
    if (confirmed != true || !context.mounted) return;
    await _run(context, () async {
      final deleted = await controller.deleteTrack(track);
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            deleted
                ? 'Música excluída.'
                : 'A exclusão foi cancelada; a música foi mantida.',
          ),
        ),
      );
    });
  }

  Future<void> _run(
    BuildContext context,
    Future<void> Function() action,
  ) async {
    try {
      await action();
    } catch (error) {
      controller.reportError(error);
    }
  }
}

enum _TrackAction { play, enqueue, favorite, playlist, delete }

String _formatDuration(Duration duration) {
  final minutes = duration.inMinutes;
  final seconds = duration.inSeconds.remainder(60).toString().padLeft(2, '0');
  return '$minutes:$seconds';
}
