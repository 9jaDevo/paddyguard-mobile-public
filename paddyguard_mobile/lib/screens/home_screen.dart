import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/shell_controller.dart';
import '../core/theme.dart';
import '../data/history_repository.dart';
import '../l10n/generated/app_localizations.dart';
import '../services/ble_soil_service.dart';
import '../widgets/check_tile.dart';
import '../widgets/season_card.dart';
import '../widgets/treatment_cards.dart';
import '../widgets/weather_card.dart';
import '../widgets/ui.dart';
import 'crops_screen.dart';
import 'history_screen.dart';
import 'main_shell.dart';
import 'settings_screen.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final shell = context.read<ShellController>();
    final history = context.watch<HistoryRepository>();
    final sensorConnected =
        context.watch<BleSoilService>().state == SoilSensorState.connected;

    return SafeArea(
      bottom: false,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
        children: [
          // Header: logo, name, settings
          Row(
            children: [
              const LogoMark(size: 34),
              const SizedBox(width: 10),
              const Expanded(child: Wordmark(size: 20)),
              IconButton(
                tooltip: t.settingsTitle,
                icon: Icon(Icons.settings_outlined, color: AppColors.ink),
                onPressed: () => Navigator.of(context).push(
                  MaterialPageRoute(builder: (_) => const SettingsScreen()),
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            t.homeGreeting,
            style: TextStyle(fontSize: 15, color: AppColors.muted),
          ),
          const SizedBox(height: 10),
          _ScanBand(onTakePhoto: () => MainShell.openCamera(context)),
          const SizedBox(height: 14),
          const ActiveTreatmentsCard(),
          const SeasonCard(),
          const SizedBox(height: 14),
          const WeatherCard(),
          SectionHeading(t.moreTools),
          RowGroup(children: [
            LinkRow(
              icon: Icons.sensors,
              iconColor: AppColors.amberText,
              title: t.soilTitle,
              subtitle: sensorConnected ? t.soilConnected : t.soilDisconnected,
              onTap: () => shell.go(ShellController.soil),
            ),
            LinkRow(
              icon: Icons.location_on_outlined,
              title: t.helpTitle,
              subtitle: t.helpSubtitle,
              onTap: () => shell.go(ShellController.help),
            ),
            LinkRow(
              icon: Icons.grass_rounded,
              title: t.whatCanICheck,
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => const CropsScreen()),
              ),
            ),
          ]),
          SectionHeading(
            t.recentChecks,
            trailing: TextButton(
              onPressed: () => Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => const HistoryScreen()),
              ),
              child: Text(t.seeAll,
                  style: const TextStyle(fontWeight: FontWeight.w700)),
            ),
          ),
          FutureBuilder(
            future: history.all(),
            builder: (context, snap) {
              final checks = snap.data ?? const [];
              if (snap.connectionState != ConnectionState.done) {
                return const SizedBox(height: 76);
              }
              if (checks.isEmpty) {
                return Padding(
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  child: Text(t.noChecksYet,
                      style: TextStyle(fontSize: 15, color: AppColors.muted)),
                );
              }
              return Column(
                children: [
                  for (final c in checks.take(2)) ...[
                    CheckTile(record: c),
                    const SizedBox(height: 10),
                  ],
                ],
              );
            },
          ),
        ],
      ),
    );
  }
}

/// The one main action of the app, as a solid paddy-green band:
/// a large title, one line of help and a big white button.
class _ScanBand extends StatelessWidget {
  final VoidCallback onTakePhoto;

  const _ScanBand({required this.onTakePhoto});

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    return Container(
      padding: const EdgeInsets.fromLTRB(20, 22, 20, 20),
      decoration: BoxDecoration(
        color: AppColors.primary,
        borderRadius: BorderRadius.circular(AppRadius.card),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            t.scanLeafTitle,
            style: const TextStyle(
              fontSize: 28,
              fontWeight: FontWeight.w700,
              color: Colors.white,
              height: 1.15,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            t.heroSubtitle,
            style: TextStyle(
              fontSize: 15,
              height: 1.45,
              color: Colors.white.withValues(alpha: 0.88),
            ),
          ),
          const SizedBox(height: 18),
          PgButton(
            t.takePhoto,
            kind: BtnKind.onGreen,
            icon: Icons.photo_camera_outlined,
            height: 56,
            onPressed: onTakePhoto,
          ),
        ],
      ),
    );
  }
}
