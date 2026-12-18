import 'dart:math' as math;

import 'package:audio_service/audio_service.dart';
import 'package:flutter/material.dart';

import '../models/audio_track.dart';
import '../providers/app_controller.dart';
import '../services/music_audio_handler.dart';
import '../theme/music_play_theme.dart';
import '../widgets/artwork_tile.dart';
import '../widgets/text_input_dialog.dart';

class PlayerScreen extends StatefulWidget {
  const PlayerScreen({required this.controller, super.key});

  final AppController controller;

  @override
  State<PlayerScreen> createState() => _PlayerScreenState();
}

class _PlayerScreenState extends State<PlayerScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _rotationController;
  bool _isDiscView = true;

  @override
  void initState() {
    super.initState();
    _rotationController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 16),
    );
  }

  @override
  void dispose() {
    _rotationController.dispose();
    super.dispose();
  }

  void _syncDiscRotation(bool playing) {
    if (playing && _isDiscView) {
      if (!_rotationController.isAnimating) {
        _rotationController.repeat();
      }
    } else if (_rotationController.isAnimating) {
      _rotationController.stop();
    }
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: widget.controller,
    builder: (context, _) => Scaffold(
      backgroundColor: MusicPlayColors.voidBlack,
      appBar: AppBar(
        title: const Text('Tocando agora'),
        actions: [
          TextButton.icon(
            onPressed: () => setState(() => _isDiscView = !_isDiscView),
            icon: Icon(
              _isDiscView ? Icons.crop_square_rounded : Icons.album_rounded,
              size: 18,
              color: MusicPlayColors.electricViolet,
            ),
            label: Text(
              _isDiscView ? 'Capa' : 'CD',
              style: const TextStyle(
                color: MusicPlayColors.electricViolet,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          IconButton(
            tooltip: 'Fila de reprodução',
            onPressed: () => _showQueue(context),
            icon: const Icon(Icons.queue_music_rounded),
          ),
        ],
      ),
      body: Stack(
        fit: StackFit.expand,
        children: [
          Positioned(
            top: 30,
            left: -60,
            right: -60,
            child: Container(
              height: 340,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: RadialGradient(
                  colors: [
                    MusicPlayColors.neonPurple.withValues(alpha: 0.28),
                    Colors.transparent,
                  ],
                ),
              ),
            ),
          ),
          SafeArea(
            child: StreamBuilder<MediaItem?>(
              stream: widget.controller.audioHandler.mediaItem,
              builder: (context, itemSnapshot) {
                final item = itemSnapshot.data;
                if (item == null) {
                  return const Center(
                    child: Text('Escolha uma música para tocar.'),
                  );
                }
                final track = _findTrack(item);
                if (track == null) {
                  return const Center(
                    child: Text('Esta música não está mais disponível.'),
                  );
                }

                return StreamBuilder<PlaybackState>(
                  stream: widget.controller.audioHandler.playbackState,
                  builder: (context, playbackSnapshot) {
                    final playing = playbackSnapshot.data?.playing ?? false;
                    _syncDiscRotation(playing);

                    return LayoutBuilder(
                      builder: (context, constraints) {
                        final coverSize = (constraints.maxWidth - 88)
                            .clamp(190.0, 320.0)
                            .toDouble();
                        final isFav = widget.controller.catalog.favorites
                            .contains('${track.id}');

                        return SingleChildScrollView(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 26,
                            vertical: 12,
                          ),
                          child: ConstrainedBox(
                            constraints: BoxConstraints(
                              minHeight: constraints.maxHeight - 24,
                              maxWidth: 500,
                            ),
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                              children: [
                                AnimatedBuilder(
                                  animation: _rotationController,
                                  builder: (context, child) => Transform.rotate(
                                    angle: _isDiscView
                                        ? _rotationController.value *
                                              2 *
                                              math.pi
                                        : 0,
                                    child: child,
                                  ),
                                  child: ArtworkTile(
                                    track: track,
                                    size: coverSize,
                                    borderRadius: 28,
                                    isDisc: _isDiscView,
                                  ),
                                ),
                                const SizedBox(height: 24),
                                Row(
                                  children: [
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            track.title,
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: const TextStyle(
                                              fontSize: 22,
                                              fontWeight: FontWeight.w800,
                                              letterSpacing: -0.4,
                                            ),
                                          ),
                                          const SizedBox(height: 4),
                                          Text(
                                            track.artist,
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: const TextStyle(
                                              color: MusicPlayColors.textMuted,
                                              fontSize: 15,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                    IconButton(
                                      tooltip: 'Adicionar à playlist',
                                      onPressed: () =>
                                          _addToPlaylist(context, track),
                                      icon: const Icon(
                                        Icons.playlist_add_rounded,
                                        color: MusicPlayColors.textPrimary,
                                      ),
                                    ),
                                    IconButton(
                                      tooltip: 'Favoritar',
                                      onPressed: () => widget.controller
                                          .toggleFavorite(track),
                                      icon: Icon(
                                        isFav
                                            ? Icons.favorite_rounded
                                            : Icons.favorite_border_rounded,
                                        color: isFav
                                            ? MusicPlayColors.electricViolet
                                            : MusicPlayColors.textMuted,
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 12),
                                _SeekControl(
                                  handler: widget.controller.audioHandler,
                                  onError: widget.controller.reportError,
                                ),
                                const SizedBox(height: 8),
                                _PlaybackControls(
                                  handler: widget.controller.audioHandler,
                                  onError: widget.controller.reportError,
                                ),
                                const SizedBox(height: 16),
                                Row(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    _ActionChipButton(
                                      icon: Icons.timer_outlined,
                                      label:
                                          widget
                                                  .controller
                                                  .sleepTimerRemaining !=
                                              null
                                          ? 'Timer ${widget.controller.sleepTimerRemaining!.inMinutes + 1}m'
                                          : 'Timer',
                                      active:
                                          widget
                                              .controller
                                              .sleepTimerRemaining !=
                                          null,
                                      onTap: () => _showSleepTimerSheet(context),
                                    ),
                                    const SizedBox(width: 12),
                                    _ActionChipButton(
                                      icon: Icons.speed_rounded,
                                      label:
                                          '${widget.controller.playbackSpeed.toStringAsFixed(2).replaceAll(RegExp(r'\.?0+$'), '')}x',
                                      active:
                                          widget.controller.playbackSpeed != 1.0,
                                      onTap: () => _showSpeedSheet(context),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        );
                      },
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
    ),
  );

  AudioTrack? _findTrack(MediaItem item) {
    final id = int.tryParse(item.id);
    for (final track in widget.controller.tracks) {
      if (track.id == id) return track;
    }
    return null;
  }

  Future<void> _addToPlaylist(BuildContext context, AudioTrack track) async {
    final playlists = widget.controller.catalog.playlists.keys.toList();
    if (playlists.isEmpty) {
      final created = await showTextInputDialog(
        context,
        title: 'Nova playlist',
        label: 'Nome da playlist',
        confirmLabel: 'Criar',
      );
      if (created == null || !context.mounted) return;
      await widget.controller.createPlaylist(created);
      await widget.controller.addTrackToPlaylist(created, track);
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Adicionada à playlist "$created".')),
        );
      }
      return;
    }

    final chosen = await showModalBottomSheet<String>(
      context: context,
      showDragHandle: true,
      builder: (sheetContext) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const ListTile(
              title: Text(
                'Adicionar à playlist',
                style: TextStyle(fontWeight: FontWeight.w800),
              ),
            ),
            for (final name in playlists)
              ListTile(
                leading: const Icon(
                  Icons.queue_music_rounded,
                  color: MusicPlayColors.electricViolet,
                ),
                title: Text(name),
                onTap: () => Navigator.pop(sheetContext, name),
              ),
          ],
        ),
      ),
    );
    if (chosen == null || !context.mounted) return;
    final added = await widget.controller.addTrackToPlaylist(chosen, track);
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            added
                ? 'Adicionada à playlist "$chosen".'
                : 'Já está na playlist "$chosen".',
          ),
        ),
      );
    }
  }

  void _showSleepTimerSheet(BuildContext context) {
    const options = [15, 30, 45, 60];
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (sheetContext) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const ListTile(
              title: Text(
                'Desligamento automático (Sleep Timer)',
                style: TextStyle(fontWeight: FontWeight.w800),
              ),
            ),
            for (final minutes in options)
              ListTile(
                leading: const Icon(
                  Icons.timer_outlined,
                  color: MusicPlayColors.electricViolet,
                ),
                title: Text('Pausar em $minutes minutos'),
                onTap: () {
                  widget.controller.setSleepTimer(Duration(minutes: minutes));
                  Navigator.pop(sheetContext);
                },
              ),
            if (widget.controller.sleepTimerRemaining != null)
              ListTile(
                leading: const Icon(Icons.close_rounded),
                title: const Text('Desativar timer'),
                onTap: () {
                  widget.controller.setSleepTimer(null);
                  Navigator.pop(sheetContext);
                },
              ),
          ],
        ),
      ),
    );
  }

  void _showSpeedSheet(BuildContext context) {
    const speeds = [0.75, 1.0, 1.25, 1.5];
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (sheetContext) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const ListTile(
              title: Text(
                'Velocidade de reprodução',
                style: TextStyle(fontWeight: FontWeight.w800),
              ),
            ),
            for (final speed in speeds)
              ListTile(
                leading: Icon(
                  widget.controller.playbackSpeed == speed
                      ? Icons.check_circle_rounded
                      : Icons.speed_rounded,
                  color: MusicPlayColors.electricViolet,
                ),
                title: Text('${speed}x'),
                onTap: () {
                  widget.controller.setPlaybackSpeed(speed);
                  Navigator.pop(sheetContext);
                },
              ),
          ],
        ),
      ),
    );
  }

  Future<void> _showQueue(BuildContext context) async {
    final trackById = <int, AudioTrack>{
      for (final t in widget.controller.tracks) t.id: t,
    };
    await showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      builder: (sheetContext) => FractionallySizedBox(
        heightFactor: 0.7,
        child: SafeArea(
          child: StreamBuilder<List<MediaItem>>(
            stream: widget.controller.audioHandler.queue,
            builder: (context, snapshot) {
              final queue = snapshot.data ?? const <MediaItem>[];
              if (queue.isEmpty) {
                return const Center(child: Text('A fila está vazia.'));
              }
              return Column(
                children: [
                  const ListTile(
                    title: Text(
                      'Fila de reprodução',
                      style: TextStyle(fontWeight: FontWeight.w800),
                    ),
                    subtitle: Text('Toque em uma faixa para reproduzi-la'),
                  ),
                  Expanded(
                    child: ListView.builder(
                      itemCount: queue.length,
                      itemBuilder: (context, index) {
                        final qItem = queue[index];
                        final track = trackById[int.tryParse(qItem.id) ?? -1];
                        return ListTile(
                          leading: track != null
                              ? ArtworkTile(
                                  track: track,
                                  size: 46,
                                  borderRadius: 12,
                                )
                              : const Icon(Icons.music_note_rounded),
                          title: Text(
                            qItem.title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          subtitle: Text(
                            qItem.artist ?? '',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: MusicPlayColors.textMuted,
                            ),
                          ),
                          onTap: () async {
                            try {
                              await widget.controller.audioHandler
                                  .skipToQueueItem(index);
                              if (sheetContext.mounted) {
                                Navigator.pop(sheetContext);
                              }
                            } catch (error) {
                              widget.controller.reportError(error);
                            }
                          },
                        );
                      },
                    ),
                  ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}

class _ActionChipButton extends StatelessWidget {
  const _ActionChipButton({
    required this.icon,
    required this.label,
    required this.active,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final bool active;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => InkWell(
    borderRadius: BorderRadius.circular(999),
    onTap: onTap,
    child: Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
      decoration: BoxDecoration(
        color: active
            ? MusicPlayColors.neonPurple.withValues(alpha: 0.25)
            : MusicPlayColors.surfaceDark,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(
          color: active
              ? MusicPlayColors.electricViolet
              : MusicPlayColors.electricViolet.withValues(alpha: 0.18),
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 16, color: MusicPlayColors.electricViolet),
          const SizedBox(width: 6),
          Text(
            label,
            style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600),
          ),
        ],
      ),
    ),
  );
}

class _SeekControl extends StatelessWidget {
  const _SeekControl({required this.handler, required this.onError});

  final MusicAudioHandler handler;
  final void Function(Object error) onError;

  @override
  Widget build(BuildContext context) => StreamBuilder<MediaItem?>(
    stream: handler.mediaItem,
    builder: (context, itemSnapshot) {
      final duration = itemSnapshot.data?.duration ?? Duration.zero;
      final max = duration.inMilliseconds
          .toDouble()
          .clamp(1, double.infinity)
          .toDouble();
      return StreamBuilder<Duration>(
        stream: handler.positionStream,
        builder: (context, positionSnapshot) {
          final position =
              (positionSnapshot.data ?? Duration.zero).inMilliseconds;
          final value = position.toDouble().clamp(0, max).toDouble();
          return Column(
            children: [
              SliderTheme(
                data: SliderTheme.of(context).copyWith(
                  activeTrackColor: MusicPlayColors.electricViolet,
                  inactiveTrackColor: MusicPlayColors.surfaceElevated,
                  thumbColor: Colors.white,
                ),
                child: Slider(
                  min: 0,
                  max: max,
                  value: value,
                  onChanged: duration == Duration.zero
                      ? null
                      : (v) => _seek(v),
                ),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 10),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      _formatDuration(Duration(milliseconds: position)),
                      style: const TextStyle(
                        color: MusicPlayColors.textMuted,
                        fontSize: 12.5,
                      ),
                    ),
                    Text(
                      _formatDuration(duration),
                      style: const TextStyle(
                        color: MusicPlayColors.textMuted,
                        fontSize: 12.5,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          );
        },
      );
    },
  );

  Future<void> _seek(double value) async {
    try {
      await handler.seek(Duration(milliseconds: value.round()));
    } catch (error) {
      onError(error);
    }
  }
}

class _PlaybackControls extends StatelessWidget {
  const _PlaybackControls({required this.handler, required this.onError});

  final MusicAudioHandler handler;
  final void Function(Object error) onError;

  @override
  Widget build(BuildContext context) => StreamBuilder<PlaybackState>(
    stream: handler.playbackState,
    builder: (context, snapshot) {
      final state = snapshot.data;
      final playing = state?.playing ?? false;
      final shuffleOn = state?.shuffleMode == AudioServiceShuffleMode.all;
      final repeatMode = state?.repeatMode ?? AudioServiceRepeatMode.none;
      return Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          IconButton(
            tooltip: shuffleOn ? 'Desativar aleatório' : 'Ativar aleatório',
            onPressed: () => _run(
              () => handler.setShuffleMode(
                shuffleOn
                    ? AudioServiceShuffleMode.none
                    : AudioServiceShuffleMode.all,
              ),
            ),
            color: shuffleOn
                ? MusicPlayColors.electricViolet
                : MusicPlayColors.textMuted,
            icon: const Icon(Icons.shuffle_rounded),
          ),
          IconButton(
            tooltip: 'Música anterior',
            onPressed: () => _run(handler.skipToPrevious),
            iconSize: 36,
            icon: const Icon(Icons.skip_previous_rounded),
          ),
          Container(
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: const LinearGradient(
                colors: [
                  MusicPlayColors.electricViolet,
                  MusicPlayColors.neonPurple,
                ],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              boxShadow: [
                BoxShadow(
                  color: MusicPlayColors.neonPurple.withValues(alpha: 0.55),
                  blurRadius: 24,
                  offset: const Offset(0, 6),
                ),
              ],
            ),
            child: IconButton(
              onPressed: () => _run(playing ? handler.pause : handler.play),
              padding: const EdgeInsets.all(18),
              iconSize: 36,
              color: Colors.white,
              icon: Icon(
                playing ? Icons.pause_rounded : Icons.play_arrow_rounded,
              ),
            ),
          ),
          IconButton(
            tooltip: 'Próxima música',
            onPressed: () => _run(handler.skipToNext),
            iconSize: 36,
            icon: const Icon(Icons.skip_next_rounded),
          ),
          IconButton(
            tooltip: 'Repetir',
            onPressed: () {
              final next = switch (repeatMode) {
                AudioServiceRepeatMode.none => AudioServiceRepeatMode.all,
                AudioServiceRepeatMode.all => AudioServiceRepeatMode.one,
                _ => AudioServiceRepeatMode.none,
              };
              _run(() => handler.setRepeatMode(next));
            },
            color: repeatMode == AudioServiceRepeatMode.none
                ? MusicPlayColors.textMuted
                : MusicPlayColors.electricViolet,
            icon: Icon(
              repeatMode == AudioServiceRepeatMode.one
                  ? Icons.repeat_one_rounded
                  : Icons.repeat_rounded,
            ),
          ),
        ],
      );
    },
  );

  Future<void> _run(Future<void> Function() action) async {
    try {
      await action();
    } catch (error) {
      onError(error);
    }
  }
}

String _formatDuration(Duration duration) {
  final minutes = duration.inMinutes;
  final seconds = duration.inSeconds.remainder(60).toString().padLeft(2, '0');
  return '$minutes:$seconds';
}
