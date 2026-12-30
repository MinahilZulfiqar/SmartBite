import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';

/// Lets the person choose a photo and gives back a smaller copy of it, or null
/// if they changed their mind. A phone photo of 4 to 8 MB usually becomes less
/// than 0.5 MB, so it loads fast on mobile data.
///
/// It is a provider so tests can replace it, because they have no gallery.
final pickPhotoProvider = Provider<Future<Uint8List?> Function()>(
  (ref) => () async {
    final file = await ImagePicker().pickImage(
      source: ImageSource.gallery,
      maxWidth: 1600,
      maxHeight: 1600,
      imageQuality: 80,
      requestFullMetadata: false, // we do not need extra photo information
    );
    return file?.readAsBytes();
  },
);

/// Takes or chooses a photo of a printed menu and gives back where it is on the
/// phone, or null if they changed their mind. It stays bigger and sharper than
/// a dish photo, because small letters must be readable. It is not uploaded.
final pickMenuPhotoProvider = Provider<Future<String?> Function(ImageSource)>(
  (ref) => (source) async {
    final file = await ImagePicker().pickImage(
      source: source,
      maxWidth: 3500,
      maxHeight: 3500,
      imageQuality: 95,
      requestFullMetadata: false,
    );
    return file?.path;
  },
);
