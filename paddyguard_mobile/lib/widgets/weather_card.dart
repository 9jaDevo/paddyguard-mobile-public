import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../core/theme.dart';
import '../l10n/generated/app_localizations.dart';
import '../models/spray_advice.dart';
import '../screens/weather_screen.dart';
import '../services/weather_service.dart';
import 'ui.dart';

(IconData, String) weatherLook(AppLocalizations t, int code) => switch (code) {
      0 || 1 => (Icons.wb_sunny_outlined, t.wxClear),
      2 => (Icons.wb_cloudy_outlined, t.wxPartlyCloudy),
      3 => (Icons.cloud_outlined, t.wxCloudy),
      45 || 48 => (Icons.cloud_outlined, t.wxFog),
      >= 51 && <= 57 => (Icons.grain_rounded, t.wxDrizzle),
      65 || 67 || 82 => (Icons.umbrella_outlined, t.wxHeavyRain),
      >= 61 && <= 82 => (Icons.umbrella_outlined, t.wxRain),
      >= 95 => (Icons.thunderstorm_outlined, t.wxThunder),
      _ => (Icons.cloud_outlined, t.wxCloudy),
    };

/// Colour for one spray verdict.
Color sprayColor(SprayLevel level) => switch (level) {
      SprayLevel.good => AppColors.primary,
      SprayLevel.care => AppColors.gold,
      SprayLevel.no => AppColors.red,
    };

String sprayLevelText(AppLocalizations t, SprayLevel l) => switch (l) {
      SprayLevel.good => t.sprayLevelGood,
      SprayLevel.care => t.sprayLevelCare,
      SprayLevel.no => t.sprayLevelNo,
    };

String sprayReasonShort(AppLocalizations t, SprayReason r) => switch (r) {
      SprayReason.rainNow => t.reasonRain,
      SprayReason.rainSoon => t.reasonRainSoon,
      SprayReason.windy => t.reasonWind,
      SprayReason.hot => t.reasonHot,
      SprayReason.calm => t.reasonCalm,
      SprayReason.good || SprayReason.dark => '',
    };

String? sprayReasonLong(AppLocalizations t, SprayReason? r) => switch (r) {
      SprayReason.rainNow || SprayReason.rainSoon => t.sprayWhyRain,
      SprayReason.windy => t.sprayWhyWind,
      SprayReason.hot => t.sprayWhyHot,
      SprayReason.calm => t.sprayWhyCalm,
      _ => null,
    };

/// "Today", "Tomorrow" or the short weekday name.
String dayLabel(AppLocalizations t, String lang, DateTime d) {
  final today = DateUtils.dateOnly(DateTime.now());
  final diff = DateUtils.dateOnly(d).difference(today).inDays;
  if (diff == 0) return t.today;
  if (diff == 1) return t.tomorrow;
  return DateFormat.E(lang).format(d);
}

String hourLabel(String lang, DateTime d) => DateFormat.j(lang).format(d);

/// The spray verdict: one large line a farmer can read in the sun,
/// with the reason under it.
class SprayVerdict extends StatelessWidget {
  final Forecast forecast;

  const SprayVerdict({super.key, required this.forecast});

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final lang = Localizations.localeOf(context).languageCode;
    final now = DateTime.now();
    final rated = forecast.sprayHours(now);

    if (forecast.hours.isEmpty || rated.isEmpty) {
      return Text(t.sprayNoHours,
          style: TextStyle(fontSize: 15, color: AppColors.muted));
    }

    final String headline;
    final Color color;
    String? detail;

    final first = rated.first;
    if (first.level == SprayLevel.good && first.hour.time.hour == now.hour) {
      var end = first.hour.time.add(const Duration(hours: 1));
      for (final r in rated.skip(1)) {
        if (r.level != SprayLevel.good || r.hour.time != end) break;
        end = end.add(const Duration(hours: 1));
      }
      headline = t.sprayGoodNow;
      color = AppColors.primary;
      detail = t.sprayGoodUntil(hourLabel(lang, end));
    } else {
      final w = SprayAdvice.nextWindow(rated);
      final from = w == null ? '' : hourLabel(lang, w.start);
      final to = w == null ? '' : hourLabel(lang, w.end);
      final days = w == null
          ? -1
          : DateUtils.dateOnly(w.start)
              .difference(DateUtils.dateOnly(now))
              .inDays;
      if (w == null) {
        headline = t.sprayNoneSoon;
        color = AppColors.red;
      } else if (days == 0) {
        headline = t.sprayWindowToday(from, to);
        color = AppColors.primary;
      } else if (days == 1) {
        headline = t.sprayWindowTomorrow(from, to);
        color = AppColors.amberText;
      } else {
        headline = t.sprayWindowLater(dayLabel(t, lang, w.start), from, to);
        color = AppColors.amberText;
      }
      detail = sprayReasonLong(t, SprayAdvice.mainProblemToday(rated, now));
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(headline,
            style: TextStyle(
                fontSize: 21,
                fontWeight: FontWeight.w700,
                height: 1.25,
                color: color)),
        if (detail != null) ...[
          const SizedBox(height: 4),
          Text(detail,
              style: TextStyle(
                  fontSize: 15, height: 1.4, color: AppColors.muted)),
        ],
      ],
    );
  }
}

/// A bar of the daylight hours (06:00–18:00), each hour coloured by its
/// spray verdict, with hour marks under it. Hours already past are faded.
class SprayTimeline extends StatelessWidget {
  final Forecast forecast;

  const SprayTimeline({super.key, required this.forecast});

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final lang = Localizations.localeOf(context).languageCode;
    final now = DateTime.now();
    var day = DateUtils.dateOnly(now);
    if (now.hour >= SprayAdvice.lastHour) {
      day = day.add(const Duration(days: 1));
    }
    final rated = {
      for (final r in SprayAdvice.rate(forecast.hours, day))
        if (DateUtils.isSameDay(r.hour.time, day)) r.hour.time.hour: r,
    };
    const first = SprayAdvice.firstHour;
    const last = SprayAdvice.lastHour;
    if (rated.isEmpty) return const SizedBox.shrink();

    final labels = <String>[
      for (final r in rated.values)
        if (r.hour.time.hour >= first && r.hour.time.hour < last)
          '${hourLabel(lang, r.hour.time)} ${sprayLevelText(t, r.level)}',
    ];

    return Semantics(
      label: '${dayLabel(t, lang, day)}: ${labels.join(', ')}',
      child: ExcludeSemantics(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(dayLabel(t, lang, day),
                style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: AppColors.muted)),
            const SizedBox(height: 6),
            SizedBox(
              height: 14,
              child: Row(
                children: [
                  for (var h = first; h < last; h++)
                    Expanded(
                      child: Padding(
                        padding: EdgeInsets.only(right: h == last - 1 ? 0 : 2),
                        child: DecoratedBox(
                          decoration: BoxDecoration(
                            color: _segment(rated[h], now),
                            borderRadius: BorderRadius.horizontal(
                              left: Radius.circular(h == first ? 4 : 1),
                              right: Radius.circular(h == last - 1 ? 4 : 1),
                            ),
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 4),
            Row(
              children: [
                for (final h in const [6, 9, 12, 15])
                  Expanded(
                    flex: 3,
                    child: Text(
                      hourLabel(lang, DateTime(day.year, day.month, day.day, h)),
                      maxLines: 1,
                      overflow: TextOverflow.clip,
                      style: TextStyle(fontSize: 11, color: AppColors.muted),
                    ),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Color _segment(SprayHour? r, DateTime now) {
    if (r == null) return AppColors.track;
    final c = sprayColor(r.level);
    final past = r.hour.time.add(const Duration(hours: 1)).isBefore(now);
    return past ? c.withValues(alpha: 0.25) : c;
  }
}

/// Small key for the timeline colours.
class SprayKey extends StatelessWidget {
  const SprayKey({super.key});

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    Widget item(SprayLevel l) => Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 10,
              height: 10,
              decoration: BoxDecoration(
                color: sprayColor(l),
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            const SizedBox(width: 5),
            Text(sprayLevelText(t, l),
                style: TextStyle(fontSize: 12, color: AppColors.muted)),
          ],
        );
    return Wrap(
      spacing: 14,
      runSpacing: 4,
      children: [
        item(SprayLevel.good),
        item(SprayLevel.care),
        item(SprayLevel.no),
      ],
    );
  }
}

/// Home: should I spray today? Plus a compact 3-day outlook.
/// Tapping opens the hour-by-hour weather screen.
class WeatherCard extends StatelessWidget {
  const WeatherCard({super.key});

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final lang = Localizations.localeOf(context).languageCode;
    final w = context.watch<WeatherService>();
    final f = w.forecast;

    void open() => Navigator.of(context)
        .push(MaterialPageRoute(builder: (_) => const WeatherScreen()));

    return PgCard(
      padding: EdgeInsets.zero,
      onTap: f == null ? null : open,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 4, 0),
            child: Row(
              children: [
                Expanded(
                  child: Text(t.sprayTitle,
                      style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                          color: AppColors.muted)),
                ),
                if (f != null)
                  Text(
                    DateFormat.jm(lang).format(f.fetchedAt),
                    style: TextStyle(fontSize: 12, color: AppColors.muted),
                  ),
                IconButton(
                  tooltip: t.refresh,
                  visualDensity: VisualDensity.compact,
                  onPressed: w.loading ? null : () => w.refresh(force: true),
                  icon: w.loading
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(strokeWidth: 2.5))
                      : Icon(Icons.refresh_rounded, color: AppColors.muted),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 14),
            child: f == null
                ? Text(w.loading ? t.weatherLoading : t.weatherOffline,
                    style: TextStyle(fontSize: 15, color: AppColors.muted))
                : Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      SprayVerdict(forecast: f),
                      if (f.hours.isNotEmpty) ...[
                        const SizedBox(height: 14),
                        SprayTimeline(forecast: f),
                      ],
                      if (w.failed) ...[
                        const SizedBox(height: 8),
                        Text(t.weatherSaved,
                            style: TextStyle(
                                fontSize: 12, color: AppColors.muted)),
                      ],
                    ],
                  ),
          ),
          if (f != null) ...[
            Divider(height: 1, color: AppColors.line),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
              child: Row(
                children: [
                  for (final d in f.days.take(3))
                    Expanded(child: _DayCell(day: d)),
                ],
              ),
            ),
            Divider(height: 1, color: AppColors.line),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 10, 12, 10),
              child: Row(
                children: [
                  Expanded(
                    child: Text(t.weatherCredit,
                        style:
                            TextStyle(fontSize: 11, color: AppColors.muted)),
                  ),
                  Text(t.seeHourly,
                      style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                          color: AppColors.primary)),
                  Icon(Icons.chevron_right_rounded,
                      size: 20, color: AppColors.primary),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _DayCell extends StatelessWidget {
  final DayWeather day;

  const _DayCell({required this.day});

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final lang = Localizations.localeOf(context).languageCode;
    final (icon, label) = weatherLook(t, day.code);
    final name = dayLabel(t, lang, day.date);
    final rain =
        '${day.rainMm.toStringAsFixed(day.rainMm < 10 ? 1 : 0)} mm';
    return Semantics(
      label: '$name, $label, ${day.tMax.round()}°, $rain',
      child: ExcludeSemantics(
        child: Row(
          children: [
            Icon(icon, size: 22, color: AppColors.blue),
            const SizedBox(width: 6),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                          fontSize: 13, fontWeight: FontWeight.w700)),
                  Text('${day.tMax.round()}° · $rain',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(fontSize: 12, color: AppColors.muted)),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
