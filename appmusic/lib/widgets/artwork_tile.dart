import 'dart:typed_data';

import 'package:flutter/material.dart';

import '../models/audio_track.dart';
import '../services/audio_library_service.dart';
import '../theme/music_play_theme.dart';

typedef ArtworkBytesLoader = Future<Uint8List?> Function(int mediaId);

class ArtworkTile extends StatefulWidget {
  const ArtworkTile({
    required this.track,
    required this.size,
    this.borderRadius = 16,
    this.isDisc = false,
    this.artworkLoader,
    super.key,
  });

  final AudioTrack track;
  final double size;
  final double borderRadius;
  final bool isDisc;
  final ArtworkBytesLoader? artworkLoader;

  static final Map<int, Uint8List> _cache = {};
  static int _cacheEpoch = 0;

  static void evict(int mediaId) {
    _cache.remove(mediaId);
    _cacheEpoch++;
  }

  static void clearCache() {
    _cache.clear();
    _cacheEpoch++;
  }

  @override
  State<ArtworkTile> createState() => _ArtworkTileState();
}

class _ArtworkTileState extends State<ArtworkTile> {
  late Future<Uint8List?> _artwork;
  int _loadedEpoch = -1;

  @override
  void initState() {
    super.initState();
    _loadArtwork();
  }

  @override
  void didUpdateWidget(covariant ArtworkTile oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.track.id != widget.track.id ||
        oldWidget.track.artworkUri != widget.track.artworkUri ||
        _loadedEpoch != ArtworkTile._cacheEpoch) {
      _loadArtwork();
    }
  }

  void _loadArtwork() {
    _loadedEpoch = ArtworkTile._cacheEpoch;
    final cached = ArtworkTile._cache[widget.track.id];
    if (cached != null && cached.isNotEmpty) {
      _artwork = Future<Uint8List?>.value(cached);
      return;
    }
    final loader = widget.artworkLoader ?? AudioLibraryService().queryArtwork;
    _artwork = loader(widget.track.id).then((bytes) {
      if (bytes != null && bytes.isNotEmpty) {
        ArtworkTile._cache[widget.track.id] = bytes;
        return bytes;
      }
      return null;
    });
  }

  @override
  Widget build(BuildContext context) {
    final content = FutureBuilder<Uint8List?>(
      future: _artwork,
      builder: (context, snapshot) {
        final bytes = snapshot.data;
        if (bytes != null && bytes.isNotEmpty) {
          return Image.memory(
            bytes,
            fit: BoxFit.cover,
            gaplessPlayback: true,
            errorBuilder: (context, error, stackTrace) => _FallbackCover(
              size: widget.size,
              isDisc: widget.isDisc,
            ),
          );
        }
        return _FallbackCover(size: widget.size, isDisc: widget.isDisc);
      },
    );

    if (widget.isDisc) {
      final spindleOuter = (widget.size * 0.24).clamp(24.0, 74.0);
      final spindleInner = spindleOuter * 0.44;
      return Container(
        width: widget.size,
        height: widget.size,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          border: Border.all(
            color: MusicPlayColors.orchidGlow.withValues(alpha: 0.6),
            width: 3,
          ),
          boxShadow: [
            BoxShadow(
              color: MusicPlayColors.royalViolet.withValues(alpha: 0.24),
              blurRadius: 34,
              spreadRadius: 2,
              offset: const Offset(0, 10),
            ),
          ],
        ),
        child: ClipOval(
          child: Stack(
            fit: StackFit.expand,
            alignment: Alignment.center,
            children: [
              content,
              IgnorePointer(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: RadialGradient(
                      colors: [
                        Colors.black.withValues(alpha: 0.22),
                        Colors.transparent,
                        Colors.white.withValues(alpha: 0.14),
                        Colors.black.withValues(alpha: 0.18),
                      ],
                      stops: const [0.0, 0.35, 0.72, 1.0],
                    ),
                  ),
                ),
              ),
              Center(
                child: Container(
                  key: const Key('cd_disc_spindle'),
                  width: spindleOuter,
                  height: spindleOuter,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: MusicPlayColors.surfaceWhite.withValues(alpha: 0.92),
                    border: Border.all(
                      color: MusicPlayColors.royalViolet.withValues(alpha: 0.5),
                      width: 1.8,
                    ),
                  ),
                  alignment: Alignment.center,
                  child: Container(
                    width: spindleInner,
                    height: spindleInner,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: MusicPlayColors.canvasWhite,
                      border: Border.all(
                        color: MusicPlayColors.lavenderBorder,
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      );
    }

    return ClipRRect(
      borderRadius: BorderRadius.circular(widget.borderRadius),
      child: SizedBox.square(dimension: widget.size, child: content),
    );
  }
}

class _FallbackCover extends StatelessWidget {
  const _FallbackCover({required this.size, required this.isDisc});

  final double size;
  final bool isDisc;

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: BoxDecoration(
      gradient: const LinearGradient(
        colors: [
          Color(0xFF471A8C),
          MusicPlayColors.deepCoverBg,
        ],
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
      ),
      shape: isDisc ? BoxShape.circle : BoxShape.rectangle,
    ),
    child: Center(
      child: Icon(
        isDisc ? Icons.album_rounded : Icons.music_note_rounded,
        size: size * 0.42,
        color: const Color(0xFFD9AEFF),
      ),
    ),
  );
}
