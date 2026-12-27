import 'package:google_mlkit_translation/google_mlkit_translation.dart';

/// Small on-device translator (about 30 MB per language).
abstract class QuickTranslator {
  Future<String?> translate(String text, String from, String to);
}

class MlKitQuickTranslator implements QuickTranslator {
  /// Downloads language packs ahead of time, so translation works offline.
  Future<void> prepare(List<String> codes) async {
    final manager = OnDeviceTranslatorModelManager();
    for (final code in codes) {
      if (!await manager.isModelDownloaded(code)) {
        await manager.downloadModel(code, isWifiRequired: false);
      }
    }
  }

  @override
  Future<String?> translate(String text, String from, String to) async {
    final source = BCP47Code.fromRawValue(from);
    final target = BCP47Code.fromRawValue(to);
    if (source == null || target == null) return null;
    final translator = OnDeviceTranslator(
      sourceLanguage: source,
      targetLanguage: target,
    );
    try {
      return await translator.translateText(text);
    } finally {
      await translator.close();
    }
  }
}
