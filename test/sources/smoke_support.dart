import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;

/// Prints each step of a live source smoke test and fails at the end with
/// every step that did not pass.
class SmokeRun {
  final List<String> _failures = <String>[];

  Future<void> step(String name, Future<void> Function() body) async {
    final Stopwatch watch = Stopwatch()..start();
    try {
      await body();
      watch.stop();
      stdout.writeln('PASS $name (${watch.elapsedMilliseconds} ms)');
    } on Object catch (error) {
      watch.stop();
      _failures.add('$name: $error');
      stdout.writeln('FAIL $name (${watch.elapsedMilliseconds} ms): $error');
    }
  }

  void finish() {
    expect(_failures, isEmpty, reason: _failures.join('\n'));
  }
}

/// Requests the first page image with the source headers and checks that the
/// host returns 200 and an image content type.
Future<String> verifyImage({
  required String url,
  Map<String, String>? headers,
  http.Client? client,
}) async {
  final http.Client httpClient = client ?? http.Client();
  try {
    final http.Response response = await httpClient
        .get(Uri.parse(url), headers: headers)
        .timeout(const Duration(seconds: 30));
    if (response.statusCode != 200) {
      throw StateError('HTTP ${response.statusCode} for $url');
    }
    final String type =
        response.headers['content-type']?.toLowerCase().trim() ?? '';
    if (!type.startsWith('image/')) {
      throw StateError('Content-Type is "$type", not an image');
    }
    if (response.bodyBytes.isEmpty) {
      throw StateError('Empty image body');
    }
    return '$type ${response.bodyBytes.length} bytes';
  } finally {
    if (client == null) httpClient.close();
  }
}

void expectAscendingUnique(List<double> numbers) {
  expect(numbers, isNotEmpty, reason: 'no chapters');
  for (int i = 1; i < numbers.length; i++) {
    expect(
      numbers[i] > numbers[i - 1],
      isTrue,
      reason: 'chapters not strictly ascending at ${numbers[i - 1]} -> ${numbers[i]}',
    );
  }
}
