// Copy of apps/benaa_app/test/helpers/devices.dart (BK-019): the package
// tests cannot import test helpers of the app.
import 'package:flutter/widgets.dart';

/// Device matrix from CLAUDE.md section 9 (logical portrait sizes) with
/// typical safe-area insets (status bar, notch, home indicator).
class TestDevice {
  const TestDevice(
    this.id,
    this.portraitSize, {
    required this.portraitInsets,
    required this.landscapeInsets,
  });

  final String id;
  final Size portraitSize;

  /// Safe-area insets in portrait (logical pixels).
  final EdgeInsets portraitInsets;

  /// Safe-area insets in landscape (logical pixels).
  final EdgeInsets landscapeInsets;

  Size sizeFor(Orientation orientation) =>
      orientation == Orientation.portrait ? portraitSize : portraitSize.flipped;

  EdgeInsets insetsFor(Orientation orientation) =>
      orientation == Orientation.portrait ? portraitInsets : landscapeInsets;
}

/// Pixel ratio of the golden images (2x, readable screenshots).
const double goldenPixelRatio = 2;

const List<TestDevice> testDevices = [
  TestDevice(
    'phone_small',
    Size(360, 800),
    portraitInsets: EdgeInsets.only(top: 24, bottom: 16),
    landscapeInsets: EdgeInsets.only(top: 24, left: 16, right: 16),
  ),
  TestDevice(
    'iphone',
    Size(393, 852),
    portraitInsets: EdgeInsets.only(top: 59, bottom: 34),
    landscapeInsets: EdgeInsets.only(left: 59, right: 59, bottom: 21),
  ),
  TestDevice(
    'tablet_android',
    Size(800, 1280),
    portraitInsets: EdgeInsets.only(top: 24, bottom: 24),
    landscapeInsets: EdgeInsets.only(top: 24, bottom: 24),
  ),
  TestDevice(
    'ipad11',
    Size(834, 1194),
    portraitInsets: EdgeInsets.only(top: 24, bottom: 20),
    landscapeInsets: EdgeInsets.only(top: 24, bottom: 20),
  ),
  TestDevice(
    'ipad13',
    Size(1032, 1376),
    portraitInsets: EdgeInsets.only(top: 24, bottom: 20),
    landscapeInsets: EdgeInsets.only(top: 24, bottom: 20),
  ),
];
