import 'dart:async';
import 'dart:io';

import 'package:audio_service/audio_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:permission_handler/permission_handler.dart';

import 'app.dart';
import 'screens/splash_screen.dart';
import 'services/music_audio_handler.dart';
import 'theme/music_play_theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: Brightness.dark,
      statusBarBrightness: Brightness.light,
      systemNavigationBarColor: MusicPlayColors.surfaceWhite,
      systemNavigationBarIconBrightness: Brightness.dark,
    ),
  );
  runApp(const AppMusicBootstrap());
}

class AppMusicBootstrap extends StatefulWidget {
  const AppMusicBootstrap({super.key});

  @override
  State<AppMusicBootstrap> createState() => _AppMusicBootstrapState();
}

class _AppMusicBootstrapState extends State<AppMusicBootstrap> {
  MusicAudioHandler? _handler;
  String? _startupWarning;

  @override
  void initState() {
    super.initState();
    unawaited(_initializeAudioService());
  }

  Future<void> _initializeAudioService() async {
    try {
      final handler = await AudioService.init<MusicAudioHandler>(
        builder: MusicAudioHandler.new,
        config: const AudioServiceConfig(
          androidNotificationChannelId: 'com.example.appmusic.audio',
          androidNotificationChannelName: 'Reprodução de música',
          androidNotificationChannelDescription:
              'Controles de reprodução para a música atual.',
          androidNotificationOngoing: true,
          androidStopForegroundOnPause: true,
          androidNotificationClickStartsActivity: true,
        ),
      ).timeout(const Duration(seconds: 15));
      if (!mounted) return;
      setState(() => _handler = handler);
      if (Platform.isAndroid) {
        unawaited(
          Permission.notification.request().onError((error, stackTrace) {
            debugPrint('Falha ao solicitar notificação: $error');
            return PermissionStatus.denied;
          }),
        );
      }
    } catch (error, stackTrace) {
      debugPrint('Falha ao iniciar o serviço de áudio: $error\n$stackTrace');
      if (!mounted) return;
      setState(() {
        _handler = MusicAudioHandler();
        _startupWarning =
            'O serviço de áudio em segundo plano não iniciou. '
            'A interface continua disponível; reinicie o app se necessário.';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final handler = _handler;
    if (handler != null) {
      return AppMusicApp(
        audioHandler: handler,
        startupWarning: _startupWarning,
      );
    }
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: MusicPlayTheme.white(),
      home: const MusicPlaySplashScreen(),
    );
  }
}
