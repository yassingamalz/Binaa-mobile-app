// BK-037: flavors, routing, state, global error handling and PII-free
// logging (NFR-PRIV-04 marker-name test).
import 'package:binaa_app/src/app.dart';
import 'package:binaa_app/src/app/config/app_config.dart';
import 'package:binaa_app/src/app/errors/crash_reporter.dart';
import 'package:binaa_app/src/app/errors/error_handling.dart';
import 'package:binaa_app/src/app/logging/binaa_logger.dart';
import 'package:binaa_app/src/app/routing/app_router.dart';
import 'package:binaa_app/src/common/states/binaa_state_view.dart';
import 'package:binaa_app/src/demo/demo_child_profile.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import 'helpers/devices.dart';
import 'helpers/pump_app.dart';

/// Fictional marker that must never reach a log or an error report.
const String marker = 'ZZ_TEST_NAME';

const DemoChildProfile markerChild = DemoChildProfile(
  childRef: 'c-0001',
  nameAr: marker,
  nameEn: marker,
  gender: 'other',
  journeyStage: 1,
  stageProgress: 0.5,
  activitiesCompleted: 1,
  stars: 1,
  badges: 1,
  todayActivityCount: 1,
);

class CapturingReporter implements CrashReporter {
  final List<ErrorReport> reports = [];

  @override
  Future<void> report(ErrorReport report) async => reports.add(report);
}

/// Everything a record or report could expose, as text.
String dump(LogRecord r) =>
    '$r ${r.module} ${r.event} ${r.fields} ${r.errorType} ${r.stackTrace}';

final TestDevice _tablet = testDevices.firstWhere(
  (d) => d.id == 'tablet_android',
);

void main() {
  group('flavors and feature flags', () {
    test('unknown or empty flavor falls back to dev', () {
      expect(BinaaFlavor.parse('prod'), BinaaFlavor.prod);
      expect(BinaaFlavor.parse('staging'), BinaaFlavor.staging);
      expect(BinaaFlavor.parse(''), BinaaFlavor.dev);
      expect(BinaaFlavor.parse('production'), BinaaFlavor.dev);
    });

    test('application ID per flavor [Assumption – pending D21]', () {
      AppConfig config(BinaaFlavor f) =>
          AppConfig(flavor: f, features: FeatureFlags.defaultsFor(f));
      expect(
        config(BinaaFlavor.dev).applicationId,
        'com.binaacenter.mobile.dev',
      );
      expect(
        config(BinaaFlavor.staging).applicationId,
        'com.binaacenter.mobile.staging',
      );
      expect(config(BinaaFlavor.prod).applicationId, 'com.binaacenter.mobile');
    });

    test('unfinished modules are off outside dev', () {
      for (final flavor in [BinaaFlavor.staging, BinaaFlavor.prod]) {
        final flags = FeatureFlags.defaultsFor(flavor);
        expect(flags.isEnabled(BinaaModule.skillBuilding), isTrue);
        expect(flags.isEnabled(BinaaModule.parentArea), isFalse);
        expect(flags.isEnabled(BinaaModule.specialistTools), isFalse);
        expect(flags.isEnabled(BinaaModule.communication), isFalse);
      }
      expect(
        FeatureFlags.defaultsFor(BinaaFlavor.dev)
            .isEnabled(BinaaModule.communication),
        isFalse,
      );
    });

    test('without defines the build is dev without a backend', () {
      final config = AppConfig.fromEnvironment();
      expect(config.flavor, BinaaFlavor.dev);
      expect(config.hasBackend, isFalse);
    });

    test('config toString never prints the backend key', () {
      final config = AppConfig(
        flavor: BinaaFlavor.staging,
        features: FeatureFlags.defaultsFor(BinaaFlavor.staging),
        backendUrl: 'https://example.invalid',
        backendAnonKey: 'anon-key-value',
      );
      expect(config.toString(), isNot(contains('anon-key-value')));
      expect(config.toString(), contains('backend: configured'));
    });
  });

  group('routing', () {
    test('route names are the sitemap screen IDs', () {
      expect(AppRoute.welcome.id, 'A02');
      expect(AppRoute.childHome.id, 'C01');
      expect(AppRoute.skillsWorld.id, 'C02');
      expect(AppRoute.childHome.location(childRef: 'c-1'), '/child/c-1/home');
    });

    testWidgets('rail navigation changes the route and logs screen IDs only', (
      tester,
    ) async {
      setDevice(tester, _tablet, Orientation.landscape);
      final sink = RingBufferLogSink();
      await tester.pumpWidget(
        BinaaApp(
          startScreen: BinaaStartScreen.welcome,
          logger: BinaaLogger(sinks: [sink]),
          initialLocale: const Locale('en'),
          child: markerChild,
        ),
      );
      await settle(tester);
      await startSkillBuilding(tester);
      await settle(tester);
      final context = tester.element(find.byKey(const Key('childHomeScreen')));
      expect(GoRouter.of(context).state.uri.path, '/child/c-0001/home');

      await tester.tap(find.byKey(const Key('nav_skills')));
      await settle(tester);
      expect(find.byKey(const Key('skillsWorldScreen')), findsOneWidget);
      final routes = sink.records
          .where((r) => r.event == 'route_changed')
          .map((r) => r.fields['routeId'])
          .toList();
      expect(routes, containsAllInOrder(['C01', 'C02']));
      for (final r in sink.records) {
        expect(dump(r), isNot(contains('/child/')));
      }
    });

    testWidgets('unknown location shows the error screen with a way back', (
      tester,
    ) async {
      await tester.pumpWidget(
        const BinaaApp(
          startScreen: BinaaStartScreen.welcome,
          initialLocale: Locale('en'),
        ),
      );
      await settle(tester);
      final context = tester.element(find.byKey(const Key('welcomeScreen')));
      GoRouter.of(context).go('/does-not-exist');
      await settle(tester);
      expect(find.byKey(const Key('routeErrorScreen')), findsOneWidget);
      expect(find.text('Page not found'), findsOneWidget);
      await tester.tap(find.byKey(const Key('stateActionButton')));
      await settle(tester);
      expect(find.byKey(const Key('welcomeScreen')), findsOneWidget);
    });

    testWidgets('module flag off: child routes do not exist', (tester) async {
      final config = AppConfig.dev().copyWith(
        features: FeatureFlags.defaultsFor(BinaaFlavor.dev)
            .copyWith({BinaaModule.skillBuilding: false}),
      );
      await tester.pumpWidget(
        BinaaApp(
          config: config,
          startScreen: BinaaStartScreen.welcome,
          initialLocale: const Locale('en'),
        ),
      );
      await settle(tester);
      await startSkillBuilding(tester);
      await tester.pump();
      expect(find.text('Coming soon'), findsOneWidget);

      final context = tester.element(find.byKey(const Key('pickerScreen')));
      GoRouter.of(context).go('/child/demo/home');
      await settle(tester);
      expect(find.byKey(const Key('routeErrorScreen')), findsOneWidget);
    });

    testWidgets('system back in child mode opens the adult gate (D11)', (
      tester,
    ) async {
      setDevice(tester, _tablet, Orientation.landscape);
      await pumpBinaaApp(
        tester,
        const Locale('en'),
        startScreen: BinaaStartScreen.childHome,
      );
      await tester.binding.handlePopRoute();
      await settle(tester);
      expect(find.byKey(const Key('adultGateDialog')), findsOneWidget);
      expect(find.byKey(const Key('childHomeScreen')), findsOneWidget);
    });
  });

  group('logger', () {
    test('drops unknown keys and redacts free text', () {
      final sink = RingBufferLogSink();
      BinaaLogger(sinks: [sink]).info('child', 'opened', {
        'childName': 'Ahmad',
        'note': 'free text',
        'childRef': 'c-0001',
        'route': 'has spaces in it',
        'count': 3,
        'profile': markerChild,
      });
      final fields = sink.records.single.fields;
      expect(fields, {
        'childRef': 'c-0001',
        'route': BinaaLogger.redacted,
        'count': 3,
        'droppedKeys': 3,
      });
    });

    test('release level: warning and above only', () {
      final sink = RingBufferLogSink();
      final logger = BinaaLogger(sinks: [sink], minimumLevel: LogLevel.warning);
      logger
        ..debug('a', 'b')
        ..info('a', 'b')
        ..warning('a', 'b');
      expect(sink.records.map((r) => r.level), [LogLevel.warning]);
    });

    test('ring buffer keeps the last entries', () {
      final sink = RingBufferLogSink(capacity: 3);
      final logger = BinaaLogger(sinks: [sink]);
      for (var i = 0; i < 5; i++) {
        logger.info('a', 'e', {'count': i});
      }
      expect(sink.records.map((r) => r.fields['count']), [2, 3, 4]);
    });

    test('profiles print redacted', () {
      expect(markerChild.toString(), isNot(contains(marker)));
      expect(markerChild.toString(), contains('c-0001'));
    });
  });

  group('NFR-PRIV-04: the marker name never reaches logs or reports', () {
    testWidgets('key flows, errors and direct logging', (tester) async {
      setDevice(tester, _tablet, Orientation.landscape);
      final sink = RingBufferLogSink();
      final logger = BinaaLogger(sinks: [sink]);
      final reporter = CapturingReporter();
      final handler = AppErrorHandler(
        logger: logger,
        reporter: reporter,
        flavor: BinaaFlavor.dev,
      );

      // Flow: welcome → child home → skills → home → settings gate →
      // language change.
      await tester.pumpWidget(
        BinaaApp(
          startScreen: BinaaStartScreen.welcome,
          logger: logger,
          crashReporter: reporter,
          initialLocale: const Locale('en'),
          child: markerChild,
        ),
      );
      await settle(tester);
      await startSkillBuilding(tester);
      await settle(tester);
      await tester.tap(find.byKey(const Key('nav_skills')));
      await settle(tester);
      await tester.tap(find.byKey(const Key('nav_home')));
      await settle(tester);
      await tester.tap(find.byKey(const Key('nav_settings')));
      await settle(tester);
      await tester.tap(find.byKey(const Key('languageAr')));
      await settle(tester);

      // Errors whose messages contain the marker.
      handler.handleError(
        StateError('could not load $marker'),
        StackTrace.current,
        fatal: true,
      );
      handler.handleFlutterError(
        FlutterErrorDetails(
          exception: ArgumentError('bad child $marker'),
          stack: StackTrace.current,
          library: 'widgets library',
          context: ErrorDescription('while building $marker'),
        ),
      );

      // Careless direct logging.
      logger
        ..info('child', 'opened', {'childName': marker, 'notes': marker})
        ..warning('child', 'note', {'route': 'note about $marker today'})
        ..error('child', 'failed', error: Exception(marker));

      expect(sink.records, isNotEmpty);
      expect(
        sink.records.where((r) => r.event == 'locale_changed'),
        isNotEmpty,
      );
      for (final record in sink.records) {
        expect(dump(record), isNot(contains(marker)), reason: '$record');
      }
      expect(reporter.reports, hasLength(2));
      for (final report in reporter.reports) {
        expect(
          '$report ${report.errorType} ${report.library}',
          isNot(contains(marker)),
        );
      }
      expect(reporter.reports.first.errorType, 'StateError');
      expect(reporter.reports.last.errorType, 'ArgumentError');
      expect(reporter.reports.last.library, 'widgets_library');
    });
  });

  group('global error handling', () {
    test('install and uninstall the handlers', () {
      final sink = RingBufferLogSink();
      final reporter = CapturingReporter();
      final previousFlutter = FlutterError.onError;
      final previousBuilder = ErrorWidget.builder;
      final handler = AppErrorHandler(
        logger: BinaaLogger(sinks: [sink]),
        reporter: reporter,
        flavor: BinaaFlavor.staging,
      )..install(replaceErrorWidget: true);
      addTearDown(handler.uninstall);

      expect(FlutterError.onError, isNot(previousFlutter));
      expect(
        ErrorWidget.builder(FlutterErrorDetails(exception: Exception())),
        isA<CalmErrorFallback>(),
      );
      final handled = PlatformDispatcher.instance.onError!(
        UnsupportedError('x'),
        StackTrace.empty,
      );
      expect(handled, isTrue);
      expect(reporter.reports.single.fatal, isTrue);
      expect(reporter.reports.single.flavor, BinaaFlavor.staging);
      expect(sink.records.single.event, 'uncaught_error');

      handler.uninstall();
      expect(FlutterError.onError, previousFlutter);
      expect(ErrorWidget.builder, previousBuilder);
    });

    testWidgets('error fallback works without localizations or a theme', (
      tester,
    ) async {
      await tester.pumpWidget(
        const Directionality(
          textDirection: TextDirection.rtl,
          child: CalmErrorFallback(),
        ),
      );
      expect(find.byKey(const Key('statePicture')), findsOneWidget);
      expect(find.byType(Text), findsNothing);
      expect(find.byKey(const Key('state_error_child')), findsOneWidget);
      expect(find.byType(BinaaStateView), findsOneWidget);
    });
  });
}
