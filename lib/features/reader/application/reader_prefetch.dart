import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/storage/source_image_provider.dart';
import '../domain/reader_page.dart';
import 'reader_aspect_cache.dart';

/// Warms the image cache around the reading position and learns real sizes.
///
/// Only the window around the current page is kept: pages farther than six
/// positions are dropped from the queue and their listeners are removed, so
/// a jump to a saved place never downloads pages from the top of the chapter.
/// The image provider is the same [ResizeImage] the page widget uses, so a
/// warmed image is a cache hit instead of a second download.
class ReaderPrefetch {
  ReaderPrefetch(this._aspects, {this.maxConcurrent = 4});

  final ReaderAspectCache _aspects;
  final int maxConcurrent;

  final Set<String> _done = <String>{};
  final List<_Job> _waiting = <_Job>[];
  final Map<String, _Job> _running = <String, _Job>{};
  int _generation = 0;

  /// Starts warming [pages], already ordered from nearest to farthest.
  void focus({
    required BuildContext context,
    required ImageConfiguration configuration,
    required List<ReaderPage> pages,
    required int Function(ReaderPage page) memWidthOf,
  }) {
    final int generation = ++_generation;
    final Set<String> wanted = <String>{
      for (final ReaderPage page in pages) page.url,
    };

    // Drop queued pages that left the window.
    _waiting.removeWhere((_Job job) => !wanted.contains(job.url));
    final Set<String> waiting = <String>{
      for (final _Job job in _waiting) job.url,
    };

    // Stop listening to running requests that left the window.
    final List<_Job> cancelled = <_Job>[];
    _running.forEach((String url, _Job job) {
      if (!wanted.contains(url)) {
        job.cancelled = true;
        cancelled.add(job);
      }
    });
    for (final _Job job in cancelled) {
      _running.remove(job.url);
      job.cancel();
    }

    for (final ReaderPage page in pages) {
      final String url = page.url;
      if (_done.contains(url) || waiting.contains(url) || _running.containsKey(url)) {
        continue;
      }
      waiting.add(url);
      final _Job job = _Job(
        url: url,
        headers: page.headers,
        context: context,
        configuration: configuration,
        memWidth: memWidthOf(page),
        generation: generation,
      );
      _waiting.add(job);
    }
    _pump();
  }

  void _pump() {
    while (_running.length < maxConcurrent && _waiting.isNotEmpty) {
      final _Job job = _waiting.removeAt(0);
      if (job.generation != _generation) continue;
      _running[job.url] = job;
      unawaited(
        _run(job).whenComplete(() {
          if (identical(_running[job.url], job)) _running.remove(job.url);
          _pump();
        }),
      );
    }
  }

  ImageProvider<Object> _providerFor(_Job job) {
    final ImageProvider<Object> base = sourcePageProvider(
      url: job.url,
      headers: job.headers,
    );
    return ResizeImage.resizeIfNeeded(job.memWidth, null, base);
  }

  Future<void> _run(_Job job) async {
    if (job.cancelled) return;
    final ImageProvider<Object> provider = _providerFor(job);
    bool cached = false;
    try {
      if (job.context.mounted) {
        await precacheImage(
          provider,
          job.context,
          onError: (Object error, StackTrace? stack) {},
        );
        cached = true;
      }
    } on Object {
      cached = false;
    }
    if (job.cancelled) return;
    if (!cached) {
      // Fall back to a plain stream resolve when the widget context is gone.
      final Completer<bool> done = Completer<bool>();
      final ImageStream stream = provider.resolve(job.configuration);
      late final ImageStreamListener listener;
      listener = ImageStreamListener(
        (ImageInfo info, bool synchronous) {
          _remember(job.url, info);
          if (!done.isCompleted) done.complete(true);
        },
        onError: (Object error, StackTrace? stack) {
          if (!done.isCompleted) done.complete(false);
        },
      );
      job.bind(stream, listener);
      stream.addListener(listener);
      await done.future.timeout(
        const Duration(seconds: 25),
        onTimeout: () => false,
      );
      job.cancel();
      return;
    }

    // The decoded image is now in the cache. Resolve it once synchronously to
    // read its real width and height, which fixes the layout of the page.
    final ImageStream stream = provider.resolve(job.configuration);
    final Completer<void> info = Completer<void>();
    late final ImageStreamListener listener;
    listener = ImageStreamListener(
      (ImageInfo image, bool synchronous) {
        _remember(job.url, image);
        if (!info.isCompleted) info.complete();
      },
      onError: (Object error, StackTrace? stack) {
        if (!info.isCompleted) info.complete();
      },
    );
    job.bind(stream, listener);
    stream.addListener(listener);
    await info.future.timeout(
      const Duration(seconds: 5),
      onTimeout: () {},
    );
    job.cancel();
  }

  void _remember(String url, ImageInfo info) {
    final double aspect = info.image.width / info.image.height;
    _aspects.remember(url, aspect);
    _done.add(url);
  }
}

class _Job {
  _Job({
    required this.url,
    this.headers,
    required this.context,
    required this.configuration,
    required this.memWidth,
    required this.generation,
  });

  final String url;
  final Map<String, String>? headers;
  final BuildContext context;
  final ImageConfiguration configuration;
  final int memWidth;
  final int generation;
  bool cancelled = false;
  ImageStream? _stream;
  ImageStreamListener? _listener;

  void bind(ImageStream stream, ImageStreamListener listener) {
    _stream = stream;
    _listener = listener;
  }

  void cancel() {
    final ImageStreamListener? listener = _listener;
    if (listener != null) _stream?.removeListener(listener);
    _listener = null;
    _stream = null;
  }
}

final Provider<ReaderPrefetch> readerPrefetchProvider =
    Provider<ReaderPrefetch>(
      (Ref ref) => ReaderPrefetch(ref.watch(readerAspectCacheProvider)),
    );
