import 'package:flutter/material.dart';

import '../models/audio_track.dart';
import '../providers/app_controller.dart';
import '../services/audio_library_service.dart';
import '../theme/music_play_theme.dart';
import '../widgets/artwork_tile.dart';
import '../widgets/mini_player.dart';
import '../widgets/text_input_dialog.dart';
import '../widgets/track_tile.dart';

class LibraryScreen extends StatefulWidget {
  const LibraryScreen({
    required this.controller,
    this.standalone = false,
    super.key,
  });

  final AppController controller;
  final bool standalone;

  @override
  State<LibraryScreen> createState() => _LibraryScreenState();
}

class _LibraryScreenState extends State<LibraryScreen> {
  final TextEditingController _searchController = TextEditingController();
  String _query = '';
  _LibrarySort _sort = _LibrarySort.newestFirst;
  int _segment = 0; // 0: Músicas, 1: Artistas, 2: Álbuns
  final Set<int> _selectedTrackIds = <int>{};

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: widget.controller,
    builder: (context, _) {
      final filtered = widget.controller.tracks.where((track) {
        final query = _query.toLowerCase();
        if (query.isEmpty) return true;
        return track.title.toLowerCase().contains(query) ||
            track.artist.toLowerCase().contains(query) ||
            track.album.toLowerCase().contains(query);
      }).toList();

      final tracks = AudioLibraryService.sortTracks(
        filtered,
        sort: switch (_sort) {
          _LibrarySort.newestFirst => AudioSort.newestFirst,
          _LibrarySort.oldestFirst => AudioSort.oldestFirst,
          _LibrarySort.titleAsc => AudioSort.titleAsc,
          _LibrarySort.titleDesc => AudioSort.titleDesc,
          _LibrarySort.artistAsc => AudioSort.artistAsc,
        },
      );

      final selectionActive = _selectedTrackIds.isNotEmpty;

      final body = Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 12, 8),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _searchController,
                    onChanged: (value) => setState(() => _query = value.trim()),
                    decoration: InputDecoration(
                      hintText: 'Buscar na biblioteca...',
                      prefixIcon: const Icon(Icons.search_rounded),
                      suffixIcon: _query.isEmpty
                          ? null
                          : IconButton(
                              tooltip: 'Limpar busca',
                              onPressed: () {
                                _searchController.clear();
                                setState(() => _query = '');
                              },
                              icon: const Icon(Icons.close_rounded),
                            ),
                    ),
                  ),
                ),
                if (selectionActive)
                  IconButton(
                    tooltip: 'Adicionar às playlists',
                    onPressed: () => _addSelectedToPlaylist(tracks),
                    icon: const Icon(Icons.playlist_add_rounded),
                  )
                else
                  PopupMenuButton<_LibrarySort>(
                    tooltip: 'Ordenar músicas',
                    initialValue: _sort,
                    onSelected: (value) => setState(() => _sort = value),
                    itemBuilder: (context) => const [
                      PopupMenuItem(
                        value: _LibrarySort.newestFirst,
                        child: Text('Mais recentes primeiro'),
                      ),
                      PopupMenuItem(
                        value: _LibrarySort.oldestFirst,
                        child: Text('Mais antigas primeiro'),
                      ),
                      PopupMenuItem(
                        value: _LibrarySort.titleAsc,
                        child: Text('Nome: A–Z'),
                      ),
                      PopupMenuItem(
                        value: _LibrarySort.titleDesc,
                        child: Text('Nome: Z–A'),
                      ),
                      PopupMenuItem(
                        value: _LibrarySort.artistAsc,
                        child: Text('Artista: A–Z'),
                      ),
                    ],
                    icon: const Icon(Icons.sort_rounded),
                  ),
                if (selectionActive)
                  IconButton(
                    tooltip: 'Cancelar seleção',
                    onPressed: () => setState(() => _selectedTrackIds.clear()),
                    icon: const Icon(Icons.close_rounded),
                  )
                else if (_segment == 0 && tracks.isNotEmpty)
                  IconButton(
                    tooltip: 'Selecionar músicas',
                    onPressed: () => setState(
                      () => _selectedTrackIds.addAll(
                        tracks.map((track) => track.id),
                      ),
                    ),
                    icon: const Icon(Icons.checklist_rounded),
                  ),
              ],
            ),
          ),
          Align(
            alignment: Alignment.centerLeft,
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
              child: Row(
                children: [
                  _SegmentPill(
                    label: 'Músicas',
                    selected: _segment == 0,
                    onTap: () => setState(() => _segment = 0),
                  ),
                  const SizedBox(width: 8),
                  _SegmentPill(
                    label: 'Artistas',
                    selected: _segment == 1,
                    onTap: () => setState(() {
                      _segment = 1;
                      _selectedTrackIds.clear();
                    }),
                  ),
                  const SizedBox(width: 8),
                  _SegmentPill(
                    label: 'Álbuns',
                    selected: _segment == 2,
                    onTap: () => setState(() {
                      _segment = 2;
                      _selectedTrackIds.clear();
                    }),
                  ),
                ],
              ),
            ),
          ),
          if (selectionActive)
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 8),
              child: Row(
                children: [
                  const Icon(
                    Icons.check_circle_rounded,
                    color: MusicPlayColors.royalViolet,
                  ),
                  const SizedBox(width: 8),
                  Text(
                    '${_selectedTrackIds.length} selecionadas',
                    style: const TextStyle(
                      color: MusicPlayColors.inkDeep,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
          Expanded(
            child: widget.controller.isLoading
                ? const Center(child: CircularProgressIndicator())
                : tracks.isEmpty
                ? _EmptyLibrary(
                    denied: widget.controller.permissionDenied,
                    query: _query,
                    onRefresh: widget.controller.refreshLibrary,
                  )
                : _segment == 0
                ? RefreshIndicator(
                    onRefresh: widget.controller.refreshLibrary,
                    child: ListView.builder(
                      itemCount: tracks.length,
                      itemBuilder: (context, index) {
                        final track = tracks[index];
                        final isSelected = _selectedTrackIds.contains(track.id);
                        return TrackTile(
                          controller: widget.controller,
                          track: track,
                          selectionMode: selectionActive,
                          isSelected: isSelected,
                          onToggleSelected: () {
                            setState(() {
                              if (!_selectedTrackIds.remove(track.id)) {
                                _selectedTrackIds.add(track.id);
                              }
                            });
                          },
                          onPlay: () => widget.controller.playTrack(
                            track,
                            fromQueue: tracks,
                          ),
                        );
                      },
                    ),
                  )
                : _GroupedCollectionList(
                    controller: widget.controller,
                    tracks: tracks,
                    byArtist: _segment == 1,
                  ),
          ),
        ],
      );

      if (!widget.standalone) return body;
      return Scaffold(
        backgroundColor: MusicPlayColors.canvasWhite,
        appBar: AppBar(
          title: const Text('Minha Biblioteca'),
          actions: [
            IconButton(
              tooltip: 'Atualizar biblioteca',
              onPressed: widget.controller.refreshLibrary,
              icon: const Icon(Icons.refresh_rounded),
            ),
          ],
        ),
        body: MusicPlayAppBackground(imageOpacity: 0.08, child: body),
        bottomNavigationBar: MiniPlayer(controller: widget.controller),
      );
    },
  );

  Future<void> _addSelectedToPlaylist(List<AudioTrack> visibleTracks) async {
    final selectedTracks = visibleTracks
        .where((track) => _selectedTrackIds.contains(track.id))
        .toList();
    if (selectedTracks.isEmpty) return;

    final playlists = widget.controller.catalog.playlists.keys.toList();
    String? choice;
    if (playlists.isEmpty) {
      choice = await showTextInputDialog(
        context,
        title: 'Nova playlist',
        label: 'Nome da playlist',
        confirmLabel: 'Criar',
      );
    } else {
      const createSentinel = '__create_new__';
      final selection = await showDialog<String>(
        context: context,
        builder: (dialogContext) => SimpleDialog(
          title: const Text('Adicionar músicas à playlist'),
          children: [
            for (final playlistName in playlists)
              SimpleDialogOption(
                onPressed: () => Navigator.pop(dialogContext, playlistName),
                child: Text(playlistName),
              ),
            const Divider(),
            SimpleDialogOption(
              onPressed: () => Navigator.pop(dialogContext, createSentinel),
              child: const Text('Criar nova playlist'),
            ),
          ],
        ),
      );
      if (selection == createSentinel && mounted) {
        choice = await showTextInputDialog(
          context,
          title: 'Nova playlist',
          label: 'Nome da playlist',
          confirmLabel: 'Criar',
        );
      } else {
        choice = selection;
      }
    }

    if (choice == null || !mounted) return;

    try {
      if (!widget.controller.catalog.playlists.containsKey(choice)) {
        await widget.controller.createPlaylist(choice);
      }
      final addedCount = await widget.controller.addTracksToPlaylist(
        choice,
        selectedTracks,
      );
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('$addedCount músicas adicionadas a $choice.')),
        );
      }
      setState(() => _selectedTrackIds.clear());
    } catch (error) {
      widget.controller.reportError(error);
    }
  }
}

class _SegmentPill extends StatelessWidget {
  const _SegmentPill({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => InkWell(
    borderRadius: BorderRadius.circular(999),
    onTap: onTap,
    child: AnimatedContainer(
      duration: const Duration(milliseconds: 180),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      decoration: BoxDecoration(
        color: selected
            ? MusicPlayColors.royalViolet
            : MusicPlayColors.lavenderTint,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: selected ? Colors.white : MusicPlayColors.inkDeep,
          fontWeight: selected ? FontWeight.w700 : FontWeight.w600,
          fontSize: 13,
        ),
      ),
    ),
  );
}

class _GroupedCollectionList extends StatelessWidget {
  const _GroupedCollectionList({
    required this.controller,
    required this.tracks,
    required this.byArtist,
  });

  final AppController controller;
  final List<AudioTrack> tracks;
  final bool byArtist;

  @override
  Widget build(BuildContext context) {
    final grouped = <String, List<AudioTrack>>{};
    for (final track in tracks) {
      final key = byArtist ? track.artist : track.album;
      (grouped[key] ??= <AudioTrack>[]).add(track);
    }
    final keys = grouped.keys.toList()
      ..sort((a, b) => a.toLowerCase().compareTo(b.toLowerCase()));

    return ListView.builder(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
      itemCount: keys.length,
      itemBuilder: (context, index) {
        final name = keys[index];
        final items = grouped[name]!;
        return Card(
          child: ListTile(
            leading: ArtworkTile(
              track: items.first,
              size: 48,
              borderRadius: byArtist ? 24 : 12,
            ),
            title: Text(
              name,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                color: MusicPlayColors.inkDeep,
                fontWeight: FontWeight.w700,
              ),
            ),
            subtitle: Text(
              '${items.length} ${items.length == 1 ? 'música' : 'músicas'}',
              style: const TextStyle(color: MusicPlayColors.inkMuted),
            ),
            trailing: const Icon(Icons.chevron_right_rounded),
            onTap: () => _showGroupSheet(context, name, items),
          ),
        );
      },
    );
  }

  void _showGroupSheet(
    BuildContext context,
    String groupName,
    List<AudioTrack> groupTracks,
  ) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (_) => FractionallySizedBox(
        heightFactor: 0.75,
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 12),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      groupName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: MusicPlayColors.inkDeep,
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                  FilledButton.icon(
                    onPressed: () {
                      Navigator.pop(context);
                      controller.safePlayTrack(
                        groupTracks.first,
                        fromQueue: groupTracks,
                      );
                    },
                    icon: const Icon(Icons.play_arrow_rounded),
                    label: const Text('Tocar'),
                  ),
                ],
              ),
            ),
            Expanded(
              child: ListView.builder(
                itemCount: groupTracks.length,
                itemBuilder: (context, index) {
                  final track = groupTracks[index];
                  return TrackTile(
                    controller: controller,
                    track: track,
                    onPlay: () =>
                        controller.playTrack(track, fromQueue: groupTracks),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _EmptyLibrary extends StatelessWidget {
  const _EmptyLibrary({
    required this.denied,
    required this.query,
    required this.onRefresh,
  });

  final bool denied;
  final String query;
  final Future<void> Function() onRefresh;

  @override
  Widget build(BuildContext context) => Center(
    child: Padding(
      padding: const EdgeInsets.all(28),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            denied ? Icons.folder_off_outlined : Icons.music_off_rounded,
            size: 52,
            color: MusicPlayColors.royalViolet,
          ),
          const SizedBox(height: 14),
          Text(
            denied
                ? 'Permissão de áudio necessária'
                : query.isNotEmpty
                ? 'Nenhuma música encontrada'
                : 'Nenhuma música local encontrada',
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
              color: MusicPlayColors.inkDeep,
              fontWeight: FontWeight.w700,
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 8),
          Text(
            denied
                ? 'Permita o acesso a arquivos de áudio para ler sua biblioteca.'
                : 'Baixe músicas na aba Busca ou Download para ouvi-las offline.',
            textAlign: TextAlign.center,
            style: const TextStyle(color: MusicPlayColors.inkMuted),
          ),
          const SizedBox(height: 16),
          NeonPillButton(
            label: denied ? 'Solicitar permissão' : 'Atualizar',
            leadingIcon: Icons.refresh_rounded,
            onPressed: onRefresh,
          ),
        ],
      ),
    ),
  );
}

enum _LibrarySort { newestFirst, oldestFirst, titleAsc, titleDesc, artistAsc }
