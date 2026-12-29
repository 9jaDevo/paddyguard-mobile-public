import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/app_settings.dart';
import '../core/theme.dart';
import '../widgets/ui.dart';
import 'main_shell.dart';
import 'onboarding_screen.dart';

/// Brand screen shown for a moment at launch. On the first launch it is
/// followed by Welcome -> language -> feature guide; after that, the app.
class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {
  @override
  void initState() {
    super.initState();
    Future.delayed(const Duration(milliseconds: 1400), _next);
  }

  void _next() {
    if (!mounted) return;
    final s = context.read<AppSettings>();
    final Widget next = !s.hasChosenLanguage
        ? const WelcomeScreen()
        : !s.guideSeen
            ? const FeatureGuideScreen()
            : const MainShell();
    Navigator.of(context).pushReplacement(fadeRoute(next));
  }

  @override
  Widget build(BuildContext context) {
    const tagline = TextStyle(fontSize: 15, color: AppColors.brandMist);
    return StatusBarStyle(
      dark: true,
      child: Scaffold(
        backgroundColor: AppColors.brandGreen,
        body: SafeArea(
          // Full width: without this the column shrinks to its widest line
          // and sits against the left edge.
          child: SizedBox(
            width: double.infinity,
            child: Column(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              const Spacer(),
              const LogoMark(
                size: 128,
                shield: Colors.white,
                stalk: AppColors.brandGreen,
                grain: AppColors.brandGold,
              ),
              const SizedBox(height: 16),
              const Wordmark(size: 36, onDark: true),
              const SizedBox(height: 12),
              const Text('Crop disease & soil checks',
                  textAlign: TextAlign.center, style: tagline),
              const SizedBox(height: 4),
              const Text('බෝග රෝග සහ පස පරීක්ෂාව',
                  textAlign: TextAlign.center, style: tagline),
              const SizedBox(height: 4),
              Text('பயிர் நோய் மற்றும் மண் பரிசோதனை',
                  textAlign: TextAlign.center,
                  style: tagline.copyWith(fontSize: 14)),
              const Spacer(),
              Text(
                'Rajarata University of Sri Lanka',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 12,
                  color: Colors.white.withValues(alpha: 0.75),
                ),
              ),
              const SizedBox(height: 24),
            ],
          ),
          ),
        ),
      ),
    );
  }
}

/// Cross-fade between screens (splash, language change).
Route<T> fadeRoute<T>(Widget page) => PageRouteBuilder<T>(
      transitionDuration: const Duration(milliseconds: 400),
      pageBuilder: (_, _, _) => page,
      transitionsBuilder: (_, animation, _, child) =>
          FadeTransition(opacity: animation, child: child),
    );
