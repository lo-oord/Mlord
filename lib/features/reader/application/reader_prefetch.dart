import 'dart:async';
import 'dart:io';

import 'package:cached_network_image/cached_network_image.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../domain/reader_page.dart';
import 'reader_aspect_cache.dart';

/// Warms the image cache three pages at a time and learns their real sizes.
///
/// A page that was warmed here already has its ratio in [ReaderAspectCache],
/// so its layout is exact when it becomes visible: no jump, no overlap.
class ReaderPrefetch {
  ReaderPrefetch(this._aspects, {this.maxConcurrent = 3});

  final ReaderAspectCache _aspects;
  final int maxConcurrent;

  final Set<String> _done = <String>{};
  final Set<String> _queued = <String>{};
  int _running = 0;
  final List<_Job> _waiting = <_Job>[];

  void warm(ImageConfiguration configuration, Iterable<ReaderPage> pages) {
    for (final ReaderPage page in pages) {
      final String url = page.url;
      if (_done.contains(url) || _queued.contains(url)) continue;
      _queued.add(url);
      _waiting.add(_Job(url, configuration));
    }
    _pump();
  }

  void _pump() {
    while (_running < maxConcurrent && _waiting.isNotEmpty) {
      final _Job job = _waiting.removeAt(0);
      _running++;
      unawaited(
        _run(job).whenComplete(() {
          _running--;
          _queued.remove(job.url);
          _pump();
        }),
      );
    }
  }

  Future<void> _run(_Job job) async {
    final String url = job.url;
    final ImageProvider<Object> provider = url.startsWith('/')
        ? FileImage(File(url))
        : CachedNetworkImageProvider(url);
    final Completer<void> done = Completer<void>();
    late final ImageStreamListener listener;
    listener = ImageStreamListener(
      (ImageInfo info, bool synchronous) {
        _aspects.remember(url, info.image.width / info.image.height);
        _done.add(url);
        if (!done.isCompleted) done.complete();
      },
      onError: (Object error, StackTrace? stack) {
        if (!done.isCompleted) done.complete();
      },
    );
    final ImageStream stream = provider.resolve(job.configuration);
    stream.addListener(listener);
    await done.future.timeout(const Duration(seconds: 25), onTimeout: () {});
    stream.removeListener(listener);
  }
}

class _Job {
  const _Job(this.url, this.configuration);

  final String url;
  final ImageConfiguration configuration;
}

final Provider<ReaderPrefetch> readerPrefetchProvider =
    Provider<ReaderPrefetch>(
      (Ref ref) => ReaderPrefetch(ref.watch(readerAspectCacheProvider)),
    );
