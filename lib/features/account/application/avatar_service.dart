import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/services.dart';
import 'package:flutter_image_compress/flutter_image_compress.dart';
import 'package:image_cropper/image_cropper.dart';
import 'package:image_picker/image_picker.dart';

import '../domain/auth_repository.dart';

/// Picks an image from the gallery, crops it as a circle, then compresses it
/// to about 512x512 JPEG below 300 KB.
class AvatarService {
  const AvatarService();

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
        maxWidth: 512,
        maxHeight: 512,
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
        minWidth: 512,
        minHeight: 512,
        quality: 82,
        format: CompressFormat.jpeg,
      );
      for (final int quality in <int>[70, 60, 50, 40]) {
        if (result.length <= 300 * 1024) break;
        result = await FlutterImageCompress.compressWithList(
          source,
          minWidth: 512,
          minHeight: 512,
          quality: quality,
          format: CompressFormat.jpeg,
        );
      }
      if (result.length > 1024 * 1024) {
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
