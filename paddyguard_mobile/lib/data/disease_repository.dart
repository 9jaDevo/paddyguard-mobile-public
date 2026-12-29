import 'dart:convert';

import 'package:flutter/services.dart';

import '../models/disease_info.dart';

/// Rule-based treatment engine: maps each model label to structured,
/// trilingual advice stored in assets/data/diseases.json.
class DiseaseRepository {
  static const _assetPath = 'assets/data/diseases.json';

  Map<String, DiseaseInfo>? _cache;

  Future<Map<String, DiseaseInfo>> _load() async {
    if (_cache != null) return _cache!;
    final raw = await rootBundle.loadString(_assetPath);
    final list = (jsonDecode(raw) as Map<String, dynamic>)['diseases'] as List;
    _cache = {
      for (final item in list)
        (item as Map<String, dynamic>)['id'] as String:
            DiseaseInfo.fromJson(item),
    };
    return _cache!;
  }

  /// Null when the label has no advice entry (e.g. labels.txt and
  /// diseases.json are out of sync).
  Future<DiseaseInfo?> byLabel(String label) async => (await _load())[label];
}
