import 'dart:math';

final Random _secure = Random.secure();

/// A random UUID v4 (RFC 9562), generated on the device.
///
/// Used for outbox command IDs and the random install ID of the device
/// (docs/11 `devices.id`: no hardware ID, NFR-PRIV-05). Result events bring
/// their own `eventId` from the engine.
String uuidV4([Random? random]) {
  final r = random ?? _secure;
  final b = List<int>.generate(16, (_) => r.nextInt(256));
  b[6] = (b[6] & 0x0f) | 0x40;
  b[8] = (b[8] & 0x3f) | 0x80;
  String hex(int from, int to) =>
      [for (var i = from; i < to; i++) b[i].toRadixString(16).padLeft(2, '0')]
          .join();
  return '${hex(0, 4)}-${hex(4, 6)}-${hex(6, 8)}-${hex(8, 10)}-${hex(10, 16)}';
}
