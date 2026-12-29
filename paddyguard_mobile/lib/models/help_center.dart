/// An Agrarian Service Centre, Department of Agriculture office or agro dealer.
/// Loaded from assets/data/help_centers.json (generated from the master CSV).
class HelpCenter {
  final int id;

  /// Official code from the source list, e.g. "ASC-20-002".
  final String code;
  final String type; // 'asc' | 'doa' | 'dealer'
  final String nameEn;
  final String nameSi;
  final String nameTa;
  final String? address;
  final String? phone;

  /// Null when the GPS point has not been collected yet: the place is
  /// listed but not drawn on the map.
  final double? latitude;
  final double? longitude;

  /// True when the point is only the town centre or a guess.
  final bool approxLocation;

  /// False until the details have been checked by phone or visit.
  final bool verified;

  const HelpCenter({
    required this.id,
    required this.code,
    required this.type,
    required this.nameEn,
    required this.nameSi,
    required this.nameTa,
    required this.address,
    required this.phone,
    required this.latitude,
    required this.longitude,
    required this.approxLocation,
    required this.verified,
  });

  bool get hasLocation => latitude != null && longitude != null;

  String nameFor(String languageCode) => switch (languageCode) {
        'si' when nameSi.isNotEmpty => nameSi,
        'ta' when nameTa.isNotEmpty => nameTa,
        _ => nameEn,
      };

  factory HelpCenter.fromMap(Map<String, dynamic> m) => HelpCenter(
        id: m['id'] as int,
        code: m['code'] as String? ?? '',
        type: m['type'] as String,
        nameEn: m['name_en'] as String,
        nameSi: m['name_si'] as String? ?? '',
        nameTa: m['name_ta'] as String? ?? '',
        address: m['address'] as String?,
        phone: m['phone'] as String?,
        latitude: (m['latitude'] as num?)?.toDouble(),
        longitude: (m['longitude'] as num?)?.toDouble(),
        approxLocation: (m['approx_location'] as int? ?? 1) == 1,
        verified: (m['verified'] as int? ?? 0) == 1,
      );
}
