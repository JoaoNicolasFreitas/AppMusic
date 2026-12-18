import 'package:appmusic/theme/music_play_theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('MusicPlayTheme.dark uses deep void black and neon purple palette', () {
    final theme = MusicPlayTheme.dark();
    expect(theme.brightness, Brightness.dark);
    expect(theme.scaffoldBackgroundColor, MusicPlayColors.voidBlack);
    expect(theme.colorScheme.primary, MusicPlayColors.neonPurple);
  });

  testWidgets('MusicPlayBrand renders two-tone MusicPlay text and wave icon', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: MusicPlayTheme.dark(),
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
        theme: MusicPlayTheme.dark(),
        home: Scaffold(
          body: NeonPillButton(
            label: 'Próximo',
            trailingIcon: Icons.arrow_forward_rounded,
            expanded: true,
            onPressed: () => tapped = true,
          ),
        ),
      ),
    );

    expect(find.text('Próximo'), findsOneWidget);
    expect(find.byIcon(Icons.arrow_forward_rounded), findsOneWidget);
    await tester.tap(find.text('Próximo'));
    expect(tapped, isTrue);
  });

  testWidgets('SectionHeader renders title and Ver mais action', (
    tester,
  ) async {
    var actionTapped = false;
    await tester.pumpWidget(
      MaterialApp(
        theme: MusicPlayTheme.dark(),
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
