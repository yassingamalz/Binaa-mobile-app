/// P06 documents and forms (BK-030): files the center shared, opened with
/// a link that works for a minute, and the forms to fill in.
library;

import 'package:binaa_core_models/binaa_core_models.dart' show commText;
import 'package:binaa_l10n/binaa_l10n.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../common/adult_widgets.dart';
import '../parent/parent_widgets.dart';
import 'comm_models.dart';
import 'comm_providers.dart';
import 'comm_repository.dart';
import 'comm_widgets.dart';

/// "PDF file · 1.2 MB"; Western digits.
String fileLabel(AppLocalizations l10n, String mimeType, int bytes) {
  final size = bytes < 1000000
      ? l10n.commSizeKb('${(bytes / 1000).ceil()}')
      : l10n.commSizeMb((bytes / 1000000).toStringAsFixed(1));
  final type = mimeType == 'application/pdf'
      ? l10n.commFilePdf
      : l10n.commFileImage;
  // Isolated, so "PDF" and the number keep their places in Arabic.
  return '\u2068$type\u2069 · \u2068$size\u2069';
}

class CommDocumentsScreen extends ConsumerWidget {
  const CommDocumentsScreen({
    super.key,
    required this.onBack,
    required this.onOpenForm,
  });

  final VoidCallback onBack;

  /// Opens the form with this id.
  final ValueChanged<String> onOpenForm;

  Future<void> _open(
    BuildContext context,
    WidgetRef ref,
    String childRef,
    CommDocument d,
  ) async {
    final l10n = AppLocalizations.of(context);
    final messenger = ScaffoldMessenger.maybeOf(context);
    final container = ProviderScope.containerOf(context, listen: false);
    final repository = container.read(commRepositoryProvider);
    void show(String text) => messenger
      ?..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(text)));
    try {
      final link = await repository.documentLink(d);
      if (link == null) {
        show(l10n.commFileDemo);
      } else if (!await container.read(commFileOpenerProvider)(link)) {
        return show(l10n.commFileError);
      }
      if (!d.read) {
        await repository.markRead(childRef, CommReadKind.document, [d.id]);
        container.invalidate(commOverviewProvider(childRef));
      }
    } on CommException catch (e) {
      show(
        e.failure == CommFailure.offline
            ? l10n.commErrorOpenOffline
            : l10n.commFileError,
      );
    } on Exception {
      show(l10n.commFileError);
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final code = Localizations.localeOf(context).languageCode;
    return CommPage(
      key: const Key('commDocumentsScreen'),
      title: l10n.commDocuments,
      onBack: onBack,
      builder: (context, child, o) => (
        first: [
          ParentSectionTitle(l10n.commDocumentsTitle),
          if (o.documents.isEmpty) AdultMessage(l10n.commDocumentsEmpty),
          for (final d in o.documents)
            AdultCard(
              key: Key('commDocument_${d.id}'),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (!d.read)
                    CommLine(
                      icon: Icons.circle_notifications_rounded,
                      text: l10n.commNew,
                      strong: true,
                    ),
                  CommCardTitle(commText(d.title, code)),
                  CommMeta(fileLabel(l10n, d.mimeType, d.sizeBytes)),
                  CommMeta(formatDate(d.sharedAt.toLocal())),
                  AdultLink(
                    key: Key('commOpen_${d.id}'),
                    label: l10n.commOpenFile,
                    onPressed: () => _open(context, ref, child.childRef, d),
                  ),
                ],
              ),
            ),
        ],
        second: [
          ParentSectionTitle(l10n.commFormsTitle),
          if (o.forms.isEmpty) AdultMessage(l10n.commFormsEmpty),
          for (final f in o.forms)
            ParentNavTile(
              key: Key('commForm_${f.id}'),
              icon: f.isOpen ? Icons.edit_note_rounded : Icons.task_alt_rounded,
              title: commText(f.title, code),
              hint: f.isOpen
                  ? l10n.commFormOpen
                  : l10n.commFormSent(formatDate(f.submittedAt!.toLocal())),
              highlighted: f.isOpen,
              onTap: () => onOpenForm(f.id),
            ),
        ],
      ),
    );
  }
}
