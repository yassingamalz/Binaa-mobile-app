# Release checklist (BK-081, BK-037)

How to build the Binaa app and the dashboard, what is ready, and what only the owner can do. Decided (2026-12-22): ID `com.binaacenter.mobile` (D21), private distribution first and public later, built to the children's-category rules (D30), hosted Supabase Free with fictional data for now (D7).

## 1. Ready

| Part | State |
| --- | --- |
| Android flavors | `dev`, `staging`, `prod` with their own ID and name; they install side by side |
| Android signing | Reads the release key from outside the repository; a store build without the key fails |
| Android manifest | Only `INTERNET` and `ACCESS_NETWORK_STATE`, plus an internal AndroidX permission, and for the parent's optional reminder (BK-136) `POST_NOTIFICATIONS` (asked only when it is turned on) and `RECEIVE_BOOT_COMPLETED`. No advertising ID, no location, no camera, no microphone |
| Local data | Not in cloud backups, not copied to a new phone. Android: checked in the APK. iOS: written, not tested |
| Minimum versions | Android 7.0 (API 24), iOS / iPadOS 15.0 |
| iOS schemes, bundle IDs, privacy manifest | Written on Windows. **[Unverified – never built; needs a Mac with Xcode]** |
| Release build on GitHub | Actions → **Release build** → Run workflow. Files are kept 14 days; nothing is published. **[Unverified until its first run]** |
| Smoke test | `apps/binaa_app/integration_test/smoke_test.dart`, needs a device or an emulator |

| Flavor | Application ID | Name on the phone |
| --- | --- | --- |
| `dev` | `com.binaacenter.mobile.dev` | Binaa Dev / بناء Dev |
| `staging` | `com.binaacenter.mobile.staging` | Binaa Staging / بناء Staging |
| `prod` | `com.binaacenter.mobile` | Binaa / بناء |

## 2. Commands

In `apps/binaa_app`. On Windows, Android builds need `JAVA_HOME` set to the `jbr` folder of Android Studio.

```
flutter run                                    # dev, demo mode
flutter test                                   # tests on the computer
flutter test integration_test/smoke_test.dart --no-uninstall -d <device id>

# Another flavor: always give both options, with the same flavor.
flutter run --flavor staging --dart-define-from-file=config/staging.json

# APK, to install directly
flutter build apk --release --flavor prod --dart-define-from-file=config/prod.json
# App bundle, for Google Play (needs the release key)
flutter build appbundle --release --flavor prod --dart-define-from-file=config/prod.json
# iOS, on a Mac (needs the Apple account)
flutter build ipa --release --flavor prod --dart-define-from-file=config/prod.json
```

- If `--flavor` and the config file do not match, the build stops.
- Smoke test: keep `--no-uninstall`. Without it the Flutter tool can remove the real app (`com.binaacenter.mobile`) from the phone after the test, instead of the dev app.
- An APK built without the release key is signed with a debug key and prints a warning: use it for tests only. Set the environment variable `BINAA_STORE_BUILD=true` to make the build fail instead; do this for every APK given to families or staff.
- Output: `build/app/outputs/flutter-apk/app-prod-release.apk`, `build/app/outputs/bundle/prodRelease/app-prod-release.aab`.

Dashboard, in `apps/dashboard`:

```
flutter build web --release --dart-define-from-file=config/prod.json    # output: build/web
```

Backend address (public values only, never the service-role key): add `--dart-define=BINAA_BACKEND_URL=…` and `--dart-define=BINAA_BACKEND_ANON_KEY=…` to the commands. On GitHub, use the repository variables listed at the top of `.github/workflows/release-build.yml`.

## 3. Release key for Android (owner, once)

Claude does not create keys or passwords. Do this on your own computer:

1. Create the key; `keytool` is in the `jbr/bin` folder of Android Studio. It asks for a password:
   ```
   keytool -genkeypair -v -keystore binaa-release.jks -alias binaa -keyalg RSA -keysize 4096 -validity 10000
   ```
2. Keep the file and the password in a password manager, with a second copy elsewhere. If the key is lost, installed apps cannot be updated (with Google Play App Signing, Google can reset the upload key).
3. Create `apps/binaa_app/android/key.properties` (git ignores it). A relative `storeFile` starts at the `android` folder:
   ```
   storeFile=C:/path/outside/the/repository/binaa-release.jks
   storePassword=…
   keyAlias=binaa
   keyPassword=…
   ```
   Or set the environment variables `BINAA_KEYSTORE_FILE`, `BINAA_KEYSTORE_PASSWORD`, `BINAA_KEY_ALIAS`, `BINAA_KEY_PASSWORD`; they win over the file.
4. For signed builds on GitHub, add the repository secrets `ANDROID_KEYSTORE_BASE64` (the file as base64), `ANDROID_KEYSTORE_PASSWORD`, `ANDROID_KEY_ALIAS`, `ANDROID_KEY_PASSWORD`.

## 4. Only the owner can do

- [ ] Google Play Console account and Apple Developer account, in the name of the center
- [ ] Android release key (section 3); on a Mac, Apple signing in Xcode
- [ ] Supabase project; before real families use it, the paid plan (D7)
- [ ] Hosting for the dashboard (D7)
- [ ] Legal check: law 151/2020, GDPR, consent text, privacy policy and its web address, before any real child data (D7)
- [ ] Store forms: Google Data safety and target audience, Apple privacy answers and age rating. They must say the same as `ios/Runner/PrivacyInfo.xcprivacy`

## 5. Before the first real release

- [x] Modules: Skill Building, parent area, specialist tools and settings are on in every flavor (full application, user 2026-12-22). Only the Skill Building switch has an effect today; the adult areas depend on the roles of the account
- [ ] Give the build a backend address. Without one, a `prod` app starts in the demo mode with a fictional child
- [ ] Raise `version` in `apps/binaa_app/pubspec.yaml`; the number after `+` must grow with every upload
- [ ] Release build on a Mac: open the app, check the name and ID of each scheme, check the privacy report in Xcode
- [ ] Try the `prod` build on a phone and a tablet: sign-in, invitation link `binaa://invite`, sound, offline play. With several flavors on one phone, Android asks which app opens an invitation link
- [ ] Measure speed on the reference devices (NFR-PERF-01 – 04, 07, 08); the devices are not chosen yet
- [ ] Agree on an app size budget (NFR-PERF-06). The APK for all processors is about 99 MB; a phone that installs from Google Play downloads only its own part
