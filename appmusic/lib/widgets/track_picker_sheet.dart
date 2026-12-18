import 'package:flutter/material.dart';

import '../models/audio_track.dart';
import '../providers/app_controller.dart';
import '../theme/music_play_theme.dart';
import 'artwork_tile.dart';

Future<int> showTrackPickerSheet(
  BuildContext context, {
  required AppController controller,
  required String playlistName,
}) async {
  final added = await showModalBottomSheet<int>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    showDragHandle: true,
    builder: (_) => _TrackPickerSheet(
      controller: controller,
      playlistName: playlistName,
    ),
  );
  return added ?? 0;
}

class _TrackPickerSheet extends StatefulWidget {
  const _TrackPickerSheet({
    required this.controller,
    required this.playlistName,
  });

  final AppController controller;
  final String playlistName;

  @override
  State<_TrackPickerSheet> createState() => _TrackPickerSheetState();
}

class _TrackPickerSheetState extends State<_TrackPickerSheet> {
  final TextEditingController _searchController = TextEditingController();
  final Set<int> _selectedIds = <int>{};
  String _query = '';
  bool _closing = false;

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final existingIds =
        (widget.controller.catalog.playlists[widget.playlistName] ??
                const <String>[])
            .toSet();
    final filtered = widget.controller.tracks.where((track) {
      if (_query.isEmpty) return true;
      final q = _query.toLowerCase();
      return track.title.toLowerCase().contains(q) ||
          track.artist.toLowerCase().contains(q);
    }).toList();

    return FractionallySizedBox(
      heightFactor: 0.84,
      child: Padding(
        padding: EdgeInsets.only(
          bottom: MediaQuery.viewInsetsOf(context).bottom,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 12),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Adicionar músicas',
                          style: TextStyle(
                            fontSize: 19,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        Text(
                          'Playlist: ${widget.playlistName}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 13,
                            color: MusicPlayColors.textMuted,
                          ),
                        ),
                      ],
                    ),
                  ),
                  FilledButton(
                    key: const Key('confirm_track_picker'),
                    onPressed: () => _confirmSelection(filtered),
                    child: Text(
                      _selectedIds.isEmpty
                          ? 'Concluir'
                          : 'Adicionar (${_selectedIds.length})',
                    ),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 10),
              child: TextField(
                controller: _searchController,
                onChanged: (value) => setState(() => _query = value.trim()),
                decoration: InputDecoration(
                  hintText: 'Filtrar músicas ou artistas...',
                  prefixIcon: const Icon(Icons.search_rounded),
                  suffixIcon: _query.isEmpty
                      ? null
                      : IconButton(
                          onPressed: () {
                            _searchController.clear();
                            setState(() => _query = '');
                          },
                          icon: const Icon(Icons.close_rounded),
                        ),
                ),
              ),
            ),
            Expanded(
              child: filtered.isEmpty
                  ? const Center(
                      child: Padding(
                        padding: EdgeInsets.all(24),
                        child: Text(
                          'Nenhuma música disponível para adicionar.',
                          style: TextStyle(color: MusicPlayColors.textMuted),
                        ),
                      ),
                    )
                  : ListView.builder(
                      itemCount: filtered.length,
                      itemBuilder: (context, index) {
                        final track = filtered[index];
                        final alreadyAdded = existingIds.contains(
                          '${track.id}',
                        );
                        final selected = _selectedIds.contains(track.id);
                        return ListTile(
                          leading: ArtworkTile(
                            track: track,
                            size: 46,
                            borderRadius: 12,
                          ),
                          title: Text(
                            track.title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          subtitle: Text(
                            track.artist,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: MusicPlayColors.textMuted,
                            ),
                          ),
                          trailing: alreadyAdded
                              ? const Icon(
                                  Icons.check_circle_rounded,
                                  color: MusicPlayColors.electricViolet,
                                )
                              : Checkbox(
                                  value: selected,
                                  activeColor: MusicPlayColors.neonPurple,
                                  onChanged: (_) => _toggle(track.id),
                                ),
                          onTap: alreadyAdded
                              ? null
                              : () => _toggle(track.id),
                        );
                      },
                    ),
            ),
          ],
        ),
      ),
    );
  }

  void _toggle(int trackId) {
    setState(() {
      if (!_selectedIds.remove(trackId)) {
        _selectedIds.add(trackId);
      }
    });
  }

  Future<void> _confirmSelection(List<AudioTrack> filtered) async {
    if (_closing) return;
    _closing = true;
    if (_selectedIds.isEmpty) {
      Navigator.of(context).pop(0);
      return;
    }
    final tracksToAdd = widget.controller.tracks
        .where((track) => _selectedIds.contains(track.id))
        .toList();
    final added = await widget.controller.addTracksToPlaylist(
      widget.playlistName,
      tracksToAdd,
    );
    if (mounted) {
      Navigator.of(context).pop(added);
    }
  }
}
