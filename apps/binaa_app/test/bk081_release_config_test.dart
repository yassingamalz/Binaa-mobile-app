// BK-081 / BK-037: the native projects and the Dart configuration agree on
// the application IDs, and the settings the stores and NFR-PRIV need stay
// in place.
import 'dart:io';

import 'package:binaa_app/src/app/config/app_config.dart';
import 'package:flutter_test/flutter_test.dart';

String _read(String path) => File(path).readAsStringSync();

String _idOf(BinaaFlavor flavor) => AppConfig(
  flavor: flavor,
  features: FeatureFlags.defaultsFor(flavor),
).applicationId;

void main() {
  group('flavor of a build', () {
    test('the define wins, then the native flavor, then dev', () {
      expect(AppConfig.flavorFor(define: '', native: ''), BinaaFlavor.dev);
      expect(
        AppConfig.flavorFor(define: 'staging', native: ''),
        BinaaFlavor.staging,
      );
      expect(AppConfig.flavorFor(define: '', native: 'prod'), BinaaFlavor.prod);
      expect(
        AppConfig.flavorFor(define: 'prod', native: 'prod'),
        BinaaFlavor.prod,
      );
    });

    test('a define that contradicts the native flavor stops the app', () {
      expect(
        () => AppConfig.flavorFor(define: 'dev', native: 'prod'),
        throwsStateError,
      );
      expect(
        () => AppConfig.flavorFor(define: 'prod', native: 'dev'),
        throwsStateError,
      );
    });
  });

  group('Android', () {
    final gradle = _read('android/app/build.gradle.kts');
    final manifest = _read('android/app/src/main/AndroidManifest.xml');

    test('application ID and suffixes are those of AppConfig', () {
      expect(
        gradle,
        contains('applicationId = "${AppConfig.baseApplicationId}"'),
      );
      for (final flavor in BinaaFlavor.values) {
        final suffix = _idOf(flavor)
            .substring(AppConfig.baseApplicationId.length);
        final value = suffix.isEmpty ? 'null' : '"$suffix"';
        expect(gradle, contains('"${flavor.name}" to BinaaFlavor($value,'));
      }
    });

    test(
      'no backup of local data; internet and the parent\'s reminder only',
      () {
        expect(manifest, contains('android:allowBackup="false"'));
        expect(
          manifest,
          contains('android:dataExtractionRules="@xml/data_extraction_rules"'),
        );
        expect(
          RegExp('uses-permission[^>]*android:name="([^"]+)"')
              .allMatches(manifest)
              .map((m) => m.group(1)),
          [
            'android.permission.INTERNET',
            // BK-136: the parent's own reminder, asked for when turned on.
            'android.permission.POST_NOTIFICATIONS',
            'android.permission.RECEIVE_BOOT_COMPLETED',
            // Listed only to take it out of the plugin's manifest.
            'android.permission.VIBRATE',
          ],
        );
        expect(
          manifest,
          contains('android.permission.VIBRATE" tools:node="remove"'),
        );
      },
    );
  });

  group('iOS', () {
    final project = _read('ios/Runner.xcodeproj/project.pbxproj');

    test('bundle ID of every flavor is that of AppConfig', () {
      for (final flavor in BinaaFlavor.values) {
        for (final mode in ['Debug', 'Profile', 'Release']) {
          // The app target is the one with a display name.
          final config = RegExp(
            '/\\* $mode-${flavor.name} \\*/ = \\{(?:(?!\\};\\s+name).)*?'
            'BINAA_DISPLAY_NAME(?:(?!\\};\\s+name).)*?'
            'PRODUCT_BUNDLE_IDENTIFIER = ([\\w.]+);',
            dotAll: true,
          ).firstMatch(project);
          expect(
            config?.group(1),
            _idOf(flavor),
            reason: '$mode-${flavor.name}',
          );
        }
        expect(
          File(
            'ios/Runner.xcodeproj/xcshareddata/xcschemes/${flavor.name}.xcscheme',
          ).existsSync(),
          isTrue,
        );
      }
    });

    test('the privacy manifest is in the app and declares no tracking', () {
      expect(project, contains('PrivacyInfo.xcprivacy in Resources'));
      expect(
        _read('ios/Runner/PrivacyInfo.xcprivacy'),
        matches(RegExp(r'<key>NSPrivacyTracking</key>\s*<false/>')),
      );
    });
  });
}
