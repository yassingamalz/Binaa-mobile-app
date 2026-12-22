import 'src/app/bootstrap.dart';

/// Entry point for every flavor. Plain `flutter run` starts `dev`; another
/// flavor is chosen at build time (BK-037, BK-081, docs/release.md):
/// `flutter run --flavor staging --dart-define-from-file=config/staging.json`.
void main() => bootstrap();
