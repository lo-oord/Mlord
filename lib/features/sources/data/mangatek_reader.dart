import 'dart:convert';
import 'dart:isolate';
import 'dart:typed_data';

import 'package:crypto/crypto.dart';

import 'aes_gcm.dart';

/// One rotating pair of reader secrets of MangaTek: the proof salt and the
/// overlay seed (N0). They change with each build of the reader script.
class MangaTekReaderKeys {
  const MangaTekReaderKeys({required this.salt, required this.n0});

  final String salt;
  final String n0;
}

/// Pairs that were live when the reader script was last checked. They are
/// tried first, before the reader script is downloaded and scanned.
const List<MangaTekReaderKeys> mangatekKnownKeys = <MangaTekReaderKeys>[
  MangaTekReaderKeys(
    salt: '137d078c1fc620cff2e95d84b27c4071025ceca97c6cd2d5',
    n0: 'e91b15464ead5c0d383d06cad34bc40066e0237b34586316',
  ),
  MangaTekReaderKeys(
    salt: '1ac6ae94866f127f1c6238a63fe31d9ffcaa01e44cb11185',
    n0: '563d0546c0b6bd0d15b66c61fe725c2b00d74d4bb200d14d',
  ),
  MangaTekReaderKeys(
    salt: '56f651f0d98c2732253f6a94b29cf0091ffb1c5b4f3bf747',
    n0: '369436543a9ef136e903055581da0a952d946a694968660b',
  ),
  MangaTekReaderKeys(
    salt: 'cc9544a33ccbc953b9e7546c9b134524f3c3a06e81d392f0',
    n0: '2435eb747e78f582e781909ebbfc14826e4f3954b4268850',
  ),
  MangaTekReaderKeys(
    salt: 'ef771d5a42fb528b6dfde4b3948d465008fa971aa81bee44',
    n0: '1235018d44c15445b1741805c8de4a35a17338bd04cc565d',
  ),
];

String mangatekHexSha256(String value) {
  return sha256.convert(utf8.encode(value)).toString();
}

List<int> _sha256Bytes(String value) {
  return sha256.convert(utf8.encode(value)).bytes;
}

String mangatekProof(String salt, String token, String chapterId) {
  return mangatekHexSha256('$salt|$token|$chapterId');
}

String mangatekEsid(String readerSeed) {
  return mangatekHexSha256('esid|$readerSeed').substring(0, 8);
}

String _base36(int value) {
  if (value == 0) return '0';
  const String digits = '0123456789abcdefghijklmnopqrstuvwxyz';
  int current = value;
  final StringBuffer out = StringBuffer();
  while (current > 0) {
    out.write(digits[current % 36]);
    current ~/= 36;
  }
  return out.toString().split('').reversed.join();
}

int _leadingZeroBits(List<int> bytes) {
  int bits = 0;
  for (final int byte in bytes) {
    if (byte == 0) {
      bits += 8;
      continue;
    }
    int mask = 0x80;
    while (mask > 0 && (byte & mask) == 0) {
      bits++;
      mask >>= 1;
    }
    return bits;
  }
  return bits;
}

/// Smallest base-36 counter whose SHA-256 digest of `<nonce>:<counter>` starts
/// with [bits] zero bits. Returns null when no answer is found.
String? mangatekSolvePow(String nonce, int bits, {int maxTries = 5000000}) {
  if (bits <= 0) return null;
  for (int counter = 0; counter < maxTries; counter++) {
    final String answer = _base36(counter);
    final List<int> digest = _sha256Bytes('$nonce:$answer');
    if (_leadingZeroBits(digest) >= bits) return answer;
  }
  return null;
}

Future<String?> mangatekSolvePowAsync(String nonce, int bits) {
  if (bits <= 0) return Future<String?>.value();
  return Isolate.run(() => mangatekSolvePow(nonce, bits));
}

Uint8List mangatekHexDecode(String hex) {
  final String clean = hex.trim();
  if (clean.isEmpty || clean.length.isOdd) {
    throw const FormatException('Bad hex string');
  }
  final Uint8List out = Uint8List(clean.length ~/ 2);
  for (int i = 0; i < out.length; i++) {
    out[i] = int.parse(clean.substring(i * 2, i * 2 + 2), radix: 16);
  }
  return out;
}

/// Decrypts "ivHex:cipherHex:tagHex" with a hex key (legacy overlay form).
String mangatekDecryptHexBlob(String blob, String keyHex) {
  final List<String> parts = blob.split(':');
  if (parts.length != 3) throw const FormatException('Bad overlay format');
  final List<int> plain = AesGcm.decrypt(
    key: mangatekHexDecode(keyHex),
    iv: mangatekHexDecode(parts[0]),
    ciphertext: mangatekHexDecode(parts[1]),
    tag: mangatekHexDecode(parts[2]),
  );
  return utf8.decode(plain);
}

Uint8List _base64UrlBytes(String value) {
  String text = value.replaceAll(RegExp(r'\s+'), '').replaceAll('-', '+');
  text = text.replaceAll('_', '/');
  while (text.length % 4 != 0) {
    text += '=';
  }
  return Uint8List.fromList(base64.decode(text));
}

/// Decrypts the version 3 overlay envelope: one version byte, then the
/// payload XORed with a SHA-256 keystream, then [tagLen][ivLen][tag][ct][iv].
String mangatekDecryptEnvelope({
  required String overlay,
  required String ks,
  required String readerSeed,
  required String token,
  required String chapterId,
}) {
  final Uint8List bytes = _base64UrlBytes(overlay);
  if (bytes.length < 2) throw const FormatException('Empty overlay');
  final int version = bytes[0];
  if (version != 3) {
    throw FormatException('Unsupported overlay version $version');
  }
  final Uint8List data = Uint8List.fromList(bytes.sublist(1));
  for (int start = 0; start < data.length; start += 32) {
    final List<int> block =
        _sha256Bytes('$readerSeed|v$version|$ks|${start ~/ 32}');
    final int end = start + 32 < data.length ? start + 32 : data.length;
    for (int i = start; i < end; i++) {
      data[i] = data[i] ^ block[i - start];
    }
  }
  if (data.length < 4) throw const FormatException('Short overlay header');
  final int tagLength = (data[0] << 8) | data[1];
  final int ivLength = (data[2] << 8) | data[3];
  if (tagLength <= 0 ||
      ivLength <= 0 ||
      4 + tagLength + ivLength > data.length) {
    throw const FormatException('Bad overlay lengths');
  }
  final Uint8List tag = data.sublist(4, 4 + tagLength);
  final Uint8List ciphertext =
      data.sublist(4 + tagLength, data.length - ivLength);
  final Uint8List iv = data.sublist(data.length - ivLength);
  final List<int> key =
      _sha256Bytes('$readerSeed|v$version|$ks|$token|$chapterId');
  final List<int> plain = AesGcm.decrypt(
    key: Uint8List.fromList(key),
    iv: iv,
    ciphertext: ciphertext,
    tag: tag,
  );
  return utf8.decode(plain);
}

/// Scans the obfuscated reader script for its rotating string table and
/// returns every salt / seed pair it contains. Returns an empty list when the
/// script has an unexpected shape.
List<MangaTekReaderKeys> mangatekKeysFromBundle(String source) {
  try {
    final _Rig? parsed = _rigParse(source);
    if (parsed == null) return const <MangaTekReaderKeys>[];
    final int count = parsed.entries.length;
    final List<String> decoded = <String>[
      for (final String entry in parsed.entries)
        _rigB64(entry, parsed.alphabet),
    ];
    final RegExp hex8 = RegExp(r'^[0-9a-f]{8}$', caseSensitive: false);
    final List<int> hexRaw = <int>[
      for (int i = 0; i < count; i++)
        if (hex8.hasMatch(decoded[i])) i,
    ];
    if (hexRaw.isEmpty) return const <MangaTekReaderKeys>[];
    final int pipeAt = source.indexOf('"|"');
    if (pipeAt < 0) return const <MangaTekReaderKeys>[];
    final _RigFunc? proof = _rigInnermost(parsed, pipeAt);
    if (proof == null) return const <MangaTekReaderKeys>[];
    final String proofBody = source.substring(proof.start, proof.bodyEnd);
    final Map<String, List<_RigDef>> proofScope = _rigScopeDefs(proofBody);
    final List<String> salts = <String>[];
    final List<String> seeds = <String>[];

    void harvest(
      String bodyText,
      Map<String, List<_RigDef>> scope,
      bool isProof,
    ) {
      for (final _RigGroup group in _rigGroups(bodyText)) {
        if (group.items.length < 6) continue;
        final List<List<int>> sets = <List<int>>[];
        final List<Map<int, String>> rotMaps = <Map<int, String>>[];
        bool broken = false;
        for (final _RigItem item in group.items) {
          final List<int> indexes = _rigResolve(
            parsed,
            item.name,
            item.a,
            item.b,
            scope,
            0,
          );
          if (indexes.isEmpty) {
            broken = true;
            break;
          }
          sets.add(indexes);
          final Map<int, String> rotMap = <int, String>{};
          for (final int index in indexes) {
            for (final int raw in hexRaw) {
              final int rot = (((raw - index) % count) + count) % count;
              rotMap.putIfAbsent(rot, () => decoded[raw]);
            }
          }
          rotMaps.add(rotMap);
        }
        if (broken) continue;
        for (final int firstIndex in sets[0]) {
          for (final int raw in hexRaw) {
            final int rot =
                (((raw - firstIndex) % count) + count) % count;
            bool ok = true;
            final StringBuffer value = StringBuffer();
            for (int p = 0; p < sets.length; p++) {
              final String? picked = rotMaps[p][rot];
              if (picked == null) {
                ok = false;
                break;
              }
              value.write(picked);
            }
            if (!ok) continue;
            final String candidate = value.toString();
            if (!RegExp(r'^[0-9a-f]{48}$', caseSensitive: false)
                .hasMatch(candidate)) {
              continue;
            }
            if (isProof) {
              if (!salts.contains(candidate)) salts.add(candidate);
            } else if (!seeds.contains(candidate)) {
              seeds.add(candidate);
            }
          }
        }
      }
    }

    harvest(proofBody, proofScope, true);
    final List<_RigGroup> all = _rigGroups(source);
    final Map<int, Map<String, List<_RigDef>>> scopeCache =
        <int, Map<String, List<_RigDef>>>{};
    int? minDepth;
    for (final _RigGroup group in all) {
      if (group.items.length < 6) continue;
      final int depth = _rigScopeDepth(parsed, group.start);
      if (minDepth == null || depth < minDepth) minDepth = depth;
    }
    for (final _RigGroup group in all) {
      if (group.items.length < 6) continue;
      if (_rigScopeDepth(parsed, group.start) > (minDepth ?? 0) + 1) {
        continue;
      }
      final int from = group.start - 4 < 0 ? 0 : group.start - 4;
      harvest(
        source.substring(from, group.end),
        _rigScopeFor(parsed, group.start, scopeCache),
        false,
      );
    }
    if (salts.isEmpty) return const <MangaTekReaderKeys>[];
    final List<String> n0s = <String>[];
    for (final String seed in seeds) {
      if (n0s.length >= 8) break;
      if (seed != salts[0]) n0s.add(seed);
    }
    final List<MangaTekReaderKeys> pairs = <MangaTekReaderKeys>[];
    for (int distance = 0; distance < 4 && pairs.length < 6; distance++) {
      for (int i = 0; i < salts.length && pairs.length < 6; i++) {
        for (int j = 0; j < n0s.length && pairs.length < 6; j++) {
          if (i + j == distance) {
            pairs.add(MangaTekReaderKeys(salt: salts[i], n0: n0s[j]));
          }
        }
      }
    }
    return pairs;
  } on Object {
    return const <MangaTekReaderKeys>[];
  }
}

// =============================== Bundle rig ===============================
// Port of the bundle string-table reader: locate the rotated string array,
// its decoder and the offset wrappers, then join the decoded pieces that
// form each secret.

class _Rig {
  _Rig({
    required this.entries,
    required this.defs,
    required this.decName,
    required this.offset,
    required this.alphabet,
    required this.funcs,
    required this.src,
  });

  final List<String> entries;
  final Map<String, List<_RigDef>> defs;
  final String decName;
  final double offset;
  final String alphabet;
  final List<_RigFunc> funcs;
  final String src;
}

class _RigFunc {
  const _RigFunc({
    required this.name,
    required this.start,
    required this.bodyStart,
    required this.bodyEnd,
  });

  final String name;
  final int start;
  final int bodyStart;
  final int bodyEnd;
}

class _RigDef {
  const _RigDef({required this.ps, required this.as, required this.callee});

  final List<String> ps;
  final List<String> as;
  final String callee;
}

class _RigItem {
  const _RigItem({required this.name, required this.a, required this.b});

  final String name;
  final int a;
  final int b;
}

class _RigGroup {
  _RigGroup({required this.start, required this.items});

  final int start;
  final List<_RigItem> items;
  int end = 0;
}

double _rigArith(String expr, Map<String, num> env) {
  final String replaced = expr.replaceAllMapped(
    RegExp(r'[A-Za-z_$][\w$]*'),
    (Match match) =>
        env.containsKey(match.group(0)) ? '${env[match.group(0)]}' : '0',
  );
  int i = 0;
  late double Function() num;

  double term() {
    double v = num();
    while (i < replaced.length) {
      final String c = replaced[i];
      if (c == '*') {
        i++;
        v *= num();
      } else if (c == '/') {
        i++;
        v /= num();
      } else {
        return v;
      }
    }
    return v;
  }

  double expr2() {
    double v = term();
    while (i < replaced.length) {
      final String c = replaced[i];
      if (c == '+') {
        i++;
        v += term();
      } else if (c == '-') {
        i++;
        v -= term();
      } else {
        return v;
      }
    }
    return v;
  }

  num = () {
    while (i < replaced.length && replaced[i] == ' ') {
      i++;
    }
    if (i < replaced.length) {
      final String c = replaced[i];
      if (c == '(') {
        i++;
        final double v = expr2();
        if (i < replaced.length && replaced[i] == ')') i++;
        return v;
      }
      if (c == '-') {
        i++;
        return -num();
      }
      if (c == '+') {
        i++;
        return num();
      }
    }
    final int start = i;
    while (i < replaced.length &&
        RegExp(r'[0-9.]').hasMatch(replaced[i])) {
      i++;
    }
    return double.tryParse(replaced.substring(start, i)) ?? 0;
  };

  final double out = expr2();
  return out.isFinite ? out : double.nan;
}

String _rigB64(String input, String alphabet) {
  final Map<String, int> map = <String, int>{};
  for (int i = 0; i < alphabet.length; i++) {
    map[alphabet[i]] = i;
  }
  final List<int> out = <int>[];
  BigInt acc = BigInt.zero;
  int bits = 0;
  for (int j = 0; j < input.length; j++) {
    final String ch = input[j];
    if (ch == '=') break;
    final int? v = map[ch];
    if (v == null) continue;
    acc = acc * BigInt.from(64) + BigInt.from(v);
    bits += 6;
    if (bits >= 8) {
      bits -= 8;
      final BigInt divisor = BigInt.one << bits;
      out.add((acc ~/ divisor % BigInt.from(256)).toInt());
      acc = acc % divisor;
    }
  }
  return String.fromCharCodes(out);
}

List<_RigFunc> _rigFindFunctions(String src) {
  final List<_RigFunc> out = <_RigFunc>[];
  final RegExp re =
      RegExp(r'(?:async\s+)?function\s+([A-Za-z_$][\w$]*)\s*\(');
  for (final RegExpMatch match in re.allMatches(src)) {
    final int bodyStart = src.indexOf('{', match.end);
    if (bodyStart < 0) continue;
    int depth = 0;
    int end = -1;
    String? str;
    for (int i = bodyStart; i < src.length; i++) {
      final String c = src[i];
      if (str != null) {
        if (c == '\\') {
          i++;
          continue;
        }
        if (c == str) str = null;
        continue;
      }
      if (c == '"' || c == "'" || c == '`') {
        str = c;
        continue;
      }
      if (c == '{') {
        depth++;
      } else if (c == '}') {
        depth--;
        if (depth == 0) {
          end = i + 1;
          break;
        }
      }
    }
    if (end < 0) continue;
    out.add(_RigFunc(
      name: match.group(1)!,
      start: match.start,
      bodyStart: bodyStart,
      bodyEnd: end,
    ));
  }
  return out;
}

_Rig? _rigParse(String src) {
  final RegExpMatch? rot =
      RegExp(r'\}\)\((\w+),[^;]{0,160}\);').firstMatch(src);
  if (rot == null) return null;
  final String arrayFn = rot.group(1)!;
  final int fnAt = src.indexOf('function $arrayFn(');
  if (fnAt < 0) return null;
  final int arrStart = src.indexOf('[', fnAt);
  final int arrEnd = src.indexOf(']', arrStart);
  if (arrStart < 0 || arrEnd < 0) return null;
  final String region = src.substring(arrStart, arrEnd + 1);
  final List<String> entries = <String>[];
  final RegExp entryRe = RegExp(r'"((?:[^"\\]|\\.)*)"');
  for (final RegExpMatch match in entryRe.allMatches(region)) {
    final String raw = match.group(1)!;
    try {
      entries.add(jsonDecode('"$raw"') as String);
    } on Object {
      entries.add(raw);
    }
  }
  if (entries.isEmpty) return null;
  final List<_RigFunc> funcs = _rigFindFunctions(src);
  String? decName;
  double offset = 0;
  String? alphabet;
  for (final _RigFunc func in funcs) {
    final String body = src.substring(func.bodyStart, func.bodyEnd);
    if (!body.contains('$arrayFn()')) continue;
    final RegExpMatch? off = RegExp(
      r'([A-Za-z_$][\w$]*)\s*=\s*\1\s*-\s*(\([^()]*\)|[-+*/()0-9]+)',
    ).firstMatch(body);
    if (off == null) continue;
    final RegExpMatch? alpha =
        RegExp(r'''["']([A-Za-z0-9+/=_-]{60,70})["']''').firstMatch(body);
    if (alpha == null) continue;
    decName = func.name;
    offset = _rigArith(off.group(2)!, <String, num>{});
    alphabet = alpha.group(1)!;
    break;
  }
  if (decName == null || alphabet == null) return null;
  final Map<String, List<_RigDef>> defs = <String, List<_RigDef>>{};
  final RegExp wrapperRe = RegExp(
    r'function\s+([A-Za-z_$][\w$]*)\s*\(([^)]*)\)\{return\s+([A-Za-z_$][\w$]*)\s*\(([^)]*)\)\}',
  );
  for (final RegExpMatch match in wrapperRe.allMatches(src)) {
    final String name = match.group(1)!;
    if (name == match.group(3)!) continue;
    final List<String> ps = match
        .group(2)!
        .split(',')
        .map((String part) => part.replaceAll(RegExp(r'\s+'), ''))
        .toList();
    final List<String> args = match
        .group(4)!
        .split(',')
        .map((String part) => part.replaceAll(RegExp(r'\s+'), ''))
        .toList();
    if (ps.length < 2 || args.length < 2) continue;
    defs.putIfAbsent(name, () => <_RigDef>[]).add(
          _RigDef(ps: ps, as: args, callee: match.group(3)!),
        );
  }
  return _Rig(
    entries: entries,
    defs: defs,
    decName: decName,
    offset: offset,
    alphabet: alphabet,
    funcs: funcs,
    src: src,
  );
}

List<int> _rigResolve(
  _Rig parsed,
  String name,
  num a,
  num b,
  Map<String, List<_RigDef>>? scope,
  int depth,
) {
  if (depth > 8) return const <int>[];
  final List<_RigDef> candidates = <_RigDef>[
    if (scope != null && scope[name] != null) ...scope[name]!,
    ...?parsed.defs[name],
  ];
  final List<int> out = <int>[];
  for (final _RigDef def in candidates) {
    final Map<String, num> env = <String, num>{};
    for (int p = 0; p < def.ps.length; p++) {
      env[def.ps[p]] = p == 0 ? a : b;
    }
    final double v0 = _rigArith(def.as[0], env);
    final double v1 = def.as.length > 1 ? _rigArith(def.as[1], env) : double.nan;
    if (def.callee == parsed.decName) {
      final double index = v0 - parsed.offset;
      if (index.isFinite) out.add(index.truncate());
    } else if (parsed.defs.containsKey(def.callee)) {
      out.addAll(
        _rigResolve(parsed, def.callee, v0, v1, scope, depth + 1),
      );
    }
  }
  return out;
}

Map<String, List<_RigDef>> _rigScopeDefs(String text) {
  final Map<String, List<_RigDef>> map = <String, List<_RigDef>>{};
  final RegExp re = RegExp(
    r'function\s+([A-Za-z_$][\w$]*)\s*\(([^)]*)\)\{return\s+([A-Za-z_$][\w$]*)\s*\(([^)]*)\)\}',
  );
  for (final RegExpMatch match in re.allMatches(text)) {
    final List<String> ps = match
        .group(2)!
        .split(',')
        .map((String part) => part.replaceAll(RegExp(r'\s+'), ''))
        .toList();
    final List<String> args = match
        .group(4)!
        .split(',')
        .map((String part) => part.replaceAll(RegExp(r'\s+'), ''))
        .toList();
    if (ps.length < 2 || args.length < 2) continue;
    map.putIfAbsent(match.group(1)!, () => <_RigDef>[]).add(
          _RigDef(ps: ps, as: args, callee: match.group(3)!),
        );
  }
  return map;
}

List<_RigGroup> _rigGroups(String text) {
  final List<_RigGroup> groups = <_RigGroup>[];
  _RigGroup? current;
  final RegExp re = RegExp(
    r'([A-Za-z_$][\w$]*)\s*\(\s*(-?\d+)\s*,\s*(-?\d+)\s*\)',
  );
  for (final RegExpMatch match in re.allMatches(text)) {
    final bool joined = current != null &&
        RegExp(r'^\s*\+\s*$').hasMatch(text.substring(current.end, match.start));
    if (!joined) {
      if (current != null && current.items.length >= 4) groups.add(current);
      current = _RigGroup(start: match.start, items: <_RigItem>[]);
    }
    current.items.add(
      _RigItem(
        name: match.group(1)!,
        a: int.parse(match.group(2)!),
        b: int.parse(match.group(3)!),
      ),
    );
    current.end = match.end;
  }
  if (current != null && current.items.length >= 4) groups.add(current);
  return groups;
}

_RigFunc? _rigInnermost(_Rig parsed, int position) {
  _RigFunc? best;
  for (final _RigFunc func in parsed.funcs) {
    if (func.start > position || func.bodyEnd <= position) continue;
    if (best == null || func.start > best.start) best = func;
  }
  return best;
}

int _rigScopeDepth(_Rig parsed, int position) {
  int depth = 0;
  for (final _RigFunc func in parsed.funcs) {
    if (func.start <= position && func.bodyEnd > position) depth++;
  }
  return depth;
}

Map<String, List<_RigDef>> _rigScopeFor(
  _Rig parsed,
  int position,
  Map<int, Map<String, List<_RigDef>>> cache,
) {
  final _RigFunc? owner = _rigInnermost(parsed, position);
  if (owner == null) return <String, List<_RigDef>>{};
  final Map<String, List<_RigDef>>? cached = cache[owner.start];
  if (cached != null) return cached;
  final Map<String, List<_RigDef>> defs =
      _rigScopeDefs(parsed.src.substring(owner.start, owner.bodyEnd));
  cache[owner.start] = defs;
  return defs;
}
