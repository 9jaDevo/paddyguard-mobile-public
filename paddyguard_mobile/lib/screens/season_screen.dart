import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../core/season_controller.dart';
import '../core/theme.dart';
import '../data/disease_repository.dart';
import '../l10n/generated/app_localizations.dart';
import '../models/season_calendar.dart';
import '../widgets/listen_button.dart';
import '../widgets/season_card.dart';
import '../widgets/ui.dart';

/// Season calendar: planting date, this week's checks, the crop stages
/// with their disease-risk weeks, and the Maha / Yala planting windows.
class SeasonScreen extends StatelessWidget {
  const SeasonScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final lang = Localizations.localeOf(context).languageCode;
    final season = context.watch<SeasonController>();
    final cal = season.calendar;
    final fmt = DateFormat.yMMMd(lang);
    final day = season.day;

    return StatusBarStyle(
      dark: false,
      child: Scaffold(
        body: SafeArea(
          child: Column(
            children: [
              TopBar(
                title: t.seasonCalendar,
                onBack: () => Navigator.of(context).pop(),
              ),
              Expanded(
                child: cal == null
                    ? const Center(child: CircularProgressIndicator())
                    : ListView(
                        padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
                        children: [
                          // Planting date
                          PgCard(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                Text(
                                  season.plantedOn == null
                                      ? t.setDateHint
                                      : t.plantedOn(
                                          fmt.format(season.plantedOn!)),
                                  style: const TextStyle(
                                      fontSize: 16,
                                      fontWeight: FontWeight.w700,
                                      height: 1.35),
                                ),
                                const SizedBox(height: 12),
                                Row(
                                  children: [
                                    Expanded(
                                      child: PgButton(
                                        season.plantedOn == null
                                            ? t.setPlantingDate
                                            : t.changePlantingDate,
                                        icon: Icons.event_outlined,
                                        height: 48,
                                        onPressed: () =>
                                            pickPlantingDate(context),
                                      ),
                                    ),
                                    if (season.plantedOn != null) ...[
                                      const SizedBox(width: 10),
                                      SizedBox(
                                        width: 110,
                                        child: PgButton(
                                          t.clearPlantingDate,
                                          kind: BtnKind.light,
                                          height: 48,
                                          onPressed: season.clear,
                                        ),
                                      ),
                                    ],
                                  ],
                                ),
                              ],
                            ),
                          ),
                          // This week
                          if (season.inField && day != null) ...[
                            const SizedBox(height: 12),
                            _ThisWeek(calendar: cal, day: day),
                          ],
                          const SizedBox(height: 20),
                          _SectionTitle(t.cropStages),
                          const SizedBox(height: 10),
                          for (final s in cal.stages) ...[
                            _StageTile(
                              stage: s,
                              risks: cal.risks
                                  .where((r) => r.from <= s.to && r.to >= s.from)
                                  .toList(),
                              current: season.inField &&
                                  day != null &&
                                  cal.stageOn(day) == s,
                            ),
                            const SizedBox(height: 8),
                          ],
                          const SizedBox(height: 12),
                          _SectionTitle(t.seasonCalendar),
                          const SizedBox(height: 10),
                          for (final s in cal.seasons) ...[
                            _SeasonTile(season: s),
                            const SizedBox(height: 8),
                          ],
                          if (!cal.verified) ...[
                            const SizedBox(height: 8),
                            Text(t.contentNotVerified,
                                style: TextStyle(
                                    fontSize: 12, color: AppColors.muted)),
                          ],
                        ],
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SectionTitle extends StatelessWidget {
  final String text;

  const _SectionTitle(this.text);

  @override
  Widget build(BuildContext context) => Text(text,
      style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700));
}

class _ThisWeek extends StatelessWidget {
  final SeasonCalendar calendar;
  final int day;

  const _ThisWeek({required this.calendar, required this.day});

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final lang = Localizations.localeOf(context).languageCode;
    final stage = calendar.stageOn(day);
    final risks = calendar.risksOn(day);
    final heading = t.weekStage(day ~/ 7 + 1, stage.name.of(lang));

    return PgCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(heading,
                    style: const TextStyle(
                        fontSize: 17, fontWeight: FontWeight.w700)),
              ),
              const SizedBox(width: 8),
              ListenButton(
                speechKey: 'season/week',
                lines: [
                  heading,
                  stage.tip.of(lang),
                  if (risks.isNotEmpty) t.checkFieldThisWeek,
                  for (final r in risks) r.check.of(lang),
                ],
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(stage.tip.of(lang),
              style: TextStyle(fontSize: 14, height: 1.4, color: AppColors.muted)),
          if (risks.isNotEmpty) ...[
            const SizedBox(height: 10),
            RiskNudge(risks: risks),
          ],
        ],
      ),
    );
  }
}

class _StageTile extends StatelessWidget {
  final CropStage stage;
  final List<DiseaseRisk> risks;
  final bool current;

  const _StageTile(
      {required this.stage, required this.risks, required this.current});

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final lang = Localizations.localeOf(context).languageCode;
    final diseases = context.read<DiseaseRepository>();
    final labels = {for (final r in risks) r.disease}.toList();

    final card = PgCard(
      color: current ? AppColors.primarySoft : null,
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(stage.name.of(lang),
                    style: const TextStyle(
                        fontSize: 16, fontWeight: FontWeight.w700)),
              ),
              Text(t.daysRange(stage.from, stage.to),
                  style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: AppColors.muted)),
            ],
          ),
          const SizedBox(height: 4),
          Text(stage.tip.of(lang),
              style: TextStyle(fontSize: 14, height: 1.4, color: AppColors.muted)),
          if (labels.isNotEmpty) ...[
            const SizedBox(height: 8),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                for (final l in labels)
                  FutureBuilder(
                    future: diseases.byLabel(l),
                    builder: (context, snap) => StatusChip(
                      snap.data?.name.of(lang) ?? '',
                      tone: Tone.gold,
                      icon: Icons.warning_amber_rounded,
                    ),
                  ),
              ],
            ),
          ],
        ],
      ),
    );
    if (!current) return card;
    return DecoratedBox(
      position: DecorationPosition.foreground,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(AppRadius.card),
        border: Border.all(color: AppColors.primary, width: 2),
      ),
      child: card,
    );
  }
}

class _SeasonTile extends StatelessWidget {
  final SeasonDef season;

  const _SeasonTile({required this.season});

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final lang = Localizations.localeOf(context).languageCode;
    final fmt = DateFormat.MMMd(lang);
    final year = DateTime.now().year;

    return PgCard(
      padding: const EdgeInsets.all(14),
      child: Row(
        children: [
          IconBox.tone(Icons.grass_rounded, Tone.green,
              size: 40, iconSize: 22, radius: 12),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(season.name.of(lang),
                    style: const TextStyle(
                        fontSize: 16, fontWeight: FontWeight.w700)),
                const SizedBox(height: 2),
                Text(
                  t.plantingWindow(
                    fmt.format(SeasonDef.on(year, season.plantFrom)),
                    fmt.format(SeasonDef.on(year, season.plantTo)),
                  ),
                  style: TextStyle(fontSize: 14, color: AppColors.muted),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
