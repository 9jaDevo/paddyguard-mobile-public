import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/theme.dart';
import '../data/disease_repository.dart';
import '../data/history_repository.dart';
import '../l10n/generated/app_localizations.dart';
import '../services/classifier_service.dart';
import '../widgets/ui.dart';
import 'result_screen.dart';

/// Runs the on-device model, saves the check, then shows the result.
class AnalysingScreen extends StatefulWidget {
  final String imagePath;

  /// Skip the "is this a leaf?" check (the farmer chose "Analyse anyway").
  final bool force;

  const AnalysingScreen(
      {super.key, required this.imagePath, this.force = false});

  @override
  State<AnalysingScreen> createState() => _AnalysingScreenState();
}

class _AnalysingScreenState extends State<AnalysingScreen> {
  Object? _error;

  /// The photo does not look like a leaf: ask for a new one.
  bool _notLeaf = false;

  @override
  void initState() {
    super.initState();
    _run();
  }

  Future<void> _run() async {
    final classifier = context.read<ClassifierService>();
    final diseases = context.read<DiseaseRepository>();
    final history = context.read<HistoryRepository>();
    try {
      final started = DateTime.now();
      final raw = await classifier.classify(widget.imagePath);
      if (!raw.looksLikeLeaf && !widget.force) {
        // Not saved to history: the model would still name a disease.
        if (mounted) setState(() => _notLeaf = true);
        return;
      }
      final result = raw.withoutNotLeaf();
      final info = await diseases.byLabel(result.top.label);
      final record = await history.add(
        label: result.top.label,
        confidence: result.top.confidence,
        sourceImagePath: widget.imagePath,
        healthy: info?.isHealthy ?? result.top.label.endsWith('_healthy'),
      );
      // Keep the animation on screen long enough to be seen.
      final elapsed = DateTime.now().difference(started);
      const minimum = Duration(milliseconds: 900);
      if (elapsed < minimum) await Future.delayed(minimum - elapsed);
      if (!mounted) return;
      Navigator.of(context).pushReplacement(PageRouteBuilder<void>(
        transitionDuration: const Duration(milliseconds: 350),
        pageBuilder: (_, _, _) =>
            ResultScreen(record: record, result: result, fromCamera: true),
        transitionsBuilder: (_, a, _, child) =>
            FadeTransition(opacity: a, child: child),
      ));
    } catch (e) {
      if (mounted) setState(() => _error = e);
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final error = _error;

    return StatusBarStyle(
      dark: false,
      child: Scaffold(
        body: SafeArea(
          child: Center(
            child: Padding(
              padding: const EdgeInsets.all(32),
              child: _notLeaf
                  ? _NotLeaf(
                      onRetake: () => Navigator.of(context).pop(),
                      onAnyway: () => Navigator.of(context).pushReplacement(
                        MaterialPageRoute(
                          builder: (_) => AnalysingScreen(
                              imagePath: widget.imagePath, force: true),
                        ),
                      ),
                    )
                  : error == null
                  ? Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Container(
                          width: 120,
                          height: 120,
                          decoration: BoxDecoration(
                            color: AppColors.primarySoft,
                            shape: BoxShape.circle,
                            border:
                                Border.all(color: AppColors.primary, width: 4),
                          ),
                          child: Icon(Icons.eco_outlined,
                              size: 56, color: AppColors.primary),
                        ),
                        const SizedBox(height: 18),
                        Text(
                          t.analyzing,
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                              fontSize: 22, fontWeight: FontWeight.w700),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          t.analysingSubtitle,
                          textAlign: TextAlign.center,
                          style: TextStyle(
                              fontSize: 15,
                              height: 1.45,
                              color: AppColors.muted),
                        ),
                        const SizedBox(height: 18),
                        SizedBox(
                          width: 220,
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(4),
                            child: LinearProgressIndicator(
                              minHeight: 8,
                              backgroundColor: AppColors.track,
                            ),
                          ),
                        ),
                      ],
                    )
                  : Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        IconBox(Icons.error_outline_rounded,
                            size: 72,
                            iconSize: 36,
                            radius: 36,
                            background: AppColors.redSoft,
                            color: AppColors.red),
                        const SizedBox(height: 16),
                        Text(
                          error is ModelNotAvailableException
                              ? t.modelMissing
                              : '${t.errorGeneric}\n\n$error',
                          textAlign: TextAlign.center,
                          style: const TextStyle(fontSize: 15, height: 1.45),
                        ),
                        const SizedBox(height: 20),
                        PgButton(t.tryAgain,
                            onPressed: () => Navigator.of(context).pop()),
                      ],
                    ),
            ),
          ),
        ),
      ),
    );
  }
}

/// "This doesn't look like a leaf" with retake / analyse-anyway buttons.
class _NotLeaf extends StatelessWidget {
  final VoidCallback onRetake;
  final VoidCallback onAnyway;

  const _NotLeaf({required this.onRetake, required this.onAnyway});

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Center(
          child: IconBox(Icons.eco_outlined,
              size: 88,
              iconSize: 44,
              radius: 44,
              background: AppColors.goldSoft,
              color: AppColors.amberText),
        ),
        const SizedBox(height: 16),
        Text(t.notLeafTitle,
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w700)),
        const SizedBox(height: 8),
        Text(t.notLeafBody,
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 15, height: 1.45, color: AppColors.muted)),
        const SizedBox(height: 22),
        PgButton(t.retakePhoto,
            icon: Icons.photo_camera_outlined, onPressed: onRetake),
        const SizedBox(height: 10),
        PgButton(t.analyseAnyway, kind: BtnKind.light, onPressed: onAnyway),
      ],
    );
  }
}
