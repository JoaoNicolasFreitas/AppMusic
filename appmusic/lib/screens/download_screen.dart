import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../models/audio_track.dart';
import '../models/download_job.dart';
import '../models/download_preview.dart';
import '../providers/app_controller.dart';
import '../theme/music_play_theme.dart';
import '../widgets/track_tile.dart';
import 'library_screen.dart';
import 'settings_screen.dart';

class DownloadScreen extends StatelessWidget {
  const DownloadScreen({required this.controller, super.key});

  final AppController controller;

  @override
  Widget build(BuildContext context) {
    final downloads = controller.downloadService;
    return AnimatedBuilder(
      animation: Listenable.merge([controller, downloads]),
      builder: (context, _) {
        final jobs = downloads.jobs;
        final activeJobs = jobs
            .where((job) => job.status != DownloadJobStatus.completed)
            .toList()
            .reversed
            .toList();
        final downloadedTracks = _resolveDownloadedTracks(jobs);

        return ListView(
          padding: const EdgeInsets.fromLTRB(18, 12, 18, 28),
          children: [
            Row(
              children: [
                const Expanded(
                  child: Text(
                    'Downloads',
                    style: TextStyle(
                      color: MusicPlayColors.inkDeep,
                      fontSize: 25,
                      fontWeight: FontWeight.w800,
                      letterSpacing: -0.5,
                    ),
                  ),
                ),
                IconButton(
                  tooltip: 'Configurações',
                  onPressed: () => Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => SettingsScreen(
                        controller: controller,
                        standalone: true,
                      ),
                    ),
                  ),
                  icon: const Icon(
                    Icons.settings_outlined,
                    size: 25,
                    color: MusicPlayColors.inkDeep,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 18),
            _OfflineHeroCard(
              onOpenDownloader: () => _openDownloaderSheet(context),
            ),
            if (activeJobs.isNotEmpty) ...[
              const SizedBox(height: 24),
              const SectionHeader(title: 'Em andamento'),
              for (final job in activeJobs)
                _ActiveDownloadCard(
                  job: job,
                  onCancel: () => downloads.cancel(job.id),
                  onRetry: () => downloads.retry(job.id),
                  onRemove: () => downloads.remove(job.id),
                ),
            ],
            const SizedBox(height: 26),
            SectionHeader(
              title: 'Músicas baixadas',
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
            if (downloadedTracks.isEmpty)
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: MusicPlayColors.surfaceWhite,
                  borderRadius: BorderRadius.circular(22),
                  border: Border.all(color: MusicPlayColors.lavenderBorder),
                  boxShadow: MusicPlayTheme.softCardShadow(),
                ),
                child: const Text(
                  'Nenhuma música baixada ainda. Toque em "Baixar Músicas" acima ou pesquise na aba Busca.',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: MusicPlayColors.inkMuted),
                ),
              )
            else
              Material(
                color: MusicPlayColors.surfaceWhite,
                clipBehavior: Clip.antiAlias,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(22),
                  side: const BorderSide(color: MusicPlayColors.lavenderBorder),
                ),
                child: Column(
                  children: [
                    for (var i = 0; i < downloadedTracks.length; i++) ...[
                      if (i > 0)
                        const Divider(
                          height: 1,
                          indent: 76,
                          endIndent: 16,
                          color: Color(0xFFF1ECFA),
                        ),
                      TrackTile(
                        controller: controller,
                        track: downloadedTracks[i],
                        showDownloadedBadge: true,
                        onPlay: () => controller.playTrack(
                          downloadedTracks[i],
                          fromQueue: downloadedTracks,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
          ],
        );
      },
    );
  }

  List<AudioTrack> _resolveDownloadedTracks(List<DownloadJob> jobs) {
    final trackById = <int, AudioTrack>{
      for (final track in controller.tracks) track.id: track,
    };
    final ordered = <AudioTrack>[];
    final seen = <int>{};

    for (final job in jobs.reversed) {
      if (job.status == DownloadJobStatus.completed && job.mediaId != null) {
        final track = trackById[job.mediaId!];
        if (track != null && seen.add(track.id)) {
          ordered.add(track);
        }
      }
    }

    for (final track in controller.tracks) {
      if (track.album.toLowerCase() == 'downloads' && seen.add(track.id)) {
        ordered.add(track);
      }
    }

    if (ordered.isEmpty) {
      return controller.tracks.take(8).toList();
    }
    return ordered;
  }

  void _openDownloaderSheet(BuildContext context) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: true,
      builder: (_) => _DownloaderBottomSheet(controller: controller),
    );
  }
}

class _OfflineHeroCard extends StatelessWidget {
  const _OfflineHeroCard({required this.onOpenDownloader});

  final VoidCallback onOpenDownloader;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 8),
    child: Column(
      children: [
        GestureDetector(
          onTap: onOpenDownloader,
          child: Container(
            width: 144,
            height: 144,
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: MusicPlayColors.lavenderTint.withValues(alpha: 0.72),
              boxShadow: [
                BoxShadow(
                  color: MusicPlayColors.royalViolet.withValues(alpha: 0.16),
                  blurRadius: 34,
                  spreadRadius: 2,
                ),
              ],
            ),
            child: Container(
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: MusicPlayColors.surfaceWhite,
                border: Border.all(
                  color: const Color(0xFFD9C7FF),
                  width: 2.2,
                ),
              ),
              child: const Icon(
                Icons.download_rounded,
                size: 56,
                color: MusicPlayColors.royalViolet,
              ),
            ),
          ),
        ),
        const SizedBox(height: 18),
        const Text(
          'Suas músicas offline',
          textAlign: TextAlign.center,
          style: TextStyle(
            color: MusicPlayColors.inkDeep,
            fontSize: 21,
            fontWeight: FontWeight.w800,
            letterSpacing: -0.4,
          ),
        ),
        const SizedBox(height: 8),
        const Text(
          'Baixe suas músicas favoritas\npara ouvir sem internet.',
          textAlign: TextAlign.center,
          style: TextStyle(
            color: MusicPlayColors.inkMuted,
            fontSize: 13.5,
            height: 1.4,
          ),
        ),
        const SizedBox(height: 18),
        NeonPillButton(
          label: 'Baixar Músicas',
          onPressed: onOpenDownloader,
        ),
      ],
    ),
  );
}

class _DownloaderBottomSheet extends StatefulWidget {
  const _DownloaderBottomSheet({required this.controller});

  final AppController controller;

  @override
  State<_DownloaderBottomSheet> createState() => _DownloaderBottomSheetState();
}

class _DownloaderBottomSheetState extends State<_DownloaderBottomSheet> {
  final TextEditingController _urlController = TextEditingController();
  final TextEditingController _titleController = TextEditingController();
  bool _resolving = false;
  bool _submitting = false;
  String? _errorText;
  DownloadPreview? _preview;
  DownloadAudioOption? _selectedOption;

  @override
  void initState() {
    super.initState();
    _checkClipboard();
  }

  @override
  void dispose() {
    _urlController.dispose();
    _titleController.dispose();
    super.dispose();
  }

  Future<void> _checkClipboard() async {
    try {
      final clip = await Clipboard.getData(Clipboard.kTextPlain);
      final value = clip?.text?.trim() ?? '';
      if (value.isNotEmpty &&
          widget.controller.downloadService.supportsSource(value) &&
          mounted &&
          _urlController.text.isEmpty) {
        setState(() => _urlController.text = value);
      }
    } catch (_) {}
  }

  Future<void> _pasteFromClipboard() async {
    final clip = await Clipboard.getData(Clipboard.kTextPlain);
    final value = clip?.text?.trim() ?? '';
    if (value.isNotEmpty && mounted) {
      setState(() {
        _urlController.text = value;
        _errorText = null;
      });
    }
  }

  Future<void> _resolve() async {
    final text = _urlController.text.trim();
    if (text.isEmpty) {
      setState(
        () => _errorText = 'Cole um link do YouTube ou arquivo direto.',
      );
      return;
    }
    setState(() {
      _resolving = true;
      _errorText = null;
      _preview = null;
      _selectedOption = null;
    });
    try {
      final preview = await widget.controller.downloadService.resolve(text);
      if (!mounted) return;
      setState(() {
        _preview = preview;
        _selectedOption = preview.options.firstOrNull;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() => _errorText = '$error');
    } finally {
      if (mounted) setState(() => _resolving = false);
    }
  }

  Future<void> _enqueue() async {
    final preview = _preview;
    final option = _selectedOption;
    if (preview == null || option == null) return;
    setState(() {
      _submitting = true;
      _errorText = null;
    });
    try {
      await widget.controller.downloadService.enqueue(
        preview.sourceUrl,
        option,
        title: _titleController.text.trim().isEmpty
            ? preview.title
            : _titleController.text.trim(),
        artist: preview.artist,
        artworkUrl: preview.artworkUrl,
      );
      if (!mounted) return;
      Navigator.of(context).pop();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Download adicionado: "${preview.title}"')),
      );
    } catch (error) {
      if (!mounted) return;
      setState(() => _errorText = '$error');
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  @override
  Widget build(BuildContext context) => Padding(
    padding: EdgeInsets.fromLTRB(
      20,
      0,
      20,
      MediaQuery.viewInsetsOf(context).bottom + 24,
    ),
    child: SingleChildScrollView(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Baixar música por link',
            style: TextStyle(
              color: MusicPlayColors.inkDeep,
              fontSize: 20,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 6),
          const Text(
            'Cole o link ou ID do YouTube (ou link direto de áudio) para salvar com capa automática.',
            style: TextStyle(color: MusicPlayColors.inkMuted, fontSize: 13),
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _urlController,
            keyboardType: TextInputType.url,
            decoration: InputDecoration(
              labelText: 'Link ou ID do vídeo',
              hintText: 'https://youtu.be/...',
              prefixIcon: const Icon(Icons.link_rounded),
              errorText: _errorText,
              suffixIcon: IconButton(
                tooltip: 'Colar',
                onPressed: _pasteFromClipboard,
                icon: const Icon(Icons.paste_rounded),
              ),
            ),
            onChanged: (_) {
              if (_preview != null || _errorText != null) {
                setState(() {
                  _preview = null;
                  _selectedOption = null;
                  _errorText = null;
                });
              }
            },
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _titleController,
            decoration: const InputDecoration(
              labelText: 'Título personalizado (opcional)',
              prefixIcon: Icon(Icons.title_rounded),
            ),
          ),
          if (_preview != null) ...[
            const SizedBox(height: 14),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: MusicPlayColors.lavenderTint,
                borderRadius: BorderRadius.circular(18),
              ),
              child: Row(
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(12),
                    child: _preview!.artworkUrl == null
                        ? const SizedBox(
                            width: 68,
                            height: 68,
                            child: Icon(Icons.music_note_rounded),
                          )
                        : Image.network(
                            _preview!.artworkUrl!,
                            width: 68,
                            height: 68,
                            fit: BoxFit.cover,
                            errorBuilder: (context, error, stackTrace) =>
                                const SizedBox(
                                  width: 68,
                                  height: 68,
                                  child: Icon(Icons.music_note_rounded),
                                ),
                          ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          _preview!.title,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: MusicPlayColors.inkDeep,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        if (_preview!.artist != null)
                          Text(
                            _preview!.artist!,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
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
            if (_preview!.options.isNotEmpty) ...[
              const SizedBox(height: 12),
              DropdownButtonFormField<String>(
                isExpanded: true,
                initialValue: _selectedOption?.id,
                decoration: const InputDecoration(
                  labelText: 'Formato / Qualidade',
                ),
                items: [
                  for (final opt in _preview!.options)
                    DropdownMenuItem(
                      value: opt.id,
                      child: Text(
                        opt.label,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                ],
                onChanged: (id) => setState(() {
                  _selectedOption = _preview!.options
                      .where((opt) => opt.id == id)
                      .firstOrNull;
                }),
              ),
            ],
          ],
          const SizedBox(height: 18),
          NeonPillButton(
            label: _resolving
                ? 'Consultando...'
                : _submitting
                ? 'Iniciando...'
                : _preview == null
                ? 'Consultar link'
                : 'Baixar agora',
            leadingIcon: _preview == null
                ? Icons.search_rounded
                : Icons.download_rounded,
            expanded: true,
            onPressed: (_resolving || _submitting)
                ? null
                : (_preview == null ? _resolve : _enqueue),
          ),
        ],
      ),
    ),
  );
}

class _ActiveDownloadCard extends StatelessWidget {
  const _ActiveDownloadCard({
    required this.job,
    required this.onCancel,
    required this.onRetry,
    required this.onRemove,
  });

  final DownloadJob job;
  final VoidCallback onCancel;
  final VoidCallback onRetry;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    final canCancel =
        job.status == DownloadJobStatus.running ||
        job.status == DownloadJobStatus.queued;
    final canRetry =
        job.status == DownloadJobStatus.failed ||
        job.status == DownloadJobStatus.cancelled;

    final statusLabel = switch (job.status) {
      DownloadJobStatus.queued => 'Na fila',
      DownloadJobStatus.running =>
        'Baixando ${(job.progress * 100).toStringAsFixed(0)}%',
      DownloadJobStatus.paused => 'Pausado',
      DownloadJobStatus.completed => 'Concluído',
      DownloadJobStatus.failed => 'Falhou',
      DownloadJobStatus.cancelled => 'Cancelado',
    };

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: SizedBox.square(
                    dimension: 48,
                    child: job.artworkUrl != null
                        ? Image.network(
                            job.artworkUrl!,
                            fit: BoxFit.cover,
                            errorBuilder: (context, error, stackTrace) =>
                                const ColoredBox(
                                  color: MusicPlayColors.lavenderTint,
                                  child: Icon(
                                    Icons.music_note_rounded,
                                    color: MusicPlayColors.royalViolet,
                                  ),
                                ),
                          )
                        : const ColoredBox(
                            color: MusicPlayColors.lavenderTint,
                            child: Icon(
                              Icons.music_note_rounded,
                              color: MusicPlayColors.royalViolet,
                            ),
                          ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        job.title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: MusicPlayColors.inkDeep,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      Text(
                        statusLabel,
                        style: const TextStyle(
                          color: MusicPlayColors.inkMuted,
                          fontSize: 12.5,
                        ),
                      ),
                    ],
                  ),
                ),
                if (canRetry)
                  IconButton(
                    tooltip: 'Tentar novamente',
                    onPressed: onRetry,
                    icon: const Icon(Icons.refresh_rounded),
                  ),
                if (canCancel)
                  IconButton(
                    tooltip: 'Cancelar',
                    onPressed: onCancel,
                    icon: const Icon(Icons.close_rounded),
                  )
                else
                  IconButton(
                    tooltip: 'Remover',
                    onPressed: onRemove,
                    icon: const Icon(Icons.delete_outline_rounded),
                  ),
              ],
            ),
            if (job.status == DownloadJobStatus.running ||
                job.status == DownloadJobStatus.paused) ...[
              const SizedBox(height: 10),
              ClipRRect(
                borderRadius: BorderRadius.circular(6),
                child: LinearProgressIndicator(
                  value: job.progress > 0 ? job.progress : null,
                  minHeight: 5,
                  color: MusicPlayColors.royalViolet,
                  backgroundColor: MusicPlayColors.lavenderTint,
                ),
              ),
            ],
            if (job.error?.isNotEmpty == true)
              Padding(
                padding: const EdgeInsets.only(top: 6),
                child: Text(
                  job.error!,
                  style: TextStyle(
                    color: Theme.of(context).colorScheme.error,
                    fontSize: 12,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
