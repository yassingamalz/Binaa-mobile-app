/// P06 announcements of the center (BK-030), newest first. Opening the
/// page marks them as read.
library;

import 'package:binaa_core_models/binaa_core_models.dart' show commText;
import 'package:binaa_l10n/binaa_l10n.dart';
import 'package:material_ui/material_ui.dart';

import '../common/adult_widgets.dart';
import '../parent/parent_widgets.dart' show formatDate;
import 'comm_models.dart';
import 'comm_widgets.dart';

class CommAnnouncementsScreen extends StatelessWidget {
  const CommAnnouncementsScreen({super.key, required this.onBack});

  final VoidCallback onBack;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final code = Localizations.localeOf(context).languageCode;
    return CommPage(
      key: const Key('commAnnouncementsScreen'),
      title: l10n.commAnnouncements,
      onBack: onBack,
      readKind: CommReadKind.announcement,
      unreadIds: (o) => [
        for (final a in o.announcements)
          if (!a.read) a.id,
      ],
      builder: (context, child, o) => (
        first: [
          if (o.announcements.isEmpty)
            AdultMessage(l10n.commAnnouncementsEmpty)
          else
            for (final a in o.announcements)
              AdultCard(
                key: Key('commAnnouncement_${a.id}'),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (!a.read)
                      CommLine(
                        icon: Icons.circle_notifications_rounded,
                        text: l10n.commNew,
                        strong: true,
                      ),
                    CommCardTitle(commText(a.title, code)),
                    CommMeta(formatDate(a.publishedAt.toLocal())),
                    CommBody(commText(a.body, code)),
                  ],
                ),
              ),
        ],
        second: const [],
      ),
    );
  }
}
