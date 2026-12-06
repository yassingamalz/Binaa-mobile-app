import 'package:benaa_design_system/benaa_design_system.dart';
import 'package:material_ui/material_ui.dart';

/// Large tappable card that opens an app module.
class ModuleTile extends StatelessWidget {
  const ModuleTile({
    super.key,
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
    this.large = false,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  /// Bigger icon, padding and text for medium and expanded windows.
  final bool large;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final iconBox = large
        ? BenaaSizes.childTouchTarget * 1.5
        : BenaaSizes.childTouchTarget;
    final padding = large ? BenaaSpacing.lg : BenaaSpacing.md;
    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: ConstrainedBox(
          constraints: const BoxConstraints(
            minHeight: BenaaSizes.childTouchTarget * 2,
          ),
          child: Padding(
            padding: EdgeInsets.all(padding),
            child: Row(
              children: [
                Container(
                  width: iconBox,
                  height: iconBox,
                  decoration: BoxDecoration(
                    color: colorScheme.primary,
                    borderRadius: BorderRadius.circular(BenaaRadius.md),
                  ),
                  child: Icon(
                    icon,
                    size: iconBox * 0.6,
                    color: colorScheme.onPrimary,
                  ),
                ),
                const SizedBox(width: BenaaSpacing.md),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        title,
                        style: large
                            ? textTheme.headlineMedium
                            : textTheme.headlineSmall,
                      ),
                      const SizedBox(height: BenaaSpacing.xxs),
                      Text(
                        subtitle,
                        style: large
                            ? textTheme.titleMedium
                            : textTheme.bodyLarge,
                      ),
                    ],
                  ),
                ),
                Icon(
                  Directionality.of(context) == TextDirection.rtl
                      ? Icons.chevron_left_rounded
                      : Icons.chevron_right_rounded,
                  color: colorScheme.secondary,
                  size: BenaaSpacing.xl,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
