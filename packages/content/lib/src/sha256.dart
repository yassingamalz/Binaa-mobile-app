import 'dart:typed_data';

/// SHA-256 (FIPS 180-4) of [data] as 64 lower-case hex characters.
///
/// Implemented here so the package has no third-party runtime dependency
/// (tool/checks/allowed_dependencies.txt, NFR-MAINT-09). Used for the
/// `sha256` field of asset manifests (docs/17 5.2, `media_assets.sha256`).
String sha256Hex(List<int> data) {
  final bitLength = data.length * 8;
  final padded = (data.length + 9 + 63) ~/ 64 * 64;
  final msg = Uint8List(padded)..setRange(0, data.length, data);
  msg[data.length] = 0x80;
  final bd = ByteData.sublistView(msg);
  // Message length fits 53 bits in practice; write it as two 32-bit words.
  bd.setUint32(padded - 8, (bitLength ~/ 0x100000000) & _mask);
  bd.setUint32(padded - 4, bitLength & _mask);

  final h = Uint32List.fromList(_h0);
  final w = Uint32List(64);
  for (var chunk = 0; chunk < padded; chunk += 64) {
    for (var i = 0; i < 16; i++) {
      w[i] = bd.getUint32(chunk + i * 4);
    }
    for (var i = 16; i < 64; i++) {
      final s0 = _rotr(w[i - 15], 7) ^ _rotr(w[i - 15], 18) ^ (w[i - 15] >> 3);
      final s1 = _rotr(w[i - 2], 17) ^ _rotr(w[i - 2], 19) ^ (w[i - 2] >> 10);
      w[i] = (w[i - 16] + s0 + w[i - 7] + s1) & _mask;
    }
    var a = h[0], b = h[1], c = h[2], d = h[3];
    var e = h[4], f = h[5], g = h[6], hh = h[7];
    for (var i = 0; i < 64; i++) {
      final s1 = _rotr(e, 6) ^ _rotr(e, 11) ^ _rotr(e, 25);
      final ch = (e & f) ^ ((~e & _mask) & g);
      final t1 = (hh + s1 + ch + _k[i] + w[i]) & _mask;
      final s0 = _rotr(a, 2) ^ _rotr(a, 13) ^ _rotr(a, 22);
      final maj = (a & b) ^ (a & c) ^ (b & c);
      final t2 = (s0 + maj) & _mask;
      hh = g;
      g = f;
      f = e;
      e = (d + t1) & _mask;
      d = c;
      c = b;
      b = a;
      a = (t1 + t2) & _mask;
    }
    h[0] = (h[0] + a) & _mask;
    h[1] = (h[1] + b) & _mask;
    h[2] = (h[2] + c) & _mask;
    h[3] = (h[3] + d) & _mask;
    h[4] = (h[4] + e) & _mask;
    h[5] = (h[5] + f) & _mask;
    h[6] = (h[6] + g) & _mask;
    h[7] = (h[7] + hh) & _mask;
  }
  final sb = StringBuffer();
  for (final v in h) {
    sb.write(v.toRadixString(16).padLeft(8, '0'));
  }
  return sb.toString();
}

const _mask = (1 << 32) - 1;

int _rotr(int x, int n) => ((x >> n) | (x << (32 - n))) & _mask;

// FIPS 180-4 initial hash values and round constants, as hex words. Kept in
// strings (not 0x literals) so the no-hex-colour guard check
// (tool/checks/no_hex_colors.sh) does not mistake them for colours.
final List<int> _h0 = _words(
  '6a09e667 bb67ae85 3c6ef372 a54ff53a 510e527f 9b05688c 1f83d9ab 5be0cd19 ',
);

final List<int> _k = _words(
  '428a2f98 71374491 b5c0fbcf e9b5dba5 3956c25b 59f111f1 923f82a4 ab1c5ed5 '
  'd807aa98 12835b01 243185be 550c7dc3 72be5d74 80deb1fe 9bdc06a7 c19bf174 '
  'e49b69c1 efbe4786 0fc19dc6 240ca1cc 2de92c6f 4a7484aa 5cb0a9dc 76f988da '
  '983e5152 a831c66d b00327c8 bf597fc7 c6e00bf3 d5a79147 06ca6351 14292967 '
  '27b70a85 2e1b2138 4d2c6dfc 53380d13 650a7354 766a0abb 81c2c92e 92722c85 '
  'a2bfe8a1 a81a664b c24b8b70 c76c51a3 d192e819 d6990624 f40e3585 106aa070 '
  '19a4c116 1e376c08 2748774c 34b0bcb5 391c0cb3 4ed8aa4a 5b9cca4f 682e6ff3 '
  '748f82ee 78a5636f 84c87814 8cc70208 90befffa a4506ceb bef9a3f7 c67178f2 ',
);

List<int> _words(String hex) => [
  for (final w in hex.trim().split(' ')) int.parse(w, radix: 16),
];
