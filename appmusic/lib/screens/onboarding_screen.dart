import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../theme/music_play_theme.dart';

class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({required this.onFinish, super.key});

  final VoidCallback onFinish;

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  final PageController _pageController = PageController();
  int _currentPage = 0;

  static const List<_OnboardingSlideData> _slides = [
    _OnboardingSlideData(
      titleTop: 'Música sem',
      titleAccent: 'limites',
      subtitle:
          'Ouça suas músicas favoritas\nem qualquer lugar, a qualquer hora.',
      kind: _IllustrationKind.headphones,
    ),
    _OnboardingSlideData(
      titleTop: 'Descubra',
      titleAccent: 'novas músicas',
      subtitle:
          'Explore playlists personalizadas\ne encontre o som que combina com você.',
      kind: _IllustrationKind.phonePlayer,
    ),
    _OnboardingSlideData(
      titleTop: 'Crie sua',
      titleAccent: 'experiência',
      subtitle:
          'Salve suas playlists, siga seus\nartistas favoritos e aproveite ainda mais.',
      kind: _IllustrationKind.crownEqualizer,
    ),
  ];

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  void _next() {
    if (_currentPage < _slides.length - 1) {
      _pageController.nextPage(
        duration: const Duration(milliseconds: 280),
        curve: Curves.easeOutCubic,
      );
      return;
    }
    widget.onFinish();
  }

  @override
  Widget build(BuildContext context) {
    final isLast = _currentPage == _slides.length - 1;
    return Scaffold(
      backgroundColor: MusicPlayColors.voidBlack,
      body: Stack(
        fit: StackFit.expand,
        children: [
          Positioned(
            top: 70,
            left: -40,
            right: -40,
            child: Container(
              height: 320,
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
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(24, 14, 24, 0),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      Text(
                        '${_currentPage + 1} / ${_slides.length}',
                        style: const TextStyle(
                          color: MusicPlayColors.textPrimary,
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                ),
                Expanded(
                  child: PageView.builder(
                    controller: _pageController,
                    itemCount: _slides.length,
                    onPageChanged: (index) =>
                        setState(() => _currentPage = index),
                    itemBuilder: (context, index) =>
                        _OnboardingSlide(data: _slides[index]),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(28, 8, 28, 30),
                  child: Column(
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          for (var i = 0; i < _slides.length; i++)
                            AnimatedContainer(
                              duration: const Duration(milliseconds: 220),
                              margin: const EdgeInsets.symmetric(horizontal: 5),
                              width: i == _currentPage ? 11 : 9,
                              height: i == _currentPage ? 11 : 9,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color: i == _currentPage
                                    ? MusicPlayColors.electricViolet
                                    : const Color(0xFF39324B),
                                boxShadow: i == _currentPage
                                    ? [
                                        BoxShadow(
                                          color: MusicPlayColors.neonPurple
                                              .withValues(alpha: 0.7),
                                          blurRadius: 10,
                                        ),
                                      ]
                                    : null,
                              ),
                            ),
                        ],
                      ),
                      const SizedBox(height: 26),
                      NeonPillButton(
                        label: isLast ? 'Começar' : 'Próximo',
                        trailingIcon: Icons.arrow_forward_rounded,
                        expanded: true,
                        onPressed: _next,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

enum _IllustrationKind { headphones, phonePlayer, crownEqualizer }

class _OnboardingSlideData {
  const _OnboardingSlideData({
    required this.titleTop,
    required this.titleAccent,
    required this.subtitle,
    required this.kind,
  });

  final String titleTop;
  final String titleAccent;
  final String subtitle;
  final _IllustrationKind kind;
}

class _OnboardingSlide extends StatelessWidget {
  const _OnboardingSlide({required this.data});

  final _OnboardingSlideData data;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final illustrationSize = (constraints.maxHeight * 0.44).clamp(
        120.0,
        270.0,
      );
      return SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 8),
        child: ConstrainedBox(
          constraints: BoxConstraints(
            minHeight: (constraints.maxHeight - 16).clamp(0.0, double.infinity),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              SizedBox(
                height: illustrationSize,
                width: illustrationSize,
                child: FittedBox(
                  child: SizedBox(
                    height: 270,
                    width: 270,
                    child: switch (data.kind) {
                      _IllustrationKind.headphones =>
                        const _HeadphonesNeonIllustration(),
                      _IllustrationKind.phonePlayer =>
                        const _PhonePlayerNeonIllustration(),
                      _IllustrationKind.crownEqualizer =>
                        const _CrownEqualizerNeonIllustration(),
                    },
                  ),
                ),
              ),
              const SizedBox(height: 20),
              Text.rich(
                TextSpan(
                  children: [
                    TextSpan(
                      text: '${data.titleTop}\n',
                      style: const TextStyle(
                        color: MusicPlayColors.textPrimary,
                        fontSize: 30,
                        fontWeight: FontWeight.w800,
                        height: 1.14,
                        letterSpacing: -0.6,
                      ),
                    ),
                    TextSpan(
                      text: data.titleAccent,
                      style: const TextStyle(
                        color: MusicPlayColors.electricViolet,
                        fontSize: 30,
                        fontWeight: FontWeight.w800,
                        height: 1.14,
                        letterSpacing: -0.6,
                      ),
                    ),
                  ],
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 14),
              Text(
                data.subtitle,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: Color(0xFFC9C2DA),
                  fontSize: 14.5,
                  height: 1.45,
                ),
              ),
            ],
          ),
        ),
      );
    },
  );
}

class _HeadphonesNeonIllustration extends StatelessWidget {
  const _HeadphonesNeonIllustration();

  @override
  Widget build(BuildContext context) => Stack(
    alignment: Alignment.center,
    children: [
      CustomPaint(
        size: const Size(260, 260),
        painter: _NeonOrbitPainter(),
      ),
      const Positioned(
        top: 32,
        left: 28,
        child: _FloatingNote(size: 32),
      ),
      const Positioned(
        bottom: 36,
        left: 34,
        child: _FloatingNote(size: 24),
      ),
      const Positioned(
        top: 38,
        right: 34,
        child: _FloatingNote(size: 22),
      ),
      Container(
        width: 148,
        height: 148,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          gradient: RadialGradient(
            colors: [
              MusicPlayColors.neonPurple.withValues(alpha: 0.42),
              MusicPlayColors.surfaceDark.withValues(alpha: 0.2),
            ],
          ),
          border: Border.all(
            color: MusicPlayColors.electricViolet.withValues(alpha: 0.55),
            width: 2,
          ),
          boxShadow: [
            BoxShadow(
              color: MusicPlayColors.neonPurple.withValues(alpha: 0.5),
              blurRadius: 34,
            ),
          ],
        ),
        child: const Icon(
          Icons.headphones_rounded,
          size: 86,
          color: MusicPlayColors.textPrimary,
        ),
      ),
    ],
  );
}

class _PhonePlayerNeonIllustration extends StatelessWidget {
  const _PhonePlayerNeonIllustration();

  @override
  Widget build(BuildContext context) => Stack(
    alignment: Alignment.center,
    children: [
      // Background equalizer bars behind phone
      Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          for (final h in const [36.0, 62.0, 90.0, 48.0, 110.0, 70.0, 116.0, 56.0, 84.0, 40.0])
            Container(
              width: 5,
              height: h,
              margin: const EdgeInsets.symmetric(horizontal: 5),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(99),
                gradient: LinearGradient(
                  colors: [
                    MusicPlayColors.electricViolet.withValues(alpha: 0.75),
                    MusicPlayColors.neonPurple.withValues(alpha: 0.2),
                  ],
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                ),
              ),
            ),
        ],
      ),
      const Positioned(top: 18, left: 20, child: _FloatingNote(size: 26)),
      const Positioned(bottom: 24, right: 20, child: _FloatingNote(size: 24)),
      Transform.rotate(
        angle: -0.14,
        child: Container(
          width: 158,
          height: 224,
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: const Color(0xFF0E091A),
            borderRadius: BorderRadius.circular(28),
            border: Border.all(
              color: MusicPlayColors.electricViolet,
              width: 2.2,
            ),
            boxShadow: [
              BoxShadow(
                color: MusicPlayColors.neonPurple.withValues(alpha: 0.52),
                blurRadius: 32,
                offset: const Offset(0, 10),
              ),
            ],
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(
                Icons.music_note_rounded,
                size: 72,
                color: MusicPlayColors.electricViolet,
              ),
              const SizedBox(height: 18),
              ClipRRect(
                borderRadius: BorderRadius.circular(4),
                child: LinearProgressIndicator(
                  value: 0.55,
                  minHeight: 4,
                  color: MusicPlayColors.electricViolet,
                  backgroundColor: MusicPlayColors.surfaceElevated,
                ),
              ),
              const SizedBox(height: 18),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Icon(
                    Icons.shuffle_rounded,
                    size: 14,
                    color: MusicPlayColors.textMuted,
                  ),
                  const Icon(
                    Icons.skip_previous_rounded,
                    size: 20,
                    color: Colors.white,
                  ),
                  Container(
                    width: 34,
                    height: 34,
                    decoration: const BoxDecoration(
                      color: MusicPlayColors.neonPurple,
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.pause_rounded,
                      size: 18,
                      color: Colors.white,
                    ),
                  ),
                  const Icon(
                    Icons.skip_next_rounded,
                    size: 20,
                    color: Colors.white,
                  ),
                  const Icon(
                    Icons.repeat_rounded,
                    size: 14,
                    color: MusicPlayColors.textMuted,
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    ],
  );
}

class _CrownEqualizerNeonIllustration extends StatelessWidget {
  const _CrownEqualizerNeonIllustration();

  static const _bars = [
    26.0,
    46.0,
    64.0,
    40.0,
    84.0,
    60.0,
    98.0,
    56.0,
    82.0,
    44.0,
    66.0,
    42.0,
    24.0,
  ];

  @override
  Widget build(BuildContext context) => Stack(
    alignment: Alignment.center,
    children: [
      const Positioned(top: 34, right: 24, child: _FloatingNote(size: 24)),
      const Positioned(top: 76, left: 22, child: _FloatingNote(size: 22)),
      Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          CustomPaint(
            size: const Size(122, 86),
            painter: _NeonCrownPainter(),
          ),
          const SizedBox(height: 22),
          SizedBox(
            height: 102,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                for (final height in _bars)
                  Container(
                    width: 8,
                    height: height,
                    margin: const EdgeInsets.symmetric(horizontal: 3.5),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(6),
                      gradient: const LinearGradient(
                        colors: [
                          MusicPlayColors.electricViolet,
                          MusicPlayColors.neonPurple,
                          Color(0xFF3A1078),
                        ],
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: MusicPlayColors.neonPurple.withValues(
                            alpha: 0.45,
                          ),
                          blurRadius: 10,
                        ),
                      ],
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    ],
  );
}

class _FloatingNote extends StatelessWidget {
  const _FloatingNote({required this.size});

  final double size;

  @override
  Widget build(BuildContext context) => Icon(
    Icons.music_note_rounded,
    size: size,
    color: MusicPlayColors.electricViolet.withValues(alpha: 0.85),
    shadows: [
      Shadow(
        color: MusicPlayColors.neonPurple.withValues(alpha: 0.8),
        blurRadius: 16,
      ),
    ],
  );
}

class _NeonOrbitPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2 + 18);
    canvas.save();
    canvas.translate(center.dx, center.dy);
    canvas.rotate(-math.pi / 9);

    final glowPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 10
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 10)
      ..color = MusicPlayColors.neonPurple.withValues(alpha: 0.65);

    final corePaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3.2
      ..color = MusicPlayColors.electricViolet;

    final rect = Rect.fromCenter(
      center: Offset.zero,
      width: size.width * 0.92,
      height: size.height * 0.36,
    );
    canvas.drawOval(rect, glowPaint);
    canvas.drawOval(rect, corePaint);
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _NeonCrownPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final path = Path()
      ..moveTo(w * 0.14, h * 0.84)
      ..lineTo(w * 0.06, h * 0.26)
      ..lineTo(w * 0.33, h * 0.54)
      ..lineTo(w * 0.50, h * 0.14)
      ..lineTo(w * 0.67, h * 0.54)
      ..lineTo(w * 0.94, h * 0.26)
      ..lineTo(w * 0.86, h * 0.84)
      ..close();

    final glow = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 9
      ..strokeJoin = StrokeJoin.round
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 10)
      ..color = MusicPlayColors.neonPurple.withValues(alpha: 0.8);

    final stroke = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3.6
      ..strokeJoin = StrokeJoin.round
      ..color = const Color(0xFFD59BFF);

    canvas.drawPath(path, glow);
    canvas.drawPath(path, stroke);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
