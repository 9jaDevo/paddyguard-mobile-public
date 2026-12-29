import 'localized.dart';

/// A paddy season (Maha or Yala) with its land-preparation and planting
/// windows, given as month-day pairs ("10-15").
class SeasonDef {
  final String id;
  final LocalizedText name;
  final (int, int) prepareFrom;
  final (int, int) plantFrom;
  final (int, int) plantTo;

  const SeasonDef({
    required this.id,
    required this.name,
    required this.prepareFrom,
    required this.plantFrom,
    required this.plantTo,
  });

  static (int, int) _md(String s) {
    final p = s.split('-');
    return (int.parse(p[0]), int.parse(p[1]));
  }

  factory SeasonDef.fromJson(Map<String, dynamic> j) => SeasonDef(
        id: j['id'] as String,
        name: LocalizedText.fromJson(j['name'] as Map<String, dynamic>),
        prepareFrom: _md(j['prepareFrom'] as String),
        plantFrom: _md(j['plantFrom'] as String),
        plantTo: _md(j['plantTo'] as String),
      );

  /// The date in [year] for a month-day pair.
  static DateTime on(int year, (int, int) md) => DateTime(year, md.$1, md.$2);
}

/// A crop growth stage, by days after planting.
class CropStage {
  final String id;
  final int from;
  final int to;
  final LocalizedText name;
  final LocalizedText tip;

  const CropStage({
    required this.id,
    required this.from,
    required this.to,
    required this.name,
    required this.tip,
  });

  factory CropStage.fromJson(Map<String, dynamic> j) => CropStage(
        id: j['id'] as String,
        from: j['from'] as int,
        to: j['to'] as int,
        name: LocalizedText.fromJson(j['name'] as Map<String, dynamic>),
        tip: LocalizedText.fromJson(j['tip'] as Map<String, dynamic>),
      );
}

/// Days after planting when a disease is most likely, with what to look for.
class DiseaseRisk {
  /// Model label, so the name comes from diseases.json.
  final String disease;
  final int from;
  final int to;
  final LocalizedText check;

  const DiseaseRisk({
    required this.disease,
    required this.from,
    required this.to,
    required this.check,
  });

  bool activeOn(int day) => day >= from && day <= to;

  factory DiseaseRisk.fromJson(Map<String, dynamic> j) => DiseaseRisk(
        disease: j['disease'] as String,
        from: j['from'] as int,
        to: j['to'] as int,
        check: LocalizedText.fromJson(j['check'] as Map<String, dynamic>),
      );
}

/// assets/data/season_calendar.json
class SeasonCalendar {
  final int cropDays;
  final bool verified;
  final List<SeasonDef> seasons;
  final List<CropStage> stages;
  final List<DiseaseRisk> risks;

  const SeasonCalendar({
    required this.cropDays,
    required this.verified,
    required this.seasons,
    required this.stages,
    required this.risks,
  });

  factory SeasonCalendar.fromJson(Map<String, dynamic> j) => SeasonCalendar(
        cropDays: j['cropDays'] as int,
        verified: j['verified'] as bool? ?? false,
        seasons: [
          for (final s in j['seasons'] as List)
            SeasonDef.fromJson(s as Map<String, dynamic>),
        ],
        stages: [
          for (final s in j['stages'] as List)
            CropStage.fromJson(s as Map<String, dynamic>),
        ],
        risks: [
          for (final r in j['risks'] as List)
            DiseaseRisk.fromJson(r as Map<String, dynamic>),
        ],
      );

  /// Stage for a day after planting (the last stage after harvest day).
  CropStage stageOn(int day) => stages.firstWhere(
        (s) => day >= s.from && day <= s.to,
        orElse: () => stages.last,
      );

  List<DiseaseRisk> risksOn(int day) =>
      risks.where((r) => r.activeOn(day)).toList();

  /// Where the calendar stands today when no planting date is set.
  SeasonStatus statusOn(DateTime today) {
    final d = DateTime(today.year, today.month, today.day);
    // Look at this year's and next year's windows; pick the first relevant.
    final windows = [
      for (final year in [today.year - 1, today.year, today.year + 1])
        for (final s in seasons)
          (
            season: s,
            prepare: SeasonDef.on(year, s.prepareFrom),
            from: SeasonDef.on(year, s.plantFrom),
            to: SeasonDef.on(year, s.plantTo),
          ),
    ]..sort((a, b) => a.from.compareTo(b.from));

    for (final w in windows) {
      if (!d.isBefore(w.from) && !d.isAfter(w.to)) {
        return SeasonStatus(SeasonPhase.planting, w.season, w.from, w.to);
      }
      if (!d.isBefore(w.prepare) && d.isBefore(w.from)) {
        return SeasonStatus(SeasonPhase.preparing, w.season, w.from, w.to);
      }
    }
    final next = windows.firstWhere((w) => w.from.isAfter(d));
    return SeasonStatus(SeasonPhase.waiting, next.season, next.from, next.to);
  }
}

enum SeasonPhase { preparing, planting, waiting }

class SeasonStatus {
  final SeasonPhase phase;
  final SeasonDef season;
  final DateTime plantFrom;
  final DateTime plantTo;

  const SeasonStatus(this.phase, this.season, this.plantFrom, this.plantTo);
}
