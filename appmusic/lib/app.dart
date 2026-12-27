import 'dart:async';

import 'package:flutter/material.dart';

import 'providers/app_controller.dart';
import 'screens/download_screen.dart';
import 'screens/home_screen.dart';
import 'screens/onboarding_screen.dart';
import 'screens/profile_screen.dart';
import 'screens/search_screen.dart';
import 'screens/splash_screen.dart';
import 'services/music_audio_handler.dart';
import 'theme/music_play_theme.dart';
import 'widgets/mini_player.dart';

class AppMusicApp extends StatefulWidget {
  const AppMusicApp({
    required this.audioHandler,
    this.startupWarning,
    super.key,
  });

  final MusicAudioHandler audioHandler;
  final String? startupWarning;

  @override
  State<AppMusicApp> createState() => _AppMusicAppState();
}

class _AppMusicAppState extends State<AppMusicApp> {
  late final AppController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AppController(audioHandler: widget.audioHandler);
    if (widget.startupWarning != null) {
      _controller.reportError(widget.startupWarning!);
    }
    unawaited(_controller.initialize());
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) =>
      MusicPlayShellApp(controller: _controller);
}

class MusicPlayShellApp extends StatefulWidget {
  const MusicPlayShellApp({required this.controller, super.key});

  final AppController controller;

  @override
  State<MusicPlayShellApp> createState() => _MusicPlayShellAppState();
}

class _MusicPlayShellAppState extends State<MusicPlayShellApp> {
  final GlobalKey<ScaffoldMessengerState> _messengerKey =
      GlobalKey<ScaffoldMessengerState>();
  String? _lastShownError;

  @override
  void initState() {
    super.initState();
    widget.controller.addListener(_onControllerNotification);
  }

  @override
  void didUpdateWidget(covariant MusicPlayShellApp oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.controller != widget.controller) {
      oldWidget.controller.removeListener(_onControllerNotification);
      widget.controller.addListener(_onControllerNotification);
    }
  }

  @override
  void dispose() {
    widget.controller.removeListener(_onControllerNotification);
    super.dispose();
  }

  void _onControllerNotification() {
    final err = widget.controller.errorMessage;
    if (err == null) {
      _lastShownError = null;
      return;
    }
    if (err != _lastShownError) {
      _lastShownError = err;
      _messengerKey.currentState?.showSnackBar(
        SnackBar(content: Text(err)),
      );
    }
  }

  @override
  Widget build(BuildContext context) => MaterialApp(
    title: 'MusicPlay',
    scaffoldMessengerKey: _messengerKey,
    debugShowCheckedModeBanner: false,
    theme: MusicPlayTheme.white(),
    home: ListenableBuilder(
      listenable: widget.controller,
      builder: (context, _) {
        if (!widget.controller.isInitialized) {
          return const MusicPlaySplashScreen();
        }
        if (!widget.controller.onboardingCompleted) {
          return OnboardingScreen(
            onFinish: widget.controller.completeOnboarding,
          );
        }
        return _HomeShell(controller: widget.controller);
      },
    ),
  );
}

class _HomeShell extends StatefulWidget {
  const _HomeShell({required this.controller});

  final AppController controller;

  @override
  State<_HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<_HomeShell> {
  int _tabIndex = 0;

  void _selectTab(int index) {
    if (index >= 0 && index < 4) {
      setState(() => _tabIndex = index);
    }
  }

  @override
  Widget build(BuildContext context) {
    final pages = [
      HomeScreen(
        controller: widget.controller,
        onNavigateTab: _selectTab,
      ),
      SearchScreen(controller: widget.controller),
      DownloadScreen(controller: widget.controller),
      ProfileScreen(controller: widget.controller),
    ];

    return Scaffold(
      backgroundColor: MusicPlayColors.canvasWhite,
      body: MusicPlayAppBackground(
        imageOpacity: 0.08,
        child: SafeArea(
          bottom: false,
          child: Column(
            children: [
              if (widget.controller.errorMessage != null)
                MaterialBanner(
                  backgroundColor: MusicPlayColors.lavenderTint,
                  content: Text(
                    widget.controller.errorMessage!,
                    style: const TextStyle(color: MusicPlayColors.inkDeep),
                  ),
                  leading: const Icon(
                    Icons.error_outline_rounded,
                    color: MusicPlayColors.royalViolet,
                  ),
                  actions: [
                    TextButton(
                      onPressed: widget.controller.clearError,
                      child: const Text('Fechar'),
                    ),
                  ],
                ),
              Expanded(
                child: IndexedStack(index: _tabIndex, children: pages),
              ),
            ],
          ),
        ),
      ),
      bottomNavigationBar: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          MiniPlayer(controller: widget.controller, safeArea: false),
          _MusicPlayBottomBar(
            selectedIndex: _tabIndex,
            onSelected: _selectTab,
          ),
        ],
      ),
    );
  }
}

class _MusicPlayBottomBar extends StatelessWidget {
  const _MusicPlayBottomBar({
    required this.selectedIndex,
    required this.onSelected,
  });

  final int selectedIndex;
  final ValueChanged<int> onSelected;

  static const _items = [
    (Icons.home_outlined, Icons.home_rounded, 'Início'),
    (Icons.search_rounded, Icons.search_rounded, 'Busca'),
    (Icons.download_outlined, Icons.download_rounded, 'Download'),
    (Icons.person_outline_rounded, Icons.person_rounded, 'Perfil'),
  ];

  @override
  Widget build(BuildContext context) => Container(
    decoration: BoxDecoration(
      color: MusicPlayColors.surfaceWhite,
      borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
      border: const Border(
        top: BorderSide(color: MusicPlayColors.lavenderBorder),
      ),
      boxShadow: [
        BoxShadow(
          color: MusicPlayColors.royalViolet.withValues(alpha: 0.08),
          blurRadius: 20,
          offset: const Offset(0, -4),
        ),
      ],
    ),
    child: SafeArea(
      top: false,
      child: SizedBox(
        height: 64,
        child: Row(
          children: [
            for (var i = 0; i < _items.length; i++)
              Expanded(
                child: InkWell(
                  borderRadius: BorderRadius.circular(18),
                  onTap: () => onSelected(i),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        selectedIndex == i ? _items[i].$2 : _items[i].$1,
                        size: 24,
                        color: selectedIndex == i
                            ? MusicPlayColors.royalViolet
                            : MusicPlayColors.inkDeep,
                      ),
                      const SizedBox(height: 4),
                      Text(
                        _items[i].$3,
                        style: TextStyle(
                          fontSize: 11.5,
                          fontWeight: selectedIndex == i
                              ? FontWeight.w700
                              : FontWeight.w500,
                          color: selectedIndex == i
                              ? MusicPlayColors.royalViolet
                              : MusicPlayColors.inkDeep,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
          ],
        ),
      ),
    ),
  );
}
