import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../core/theme.dart';
import '../data/disease_repository.dart';
import '../l10n/generated/app_localizations.dart';
import '../models/disease_info.dart';
import '../models/localized.dart';
import '../widgets/listen_button.dart';
import '../widgets/ui.dart';

class _Crop {
  final String id;
  final String scientificName;
  final LocalizedText name;
  final LocalizedText about;
  final List<DiseaseInfo> conditions;

  const _Crop(this.id, this.scientificName, this.name, this.about,
      this.conditions);
}

/// About → crops and diseases the model can recognise (from labels.txt),
/// with a short description of each crop.
class CropsScreen extends StatelessWidget {
  const CropsScreen({super.key});

  static Future<List<_Crop>> _load(DiseaseRepository diseases) async {
    final labels = (await rootBundle.loadString('assets/models/labels.txt'))
        .split('\n')
        .map((l) => l.trim())
        .where((l) => l.isNotEmpty)
        .toList();
    final crops = (jsonDecode(await rootBundle.loadString('assets/data/crops.json'))
        as Map<String, dynamic>)['crops'] as List;
    final infos = <DiseaseInfo>[];
    for (final l in labels) {
      final info = await diseases.byLabel(l);
      if (info != null) infos.add(info);
    }
    return [
      for (final c in crops.cast<Map<String, dynamic>>())
        if (infos.any((i) => i.crop == c['id']))
          _Crop(
            c['id'] as String,
            c['scientificName'] as String,
            LocalizedText.fromJson(c['name'] as Map<String, dynamic>),
            LocalizedText.fromJson(c['about'] as Map<String, dynamic>),
            // Diseases first, healthy last.
            infos.where((i) => i.crop == c['id']).toList()
              ..sort((a, b) => (a.isHealthy ? 1 : 0) - (b.isHealthy ? 1 : 0)),
          ),
    ];
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final lang = Localizations.localeOf(context).languageCode;

    return StatusBarStyle(
      dark: false,
      child: Scaffold(
        body: SafeArea(
          child: Column(
            children: [
              TopBar(
                title: t.cropsAndDiseases,
                onBack: () => Navigator.of(context).pop(),
              ),
              Expanded(
                child: FutureBuilder(
                  future: _load(context.read<DiseaseRepository>()),
                  builder: (context, snap) {
                    final crops = snap.data;
                    if (crops == null) {
                      return snap.hasError
                          ? Center(child: Text(t.errorGeneric))
                          : const Center(child: CircularProgressIndicator());
                    }
                    final n = crops.fold<int>(
                        0,
                        (sum, c) =>
                            sum + c.conditions.where((i) => !i.isHealthy).length);
                    return ListView(
                      padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
                      children: [
                        Text(t.aboutCropsIntro(n, crops.length),
                            style: TextStyle(
                                fontSize: 15,
                                height: 1.45,
                                color: AppColors.muted)),
                        for (final c in crops) ...[
                          const SizedBox(height: 14),
                          _CropCard(crop: c, lang: lang),
                        ],
                        const SizedBox(height: 14),
                        Text(t.aboutCropsLimit,
                            style: TextStyle(
                                fontSize: 13,
                                height: 1.4,
                                color: AppColors.muted)),
                      ],
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _CropCard extends StatelessWidget {
  final _Crop crop;
  final String lang;

  const _CropCard({required this.crop, required this.lang});

  void _details(BuildContext context, DiseaseInfo d) {
    final t = AppLocalizations.of(context);
    final symptoms = d.symptoms.of(lang);
    showPgSheet(
      context,
      icon: d.isHealthy
          ? Icons.spa_outlined
          : d.isInsect
              ? Icons.bug_report_outlined
              : Icons.coronavirus_outlined,
      tone: d.isHealthy ? Tone.green : Tone.red,
      title: d.name.of(lang),
      children: [
        if (d.scientificName != null)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: Text(d.scientificName!,
                style: TextStyle(
                    fontSize: 14,
                    fontStyle: FontStyle.italic,
                    color: AppColors.muted)),
          ),
        if (symptoms.isNotEmpty) ...[
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: Align(
              alignment: Alignment.centerLeft,
              child: ListenButton(
                  speechKey: 'about/${d.id}',
                  lines: [d.name.of(lang), t.symptoms, ...symptoms]),
            ),
          ),
          Text(t.symptoms,
              style:
                  const TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
          const SizedBox(height: 8),
          BulletList(symptoms),
        ] else
          Text(t.healthyLong),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    return PgCard(
      padding: EdgeInsets.zero,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    IconBox.tone(Icons.grass_rounded, Tone.green,
                        size: 40, iconSize: 22, radius: 12),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(crop.name.of(lang),
                              style: const TextStyle(
                                  fontSize: 18, fontWeight: FontWeight.w700)),
                          Text(crop.scientificName,
                              style: TextStyle(
                                  fontSize: 13,
                                  fontStyle: FontStyle.italic,
                                  color: AppColors.muted)),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Text(crop.about.of(lang),
                    style: TextStyle(
                        fontSize: 14, height: 1.45, color: AppColors.muted)),
                const SizedBox(height: 8),
                Text(t.canRecognise,
                    style: const TextStyle(
                        fontSize: 14, fontWeight: FontWeight.w700)),
              ],
            ),
          ),
          for (final d in crop.conditions) ...[
            Divider(height: 1, color: AppColors.line),
            InkWell(
              onTap: () => _details(context, d),
              child: Padding(
                padding:
                    const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                child: Row(
                  children: [
                    Icon(
                      d.isHealthy
                          ? Icons.check_circle_outline_rounded
                          : d.isInsect
                              ? Icons.bug_report_outlined
                              : Icons.warning_amber_rounded,
                      size: 20,
                      color: d.isHealthy
                          ? AppColors.primary
                          : d.isInsect
                              ? AppColors.amberText
                              : AppColors.red,
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(d.name.of(lang),
                          style: const TextStyle(
                              fontSize: 15, fontWeight: FontWeight.w700)),
                    ),
                    Icon(Icons.chevron_right_rounded, color: AppColors.muted),
                  ],
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
