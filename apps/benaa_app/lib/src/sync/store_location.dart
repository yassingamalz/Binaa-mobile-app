import 'dart:io';

import 'package:path_provider/path_provider.dart';

/// Folder of the encrypted local store (BK-110). Tests use a temporary
/// folder.
abstract interface class StoreLocation {
  /// The store folder (created by the store if missing).
  Future<Directory> directory();
}

/// App-private "application support" folder (not visible to the user, not
/// a shared folder) via `path_provider`.
class AppSupportStoreLocation implements StoreLocation {
  /// Creates the location.
  const AppSupportStoreLocation();

  /// Name of the store folder.
  static const String folderName = 'benaa_store';

  @override
  Future<Directory> directory() async {
    final base = await getApplicationSupportDirectory();
    return Directory('${base.path}/$folderName');
  }
}

/// A fixed folder (tests).
class FixedStoreLocation implements StoreLocation {
  /// Creates the location.
  const FixedStoreLocation(this.folder);

  /// The folder.
  final Directory folder;

  @override
  Future<Directory> directory() async => folder;
}
