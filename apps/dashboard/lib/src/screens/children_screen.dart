import 'package:binaa_design_system/binaa_design_system.dart';
import 'package:binaa_l10n/binaa_l10n.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../backend/backend.dart';
import '../backend/models.dart';
import '../router.dart';
import '../scope.dart';
import '../widgets/common.dart';
import '../widgets/labels.dart';

/// W02 – children (BK-048, FR-CP-03): only the children assigned to the
/// signed-in specialist; an unassigned child cannot be found here. Each
/// card shows the home figures of W01 (BK-073, FR-MON-01): this week's
/// home activities and the last sync.
class ChildrenScreen extends StatefulWidget {
  const ChildrenScreen({super.key});

  @override
  State<ChildrenScreen> createState() => _ChildrenScreenState();
}

class _ChildrenScreenState extends State<ChildrenScreen> {
  Future<List<ChildSummary>>? _children;
  Map<String, ChildMonitor> _monitor = const {};
  final _search = TextEditingController();

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_children == null) {
      _children = DashboardScope.of(context).backend.listAssignedChildren();
      _loadMonitor();
    }
  }

  Future<void> _loadMonitor() async {
    try {
      final home = await DashboardScope.of(context).backend.specialistHome();
      if (mounted) {
        setState(
          () => _monitor = {for (final c in home.children) c.childId: c},
        );
      }
    } on Object {
      // The figures are optional on W02; W01 shows the error.
    }
  }

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  void _reload() => setState(() {
    _children = DashboardScope.of(context).backend.listAssignedChildren();
  });

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        PageHeader(
          title: l.dashChildrenTitle,
          subtitle: l.dashChildrenSubtitle,
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(
            BinaaSpacing.lg,
            0,
            BinaaSpacing.lg,
            BinaaSpacing.md,
          ),
          child: Align(
            alignment: AlignmentDirectional.centerStart,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: TextField(
                key: const Key('childrenSearch'),
                controller: _search,
                onChanged: (_) => setState(() {}),
                decoration: InputDecoration(
                  hintText: l.dashSearchHint,
                  prefixIcon: const Icon(Icons.search),
                  isDense: true,
                ),
              ),
            ),
          ),
        ),
        Expanded(
          child: Loader<List<ChildSummary>>(
            future: _children,
            onRetry: _reload,
            builder: (context, all) {
              if (all.isEmpty) {
                return EmptyState(
                  icon: Icons.child_care_outlined,
                  message: l.dashChildrenEmpty,
                );
              }
              final q = _search.text.trim();
              final children = [
                for (final c in all)
                  if (q.isEmpty || c.displayName.contains(q)) c,
              ];
              if (children.isEmpty) {
                return EmptyState(
                  icon: Icons.search_off,
                  message: l.dashNoMatch,
                );
              }
              return LayoutBuilder(
                builder: (context, constraints) {
                  final columns = (constraints.maxWidth / 320).floor().clamp(
                    1,
                    4,
                  );
                  return GridView.count(
                    padding: const EdgeInsets.fromLTRB(
                      BinaaSpacing.lg,
                      0,
                      BinaaSpacing.lg,
                      BinaaSpacing.lg,
                    ),
                    crossAxisCount: columns,
                    mainAxisSpacing: BinaaSpacing.md,
                    crossAxisSpacing: BinaaSpacing.md,
                    childAspectRatio: 2.6,
                    children: [
                      for (final c in children)
                        _ChildCard(child: c, monitor: _monitor[c.id]),
                    ],
                  );
                },
              );
            },
          ),
        ),
      ],
    );
  }
}

class _ChildCard extends StatelessWidget {
  const _ChildCard({required this.child, this.monitor});

  final ChildSummary child;
  final ChildMonitor? monitor;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final tokens = BinaaTokens.of(context);
    final theme = Theme.of(context);
    final born = child.birthYear == null
        ? l.dashNotSet
        : child.birthMonth == null
        ? '${child.birthYear}'
        : '${child.birthMonth}/${child.birthYear}';
    return Material(
      color: tokens.surfaceCard,
      shape: RoundedRectangleBorder(
        borderRadius: const BorderRadius.all(Radius.circular(BinaaRadius.md)),
        side: BorderSide(color: tokens.outline),
      ),
      child: InkWell(
        key: Key('child_${child.id}'),
        borderRadius: const BorderRadius.all(Radius.circular(BinaaRadius.md)),
        onTap: () => context.go(DashRoutes.child(child.id)),
        child: Padding(
          padding: const EdgeInsets.all(BinaaSpacing.md),
          child: Row(
            children: [
              InitialsAvatar(child.displayName, radius: 24),
              const SizedBox(width: BinaaSpacing.md),
              Expanded(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      child.displayName,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.titleMedium?.copyWith(
                        color: tokens.ink,
                        fontWeight: BinaaFonts.bold,
                      ),
                    ),
                    Text(
                      '${l.dashBirthLabel}: $born · ${localeLabel(l, child.contentLocale)}',
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: tokens.inkMuted,
                      ),
                    ),
                    if (monitor case final m?)
                      Text(
                        '${l.dashColThisWeek}: ${weekProgress(l, m.homeDoneThisWeek, m.homePlannedThisWeek)}\n${l.dashLastSyncLabel}: ${m.lastSyncAt == null ? l.dashNever : formatDayShort(context, m.lastSyncAt!, DashboardScope.of(context).now())}',
                        key: Key('childFigures_${child.id}'),
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: tokens.inkMuted,
                        ),
                      ),
                  ],
                ),
              ),
              Icon(
                Directionality.of(context) == TextDirection.rtl
                    ? Icons.chevron_left
                    : Icons.chevron_right,
                color: tokens.outlineStrong,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
