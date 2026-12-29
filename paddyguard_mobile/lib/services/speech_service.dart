import 'package:flutter/foundation.dart';
import 'package:flutter_tts/flutter_tts.dart';

enum SpeakOutcome { started, voiceMissing, failed }

/// Reads advice aloud with the phone's own text-to-speech voices
/// (Google TTS on most Android phones). Works offline once the Sinhala /
/// Tamil voice data is on the phone.
///
/// [speakingKey] says which text is playing, so its button can show "Stop".
class SpeechService extends ChangeNotifier {
  final _tts = FlutterTts();
  String? _speakingKey;

  String? get speakingKey => _speakingKey;

  /// Voice tags to try for each app language, best first.
  static const _voices = {
    'si': ['si-LK', 'si'],
    'ta': ['ta-LK', 'ta-IN', 'ta'],
    'en': ['en-GB', 'en-US', 'en-IN', 'en'],
  };

  Future<void>? _initFuture;

  /// Starts the speech engine early (call at app start) so the first tap
  /// on "Listen" does not wait for it.
  Future<void> warmUp() => _initFuture ??= _init();

  Future<void> _init() async {
    // Slower than normal: easier to follow for older listeners.
    await _tts.setSpeechRate(0.42);
    _tts.setCompletionHandler(_done);
    _tts.setCancelHandler(_done);
    _tts.setErrorHandler((_) => _done());
    try {
      _allVoices = await _tts.getVoices as List<dynamic>?;
    } catch (_) {}
  }

  List<dynamic>? _allVoices;

  /// Voice chosen for each language, found once and then reused.
  final Map<String, Map<String, String>?> _voiceCache = {};
  String? _currentLang;

  void _done() {
    if (_speakingKey == null) return;
    _speakingKey = null;
    notifyListeners();
  }

  /// Picks an installed voice for [lang], preferring one that works
  /// offline (Google's "network" voices need internet and start slowly).
  Future<Map<String, String>?> _voiceFor(String lang) async {
    if (_voiceCache.containsKey(lang)) return _voiceCache[lang];
    Map<String, String>? found;
    final tags = _voices[lang] ?? const <String>[];
    final voices = (_allVoices ?? const [])
        .whereType<Map>()
        .map((v) => v.map((k, val) => MapEntry('$k', '$val')))
        .toList();
    for (final tag in tags) {
      final matches = voices
          .where((v) => (v['locale'] ?? '')
              .toLowerCase()
              .replaceAll('_', '-')
              .startsWith(tag.toLowerCase()))
          .toList();
      if (matches.isEmpty) continue;
      matches.sort((a, b) => _networkScore(a).compareTo(_networkScore(b)));
      final v = matches.first;
      found = {'name': v['name'] ?? '', 'locale': v['locale'] ?? tag};
      break;
    }
    if (found == null) {
      // Older engines do not list voices: fall back to language tags.
      for (final tag in tags) {
        final ok = await _tts.isLanguageAvailable(tag);
        if (ok == true || ok == 1) {
          found = {'name': '', 'locale': tag};
          break;
        }
      }
    }
    _voiceCache[lang] = found;
    return found;
  }

  /// 0 for offline voices, 1 for voices that need the network.
  static int _networkScore(Map<String, String> v) {
    final net = (v['network_required'] ?? '').toLowerCase();
    final name = (v['name'] ?? '').toLowerCase();
    return net == '1' || net == 'true' || name.contains('network') ? 1 : 0;
  }

  /// Speaks [text] in [lang]; a second call with the same [key] stops it.
  Future<SpeakOutcome> toggle(String key, String text, String lang) async {
    try {
      await warmUp();
      if (_speakingKey == key) {
        await stop();
        return SpeakOutcome.started;
      }
      if (_speakingKey != null) await _tts.stop();
      final voice = await _voiceFor(lang);
      if (voice == null) return SpeakOutcome.voiceMissing;
      if (_currentLang != lang) {
        if (voice['name']!.isNotEmpty) {
          await _tts.setVoice(voice);
        } else {
          await _tts.setLanguage(voice['locale']!);
        }
        _currentLang = lang;
      }
      _speakingKey = key;
      notifyListeners();
      final r = await _tts.speak(text);
      if (r != 1) {
        _done();
        return SpeakOutcome.failed;
      }
      return SpeakOutcome.started;
    } catch (_) {
      _done();
      return SpeakOutcome.failed;
    }
  }

  Future<void> stop() async {
    try {
      await _tts.stop();
    } catch (_) {}
    _done();
  }

  /// Stops only if [key] is the text playing (used when a screen closes).
  Future<void> stopIf(String key) async {
    if (_speakingKey == key) await stop();
  }

  @override
  void dispose() {
    _tts.stop();
    super.dispose();
  }
}
