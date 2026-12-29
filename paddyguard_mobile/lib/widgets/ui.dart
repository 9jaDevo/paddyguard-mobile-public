import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../core/theme.dart';

// ---------------------------------------------------------------------------
// Brand
// ---------------------------------------------------------------------------

/// The PaddyGuard shield-and-grain logo, drawn in code so it stays sharp
/// at every size. Geometry is on a 100×100 grid (same as the design file).
class LogoMark extends StatelessWidget {
  final double size;
  final Color shield;
  final Color stalk;
  final Color grain;

  const LogoMark({
    super.key,
    this.size = 34,
    this.shield = AppColors.brandGreen,
    this.stalk = Colors.white,
    this.grain = AppColors.brandGold,
  });

  @override
  Widget build(BuildContext context) => CustomPaint(
        size: Size.square(size),
        painter: _LogoPainter(shield, stalk, grain),
      );
}

class _LogoPainter extends CustomPainter {
  final Color shield;
  final Color stalk;
  final Color grain;

  _LogoPainter(this.shield, this.stalk, this.grain);

  static const _grains = [
    (62.0, 33.0, 4.0, 7.0, 30.0),
    (66.0, 46.0, 4.0, 7.0, 55.0),
    (52.0, 40.0, 4.0, 7.0, -20.0),
    (62.0, 21.0, 3.5, 6.0, 20.0),
  ];

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.scale(size.width / 100);

    final shieldPath = Path()
      ..moveTo(50, 5)
      ..lineTo(87, 18)
      ..lineTo(87, 47)
      ..cubicTo(87, 72, 71, 88, 50, 96)
      ..cubicTo(29, 88, 13, 72, 13, 47)
      ..lineTo(13, 18)
      ..close();
    canvas.drawPath(shieldPath, Paint()..color = shield);

    canvas.drawPath(
      Path()
        ..moveTo(50, 84)
        ..cubicTo(49, 66, 51, 46, 61, 25),
      Paint()
        ..color = stalk
        ..style = PaintingStyle.stroke
        ..strokeWidth = 5
        ..strokeCap = StrokeCap.round,
    );
    canvas.drawPath(
      Path()
        ..moveTo(49, 72)
        ..cubicTo(38, 69, 31, 60, 31, 49)
        ..cubicTo(42, 52, 48, 60, 49, 72)
        ..close(),
      Paint()..color = stalk,
    );

    final grainPaint = Paint()..color = grain;
    for (final (cx, cy, rx, ry, deg) in _grains) {
      canvas.save();
      canvas.translate(cx, cy);
      canvas.rotate(deg * math.pi / 180);
      canvas.drawOval(
        Rect.fromCenter(center: Offset.zero, width: rx * 2, height: ry * 2),
        grainPaint,
      );
      canvas.restore();
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _LogoPainter old) =>
      old.shield != shield || old.stalk != stalk || old.grain != grain;
}

class Wordmark extends StatelessWidget {
  final double size;
  final bool onDark;

  const Wordmark({super.key, this.size = 20, this.onDark = false});

  @override
  // Never wraps: on a small screen or large font the name shrinks instead.
  Widget build(BuildContext context) => FittedBox(
        fit: BoxFit.scaleDown,
        alignment: Alignment.centerLeft,
        child: _text(),
      );

  Widget _text() => Text.rich(
        maxLines: 1,
        TextSpan(children: [
          TextSpan(
            text: 'Paddy',
            style: TextStyle(color: onDark ? AppColors.gold : AppColors.primary),
          ),
          TextSpan(
            text: 'Guard',
            style: TextStyle(color: onDark ? Colors.white : AppColors.ink),
          ),
        ]),
        style: TextStyle(fontSize: size, fontWeight: FontWeight.w700),
      );
}

// ---------------------------------------------------------------------------
// Colour tones used by chips, icon boxes and banners
// ---------------------------------------------------------------------------

enum Tone { green, red, gold, blue }

extension ToneColors on Tone {
  Color get fg => switch (this) {
        Tone.green => AppColors.primary,
        Tone.red => AppColors.red,
        Tone.gold => AppColors.amberText,
        Tone.blue => AppColors.blue,
      };

  Color get bg => switch (this) {
        Tone.green => AppColors.primarySoft,
        Tone.red => AppColors.redSoft,
        Tone.gold => AppColors.goldSoft,
        Tone.blue => AppColors.blueSoft,
      };
}

// ---------------------------------------------------------------------------
// Small building blocks
// ---------------------------------------------------------------------------

class StatusChip extends StatelessWidget {
  final String text;
  final Tone tone;
  final IconData? icon;

  const StatusChip(this.text, {super.key, this.tone = Tone.green, this.icon});

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
        decoration: BoxDecoration(
          color: tone.bg,
          borderRadius: BorderRadius.circular(AppRadius.chip),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (icon != null) ...[
              Icon(icon, size: 14, color: tone.fg),
              const SizedBox(width: 5),
            ],
            Flexible(
              child: Text(
                text,
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: tone.fg,
                ),
              ),
            ),
          ],
        ),
      );
}

class IconBox extends StatelessWidget {
  final IconData icon;
  final double size;
  final double iconSize;
  final Color? background;
  final Color? color;
  final double radius;

  const IconBox(
    this.icon, {
    super.key,
    this.size = 44,
    this.iconSize = 24,
    this.background,
    this.color,
    this.radius = 14,
  }) : _tone = null;

  /// Coloured icon (no tinted square behind it: the colour alone
  /// carries the meaning, and the layout stays quieter).
  const IconBox.tone(this.icon, Tone tone,
      {super.key, this.size = 44, this.iconSize = 24, this.radius = 14})
      : background = null,
        color = null,
        _tone = tone;

  final Tone? _tone;

  @override
  Widget build(BuildContext context) {
    final fg = color ?? _tone?.fg ?? AppColors.primary;
    final glyph = Icon(icon, size: iconSize, color: fg);
    // A background is drawn only where a screen asks for one
    // (for example white-on-green in a coloured band).
    if (background == null) {
      return SizedBox(width: size, height: size, child: Center(child: glyph));
    }
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(radius),
      ),
      child: glyph,
    );
  }
}

/// White rounded card with a hairline border.
class PgCard extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry padding;
  final VoidCallback? onTap;
  final Color? color;

  const PgCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(16),
    this.onTap,
    this.color,
  });

  @override
  Widget build(BuildContext context) => Material(
        color: color ?? AppColors.card,
        clipBehavior: Clip.antiAlias,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.card),
          side: BorderSide(color: AppColors.line),
        ),
        child: InkWell(
          onTap: onTap,
          child: Padding(padding: padding, child: child),
        ),
      );
}

/// Heading over a group of content. Plain text, no label above it.
class SectionHeading extends StatelessWidget {
  final String text;
  final Widget? trailing;

  const SectionHeading(this.text, {super.key, this.trailing});

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(top: 22, bottom: 8),
        child: Row(
          children: [
            Expanded(
              child: Text(
                text,
                style: const TextStyle(
                    fontSize: 18, fontWeight: FontWeight.w700, height: 1.3),
              ),
            ),
            ?trailing,
          ],
        ),
      );
}

/// One tappable row inside a [RowGroup]: icon, title, one line of detail
/// and a chevron. Used instead of a grid of icon tiles.
class LinkRow extends StatelessWidget {
  final IconData icon;
  final Color? iconColor;
  final String title;
  final String? subtitle;
  final VoidCallback onTap;

  const LinkRow({
    super.key,
    required this.icon,
    required this.title,
    required this.onTap,
    this.subtitle,
    this.iconColor,
  });

  @override
  Widget build(BuildContext context) => InkWell(
        onTap: onTap,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 64),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 10, 12),
            child: Row(
              children: [
                Icon(icon, size: 24, color: iconColor ?? AppColors.primary),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(title,
                          style: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w700,
                              height: 1.3)),
                      if (subtitle != null)
                        Text(subtitle!,
                            style: TextStyle(
                                fontSize: 14,
                                color: AppColors.muted,
                                height: 1.35)),
                    ],
                  ),
                ),
                Icon(Icons.chevron_right_rounded, color: AppColors.muted),
              ],
            ),
          ),
        ),
      );
}

/// Rows stacked in one bordered block with hairlines between them.
class RowGroup extends StatelessWidget {
  final List<Widget> children;

  const RowGroup({super.key, required this.children});

  @override
  Widget build(BuildContext context) => Material(
        color: AppColors.card,
        clipBehavior: Clip.antiAlias,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.card),
          side: BorderSide(color: AppColors.line),
        ),
        child: Column(
          children: [
            for (var i = 0; i < children.length; i++) ...[
              if (i > 0) Divider(height: 1, indent: 54, color: AppColors.line),
              children[i],
            ],
          ],
        ),
      );
}

enum BtnKind { primary, outline, onGreen, light }

class PgButton extends StatelessWidget {
  final String label;
  final VoidCallback? onPressed;
  final BtnKind kind;
  final IconData? icon;
  final double height;

  const PgButton(
    this.label, {
    super.key,
    required this.onPressed,
    this.kind = BtnKind.primary,
    this.icon,
    this.height = 52,
  });

  @override
  Widget build(BuildContext context) {
    final (bg, fg, border) = switch (kind) {
      BtnKind.primary => (AppColors.primary, Colors.white, null),
      BtnKind.outline => (AppColors.card, AppColors.primary, AppColors.primary),
      BtnKind.onGreen => (Colors.white, AppColors.primary, null),
      BtnKind.light => (AppColors.track, AppColors.ink, null),
    };
    final disabled = onPressed == null;

    return Opacity(
      opacity: disabled ? 0.5 : 1,
      child: SizedBox(
        height: height,
        child: Material(
          color: bg,
          clipBehavior: Clip.antiAlias,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppRadius.button),
            side: border == null
                ? BorderSide.none
                : BorderSide(color: border, width: 2),
          ),
          child: InkWell(
            onTap: onPressed,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12),
              child: Center(
                // Long Sinhala/Tamil labels shrink instead of overflowing.
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (icon != null) ...[
                        Icon(icon, size: 20, color: fg),
                        const SizedBox(width: 10),
                      ],
                      Text(
                        label,
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                          color: fg,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Back arrow + title, used at the top of most screens.
class TopBar extends StatelessWidget {
  final String title;
  final VoidCallback onBack;
  final bool dark;
  final Widget? trailing;

  const TopBar({
    super.key,
    required this.title,
    required this.onBack,
    this.dark = false,
    this.trailing,
  });

  @override
  Widget build(BuildContext context) {
    final color = dark ? Colors.white : AppColors.ink;
    return Padding(
      padding: const EdgeInsets.fromLTRB(4, 6, 16, 4),
      child: Row(
        children: [
          IconButton(
            tooltip: MaterialLocalizations.of(context).backButtonTooltip,
            icon: Icon(Icons.arrow_back_ios_new_rounded, color: color, size: 22),
            onPressed: onBack,
          ),
          const SizedBox(width: 2),
          Expanded(
            // Long Sinhala/Tamil titles shrink to fit instead of being cut off.
            child: FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: Text(
                title,
                maxLines: 1,
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w700,
                  color: color,
                ),
              ),
            ),
          ),
          ?trailing,
        ],
      ),
    );
  }
}

/// Bulleted or numbered list of advice lines.
class BulletList extends StatelessWidget {
  final List<String> items;
  final bool numbered;
  final double fontSize;

  const BulletList(
    this.items, {
    super.key,
    this.numbered = false,
    this.fontSize = 15,
  });

  @override
  Widget build(BuildContext context) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (var i = 0; i < items.length; i++)
            Padding(
              padding: EdgeInsets.only(bottom: i == items.length - 1 ? 0 : 10),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (numbered)
                    Container(
                      width: 24,
                      height: 24,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: AppColors.primary,
                        shape: BoxShape.circle,
                      ),
                      child: Text(
                        '${i + 1}',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    )
                  else
                    SizedBox(
                      width: 12,
                      height: fontSize * 1.45,
                      child: Center(
                        child: Container(
                          width: 7,
                          height: 7,
                          decoration: BoxDecoration(
                            color: AppColors.primary,
                            shape: BoxShape.circle,
                          ),
                        ),
                      ),
                    ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      items[i],
                      style: TextStyle(fontSize: fontSize, height: 1.45),
                    ),
                  ),
                ],
              ),
            ),
        ],
      );
}

/// Coloured message box (warnings, confirmations).
class InfoBanner extends StatelessWidget {
  final String text;
  final Tone tone;
  final IconData icon;

  const InfoBanner(this.text,
      {super.key, this.tone = Tone.gold, this.icon = Icons.warning_amber_rounded});

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: tone == Tone.gold ? AppColors.amberSoft : tone.bg,
          borderRadius: BorderRadius.circular(AppRadius.card),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, size: 20, color: tone.fg),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                text,
                style: TextStyle(
                  fontSize: 14,
                  height: 1.45,
                  fontWeight: FontWeight.w600,
                  color: tone.fg,
                ),
              ),
            ),
          ],
        ),
      );
}

/// White strip pinned to the bottom of a screen (nav bar, action buttons).
/// Paints behind the Android gesture/navigation bar too.
class BottomBarArea extends StatelessWidget {
  final Widget child;
  final Color? color;
  final bool topLine;

  const BottomBarArea({
    super.key,
    required this.child,
    this.color,
    this.topLine = true,
  });

  @override
  Widget build(BuildContext context) => DecoratedBox(
        decoration: BoxDecoration(
          color: color ?? AppColors.card,
          border: topLine
              ? Border(top: BorderSide(color: AppColors.line))
              : null,
        ),
        child: SafeArea(top: false, child: child),
      );
}

/// Two buttons side by side at the bottom of Result screens.
class ActionBar extends StatelessWidget {
  final Widget left;
  final Widget right;

  const ActionBar({super.key, required this.left, required this.right});

  @override
  Widget build(BuildContext context) => BottomBarArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
          child: Row(
            children: [
              Expanded(child: left),
              const SizedBox(width: 10),
              Expanded(child: right),
            ],
          ),
        ),
      );
}

// ---------------------------------------------------------------------------
// Sheets and dialogs
// ---------------------------------------------------------------------------

/// Bottom sheet with an icon, a title and a close button.
Future<void> showPgSheet(
  BuildContext context, {
  required IconData icon,
  required Tone tone,
  required String title,
  required List<Widget> children,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    backgroundColor: AppColors.card,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(AppRadius.sheet)),
    ),
    builder: (context) => ConstrainedBox(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.sizeOf(context).height * 0.85,
      ),
      child: SafeArea(
        top: false,
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                children: [
                  IconBox.tone(icon, tone, size: 40, iconSize: 22, radius: 12),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      title,
                      style: const TextStyle(
                        fontSize: 19,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  IconButton.filledTonal(
                    style: IconButton.styleFrom(
                      backgroundColor: AppColors.track,
                      foregroundColor: AppColors.ink,
                    ),
                    icon: const Icon(Icons.close_rounded),
                    onPressed: () => Navigator.of(context).pop(),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              ...children,
            ],
          ),
        ),
      ),
    ),
  );
}

/// Centred confirm dialog. Returns true when the main action is chosen.
Future<bool> showPgConfirm(
  BuildContext context, {
  required IconData icon,
  required String title,
  required String body,
  required String cancel,
  required String confirm,
}) async {
  final ok = await showDialog<bool>(
    context: context,
    builder: (context) => Dialog(
      backgroundColor: AppColors.card,
      shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.sheet)),
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 36, color: AppColors.primary),
            const SizedBox(height: 14),
            Text(
              title,
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 19, fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 8),
            Text(
              body,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 15,
                height: 1.45,
                color: AppColors.muted,
              ),
            ),
            const SizedBox(height: 20),
            Row(
              children: [
                Expanded(
                  child: PgButton(
                    cancel,
                    kind: BtnKind.light,
                    height: 48,
                    onPressed: () => Navigator.of(context).pop(false),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: PgButton(
                    confirm,
                    height: 48,
                    onPressed: () => Navigator.of(context).pop(true),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    ),
  );
  return ok ?? false;
}

/// Light status-bar icons on dark screens, dark icons on light screens.
class StatusBarStyle extends StatelessWidget {
  final bool dark;
  final Widget child;

  const StatusBarStyle({super.key, required this.dark, required this.child});

  @override
  Widget build(BuildContext context) => AnnotatedRegion<SystemUiOverlayStyle>(
        // In the dark theme every screen is dark, so icons are always light.
        value: (dark || AppColors.isDark
                ? SystemUiOverlayStyle.light
                : SystemUiOverlayStyle.dark)
            .copyWith(statusBarColor: Colors.transparent),
        child: child,
      );
}
