import 'dart:io';

import 'package:flex/about_page.dart';
import 'package:flex/settings/settings_category_page.dart';
import 'package:flex/audio/safe_audio_player.dart';
import 'package:flex/database/database.dart';
import 'package:flex/empty_state.dart';
import 'package:flex/flex_search_bar.dart';
import 'package:flex/l10n/l10n.dart';
import 'package:flex/platform_page_route.dart';
import 'package:flex/responsive.dart';
import 'package:flex/settings/tab_settings.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

class SettingsContent extends StatefulWidget {
  const SettingsContent({super.key, this.onBack});

  final VoidCallback? onBack;

  @override
  State<SettingsContent> createState() => _SettingsContentState();
}

class _SettingsContentState extends State<SettingsContent>
    with AutomaticKeepAliveClientMixin {
  final _searchCtrl = TextEditingController();
  final _focusNode = FocusNode();

  final _player = SafeAudioPlayer(enabled: !kIsWeb);

  @override
  bool get wantKeepAlive => true;

  @override
  Widget build(BuildContext context) {
    super.build(context);
    List<Widget> filtered = [];
    final settings = context.watch<Setting>();
    final desktop = isDesktopLayout(context);
    final colors = Theme.of(context).colorScheme;
    if (_searchCtrl.text.isNotEmpty) {
      filtered = settingsSearchResults(
        context,
        settings,
        _player,
        _searchCtrl.text,
      );
    }

    if (filtered.isEmpty)
      filtered = [
        SizedBox(
          height: 360,
          child: AppEmptyState(
            icon: Icons.search_off_rounded,
            title: context.l10n.noSettingsFound,
            message: context.l10n.nothingMatchesSearch(_searchCtrl.text.trim()),
            actionLabel: context.l10n.clearSearch,
            actionIcon: Icons.close_rounded,
            onAction: () {
              _searchCtrl.clear();
              setState(() {});
            },
          ),
        ),
      ];

    return Scaffold(
      resizeToAvoidBottomInset: false,
      appBar: AppBar(
        leading: widget.onBack == null
            ? null
            : BackButton(onPressed: widget.onBack),
        title: Text(context.l10n.navSettings),
        actions: [
          if (!kIsWeb && !Platform.isIOS && !Platform.isMacOS)
            IconButton(
              tooltip: context.l10n.aboutTitle,
              onPressed: () async {
                Navigator.of(
                  context,
                ).push(FlexPageRoute(builder: (context) => const AboutPage()));
              },
              icon: const Icon(Icons.info_outline_rounded),
            ),
        ],
      ),
      body: ResponsiveContent(
        maxWidth: 800,
        desktopPadding: EdgeInsets.zero,
        mobilePadding: EdgeInsets.zero,
        child: Column(
          children: <Widget>[
            GestureDetector(
              behavior: HitTestBehavior.translucent,
              onTap: _focusNode.requestFocus,
              child: Padding(
                padding: desktop
                    ? const EdgeInsets.fromLTRB(32, pagePadding, 32, 0)
                    : const EdgeInsets.fromLTRB(
                        pagePadding,
                        pagePadding,
                        pagePadding,
                        0,
                      ),
                child: SearchBarTheme(
                  data: SearchBarThemeData(
                    elevation: const WidgetStatePropertyAll(0),
                    backgroundColor: WidgetStatePropertyAll(
                      colors.surfaceContainerHigh,
                    ),
                  ),
                  child: FlexSearchBar(
                    hintText: context.l10n.searchHint,
                    controller: _searchCtrl,
                    focusNode: _focusNode,
                    onChanged: (_) => setState(() {}),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 8),
            Expanded(
              child: ResponsiveSettingsList(
                grouped: true,
                children: _searchCtrl.text.isNotEmpty
                    ? filtered
                    : [
                        SettingsSection(
                          children: [
                            for (final category in SettingsCategory.values)
                              _CategoryTile(
                                category: category,
                                onTap: () => _openCategory(
                                  category == SettingsCategory.tabs
                                      ? const TabSettings()
                                      : SettingsCategoryPage(category),
                                ),
                              ),
                          ],
                        ),
                      ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _openCategory(Widget page) {
    Navigator.of(context).push(FlexPageRoute(builder: (context) => page));
  }

  @override
  void dispose() {
    _focusNode.dispose();
    _searchCtrl.dispose();
    _player.dispose();
    super.dispose();
  }
}

class _CategoryTile extends StatelessWidget {
  const _CategoryTile({required this.category, required this.onTap});

  final SettingsCategory category;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final (icon, title, description) = category.presentation(context);
    return ListTile(
      leading: Container(
        width: 40,
        height: 40,
        decoration: BoxDecoration(
          color: colors.primaryContainer,
          shape: BoxShape.circle,
        ),
        child: Icon(icon, size: 22, color: colors.onPrimaryContainer),
      ),
      title: Text(title),
      subtitle: Text(description),
      trailing: Icon(
        Icons.chevron_right_rounded,
        color: colors.onSurfaceVariant,
      ),
      onTap: onTap,
    );
  }
}
