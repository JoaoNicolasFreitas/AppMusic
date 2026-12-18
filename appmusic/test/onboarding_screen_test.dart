import 'package:appmusic/screens/onboarding_screen.dart';
import 'package:appmusic/screens/splash_screen.dart';
import 'package:appmusic/theme/music_play_theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('MusicPlaySplashScreen displays brand, tagline, and Carregando...', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: MusicPlayTheme.white(),
        home: const MusicPlaySplashScreen(),
      ),
    );

    expect(find.textContaining('MusicPlay', findRichText: true), findsOneWidget);
    expect(find.text('Sua música, do seu jeito!'), findsOneWidget);
    expect(find.text('Carregando...'), findsOneWidget);
  });

  testWidgets('OnboardingScreen advances 1/3 -> 2/3 -> 3/3 and triggers onFinish', (
    tester,
  ) async {
    var finished = false;
    await tester.pumpWidget(
      MaterialApp(
        theme: MusicPlayTheme.white(),
        home: OnboardingScreen(onFinish: () => finished = true),
      ),
    );

    expect(find.text('1 / 3'), findsOneWidget);
    expect(find.textContaining('Música sem', findRichText: true), findsOneWidget);
    expect(find.text('Próximo'), findsOneWidget);

    await tester.tap(find.text('Próximo'));
    await tester.pumpAndSettle();

    expect(find.text('2 / 3'), findsOneWidget);
    expect(find.textContaining('Descubra', findRichText: true), findsOneWidget);

    await tester.tap(find.text('Próximo'));
    await tester.pumpAndSettle();

    expect(find.text('3 / 3'), findsOneWidget);
    expect(find.textContaining('Crie sua', findRichText: true), findsOneWidget);
    expect(find.text('Começar'), findsOneWidget);

    await tester.tap(find.text('Começar'));
    await tester.pumpAndSettle();

    expect(finished, isTrue);
  });
}
