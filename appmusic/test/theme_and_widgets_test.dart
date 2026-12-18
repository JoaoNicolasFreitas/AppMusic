import 'package:appmusic/theme/music_play_theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('MusicPlayTheme.white provides single crisp white and royal violet theme', () {
    final theme = MusicPlayTheme.white();
    expect(theme.brightness, Brightness.light);
    expect(theme.scaffoldBackgroundColor, MusicPlayColors.canvasWhite);
    expect(theme.colorScheme.primary, MusicPlayColors.royalViolet);
  });

  testWidgets('MusicPlayAppBackground renders anime_light_bg backdrop and child', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: MusicPlayTheme.white(),
        home: const MusicPlayAppBackground(
          child: Text('Conteúdo Branco'),
        ),
      ),
    );

    expect(find.text('Conteúdo Branco'), findsOneWidget);
    expect(find.byType(Image), findsWidgets);
  });

  testWidgets('MusicPlayBrand renders deep ink Music + violet Play', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: MusicPlayTheme.white(),
        home: const Scaffold(
          body: MusicPlayBrand(fontSize: 28, showWaveIcon: true),
        ),
      ),
    );

    expect(find.textContaining('MusicPlay', findRichText: true), findsOneWidget);
    expect(find.byIcon(Icons.graphic_eq_rounded), findsOneWidget);
  });

  testWidgets('NeonPillButton invokes callback and renders trailing icon', (
    tester,
  ) async {
    var tapped = false;
    await tester.pumpWidget(
      MaterialApp(
        theme: MusicPlayTheme.white(),
        home: Scaffold(
          body: NeonPillButton(
            label: 'Ouvir agora',
            trailingIcon: Icons.play_arrow_rounded,
            expanded: true,
            onPressed: () => tapped = true,
          ),
        ),
      ),
    );

    expect(find.text('Ouvir agora'), findsOneWidget);
    expect(find.byIcon(Icons.play_arrow_rounded), findsOneWidget);
    await tester.tap(find.text('Ouvir agora'));
    expect(tapped, isTrue);
  });

  testWidgets('SectionHeader renders title and Ver mais action', (
    tester,
  ) async {
    var actionTapped = false;
    await tester.pumpWidget(
      MaterialApp(
        theme: MusicPlayTheme.white(),
        home: Scaffold(
          body: SectionHeader(
            title: 'Playlists em destaque',
            actionLabel: 'Ver mais',
            onAction: () => actionTapped = true,
          ),
        ),
      ),
    );

    expect(find.text('Playlists em destaque'), findsOneWidget);
    expect(find.text('Ver mais'), findsOneWidget);
    await tester.tap(find.text('Ver mais'));
    expect(actionTapped, isTrue);
  });
}
