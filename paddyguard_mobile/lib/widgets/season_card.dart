import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../core/season_controller.dart';
import '../core/theme.dart';
import '../data/disease_repository.dart';
import '../l10n/generated/app_localizations.dart';
import '../models/season_calendar.dart';
import '../screens/main_shell.dart';
import '../screens/season_screen.dart';
import '../services/weather_service.dart';
import 'ui.dart';

/// Home-screen card for the season calendar: the crop's week and stage,
/// and a "check your field this week" nudge during disease-risk weeks.
/// Without a planting date it shows where the Maha / Yala calendar is.
class SeasonCard extends StatelessWidget {
  const SeasonCard({super.key});

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final lang = Localizations.localeOf(context).languageCode;
    final season = context.watch<SeasonController>();
    season.updateLocale(Localizations.localeOf(context));
    final cal = season.calendar;
    if (cal == null) return const SizedBox.shrink();

    final fmt = DateFormat.MMMd(lang);
    final day = season.day;

    final Widget body;
    if (season.inField && day != null) {
      final stage = cal.stageOn(day);
      final risks = cal.risksOn(day);
      body = Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(t.weekStage(day ~/ 7 + 1, stage.name.of(lang)),
              style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700)),
          const SizedBox(height: 8),
          ClipRRect(
            borderRadius: BorderRadius.circular(99),
            child: LinearProgressIndicator(
              value: (day / cal.cropDays).clamp(0.0, 1.0),
              minHeight: 8,
              backgroundColor: AppColors.track,
            ),
          ),
          const SizedBox(height: 10),
          if (risks.isEmpty)
            Text('${t.noRiskThisWeek} ${stage.tip.of(lang)}',
                style: TextStyle(
                    fontSize: 14, height: 1.4, color: AppColors.muted))
          else
            RiskNudge(risks: risks),
        ],
      );
    } else if (season.plantedOn != null && day != null && day < 0) {
      body = Text(t.plantedOn(fmt.format(season.plantedOn!)),
          style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700));
    } else {
      final status = cal.statusOn(DateTime.now());
      final name = status.season.name.of(lang);
      final from = fmt.format(status.plantFrom);
      final line = season.pastHarvest
          ? t.harvestTime
          : switch (status.phase) {
              SeasonPhase.planting =>
                t.seasonPlantingNow(name, from, fmt.format(status.plantTo)),
              SeasonPhase.preparing => t.seasonPrepare(name, from),
              SeasonPhase.waiting => t.seasonNext(name, from),
            };
      body = Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(line,
              style: const TextStyle(
                  fontSize: 16, fontWeight: FontWeight.w700, height: 1.35)),
          const SizedBox(height: 4),
          Text(t.setDateHint,
              style:
                  TextStyle(fontSize: 13, height: 1.4, color: AppColors.muted)),
          const SizedBox(height: 12),
          PgButton(
            t.setPlantingDate,
            kind: BtnKind.outline,
            icon: Icons.event_outlined,
            height: 48,
            onPressed: () => pickPlantingDate(context),
          ),
        ],
      );
    }

    return PgCard(
      onTap: () => Navigator.of(context).push(
        MaterialPageRoute(builder: (_) => const SeasonScreen()),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              IconBox.tone(Icons.calendar_month_outlined, Tone.gold,
                  size: 36, iconSize: 20, radius: 10),
              const SizedBox(width: 10),
              Expanded(
                child: Text(t.seasonTitle,
                    style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: AppColors.muted)),
              ),
              Icon(Icons.chevron_right_rounded, color: AppColors.muted),
            ],
          ),
          const SizedBox(height: 10),
          body,
        ],
      ),
    );
  }
}

/// Amber "Check your field this week" box with what to look for and a
/// button to scan a leaf.
class RiskNudge extends StatelessWidget {
  final List<DiseaseRisk> risks;

  const RiskNudge({super.key, required this.risks});

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final lang = Localizations.localeOf(context).languageCode;
    final diseases = context.read<DiseaseRepository>();

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.amberSoft,
        borderRadius: BorderRadius.circular(AppRadius.card),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Icon(Icons.search_rounded, size: 20, color: AppColors.amberText),
              const SizedBox(width: 8),
              Expanded(
                child: Text(t.checkFieldThisWeek,
                    style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        color: AppColors.amberText)),
              ),
            ],
          ),
          const SizedBox(height: 6),
          for (final r in risks)
            FutureBuilder(
              future: diseases.byLabel(r.disease),
              builder: (context, snap) {
                final name = snap.data?.name.of(lang) ?? '';
                return Padding(
                  padding: const EdgeInsets.only(top: 4),
                  child: Text.rich(
                    TextSpan(children: [
                      if (name.isNotEmpty)
                        TextSpan(
                            text: '$name: ',
                            style: const TextStyle(fontWeight: FontWeight.w700)),
                      TextSpan(text: r.check.of(lang)),
                    ]),
                    style: TextStyle(
                        fontSize: 14, height: 1.4, color: AppColors.amberText),
                  ),
                );
              },
            ),
          if (context.watch<WeatherService>().forecast?.diseaseWeatherSoon ??
              false) ...[
            const SizedBox(height: 8),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(Icons.umbrella_outlined,
                    size: 18, color: AppColors.amberText),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(t.weatherRiskHigh,
                      style: TextStyle(
                          fontSize: 14,
                          height: 1.4,
                          fontWeight: FontWeight.w700,
                          color: AppColors.amberText)),
                ),
              ],
            ),
          ],
          const SizedBox(height: 10),
          PgButton(
            t.takePhoto,
            icon: Icons.photo_camera_outlined,
            height: 46,
            onPressed: () => MainShell.openCamera(context),
          ),
        ],
      ),
    );
  }
}

/// Date picker for the planting date (up to 5 months back, 2 months ahead).
Future<void> pickPlantingDate(BuildContext context) async {
  final season = context.read<SeasonController>();
  final now = DateUtils.dateOnly(DateTime.now());
  final first = now.subtract(const Duration(days: 150));
  final last = now.add(const Duration(days: 60));
  final current = season.plantedOn;
  final picked = await showDatePicker(
    context: context,
    initialDate: current != null &&
            !current.isBefore(first) &&
            !current.isAfter(last)
        ? current
        : now,
    firstDate: first,
    lastDate: last,
    helpText: AppLocalizations.of(context).setPlantingDate,
  );
  if (picked != null) await season.setPlantedOn(picked);
}
