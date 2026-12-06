import 'src/app/bootstrap.dart';

/// Entry point for every flavor. Select the flavor at build time:
/// `flutter run --dart-define-from-file=config/dev.json` (or staging.json,
/// prod.json). Without defines the app starts as `dev` (BK-037).
void main() => bootstrap();
