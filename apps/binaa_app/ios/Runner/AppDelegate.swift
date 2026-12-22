import Flutter
import UIKit

@main
@objc class AppDelegate: FlutterAppDelegate, FlutterImplicitEngineDelegate {
  override func application(
    _ application: UIApplication,
    didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
  ) -> Bool {
    keepLocalDataOutOfBackups()
    return super.application(application, didFinishLaunchingWithOptions: launchOptions)
  }

  func didInitializeImplicitFlutterEngine(_ engineBridge: FlutterImplicitEngineBridge) {
    GeneratedPluginRegistrant.register(with: engineBridge.pluginRegistry)
  }

  /// BK-081: the folder with the local results of the children (Application
  /// Support, lib/src/data/local_results.dart) is not copied to iCloud or to
  /// a computer. Same rule as allowBackup="false" on Android.
  private func keepLocalDataOutOfBackups() {
    let files = FileManager.default
    guard
      var folder = files.urls(for: .applicationSupportDirectory, in: .userDomainMask).first
    else { return }
    do {
      try files.createDirectory(at: folder, withIntermediateDirectories: true)
      var values = URLResourceValues()
      values.isExcludedFromBackup = true
      try folder.setResourceValues(values)
    } catch {
      // The database stays encrypted, and its key is not in the folder.
    }
  }
}
