import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/theme.dart';
import '../l10n/generated/app_localizations.dart';
import '../models/soil_reading.dart';
import '../services/ble_soil_service.dart';
import '../services/soil_rule_engine.dart';
import '../widgets/listen_button.dart';
import '../widgets/ui.dart';

/// Soil tab: connect the ESP32 sensor, pick the crop, see the readings,
/// a suitability rating and what to do.
class SoilScreen extends StatefulWidget {
  final VoidCallback onBack;

  const SoilScreen({super.key, required this.onBack});

  @override
  State<SoilScreen> createState() => _SoilScreenState();
}

class _SoilScreenState extends State<SoilScreen> {
  Crop _crop = Crop.paddy;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final ble = context.watch<BleSoilService>();
    final reading = ble.latest;

    return SafeArea(
      bottom: false,
      child: Column(
        children: [
          TopBar(title: t.soilTitle, onBack: widget.onBack),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
              children: reading == null
                  ? _disconnected(context, t, ble)
                  : _connected(context, t, ble, reading),
            ),
          ),
        ],
      ),
    );
  }

  // --- Not connected -------------------------------------------------------

  List<Widget> _disconnected(
      BuildContext context, AppLocalizations t, BleSoilService ble) {
    final busy = ble.state == SoilSensorState.scanning ||
        ble.state == SoilSensorState.connecting;

    final (title, subtitle) = switch (ble.state) {
      SoilSensorState.scanning ||
      SoilSensorState.connecting =>
        (t.soilScanning, t.soilConnectHint),
      SoilSensorState.bluetoothOff => (t.bluetoothOff, t.soilConnectHint),
      SoilSensorState.notFound => (t.soilDisconnected, t.soilNoDevice),
      SoilSensorState.error => (t.errorGeneric, ble.errorMessage ?? ''),
      _ => (t.soilDisconnected, t.soilConnectHint),
    };
    final problem = ble.state == SoilSensorState.bluetoothOff ||
        ble.state == SoilSensorState.notFound ||
        ble.state == SoilSensorState.error;

    return [
      PgCard(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                busy
                    ? const SizedBox(
                        width: 44,
                        height: 44,
                        child: Padding(
                          padding: EdgeInsets.all(10),
                          child: CircularProgressIndicator(strokeWidth: 3),
                        ),
                      )
                    : problem
                        ? IconBox.tone(Icons.bluetooth_disabled, Tone.red)
                        : IconBox(Icons.bluetooth,
                            background: AppColors.track,
                            color: AppColors.muted),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(title,
                          style: const TextStyle(
                              fontSize: 16, fontWeight: FontWeight.w700)),
                      if (subtitle.isNotEmpty)
                        Text(subtitle,
                            style: TextStyle(
                                fontSize: 13,
                                height: 1.4,
                                color: AppColors.muted)),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            PgButton(
              t.soilConnect,
              icon: Icons.bluetooth,
              height: 54,
              onPressed: busy ? null : ble.connect,
            ),
            const SizedBox(height: 6),
            Center(
              child: TextButton.icon(
                onPressed: () => showConnectGuide(context),
                icon: const Icon(Icons.help_outline_rounded),
                label: Text(t.connectGuideTitle,
                    style: const TextStyle(fontWeight: FontWeight.w700)),
              ),
            ),
          ],
        ),
      ),
      const SizedBox(height: 24),
      Center(
        child: Container(
          width: 96,
          height: 96,
          decoration: BoxDecoration(
            color: AppColors.goldSoft,
            shape: BoxShape.circle,
          ),
          child: Icon(Icons.sensors, size: 44, color: AppColors.amberText),
        ),
      ),
      const SizedBox(height: 14),
      Padding(
        padding: const EdgeInsets.symmetric(horizontal: 24),
        child: Text(
          t.soilEmpty,
          textAlign: TextAlign.center,
          style: TextStyle(
              fontSize: 15, height: 1.45, color: AppColors.muted),
        ),
      ),
      if (kDebugMode)
        TextButton(
          onPressed: ble.useDemoReading,
          child: const Text('Use demo reading (debug only)'),
        ),
      const SizedBox(height: 24),
      _Disclaimer(text: t.soilDisclaimer),
    ];
  }

  // --- Connected -----------------------------------------------------------

  List<Widget> _connected(BuildContext context, AppLocalizations t,
      BleSoilService ble, SoilReading r) {
    final profile = kCropProfiles[_crop]!;
    final assessment = const SoilRuleEngine().assess(r, _crop);
    final live = ble.state == SoilSensorState.connected;

    (String, Tone) rate(Range range, double v, {bool isPh = false}) {
      if (range.rate(v) == Suitability.suitable) return (t.statusGood, Tone.green);
      final low = v < range.min;
      final tone =
          range.rate(v) == Suitability.unsuitable ? Tone.red : Tone.gold;
      if (isPh) return (low ? t.statusAcidic : t.statusAlkaline, tone);
      return (low ? t.statusLow : t.statusHigh, tone);
    }

    return [
      PgCard(
        padding: const EdgeInsets.fromLTRB(14, 10, 8, 10),
        child: Row(
          children: [
            IconBox.tone(
                live ? Icons.bluetooth_connected : Icons.bluetooth, Tone.green,
                size: 38, iconSize: 20, radius: 12),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(live ? t.soilConnected : t.soilDisconnected,
                      style: const TextStyle(
                          fontSize: 15, fontWeight: FontWeight.w700)),
                  Text(t.soilLive,
                      style: TextStyle(
                          fontSize: 12, color: AppColors.muted)),
                ],
              ),
            ),
            if (live)
              TextButton(
                onPressed: ble.disconnect,
                child: Text(t.disconnect,
                    style: const TextStyle(fontWeight: FontWeight.w700)),
              ),
          ],
        ),
      ),
      const SizedBox(height: 12),
      Text(t.cropQuestion,
          style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700)),
      const SizedBox(height: 8),
      _CropSelector(
        value: _crop,
        labels: [t.cropPaddy, t.cropTomato, t.cropChili],
        onChanged: (c) => setState(() => _crop = c),
      ),
      const SizedBox(height: 12),
      Row(
        children: [
          Expanded(
            child: _ReadingTile(
              icon: Icons.water_drop_outlined,
              label: t.moisture,
              value: r.moisturePercent.toStringAsFixed(0),
              unit: '%',
              status: rate(profile.moisture, r.moisturePercent),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: _ReadingTile(
              icon: Icons.science_outlined,
              label: t.ph,
              value: r.ph.toStringAsFixed(1),
              status: rate(profile.ph, r.ph, isPh: true),
            ),
          ),
        ],
      ),
      const SizedBox(height: 10),
      Row(
        children: [
          Expanded(
            child: _ReadingTile(
              icon: Icons.thermostat_outlined,
              label: t.temperature,
              value: r.temperatureC.toStringAsFixed(0),
              unit: '°C',
              status: rate(profile.temperature, r.temperatureC),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: _ReadingTile(
              icon: Icons.cloud_outlined,
              label: t.humidity,
              value: r.humidityPercent.toStringAsFixed(0),
              unit: '%',
            ),
          ),
        ],
      ),
      const SizedBox(height: 12),
      _SuitabilityCard(
        crop: _crop,
        assessment: assessment,
      ),
      const SizedBox(height: 16),
      _Disclaimer(text: t.soilDisclaimer),
    ];
  }
}

class _Disclaimer extends StatelessWidget {
  final String text;

  const _Disclaimer({required this.text});

  @override
  Widget build(BuildContext context) => Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(Icons.info_outline_rounded,
              size: 18, color: AppColors.muted),
          const SizedBox(width: 8),
          Expanded(
            child: Text(text,
                style: TextStyle(
                    fontSize: 12, height: 1.4, color: AppColors.muted)),
          ),
        ],
      );
}

class _CropSelector extends StatelessWidget {
  final Crop value;
  final List<String> labels;
  final ValueChanged<Crop> onChanged;

  const _CropSelector(
      {required this.value, required this.labels, required this.onChanged});

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.all(4),
        decoration: BoxDecoration(
          color: AppColors.track,
          borderRadius: BorderRadius.circular(AppRadius.card),
        ),
        child: Row(
          children: [
            for (final crop in Crop.values)
              Expanded(
                child: GestureDetector(
                  onTap: () => onChanged(crop),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 200),
                    height: 42,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: crop == value ? AppColors.card : Colors.transparent,
                      borderRadius: BorderRadius.circular(12),
                      boxShadow: crop == value
                          ? const [
                              BoxShadow(
                                  color: Color(0x1F000000),
                                  blurRadius: 3,
                                  offset: Offset(0, 1)),
                            ]
                          : null,
                    ),
                    child: Text(
                      labels[crop.index],
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        color: crop == value
                            ? AppColors.primary
                            : AppColors.muted,
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
      );
}

class _ReadingTile extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  final String unit;
  final (String, Tone)? status;

  const _ReadingTile({
    required this.icon,
    required this.label,
    required this.value,
    this.unit = '',
    this.status,
  });

  @override
  Widget build(BuildContext context) {
    final status = this.status;
    return PgCard(
      padding: const EdgeInsets.all(12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 18, color: AppColors.muted),
              const SizedBox(width: 6),
              Expanded(
                child: Text(label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: AppColors.muted)),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Row(
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: [
              Text(value,
                  style: const TextStyle(
                      fontSize: 26, fontWeight: FontWeight.w700)),
              if (unit.isNotEmpty) ...[
                const SizedBox(width: 4),
                Text(unit,
                    style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: AppColors.muted)),
              ],
            ],
          ),
          const SizedBox(height: 4),
          if (status != null)
            StatusChip(status.$1, tone: status.$2)
          else
            const SizedBox(height: 23),
        ],
      ),
    );
  }
}

class _SuitabilityCard extends StatelessWidget {
  final Crop crop;
  final SoilAssessment assessment;

  const _SuitabilityCard({required this.crop, required this.assessment});

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final (bg, fg, label, level) = switch (assessment.overall) {
      Suitability.suitable =>
        (AppColors.primarySoft, AppColors.primary, t.suitabilityGood, 2),
      Suitability.marginal =>
        (AppColors.amberSoft, AppColors.amberText, t.suitabilityFair, 1),
      Suitability.unsuitable =>
        (AppColors.redSoft, AppColors.red, t.suitabilityPoor, 0),
    };
    final forCrop = switch (crop) {
      Crop.paddy => t.forPaddy,
      Crop.tomato => t.forTomato,
      Crop.chili => t.forChili,
    };

    String adviceText(SoilAdvice a) => switch (a) {
          SoilAdvice.allGood => t.adviceAllGood,
          SoilAdvice.phLow => t.advicePhLow,
          SoilAdvice.phHigh => t.advicePhHigh,
          SoilAdvice.moistureLow => t.adviceMoistureLow,
          SoilAdvice.moistureHigh => t.adviceMoistureHigh,
          SoilAdvice.tempHigh => t.adviceTempHigh,
          SoilAdvice.tempLow => t.adviceTempLow,
          SoilAdvice.followDoa => t.adviceFollowDoa,
        };

    final segments = [Color(0xFFE8B4AF), AppColors.gold, Color(0xFFA9CDB3)];

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(AppRadius.card),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(forCrop,
              style: TextStyle(
                  fontSize: 13, fontWeight: FontWeight.w700, color: fg)),
          const SizedBox(height: 4),
          Text(label,
              style: const TextStyle(
                  fontSize: 20, fontWeight: FontWeight.w700, height: 1.25)),
          const SizedBox(height: 10),
          Row(
            children: [
              for (var i = 0; i < 3; i++) ...[
                if (i > 0) const SizedBox(width: 6),
                Expanded(
                  child: Container(
                    height: 10,
                    decoration: BoxDecoration(
                      color: segments[i],
                      borderRadius: BorderRadius.circular(5),
                      border: i == level
                          ? Border.all(color: AppColors.ink, width: 2)
                          : null,
                    ),
                  ),
                ),
              ],
            ],
          ),
          const SizedBox(height: 4),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              for (final s in [t.scalePoor, t.scaleFair, t.scaleGood])
                Text(s,
                    style: TextStyle(
                        fontSize: 11, fontWeight: FontWeight.w600, color: fg)),
            ],
          ),
          const SizedBox(height: 10),
          PgButton(
            t.seeWhatToDo,
            icon: Icons.check_rounded,
            height: 46,
            onPressed: () => showPgSheet(
              context,
              icon: Icons.sensors,
              tone: Tone.gold,
              title: t.treatment,
              children: [
                Text('$forCrop: $label',
                    style: TextStyle(
                        fontSize: 14, fontWeight: FontWeight.w700, color: fg)),
                const SizedBox(height: 10),
                BulletList(assessment.advice.map(adviceText).toList(),
                    numbered: true),
                const SizedBox(height: 14),
                _Disclaimer(text: t.soilDisclaimer),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Step-by-step help for connecting the PaddyGuard soil sensor.
Future<void> showConnectGuide(BuildContext context) {
  final t = AppLocalizations.of(context);
  final steps = [
    t.connectStep1,
    t.connectStep2,
    t.connectStep3,
    t.connectStep4,
    t.connectStep5,
  ];
  return showPgSheet(
    context,
    icon: Icons.bluetooth_searching_rounded,
    tone: Tone.blue,
    title: t.connectGuideTitle,
    children: [
      Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: Align(
          alignment: Alignment.centerLeft,
          child: ListenButton(speechKey: 'soil/guide', lines: steps),
        ),
      ),
      BulletList(steps, numbered: true),
      const SizedBox(height: 14),
      InfoBanner(t.connectTrouble,
          tone: Tone.blue, icon: Icons.info_outline_rounded),
    ],
  );
}
