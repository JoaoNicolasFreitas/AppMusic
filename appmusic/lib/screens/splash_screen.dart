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
    backgroundColor: MusicPlayColors.canvasWhite,
    body: MusicPlayAppBackground(
      imageOpacity: 0.14,
      child: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            final artSize = (constraints.maxWidth * 0.76).clamp(210.0, 320.0);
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
                      SizedBox(
                        width: artSize,
                        height: artSize,
                        child: Stack(
                          alignment: Alignment.center,
                          children: [
                            Container(
                              width: artSize * 0.88,
                              height: artSize * 0.88,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                boxShadow: [
                                  BoxShadow(
                                    color: MusicPlayColors.royalViolet
                                        .withValues(alpha: 0.22),
                                    blurRadius: 48,
                                    spreadRadius: 4,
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
                                stops: [0.0, 0.76, 1.0],
                              ).createShader(rect),
                              blendMode: BlendMode.dstIn,
                              child: Image.asset(
                                'assets/images/anime_light_bg.png',
                                width: artSize,
                                height: artSize,
                                fit: BoxFit.cover,
                                alignment: const Alignment(0, -0.15),
                                errorBuilder: (context, error, stackTrace) =>
                                    const Icon(
                                      Icons.headphones_rounded,
                                      size: 120,
                                      color: MusicPlayColors.royalViolet,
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
                              color: MusicPlayColors.inkMuted,
                              fontSize: 15,
                              fontWeight: FontWeight.w600,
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
                                color: MusicPlayColors.royalViolet,
                                backgroundColor: MusicPlayColors.lavenderTint,
                              ),
                            ),
                            const SizedBox(height: 14),
                            Text(
                              statusText,
                              style: const TextStyle(
                                color: MusicPlayColors.royalViolet,
                                fontSize: 13.5,
                                fontWeight: FontWeight.w700,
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
    ),
  );
}
