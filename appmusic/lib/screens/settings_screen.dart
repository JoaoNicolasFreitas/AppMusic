import 'package:flutter/material.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../providers/app_controller.dart';
import '../theme/music_play_theme.dart';
import '../widgets/artwork_tile.dart';
import '../widgets/mini_player.dart';
import '../widgets/text_input_dialog.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({
    required this.controller,
    this.standalone = false,
    super.key,
  });

  final AppController controller;
  final bool standalone;

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  String? _serverUrl;

  @override
  void initState() {
    super.initState();
    _loadServerUrl();
  }

  Future<void> _loadServerUrl() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      if (!mounted) return;
      setState(() {
        _serverUrl = prefs.getString('python_converter_url');
      });
    } catch (_) {}
  }

  Future<void> _editServerUrl() async {
    final result = await showTextInputDialog(
      context,
      title: 'Servidor Python (yt-dlp)',
      label: 'URL do Servidor',
      hintText: 'Ex: http://192.168.1.100:5000',
      helperText:
          'Opcional: caso execute o Conversor Python no PC, informe o endereço exibido na tela do conversor:',
      initialValue: _serverUrl ?? '',
      allowEmpty: true,
      keyboardType: TextInputType.url,
    );

    if (result != null) {
      final prefs = await SharedPreferences.getInstance();
      if (result.isEmpty) {
        await prefs.remove('python_converter_url');
        if (mounted) setState(() => _serverUrl = null);
      } else {
        await prefs.setString('python_converter_url', result);
        if (mounted) setState(() => _serverUrl = result);
      }
    }
  }

  Future<void> _editProfile() async {
    final updated = await showProfileEditDialog(
      context,
      currentName: widget.controller.profile.name,
      currentHandle: widget.controller.profile.handle,
    );
    if (updated != null) {
      await widget.controller.updateProfile(
        name: updated.name,
        handle: updated.handle,
      );
    }
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: widget.controller,
    builder: (context, _) {
      final controller = widget.controller;
      final list = ListView(
        padding: const EdgeInsets.fromLTRB(18, 14, 18, 30),
        children: [
          const SectionHeader(title: 'Conta e aparência'),
          Card(
            child: ListTile(
              leading: const Icon(
                Icons.person_outline_rounded,
                color: MusicPlayColors.royalViolet,
              ),
              title: const Text('Editar perfil'),
              subtitle: Text(
                '${controller.profile.name} · ${controller.profile.handle}',
              ),
              trailing: const Icon(Icons.chevron_right_rounded),
              onTap: _editProfile,
            ),
          ),
          const Card(
            child: ListTile(
              leading: Icon(
                Icons.wb_sunny_outlined,
                color: MusicPlayColors.royalViolet,
              ),
              title: Text('Visual MusicPlay Branco & Violeta'),
              subtitle: Text('Tema branco limpo com arte Anime Neon ativo'),
            ),
          ),
          Card(
            child: ListTile(
              leading: const Icon(
                Icons.auto_awesome_rounded,
                color: MusicPlayColors.royalViolet,
              ),
              title: const Text('Rever apresentação inicial'),
              subtitle: const Text(
                'Exibir novamente as 3 telas de boas-vindas',
              ),
              trailing: const Icon(Icons.chevron_right_rounded),
              onTap: () async {
                await controller.reopenOnboarding();
                if (widget.standalone && context.mounted) {
                  Navigator.of(context).popUntil((route) => route.isFirst);
                }
              },
            ),
          ),
          const SizedBox(height: 20),
          const SectionHeader(title: 'Biblioteca e downloads'),
          Card(
            child: ListTile(
              leading: const Icon(
                Icons.library_add_check_outlined,
                color: MusicPlayColors.royalViolet,
              ),
              title: const Text('Atualizar biblioteca'),
              subtitle: const Text('Escanear músicas salvas neste dispositivo'),
              trailing: controller.isLoading
                  ? const SizedBox.square(
                      dimension: 20,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.chevron_right_rounded),
              onTap: controller.isLoading ? null : controller.refreshLibrary,
            ),
          ),
          Card(
            child: ListTile(
              leading: const Icon(
                Icons.album_outlined,
                color: MusicPlayColors.royalViolet,
              ),
              title: const Text('Recarregar capas das músicas'),
              subtitle: const Text(
                'Limpar cache em memória e atualizar imagens do CD',
              ),
              trailing: const Icon(Icons.refresh_rounded),
              onTap: () async {
                ArtworkTile.clearCache();
                await controller.refreshLibrary();
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('Capas das músicas recarregadas.'),
                    ),
                  );
                }
              },
            ),
          ),
          Card(
            child: ListTile(
              leading: const Icon(
                Icons.wifi_tethering_rounded,
                color: MusicPlayColors.royalViolet,
              ),
              title: const Text('Servidor Python (yt-dlp)'),
              subtitle: Text(
                _serverUrl != null && _serverUrl!.isNotEmpty
                    ? 'Conectado em: $_serverUrl'
                    : 'Opcional · Conectar ao conversor no PC (porta 5000)',
              ),
              trailing: const Icon(Icons.chevron_right_rounded),
              onTap: _editServerUrl,
            ),
          ),
          if (controller.permissionDenied)
            Card(
              child: ListTile(
                leading: const Icon(
                  Icons.folder_open_rounded,
                  color: MusicPlayColors.royalViolet,
                ),
                title: const Text('Permissão de áudio'),
                subtitle: const Text(
                  'Ajuste o acesso nas configurações do Android',
                ),
                onTap: openAppSettings,
              ),
            ),
          const SizedBox(height: 20),
          const SectionHeader(title: 'Sobre'),
          Card(
            child: ListTile(
              leading: const Icon(
                Icons.graphic_eq_rounded,
                color: MusicPlayColors.royalViolet,
              ),
              title: const Text('MusicPlay · AppMusic v0.2'),
              subtitle: Text(
                'Player offline & downloader · ${controller.tracks.length} músicas locais',
              ),
            ),
          ),
        ],
      );

      if (!widget.standalone) return list;
      return Scaffold(
        backgroundColor: MusicPlayColors.canvasWhite,
        appBar: AppBar(title: const Text('Configurações')),
        body: MusicPlayAppBackground(imageOpacity: 0.08, child: list),
        bottomNavigationBar: MiniPlayer(controller: widget.controller),
      );
    },
  );
}
