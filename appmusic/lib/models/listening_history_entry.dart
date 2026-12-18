class ListeningHistoryEntry {
  const ListeningHistoryEntry({
    required this.trackId,
    required this.title,
    required this.artist,
    required this.playedAtMillis,
  });

  final int trackId;
  final String title;
  final String artist;
  final int playedAtMillis;

  Map<String, Object?> toJson() => {
    'trackId': trackId,
    'title': title,
    'artist': artist,
    'playedAtMillis': playedAtMillis,
  };

  factory ListeningHistoryEntry.fromJson(Map<Object?, Object?> json) =>
      ListeningHistoryEntry(
        trackId: (json['trackId'] as num?)?.toInt() ?? 0,
        title: (json['title'] as String?) ?? 'Faixa sem título',
        artist: (json['artist'] as String?) ?? 'Artista desconhecido',
        playedAtMillis: (json['playedAtMillis'] as num?)?.toInt() ?? 0,
      );

  static String formatListeningSeconds(int seconds) {
    if (seconds <= 0) return '0m';
    if (seconds < 3600) {
      final minutes = (seconds / 60).ceil();
      return '${minutes}m';
    }
    final hours = seconds / 3600.0;
    if ((hours - hours.roundToDouble()).abs() < 0.05) {
      return '${hours.round()}h';
    }
    return '${hours.toStringAsFixed(1)}h';
  }
}
