# Keep rules for the release build (R8 / ProGuard).

# The Flutter engine and its embedding talk to the host through reflection.
-keep class io.flutter.** { *; }
-keep class io.flutter.plugin.** { *; }
-keep class io.flutter.embedding.** { *; }
-dontwarn io.flutter.**

# Plugins register themselves through the generated plugin registrant.
-keep class * implements io.flutter.embedding.engine.plugins.FlutterPlugin { *; }

# Annotations and signatures used by the plugins at runtime.
-keepattributes *Annotation*
-keepattributes Signature
-keepattributes InnerClasses
-keepattributes EnclosingMethod

# Keep the platform channel handlers of the bundled plugins.
-keep class com.fluttercandies.** { *; }
-keep class dev.fluttercommunity.plus.** { *; }
-keep class com.llfbandit.** { *; }
-keep class com.creativemindssolutions.** { *; }
-keep class net.jonhanson.** { *; }

# Silent warnings from optional AndroidX classes that the app never uses.
-dontwarn androidx.**

# background_downloader keeps task state in its own classes and restores it
# after a process restart.
-keep class com.bbflight.background_downloader.** { *; }
-dontwarn com.bbflight.background_downloader.**

# flutter_local_notifications reads the action and channel models by name.
-keep class com.dexterous.flutterlocalnotifications.** { *; }
-keep class com.google.gson.** { *; }
-dontwarn com.google.gson.**

# WorkManager runs the periodic chapter check in a background Flutter engine.
-keep class dev.fluttercommunity.workmanager.** { *; }
-dontwarn dev.fluttercommunity.workmanager.**
-keep class androidx.work.** { *; }
-dontwarn androidx.work.**

# image_cropper (uCrop) and image_picker reflection.
-keep class com.yalantis.ucrop.** { *; }
-dontwarn com.yalantis.ucrop.**
-keep class vn.hunghd.flutter.plugins.imagecropper.** { *; }

# flutter_secure_storage uses Android Keystore classes by name.
-keep class com.it_nomads.fluttersecurestorage.** { *; }

# Google Sign-In (Credential Manager) keeps its own consumer rules; silence
# optional Play Core references that the app never calls.
-dontwarn com.google.android.play.core.**
