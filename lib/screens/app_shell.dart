// SPDX-License-Identifier: GPL-3.0-only

import 'package:material_ui/material_ui.dart';

import '../data/open_source_licenses.dart';
import '../data/anilist_client.dart';
import '../data/settings_controller.dart';
import '../data/yoru_audio_handler.dart';
import '../models/app_settings.dart';
import '../models/yoru_theme_tokens.dart';
import '../widgets/miuix_components.dart';
import '../widgets/miuix_navigation_bar.dart';
import '../widgets/miuix_top_app_bar.dart';
import '../widgets/yoru_icons.dart';
import 'local_player_screen.dart';
import 'local_library_screen.dart';
import 'anilist_screens.dart';

class AppShell extends StatefulWidget {
  const AppShell({
    super.key,
    required this.settings,
    this.audioHandler,
    this.aniListClient,
  });

  final SettingsController settings;
  final YoruAudioHandler? audioHandler;
  final AniListClient? aniListClient;

  @override
  State<AppShell> createState() => _AppShellState();
}

class _AppShellState extends State<AppShell> {
  late int _selectedIndex;
  late final PageController _pageController;

  @override
  void initState() {
    super.initState();
    final List<YoruTabId> tabs = widget.settings.layout.visibleTabs;
    _selectedIndex = tabs.indexOf(widget.settings.layout.startTab);
    if (_selectedIndex < 0) _selectedIndex = 0;
    _pageController = PageController(initialPage: _selectedIndex);
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  void _selectTab(int index) {
    if (index == _selectedIndex) return;
    final int distance = (index - _selectedIndex).abs();
    final bool animate = YoruTheme.of(context).animationsEnabled;
    setState(() => _selectedIndex = index);
    if (!animate || distance > 1) {
      _pageController.jumpToPage(index);
      return;
    }
    _pageController.animateToPage(
      index,
      duration: const Duration(milliseconds: 300),
      curve: Curves.easeInOut,
    );
  }

  @override
  Widget build(BuildContext context) {
    final List<YoruTabId> tabs = widget.settings.layout.visibleTabs;
    if (_selectedIndex >= tabs.length) _selectedIndex = tabs.length - 1;
    final List<Widget> pages = tabs.map((YoruTabId tab) {
      return switch (tab) {
        YoruTabId.home => LocalPlayerHome(
          settings: widget.settings,
          audioHandler: widget.audioHandler,
          aniListClient: widget.aniListClient,
        ),
        YoruTabId.search => AniListSearchScreen(
          settings: widget.settings,
          client: widget.aniListClient,
        ),
        YoruTabId.library => LocalLibraryScreen(
          settings: widget.settings,
          audioHandler: widget.audioHandler,
          aniListClient: widget.aniListClient,
        ),
        YoruTabId.settings => SettingsScreen(
          settings: widget.settings,
          audioHandler: widget.audioHandler,
        ),
      };
    }).toList();

    final List<MiuixNavDestination> destinations = tabs.map((YoruTabId tab) {
      return MiuixNavDestination(
        label: tab.label,
        icon: switch (tab) {
          YoruTabId.home => YoruIconKind.home,
          YoruTabId.search => YoruIconKind.search,
          YoruTabId.library => YoruIconKind.library,
          YoruTabId.settings => YoruIconKind.settings,
        },
      );
    }).toList();

    return Scaffold(
      body: AnimatedBuilder(
        animation: InAppMiniPlayerController.instance,
        builder: (BuildContext context, _) => Stack(
          children: <Widget>[
            PageView(
              controller: _pageController,
              physics: const NeverScrollableScrollPhysics(),
              children: pages,
            ),
            if (InAppMiniPlayerController.instance.isVisible &&
                !InAppMiniPlayerController.instance.hostedOnSubpage)
              Positioned(
                left: 16,
                right: 16,
                bottom: 12,
                child: InAppMiniPlayerCard(
                  controller: InAppMiniPlayerController.instance,
                ),
              ),
          ],
        ),
      ),
      bottomNavigationBar: widget.settings.appearance.floatingBottomBar
          ? MiuixFloatingNavigationBar(
              items: destinations,
              selectedIndex: _selectedIndex,
              onSelected: _selectTab,
            )
          : MiuixDockedNavigationBar(
              items: destinations,
              selectedIndex: _selectedIndex,
              onSelected: _selectTab,
            ),
    );
  }
}

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key, required this.settings, this.audioHandler});

  final SettingsController settings;
  final YoruAudioHandler? audioHandler;

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  final TextEditingController _search = TextEditingController();
  String _query = '';

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final String query = _query.trim().toLowerCase();
    final List<_SettingEntry> entries = <_SettingEntry>[
      _SettingEntry(
        'Theme',
        'Appearance',
        'System, Light, Dark, Monet, AMOLED',
        _themeControl(context),
      ),
      _SettingEntry(
        'Animations',
        'Appearance',
        'Enable motion and transitions',
        _animationsControl(),
      ),
      _SettingEntry(
        'Corner roundness',
        'Appearance',
        'Card corner radius',
        _radiusControl(),
      ),
      _SettingEntry(
        'Floating navigation bar',
        'Layout',
        'Use the floating navigation pill',
        _floatingControl(),
      ),
      _SettingEntry(
        'Hardware decoding',
        'Player',
        'Use Android hardware video decoding when supported',
        Switch.adaptive(
          value: widget.settings.player.hardwareDecoding,
          onChanged: (bool value) => widget.settings.updatePlayer(
            (PlayerSettings p) => p.copyWith(hardwareDecoding: value),
          ),
        ),
      ),
      _SettingEntry(
        'Double-tap seek length',
        'Player',
        '${widget.settings.player.seekLengthSeconds} seconds',
        SizedBox(
          width: 120,
          child: Slider(
            min: 5,
            max: 60,
            divisions: 11,
            value: widget.settings.player.seekLengthSeconds.toDouble(),
            onChanged: (double value) => widget.settings.updatePlayer(
              (PlayerSettings p) =>
                  p.copyWith(seekLengthSeconds: value.round()),
            ),
          ),
        ),
      ),
      _SettingEntry(
        'Double-tap seek',
        'Player',
        'Seek ${widget.settings.player.seekLengthSeconds} seconds on double tap',
        Switch.adaptive(
          value: widget.settings.player.doubleTapSeekEnabled,
          onChanged: (v) => widget.settings.updatePlayer(
            (p) => p.copyWith(doubleTapSeekEnabled: v),
          ),
        ),
      ),
      _SettingEntry(
        'Brightness swipe',
        'Player',
        'Adjust screen brightness with a left-side vertical swipe',
        Switch.adaptive(
          value: widget.settings.player.brightnessSwipeEnabled,
          onChanged: (v) => widget.settings.updatePlayer(
            (p) => p.copyWith(brightnessSwipeEnabled: v),
          ),
        ),
      ),
      _SettingEntry(
        'Volume swipe',
        'Player',
        'Adjust system volume with a right-side vertical swipe',
        Switch.adaptive(
          value: widget.settings.player.volumeSwipeEnabled,
          onChanged: (v) => widget.settings.updatePlayer(
            (p) => p.copyWith(volumeSwipeEnabled: v),
          ),
        ),
      ),
      _SettingEntry(
        'Swipe to scrub',
        'Player',
        'Horizontal swipe seeks through the video',
        Switch.adaptive(
          value: widget.settings.player.scrubSwipeEnabled,
          onChanged: (v) => widget.settings.updatePlayer(
            (p) => p.copyWith(scrubSwipeEnabled: v),
          ),
        ),
      ),
      _SettingEntry(
        'Hold for faster playback',
        'Player',
        'Temporarily play at ${widget.settings.player.holdSpeed}x',
        Switch.adaptive(
          value: widget.settings.player.holdSpeedEnabled,
          onChanged: (v) => widget.settings.updatePlayer(
            (p) => p.copyWith(holdSpeedEnabled: v),
          ),
        ),
      ),
      _SettingEntry(
        'Pinch to zoom',
        'Player',
        'Zoom the picture using a two-finger pinch',
        Switch.adaptive(
          value: widget.settings.player.pinchZoomEnabled,
          onChanged: (v) => widget.settings.updatePlayer(
            (p) => p.copyWith(pinchZoomEnabled: v),
          ),
        ),
      ),
      _SettingEntry(
        'Gesture sensitivity',
        'Player',
        'Swipe distance multiplier',
        SizedBox(
          width: 120,
          child: Slider(
            min: .3,
            max: 2,
            divisions: 17,
            value: widget.settings.player.gestureSensitivity,
            onChanged: (v) => widget.settings.updatePlayer(
              (p) => p.copyWith(gestureSensitivity: v),
            ),
          ),
        ),
      ),
      _SettingEntry(
        'Skip intro length',
        'Player',
        '${widget.settings.player.skipIntroSeconds} seconds',
        SizedBox(
          width: 120,
          child: Slider(
            min: 30,
            max: 150,
            divisions: 12,
            value: widget.settings.player.skipIntroSeconds.toDouble(),
            onChanged: (double value) => widget.settings.updatePlayer(
              (PlayerSettings p) => p.copyWith(skipIntroSeconds: value.round()),
            ),
          ),
        ),
      ),
      _SettingEntry(
        'Autoplay next episode',
        'Player',
        'Play the next video in the same folder',
        Switch.adaptive(
          value: widget.settings.player.autoplayNext,
          onChanged: (bool value) => widget.settings.updatePlayer(
            (PlayerSettings p) => p.copyWith(autoplayNext: value),
          ),
        ),
      ),
      _SettingEntry(
        'Autoplay countdown',
        'Player',
        '${widget.settings.player.autoplayCountdownSeconds} seconds',
        SizedBox(
          width: 120,
          child: Slider(
            min: 1,
            max: 15,
            divisions: 14,
            value: widget.settings.player.autoplayCountdownSeconds.toDouble(),
            onChanged: (double value) => widget.settings.updatePlayer(
              (PlayerSettings p) =>
                  p.copyWith(autoplayCountdownSeconds: value.round()),
            ),
          ),
        ),
      ),
      _SettingEntry(
        'Watched threshold',
        'Player',
        '${widget.settings.player.watchedThresholdPercent}% watched',
        SizedBox(
          width: 120,
          child: Slider(
            min: 70,
            max: 99,
            divisions: 29,
            value: widget.settings.player.watchedThresholdPercent.toDouble(),
            onChanged: (double value) => widget.settings.updatePlayer(
              (PlayerSettings p) =>
                  p.copyWith(watchedThresholdPercent: value.round()),
            ),
          ),
        ),
      ),
      _SettingEntry(
        'Background audio',
        'Player',
        'Keep playback running when Yoru is minimized',
        Switch.adaptive(
          value: widget.settings.player.backgroundAudio,
          onChanged: (bool value) => widget.settings.updatePlayer(
            (PlayerSettings p) => p.copyWith(backgroundAudio: value),
          ),
        ),
      ),
      _SettingEntry(
        'System picture-in-picture',
        'Player',
        'Allow Android PiP when leaving the player',
        Switch.adaptive(
          value: widget.settings.player.systemPipEnabled,
          onChanged: (bool value) => widget.settings.updatePlayer(
            (PlayerSettings p) => p.copyWith(systemPipEnabled: value),
          ),
        ),
      ),
      _SettingEntry(
        'Local library folders and covers',
        'Library',
        'Add folder, rescan local videos, import covers and manage saved folder access',
        IconButton(
          tooltip: 'Manage local library',
          icon: const Icon(Icons.chevron_right),
          onPressed: () => Navigator.of(context).push<void>(
            MiuixSubpageRoute<void>(
              builder: (_) => LocalLibraryScreen(
                settings: widget.settings,
                audioHandler: widget.audioHandler,
                managementOnly: true,
              ),
            ),
          ),
        ),
      ),
      _SettingEntry(
        'About Yoru',
        'About',
        'Version, project credits, and licenses',
        _aboutControl(context),
      ),
      _SettingEntry(
        'Open source licenses',
        'About',
        'Third-party software notices',
        _licensesControl(context),
      ),
      _SettingEntry(
        'Reset settings',
        'Settings',
        'Restore all settings to their defaults',
        _resetControl(context),
      ),
    ];
    final List<_SettingEntry> visible = entries
        .where(
          (_SettingEntry e) =>
              query.isEmpty ||
              '${e.title} ${e.group} ${e.keywords}'.toLowerCase().contains(
                query,
              ),
        )
        .toList();

    return MiuixScaffold(
      title: 'Settings',
      pinned: true,
      bodyBuilder:
          (BuildContext context, ScrollController controller, double topInset) {
            return ListView(
              controller: controller,
              padding: EdgeInsets.only(top: topInset + 12, bottom: 32),
              children: <Widget>[
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  child: TextField(
                    controller: _search,
                    onChanged: (String value) => setState(() => _query = value),
                    decoration: InputDecoration(
                      hintText: 'Search settings',
                      prefixIcon: const Icon(Icons.search),
                      suffixIcon: _query.isEmpty
                          ? null
                          : IconButton(
                              tooltip: 'Clear search',
                              onPressed: () {
                                _search.clear();
                                setState(() => _query = '');
                              },
                              icon: const Icon(Icons.close),
                            ),
                      filled: true,
                      fillColor: YoruTheme.colorsOf(
                        context,
                      ).surfaceContainerHigh,
                      border: const OutlineInputBorder(
                        borderRadius: BorderRadius.all(Radius.circular(32)),
                        borderSide: BorderSide.none,
                      ),
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 10,
                      ),
                    ),
                  ),
                ),
                if (visible.isEmpty)
                  const Padding(
                    padding: EdgeInsets.all(28),
                    child: Text('No settings found.'),
                  )
                else
                  for (final _SettingEntry entry in visible) ...<Widget>[
                    MiuixSmallTitle(entry.group),
                    MiuixCard(
                      margin: EdgeInsets.zero,
                      insideMargin: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 6,
                      ),
                      child: MiuixBasicComponent(
                        title: entry.title,
                        summary: entry.summary,
                        endActions: entry.control,
                        insideMargin: EdgeInsets.zero,
                      ),
                    ),
                  ],
              ],
            );
          },
    );
  }

  Widget _themeControl(BuildContext context) => SizedBox(
    width: 176,
    child: DropdownButton<YoruThemeMode>(
      isExpanded: true,
      value: widget.settings.appearance.themeMode,
      underline: const SizedBox.shrink(),
      items: YoruThemeMode.values
          .map(
            (YoruThemeMode mode) => DropdownMenuItem(
              value: mode,
              child: Text(
                mode.label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          )
          .toList(),
      onChanged: (YoruThemeMode? mode) {
        if (mode != null) {
          widget.settings.updateAppearance((a) => a.copyWith(themeMode: mode));
        }
      },
    ),
  );

  Widget _animationsControl() => Switch.adaptive(
    value: widget.settings.appearance.animationsEnabled,
    onChanged: (bool value) => widget.settings.updateAppearance(
      (a) => a.copyWith(animationsEnabled: value),
    ),
  );

  Widget _radiusControl() => SizedBox(
    width: 120,
    child: Slider(
      min: 0,
      max: 24,
      divisions: 12,
      value: widget.settings.appearance.cornerRadius,
      onChanged: (double value) => widget.settings.updateAppearance(
        (a) => a.copyWith(cornerRadius: value),
      ),
    ),
  );

  Widget _floatingControl() => Switch.adaptive(
    value: widget.settings.appearance.floatingBottomBar,
    onChanged: (bool value) => widget.settings.updateAppearance(
      (a) => a.copyWith(floatingBottomBar: value),
    ),
  );

  Widget _aboutControl(BuildContext context) => IconButton(
    tooltip: 'About Yoru',
    icon: const Icon(Icons.chevron_right),
    onPressed: () => Navigator.of(
      context,
    ).push(MiuixSubpageRoute<void>(builder: (_) => const AboutScreen())),
  );

  Widget _licensesControl(BuildContext context) => IconButton(
    tooltip: 'Open source licenses',
    icon: const Icon(Icons.chevron_right),
    onPressed: () => Navigator.of(
      context,
    ).push(MiuixSubpageRoute<void>(builder: (_) => const LicensesScreen())),
  );

  Widget _resetControl(BuildContext context) => TextButton(
    onPressed: () async {
      await widget.settings.resetAll();
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Settings restored to defaults')),
        );
      }
    },
    child: const Text('Reset'),
  );
}

class _SettingEntry {
  const _SettingEntry(this.title, this.group, this.keywords, this.control);
  final String title;
  final String group;
  final String keywords;
  final Widget control;
  String get summary => keywords;
}

class AboutScreen extends StatelessWidget {
  const AboutScreen({super.key});

  @override
  Widget build(BuildContext context) => MiuixScaffold(
    title: 'About Yoru',
    pinned: true,
    bodyBuilder:
        (
          BuildContext context,
          ScrollController controller,
          double topInset,
        ) => ListView(
          controller: controller,
          padding: EdgeInsets.fromLTRB(12, topInset + 24, 12, 32),
          children: <Widget>[
            const SizedBox(height: 32),
            const CircleAvatar(
              radius: 52,
              child: Icon(Icons.play_arrow_rounded, size: 54),
            ),
            const SizedBox(height: 24),
            Text(
              'Yoru',
              textAlign: TextAlign.center,
              style: YoruTheme.textStylesOf(context).title2,
            ),
            const SizedBox(height: 8),
            const Text(
              'Local anime player and tracker',
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 28),
            MiuixCard(
              insideMargin: const EdgeInsets.all(16),
              child: const Text(
                'Yoru is built with Flutter and plays local media files. Anime discovery data is provided by AniList.',
              ),
            ),
            MiuixCard(
              insideMargin: const EdgeInsets.all(16),
              child: const Text(
                'UI design and motion credit: NoneBaiano, OpenRecorder. Licensed under GPL-3.0-only.',
              ),
            ),
          ],
        ),
  );
}

class LicensesScreen extends StatelessWidget {
  const LicensesScreen({super.key});

  @override
  Widget build(BuildContext context) => MiuixScaffold(
    title: 'Open source licenses',
    pinned: true,
    bodyBuilder:
        (BuildContext context, ScrollController controller, double topInset) =>
            ListView(
              controller: controller,
              padding: EdgeInsets.only(top: topInset + 12, bottom: 32),
              children: <Widget>[
                for (final OpenSourceCredit credit in kOpenSourceCredits)
                  MiuixCard(
                    margin: const EdgeInsets.only(
                      left: 12,
                      right: 12,
                      bottom: 10,
                    ),
                    insideMargin: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Text(
                          credit.name,
                          style: YoruTheme.textStylesOf(context).headline1,
                        ),
                        const SizedBox(height: 4),
                        Text(
                          credit.summary,
                          style: YoruTheme.textStylesOf(context).body2,
                        ),
                      ],
                    ),
                  ),
              ],
            ),
  );
}
