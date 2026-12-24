import 'package:flex/l10n/l10n.dart';
import 'package:material_ui/material_ui.dart';
export 'package:flex/desktop_nav.dart';

/// Total height this floating dock occupies, including outer padding.
const double bottomNavHeight = 80;

/// Bottom inset that keeps scrollable content clear of the mobile FAB.
const double fabListPadding = bottomNavHeight + 80;

/// Variant 1: "Pill dock" — a compact centered pill where the selected tab
/// expands horizontally to reveal its label while unselected tabs collapse
/// to icon-only circles.
class BottomNav extends StatelessWidget {
  final List<String> tabs;
  final int currentIndex;
  final Function(int) onTap;
  final Function(BuildContext, String)? onLongPress;

  const BottomNav({
    super.key,
    required this.tabs,
    required this.currentIndex,
    required this.onTap,
    this.onLongPress,
  });

  @override
  Widget build(BuildContext context) {
    final color = Theme.of(context).colorScheme;

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 20),
      child: Center(
        child: Container(
          height: 60,
          padding: const EdgeInsets.all(6),
          decoration: BoxDecoration(
            color: color.surfaceContainerHigh,
            borderRadius: BorderRadius.circular(30),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.15),
                blurRadius: 16,
                offset: const Offset(0, 6),
              ),
            ],
          ),
          child: SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: tabs.asMap().entries.map((entry) {
                final index = entry.key;
                final tab = entry.value;
                final isSelected = index == currentIndex;
                final label = labelForTab(context, tab);

                return Semantics(
                  label: label,
                  button: true,
                  selected: isSelected,
                  child: Tooltip(
                    message: label,
                    child: GestureDetector(
                      key: Key(tab),
                      onTap: () => onTap(index),
                      onLongPress: onLongPress != null
                          ? () => onLongPress!(context, tab)
                          : null,
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 350),
                        curve: Curves.easeOutCubic,
                        height: 48,
                        padding: EdgeInsets.symmetric(
                          horizontal: isSelected ? 16 : 12,
                        ),
                        decoration: BoxDecoration(
                          color: isSelected
                              ? color.primary
                              : Colors.transparent,
                          borderRadius: BorderRadius.circular(24),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              iconForTab(tab),
                              color: isSelected
                                  ? color.onPrimary
                                  : color.onSurface,
                              size: 24,
                              semanticLabel: label,
                            ),
                            AnimatedSize(
                              duration: const Duration(milliseconds: 350),
                              curve: Curves.easeOutCubic,
                              child: isSelected
                                  ? Padding(
                                      padding: const EdgeInsets.only(left: 8),
                                      child: Text(
                                        label,
                                        maxLines: 1,
                                        style: Theme.of(context)
                                            .textTheme
                                            .labelLarge
                                            ?.copyWith(color: color.onPrimary),
                                      ),
                                    )
                                  : const SizedBox.shrink(),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                );
              }).toList(),
            ),
          ),
        ),
      ),
    );
  }

  static IconData iconForTab(String tab) {
    switch (tab) {
      case 'HistoryPage':
        return Icons.history_rounded;
      case 'PlansPage':
        return Icons.calendar_today_outlined;
      case 'GraphsPage':
        return Icons.insights_rounded;
      case 'TimerPage':
        return Icons.timer_rounded;
      case 'SettingsPage':
        return Icons.settings_rounded;
      default:
        return Icons.error_rounded;
    }
  }

  static String labelForTab(BuildContext context, String tab) {
    final l10n = context.l10n;
    switch (tab) {
      case 'HistoryPage':
        return l10n.navHistory;
      case 'PlansPage':
        return l10n.navPlans;
      case 'GraphsPage':
        return l10n.navGraphs;
      case 'TimerPage':
        return l10n.navTimer;
      case 'SettingsPage':
        return l10n.navSettings;
      default:
        return l10n.errorLabel;
    }
  }
}
