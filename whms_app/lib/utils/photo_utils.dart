import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:image/image.dart' as img;
import 'package:path_provider/path_provider.dart';
import 'package:path/path.dart' as p;

final _picker = ImagePicker();

/// Shows a bottom sheet to pick from camera or gallery, then compresses and
/// saves the image to the app documents directory. Returns the saved file path.
Future<String?> pickAndSavePhoto(BuildContext context) async {
  final source = await showModalBottomSheet<ImageSource>(
    context: context,
    builder: (ctx) => SafeArea(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          ListTile(
            leading: const Icon(Icons.camera_alt),
            title: const Text('Take Photo'),
            onTap: () => Navigator.pop(ctx, ImageSource.camera),
          ),
          ListTile(
            leading: const Icon(Icons.photo_library),
            title: const Text('Choose from Gallery'),
            onTap: () => Navigator.pop(ctx, ImageSource.gallery),
          ),
        ],
      ),
    ),
  );

  if (source == null) return null;

  final xFile = await _picker.pickImage(
    source: source,
    preferredCameraDevice: CameraDevice.rear,
    maxWidth: 1024,
    maxHeight: 1024,
    imageQuality: 85,
  );

  if (xFile == null) return null;

  // Compress further with image package and save to app docs
  final bytes = await xFile.readAsBytes();
  final decoded = img.decodeImage(bytes);
  if (decoded == null) return null;

  // Resize if either dimension exceeds 1024
  final resized = (decoded.width > 1024 || decoded.height > 1024)
      ? img.copyResize(decoded,
          width: decoded.width >= decoded.height ? 1024 : -1,
          height: decoded.height > decoded.width ? 1024 : -1)
      : decoded;

  final compressed = img.encodeJpg(resized, quality: 85);

  // Save to app documents directory
  final docsDir = await getApplicationDocumentsDirectory();
  final photosDir = Directory(p.join(docsDir.path, 'whms_photos'));
  if (!await photosDir.exists()) {
    await photosDir.create(recursive: true);
  }

  final fileName = 'photo_${DateTime.now().millisecondsSinceEpoch}.jpg';
  final savedFile = File(p.join(photosDir.path, fileName));
  await savedFile.writeAsBytes(compressed);

  return savedFile.path;
}

/// Converts a file at [filePath] to a base64-encoded string.
Future<String> imageToBase64(String filePath) async {
  final bytes = await File(filePath).readAsBytes();
  return base64Encode(bytes);
}

/// Returns the MIME type for common image extensions.
String getMimeType(String filePath) {
  final ext = p.extension(filePath).toLowerCase();
  return switch (ext) {
    '.png' => 'image/png',
    '.gif' => 'image/gif',
    '.webp' => 'image/webp',
    _ => 'image/jpeg',
  };
}
