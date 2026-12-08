import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../theme/app_theme.dart';

/// Animated RF signal rings & glowing ambient mesh for Splash & Login screens.
class TowerSignalBackground extends StatefulWidget {
  final Widget child;
  final bool showWaves;

  const TowerSignalBackground({
    super.key,
    required this.child,
    this.showWaves = true,
  });

  @override
  State<TowerSignalBackground> createState() => _TowerSignalBackgroundState();
}

class _TowerSignalBackgroundState extends State<TowerSignalBackground>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 7),
    )..repeat();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = context.isDark;
    return Stack(
      fit: StackFit.expand,
      children: [
        DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topRight,
              end: Alignment.bottomLeft,
              colors: isDark
                  ? const [Color(0xFF060A15), Color(0xFF0B1426), Color(0xFF0D1B2E)]
                  : const [Color(0xFFEAF6FD), Color(0xFFF3F6FC), Color(0xFFEEF2FF)],
            ),
          ),
        ),
        if (widget.showWaves)
          AnimatedBuilder(
            animation: _controller,
            builder: (context, _) => CustomPaint(
              painter: _SignalWavesPainter(
                progress: _controller.value,
                isDark: isDark,
              ),
            ),
          ),
        widget.child,
      ],
    );
  }
}

class _SignalWavesPainter extends CustomPainter {
  final double progress;
  final bool isDark;

  _SignalWavesPainter({required this.progress, required this.isDark});

  @override
  void paint(Canvas canvas, Size size) {
    final orb1Center = Offset(
      size.width * 0.82 + math.sin(progress * math.pi * 2) * 24,
      size.height * 0.16 + math.cos(progress * math.pi * 2) * 18,
    );
    final orb2Center = Offset(
      size.width * 0.15 + math.cos(progress * math.pi * 2) * 22,
      size.height * 0.82 + math.sin(progress * math.pi * 2) * 18,
    );

    final orb1Paint = Paint()
      ..shader = RadialGradient(
        colors: [
          AppColors.cyan.withValues(alpha: isDark ? 0.22 : 0.16),
          AppColors.cyan.withValues(alpha: 0),
        ],
      ).createShader(Rect.fromCircle(center: orb1Center, radius: 260));
    canvas.drawCircle(orb1Center, 260, orb1Paint);

    final orb2Paint = Paint()
      ..shader = RadialGradient(
        colors: [
          AppColors.indigo.withValues(alpha: isDark ? 0.20 : 0.14),
          AppColors.indigo.withValues(alpha: 0),
        ],
      ).createShader(Rect.fromCircle(center: orb2Center, radius: 280));
    canvas.drawCircle(orb2Center, 280, orb2Paint);

    // Concentric RF tower signal rings
    final waveOrigin = Offset(size.width * 0.5, size.height * 0.22);
    final maxRadius = math.max(size.width, size.height) * 0.58;
    const waveCount = 4;

    for (var i = 0; i < waveCount; i++) {
      final t = (progress + i / waveCount) % 1.0;
      final radius = 32 + t * maxRadius;
      final alpha = (1.0 - t) * (isDark ? 0.16 : 0.12);
      final paint = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.4
        ..color = AppColors.cyan.withValues(alpha: alpha);
      canvas.drawCircle(waveOrigin, radius, paint);
    }
  }

  @override
  bool shouldRepaint(covariant _SignalWavesPainter oldDelegate) =>
      oldDelegate.progress != progress || oldDelegate.isDark != isDark;
}

/// Custom animated glowing tower brand emblem with radiating live arcs.
class TowerBrandMark extends StatefulWidget {
  final double size;
  final bool animate;

  const TowerBrandMark({
    super.key,
    this.size = 68,
    this.animate = true,
  });

  @override
  State<TowerBrandMark> createState() => _TowerBrandMarkState();
}

class _TowerBrandMarkState extends State<TowerBrandMark>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2200),
    );
    if (widget.animate) _ctrl.repeat();
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _ctrl,
      builder: (context, _) {
        final glow = 0.25 + 0.2 * math.sin(_ctrl.value * math.pi * 2);
        return Container(
          width: widget.size,
          height: widget.size,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(widget.size * 0.28),
            gradient: AppColors.brandGradient,
            boxShadow: [
              BoxShadow(
                color: AppColors.cyan.withValues(alpha: glow),
                blurRadius: widget.size * 0.42,
                spreadRadius: 1,
                offset: const Offset(0, 6),
              ),
            ],
          ),
          child: CustomPaint(
            painter: _TowerArcsPainter(progress: _ctrl.value),
            child: Center(
              child: Icon(
                Icons.cell_tower_rounded,
                color: Colors.white,
                size: widget.size * 0.54,
              ),
            ),
          ),
        );
      },
    );
  }
}

class _TowerArcsPainter extends CustomPainter {
  final double progress;
  _TowerArcsPainter({required this.progress});

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width * 0.5, size.height * 0.36);
    for (var i = 0; i < 2; i++) {
      final t = (progress + i * 0.5) % 1.0;
      final r = size.width * (0.20 + t * 0.30);
      final paint = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.6
        ..color = Colors.white.withValues(alpha: (1 - t) * 0.45);
      canvas.drawCircle(center, r, paint);
    }
  }

  @override
  bool shouldRepaint(covariant _TowerArcsPainter oldDelegate) =>
      oldDelegate.progress != progress;
}

/// Smooth staggered fade + vertical slide entrance animation for cards & list items.
class StaggeredFadeSlide extends StatelessWidget {
  final Widget child;
  final int index;
  final double offsetY;
  final Duration duration;

  const StaggeredFadeSlide({
    super.key,
    required this.child,
    this.index = 0,
    this.offsetY = 18,
    this.duration = const Duration(milliseconds: 420),
  });

  @override
  Widget build(BuildContext context) {
    final clampedIndex = index.clamp(0, 8);
    final totalMs = duration.inMilliseconds + clampedIndex * 55;
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: Duration(milliseconds: totalMs),
      curve: Curves.easeOutCubic,
      builder: (context, value, child) {
        final delayFraction = (clampedIndex * 55) / totalMs;
        final t = value <= delayFraction
            ? 0.0
            : ((value - delayFraction) / (1.0 - delayFraction)).clamp(0.0, 1.0);
        final curved = Curves.easeOutCubic.transform(t);
        return Opacity(
          opacity: curved,
          child: Transform.translate(
            offset: Offset(0, (1 - curved) * offsetY),
            child: child,
          ),
        );
      },
      child: child,
    );
  }
}

/// Rolling animated numeric counter with tabular figures.
class AnimatedCounter extends StatelessWidget {
  final double value;
  final String Function(double value) formatter;
  final TextStyle? style;
  final Duration duration;

  const AnimatedCounter({
    super.key,
    required this.value,
    required this.formatter,
    this.style,
    this.duration = const Duration(milliseconds: 700),
  });

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: value),
      duration: duration,
      curve: Curves.easeOutExpo,
      builder: (context, animatedValue, _) {
        return Text(
          formatter(animatedValue),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: (style ?? context.textTheme.headlineMedium)?.copyWith(
            fontFeatures: const [FontFeature.tabularFigures()],
          ),
        );
      },
    );
  }
}

/// Subtle spring press scale feedback for interactive cards.
class PressScaleCard extends StatefulWidget {
  final Widget child;
  final VoidCallback? onTap;
  final VoidCallback? onLongPress;
  final BorderRadius borderRadius;

  const PressScaleCard({
    super.key,
    required this.child,
    this.onTap,
    this.onLongPress,
    this.borderRadius = const BorderRadius.all(Radius.circular(20)),
  });

  @override
  State<PressScaleCard> createState() => _PressScaleCardState();
}

class _PressScaleCardState extends State<PressScaleCard> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    if (widget.onTap == null && widget.onLongPress == null) {
      return widget.child;
    }
    return Listener(
      onPointerDown: (_) => setState(() => _pressed = true),
      onPointerUp: (_) => setState(() => _pressed = false),
      onPointerCancel: (_) => setState(() => _pressed = false),
      child: AnimatedScale(
        scale: _pressed ? 0.975 : 1.0,
        duration: const Duration(milliseconds: 140),
        curve: Curves.easeOutCubic,
        child: Material(
          color: Colors.transparent,
          borderRadius: widget.borderRadius,
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: widget.onTap,
            onLongPress: widget.onLongPress,
            borderRadius: widget.borderRadius,
            splashColor: AppColors.cyan.withValues(alpha: 0.12),
            highlightColor: AppColors.cyan.withValues(alpha: 0.06),
            child: widget.child,
          ),
        ),
      ),
    );
  }
}

/// Live breathing dot for active status, alerts, and open tickets.
class PulseDot extends StatefulWidget {
  final Color color;
  final double size;

  const PulseDot({
    super.key,
    required this.color,
    this.size = 8,
  });

  @override
  State<PulseDot> createState() => _PulseDotState();
}

class _PulseDotState extends State<PulseDot> with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1600),
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _ctrl,
      builder: (context, _) {
        final glow = 0.25 + 0.55 * _ctrl.value;
        return Container(
          width: widget.size,
          height: widget.size,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: widget.color,
            boxShadow: [
              BoxShadow(
                color: widget.color.withValues(alpha: glow),
                blurRadius: widget.size * 1.1,
                spreadRadius: 1,
              ),
            ],
          ),
        );
      },
    );
  }
}

/// Sweeping shimmer loading skeleton box.
class ShimmerBox extends StatefulWidget {
  final double? width;
  final double height;
  final double radius;

  const ShimmerBox({
    super.key,
    this.width,
    required this.height,
    this.radius = 16,
  });

  @override
  State<ShimmerBox> createState() => _ShimmerBoxState();
}

class _ShimmerBoxState extends State<ShimmerBox>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1350),
    )..repeat();
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = context.isDark;
    final base = isDark ? const Color(0xFF162238) : const Color(0xFFE6EDF5);
    final highlight = isDark ? const Color(0xFF233454) : const Color(0xFFF6F9FC);

    return AnimatedBuilder(
      animation: _ctrl,
      builder: (context, _) {
        final slide = -1.2 + _ctrl.value * 2.4;
        return Container(
          width: widget.width,
          height: widget.height,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(widget.radius),
            gradient: LinearGradient(
              begin: Alignment(slide - 0.6, -0.2),
              end: Alignment(slide + 0.6, 0.2),
              colors: [base, highlight, base],
            ),
          ),
        );
      },
    );
  }
}

class ShimmerListPlaceholder extends StatelessWidget {
  final int itemCount;
  final double itemHeight;

  const ShimmerListPlaceholder({
    super.key,
    this.itemCount = 6,
    this.itemHeight = 98,
  });

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final cols = constraints.maxWidth >= 1120
            ? 3
            : constraints.maxWidth >= 680
                ? 2
                : 1;
        final hPad = constraints.maxWidth >= 1024
            ? 28.0
            : constraints.maxWidth >= 600
                ? 24.0
                : 16.0;
        final rows = (itemCount / cols).ceil();
        return ListView.separated(
          physics: const NeverScrollableScrollPhysics(),
          shrinkWrap: true,
          padding: EdgeInsets.symmetric(horizontal: hPad, vertical: 14),
          itemCount: rows,
          separatorBuilder: (_, _) => const SizedBox(height: 12),
          itemBuilder: (_, rowIdx) {
            if (cols == 1) {
              return ShimmerBox(height: itemHeight, radius: 20);
            }
            return Row(
              children: [
                for (var c = 0; c < cols; c++) ...[
                  if (c > 0) const SizedBox(width: 12),
                  Expanded(
                    child: rowIdx * cols + c < itemCount
                        ? ShimmerBox(height: itemHeight, radius: 20)
                        : const SizedBox.shrink(),
                  ),
                ],
              ],
            );
          },
        );
      },
    );
  }
}
