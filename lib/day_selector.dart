import 'package:flex/constants.dart';
import 'package:flex/l10n/l10n.dart';
import 'package:material_ui/material_ui.dart';

class DaySelector extends StatelessWidget {
  final List<bool> daySwitches;
  final ValueChanged<int> onToggle;

  const DaySelector({
    super.key,
    required this.daySwitches,
    required this.onToggle,
  });

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return Row(
      children: List.generate(weekdays.length, (index) {
        final isSelected = daySwitches[index];
        final dayLabel = localizedWeekday(
          context.l10n,
          weekdays[index],
          abbreviated: true,
        );

        return Expanded(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 2),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              curve: Curves.easeOutCubic,
              height: 48,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: isSelected
                      ? colorScheme.primary.withAlpha(
                          (colorScheme.primary.a * 0.7 * 255.0).round() & 0xff,
                        )
                      : colorScheme.outline.withAlpha(
                          (colorScheme.outline.a * 0.3 * 255.0).round() & 0xff,
                        ),
                  width: isSelected ? 2 : 1,
                ),
              ),
              child: Material(
                color: Colors.transparent,
                child: InkWell(
                  borderRadius: BorderRadius.circular(12),
                  onTap: () => onToggle(index),
                  child: Center(
                    child: AnimatedDefaultTextStyle(
                      duration: const Duration(milliseconds: 200),
                      style: TextStyle(
                        color: colorScheme.onSurface,
                        fontSize: 14,
                        fontWeight: isSelected
                            ? FontWeight.w600
                            : FontWeight.w500,
                      ),
                      child: Text(dayLabel),
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
      }),
    );
  }
}
