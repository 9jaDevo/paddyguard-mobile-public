import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../core/theme.dart';
import '../l10n/generated/app_localizations.dart';
import '../models/spray_advice.dart';
import '../services/weather_service.dart';
import '../widgets/ui.dart';
import '../widgets/weather_card.dart';

/// Weather for farm work: when to spray, hour by hour, and the next
/// three days.
class WeatherScreen extends StatelessWidget {
  const WeatherScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final lang = Localizations.localeOf(context).languageCode;
    final w = context.watch<WeatherService>();
    final f = w.forecast;
    final now = DateTime.now();

    // Daylight hours from now, grouped by day.
    final byDay = <DateTime, List<SprayHour>>{};
    if (f != null) {
      for (final r in f.sprayHours(now)) {
        if (r.reason == SprayReason.dark) continue;
        byDay.putIfAbsent(DateUtils.dateOnly(r.hour.time), () => []).add(r);
      }
    }

    return StatusBarStyle(
      dark: false,
      child: Scaffold(
        body: SafeArea(
          child: Column(
            children: [
              TopBar(
                title: t.weatherTitle,
                onBack: () => Navigator.of(context).pop(),
                trailing: IconButton(
                  tooltip: t.refresh,
                  onPressed: w.loading ? null : () => w.refresh(force: true),
                  icon: w.loading
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(strokeWidth: 2.5))
                      : Icon(Icons.refresh_rounded, color: AppColors.ink),
                ),
              ),
              Expanded(
                child: f == null
                    ? Center(
                        child: Padding(
                          padding: const EdgeInsets.all(32),
                          child: Text(
                            w.loading ? t.weatherLoading : t.weatherOffline,
                            textAlign: TextAlign.center,
                            style: TextStyle(
                                fontSize: 15, color: AppColors.muted),
                          ),
                        ),
                      )
                    : ListView(
                        padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
                        children: [
                          Text(
                            '${f.nearYou ? t.weatherNearYou : t.weatherDistrict}'
                            ' · ${t.weatherUpdated(DateFormat.MMMd(lang).add_jm().format(f.fetchedAt))}',
                            style: TextStyle(
                                fontSize: 13, color: AppColors.muted),
                          ),
                          if (w.failed) ...[
                            const SizedBox(height: 8),
                            InfoBanner(t.weatherSaved,
                                icon: Icons.wifi_off_rounded),
                          ],
                          const SizedBox(height: 12),
                          SprayVerdict(forecast: f),
                          if (f.hours.isNotEmpty) ...[
                            const SizedBox(height: 16),
                            SprayTimeline(forecast: f),
                            const SizedBox(height: 10),
                            const SprayKey(),
                          ],
                          for (final e in byDay.entries) ...[
                            SectionHeading(e.key == byDay.keys.first
                                ? '${t.hourByHour} · ${dayLabel(t, lang, e.key)}'
                                : dayLabel(t, lang, e.key)),
                            RowGroup(children: [
                              for (final r in e.value) _HourRow(rated: r),
                            ]),
                          ],
                          SectionHeading(t.next3Days),
                          RowGroup(children: [
                            for (final d in f.days.take(3)) _DayRow(day: d),
                          ]),
                          SectionHeading(t.sprayRulesTitle),
                          BulletList([t.sprayRule1, t.sprayRule2, t.sprayRule3]),
                          const SizedBox(height: 12),
                          InfoBanner(t.sprayLabelNote,
                              icon: Icons.info_outline_rounded),
                          const SizedBox(height: 16),
                          Text(t.weatherCredit,
                              style: TextStyle(
                                  fontSize: 12, color: AppColors.muted)),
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

class _HourRow extends StatelessWidget {
  final SprayHour rated;

  const _HourRow({required this.rated});

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final lang = Localizations.localeOf(context).languageCode;
    final h = rated.hour;
    final (icon, sky) = weatherLook(t, h.code);
    final reason = sprayReasonShort(t, rated.reason);
    final verdict = sprayLevelText(t, rated.level);
    final color = rated.level == SprayLevel.care
        ? AppColors.amberText
        : sprayColor(rated.level);

    return Semantics(
      label: '${hourLabel(lang, h.time)}, $sky, ${h.temp.round()}°, '
          '${h.rainChance}%, ${t.windKmh(h.wind.round().toString())}, '
          '$verdict${reason.isEmpty ? '' : ', $reason'}',
      child: ExcludeSemantics(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
          child: Row(
            children: [
              SizedBox(
                width: 58,
                child: Text(hourLabel(lang, h.time),
                    style: const TextStyle(
                        fontSize: 14, fontWeight: FontWeight.w700)),
              ),
              Icon(icon, size: 20, color: AppColors.blue),
              const SizedBox(width: 8),
              SizedBox(
                width: 36,
                child: Text('${h.temp.round()}°',
                    style: const TextStyle(fontSize: 14)),
              ),
              Expanded(
                child: Text(
                  '${h.rainChance}% · ${t.windKmh(h.wind.round().toString())}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(fontSize: 13, color: AppColors.muted),
                ),
              ),
              const SizedBox(width: 8),
              Container(
                width: 4,
                height: 28,
                decoration: BoxDecoration(
                  color: sprayColor(rated.level),
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              const SizedBox(width: 8),
              ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 110),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(verdict,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                            color: color)),
                    if (reason.isNotEmpty)
                      Text(reason,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                              fontSize: 12, color: AppColors.muted)),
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

class _DayRow extends StatelessWidget {
  final DayWeather day;

  const _DayRow({required this.day});

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final lang = Localizations.localeOf(context).languageCode;
    final (icon, sky) = weatherLook(t, day.code);
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 12, 12, 12),
      child: Row(
        children: [
          Icon(icon, size: 24, color: AppColors.blue),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(dayLabel(t, lang, day.date),
                    style: const TextStyle(
                        fontSize: 15, fontWeight: FontWeight.w700)),
                Text(sky,
                    style: TextStyle(fontSize: 13, color: AppColors.muted)),
              ],
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text('${day.tMax.round()}° / ${day.tMin.round()}°',
                  style: const TextStyle(
                      fontSize: 15, fontWeight: FontWeight.w700)),
              Text(
                  '${day.rainMm.toStringAsFixed(day.rainMm < 10 ? 1 : 0)} mm'
                  ' · ${day.rainChance}%',
                  style: TextStyle(fontSize: 13, color: AppColors.muted)),
            ],
          ),
        ],
      ),
    );
  }
}
