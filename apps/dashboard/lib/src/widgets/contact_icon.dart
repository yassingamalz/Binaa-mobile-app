import 'dart:async';

import 'package:binaa_design_system/binaa_design_system.dart';
import 'package:binaa_l10n/binaa_l10n.dart';
import 'package:material_ui/material_ui.dart';

import '../scope.dart';

/// Counted up when a conversation was read or written, so the menu counts
/// again.
final ValueNotifier<int> contactChanged = ValueNotifier(0);

/// Menu icon of W12 (BK-030). For specialists the number of unread messages
/// of their families, for admins the number of families of the center that
/// wait for an answer (BK-144). Counts again on every page change.
class ContactIcon extends StatefulWidget {
  const ContactIcon({super.key, required this.icon});

  final IconData icon;

  @override
  State<ContactIcon> createState() => _ContactIconState();
}

class _ContactIconState extends State<ContactIcon> {
  int _count = 0;

  bool get _isAdmin =>
      DashboardScope.of(context).session.user?.isAdmin ?? false;

  @override
  void initState() {
    super.initState();
    contactChanged.addListener(_read);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    unawaited(_read());
  }

  @override
  void didUpdateWidget(ContactIcon old) {
    super.didUpdateWidget(old);
    unawaited(_read());
  }

  @override
  void dispose() {
    contactChanged.removeListener(_read);
    super.dispose();
  }

  Future<void> _read() async {
    var count = 0;
    try {
      final backend = DashboardScope.of(context).backend;
      count = await (_isAdmin ? backend.commWaiting() : backend.commUnread());
    } on Object {
      // The count is a convenience; the page itself shows errors.
    }
    if (mounted && count != _count) setState(() => _count = count);
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return Badge(
      isLabelVisible: _count > 0,
      backgroundColor: BinaaTokens.of(context).primary,
      label: Text(
        '$_count',
        semanticsLabel: _isAdmin
            ? l.commStaffNeedAnswerCount(_count)
            : l.commStaffUnread(_count),
      ),
      child: Icon(widget.icon),
    );
  }
}
