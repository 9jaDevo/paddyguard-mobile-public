import 'dart:ui' as ui;

import 'package:camera/camera.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../core/theme.dart';
import '../l10n/generated/app_localizations.dart';
import '../widgets/ui.dart';
import 'analysing_screen.dart';

/// Full-screen camera with a leaf guide frame.
/// Falls back to the phone's camera app if the camera can't be opened.
class CameraScreen extends StatefulWidget {
  const CameraScreen({super.key});

  @override
  State<CameraScreen> createState() => _CameraScreenState();
}

class _CameraScreenState extends State<CameraScreen>
    with WidgetsBindingObserver {
  CameraController? _controller;
  bool _failed = false;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _initCamera();
  }

  Future<void> _initCamera() async {
    try {
      final cameras = await availableCameras();
      if (cameras.isEmpty) throw StateError('No camera');
      final back = cameras.firstWhere(
        (c) => c.lensDirection == CameraLensDirection.back,
        orElse: () => cameras.first,
      );
      final controller = CameraController(
        back,
        ResolutionPreset.high,
        enableAudio: false,
        imageFormatGroup: ImageFormatGroup.jpeg,
      );
      await controller.initialize();
      if (!mounted) {
        await controller.dispose();
        return;
      }
      setState(() {
        _controller = controller;
        _failed = false;
        _torch = false;
      });
    } catch (_) {
      if (mounted) setState(() => _failed = true);
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    // Release the camera while the app is in the background.
    final controller = _controller;
    if (state == AppLifecycleState.inactive && controller != null) {
      _controller = null;
      controller.dispose();
      if (mounted) setState(() {});
    } else if (state == AppLifecycleState.resumed && _controller == null) {
      _initCamera();
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _controller?.dispose();
    super.dispose();
  }

  /// Torch on/off: helps weak cameras in poor light.
  bool _torch = false;

  /// Where the farmer last tapped to focus (shown as a ring briefly).
  Offset? _focusAt;

  Future<void> _toggleTorch() async {
    final controller = _controller;
    if (controller == null || !controller.value.isInitialized) return;
    try {
      await controller.setFlashMode(_torch ? FlashMode.off : FlashMode.torch);
      setState(() => _torch = !_torch);
    } catch (_) {
      // Phone has no flash: keep the button off.
    }
  }

  /// Tap on the leaf to focus and set the exposure there (low-cost cameras
  /// often focus on the background instead).
  Future<void> _focus(Offset at, Size size) async {
    final controller = _controller;
    if (controller == null || !controller.value.isInitialized) return;
    final point = Offset(
      (at.dx / size.width).clamp(0.0, 1.0),
      (at.dy / size.height).clamp(0.0, 1.0),
    );
    setState(() => _focusAt = at);
    try {
      await controller.setFocusPoint(point);
      await controller.setExposurePoint(point);
    } catch (_) {
      // Fixed-focus cameras do not support this.
    }
    await Future.delayed(const Duration(milliseconds: 900));
    if (mounted) setState(() => _focusAt = null);
  }

  Future<void> _shoot() async {
    final controller = _controller;
    if (_busy || controller == null || !controller.value.isInitialized) return;
    setState(() => _busy = true);
    try {
      final photo = await controller.takePicture();
      await _analyse(photo.path);
    } catch (_) {
      // Ignore a failed shot; the farmer can simply press again.
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _pick(ImageSource source) async {
    if (_busy) return;
    final photo = await ImagePicker().pickImage(
      source: source,
      maxWidth: 1024, // plenty for a 224×224 model; keeps memory low
      imageQuality: 90,
    );
    if (photo == null) return;
    await _analyse(photo.path);
  }

  Future<void> _analyse(String path) async {
    if (!mounted) return;
    await Navigator.of(context).push(
      PageRouteBuilder<void>(
        transitionDuration: const Duration(milliseconds: 300),
        pageBuilder: (_, _, _) => AnalysingScreen(imagePath: path),
        transitionsBuilder: (_, a, _, child) =>
            FadeTransition(opacity: a, child: child),
      ),
    );
  }

  void _showTips() {
    final t = AppLocalizations.of(context);
    showPgSheet(
      context,
      icon: Icons.photo_camera_outlined,
      tone: Tone.green,
      title: t.photoTipsTitle,
      children: [
        BulletList([t.photoTip1, t.photoTip2, t.photoTip3, t.photoTip4],
            numbered: true),
        const SizedBox(height: 16),
        PgButton(t.gotIt, onPressed: () => Navigator.of(context).pop()),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final controller = _controller;

    return StatusBarStyle(
      dark: true,
      child: Scaffold(
        backgroundColor: AppColors.camera,
        body: SafeArea(
          bottom: false,
          child: Column(
            children: [
              TopBar(
                title: t.cameraTitle,
                dark: true,
                onBack: () => Navigator.of(context).pop(),
                trailing: controller != null && !_failed
                    ? IconButton(
                        tooltip: _torch ? t.lightOff : t.lightOn,
                        onPressed: _toggleTorch,
                        icon: Icon(
                          _torch
                              ? Icons.flashlight_on_rounded
                              : Icons.flashlight_off_rounded,
                          color: _torch ? AppColors.brandGold : Colors.white,
                        ),
                      )
                    : null,
              ),
              Expanded(
                child: LayoutBuilder(
                  builder: (context, box) => GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTapUp: (d) => _focus(d.localPosition, box.biggest),
                    child: Stack(
                  fit: StackFit.expand,
                  children: [
                    if (controller != null && controller.value.isInitialized)
                      _CoverPreview(controller: controller),
                    if (_failed)
                      _CameraFallback(onOpen: () => _pick(ImageSource.camera))
                    else
                      _GuideOverlay(tip: t.cameraTip),
                    if (_focusAt != null)
                      Positioned(
                        left: _focusAt!.dx - 32,
                        top: _focusAt!.dy - 32,
                        child: IgnorePointer(
                          child: Container(
                            width: 64,
                            height: 64,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              border: Border.all(
                                  color: AppColors.brandGold, width: 2.5),
                            ),
                          ),
                        ),
                      ),
                    if (_busy)
                      const ColoredBox(
                        color: Color(0x66000000),
                        child: Center(
                          child: CircularProgressIndicator(color: Colors.white),
                        ),
                      ),
                  ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
        bottomNavigationBar: BottomBarArea(
          color: Colors.black,
          topLine: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(28, 18, 28, 18),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                _SideButton(
                  icon: Icons.photo_library_outlined,
                  label: t.gallery,
                  onTap: () => _pick(ImageSource.gallery),
                ),
                _Shutter(
                  onTap: _failed ? () => _pick(ImageSource.camera) : _shoot,
                  label: t.takePhoto,
                ),
                _SideButton(
                  icon: Icons.info_outline_rounded,
                  label: t.tips,
                  onTap: _showTips,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Fills the area with the camera image (cropped, not stretched).
class _CoverPreview extends StatelessWidget {
  final CameraController controller;

  const _CoverPreview({required this.controller});

  @override
  Widget build(BuildContext context) => LayoutBuilder(
        builder: (context, box) {
          // aspectRatio is landscape (width / height of the sensor image).
          final ratio = controller.value.aspectRatio;
          return ClipRect(
            child: FittedBox(
              fit: BoxFit.cover,
              child: SizedBox(
                width: box.maxWidth,
                height: box.maxWidth * ratio,
                child: CameraPreview(controller),
              ),
            ),
          );
        },
      );
}

class _GuideOverlay extends StatelessWidget {
  final String tip;

  const _GuideOverlay({required this.tip});

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
              decoration: BoxDecoration(
                color: Colors.black.withValues(alpha: 0.55),
                borderRadius: BorderRadius.circular(999),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.info_outline_rounded,
                      size: 18, color: Colors.white),
                  const SizedBox(width: 8),
                  Flexible(
                    child: Text(
                      tip,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),
            const SizedBox(
              width: 290,
              height: 290,
              child: CustomPaint(painter: _DashedFramePainter()),
            ),
          ],
        ),
      );
}

class _DashedFramePainter extends CustomPainter {
  const _DashedFramePainter();

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = Colors.white.withValues(alpha: 0.8)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3
      ..strokeCap = StrokeCap.round;
    final path = Path()
      ..addRRect(RRect.fromRectAndRadius(
        (Offset.zero & size).deflate(1.5),
        const Radius.circular(28),
      ));
    for (final ui.PathMetric metric in path.computeMetrics()) {
      var d = 0.0;
      while (d < metric.length) {
        canvas.drawPath(metric.extractPath(d, d + 14), paint);
        d += 24;
      }
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _CameraFallback extends StatelessWidget {
  final VoidCallback onOpen;

  const _CameraFallback({required this.onOpen});

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    return Padding(
      padding: const EdgeInsets.all(32),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Icon(Icons.no_photography_outlined,
              size: 56, color: Colors.white70),
          const SizedBox(height: 16),
          Text(
            t.cameraUnavailable,
            textAlign: TextAlign.center,
            style: const TextStyle(color: Colors.white, fontSize: 15, height: 1.45),
          ),
          const SizedBox(height: 20),
          PgButton(
            t.takePhotoFallback,
            kind: BtnKind.onGreen,
            icon: Icons.photo_camera_outlined,
            onPressed: onOpen,
          ),
        ],
      ),
    );
  }
}

class _SideButton extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;

  const _SideButton(
      {required this.icon, required this.label, required this.onTap});

  @override
  Widget build(BuildContext context) => SizedBox(
        width: 84,
        child: InkWell(
          borderRadius: BorderRadius.circular(AppRadius.card),
          onTap: onTap,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              IconBox(
                icon,
                size: 52,
                background: Colors.white.withValues(alpha: 0.14),
                color: Colors.white,
              ),
              const SizedBox(height: 6),
              Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
      );
}

class _Shutter extends StatelessWidget {
  final VoidCallback onTap;
  final String label;

  const _Shutter({required this.onTap, required this.label});

  @override
  Widget build(BuildContext context) => Semantics(
        button: true,
        label: label,
        child: GestureDetector(
          onTap: onTap,
          child: Container(
            width: 84,
            height: 84,
            padding: const EdgeInsets.all(6),
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(color: Colors.white, width: 5),
            ),
            child: const DecoratedBox(
              decoration:
                  BoxDecoration(color: Colors.white, shape: BoxShape.circle),
            ),
          ),
        ),
      );
}
