import 'dart:typed_data';

import 'package:image_picker/image_picker.dart';

/// A photo the seller chose, ready to upload.
class PickedPhoto {
  const PickedPhoto({required this.bytes, required this.extension, required this.mimeType});

  final Uint8List bytes;

  /// `jpg`, `png` or `webp`.
  final String extension;
  final String mimeType;
}

/// Asks the seller for a photo (the gallery, or a file on the web). Behind an interface so the repositories and their
/// tests never open a system dialog.
abstract interface class PhotoPicker {
  /// Null when the seller cancels.
  Future<PickedPhoto?> pick();
}

class ImagePickerPhotoPicker implements PhotoPicker {
  @override
  Future<PickedPhoto?> pick() async {
    final file = await ImagePicker().pickImage(source: ImageSource.gallery, maxWidth: 1600, imageQuality: 85);
    if (file == null) return null;
    final name = file.name.toLowerCase();
    final (extension, mime) = switch (name.split('.').last) {
      'png' => ('png', 'image/png'),
      'webp' => ('webp', 'image/webp'),
      _ => ('jpg', 'image/jpeg'),
    };
    return PickedPhoto(bytes: await file.readAsBytes(), extension: extension, mimeType: mime);
  }
}
