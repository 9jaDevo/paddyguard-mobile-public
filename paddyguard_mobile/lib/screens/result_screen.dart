import 'dart:io';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/shell_controller.dart';
import '../core/theme.dart';
import '../data/disease_repository.dart';
import '../l10n/generated/app_localizations.dart';
import '../models/check_record.dart';
import '../models/classification_result.dart';
import '../models/disease_info.dart';
import '../widgets/listen_button.dart';
import '../widgets/treatment_cards.dart';
import '../widgets/ui.dart';
import 'scan_screen.dart';

/// Diagnosis for one check: disease name, confidence, what to do now,
/// and details (symptoms, chemical control, prevention) in bottom sheets.
class ResultScreen extends StatelessWidget {
  final CheckRecord record;

  /// Full model output; only available straight after a scan.
  final ClassificationResult? result;

  /// True when opened from the camera (then "Scan again" goes back to it).
  final bool fromCamera;

  const ResultScreen({
    super.key,
    required this.record,
    this.result,
    this.fromCamera = false,
  });

  void _home(BuildContext context) => goToTab(context, ShellController.home);

  void _scanAgain(BuildContext context) {
    if (fromCamera) {
      Navigator.of(context).pop();
    } else {
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(builder: (_) => const CameraScreen()),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);

    return FutureBuilder(
      future: context.read<DiseaseRepository>().byLabel(record.label),
      builder: (context, snap) {
        final info = snap.data;
        final loaded = snap.connectionState == ConnectionState.done;
        final healthy = info?.isHealthy ?? record.isHealthy;

        return PopScope(
          canPop: !fromCamera,
          onPopInvokedWithResult: (didPop, _) {
            if (!didPop) _home(context);
          },
          child: StatusBarStyle(
            dark: false,
            child: Scaffold(
              body: SafeArea(
                bottom: false,
                child: Column(
                  children: [
                    TopBar(
                      title: t.resultTitle,
                      onBack: () => fromCamera
                          ? _home(context)
                          : Navigator.of(context).pop(),
                    ),
                    Expanded(
                      child: !loaded
                          ? const Center(child: CircularProgressIndicator())
                          : ListView(
                              padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
                              children: [
                                _DiagnosisCard(
                                    record: record, info: info, healthy: healthy),
                                // Weak camera / poor light: say why the
                                // result may be less reliable.
                                if (result != null &&
                                    (result!.isTooDark ||
                                        result!.isTooBright ||
                                        result!.isBlurry)) ...[
                                  const SizedBox(height: 12),
                                  InfoBanner(
                                    result!.isTooDark
                                        ? t.photoTooDark
                                        : result!.isTooBright
                                            ? t.photoTooBright
                                            : t.photoBlurry,
                                    tone: Tone.blue,
                                    icon: Icons.photo_camera_outlined,
                                  ),
                                ],
                                const SizedBox(height: 12),
                                // Not sure: no disease advice, ask for a
                                // better photo (the model always names
                                // *something*, even for a blurry photo).
                                if (record.isUncertain)
                                  _LowConfidence(result: result)
                                else if (info == null)
                                  PgCard(child: Text(t.unknownClass))
                                else if (healthy)
                                  ..._healthyBody(t)
                                else
                                  ..._diseaseBody(context, t, info),
                                if (info != null && !info.verified) ...[
                                  const SizedBox(height: 12),
                                  Text(
                                    t.contentNotVerified,
                                    style: TextStyle(
                                        fontSize: 12, color: AppColors.muted),
                                  ),
                                ],
                              ],
                            ),
                    ),
                  ],
                ),
              ),
              bottomNavigationBar: healthy && !record.isUncertain
                  ? ActionBar(
                      left: PgButton(t.navHome,
                          kind: BtnKind.outline,
                          icon: Icons.home_outlined,
                          onPressed: () => _home(context)),
                      right: PgButton(t.scanAgain,
                          icon: Icons.photo_camera_outlined,
                          onPressed: () => _scanAgain(context)),
                    )
                  : ActionBar(
                      left: PgButton(t.scanAgain,
                          kind: BtnKind.outline,
                          icon: Icons.photo_camera_outlined,
                          onPressed: () => _scanAgain(context)),
                      right: PgButton(t.findHelpShort,
                          icon: Icons.location_on_outlined,
                          onPressed: () =>
                              goToTab(context, ShellController.help)),
                    ),
            ),
          ),
        );
      },
    );
  }

  List<Widget> _healthyBody(AppLocalizations t) => [
        InfoBanner(t.healthyLong, tone: Tone.green, icon: Icons.check_rounded),
        const SizedBox(height: 12),
        PgCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(children: [
                IconBox.tone(Icons.spa_outlined, Tone.green,
                    size: 36, iconSize: 20, radius: 10),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(t.keepHealthy,
                      style: const TextStyle(
                          fontSize: 17, fontWeight: FontWeight.w700)),
                ),
                ListenButton(
                  speechKey: 'healthy',
                  lines: [
                    t.healthyLong,
                    t.keepHealthy,
                    t.healthyTip1,
                    t.healthyTip2,
                    t.healthyTip3,
                  ],
                ),
              ]),
              const SizedBox(height: 12),
              BulletList([t.healthyTip1, t.healthyTip2, t.healthyTip3],
                  fontSize: 14),
            ],
          ),
        ),
      ];

  /// Listen button at the top of a details sheet.
  Widget _listen(String key, List<String> lines) => Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: Align(
          alignment: Alignment.centerLeft,
          child: ListenButton(speechKey: key, lines: lines),
        ),
      );

  List<Widget> _diseaseBody(
      BuildContext context, AppLocalizations t, DiseaseInfo info) {
    final lang = Localizations.localeOf(context).languageCode;
    final todo = info.treatment.of(lang);
    final symptoms = info.symptoms.of(lang);
    final chemical = info.chemical.of(lang);
    final prevention = info.prevention.of(lang);

    final rows = <(IconData, Tone, String, VoidCallback)>[
      if (symptoms.isNotEmpty)
        (
          Icons.warning_amber_rounded,
          Tone.red,
          t.symptoms,
          () => showPgSheet(context,
              icon: Icons.warning_amber_rounded,
              tone: Tone.red,
              title: t.symptoms,
              children: [
                _listen('${info.id}/symptoms', [t.symptoms, ...symptoms]),
                BulletList(symptoms),
              ]),
        ),
      if (chemical.isNotEmpty)
        (
          Icons.science_outlined,
          Tone.gold,
          t.chemicalControl,
          () => showPgSheet(context,
              icon: Icons.science_outlined,
              tone: Tone.gold,
              title: t.chemicalControl,
              children: [
                _listen('${info.id}/chemical',
                    [t.chemicalControl, ...chemical, t.chemicalWarning]),
                BulletList(chemical),
                const SizedBox(height: 14),
                InfoBanner(t.chemicalWarning),
              ]),
        ),
      if (prevention.isNotEmpty)
        (
          Icons.spa_outlined,
          Tone.green,
          t.prevention,
          () => showPgSheet(context,
              icon: Icons.spa_outlined,
              tone: Tone.green,
              title: t.prevention,
              children: [
                _listen('${info.id}/prevention', [t.prevention, ...prevention]),
                BulletList(prevention),
              ]),
        ),
    ];

    return [
      if (todo.isNotEmpty)
        PgCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(t.whatToDoNow,
                        style: const TextStyle(
                            fontSize: 17, fontWeight: FontWeight.w700)),
                  ),
                  const SizedBox(width: 8),
                  ListenButton(
                    speechKey: '${info.id}/todo',
                    lines: [info.name.of(lang), t.whatToDoNow, ...todo],
                  ),
                ],
              ),
              const SizedBox(height: 10),
              BulletList(todo, numbered: true, fontSize: 14),
            ],
          ),
        ),
      const SizedBox(height: 12),
      StartTreatmentCard(checkId: record.id, info: info),
      if (rows.isNotEmpty) ...[
        const SizedBox(height: 12),
        PgCard(
          padding: EdgeInsets.zero,
          child: Column(
            children: [
              for (var i = 0; i < rows.length; i++) ...[
                if (i > 0) Divider(height: 1, color: AppColors.line),
                InkWell(
                  onTap: rows[i].$4,
                  child: Padding(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                    child: Row(
                      children: [
                        IconBox.tone(rows[i].$1, rows[i].$2,
                            size: 36, iconSize: 20, radius: 10),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Text(rows[i].$3,
                              style: const TextStyle(
                                  fontSize: 16, fontWeight: FontWeight.w700)),
                        ),
                        Icon(Icons.chevron_right_rounded,
                            color: AppColors.muted),
                      ],
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ],
    ];
  }
}

class _DiagnosisCard extends StatelessWidget {
  final CheckRecord record;
  final DiseaseInfo? info;
  final bool healthy;

  const _DiagnosisCard(
      {required this.record, required this.info, required this.healthy});

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final lang = Localizations.localeOf(context).languageCode;
    final c = record.confidence;
    final level = c >= 0.85
        ? t.levelHigh
        : c >= ClassificationResult.lowConfidenceThreshold
            ? t.levelMedium
            : t.levelLow;

    return PgCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(AppRadius.card),
                child: SizedBox(
                  width: 76,
                  height: 76,
                  child: Image.file(
                    File(record.imagePath),
                    fit: BoxFit.cover,
                    cacheWidth: 228,
                    errorBuilder: (_, _, _) => IconBox(
                        Icons.image_outlined,
                        size: 76,
                        radius: 16,
                        background: AppColors.track,
                        color: AppColors.muted),
                  ),
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    record.isUncertain
                        ? StatusChip(t.notSureChip,
                            tone: Tone.gold, icon: Icons.help_outline_rounded)
                        : healthy
                            ? StatusChip(t.healthyChip,
                                tone: Tone.green, icon: Icons.check_rounded)
                            : StatusChip(t.diseaseFound,
                                tone: Tone.red,
                                icon: Icons.warning_amber_rounded),
                    const SizedBox(height: 4),
                    Text(
                      record.isUncertain
                          ? t.notRecognised
                          : info?.name.of(lang) ?? record.label,
                      style: const TextStyle(
                          fontSize: 22, fontWeight: FontWeight.w700, height: 1.2),
                    ),
                    if (record.isUncertain)
                      Text(
                        t.closestMatch(info?.name.of(lang) ?? record.label),
                        style: TextStyle(fontSize: 13, color: AppColors.muted),
                      )
                    else if (info?.scientificName != null)
                      Text(
                        info!.scientificName!,
                        style: TextStyle(
                            fontSize: 13,
                            fontStyle: FontStyle.italic,
                            color: AppColors.muted),
                      ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: Text(t.howSure,
                    style: const TextStyle(
                        fontSize: 14, fontWeight: FontWeight.w700)),
              ),
              Text(
                t.confidenceValue((c * 100).toStringAsFixed(0), level),
                style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: AppColors.primary),
              ),
            ],
          ),
          const SizedBox(height: 8),
          ClipRRect(
            borderRadius: BorderRadius.circular(5),
            child: LinearProgressIndicator(
              value: c,
              minHeight: 10,
              backgroundColor: AppColors.primarySoft,
              color: c >= ClassificationResult.lowConfidenceThreshold
                  ? AppColors.primary
                  : AppColors.gold,
            ),
          ),
        ],
      ),
    );
  }
}

class _LowConfidence extends StatelessWidget {
  final ClassificationResult? result;

  const _LowConfidence({required this.result});

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final lang = Localizations.localeOf(context).languageCode;
    final others = result?.predictions.skip(1).take(2).toList() ?? const [];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        InfoBanner(t.lowConfidenceWarning),
        const SizedBox(height: 8),
        PgCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(t.photoTipsTitle,
                  style: const TextStyle(
                      fontSize: 16, fontWeight: FontWeight.w700)),
              const SizedBox(height: 8),
              BulletList(
                  [t.photoTip1, t.photoTip2, t.photoTip3, t.photoTip4],
                  fontSize: 14),
            ],
          ),
        ),
        if (others.isNotEmpty) ...[
          const SizedBox(height: 8),
          PgCard(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(t.otherResults,
                    style: const TextStyle(
                        fontSize: 14, fontWeight: FontWeight.w700)),
                const SizedBox(height: 6),
                for (final p in others)
                  FutureBuilder(
                    future:
                        context.read<DiseaseRepository>().byLabel(p.label),
                    builder: (context, snap) => Padding(
                      padding: const EdgeInsets.symmetric(vertical: 3),
                      child: Row(
                        children: [
                          Expanded(
                              child:
                                  Text(snap.data?.name.of(lang) ?? p.label)),
                          Text('${(p.confidence * 100).toStringAsFixed(0)}%',
                              style: TextStyle(color: AppColors.muted)),
                        ],
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ],
      ],
    );
  }
}
