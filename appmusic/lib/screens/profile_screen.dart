import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../providers/app_controller.dart';
import '../theme/music_play_theme.dart';
import '../widgets/text_input_dialog.dart';
import 'favorites_screen.dart';
import 'help_support_screen.dart';
import 'history_screen.dart';
import 'library_screen.dart';
import 'playlists_screen.dart';
import 'settings_screen.dart';

class ProfileScreen extends StatelessWidget {
  const ProfileScreen({required this.controller, super.key});

  final AppController controller;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: controller,
    builder: (context, _) {
      final profile = controller.profile;
      return ListView(
        padding: const EdgeInsets.only(bottom: 32),
        children: [
          // Top Anime White-Violet Banner + Circular Avatar + Name/Handle + Premium badge
          SizedBox(
            height: 252,
            child: Stack(
              fit: StackFit.expand,
              children: [
                Positioned(
                  top: 0,
                  left: 0,
                  right: 0,
                  height: 196,
                  child: ShaderMask(
                    shaderCallback: (rect) => const LinearGradient(
                      colors: [
                        Colors.white,
                        Colors.white,
                        Colors.transparent,
                      ],
                      stops: [0.0, 0.62, 1.0],
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                    ).createShader(rect),
                    blendMode: BlendMode.dstIn,
                    child: Image.asset(
                      'assets/images/anime_light_bg.png',
                      fit: BoxFit.cover,
                      alignment: const Alignment(0, -0.22),
                      errorBuilder: (context, error, stackTrace) =>
                          const ColoredBox(color: MusicPlayColors.lavenderTint),
                    ),
                  ),
                ),
                Positioned(
                  top: 8,
                  right: 12,
                  child: IconButton(
                    tooltip: 'Configurações',
                    onPressed: () => _open(
                      context,
                      SettingsScreen(controller: controller, standalone: true),
                    ),
                    icon: const Icon(
                      Icons.settings_outlined,
                      color: MusicPlayColors.inkDeep,
                      size: 25,
                    ),
                  ),
                ),
                Positioned(
                  left: 20,
                  right: 20,
                  bottom: 6,
                  child: GestureDetector(
                    onTap: () => _editProfile(context),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Container(
                          width: 98,
                          height: 98,
                          padding: const EdgeInsets.all(3.5),
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            gradient: const LinearGradient(
                              colors: [
                                MusicPlayColors.orchidGlow,
                                MusicPlayColors.royalViolet,
                              ],
                            ),
                            boxShadow: [
                              BoxShadow(
                                color: MusicPlayColors.royalViolet.withValues(
                                  alpha: 0.30,
                                ),
                                blurRadius: 18,
                                offset: const Offset(0, 6),
                              ),
                            ],
                          ),
                          child: Container(
                            padding: const EdgeInsets.all(2),
                            decoration: const BoxDecoration(
                              color: Colors.white,
                              shape: BoxShape.circle,
                            ),
                            child: ClipOval(
                              child: Image.asset(
                                'assets/images/anime_light_bg.png',
                                fit: BoxFit.cover,
                                alignment: const Alignment(0, -0.15),
                                errorBuilder: (context, error, stackTrace) =>
                                    const ColoredBox(
                                      color: MusicPlayColors.lavenderTint,
                                      child: Icon(
                                        Icons.person_rounded,
                                        size: 44,
                                      ),
                                    ),
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 16),
                        Expanded(
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: MusicPlayColors.canvasWhite.withValues(
                                alpha: 0.78,
                              ),
                              borderRadius: BorderRadius.circular(14),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Row(
                                  children: [
                                    Flexible(
                                      child: Text(
                                        profile.name,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: const TextStyle(
                                          color: MusicPlayColors.inkDeep,
                                          fontSize: 21,
                                          fontWeight: FontWeight.w800,
                                          letterSpacing: -0.4,
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 6),
                                    const Icon(
                                      Icons.edit_outlined,
                                      size: 15,
                                      color: MusicPlayColors.inkMuted,
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  profile.handle,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    color: MusicPlayColors.inkMuted,
                                    fontSize: 13,
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                                const SizedBox(height: 8),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 11,
                                    vertical: 4,
                                  ),
                                  decoration: BoxDecoration(
                                    gradient: const LinearGradient(
                                      colors: [
                                        Color(0xFF9142FF),
                                        MusicPlayColors.royalViolet,
                                      ],
                                    ),
                                    borderRadius: BorderRadius.circular(999),
                                  ),
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      const Icon(
                                        Icons.workspace_premium_rounded,
                                        size: 14,
                                        color: Color(0xFFFFD166),
                                      ),
                                      const SizedBox(width: 5),
                                      Text(
                                        profile.badge,
                                        style: const TextStyle(
                                          fontSize: 11.5,
                                          fontWeight: FontWeight.w700,
                                          color: Colors.white,
                                        ),
                                      ),
                                    ],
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
              ],
            ),
          ),
          const SizedBox(height: 16),
          // 3 Separate White Stat Cards side-by-side (matching MusicPlay_ Interface branca)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 18),
            child: Row(
              children: [
                Expanded(
                  child: _StatCard(
                    icon: Icons.music_note_rounded,
                    value: '${controller.tracks.length}',
                    label: 'Músicas',
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _StatCard(
                    icon: Icons.playlist_play_rounded,
                    value: '${controller.catalog.playlists.length}',
                    label: 'Playlists',
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _StatCard(
                    icon: Icons.access_time_rounded,
                    value: controller.formattedListeningTime,
                    label: 'Ouvidas',
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 18),
          // 7-item White Menu Card
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 18),
            child: DecoratedBox(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(22),
                boxShadow: MusicPlayTheme.softCardShadow(opacity: 0.08),
              ),
              child: Material(
                color: MusicPlayColors.surfaceWhite,
                clipBehavior: Clip.antiAlias,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(22),
                  side: const BorderSide(color: MusicPlayColors.lavenderBorder),
                ),
                child: Column(
                  children: [
                    _ProfileMenuTile(
                      icon: Icons.album_rounded,
                      label: 'Minha Biblioteca',
                      onTap: () => _open(
                        context,
                        LibraryScreen(controller: controller, standalone: true),
                      ),
                    ),
                    const _MenuDivider(),
                    _ProfileMenuTile(
                      icon: Icons.queue_music_rounded,
                      label: 'Playlists',
                      onTap: () => _open(
                        context,
                        PlaylistsScreen(
                          controller: controller,
                          standalone: true,
                        ),
                      ),
                    ),
                    const _MenuDivider(),
                    _ProfileMenuTile(
                      icon: Icons.favorite_rounded,
                      label: 'Favoritos',
                      onTap: () => _open(
                        context,
                        FavoritesScreen(controller: controller),
                      ),
                    ),
                    const _MenuDivider(),
                    _ProfileMenuTile(
                      icon: Icons.access_time_filled_rounded,
                      label: 'Histórico',
                      onTap: () => _open(
                        context,
                        HistoryScreen(controller: controller),
                      ),
                    ),
                    const _MenuDivider(),
                    _ProfileMenuTile(
                      icon: Icons.settings_rounded,
                      label: 'Configurações',
                      onTap: () => _open(
                        context,
                        SettingsScreen(
                          controller: controller,
                          standalone: true,
                        ),
                      ),
                    ),
                    const _MenuDivider(),
                    _ProfileMenuTile(
                      icon: Icons.help_rounded,
                      label: 'Ajuda e Suporte',
                      onTap: () => _open(
                        context,
                        HelpSupportScreen(controller: controller),
                      ),
                    ),
                    const _MenuDivider(),
                    _ProfileMenuTile(
                      icon: Icons.logout_rounded,
                      label: 'Sair',
                      onTap: () => _confirmExit(context),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      );
    },
  );

  void _open(BuildContext context, Widget screen) {
    Navigator.of(
      context,
    ).push(MaterialPageRoute<void>(builder: (_) => screen));
  }

  Future<void> _editProfile(BuildContext context) async {
    final updated = await showProfileEditDialog(
      context,
      currentName: controller.profile.name,
      currentHandle: controller.profile.handle,
    );
    if (updated != null) {
      await controller.updateProfile(
        name: updated.name,
        handle: updated.handle,
      );
    }
  }

  Future<void> _confirmExit(BuildContext context) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Sair do MusicPlay?'),
        content: const Text(
          'A reprodução atual será pausada e o aplicativo será fechado.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Sair'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    await controller.audioHandler.stop();
    await SystemNavigator.pop();
  }
}

class _StatCard extends StatelessWidget {
  const _StatCard({
    required this.icon,
    required this.value,
    required this.label,
  });

  final IconData icon;
  final String value;
  final String label;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 8),
    decoration: BoxDecoration(
      color: MusicPlayColors.surfaceWhite,
      borderRadius: BorderRadius.circular(18),
      border: Border.all(color: MusicPlayColors.lavenderBorder),
      boxShadow: MusicPlayTheme.softCardShadow(opacity: 0.06),
    ),
    child: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 21, color: MusicPlayColors.royalViolet),
        const SizedBox(height: 6),
        Text(
          value,
          style: const TextStyle(
            fontSize: 17,
            fontWeight: FontWeight.w800,
            color: MusicPlayColors.inkDeep,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          label,
          style: const TextStyle(
            fontSize: 12,
            color: MusicPlayColors.inkMuted,
            fontWeight: FontWeight.w500,
          ),
        ),
      ],
    ),
  );
}

class _ProfileMenuTile extends StatelessWidget {
  const _ProfileMenuTile({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => ListTile(
    onTap: onTap,
    contentPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 2),
    leading: Container(
      width: 34,
      height: 34,
      decoration: BoxDecoration(
        color: MusicPlayColors.lavenderTint,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Icon(icon, color: MusicPlayColors.royalViolet, size: 19),
    ),
    title: Text(
      label,
      style: const TextStyle(
        color: MusicPlayColors.inkDeep,
        fontWeight: FontWeight.w600,
        fontSize: 15,
      ),
    ),
    trailing: const Icon(
      Icons.chevron_right_rounded,
      color: MusicPlayColors.inkMuted,
    ),
  );
}

class _MenuDivider extends StatelessWidget {
  const _MenuDivider();

  @override
  Widget build(BuildContext context) => const Divider(
    height: 1,
    indent: 64,
    endIndent: 16,
    color: Color(0xFFF1ECFA),
  );
}
