import 'dart:convert';
import 'dart:typed_data';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:employeer_app/data/services/app_update_service.dart';
import 'package:employeer_app/ui/core/app_strings.dart';

Future<String?> showProfileImageCropDialog(
  BuildContext context, {
  required Uint8List imageBytes,
  required LanguageController lang,
}) {
  return showDialog<String>(
    context: context,
    barrierDismissible: false,
    builder: (_) => _ProfileImageCropDialog(
      imageBytes: imageBytes,
      lang: lang,
    ),
  );
}

class _ProfileImageCropDialog extends StatefulWidget {
  const _ProfileImageCropDialog({
    required this.imageBytes,
    required this.lang,
  });

  final Uint8List imageBytes;
  final LanguageController lang;

  @override
  State<_ProfileImageCropDialog> createState() =>
      _ProfileImageCropDialogState();
}

class _ProfileImageCropDialogState extends State<_ProfileImageCropDialog> {
  final GlobalKey _cropKey = GlobalKey();
  final TransformationController _transformCtrl = TransformationController();
  int _quarterTurns = 0;
  double _zoom = 1.0;
  bool _saving = false;

  @override
  void dispose() {
    _transformCtrl.dispose();
    super.dispose();
  }

  void _setZoom(double nextZoom) {
    final clamped = nextZoom.clamp(1.0, 4.0);
    final current = _transformCtrl.value.clone();
    final currentScale = current.getMaxScaleOnAxis();
    if (currentScale > 0) {
      final ratio = clamped / currentScale;
      current.scaleByDouble(ratio, ratio, 1.0, 1.0);
      _transformCtrl.value = current;
    }
    setState(() => _zoom = clamped);
  }

  Future<void> _applyCrop() async {
    setState(() => _saving = true);
    try {
      final boundary =
          _cropKey.currentContext?.findRenderObject() as RenderRepaintBoundary?;
      if (boundary == null) {
        if (mounted) Navigator.pop(context);
        return;
      }
      final image = await boundary.toImage(pixelRatio: 1.0);
      final byteData = await image.toByteData(format: ui.ImageByteFormat.png);
      image.dispose();
      if (byteData == null) {
        if (mounted) Navigator.pop(context);
        return;
      }
      final pngBytes = byteData.buffer.asUint8List();
      final compressed =
          await AppUpdateService.compressImageBytesToBase64(pngBytes);
      final result = compressed ?? base64Encode(pngBytes);
      if (mounted) Navigator.pop(context, result);
    } catch (_) {
      if (mounted) Navigator.pop(context);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final lang = widget.lang;
    return AlertDialog(
      title: Text(lang.tr('Crop Profile Photo', 'প্রোফাইল ছবি ক্রপ করুন')),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            lang.tr(
              'Drag, pinch-zoom, or rotate to center your photo inside the circle.',
              'ছবিটি টেনে, জুম করে বা ঘুরিয়ে বৃত্তের মাঝখানে বসান।',
            ),
            style: Theme.of(context).textTheme.bodySmall,
          ),
          const SizedBox(height: 12),
          SizedBox(
            width: 240,
            height: 240,
            child: ClipRRect(
              borderRadius: BorderRadius.circular(16),
              child: Stack(
                fit: StackFit.expand,
                children: [
                  RepaintBoundary(
                    key: _cropKey,
                    child: Container(
                      color: Colors.black,
                      child: InteractiveViewer(
                        transformationController: _transformCtrl,
                        minScale: 1.0,
                        maxScale: 4.0,
                        boundaryMargin: const EdgeInsets.all(60),
                        onInteractionUpdate: (_) {
                          final scale = _transformCtrl.value
                              .getMaxScaleOnAxis()
                              .clamp(1.0, 4.0);
                          if ((scale - _zoom).abs() > 0.05) {
                            setState(() => _zoom = scale);
                          }
                        },
                        child: RotatedBox(
                          quarterTurns: _quarterTurns,
                          child: Image.memory(
                            widget.imageBytes,
                            fit: BoxFit.contain,
                          ),
                        ),
                      ),
                    ),
                  ),
                  IgnorePointer(
                    child: CustomPaint(
                      painter: _CircleCropOverlayPainter(),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              IconButton(
                tooltip: lang.tr('Rotate', 'ঘোরান'),
                onPressed: _saving
                    ? null
                    : () => setState(() => _quarterTurns = (_quarterTurns + 1) % 4),
                icon: const Icon(Icons.rotate_right_rounded),
              ),
              const Icon(Icons.zoom_out_rounded, size: 18),
              Expanded(
                child: Slider(
                  value: _zoom,
                  min: 1.0,
                  max: 4.0,
                  onChanged: _saving ? null : _setZoom,
                ),
              ),
              const Icon(Icons.zoom_in_rounded, size: 18),
            ],
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: _saving ? null : () => Navigator.pop(context),
          child: Text(lang.tr('Cancel', 'বাতিল')),
        ),
        FilledButton.icon(
          onPressed: _saving ? null : _applyCrop,
          icon: _saving
              ? const SizedBox(
                  width: 16,
                  height: 16,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : const Icon(Icons.check_rounded),
          label: Text(lang.tr('Crop & Use', 'ক্রপ ও সেভ')),
        ),
      ],
    );
  }
}

class _CircleCropOverlayPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = (size.shortestSide / 2) - 4;
    final fullRect = Offset.zero & size;

    final path = Path()
      ..addRect(fullRect)
      ..addOval(Rect.fromCircle(center: center, radius: radius))
      ..fillType = PathFillType.evenOdd;

    canvas.drawPath(
      path,
      Paint()..color = Colors.black.withValues(alpha: 0.52),
    );
    canvas.drawCircle(
      center,
      radius,
      Paint()
        ..color = Colors.white.withValues(alpha: 0.9)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
