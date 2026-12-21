/// Phone alerts for guardian notifications (BK-087, FR-NT-03)
/// **[pending D30/D7]**.
///
/// Which push service, if any, depends on the store category (D30) and on
/// hosting and data protection (D7). Until both are decided the app uses
/// [NoopPushDelivery]: nothing leaves the phone, and the guardian finds
/// everything in A08. A real channel implements [PushDelivery] later; the
/// rules below (kinds, quiet hours, generic preview) already apply to it.
library;

import 'package:flutter/foundation.dart';

import 'notification_models.dart';

/// The text of a phone alert. Built only from a fixed, generic sentence:
/// never a child's name, a result or anything else personal (FR-NT-03).
@immutable
class PushMessage {
  const PushMessage({
    required this.notificationId,
    required this.title,
    required this.body,
  });

  final String notificationId;
  final String title;
  final String body;

  @override
  String toString() => 'PushMessage($notificationId)';
}

/// Sends phone alerts. **[pending D30/D7]**
abstract interface class PushDelivery {
  /// Whether this build can send phone alerts at all.
  bool get available;

  Future<void> deliver(PushMessage message);
}

/// The default: sends nothing **[pending D30/D7]**.
class NoopPushDelivery implements PushDelivery {
  const NoopPushDelivery();

  @override
  bool get available => false;

  @override
  Future<void> deliver(PushMessage message) async {}
}

/// What to do with a phone alert for one notification.
enum PushDecision {
  /// Send now.
  send,

  /// Inside quiet hours: send when they end.
  deferUntilQuietEnd,

  /// The guardian did not turn phone alerts on.
  skipPushOff,

  /// The guardian does not want this kind.
  skipKindOff,

  /// Already read in the app.
  skipRead,
}

/// Applies the guardian's choices to one notification at phone time
/// [local].
PushDecision decidePush(
  GuardianNotification n,
  NotificationPrefs prefs,
  DateTime local,
) {
  if (n.read) return PushDecision.skipRead;
  if (!prefs.wants(n.kind)) return PushDecision.skipKindOff;
  if (!prefs.pushEnabled) return PushDecision.skipPushOff;
  if (prefs.isQuiet(local)) return PushDecision.deferUntilQuietEnd;
  return PushDecision.send;
}

/// Sends the alerts that [decidePush] allows through [delivery]; returns
/// the notifications sent. Deferred ones are sent by a later call after
/// the quiet hours.
Future<List<GuardianNotification>> dispatchPush({
  required List<GuardianNotification> notifications,
  required NotificationPrefs prefs,
  required DateTime local,
  required PushDelivery delivery,
  required String title,
  required String genericBody,
}) async {
  final sent = <GuardianNotification>[];
  if (!delivery.available) return sent;
  for (final n in notifications) {
    if (decidePush(n, prefs, local) != PushDecision.send) continue;
    await delivery.deliver(
      PushMessage(notificationId: n.id, title: title, body: genericBody),
    );
    sent.add(n);
  }
  return sent;
}
