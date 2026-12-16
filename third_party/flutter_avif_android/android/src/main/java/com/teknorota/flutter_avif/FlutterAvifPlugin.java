package com.teknorota.flutter_avif;

import io.flutter.embedding.engine.plugins.FlutterPlugin;

/**
 * Empty Android plugin shell. The decoding code is Dart FFI against libflutter_avif.so,
 * which is packaged from jniLibs. No native method channel is used.
 */
public class FlutterAvifPlugin implements FlutterPlugin {
  @Override
  public void onAttachedToEngine(FlutterPluginBinding binding) {}

  @Override
  public void onDetachedFromEngine(FlutterPluginBinding binding) {}
}
