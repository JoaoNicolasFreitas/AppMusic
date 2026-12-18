import 'package:flutter/material.dart';

import '../theme/music_play_theme.dart';

class MusicPlaySplashScreen extends StatelessWidget {
  const MusicPlaySplashScreen({
    this.statusText = 'Carregando...',
    super.key,
  });

  final String statusText;

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: MusicPlayColors.voidBlack,
    body: Stack(
      fit: StackFit.expand,
      children: [
        // Deep diagonal purple neon ambient glow
        Positioned(
          top: -80,
          left: -60,
          right: -60,
          child: Container(
            height: 420,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: RadialGradient(
                colors: [
                  MusicPlayColors.neonPurple.withValues(alpha: 0.34),
                  MusicPlayColors.voidBlack.withValues(alpha: 0.0),
                ],
              ),
            ),
          ),
        ),
        SafeArea(
          child: LayoutBuilder(
            builder: (context, constraints) {
              final artSize = (constraints.maxWidth * 0.78).clamp(220.0, 340.0);
              return SingleChildScrollView(
                physics: const NeverScrollableScrollPhysics(),
                child: ConstrainedBox(
                  constraints: BoxConstraints(minHeight: constraints.maxHeight),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 28,
                      vertical: 20,
                    ),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const SizedBox(height: 8),
                        // Hero Anime Neon Portrait
                        SizedBox(
                          width: artSize,
                          height: artSize,
                          child: Stack(
                            alignment: Alignment.center,
                            children: [
                              Container(
                                width: artSize * 0.9,
                                height: artSize * 0.9,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  boxShadow: [
                                    BoxShadow(
                                      color: MusicPlayColors.neonPurple
                                          .withValues(alpha: 0.48),
                                      blurRadius: 56,
                                      spreadRadius: 6,
                                    ),
                                  ],
                                ),
                              ),
                              ShaderMask(
                                shaderCallback: (rect) => const RadialGradient(
                                  radius: 0.56,
                                  colors: [
                                    Colors.white,
                                    Colors.white,
                                    Colors.transparent,
                                  ],
                                  stops: [0.0, 0.74, 1.0],
                                ).createShader(rect),
                                blendMode: BlendMode.dstIn,
                                child: Image.asset(
                                  'assets/images/anime_hero.png',
                                  width: artSize,
                                  height: artSize,
                                  fit: BoxFit.cover,
                                  errorBuilder: (context, error, stackTrace) =>
                                      const Icon(
                                        Icons.headphones_rounded,
                                        size: 120,
                                        color: MusicPlayColors.electricViolet,
                                      ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const MusicPlayBrand(
                              fontSize: 34,
                              showWaveIcon: true,
                              centered: true,
                            ),
                            const SizedBox(height: 10),
                            const Text(
                              'Sua música, do seu jeito!',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                color: Color(0xFFD9D3E8),
                                fontSize: 15,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ],
                        ),
                        Padding(
                          padding: const EdgeInsets.only(bottom: 16, top: 20),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              SizedBox(
                                width: 34,
                                height: 34,
                                child: CircularProgressIndicator(
                                  strokeWidth: 3,
                                  color: MusicPlayColors.electricViolet,
                                  backgroundColor: MusicPlayColors.neonPurple
                                      .withValues(alpha: 0.16),
                                ),
                              ),
                              const SizedBox(height: 14),
                              Text(
                                statusText,
                                style: const TextStyle(
                                  color: MusicPlayColors.electricViolet,
                                  fontSize: 13.5,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              );
            },
          ),
        ),
      ],
    ),
  );
}
