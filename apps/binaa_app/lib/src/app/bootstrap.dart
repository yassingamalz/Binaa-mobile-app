import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';

import '../app.dart';
import '../choice/child_gender.dart';
import '../common/game_sounds.dart';
import '../common/voice_prompts.dart';
import '../features/parent/parent_device_store.dart';
import '../features/parent/parent_reminder_device.dart';
import 'config/app_config.dart';
import 'errors/crash_reporter.dart';
import 'errors/error_handling.dart';
import 'logging/binaa_logger.dart';

/// Composition root (BK-037, docs/12-architecture.md §6.4): reads the
/// flavor configuration, creates the logger and the crash reporter,
/// installs the global error handlers and starts the app.
void bootstrap({AppConfig? config}) {
  WidgetsFlutterBinding.ensureInitialized();
  final appConfig = config ?? AppConfig.fromEnvironment();
  final logger = BinaaLogger(
    sinks: [if (kDebugMode) const ConsoleLogSink(), RingBufferLogSink()],
  );
  const reporter = NoopCrashReporter();
  AppErrorHandler(
    logger: logger,
    reporter: reporter,
    flavor: appConfig.flavor,
  ).install();
  logger.info('app', 'started', {'flavor': appConfig.flavor});
  // Keep the native launch screen until the splash pictures are ready.
  runApp(
    BinaaApp(
      config: appConfig,
      logger: logger,
      crashReporter: reporter,
      voicePrompts: JustAudioVoicePrompts(),
      gameSounds: JustAudioGameSounds(),
      childGenderStore: DeviceChildGenderStore(),
      parentDeviceStore: PreferencesParentDeviceStore(),
      reminderScheduler: LocalNotificationScheduler(),
    ),
  );
}
