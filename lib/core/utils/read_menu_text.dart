import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_mlkit_text_recognition/google_mlkit_text_recognition.dart';

/// Reads the text in a photo. This happens on the phone, so it needs no
/// internet and the photo is not sent anywhere. It works on Android and iOS,
/// not in Chrome.
///
/// It is a provider so tests can replace it, because they have no ML Kit.
final readMenuTextProvider = Provider<Future<String> Function(String path)>(
  (ref) => (path) async {
    final reader = TextRecognizer(); // reads English letters and numbers
    try {
      final result = await reader.processImage(InputImage.fromFilePath(path));
      return result.text;
    } finally {
      await reader.close(); // frees the memory, also after an error
    }
  },
);

/// True when a photo gave so little text that it is probably blurry, dark or
/// not a menu. Spaces and signs do not count, only letters and numbers.
bool isTooLittleText(String text) =>
    RegExp(r'[A-Za-z0-9]').allMatches(text).length < 30;
