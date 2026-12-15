// SPDX-License-Identifier: GPL-3.0-only

import 'package:material_ui/material_ui.dart';

import '../data/open_source_licenses.dart';
import '../data/settings_controller.dart';
import '../models/app_settings.dart';
import '../models/yoru_theme_tokens.dart';
import '../widgets/miuix_components.dart';
import '../widgets/miuix_navigation_bar.dart';
import '../widgets/miuix_top_app_bar.dart';
import '../widgets/yoru_icons.dart';

class AppShell extends StatefulWidget {
  const AppShell({super.key, required this.settings});

  final SettingsController settings;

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
    if (animate) {
      _pageController.animateToPage(
        index,
        duration: Duration(
          milliseconds: 100 * (distance < 2 ? 2 : distance) + 100,
        ),
        curve: Curves.easeInOut,
      );
    } else {
      _pageController.jumpToPage(index);
    }
  }

  @override
  Widget build(BuildContext context) {
    final List<YoruTabId> tabs = widget.settings.layout.visibleTabs;
    if (_selectedIndex >= tabs.length) _selectedIndex = tabs.length - 1;
    final List<Widget> pages = tabs.map((YoruTabId tab) {
      return switch (tab) {
        YoruTabId.home => const _PlaceholderScreen(
          title: 'Yoru',
          subtitle: 'Your local anime library',
          icon: Icons.play_circle_outline,
          message: 'Your anime, ready when you are.',
        ),
        YoruTabId.search => const _PlaceholderScreen(
          title: 'Search',
          icon: Icons.search,
          message: 'Find anime by title, genre, season, or year.',
        ),
        YoruTabId.library => const _PlaceholderScreen(
          title: 'Library',
          icon: Icons.video_library_outlined,
          message: 'Your watching list and local episodes will appear here.',
        ),
        YoruTabId.settings => SettingsScreen(settings: widget.settings),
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
      body: PageView(
        controller: _pageController,
        physics: const NeverScrollableScrollPhysics(),
        children: pages,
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

class _PlaceholderScreen extends StatelessWidget {
  const _PlaceholderScreen({
    required this.title,
    required this.message,
    required this.icon,
    this.subtitle = '',
  });

  final String title;
  final String message;
  final IconData icon;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    return MiuixScaffold(
      title: title,
      subtitle: subtitle,
      pinned: false,
      bodyBuilder:
          (BuildContext context, ScrollController controller, double topInset) {
            final YoruColors colors = YoruTheme.colorsOf(context);
            return ListView(
              controller: controller,
              padding: EdgeInsets.fromLTRB(12, topInset + 24, 12, 32),
              children: <Widget>[
                const SizedBox(height: 70),
                Icon(icon, size: 46, color: colors.primary),
                const SizedBox(height: 18),
                Text(
                  message,
                  textAlign: TextAlign.center,
                  style: YoruTheme.textStylesOf(context).body1,
                ),
              ],
            );
          },
    );
  }
}

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key, required this.settings});

  final SettingsController settings;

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
