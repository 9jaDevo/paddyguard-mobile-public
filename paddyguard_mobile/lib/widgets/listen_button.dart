import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/app_settings.dart';
import '../core/theme.dart';
import '../l10n/generated/app_localizations.dart';
import '../services/speech_service.dart';
import 'ui.dart';

/// "Listen" pill that reads [lines] aloud in the app language, and turns
/// into "Stop" while speaking. Speech stops when the button leaves the
/// screen (e.g. a sheet is closed).
class ListenButton extends StatefulWidget {
  /// Unique id for this text, e.g. "rice_blast/todo".
  final String speechKey;
  final List<String> lines;

  const ListenButton({super.key, required this.speechKey, required this.lines});

  @override
  State<ListenButton> createState() => _ListenButtonState();
}

class _ListenButtonState extends State<ListenButton> {
  late final SpeechService _speech;

  @override
  void initState() {
    super.initState();
    _speech = context.read<SpeechService>();
  }

  @override
  void dispose() {
    _speech.stopIf(widget.speechKey);
    super.dispose();
  }

  /// One sentence per line, so the voice pauses between points.
  String get _text => widget.lines
      .map((l) => l.trim())
      .where((l) => l.isNotEmpty)
      .map((l) => RegExp(r'[.!?।]$').hasMatch(l) ? l : '$l.')
      .join('\n');

  Future<void> _tap() async {
    final t = AppLocalizations.of(context);
    final lang = Localizations.localeOf(context).languageCode;
    final outcome = await _speech.toggle(widget.speechKey, _text, lang);
    if (!mounted) return;
    if (outcome == SpeakOutcome.voiceMissing) {
      final name = kLanguageNames[lang] ?? lang;
      await showPgConfirm(
        context,
        icon: Icons.record_voice_over_outlined,
        title: t.voiceMissingTitle,
        body: t.voiceMissingBody(name),
        cancel: t.close,
        confirm: t.gotIt,
      );
    } else if (outcome == SpeakOutcome.failed) {
      ScaffoldMessenger.maybeOf(context)
          ?.showSnackBar(SnackBar(content: Text(t.errorGeneric)));
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final speaking =
        context.watch<SpeechService>().speakingKey == widget.speechKey;

    return Semantics(
      button: true,
      label: speaking ? t.stopListening : t.listen,
      child: Material(
        color: speaking ? AppColors.primary : AppColors.primarySoft,
        shape: const StadiumBorder(),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: _tap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  speaking ? Icons.stop_rounded : Icons.volume_up_rounded,
                  size: 20,
                  color: speaking ? Colors.white : AppColors.primary,
                ),
                const SizedBox(width: 6),
                Text(
                  speaking ? t.stopListening : t.listen,
                  maxLines: 1,
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: speaking ? Colors.white : AppColors.primary,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
