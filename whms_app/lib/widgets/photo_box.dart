import 'dart:io';
import 'package:flutter/material.dart';
import '../theme/app_theme.dart';

class PhotoBox extends StatelessWidget {
  final String? photoPath;
  final String label;
  final VoidCallback? onTap;

  const PhotoBox({
    super.key,
    this.photoPath,
    this.label = 'Add Photo',
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final hasPhoto = photoPath != null && photoPath!.isNotEmpty;

    return GestureDetector(
      onTap: onTap,
      child: AspectRatio(
        aspectRatio: 4 / 3,
        child: Container(
          decoration: BoxDecoration(
            color: AppColors.gray100,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: AppColors.gray200,
              style: hasPhoto ? BorderStyle.solid : BorderStyle.none,
            ),
          ),
          clipBehavior: Clip.antiAlias,
          child: hasPhoto
              ? _buildImage()
              : CustomPaint(
                  painter: _DashedBorderPainter(color: AppColors.gray400),
                  child: Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(Icons.add_a_photo_outlined,
                            size: 32, color: AppColors.gray400),
                        const SizedBox(height: 8),
                        Text(
                          label,
                          style: const TextStyle(
                            fontSize: 13,
                            color: AppColors.gray400,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
        ),
      ),
    );
  }

  Widget _buildImage() {
    return Stack(
      fit: StackFit.expand,
      children: [
        Image.file(
          File(photoPath!),
          fit: BoxFit.cover,
          errorBuilder: (_, __, ___) => const Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.broken_image_outlined, size: 32, color: AppColors.gray400),
                SizedBox(height: 4),
                Text('Image not found', style: TextStyle(fontSize: 11, color: AppColors.gray400)),
              ],
            ),
          ),
        ),
        if (onTap != null)
          Positioned(
            right: 6,
            bottom: 6,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              decoration: BoxDecoration(
                color: Colors.black54,
                borderRadius: BorderRadius.circular(6),
              ),
              child: const Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.refresh, size: 14, color: Colors.white),
                  SizedBox(width: 4),
                  Text('Retake', style: TextStyle(fontSize: 11, color: Colors.white, fontWeight: FontWeight.w600)),
                ],
              ),
            ),
          ),
      ],
    );
  }
}

class _DashedBorderPainter extends CustomPainter {
  final Color color;

  _DashedBorderPainter({required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = 1.5
      ..style = PaintingStyle.stroke;

    const dashWidth = 6.0;
    const dashSpace = 4.0;
    final rrect = RRect.fromRectAndRadius(
      Rect.fromLTWH(0, 0, size.width, size.height),
      const Radius.circular(12),
    );

    final path = Path()..addRRect(rrect);
    final metrics = path.computeMetrics().first;
    double distance = 0;
    while (distance < metrics.length) {
      final end = distance + dashWidth;
      canvas.drawPath(
        metrics.extractPath(distance, end > metrics.length ? metrics.length : end),
        paint,
      );
      distance = end + dashSpace;
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
