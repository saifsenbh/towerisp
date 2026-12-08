import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../../../core/utils/formatters.dart';
import '../theme/app_theme.dart';

class FinancialBarItem {
  final String label;
  final double value;
  final Color color;

  const FinancialBarItem({
    required this.label,
    required this.value,
    required this.color,
  });
}

/// Animated horizontal breakdown bars for Profit & Loss reports.
class AnimatedFinancialBarChart extends StatelessWidget {
  final List<FinancialBarItem> items;

  const AnimatedFinancialBarChart({super.key, required this.items});

  @override
  Widget build(BuildContext context) {
    final maxValue = items.fold<double>(
      1,
      (prev, e) => math.max(prev, e.value.abs()),
    );

    return Column(
      children: [
        for (var i = 0; i < items.length; i++) ...[
          _AnimatedBarRow(
            item: items[i],
            ratio: (items[i].value.abs() / maxValue).clamp(0.0, 1.0),
            delayMs: i * 90,
          ),
          if (i != items.length - 1) const SizedBox(height: 14),
        ],
      ],
    );
  }
}

class _AnimatedBarRow extends StatelessWidget {
  final FinancialBarItem item;
  final double ratio;
  final int delayMs;

  const _AnimatedBarRow({
    required this.item,
    required this.ratio,
    required this.delayMs,
  });

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: ratio),
      duration: Duration(milliseconds: 650 + delayMs),
      curve: Curves.easeOutCubic,
      builder: (context, animatedRatio, _) {
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: 9,
                  height: 9,
                  decoration: BoxDecoration(
                    color: item.color,
                    shape: BoxShape.circle,
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    item.label,
                    style: context.textTheme.bodySmall?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                Text(
                  AppFormatters.currency(item.value),
                  style: context.textTheme.labelLarge?.copyWith(
                    fontSize: 13,
                    color: item.value < 0 ? AppColors.rose : null,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 7),
            LayoutBuilder(
              builder: (context, constraints) {
                final fillWidth =
                    math.max(6.0, constraints.maxWidth * animatedRatio);
                return Stack(
                  children: [
                    Container(
                      height: 10,
                      width: constraints.maxWidth,
                      decoration: BoxDecoration(
                        color: context.cardElevatedBg,
                        borderRadius: BorderRadius.circular(999),
                      ),
                    ),
                    Container(
                      height: 10,
                      width: item.value == 0 ? 0 : fillWidth,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(999),
                        gradient: LinearGradient(
                          colors: [
                            item.color.withValues(alpha: 0.72),
                            item.color,
                          ],
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: item.color.withValues(alpha: 0.35),
                            blurRadius: 8,
                          ),
                        ],
                      ),
                    ),
                  ],
                );
              },
            ),
          ],
        );
      },
    );
  }
}

/// Animated sweeping radial donut gauge for cash collection rate.
class AnimatedCollectionGauge extends StatelessWidget {
  final double paidAmount;
  final double unpaidAmount;
  final double size;

  const AnimatedCollectionGauge({
    super.key,
    required this.paidAmount,
    required this.unpaidAmount,
    this.size = 136,
  });

  @override
  Widget build(BuildContext context) {
    final total = paidAmount + unpaidAmount;
    final ratio = total <= 0 ? 0.0 : (paidAmount / total).clamp(0.0, 1.0);

    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: ratio),
      duration: const Duration(milliseconds: 900),
      curve: Curves.easeOutCubic,
      builder: (context, animatedRatio, _) {
        final percent = (animatedRatio * 100).round();
        return SizedBox(
          width: size,
          height: size,
          child: CustomPaint(
            painter: _DonutGaugePainter(
              progress: animatedRatio,
              trackColor: context.cardElevatedBg,
              accentColor: ratio >= 0.75
                  ? AppColors.emerald
                  : ratio >= 0.45
                      ? AppColors.amber
                      : AppColors.rose,
            ),
            child: Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    '$percent%',
                    style: context.textTheme.headlineMedium?.copyWith(
                      fontSize: 24,
                      fontWeight: FontWeight.w900,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                  Text(
                    'نسبة التحصيل',
                    style: context.textTheme.labelSmall,
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

class _DonutGaugePainter extends CustomPainter {
  final double progress;
  final Color trackColor;
  final Color accentColor;

  _DonutGaugePainter({
    required this.progress,
    required this.trackColor,
    required this.accentColor,
  });

  @override
  void paint(Canvas canvas, Size size) {
    const strokeWidth = 12.0;
    final rect = Offset.zero & size;
    final insetRect = rect.deflate(strokeWidth / 2 + 2);

    final trackPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..color = trackColor
      ..strokeCap = StrokeCap.round;

    canvas.drawArc(insetRect, 0, math.pi * 2, false, trackPaint);

    if (progress <= 0) return;

    final sweep = math.pi * 2 * progress;
    final progressPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.round
      ..shader = SweepGradient(
        startAngle: -math.pi / 2,
        endAngle: math.pi * 1.5,
        colors: [
          AppColors.cyan,
          accentColor,
        ],
      ).createShader(insetRect);

    canvas.drawArc(insetRect, -math.pi / 2, sweep, false, progressPaint);
  }

  @override
  bool shouldRepaint(covariant _DonutGaugePainter oldDelegate) =>
      oldDelegate.progress != progress ||
      oldDelegate.trackColor != trackColor ||
      oldDelegate.accentColor != accentColor;
}
