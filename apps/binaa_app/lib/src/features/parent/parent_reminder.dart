/// The optional reminder to play together (BK-136): one message on this
/// device every day at the time the parent chose. Off until the parent
/// turns it on, and only then the device asks for its permission. The
/// message is a fixed, general sentence: never a child's name, no days in a
/// row, no pressure (D23, FR-NT-03). Nothing leaves the device.
library;

import 'dart:async';
import 'dart:convert';

import 'package:binaa_l10n/binaa_l10n.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/providers.dart' show localeProvider;
import 'parent_device_store.dart';

/// Shows the reminder on the device. The app uses
/// `LocalNotificationScheduler`; tests a fake.
abstract interface class ReminderScheduler {
  /// Whether this build can remind at all (phones and tablets); without it
  /// A06 has no reminder setting.
  bool get available;

  /// Asks the device for permission; false when it is refused.
  Future<bool> requestPermission();

  /// Shows [title] and [body] every day at [time], instead of the reminder
  /// set before.
  Future<void> scheduleDaily(
    TimeOfDay time, {
    required String title,
    required String body,
  });

  Future<void> cancel();
}

/// Builds without reminders: tests, web.
class NoReminderScheduler implements ReminderScheduler {
  const NoReminderScheduler();

  @override
  bool get available => false;

  @override
  Future<bool> requestPermission() async => false;

  @override
  Future<void> scheduleDaily(
    TimeOfDay time, {
    required String title,
    required String body,
  }) async {}

  @override
  Future<void> cancel() async {}
}

final reminderSchedulerProvider = Provider<ReminderScheduler>(
  (ref) => const NoReminderScheduler(),
);

/// The parent's choice.
@immutable
class ReminderChoice {
  const ReminderChoice({
    this.on = false,
    this.time = defaultTime,
    this.refused = false,
  });

  factory ReminderChoice.fromJson(Object? json) {
    if (json is! Map) return const ReminderChoice();
    final minutes = json['minutes'];
    return ReminderChoice(
      on: json['on'] == true,
      time: minutes is int && minutes >= 0 && minutes < 24 * 60
          ? TimeOfDay(hour: minutes ~/ 60, minute: minutes % 60)
          : defaultTime,
    );
  }

  /// First time offered [Suggestion].
  static const TimeOfDay defaultTime = TimeOfDay(hour: 17, minute: 0);

  final bool on;
  final TimeOfDay time;

  /// The device did not allow it at the last try.
  final bool refused;

  Map<String, Object?> toJson() => {
    'on': on,
    'minutes': time.hour * 60 + time.minute,
  };

  @override
  bool operator ==(Object other) =>
      other is ReminderChoice &&
      other.on == on &&
      other.time == time &&
      other.refused == refused;

  @override
  int get hashCode => Object.hash(on, time, refused);
}

final parentReminderProvider = NotifierProvider<ParentReminder, ReminderChoice>(
  ParentReminder.new,
);

class ParentReminder extends Notifier<ReminderChoice> {
  static const String key = 'reminder';

  bool _changed = false;

  @override
  ReminderChoice build() {
    // Another language: the message is set again in it.
    ref.listen(localeProvider, (_, _) {
      if (state.on) unawaited(_schedule());
    });
    unawaited(_load());
    return const ReminderChoice();
  }

  Future<void> _load() async {
    ReminderChoice stored;
    try {
      final raw = await ref.read(parentDeviceStoreProvider).read(key);
      stored = raw == null
          ? const ReminderChoice()
          : ReminderChoice.fromJson(jsonDecode(raw));
    } on Object {
      return;
    }
    // A choice made meanwhile wins.
    if (_changed || !ref.mounted) return;
    state = stored;
    // Set again at every start: keeps the hour after a change of the clock.
    if (stored.on) await _schedule();
  }

  Future<bool> _schedule() async {
    final l10n = lookupAppLocalizations(ref.read(localeProvider));
    try {
      await ref
          .read(reminderSchedulerProvider)
          .scheduleDaily(
            state.time,
            title: l10n.parentReminderMessageTitle,
            body: l10n.parentReminderMessageBody,
          );
      return true;
    } on Object {
      return false;
    }
  }

  Future<void> _save() => ref
      .read(parentDeviceStoreProvider)
      .write(key, jsonEncode(state.toJson()));

  Future<void> turnOn() async {
    _changed = true;
    var allowed = false;
    try {
      allowed = await ref.read(reminderSchedulerProvider).requestPermission();
    } on Object {
      // Counts as refused.
    }
    if (!ref.mounted) return;
    state = ReminderChoice(on: allowed, time: state.time, refused: !allowed);
    if (allowed && !await _schedule()) {
      if (!ref.mounted) return;
      state = ReminderChoice(time: state.time, refused: true);
    }
    if (ref.mounted) await _save();
  }

  /// Also at sign-out: the device may pass to somebody else.
  Future<void> turnOff() async {
    _changed = true;
    state = ReminderChoice(time: state.time);
    await _save();
    try {
      await ref.read(reminderSchedulerProvider).cancel();
    } on Object {
      // Nothing was set.
    }
  }

  Future<void> changeTime(TimeOfDay time) async {
    _changed = true;
    state = ReminderChoice(on: state.on, time: time);
    await _save();
    if (state.on) await _schedule();
  }
}
