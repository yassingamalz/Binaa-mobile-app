import 'dart:async';

import 'package:binaa_design_system/binaa_design_system.dart';
import 'package:binaa_l10n/binaa_l10n.dart';
import 'package:material_ui/material_ui.dart';

import '../scope.dart';

/// Counted up when a conversation was read or written, so the menu asks for
/// the number of unread messages again.
final ValueNotifier<int> contactChanged = ValueNotifier(0);

/// Menu icon of W12 with the number of unread messages from families
/// (BK-030). Counts again on every page change.
class ContactIcon extends StatefulWidget {
  const ContactIcon({super.key, required this.icon});

  final IconData icon;

  @override
  State<ContactIcon> createState() => _ContactIconState();
}

class _ContactIconState extends State<ContactIcon> {
  int _unread = 0;

  @override
  void initState() {
    super.initState();
    contactChanged.addListener(_count);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    unawaited(_count());
  }

  @override
  void didUpdateWidget(ContactIcon old) {
    super.didUpdateWidget(old);
    unawaited(_count());
  }

  @override
  void dispose() {
    contactChanged.removeListener(_count);
    super.dispose();
  }

  Future<void> _count() async {
    var unread = 0;
    try {
      unread = await DashboardScope.of(context).backend.commUnread();
    } on Object {
      // The count is a convenience; the page itself shows errors.
    }
    if (mounted && unread != _unread) setState(() => _unread = unread);
  }

  @override
  Widget build(BuildContext context) => Badge(
    isLabelVisible: _unread > 0,
    backgroundColor: BinaaTokens.of(context).primary,
    label: Text(
      '$_unread',
      semanticsLabel: AppLocalizations.of(context).commStaffUnread(_unread),
    ),
    child: Icon(widget.icon),
  );
}
