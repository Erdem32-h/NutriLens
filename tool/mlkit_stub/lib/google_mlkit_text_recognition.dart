// Used only by .github/workflows/ios-launch-check.yml.
//
// ML Kit's iOS pods exclude arm64 simulators, and iOS 26+ simulators are
// arm64, so the app cannot be linked for them. The launch check swaps the
// plugin for this one. It covers the API that NutritionOcrService uses and
// recognizes nothing. App builds keep the real plugin.
import 'dart:io';

enum TextRecognitionScript { latin }

class InputImage {
  InputImage.fromFile(File file);
}

class RecognizedText {
  const RecognizedText({required this.text});

  final String text;
}

class TextRecognizer {
  TextRecognizer({this.script = TextRecognitionScript.latin});

  final TextRecognitionScript script;

  Future<RecognizedText> processImage(InputImage inputImage) async =>
      const RecognizedText(text: '');

  Future<void> close() async {}
}
