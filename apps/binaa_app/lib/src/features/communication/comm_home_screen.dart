/// P06 – Contact with the center / التواصل مع المركز (BK-030, D81): four
/// tiles with what is new. Adults only; nothing of it is in the child area.
library;

import 'package:binaa_l10n/binaa_l10n.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../data/local_results.dart' show clockProvider;
import '../common/adult_widgets.dart';
import '../parent/parent_widgets.dart';
import 'comm_models.dart';
import 'comm_widgets.dart';

class CommHomeScreen extends ConsumerWidget {
  const CommHomeScreen({
    super.key,
    required this.onBack,
    required this.onOpenAnnouncements,
    required this.onOpenMessages,
    required this.onOpenAppointments,
    required this.onOpenDocuments,
  });

  final VoidCallback onBack;
  final VoidCallback onOpenAnnouncements;
  final VoidCallback onOpenMessages;
  final VoidCallback onOpenAppointments;
  final VoidCallback onOpenDocuments;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    Widget tile(
      String key,
      IconData icon,
      String title,
      String hint,
      int count,
      VoidCallback onTap,
    ) => ParentNavTile(
      key: Key(key),
      icon: icon,
      title: title,
      hint: hint,
      highlighted: count > 0,
      onTap: onTap,
    );
    return CommPage(
      key: const Key('commHomeScreen'),
      title: l10n.parentCommunicationTile,
      subtitle: (child) => l10n.commHomeAbout(child.displayName),
      picture: AdultPicture.family,
      onBack: onBack,
      builder: (context, child, CommOverview o) {
        final waiting = o.waitingAppointments(ref.watch(clockProvider)());
        return (
          first: [
            tile(
              'commAnnouncementsTile',
              Icons.campaign_outlined,
              l10n.commAnnouncements,
              l10n.commUnread(o.unreadAnnouncements),
              o.unreadAnnouncements,
              onOpenAnnouncements,
            ),
            tile(
              'commMessagesTile',
              Icons.forum_outlined,
              l10n.commMessages,
              l10n.commUnread(o.unreadMessages),
              o.unreadMessages,
              onOpenMessages,
            ),
          ],
          second: [
            tile(
              'commAppointmentsTile',
              Icons.event_outlined,
              l10n.commAppointments,
              l10n.commWaiting(waiting),
              waiting,
              onOpenAppointments,
            ),
            tile(
              'commDocumentsTile',
              Icons.folder_open_outlined,
              l10n.commDocuments,
              l10n.commUnread(o.openDocuments),
              o.openDocuments,
              onOpenDocuments,
            ),
          ],
        );
      },
    );
  }
}
