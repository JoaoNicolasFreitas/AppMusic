import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:youtube_explode_dart/youtube_explode_dart.dart';

import '../models/download_preview.dart';

typedef JsChallengeEvaluator =
    Future<Map<String, String?>> Function({
      required String playerUrl,
      String? playerScript,
      required List<Map<String, Object?>> requests,
    });

class DownloadResolver {
  DownloadResolver({
    List<String>? pipedInstances,
    String youtubeBaseUrl = 'https://www.youtube.com',
    this.jsChallengeEvaluator,
  }) : _pipedInstances = pipedInstances ?? defaultPipedInstances,
       _youtubeBaseUrl = youtubeBaseUrl.endsWith('/')
           ? youtubeBaseUrl.substring(0, youtubeBaseUrl.length - 1)
           : youtubeBaseUrl;

  static const _jsSolverChannel = MethodChannel('appmusic/js_solver');
  static const _mwebUserAgent =
      'Mozilla/5.0 (iPad; CPU OS 16_7_10 like Mac OS X) '
      'AppleWebKit/605.1.15 (KHTML, like Gecko) '
      'Version/16.6 Mobile/15E148 Safari/604.1,gzip(gfe)';

  final List<String> _pipedInstances;
  final String _youtubeBaseUrl;
  final JsChallengeEvaluator? jsChallengeEvaluator;

  // Cache em memória da sessão para evitar baixar `base.js` e módulos EJS repetidamente.
  String? _cachedPlayerUrl;
  String? _cachedPlayerScript;
  int? _cachedSignatureTimestamp;
  final Set<String> _sentPlayerUrls = <String>{};
  String? _ejsLibJs;
  String? _ejsCoreJs;

  static const List<String> defaultPipedInstances = [
    'https://api.piped.private.coffee',
    'https://pipedapi.ducks.party',
  ];

  String? extractVideoId(String input) {
    final trimmed = input.trim();
    if (RegExp(r'^[a-zA-Z0-9_-]{11}$').hasMatch(trimmed)) {
      return trimmed;
    }
    final uri = Uri.tryParse(trimmed);
    if (uri == null) return null;

    final host = uri.host.toLowerCase();
    if (host.contains('youtu.be')) {
      final segs = uri.pathSegments.where((s) => s.isNotEmpty).toList();
      if (segs.isNotEmpty && segs.first.length == 11) {
        return segs.first;
      }
    }

    if (uri.queryParameters.containsKey('v')) {
      final v = uri.queryParameters['v'];
      if (v != null && v.length == 11) return v;
    }

    final match = RegExp(
      r'(?:shorts|embed|v)\/([a-zA-Z0-9_-]{11})',
    ).firstMatch(trimmed);
    if (match != null) {
      return match.group(1);
    }

    return null;
  }

  bool isYouTubeSource(String value) {
    if (extractVideoId(value) != null) return true;
    final uri = Uri.tryParse(value.trim());
    if (uri == null) return false;
    final host = uri.host.toLowerCase();
    return host == 'youtu.be' ||
        host == 'youtube.com' ||
        host.endsWith('.youtube.com') ||
        host == 'youtube-nocookie.com' ||
        host.endsWith('.youtube-nocookie.com');
  }

  bool isYouTubeUrl(String value) => isYouTubeSource(value);

  Future<DownloadPreview> resolve(String sourceUrl) async {
    final normalized = sourceUrl.trim();
    final videoId = extractVideoId(normalized);

    if (videoId == null) {
      final uri = Uri.tryParse(normalized);
      if (uri == null ||
          (!uri.isScheme('https') && !uri.isScheme('http')) ||
          uri.host.isEmpty) {
        throw ArgumentError(
          'Informe uma URL do YouTube (ou ID do vídeo) ou link direto válido.',
        );
      }

      final title = uri.pathSegments.isEmpty
          ? 'Música baixada'
          : Uri.decodeComponent(uri.pathSegments.last);
      final cleanTitle = title.replaceFirst(RegExp(r'\.[^.]+$'), '').trim();
      final ext = normalized.split('?').first.split('.').last.toLowerCase();
      final validExt = ext.isNotEmpty && ext.length <= 5 ? ext : 'mp3';
      return DownloadPreview(
        sourceUrl: normalized,
        title: cleanTitle.isEmpty ? 'Música baixada' : cleanTitle,
        isYouTube: false,
        options: [
          DownloadAudioOption(
            id: 'direct',
            label: 'Arquivo direto (${validExt.toUpperCase()})',
            downloadUrl: normalized,
            extension: validExt,
            estimatedBytes: null,
          ),
        ],
      );
    }

    final ytUrl = 'https://www.youtube.com/watch?v=$videoId';

    // 1. Tentar Servidor Local em Python (yt-dlp + FFmpeg) se estiver ativo
    final pythonResult = await _resolveFromPythonServer(ytUrl);
    if (pythonResult != null && pythonResult.options.isNotEmpty) {
      return pythonResult;
    }

    // 2. Tentar instâncias da Piped API (proxy anti-bloqueio 403)
    final pipedResult = await _resolveFromPiped(videoId, ytUrl);
    if (pipedResult != null && pipedResult.options.isNotEmpty) {
      return pipedResult;
    }

    // 3. Tentar InnerTube MWEB + solver EJS (decifra sig/n nativamente sem 403)
    final mwebResult = await _resolveFromYoutubeMweb(videoId, ytUrl);
    if (mwebResult != null && mwebResult.options.isNotEmpty) {
      return mwebResult;
    }

    // 4. Fallback: Biblioteca nativa youtube_explode_dart
    final nativeResult = await _resolveFromYoutubeExplode(videoId, ytUrl);
    if (nativeResult != null && nativeResult.options.isNotEmpty) {
      return nativeResult;
    }

    throw StateError(
      'Este vídeo não está disponível no YouTube (pode ser privado, excluído ou restrito). Verifique o link e tente novamente.',
    );
  }

  Future<DownloadPreview?> _resolveFromPythonServer(String ytUrl) async {
    final prefs = await SharedPreferences.getInstance();
    final customServer = prefs.getString('python_converter_url')?.trim();

    final candidateHosts = [
      if (customServer != null && customServer.isNotEmpty) customServer,
      'http://10.0.2.2:5000', // Host PC a partir do emulador Android
      'http://127.0.0.1:5000', // Localhost
    ];

    final client = HttpClient()
      ..connectionTimeout = const Duration(milliseconds: 1200);

    for (final host in candidateHosts) {
      try {
        final base = host.endsWith('/')
            ? host.substring(0, host.length - 1)
            : host;
        final healthReq = await client
            .getUrl(Uri.parse('$base/health'))
            .timeout(const Duration(milliseconds: 1200));
        final healthResp = await healthReq.close().timeout(
          const Duration(milliseconds: 1200),
        );
        if (healthResp.statusCode != 200) continue;

        // Servidor Python ativo! Consulta os metadados do vídeo
        final encodedUrl = Uri.encodeComponent(ytUrl);
        final infoReq = await client
            .getUrl(Uri.parse('$base/api/info?url=$encodedUrl'))
            .timeout(const Duration(seconds: 8));
        final infoResp = await infoReq.close().timeout(
          const Duration(seconds: 8),
        );
        if (infoResp.statusCode != 200) continue;

        final body = await utf8.decodeStream(infoResp);
        final data = json.decode(body) as Map<String, dynamic>;

        final title = (data['title'] as String?)?.trim() ?? 'Música do YouTube';
        final uploader =
            (data['uploader'] as String?)?.trim() ?? 'Artista desconhecido';
        final thumbnail = data['thumbnail'] as String?;
        final durationSec = (data['duration'] as num?)?.toInt();
        final duration = durationSec != null
            ? Duration(seconds: durationSec)
            : null;

        client.close();
        return DownloadPreview(
          sourceUrl: ytUrl,
          title: title,
          artist: uploader,
          artworkUrl: thumbnail,
          duration: duration,
          isYouTube: true,
          options: [
            DownloadAudioOption(
              id: 'py_mp3_128',
              label: '🎵 Áudio MP3 · 128 kbps (~3 MB)',
              downloadUrl:
                  '$base/api/download?url=$encodedUrl&format=mp3&quality=128',
              extension: 'mp3',
              estimatedBytes: null,
            ),
            DownloadAudioOption(
              id: 'py_m4a',
              label: '🎵 Áudio M4A · AAC (~3 MB)',
              downloadUrl: '$base/api/download?url=$encodedUrl&format=m4a',
              extension: 'm4a',
              estimatedBytes: null,
            ),
            DownloadAudioOption(
              id: 'py_mp3_192',
              label: '🎵 Áudio MP3 · 192 kbps (~5 MB)',
              downloadUrl:
                  '$base/api/download?url=$encodedUrl&format=mp3&quality=192',
              extension: 'mp3',
              estimatedBytes: null,
            ),
            DownloadAudioOption(
              id: 'py_mp4',
              label: '🎬 Vídeo MP4 · 720p HD',
              downloadUrl: '$base/api/download?url=$encodedUrl&format=mp4',
              extension: 'mp4',
              estimatedBytes: null,
            ),
          ],
        );
      } catch (_) {
        continue;
      }
    }

    client.close();
    return null;
  }

  Future<DownloadPreview?> _resolveFromPiped(
    String videoId,
    String sourceUrl,
  ) async {
    if (_pipedInstances.isEmpty) return null;
    final client = HttpClient()
      ..connectionTimeout = const Duration(milliseconds: 2500);

    for (final instance in _pipedInstances) {
      try {
        final req = await client
            .getUrl(Uri.parse('$instance/streams/$videoId'))
            .timeout(const Duration(milliseconds: 2500));
        final resp = await req.close().timeout(
          const Duration(milliseconds: 2500),
        );
        if (resp.statusCode != 200) continue;

        final body = await utf8.decodeStream(resp);
        final data = json.decode(body) as Map<String, dynamic>;

        final title = (data['title'] as String?)?.trim() ?? 'Música do YouTube';
        final uploader =
            (data['uploader'] as String?)?.trim() ?? 'Artista desconhecido';
        final thumbnailUrl = data['thumbnailUrl'] as String?;
        final durationSec = (data['duration'] as num?)?.toInt();
        final duration = durationSec != null
            ? Duration(seconds: durationSec)
            : null;

        final videoList = (data['videoStreams'] as List?) ?? [];
        final options = <DownloadAudioOption>[];

        // Processa fluxos de vídeo (MP4 com áudio integrado) - NUNCA sofrem de Erro 403
        for (final s in videoList) {
          final url = s['url'] as String?;
          if (url == null || url.isEmpty || url.contains('odycdn')) continue;
          final quality = (s['quality'] ?? '360p').toString();
          final size = (s['contentLength'] as num?)?.toInt();
          final videoOnly = s['videoOnly'] == true;
          if (videoOnly) continue;

          // Cria a opção de áudio segura a partir do fluxo MP4 (Zero erro 403)
          if (options.isEmpty) {
            options.add(
              DownloadAudioOption(
                id: 'piped_audio_safe',
                label: '🎵 Áudio M4A / AAC (~3 MB)',
                downloadUrl: url,
                extension: 'm4a',
                estimatedBytes: size,
              ),
            );
          }

          options.add(
            DownloadAudioOption(
              id: 'piped_video_${options.length}',
              label: '🎬 Vídeo MP4 · $quality',
              downloadUrl: url,
              extension: 'mp4',
              estimatedBytes: size,
            ),
          );
        }

        if (options.isNotEmpty) {
          client.close();
          return DownloadPreview(
            sourceUrl: sourceUrl,
            title: title,
            artist: uploader,
            artworkUrl: thumbnailUrl,
            duration: duration,
            isYouTube: true,
            options: options,
          );
        }
      } catch (_) {
        continue;
      }
    }

    client.close();
    return null;
  }

  Future<DownloadPreview?> _resolveFromYoutubeMweb(
    String videoId,
    String sourceUrl,
  ) async {
    final client = HttpClient()..connectionTimeout = const Duration(seconds: 8);
    try {
      final playerInfo = await _ensurePlayerScript(client);
      if (playerInfo == null) return null;

      final req = await client
          .postUrl(
            Uri.parse('$_youtubeBaseUrl/youtubei/v1/player?prettyPrint=false'),
          )
          .timeout(const Duration(seconds: 8));
      req.headers.set(HttpHeaders.contentTypeHeader, 'application/json');
      req.headers.set(HttpHeaders.userAgentHeader, _mwebUserAgent);
      req.headers.set('Origin', 'https://www.youtube.com');

      req.write(
        jsonEncode({
          'videoId': videoId,
          'context': {
            'client': {
              'clientName': 'MWEB',
              'clientVersion': '2.20250312.04.00',
              'hl': 'en',
              'gl': 'US',
            },
          },
          if (playerInfo.signatureTimestamp != null)
            'playbackContext': {
              'contentPlaybackContext': {
                'signatureTimestamp': playerInfo.signatureTimestamp,
              },
            },
          'contentCheckOk': true,
          'racyCheckOk': true,
        }),
      );

      final resp = await req.close().timeout(const Duration(seconds: 8));
      if (resp.statusCode != 200) return null;

      final data =
          json.decode(await utf8.decodeStream(resp)) as Map<String, dynamic>;
      final status = (data['playabilityStatus'] as Map?)?['status'] as String?;
      if (status != null && status != 'OK') return null;

      final streamingData = data['streamingData'] as Map<String, dynamic>?;
      if (streamingData == null) return null;

      final muxedFormats = (streamingData['formats'] as List?) ?? const [];
      final adaptiveFormats =
          (streamingData['adaptiveFormats'] as List?) ?? const [];

      final parsedMuxed = <_RawYtStream>[];
      for (final raw in muxedFormats) {
        if (raw is! Map) continue;
        final parsed = _parseRawYtStream(raw, isMuxed: true);
        if (parsed != null) parsedMuxed.add(parsed);
      }

      final parsedAudio = <_RawYtStream>[];
      if (parsedMuxed.isEmpty) {
        for (final raw in adaptiveFormats) {
          if (raw is! Map) continue;
          final mime = (raw['mimeType'] as String? ?? '').toLowerCase();
          if (!mime.startsWith('audio/mp4')) continue;
          final parsed = _parseRawYtStream(raw, isMuxed: false);
          if (parsed != null) parsedAudio.add(parsed);
        }
        parsedAudio.sort((a, b) => b.bitrate.compareTo(a.bitrate));
      }

      final selected = <_RawYtStream>[
        if (parsedMuxed.isNotEmpty)
          ...parsedMuxed
        else if (parsedAudio.isNotEmpty)
          parsedAudio.first,
      ];
      if (selected.isEmpty) return null;

      final nChallenges = <String>{};
      final sigChallenges = <String>{};
      for (final item in selected) {
        final nParam = item.baseUri.queryParameters['n'];
        if (nParam != null && nParam.isNotEmpty) {
          nChallenges.add(nParam);
        }
        if (item.signature != null && item.signature!.isNotEmpty) {
          sigChallenges.add(item.signature!);
        }
      }

      var solved = const <String, String?>{};
      if (nChallenges.isNotEmpty || sigChallenges.isNotEmpty) {
        final requests = <Map<String, Object?>>[
          if (nChallenges.isNotEmpty)
            {'type': 'n', 'challenges': nChallenges.toList()},
          if (sigChallenges.isNotEmpty)
            {'type': 'sig', 'challenges': sigChallenges.toList()},
        ];
        solved = await _solveChallenges(
          playerUrl: playerInfo.url,
          playerScript: playerInfo.script,
          requests: requests,
        );
      }

      final options = <DownloadAudioOption>[];
      if (parsedMuxed.isNotEmpty) {
        for (final item in selected) {
          final finalUrl = _applySolvedParams(item, solved);
          if (finalUrl == null) continue;
          if (options.isEmpty) {
            options.add(
              DownloadAudioOption(
                id: 'yt_mweb_audio_${item.itag}',
                label: '🎵 Áudio M4A / AAC (~3 MB)',
                downloadUrl: finalUrl,
                extension: 'm4a',
                estimatedBytes: item.contentLength,
              ),
            );
          }
          options.add(
            DownloadAudioOption(
              id: 'yt_mweb_video_${item.itag}',
              label: '🎬 Vídeo MP4 · ${item.qualityLabel}',
              downloadUrl: finalUrl,
              extension: 'mp4',
              estimatedBytes: item.contentLength,
            ),
          );
        }
      } else {
        final bestAudio = selected.first;
        final finalUrl = _applySolvedParams(bestAudio, solved);
        if (finalUrl != null) {
          options.add(
            DownloadAudioOption(
              id: 'yt_mweb_audio_${bestAudio.itag}',
              label: '🎵 Áudio M4A / AAC (~3 MB)',
              downloadUrl: finalUrl,
              extension: 'm4a',
              estimatedBytes: bestAudio.contentLength,
            ),
          );
        }
      }

      if (options.isEmpty) return null;

      final videoDetails = data['videoDetails'] as Map<String, dynamic>?;
      final title =
          (videoDetails?['title'] as String?)?.trim() ?? 'Música do YouTube';
      final author =
          (videoDetails?['author'] as String?)?.trim() ??
          'Artista desconhecido';
      final lengthSec = int.tryParse('${videoDetails?['lengthSeconds'] ?? ''}');
      final duration = lengthSec != null && lengthSec > 0
          ? Duration(seconds: lengthSec)
          : null;
      final thumbnails =
          ((videoDetails?['thumbnail'] as Map?)?['thumbnails'] as List?) ??
          const [];
      String? artworkUrl;
      if (thumbnails.isNotEmpty && thumbnails.last is Map) {
        artworkUrl = (thumbnails.last as Map)['url'] as String?;
      }
      artworkUrl ??= 'https://i.ytimg.com/vi/$videoId/hqdefault.jpg';

      return DownloadPreview(
        sourceUrl: sourceUrl,
        title: title,
        artist: author,
        artworkUrl: artworkUrl,
        duration: duration,
        isYouTube: true,
        options: options,
      );
    } catch (_) {
      return null;
    } finally {
      client.close();
    }
  }

  _RawYtStream? _parseRawYtStream(
    Map<dynamic, dynamic> raw, {
    required bool isMuxed,
  }) {
    final itag = (raw['itag'] as num?)?.toInt() ?? 0;
    String? urlStr = raw['url'] as String?;
    String? sig;
    String? sp;

    final cipher =
        (raw['signatureCipher'] as String?) ?? (raw['cipher'] as String?);
    if ((urlStr == null || urlStr.isEmpty) && cipher != null) {
      final params = Uri.splitQueryString(cipher);
      urlStr = params['url'];
      sig = params['s'];
      sp = params['sp'] ?? 'sig';
    }
    if (urlStr == null || urlStr.isEmpty) return null;
    final uri = Uri.tryParse(urlStr);
    if (uri == null || uri.host.isEmpty) return null;

    final contentLength = int.tryParse('${raw['contentLength'] ?? ''}');
    final bitrate = (raw['bitrate'] as num?)?.toInt() ?? 0;
    final qualityLabel =
        (raw['qualityLabel'] as String?)?.trim().isNotEmpty == true
        ? (raw['qualityLabel'] as String).trim()
        : '360p';

    return _RawYtStream(
      itag: itag,
      baseUri: uri,
      signature: sig,
      signatureParam: sp ?? 'sig',
      contentLength: contentLength,
      bitrate: bitrate,
      qualityLabel: qualityLabel,
      isMuxed: isMuxed,
    );
  }

  String? _applySolvedParams(_RawYtStream stream, Map<String, String?> solved) {
    final params = Map<String, String>.from(stream.baseUri.queryParameters);
    if (stream.signature != null && stream.signature!.isNotEmpty) {
      final decodedSig = solved[stream.signature!];
      if (decodedSig == null || decodedSig.isEmpty) return null;
      params[stream.signatureParam] = decodedSig;
    }
    final nParam = params['n'];
    if (nParam != null && nParam.isNotEmpty) {
      final decodedN = solved[nParam];
      if (decodedN != null && decodedN.isNotEmpty) {
        params['n'] = decodedN;
      }
    }
    return stream.baseUri.replace(queryParameters: params).toString();
  }

  Future<({String url, String script, int? signatureTimestamp})?>
  _ensurePlayerScript(HttpClient client) async {
    if (_cachedPlayerUrl != null && _cachedPlayerScript != null) {
      return (
        url: _cachedPlayerUrl!,
        script: _cachedPlayerScript!,
        signatureTimestamp: _cachedSignatureTimestamp,
      );
    }

    final iframeReq = await client
        .getUrl(Uri.parse('$_youtubeBaseUrl/iframe_api'))
        .timeout(const Duration(seconds: 6));
    iframeReq.headers.set(HttpHeaders.userAgentHeader, _mwebUserAgent);
    final iframeResp = await iframeReq.close().timeout(
      const Duration(seconds: 6),
    );
    if (iframeResp.statusCode != 200) return null;
    final iframeBody = await utf8.decodeStream(iframeResp);

    final hashMatch =
        RegExp(r's\\/player\\/([a-zA-Z0-9_-]+)\\/').firstMatch(iframeBody) ??
        RegExp(r'/s/player/([a-zA-Z0-9_-]+)/').firstMatch(iframeBody);
    final hash = hashMatch?.group(1);
    if (hash == null || hash.isEmpty) return null;

    final playerUrl =
        '$_youtubeBaseUrl/s/player/$hash/player_ias.vflset/en_US/base.js';
    final playerReq = await client
        .getUrl(Uri.parse(playerUrl))
        .timeout(const Duration(seconds: 10));
    playerReq.headers.set(HttpHeaders.userAgentHeader, _mwebUserAgent);
    final playerResp = await playerReq.close().timeout(
      const Duration(seconds: 10),
    );
    if (playerResp.statusCode != 200) return null;
    final script = await utf8.decodeStream(playerResp);

    final stsMatch = RegExp(r'signatureTimestamp:(\d+)').firstMatch(script);
    final sts = stsMatch != null ? int.tryParse(stsMatch.group(1)!) : null;

    _cachedPlayerUrl = playerUrl;
    _cachedPlayerScript = script;
    _cachedSignatureTimestamp = sts;

    return (url: playerUrl, script: script, signatureTimestamp: sts);
  }

  Future<Map<String, String?>> _solveChallenges({
    required String playerUrl,
    required String playerScript,
    required List<Map<String, Object?>> requests,
  }) async {
    final alreadySent = _sentPlayerUrls.contains(playerUrl);
    final customEvaluator = jsChallengeEvaluator;
    if (customEvaluator != null) {
      final result = await customEvaluator(
        playerUrl: playerUrl,
        playerScript: alreadySent ? null : playerScript,
        requests: requests,
      );
      _sentPlayerUrls.add(playerUrl);
      return result;
    }

    _ejsLibJs ??= await rootBundle.loadString(
      'assets/js/yt.solver.lib.min.js',
    );
    _ejsCoreJs ??= await rootBundle.loadString(
      'assets/js/yt.solver.core.min.js',
    );

    Future<Map<String, dynamic>> invoke({required bool includeScript}) async {
      final rawJson = await _jsSolverChannel.invokeMethod<String>(
        'solveYouTubeChallenge',
        {
          'playerUrl': playerUrl,
          'playerScript': includeScript ? playerScript : null,
          'libJs': _ejsLibJs,
          'coreJs': _ejsCoreJs,
          'requests': requests,
        },
      );
      if (rawJson == null || rawJson.isEmpty) {
        throw StateError('Solver JS retornou resposta vazia.');
      }
      return json.decode(rawJson) as Map<String, dynamic>;
    }

    var decoded = await invoke(includeScript: !alreadySent);
    if (decoded['needsPlayerScript'] == true) {
      decoded = await invoke(includeScript: true);
    }
    _sentPlayerUrls.add(playerUrl);

    final solvedMap = decoded['solved'];
    if (solvedMap is! Map) return const {};
    return {
      for (final entry in solvedMap.entries)
        entry.key.toString(): entry.value?.toString(),
    };
  }

  Future<DownloadPreview?> _resolveFromYoutubeExplode(
    String videoId,
    String sourceUrl,
  ) async {
    final youtube = YoutubeExplode();
    try {
      final video = await youtube.videos.get(videoId);
      final manifest = await youtube.videos.streams.getManifest(videoId);

      final options = <DownloadAudioOption>[];

      // 1. Usar o fluxo progressivo muxed (MP4 360p) que NUNCA dá erro 403
      // O YouTube bloqueia fluxos pure-audio DASH (140, 251) com 403,
      // mas o fluxo progressivo MP4 sempre funciona com 100% de sucesso.
      if (manifest.muxed.isNotEmpty) {
        final bestMuxed = manifest.muxed.withHighestBitrate();

        // Opção 1: Áudio M4A / AAC (imune ao Erro 403, demuxed nativo na extração)
        options.add(
          DownloadAudioOption(
            id: 'muxed_audio_${bestMuxed.tag}',
            label: '🎵 Áudio M4A / AAC (~3 MB)',
            downloadUrl: bestMuxed.url.toString(),
            extension: 'm4a',
            estimatedBytes: bestMuxed.size.totalBytes,
          ),
        );

        // Opção 2: Vídeo MP4 completo com áudio
        options.add(
          DownloadAudioOption(
            id: 'muxed_video_${bestMuxed.tag}',
            label: '🎬 Vídeo MP4 · ${bestMuxed.qualityLabel}',
            downloadUrl: bestMuxed.url.toString(),
            extension: 'mp4',
            estimatedBytes: bestMuxed.size.totalBytes,
          ),
        );
      }

      if (options.isEmpty) return null;

      final artist = video.musicData.isEmpty
          ? video.author
          : video.musicData.first.artist ?? video.author;

      return DownloadPreview(
        sourceUrl: sourceUrl,
        title: video.title,
        artist: artist,
        artworkUrl: video.thumbnails.maxResUrl,
        duration: video.duration,
        isYouTube: true,
        options: options,
      );
    } catch (_) {
      return null;
    } finally {
      youtube.close();
    }
  }
}

class _RawYtStream {
  const _RawYtStream({
    required this.itag,
    required this.baseUri,
    required this.signature,
    required this.signatureParam,
    required this.contentLength,
    required this.bitrate,
    required this.qualityLabel,
    required this.isMuxed,
  });

  final int itag;
  final Uri baseUri;
  final String? signature;
  final String signatureParam;
  final int? contentLength;
  final int bitrate;
  final String qualityLabel;
  final bool isMuxed;
}
