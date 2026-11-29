import 'package:flutter/foundation.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:material_ui/material_ui.dart';

/// Reads text aloud with the device voice (language set per button). Works offline when the
/// device has an English voice installed. Free for everyone.
class SpeakButton extends StatefulWidget {
  const SpeakButton({
    super.key,
    required this.text,
    this.language = 'en-US',
    this.size = 24,
    this.label,
  });
  final String text;
  final double size;
  final String language;
  final String? label;

  @override
  State<SpeakButton> createState() => _SpeakButtonState();
}

class _SpeakButtonState extends State<SpeakButton> {
  static FlutterTts? _tts;

  Future<void> _speak() async {
    if (kIsWeb) return;
    final tts = _tts ??= FlutterTts();
    try {
      await tts.stop();
      await tts.setLanguage(widget.language);
      await tts.setSpeechRate(0.4);
      await tts.speak(widget.text);
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context) {
    return IconButton(
      iconSize: widget.size,
      tooltip: widget.label,
      icon: const Icon(Icons.volume_up_outlined),
      onPressed: _speak,
    );
  }
}
