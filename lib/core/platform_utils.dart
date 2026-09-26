import 'package:flutter/foundation.dart';
import 'package:image_picker/image_picker.dart';
import 'package:image/image.dart' as img_pkg;
import 'package:firebase_storage/firebase_storage.dart';

class PlatformUtils {
  /// Cross-platform image picker that returns raw Uint8List bytes.
  /// Eliminates dependency on dart:io File.
  static Future<Uint8List?> pickImageCrossplatform({
    required ImageSource source,
    double maxWidth = 1024,
    int quality = 85,
  }) async {
    try {
      final ImagePicker picker = ImagePicker();
      final XFile? xFile = await picker.pickImage(
        source: source,
        maxWidth: maxWidth,
        imageQuality: quality,
      );

      if (xFile == null) return null;

      final Uint8List rawBytes = await xFile.readAsBytes();
      return compressImageBytes(rawBytes, maxWidth: maxWidth.toInt(), quality: quality);
    } catch (e) {
      debugPrint('Error picking image: $e');
      return null;
    }
  }

  /// Compress image bytes safely without dart:io.
  static Uint8List compressImageBytes(
    Uint8List inputBytes, {
    int maxWidth = 1024,
    int quality = 85,
  }) {
    try {
      final img_pkg.Image? decodedImage = img_pkg.decodeImage(inputBytes);
      if (decodedImage == null) return inputBytes;

      img_pkg.Image resizedImage = decodedImage;
      if (decodedImage.width > maxWidth) {
        resizedImage = img_pkg.copyResize(decodedImage, width: maxWidth);
      }

      final List<int> compressed = img_pkg.encodeJpg(resizedImage, quality: quality);
      return Uint8List.fromList(compressed);
    } catch (e) {
      debugPrint('Compression error in PlatformUtils: $e');
      return inputBytes;
    }
  }

  /// Uploads Uint8List bytes to Firebase Storage.
  /// Uses putData() which is fully compatible with Flutter Web and Native.
  static Future<String> uploadBytesToStorage({
    required String storagePath,
    required Uint8List bytes,
    String contentType = 'image/jpeg',
  }) async {
    final storageRef = FirebaseStorage.instance.ref().child(storagePath);
    final uploadTask = await storageRef.putData(
      bytes,
      SettableMetadata(contentType: contentType),
    );
    return await uploadTask.ref.getDownloadURL();
  }
}
