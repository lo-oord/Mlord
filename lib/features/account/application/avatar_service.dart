import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_image_compress/flutter_image_compress.dart';
import 'package:image_cropper/image_cropper.dart';
import 'package:image_picker/image_picker.dart';

import '../domain/auth_repository.dart';

/// Picks an image from the gallery, crops it as a circle, then compresses it
/// to 256x256 JPEG below 70 KB so the data URL stays under 100 KB.
class AvatarService {
  const AvatarService();

  static const int _maxBytes = 70 * 1024;

  Future<Uint8List?> pickAndPrepare({required String cropTitle}) async {
    final XFile? picked;
    try {
      picked = await ImagePicker().pickImage(
        source: ImageSource.gallery,
        maxWidth: 1600,
        maxHeight: 1600,
        imageQuality: 95,
      );
    } on PlatformException catch (error) {
      if (error.code.contains('denied') || error.code.contains('permission')) {
        throw const AuthFailure('permission');
      }
      throw const AuthFailure('picker_failed');
    } on Object {
      throw const AuthFailure('picker_failed');
    }
    if (picked == null) return null;

    final CroppedFile? cropped;
    try {
      cropped = await ImageCropper().cropImage(
        sourcePath: picked.path,
        aspectRatio: const CropAspectRatio(ratioX: 1, ratioY: 1),
        maxWidth: 256,
        maxHeight: 256,
        compressFormat: ImageCompressFormat.jpg,
        compressQuality: 88,
        uiSettings: <PlatformUiSettings>[
          AndroidUiSettings(
            toolbarTitle: cropTitle,
            lockAspectRatio: true,
            initAspectRatio: CropAspectRatioPreset.square,
            cropStyle: CropStyle.circle,
            hideBottomControls: false,
          ),
          IOSUiSettings(title: cropTitle, aspectRatioLockEnabled: true),
        ],
      );
    } on PlatformException catch (error) {
      if (error.code.contains('denied') || error.code.contains('permission')) {
        throw const AuthFailure('permission');
      }
      throw const AuthFailure('crop_failed');
    } on Object {
      throw const AuthFailure('crop_failed');
    }
    if (cropped == null) return null;

    try {
      final Uint8List source = await File(cropped.path).readAsBytes();
      Uint8List result = await FlutterImageCompress.compressWithList(
        source,
        minWidth: 256,
        minHeight: 256,
        quality: 82,
        format: CompressFormat.jpeg,
      );
      for (final int quality in <int>[70, 60, 50, 40, 30]) {
        if (result.length <= _maxBytes) break;
        result = await FlutterImageCompress.compressWithList(
          source,
          minWidth: 256,
          minHeight: 256,
          quality: quality,
          format: CompressFormat.jpeg,
        );
      }
      if (result.length > _maxBytes) {
        throw const AuthFailure('photo_too_large');
      }
      return result;
    } on AuthFailure {
      rethrow;
    } on Object {
      throw const AuthFailure('photo_failed');
    }
  }
}
