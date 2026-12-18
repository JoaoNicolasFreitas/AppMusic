import 'dart:async';

import 'package:flutter/material.dart';

import '../models/audio_track.dart';
import '../models/download_job.dart';
import '../providers/app_controller.dart';
import '../services/music_search_service.dart';
import '../theme/music_play_theme.dart';
import '../widgets/track_tile.dart';
import 'library_screen.dart';

class SearchScreen extends StatefulWidget {
  const SearchScreen({
    required this.controller,
    this.searchService,
    super.key,
  });

  final AppController controller;
  final MusicSearchService? searchService;

  @override
  State<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends State<SearchScreen> {
  static const List<String> _popularSearches = [
    'Trap',
    'Anime',
    'Rock',
    'Funk',
    'Eletrônica',
    'Internacional',
    'MPB',
  ];

  static const List<_MusicCategory> _featuredCategories = [
    _MusicCategory('Pop', Icons.music_note_rounded, 'Pop hits'),
    _MusicCategory('Eletrônica', Icons.headphones_rounded, 'Eletrônica mix'),
    _MusicCategory('Hip Hop', Icons.equalizer_rounded, 'Hip Hop Trap'),
    _MusicCategory('Rock', Icons.star_rounded, 'Rock classics'),
    _MusicCategory('Games', Icons.sports_esports_rounded, 'Gaming music'),
    _MusicCategory(
      'Anime',
      Icons.sentiment_satisfied_alt_rounded,
      'Anime openings',
    ),
  ];

  static const List<_MusicCategory> _allCategories = [
    ..._featuredCategories,
    _MusicCategory('Funk', Icons.speaker_rounded, 'Funk Brasil'),
    _MusicCategory('Trap', Icons.bolt_rounded, 'Trap BR'),
    _MusicCategory('Lo-Fi', Icons.nightlight_round, 'Lo-Fi beats'),
    _MusicCategory('MPB', Icons.queue_music_rounded, 'MPB acústico'),
    _MusicCategory('Sertanejo', Icons.mic_external_on_rounded, 'Sertanejo'),
    _MusicCategory('Phonk', Icons.graphic_eq_rounded, 'Phonk drift'),
  ];

  final TextEditingController _textController = TextEditingController();
  late final MusicSearchService _service;
  Timer? _debounce;
  String _query = '';
  bool _searchingOnline = false;
  int _searchGeneration = 0;
  final Set<String> _resolvingIds = <String>{};
  List<OnlineTrackResult> _onlineResults = const [];

  @override
  void initState() {
    super.initState();
    _service = widget.searchService ?? MusicSearchService();
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _textController.dispose();
    super.dispose();
  }

  void _applyQuery(String value, {bool immediateOnline = false}) {
    final trimmed = value.trim();
    if (_textController.text != value) {
      _textController.value = TextEditingValue(
        text: value,
        selection: TextSelection.collapsed(offset: value.length),
      );
    }
    _debounce?.cancel();
    setState(() {
      _query = trimmed;
      if (trimmed.isEmpty) {
        _onlineResults = const [];
        _searchingOnline = false;
      }
    });
    if (trimmed.isEmpty) return;

    if (immediateOnline) {
      unawaited(_runOnlineSearch(trimmed));
    } else {
      _debounce = Timer(
        const Duration(milliseconds: 420),
        () => _runOnlineSearch(trimmed),
      );
    }
  }

  Future<void> _runOnlineSearch(String query) async {
    final token = ++_searchGeneration;
    setState(() => _searchingOnline = true);
    final found = await _service.searchOnline(query);
    if (!mounted || token != _searchGeneration) return;
    setState(() {
      _onlineResults = found;
      _searchingOnline = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final recentLocal = widget.controller.tracks.toList()
      ..sort((a, b) => (b.dateAdded ?? 0).compareTo(a.dateAdded ?? 0));
    final localMatches = _query.isEmpty
        ? const <AudioTrack>[]
        : _service.filterLocal(widget.controller.tracks, _query);

    return ListView(
      padding: const EdgeInsets.fromLTRB(18, 16, 18, 28),
      children: [
        TextField(
          controller: _textController,
          onChanged: _applyQuery,
          onSubmitted: (v) => _applyQuery(v, immediateOnline: true),
          textInputAction: TextInputAction.search,
          decoration: InputDecoration(
            hintText: 'Buscar músicas, artistas...',
            prefixIcon: const Icon(
              Icons.search_rounded,
              color: MusicPlayColors.textMuted,
            ),
            suffixIcon: _query.isEmpty
                ? null
                : IconButton(
                    tooltip: 'Limpar',
                    onPressed: () => _applyQuery(''),
                    icon: const Icon(Icons.close_rounded),
                  ),
          ),
        ),
        const SizedBox(height: 22),
        if (_query.isEmpty) ...[
          const SectionHeader(title: 'Buscas populares'),
          Wrap(
            spacing: 9,
            runSpacing: 9,
            children: [
              for (final chip in _popularSearches)
                ActionChip(
                  label: Text(chip),
                  backgroundColor: MusicPlayColors.surfaceElevated,
                  side: BorderSide(
                    color: MusicPlayColors.electricViolet.withValues(
                      alpha: 0.18,
                    ),
                  ),
                  shape: const StadiumBorder(),
                  labelStyle: const TextStyle(
                    color: MusicPlayColors.textPrimary,
                    fontWeight: FontWeight.w600,
                    fontSize: 13,
                  ),
                  onPressed: () => _applyQuery(chip, immediateOnline: true),
                ),
            ],
          ),
          const SizedBox(height: 26),
          SectionHeader(
            title: 'Categorias',
            actionLabel: 'Ver mais',
            onAction: () => _showAllCategoriesSheet(context),
          ),
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: _featuredCategories.length,
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 3,
              mainAxisSpacing: 10,
              crossAxisSpacing: 10,
              mainAxisExtent: 98,
            ),
            itemBuilder: (context, index) {
              final cat = _featuredCategories[index];
              return _CategoryCard(
                category: cat,
                onTap: () => _applyQuery(cat.label, immediateOnline: true),
              );
            },
          ),
          const SizedBox(height: 26),
          SectionHeader(
            title: 'Novidades',
            actionLabel: 'Ver mais',
            onAction: () => Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) => LibraryScreen(
                  controller: widget.controller,
                  standalone: true,
                ),
              ),
            ),
          ),
          if (recentLocal.isEmpty)
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: MusicPlayColors.surfaceDark,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(
                  color: MusicPlayColors.electricViolet.withValues(alpha: 0.16),
                ),
              ),
              child: const Text(
                'Toque em uma categoria acima ou pesquise o nome de qualquer música para encontrar e baixar com 1 toque.',
                style: TextStyle(color: MusicPlayColors.textMuted, height: 1.4),
              ),
            )
          else
            for (final track in recentLocal.take(6))
              TrackTile(
                controller: widget.controller,
                track: track,
                compactPadding: true,
                onPlay: () =>
                    widget.controller.playTrack(track, fromQueue: recentLocal),
              ),
        ] else ...[
          // Active search chips row for fast switching
          SizedBox(
            height: 38,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: _popularSearches.length,
              separatorBuilder: (context, index) => const SizedBox(width: 8),
              itemBuilder: (context, index) {
                final chip = _popularSearches[index];
                final selected = _query.toLowerCase() == chip.toLowerCase();
                return ActionChip(
                  label: Text(chip),
                  backgroundColor: selected
                      ? MusicPlayColors.neonPurple
                      : MusicPlayColors.surfaceElevated,
                  side: BorderSide(
                    color: selected
                        ? MusicPlayColors.electricViolet
                        : MusicPlayColors.electricViolet.withValues(
                            alpha: 0.16,
                          ),
                  ),
                  shape: const StadiumBorder(),
                  labelStyle: TextStyle(
                    color: Colors.white,
                    fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                    fontSize: 12.5,
                  ),
                  onPressed: () => _applyQuery(chip, immediateOnline: true),
                );
              },
            ),
          ),
          const SizedBox(height: 20),
          if (localMatches.isNotEmpty) ...[
            const SectionHeader(title: 'Na sua biblioteca'),
            for (final track in localMatches)
              TrackTile(
                controller: widget.controller,
                track: track,
                compactPadding: true,
                onPlay: () =>
                    widget.controller.playTrack(track, fromQueue: localMatches),
              ),
            const SizedBox(height: 18),
          ],
          Row(
            children: [
              const Expanded(
                child: Text(
                  'Encontrado online',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                    letterSpacing: -0.3,
                  ),
                ),
              ),
              if (_searchingOnline)
                const SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(strokeWidth: 2),
                ),
            ],
          ),
          const SizedBox(height: 10),
          if (!_searchingOnline && _onlineResults.isEmpty)
            Container(
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                color: MusicPlayColors.surfaceDark,
                borderRadius: BorderRadius.circular(18),
              ),
              child: Text(
                localMatches.isNotEmpty
                    ? 'Exibindo suas músicas locais para "$_query". Conecte-se à internet para buscar novas músicas online.'
                    : 'Nenhum resultado encontrado para "$_query".',
                style: const TextStyle(color: MusicPlayColors.textMuted),
              ),
            )
          else
            AnimatedBuilder(
              animation: Listenable.merge([
                widget.controller,
                widget.controller.downloadService,
              ]),
              builder: (context, _) => Column(
                children: [
                  for (final item in _onlineResults)
                    _OnlineResultTile(
                      item: item,
                      controller: widget.controller,
                      isResolving: _resolvingIds.contains(item.videoId),
                      onQuickDownload: () => _quickDownload(item),
                      onChooseFormat: () => _chooseFormatAndDownload(item),
                    ),
                ],
              ),
            ),
        ],
      ],
    );
  }

  Future<void> _quickDownload(OnlineTrackResult item) async {
    if (_resolvingIds.contains(item.videoId)) return;
    setState(() => _resolvingIds.add(item.videoId));
    try {
      final preview = await widget.controller.downloadService.resolve(
        item.sourceUrl,
      );
      if (!mounted) return;
      final audioOpt = preview.options.firstWhere(
        (opt) => opt.extension != 'mp4',
        orElse: () => preview.options.first,
      );
      await widget.controller.downloadService.enqueue(
        preview.sourceUrl,
        audioOpt,
        title: preview.title.isNotEmpty ? preview.title : item.title,
        artist: preview.artist ?? item.artist,
        artworkUrl: preview.artworkUrl ?? item.thumbnailUrl,
      );
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Baixando "${item.title}" para ouvir offline.')),
        );
      }
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Falha ao baixar: $error')));
      }
    } finally {
      if (mounted) {
        setState(() => _resolvingIds.remove(item.videoId));
      }
    }
  }

  Future<void> _chooseFormatAndDownload(OnlineTrackResult item) async {
    if (_resolvingIds.contains(item.videoId)) return;
    setState(() => _resolvingIds.add(item.videoId));
    try {
      final preview = await widget.controller.downloadService.resolve(
        item.sourceUrl,
      );
      if (!mounted) return;
      setState(() => _resolvingIds.remove(item.videoId));

      final selected = await showModalBottomSheet<int>(
        context: context,
        showDragHandle: true,
        builder: (sheetContext) => SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  preview.title,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 6),
                const Text(
                  'Escolha o formato para download:',
                  style: TextStyle(color: MusicPlayColors.textMuted),
                ),
                const SizedBox(height: 12),
                for (var i = 0; i < preview.options.length; i++)
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: const Icon(
                      Icons.download_rounded,
                      color: MusicPlayColors.electricViolet,
                    ),
                    title: Text(preview.options[i].label),
                    onTap: () => Navigator.pop(sheetContext, i),
                  ),
              ],
            ),
          ),
        ),
      );
      if (selected == null || !mounted) return;
      await widget.controller.downloadService.enqueue(
        preview.sourceUrl,
        preview.options[selected],
        title: preview.title,
        artist: preview.artist ?? item.artist,
        artworkUrl: preview.artworkUrl ?? item.thumbnailUrl,
      );
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Download iniciado: "${preview.title}"')),
        );
      }
    } catch (error) {
      if (mounted) {
        setState(() => _resolvingIds.remove(item.videoId));
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Falha ao consultar: $error')));
      }
    }
  }

  void _showAllCategoriesSheet(BuildContext context) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (sheetContext) => FractionallySizedBox(
        heightFactor: 0.72,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Todas as categorias',
                style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 16),
              Expanded(
                child: GridView.builder(
                  itemCount: _allCategories.length,
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 3,
                    mainAxisSpacing: 12,
                    crossAxisSpacing: 12,
                    childAspectRatio: 0.96,
                  ),
                  itemBuilder: (context, index) {
                    final cat = _allCategories[index];
                    return _CategoryCard(
                      category: cat,
                      onTap: () {
                        Navigator.pop(sheetContext);
                        _applyQuery(cat.label, immediateOnline: true);
                      },
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _MusicCategory {
  const _MusicCategory(this.label, this.icon, this.searchQuery);

  final String label;
  final IconData icon;
  final String searchQuery;
}

class _CategoryCard extends StatelessWidget {
  const _CategoryCard({required this.category, required this.onTap});

  final _MusicCategory category;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Material(
    color: MusicPlayColors.surfaceDark,
    borderRadius: BorderRadius.circular(20),
    child: InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(20),
      child: DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: MusicPlayColors.electricViolet.withValues(alpha: 0.16),
          ),
          gradient: LinearGradient(
            colors: [
              MusicPlayColors.neonPurple.withValues(alpha: 0.14),
              MusicPlayColors.surfaceDark,
            ],
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
          ),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                boxShadow: [
                  BoxShadow(
                    color: MusicPlayColors.neonPurple.withValues(alpha: 0.42),
                    blurRadius: 18,
                  ),
                ],
              ),
              child: Icon(
                category.icon,
                size: 30,
                color: MusicPlayColors.electricViolet,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              category.label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                color: MusicPlayColors.textPrimary,
                fontSize: 13,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

class _OnlineResultTile extends StatelessWidget {
  const _OnlineResultTile({
    required this.item,
    required this.controller,
    required this.isResolving,
    required this.onQuickDownload,
    required this.onChooseFormat,
  });

  final OnlineTrackResult item;
  final AppController controller;
  final bool isResolving;
  final VoidCallback onQuickDownload;
  final VoidCallback onChooseFormat;

  @override
  Widget build(BuildContext context) {
    DownloadJob? matchingJob;
    for (final job in controller.downloadService.jobs) {
      if (job.sourceUrl.contains(item.videoId)) {
        matchingJob = job;
        break;
      }
    }

    final isDownloading =
        isResolving ||
        matchingJob?.status == DownloadJobStatus.running ||
        matchingJob?.status == DownloadJobStatus.queued;
    final isDownloaded =
        matchingJob?.status == DownloadJobStatus.completed &&
        matchingJob?.mediaId != null &&
        controller.tracks.any((t) => t.id == matchingJob!.mediaId);

    final durationText = item.duration != null
        ? ' · ${item.duration!.inMinutes}:${item.duration!.inSeconds.remainder(60).toString().padLeft(2, '0')}'
        : '';

    return ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: 4, vertical: 4),
      leading: ClipRRect(
        borderRadius: BorderRadius.circular(14),
        child: SizedBox.square(
          dimension: 52,
          child: item.thumbnailUrl == null
              ? const ColoredBox(
                  color: MusicPlayColors.surfaceElevated,
                  child: Icon(
                    Icons.music_note_rounded,
                    color: MusicPlayColors.electricViolet,
                  ),
                )
              : Image.network(
                  item.thumbnailUrl!,
                  fit: BoxFit.cover,
                  errorBuilder: (context, error, stackTrace) =>
                      const ColoredBox(
                        color: MusicPlayColors.surfaceElevated,
                        child: Icon(
                          Icons.music_note_rounded,
                          color: MusicPlayColors.electricViolet,
                        ),
                      ),
                ),
        ),
      ),
      title: Text(
        item.title,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 15),
      ),
      subtitle: Text(
        '${item.artist}$durationText',
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: const TextStyle(color: MusicPlayColors.textMuted, fontSize: 13),
      ),
      onTap: isDownloaded
          ? () => _playDownloaded(matchingJob!.mediaId!)
          : onQuickDownload,
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (isDownloading)
            const Padding(
              padding: EdgeInsets.all(10),
              child: SizedBox(
                width: 22,
                height: 22,
                child: CircularProgressIndicator(
                  strokeWidth: 2.4,
                  color: MusicPlayColors.electricViolet,
                ),
              ),
            )
          else if (isDownloaded)
            IconButton(
              tooltip: 'Tocar música baixada',
              onPressed: () => _playDownloaded(matchingJob!.mediaId!),
              icon: Container(
                width: 28,
                height: 28,
                decoration: const BoxDecoration(
                  color: MusicPlayColors.neonPurple,
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.check_rounded,
                  size: 17,
                  color: Colors.white,
                ),
              ),
            )
          else
            IconButton(
              tooltip: 'Baixar áudio',
              onPressed: onQuickDownload,
              icon: Container(
                width: 32,
                height: 32,
                decoration: BoxDecoration(
                  color: MusicPlayColors.neonPurple.withValues(alpha: 0.2),
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: MusicPlayColors.electricViolet.withValues(
                      alpha: 0.45,
                    ),
                  ),
                ),
                child: const Icon(
                  Icons.arrow_downward_rounded,
                  size: 18,
                  color: MusicPlayColors.electricViolet,
                ),
              ),
            ),
          IconButton(
            tooltip: 'Opções de formato',
            onPressed: onChooseFormat,
            icon: const Icon(
              Icons.more_vert_rounded,
              color: MusicPlayColors.textMuted,
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _playDownloaded(int mediaId) async {
    for (final track in controller.tracks) {
      if (track.id == mediaId) {
        await controller.safePlayTrack(track);
        return;
      }
    }
    await controller.refreshLibrary();
    for (final track in controller.tracks) {
      if (track.id == mediaId) {
        await controller.safePlayTrack(track);
        return;
      }
    }
  }
}
