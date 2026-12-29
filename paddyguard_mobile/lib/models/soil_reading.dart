import 'dart:convert';

/// One reading from the ESP32 soil module.
///
/// BLE packet format (UTF-8 JSON, sent as a notification):
///   {"m":42.5,"ph":6.4,"t":29.1,"h":71.0}
///   m  = soil moisture, % (0–100, after calibration on the ESP32)
///   ph = soil pH
///   t  = air temperature, °C (DHT22)
///   h  = relative humidity, % (DHT22)
class SoilReading {
  final double moisturePercent;
  final double ph;
  final double temperatureC;
  final double humidityPercent;
  final DateTime receivedAt;

  const SoilReading({
    required this.moisturePercent,
    required this.ph,
    required this.temperatureC,
    required this.humidityPercent,
    required this.receivedAt,
  });

  /// Largest packet accepted; the real sensor sends about 50 bytes.
  static const maxPacketBytes = 256;

  /// Returns null if the packet is malformed or out of range, so one bad
  /// packet never crashes the screen. Any nearby Bluetooth device can
  /// pretend to be the sensor, so values outside what a soil sensor can
  /// physically report (or NaN / Infinity) are rejected, never shown.
  static SoilReading? tryParse(List<int> bytes) {
    if (bytes.isEmpty || bytes.length > maxPacketBytes) return null;
    try {
      final json = jsonDecode(utf8.decode(bytes)) as Map<String, dynamic>;
      double? read(String key, double min, double max) {
        final v = (json[key] as num).toDouble();
        return v.isFinite && v >= min && v <= max ? v : null;
      }

      final m = read('m', 0, 100);
      final ph = read('ph', 0, 14);
      final t = read('t', -10, 70);
      final h = read('h', 0, 100);
      if (m == null || ph == null || t == null || h == null) return null;
      return SoilReading(
        moisturePercent: m,
        ph: ph,
        temperatureC: t,
        humidityPercent: h,
        receivedAt: DateTime.now(),
      );
    } catch (_) {
      return null;
    }
  }
}
