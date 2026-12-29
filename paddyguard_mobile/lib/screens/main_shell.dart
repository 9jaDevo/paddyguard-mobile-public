import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/shell_controller.dart';
import '../core/theme.dart';
import '../l10n/generated/app_localizations.dart';
import '../widgets/ui.dart';
import 'help_map_screen.dart';
import 'home_screen.dart';
import 'scan_screen.dart';
import 'soil_screen.dart';

/// Home / Soil / Help tabs with the bottom navigation bar.
/// "Scan" opens the full-screen camera on top instead of a tab.
class MainShell extends StatelessWidget {
  const MainShell({super.key});

  static void openCamera(BuildContext context) => Navigator.of(context)
      .push(MaterialPageRoute(builder: (_) => const CameraScreen()));

  @override
  Widget build(BuildContext context) {
    final shell = context.watch<ShellController>();

    return PopScope(
      // Android back on Soil/Help returns to Home before leaving the app.
      canPop: shell.index == ShellController.home,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) shell.go(ShellController.home);
      },
      child: StatusBarStyle(
        dark: false,
        child: Scaffold(
          body: AnimatedSwitcher(
            duration: const Duration(milliseconds: 200),
            child: KeyedSubtree(
              key: ValueKey(shell.index),
              child: switch (shell.index) {
                ShellController.soil => SoilScreen(
                    onBack: () => shell.go(ShellController.home)),
                ShellController.help => HelpScreen(
                    onBack: () => shell.go(ShellController.home)),
                _ => const HomeScreen(),
              },
            ),
          ),
          bottomNavigationBar: BottomBarArea(
            child: AppNavBar(
              index: shell.index,
              onTap: (i) => i == ShellController.scan
                  ? openCamera(context)
                  : shell.go(i),
            ),
          ),
        ),
      ),
    );
  }
}

class AppNavBar extends StatelessWidget {
  final int index;
  final ValueChanged<int> onTap;

  const AppNavBar({super.key, required this.index, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final items = [
      (Icons.home_outlined, Icons.home_rounded, t.navHome),
      (Icons.photo_camera_outlined, Icons.photo_camera, t.navScan),
      (Icons.sensors_outlined, Icons.sensors, t.navSoil),
      (Icons.location_on_outlined, Icons.location_on, t.navHelp),
    ];

    return Padding(
      padding: const EdgeInsets.fromLTRB(8, 8, 8, 8),
      child: Row(
        children: [
          for (var i = 0; i < items.length; i++)
            Expanded(
              child: _NavItem(
                icon: i == index ? items[i].$2 : items[i].$1,
                label: items[i].$3,
                active: i == index,
                onTap: () => onTap(i),
              ),
            ),
        ],
      ),
    );
  }
}

class _NavItem extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool active;
  final VoidCallback onTap;

  const _NavItem({
    required this.icon,
    required this.label,
    required this.active,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final color = active ? AppColors.primary : AppColors.muted;
    return Semantics(
      button: true,
      selected: active,
      label: label,
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 2),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                width: 60,
                height: 32,
                decoration: BoxDecoration(
                  color: active ? AppColors.primarySoft : Colors.transparent,
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Icon(icon, size: 22, color: color),
              ),
              const SizedBox(height: 4),
              // Shrink long labels (e.g. "මුල් පිටුව") rather than cut them.
              FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  label,
                  maxLines: 1,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: active ? FontWeight.w700 : FontWeight.w500,
                    color: color,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
