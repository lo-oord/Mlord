import 'dart:math' as math;
import 'dart:typed_data';

/// AES-GCM decryption in pure Dart, used by the sources that protect their
/// page lists with AES-GCM.
class AesGcm {
  const AesGcm._();

  static Uint8List decrypt({
    required Uint8List key,
    required Uint8List iv,
    required Uint8List ciphertext,
    required Uint8List tag,
    Uint8List? aad,
  }) {
    if (key.length != 16 && key.length != 24 && key.length != 32) {
      throw ArgumentError('AES key must be 16, 24 or 32 bytes');
    }
    if (iv.isEmpty) throw ArgumentError('GCM IV must not be empty');
    if (tag.isEmpty) throw ArgumentError('GCM tag must not be empty');

    final AesCipher aes = AesCipher(key);
    final Uint8List h = aes.encryptBlock(Uint8List(16));
    final Uint8List j0 = _deriveJ0(h, iv);
    final Uint8List s0 = _ghash(h, <Uint8List>[
      if (aad != null && aad.isNotEmpty) aad,
      ciphertext,
      _lengthBlock(aad?.length ?? 0, ciphertext.length),
    ]);
    final Uint8List expectedTag = _xor(s0, aes.encryptBlock(j0));
    if (!_constantTimeEquals(
      Uint8List.sublistView(expectedTag, 0, tag.length),
      tag,
    )) {
      throw StateError('GCM authentication failed');
    }

    final Uint8List out = Uint8List(ciphertext.length);
    final Uint8List counter = Uint8List.fromList(j0);
    int offset = 0;
    while (offset < ciphertext.length) {
      _inc32InPlace(counter);
      final Uint8List stream = aes.encryptBlock(counter);
      final int take = math.min(16, ciphertext.length - offset);
      for (int i = 0; i < take; i++) {
        out[offset + i] = ciphertext[offset + i] ^ stream[i];
      }
      offset += take;
    }
    return out;
  }

  static Uint8List _deriveJ0(Uint8List h, Uint8List iv) {
    if (iv.length == 12) {
      final Uint8List j0 = Uint8List(16);
      j0.setRange(0, 12, iv);
      j0[15] = 1;
      return j0;
    }
    return _ghash(h, <Uint8List>[iv, Uint8List(8), _lengthBlock(0, iv.length)]);
  }

  static Uint8List _ghash(Uint8List h, List<Uint8List> parts) {
    final Uint8List y = Uint8List(16);
    for (final Uint8List part in parts) {
      for (int offset = 0; offset < part.length; offset += 16) {
        final int take = math.min(16, part.length - offset);
        for (int i = 0; i < take; i++) {
          y[i] ^= part[offset + i];
        }
        _multiply(y, h);
      }
    }
    return y;
  }

  static Uint8List _lengthBlock(int aadLength, int cipherLength) {
    final Uint8List block = Uint8List(16);
    _writeUint64(block, 0, aadLength * 8);
    _writeUint64(block, 8, cipherLength * 8);
    return block;
  }

  static void _writeUint64(Uint8List block, int offset, int value) {
    block[offset] = (value >> 56) & 0xff;
    block[offset + 1] = (value >> 48) & 0xff;
    block[offset + 2] = (value >> 40) & 0xff;
    block[offset + 3] = (value >> 32) & 0xff;
    block[offset + 4] = (value >> 24) & 0xff;
    block[offset + 5] = (value >> 16) & 0xff;
    block[offset + 6] = (value >> 8) & 0xff;
    block[offset + 7] = value & 0xff;
  }

  static void _multiply(Uint8List x, Uint8List h) {
    final Uint32List z = Uint32List(4);
    final Uint32List v = Uint32List(4);
    for (int i = 0; i < 4; i++) {
      v[i] = _readUint32(h, i * 4);
    }
    for (int byteIndex = 0; byteIndex < 16; byteIndex++) {
      final int byte = x[byteIndex];
      for (int bit = 7; bit >= 0; bit--) {
        if (((byte >> bit) & 1) == 1) {
          for (int i = 0; i < 4; i++) {
            z[i] ^= v[i];
          }
        }
        final bool lsb = v[3] & 1 == 1;
        int carry = 0;
        for (int i = 0; i < 4; i++) {
          final int nextCarry = v[i] & 1;
          v[i] = ((v[i] >> 1) | (carry << 31)) & 0xffffffff;
          carry = nextCarry;
        }
        if (lsb) {
          v[0] ^= 0xe1000000;
        }
      }
    }
    for (int i = 0; i < 4; i++) {
      _writeUint32(x, i * 4, z[i]);
    }
  }

  static int _readUint32(Uint8List data, int offset) {
    return ((data[offset] << 24) |
            (data[offset + 1] << 16) |
            (data[offset + 2] << 8) |
            data[offset + 3]) &
        0xffffffff;
  }

  static void _writeUint32(Uint8List data, int offset, int value) {
    data[offset] = (value >> 24) & 0xff;
    data[offset + 1] = (value >> 16) & 0xff;
    data[offset + 2] = (value >> 8) & 0xff;
    data[offset + 3] = value & 0xff;
  }

  static void _inc32InPlace(Uint8List block) {
    final int counter = ((_readUint32(block, 12) + 1) & 0xffffffff);
    _writeUint32(block, 12, counter);
  }

  static Uint8List _xor(Uint8List a, Uint8List b) {
    final Uint8List out = Uint8List(math.min(a.length, b.length));
    for (int i = 0; i < out.length; i++) {
      out[i] = a[i] ^ b[i];
    }
    return out;
  }

  static bool _constantTimeEquals(Uint8List a, Uint8List b) {
    if (a.length != b.length) return false;
    int diff = 0;
    for (int i = 0; i < a.length; i++) {
      diff |= a[i] ^ b[i];
    }
    return diff == 0;
  }
}

class AesCipher {
  AesCipher(Uint8List key) {
    final int nk = key.length ~/ 4;
    final int nr = nk + 6;
    _rounds = nr;
    final List<int> w = List<int>.filled(4 * (nr + 1), 0);
    for (int i = 0; i < nk; i++) {
      w[i] = ((key[4 * i] << 24) |
              (key[4 * i + 1] << 16) |
              (key[4 * i + 2] << 8) |
              key[4 * i + 3]) &
          0xffffffff;
    }
    int rcon = 1;
    for (int i = nk; i < 4 * (nr + 1); i++) {
      int temp = w[i - 1];
      if (i % nk == 0) {
        temp = _subWord(_rotWord(temp)) ^ (rcon << 24);
        rcon = _xtime(rcon);
      } else if (nk > 6 && i % nk == 4) {
        temp = _subWord(temp);
      }
      w[i] = (w[i - nk] ^ temp) & 0xffffffff;
    }
    _roundKeys = w;
  }

  late final int _rounds;
  late final List<int> _roundKeys;

  Uint8List encryptBlock(Uint8List input) {
    final List<int> s = List<int>.filled(16, 0);
    for (int c = 0; c < 4; c++) {
      final int word = _roundKeys[c];
      s[c * 4] = input[c * 4] ^ ((word >> 24) & 0xff);
      s[c * 4 + 1] = input[c * 4 + 1] ^ ((word >> 16) & 0xff);
      s[c * 4 + 2] = input[c * 4 + 2] ^ ((word >> 8) & 0xff);
      s[c * 4 + 3] = input[c * 4 + 3] ^ (word & 0xff);
    }
    for (int round = 1; round <= _rounds; round++) {
      for (int i = 0; i < 16; i++) {
        s[i] = _sbox[s[i]];
      }
      _shiftRows(s);
      if (round != _rounds) _mixColumns(s);
      for (int c = 0; c < 4; c++) {
        final int word = _roundKeys[round * 4 + c];
        s[c * 4] ^= (word >> 24) & 0xff;
        s[c * 4 + 1] ^= (word >> 16) & 0xff;
        s[c * 4 + 2] ^= (word >> 8) & 0xff;
        s[c * 4 + 3] ^= word & 0xff;
      }
    }
    return Uint8List.fromList(s);
  }

  static void _shiftRows(List<int> s) {
    final int r1c0 = s[1];
    s[1] = s[5];
    s[5] = s[9];
    s[9] = s[13];
    s[13] = r1c0;

    final int r2c0 = s[2];
    final int r2c1 = s[6];
    s[2] = s[10];
    s[6] = s[14];
    s[10] = r2c0;
    s[14] = r2c1;

    final int r3c0 = s[3];
    final int r3c1 = s[7];
    final int r3c2 = s[11];
    s[3] = s[15];
    s[7] = r3c0;
    s[11] = r3c1;
    s[15] = r3c2;
  }

  static void _mixColumns(List<int> s) {
    for (int c = 0; c < 4; c++) {
      final int i = c * 4;
      final int a0 = s[i];
      final int a1 = s[i + 1];
      final int a2 = s[i + 2];
      final int a3 = s[i + 3];
      s[i] = _xtime(a0) ^ (_xtime(a1) ^ a1) ^ a2 ^ a3;
      s[i + 1] = a0 ^ _xtime(a1) ^ (_xtime(a2) ^ a2) ^ a3;
      s[i + 2] = a0 ^ a1 ^ _xtime(a2) ^ (_xtime(a3) ^ a3);
      s[i + 3] = (_xtime(a0) ^ a0) ^ a1 ^ a2 ^ _xtime(a3);
    }
  }

  static int _xtime(int value) {
    final int shifted = (value << 1) & 0xff;
    return shifted ^ (value & 0x80 != 0 ? 0x1b : 0);
  }

  static int _rotWord(int word) {
    return ((word << 8) | ((word >> 24) & 0xff)) & 0xffffffff;
  }

  static int _subWord(int word) {
    return (_sbox[(word >> 24) & 0xff] << 24) |
        (_sbox[(word >> 16) & 0xff] << 16) |
        (_sbox[(word >> 8) & 0xff] << 8) |
        _sbox[word & 0xff];
  }

  static const List<int> _sbox = <int>[
    0x63, 0x7c, 0x77, 0x7b, 0xf2, 0x6b, 0x6f, 0xc5, 0x30, 0x01, 0x67, 0x2b,
    0xfe, 0xd7, 0xab, 0x76, 0xca, 0x82, 0xc9, 0x7d, 0xfa, 0x59, 0x47, 0xf0,
    0xad, 0xd4, 0xa2, 0xaf, 0x9c, 0xa4, 0x72, 0xc0, 0xb7, 0xfd, 0x93, 0x26,
    0x36, 0x3f, 0xf7, 0xcc, 0x34, 0xa5, 0xe5, 0xf1, 0x71, 0xd8, 0x31, 0x15,
    0x04, 0xc7, 0x23, 0xc3, 0x18, 0x96, 0x05, 0x9a, 0x07, 0x12, 0x80, 0xe2,
    0xeb, 0x27, 0xb2, 0x75, 0x09, 0x83, 0x2c, 0x1a, 0x1b, 0x6e, 0x5a, 0xa0,
    0x52, 0x3b, 0xd6, 0xb3, 0x29, 0xe3, 0x2f, 0x84, 0x53, 0xd1, 0x00, 0xed,
    0x20, 0xfc, 0xb1, 0x5b, 0x6a, 0xcb, 0xbe, 0x39, 0x4a, 0x4c, 0x58, 0xcf,
    0xd0, 0xef, 0xaa, 0xfb, 0x43, 0x4d, 0x33, 0x85, 0x45, 0xf9, 0x02, 0x7f,
    0x50, 0x3c, 0x9f, 0xa8, 0x51, 0xa3, 0x40, 0x8f, 0x92, 0x9d, 0x38, 0xf5,
    0xbc, 0xb6, 0xda, 0x21, 0x10, 0xff, 0xf3, 0xd2, 0xcd, 0x0c, 0x13, 0xec,
    0x5f, 0x97, 0x44, 0x17, 0xc4, 0xa7, 0x7e, 0x3d, 0x64, 0x5d, 0x19, 0x73,
    0x60, 0x81, 0x4f, 0xdc, 0x22, 0x2a, 0x90, 0x88, 0x46, 0xee, 0xb8, 0x14,
    0xde, 0x5e, 0x0b, 0xdb, 0xe0, 0x32, 0x3a, 0x0a, 0x49, 0x06, 0x24, 0x5c,
    0xc2, 0xd3, 0xac, 0x62, 0x91, 0x95, 0xe4, 0x79, 0xe7, 0xc8, 0x37, 0x6d,
    0x8d, 0xd5, 0x4e, 0xa9, 0x6c, 0x56, 0xf4, 0xea, 0x65, 0x7a, 0xae, 0x08,
    0xba, 0x78, 0x25, 0x2e, 0x1c, 0xa6, 0xb4, 0xc6, 0xe8, 0xdd, 0x74, 0x1f,
    0x4b, 0xbd, 0x8b, 0x8a, 0x70, 0x3e, 0xb5, 0x66, 0x48, 0x03, 0xf6, 0x0e,
    0x61, 0x35, 0x57, 0xb9, 0x86, 0xc1, 0x1d, 0x9e, 0xe1, 0xf8, 0x98, 0x11,
    0x69, 0xd9, 0x8e, 0x94, 0x9b, 0x1e, 0x87, 0xe9, 0xce, 0x55, 0x28, 0xdf,
    0x8c, 0xa1, 0x89, 0x0d, 0xbf, 0xe6, 0x42, 0x68, 0x41, 0x99, 0x2d, 0x0f,
    0xb0, 0x54, 0xbb, 0x16,
  ];
}
